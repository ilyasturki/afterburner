from __future__ import annotations

import argparse
import asyncio
import logging
import os
import sys
from pathlib import Path

from . import config as config_mod
from .listen import Listener, NotListening, emit, send

log = logging.getLogger("souffleur")


def main(argv: list[str] | None = None) -> None:
    parser = argparse.ArgumentParser(prog="souffleur", description="Listens to both sides of a call and hands the live transcript to Claude Code")
    sub = parser.add_subparsers(dest="command", required=True)
    listen = sub.add_parser("listen", help="capture the call and print its live transcript as JSON lines")
    listen.add_argument("--label", default="", help="what the call is, for the recording's file name")
    listen.add_argument("--replay", type=Path, help="replay a recorded events .jsonl instead of listening (default: $SOUFFLEUR_REPLAY)")
    listen.add_argument("--speed", type=float, default=1.0, help="replay speed factor")
    sub.add_parser("ask", help="ask Claude for help now (bind this to a shortcut)")
    sub.add_parser("stop", help="stop listening")
    args = parser.parse_args(argv)

    logging.basicConfig(level=logging.INFO, stream=sys.stderr, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
    if args.command == "listen":
        replay = args.replay or (Path(path) if (path := os.environ.get("SOUFFLEUR_REPLAY")) else None)
        try:
            asyncio.run(Listener(config_mod.load(), sys.stdout, args.label, replay, args.speed).run())
        except Exception as e:
            log.exception("listen failed")
            emit(sys.stdout, {"type": "error", "message": str(e) or type(e).__name__})
            sys.exit(1)
    else:
        try:
            asyncio.run(send(args.command))
        except NotListening as e:
            sys.exit(f"souffleur: {e}")
