from __future__ import annotations

import asyncio
import contextlib
import ctypes
import json
import logging
import os
import re
import signal
from dataclasses import dataclass
from pathlib import Path
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from collections.abc import AsyncIterator

log = logging.getLogger("souffleur")

SAMPLE_RATE = 16000
CHANNELS = 2
CHUNK = SAMPLE_RATE * CHANNELS * 2 // 10

_PR_SET_PDEATHSIG = 1

WSL = bool(os.environ.get("WSL_DISTRO_NAME"))
WINDOWS_CAPTURE = Path(__file__).resolve().parent.parent / "windows/capture.py"

_CALL_APPS = re.compile(r"chrome|chromium|firefox|brave|zen|vivaldi|electron|slack|zoom|discord|webcord")


async def _run(*args: str) -> str:
    proc = await asyncio.create_subprocess_exec(*args, stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.DEVNULL)
    out, _ = await proc.communicate()
    if proc.returncode:
        raise RuntimeError(f"{args[0]} failed: {' '.join(args)}")
    return out.decode()


async def default_mic() -> str:
    mic = (await _run("pactl", "get-default-source")).strip()
    if mic.endswith(".monitor"):
        raise RuntimeError(f"the default source is a monitor, not a microphone: {mic}")
    return mic


async def call_sink() -> str:
    """The sink a call app is playing to, else the default sink: following the wrong one records silence."""
    inputs = json.loads(await _run("pactl", "-f", "json", "list", "sink-inputs") or "[]")
    for item in inputs:
        props = item.get("properties", {})
        app = (props.get("application.process.binary") or props.get("application.name") or "").lower()
        if _CALL_APPS.search(app):
            sinks = json.loads(await _run("pactl", "-f", "json", "list", "sinks") or "[]")
            for sink in sinks:
                if sink.get("index") == item.get("sink"):
                    return sink["name"]
    return (await _run("pactl", "get-default-sink")).strip()


def _die_with_parent() -> None:
    ctypes.CDLL(None, use_errno=True).prctl(_PR_SET_PDEATHSIG, signal.SIGTERM)


@dataclass
class Sources:
    mic: str
    monitor: str


async def find_sources() -> Sources:
    if WSL:
        return Sources("windows microphone", "windows speakers")
    return Sources(await default_mic(), f"{await call_sink()}.monitor")


class Capture:
    """Mic on the left channel, the call on the right, as 16 kHz s16le stereo; optionally also to a FLAC file."""

    def __init__(self, sources: Sources, recording: Path | None = None):
        self.sources = sources
        self.recording = recording
        self._proc: asyncio.subprocess.Process | None = None
        self._windows: asyncio.subprocess.Process | None = None
        self._windows_log: asyncio.Task | None = None

    async def _start_windows(self) -> int:
        """Starts windows/capture.py through uv.exe and returns the read end of its audio pipe."""
        script = (await _run("wslpath", "-w", str(WINDOWS_CAPTURE))).strip()
        read, write = os.pipe()
        try:
            self._windows = await asyncio.create_subprocess_exec(
                "uv.exe", "run", "--quiet", "--no-project", "--with", "soundcard", "python", script,
                stdin=asyncio.subprocess.PIPE, stdout=write, stderr=asyncio.subprocess.PIPE, cwd="/mnt/c", preexec_fn=_die_with_parent,
            )  # fmt: skip
        except BaseException:
            os.close(read)
            raise
        finally:
            os.close(write)
        assert self._windows.stderr
        first = await self._windows.stderr.readline()
        try:
            devices = json.loads(first)
        except ValueError:
            os.close(read)
            raise RuntimeError(f"windows capture: {first.decode().strip() or 'exited without a word'}") from None
        if "error" in devices:
            os.close(read)
            raise RuntimeError(f"windows capture: {devices['error']}")
        self.sources.mic, self.sources.monitor = devices["mic"], devices["loop"]
        self._windows_log = asyncio.create_task(self._relay(self._windows.stderr))
        return read

    @staticmethod
    async def _relay(stderr: asyncio.StreamReader) -> None:
        while line := await stderr.readline():
            log.warning("windows capture: %s", line.decode().strip())

    async def start(self) -> None:
        stdin: int = asyncio.subprocess.PIPE
        if WSL:
            stdin = await self._start_windows()
            graph = "[0:a]anull"
            args = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-nostats", "-f", "s16le", "-ar", "16000", "-ac", "2", "-i", "pipe:0"]
        else:
            graph = "[0:a]aformat=channel_layouts=mono[me];[1:a]aformat=channel_layouts=mono[them];[me][them]join=inputs=2:channel_layout=stereo,aresample=16000"
            args = [
                "ffmpeg", "-hide_banner", "-loglevel", "error", "-nostats",
                "-f", "pulse", "-name", "souffleur-mic", "-fragment_size", "1024", "-i", self.sources.mic,
                "-f", "pulse", "-name", "souffleur-call", "-fragment_size", "1024", "-i", self.sources.monitor,
            ]  # fmt: skip
        if self.recording:
            self.recording.parent.mkdir(parents=True, exist_ok=True)
            args += ["-filter_complex", f"{graph},asplit=2[live][rec]", "-map", "[rec]", "-c:a", "flac", "-y", str(self.recording), "-map", "[live]"]
        else:
            args += ["-filter_complex", f"{graph}[live]", "-map", "[live]"]
        args += ["-f", "s16le", "-ac", "2", "-flush_packets", "1", "pipe:1"]
        try:
            self._proc = await asyncio.create_subprocess_exec(
                *args, stdin=stdin, stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE, preexec_fn=_die_with_parent
            )
        finally:
            if stdin != asyncio.subprocess.PIPE:
                os.close(stdin)

    async def chunks(self) -> AsyncIterator[bytes]:
        proc = self._proc
        assert proc and proc.stdout and proc.stderr
        while chunk := await proc.stdout.read(CHUNK):
            yield chunk
        if await proc.wait() not in (0, 255):
            raise RuntimeError(f"ffmpeg: {(await proc.stderr.read()).decode().strip()}")

    async def stop(self) -> None:
        await self._stop_windows()
        proc, self._proc = self._proc, None
        if not proc or proc.returncode is not None:
            return
        if proc.stdin:
            proc.stdin.write(b"q")
            await proc.stdin.drain()
            proc.stdin.close()
        try:
            await asyncio.wait_for(proc.wait(), 5)
        except TimeoutError:
            proc.kill()
            await proc.wait()

    async def _stop_windows(self) -> None:
        windows, self._windows = self._windows, None
        if not windows:
            return
        if windows.stdin:
            windows.stdin.close()
        try:
            await asyncio.wait_for(windows.wait(), 5)
        except TimeoutError:
            windows.kill()
            await windows.wait()
        if self._windows_log:
            self._windows_log.cancel()
            with contextlib.suppress(asyncio.CancelledError):
                await self._windows_log
