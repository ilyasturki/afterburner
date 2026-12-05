from __future__ import annotations

import asyncio
import contextlib
import json
import logging
import time
from collections import deque
from dataclasses import dataclass
from typing import TYPE_CHECKING
from urllib.parse import urlencode

import websockets
from websockets.exceptions import ConnectionClosed, ConnectionClosedError

from .audio import CHANNELS, SAMPLE_RATE

if TYPE_CHECKING:
    from collections.abc import AsyncIterator
    from pathlib import Path

log = logging.getLogger("souffleur")

ME, THEM = 0, 1
BYTES_PER_SECOND = SAMPLE_RATE * CHANNELS * 2
BACKLOG_SECONDS = 30
RECONNECTS = 5


@dataclass(frozen=True)
class Word:
    start: float
    end: float
    speaker: int
    text: str


@dataclass(frozen=True)
class Segment:
    channel: int
    text: str
    final: bool
    words: tuple[Word, ...] = ()
    voice: int | None = None
    speaker: int | None = None


@dataclass(frozen=True)
class UtteranceEnd:
    channel: int


@dataclass(frozen=True)
class Voices:
    """Where THEM's lines come from: the call's own channel, or the mic's voices other than `me`."""

    source: str
    me: tuple[int, ...] = ()


Event = Segment | UtteranceEnd | Voices


def parse(message: dict, offset: float = 0.0) -> Event | None:
    kind = message.get("type")
    if kind == "Results":
        alternative = (message.get("channel", {}).get("alternatives") or [{}])[0]
        text = alternative.get("transcript", "").strip()
        if not text:
            return None
        words = tuple(
            Word(word["start"] + offset, word["end"] + offset, word.get("speaker", 0), word.get("punctuated_word") or word["word"])
            for word in alternative.get("words", [])
        )
        return Segment(message["channel_index"][0], text, bool(message.get("is_final")), words)
    if kind == "UtteranceEnd":
        return UtteranceEnd(message["channel"][0])
    return None


def to_json(event: Event, t: float) -> str:
    if isinstance(event, Segment):
        extra = {key: value for key, value in (("voice", event.voice), ("speaker", event.speaker)) if value is not None}
        return json.dumps({"t": round(t, 3), "type": "segment", "channel": event.channel, "text": event.text, "final": event.final, **extra}, ensure_ascii=False)
    if isinstance(event, Voices):
        return json.dumps({"t": round(t, 3), "type": "voices", "source": event.source, "me": list(event.me)})
    return json.dumps({"t": round(t, 3), "type": "utterance_end", "channel": event.channel})


def from_json(line: str) -> tuple[float, Event]:
    raw = json.loads(line)
    if raw["type"] == "segment":
        return raw["t"], Segment(raw["channel"], raw["text"], raw["final"], voice=raw.get("voice"), speaker=raw.get("speaker"))
    if raw["type"] == "voices":
        return raw["t"], Voices(raw["source"], tuple(raw.get("me", ())))
    return raw["t"], UtteranceEnd(raw["channel"])


class DeepgramStt:
    URL = "wss://api.deepgram.com/v1/listen"

    def __init__(self, key: str, language: str = "multi", keyterms: list[str] | None = None):
        self.key = key
        params = [
            ("model", "nova-3"),
            ("language", language),
            ("encoding", "linear16"),
            ("sample_rate", SAMPLE_RATE),
            ("channels", CHANNELS),
            ("multichannel", "true"),
            ("interim_results", "true"),
            ("utterance_end_ms", 1000),
            ("endpointing", 100),
            ("smart_format", "true"),
            ("punctuate", "true"),
            ("diarize", "true"),
        ]
        params += [("keyterm", term) for term in keyterms or []]
        self.url = f"{self.URL}?{urlencode(params)}"

    async def stream(self, audio: AsyncIterator[bytes]) -> AsyncIterator[Event]:
        """Reconnects when Deepgram drops, holding up to BACKLOG_SECONDS of audio meanwhile; word times stay on the capture's clock."""
        queue: deque[bytes] = deque()
        arrived = asyncio.Event()
        ended = False
        queued = 0
        position = 0

        async def pump() -> None:
            nonlocal ended, queued, position
            try:
                async for chunk in audio:
                    queue.append(chunk)
                    queued += len(chunk)
                    while queued > BACKLOG_SECONDS * BYTES_PER_SECOND:
                        dropped = queue.popleft()
                        queued -= len(dropped)
                        position += len(dropped)
                    arrived.set()
            finally:
                ended = True
                arrived.set()

        async def send(ws: websockets.ClientConnection) -> None:
            nonlocal queued, position
            while True:
                while queue:
                    chunk = queue.popleft()
                    queued -= len(chunk)
                    position += len(chunk)
                    await ws.send(chunk)
                if ended:
                    await ws.send(json.dumps({"type": "CloseStream"}))
                    return
                arrived.clear()
                await arrived.wait()

        reader = asyncio.create_task(pump())
        connected = False
        failures = 0
        try:
            while True:
                offset = position / BYTES_PER_SECOND
                try:
                    async with websockets.connect(self.url, additional_headers={"Authorization": f"Token {self.key}"}, max_size=2**22) as ws:
                        connected = True
                        sender = asyncio.create_task(send(ws))
                        try:
                            async for raw in ws:
                                failures = 0
                                if event := parse(json.loads(raw), offset):
                                    yield event
                        finally:
                            sender.cancel()
                            with contextlib.suppress(asyncio.CancelledError, ConnectionClosed):
                                await sender
                    if ended and not queue:
                        break
                    dropped: object = "closed by Deepgram"
                except (ConnectionClosedError, OSError, TimeoutError) as e:
                    if not connected:
                        raise
                    dropped = e
                failures += 1
                if failures > RECONNECTS:
                    raise RuntimeError(f"Deepgram keeps dropping the connection: {dropped}")
                log.warning("deepgram dropped (%s), reconnecting", dropped)
                await asyncio.sleep(min(2**failures, 10))
            await reader
        finally:
            reader.cancel()
            with contextlib.suppress(asyncio.CancelledError):
                await reader


class ReplayStt:
    """Replays a JSONL of recorded events at their original pace (or `speed` times faster)."""

    def __init__(self, path: Path, speed: float = 1.0):
        self.path = path
        self.speed = speed

    async def stream(self, audio: AsyncIterator[bytes] | None = None) -> AsyncIterator[Event]:
        start = time.monotonic()
        for line in self.path.read_text().splitlines():
            if not line.strip():
                continue
            t, event = from_json(line)
            if (delay := t / self.speed - (time.monotonic() - start)) > 0:
                await asyncio.sleep(delay)
            yield event
