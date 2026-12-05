from __future__ import annotations

import array
import math
from collections import defaultdict
from itertools import groupby
from typing import TYPE_CHECKING

from .audio import SAMPLE_RATE
from .stt import ME, THEM, Segment, UtteranceEnd, Voices

if TYPE_CHECKING:
    from .stt import Event, Word

# A monitor its sink no longer feeds reads digital zero, -91 dB; a call that plays through it never drops this low for long.
SILENT_DB = -60.0
DEAD_AFTER = 20.0
HISTORY = 60.0
# Under a second of speech, a voice's loudness is one word's, not the speaker's.
HEARD = 1.0


def _db(samples: array.array) -> float:
    power = sum(v * v for v in samples) / len(samples)
    return 10 * math.log10(power / 32768**2) if power else -99.0


class Sides:
    """Labels each line ME or THEM: by channel while the call plays through this machine, else by voice on the mic, the nearest voice being mine."""

    def __init__(self, speakers: bool = False) -> None:
        self.speakers = speakers
        self.mic = array.array("h")
        self.first = 0
        self.fed = 0
        self.rest = b""
        self.heard_call: int | None = None
        self.energy: dict[int, float] = defaultdict(float)
        self.samples: dict[int, int] = defaultdict(int)
        self.source: str | None = None
        self.me: tuple[int, ...] = ()
        self.last_mic_channel = ME

    def feed(self, chunk: bytes) -> None:
        data = self.rest + chunk
        usable = len(data) - len(data) % 4
        self.rest = data[usable:]
        frames = array.array("h", data[:usable])
        mic, call = frames[0::2], frames[1::2]
        if not mic:
            return
        self.mic.extend(mic)
        self.fed += len(mic)
        if _db(call) > SILENT_DB:
            self.heard_call = self.fed
        if len(self.mic) > 2 * HISTORY * SAMPLE_RATE:
            drop = len(self.mic) - int(HISTORY * SAMPLE_RATE)
            del self.mic[:drop]
            self.first += drop

    @property
    def call_alive(self) -> bool:
        return self.heard_call is not None and self.fed - self.heard_call < DEAD_AFTER * SAMPLE_RATE

    def resolve(self, event: Event) -> list[Event]:
        if isinstance(event, UtteranceEnd):
            return [UtteranceEnd(self.last_mic_channel)] if event.channel == ME else [event]
        if not isinstance(event, Segment):
            return [event]
        if event.channel == THEM:
            back = self.source == "mic"
            self.source = "call"
            out = self._by_speaker(event) if self.speakers else [event]
            return [Voices("call"), *out] if back else out
        if event.final:
            self._learn(event.words)
        if self.call_alive or not event.words:
            if event.final:
                self.last_mic_channel = ME
            return [event]
        out: list[Event] = []
        me = self._nearest()
        if me and (self.source != "mic" or me != self.me):
            self.source, self.me = "mic", me
            out.append(Voices("mic", me))
        runs = [(speaker, list(words)) for speaker, words in groupby(event.words, key=lambda word: word.speaker)]
        if event.final:
            for speaker, words in runs:
                out.append(Segment(self._side(speaker), " ".join(word.text for word in words), True, voice=speaker))
            self.last_mic_channel = self._side(runs[-1][0])
            spoke = {self._side(speaker) for speaker, _ in runs}
            out += [Segment(channel, "", False) for channel in (ME, THEM) if channel not in spoke]
        else:
            for channel in (ME, THEM):
                text = " ".join(word.text for speaker, words in runs if self._side(speaker) == channel for word in words)
                out.append(Segment(channel, text, False))
        return out

    @staticmethod
    def _by_speaker(event: Segment) -> list[Event]:
        if not event.final or not event.words:
            return [event]
        runs = groupby(event.words, key=lambda word: word.speaker)
        return [Segment(THEM, " ".join(word.text for word in words), True, speaker=speaker) for speaker, words in runs]

    def _side(self, speaker: int) -> int:
        return ME if not self.me or speaker in self.me else THEM

    def _learn(self, words: tuple[Word, ...]) -> None:
        for word in words:
            a = max(0, int(word.start * SAMPLE_RATE) - self.first)
            b = min(len(self.mic), int(word.end * SAMPLE_RATE) - self.first)
            if b - a < SAMPLE_RATE // 50:
                continue
            span = self.mic[a:b]
            self.energy[word.speaker] += sum(v * v for v in span)
            self.samples[word.speaker] += len(span)

    def _nearest(self) -> tuple[int, ...]:
        heard = {s: 10 * math.log10(self.energy[s] / self.samples[s] / 32768**2 + 1e-12) for s in self.samples if self.samples[s] >= HEARD * SAMPLE_RATE}
        if len(heard) < 2:
            return ()
        middle = (max(heard.values()) + min(heard.values())) / 2
        return tuple(sorted(s for s, db in heard.items() if db >= middle))
