from __future__ import annotations

import asyncio
import contextlib
import datetime as dt
import json
import re
import signal
import unicodedata
from typing import TYPE_CHECKING, TextIO

from .audio import Capture, find_sources
from .config import control_socket, state_dir
from .sides import Sides
from .stt import ME, DeepgramStt, ReplayStt, Segment, to_json

if TYPE_CHECKING:
    from collections.abc import AsyncIterator
    from pathlib import Path

    from .config import Config
    from .stt import Event

def label(event: Segment, speakers: bool) -> str:
    if event.channel == ME:
        return "MOI"
    speaker = event.speaker if event.speaker is not None else event.voice
    return f"EUX {speaker + 1}" if speakers and speaker is not None else "EUX"


class NotListening(RuntimeError):
    pass


def emit(out: TextIO, message: dict) -> None:
    out.write(json.dumps(message, ensure_ascii=False) + "\n")
    out.flush()


def slug(text: str, limit: int = 48) -> str:
    plain = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "-", plain).strip("-")[:limit].rstrip("-")


def session_name(label: str, now: dt.datetime) -> str:
    base = f"{now:%Y-%m-%d-%H%M}"
    return f"{base}-{tail}" if (tail := slug(label)) else base


async def send(command: str, path: Path | None = None) -> None:
    try:
        reader, writer = await asyncio.open_unix_connection(path or control_socket())
    except (FileNotFoundError, ConnectionRefusedError):
        raise NotListening("souffleur is not listening") from None
    writer.write(f"{command}\n".encode())
    await writer.drain()
    await reader.readline()
    writer.close()
    await writer.wait_closed()


async def _heard(chunks: AsyncIterator[bytes], sides: Sides) -> AsyncIterator[bytes]:
    async for chunk in chunks:
        sides.feed(chunk)
        yield chunk


class Listener:
    """Captures the call, streams its transcript to `out` as JSON lines, and takes `ask` and `stop` on a Unix socket."""

    def __init__(
        self,
        config: Config,
        out: TextIO,
        label: str = "",
        replay: Path | None = None,
        speed: float = 1.0,
        socket_path: Path | None = None,
    ):
        self.config = config
        self.out = out
        self.label = label
        self.replay = replay
        self.speed = speed
        self.socket_path = socket_path or control_socket()
        self.stopping = asyncio.Event()

    async def run(self) -> None:
        loop = asyncio.get_running_loop()
        for sig in (signal.SIGINT, signal.SIGTERM):
            loop.add_signal_handler(sig, self.stopping.set)
        server = await self._serve()
        try:
            await self._listen()
        finally:
            server.close()
            await server.wait_closed()
            self.socket_path.unlink(missing_ok=True)
            for sig in (signal.SIGINT, signal.SIGTERM):
                loop.remove_signal_handler(sig)

    async def _serve(self) -> asyncio.Server:
        if self.socket_path.exists():
            with contextlib.suppress(NotListening):
                await send("ping", self.socket_path)
                raise RuntimeError("souffleur is already listening in another session")
            self.socket_path.unlink()
        self.socket_path.parent.mkdir(parents=True, exist_ok=True)
        return await asyncio.start_unix_server(self._command, self.socket_path)

    async def _command(self, reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
        command = (await reader.readline()).decode().strip()
        if command == "ask":
            emit(self.out, {"type": "ask"})
        elif command == "stop":
            self.stopping.set()
        writer.write(b"ok\n")
        await writer.drain()
        writer.close()

    async def _listen(self) -> None:
        now = dt.datetime.now()
        name = self._free_name(session_name(self.label, now))
        notes = self._free_notes(now)
        recording = self.config.recordings_dir / f"{name}.flac" if self.config.record and not self.replay else None
        capture: Capture | None = None
        sides: Sides | None = None
        try:
            if self.replay:
                source = ReplayStt(self.replay, self.speed).stream()
                emit(self.out, {"type": "ready", "mic": "replay", "call": str(self.replay), "recording": None, **self._extras(None, notes)})
            else:
                key = self.config.deepgram_key()
                sources = await find_sources()
                capture = Capture(sources, recording)
                await capture.start()
                sides = Sides(self.config.speakers)
                source = DeepgramStt(key, self.config.language, self.config.keyterms).stream(_heard(capture.chunks(), sides))
                emit(
                    self.out,
                    {
                        "type": "ready",
                        "mic": sources.mic,
                        "call": sources.monitor,
                        "recording": str(recording) if recording else None,
                        **self._extras(self._transcript(recording, name), notes),
                    },
                )
            transcript = self._transcript(recording, name)
            consuming = asyncio.create_task(self._consume(source, sides, state_dir() / "sessions" / f"{name}.jsonl", transcript, name))
            stopping = asyncio.create_task(self.stopping.wait())
            done, _ = await asyncio.wait({consuming, stopping}, return_when=asyncio.FIRST_COMPLETED)
            for task in (consuming, stopping):
                task.cancel()
                with contextlib.suppress(asyncio.CancelledError):
                    await task
            if consuming in done:
                consuming.result()
        finally:
            if capture:
                await capture.stop()

    async def _consume(self, source: AsyncIterator[Event], sides: Sides | None, events_log: Path, transcript: Path | None, name: str) -> None:
        events_log.parent.mkdir(parents=True, exist_ok=True)
        loop = asyncio.get_running_loop()
        start = loop.time()
        with events_log.open("w") as log:
            async for heard in source:
                for event in sides.resolve(heard) if sides else [heard]:
                    line = to_json(event, loop.time() - start)
                    log.write(line + "\n")
                    log.flush()
                    self.out.write(line + "\n")
                    self.out.flush()
                    if transcript and isinstance(event, Segment) and event.final:
                        with transcript.open("a") as md:
                            if md.tell() == 0:
                                md.write(f"# {name}\n")
                            md.write(f"\n`{dt.datetime.now():%H:%M:%S}` **{label(event, self.config.speakers)}** {event.text}\n")
        if self.replay:
            await self.stopping.wait()

    @staticmethod
    def _transcript(recording: Path | None, name: str) -> Path | None:
        return recording.with_name(f"{name}-souffleur.md") if recording else None

    def _extras(self, transcript: Path | None, notes: Path | None) -> dict:
        extras: dict = {}
        if transcript:
            extras["transcript"] = str(transcript)
        if notes:
            extras["notes"] = str(notes)
        if self.config.context:
            extras["context"] = [str(path) for path in self.config.context]
        if self.config.speakers:
            extras["speakers"] = True
        return extras

    def _free_notes(self, now: dt.datetime) -> Path | None:
        if not self.config.notes_dir:
            return None
        topic = re.sub(r"^reunion(-|$)", "", slug(self.label))
        base = f"{now:%Y-%m-%d}-reunion" + (f"-{topic}" if topic else "")
        name, n = base, 1
        while (self.config.notes_dir / f"{name}.txt").exists():
            n += 1
            name = f"{base}-{n}"
        return self.config.notes_dir / f"{name}.txt"

    def _free_name(self, base: str) -> str:
        name, n = base, 1
        while (self.config.recordings_dir / f"{name}.flac").exists() or (state_dir() / "sessions" / f"{name}.jsonl").exists():
            n += 1
            name = f"{base}-{n}"
        return name
