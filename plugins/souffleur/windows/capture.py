"""Windows side of souffleur under WSL: the default microphone left, what the default speakers play right, as 16 kHz s16le stereo on stdout."""

import json
import os
import sys
import threading
import time
import warnings

import numpy as np
import soundcard as sc

RATE = 16000
BLOCK = RATE // 50
TICK = 0.05
MAX_LAG = RATE

warnings.filterwarnings("ignore", message="data discontinuity")
lock = threading.Lock()
heard: dict[str, list[np.ndarray]] = {"mic": [], "loop": []}


def log(**fields: object) -> None:
    print(json.dumps(fields, ensure_ascii=False), file=sys.stderr, flush=True)


def device(side: str):
    if side == "mic":
        return sc.default_microphone()
    return sc.get_microphone(id=str(sc.default_speaker().name), include_loopback=True)


def pump(side: str) -> None:
    while True:
        try:
            with device(side).recorder(samplerate=RATE, channels=1, blocksize=BLOCK) as recorder:
                while True:
                    block = recorder.record(numframes=BLOCK)[:, 0]
                    with lock:
                        heard[side].append(block)
        except Exception as e:
            log(warning=f"{side}: {e}")
            time.sleep(1)


# WSL ends the call by closing stdin; a write to a pipe nobody reads blocks rather than fails.
def watch_stdin() -> None:
    sys.stdin.buffer.read()
    os._exit(0)


def main() -> None:
    try:
        log(mic=sc.default_microphone().name, loop=sc.default_speaker().name)
    except Exception as e:
        log(error=f"no audio device: {e}")
        os._exit(1)
    threading.Thread(target=watch_stdin, daemon=True).start()
    for side in heard:
        threading.Thread(target=pump, args=(side,), daemon=True).start()
    pending = {side: np.zeros(0, np.float32) for side in heard}
    start = time.monotonic()
    written = 0
    while True:
        time.sleep(TICK)
        due = int((time.monotonic() - start) * RATE) - written
        with lock:
            for side, blocks in heard.items():
                if blocks:
                    pending[side] = np.concatenate([pending[side], *blocks])[-MAX_LAG:]
                    blocks.clear()
        columns = []
        for side in heard:
            take, pending[side] = pending[side][:due], pending[side][due:]
            columns.append(np.pad(take, (0, due - len(take))))
        frames = (np.clip(np.stack(columns, axis=1), -1, 1) * 32767).astype("<i2")
        try:
            sys.stdout.buffer.write(frames.tobytes())
            sys.stdout.buffer.flush()
        except OSError:
            os._exit(1)
        written += due


main()
