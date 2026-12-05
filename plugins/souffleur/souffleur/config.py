from __future__ import annotations

import os
import tomllib
from dataclasses import dataclass, field
from pathlib import Path


def config_dir() -> Path:
    return Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "souffleur"


def state_dir() -> Path:
    return Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "souffleur"


def control_socket() -> Path:
    return Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}") / "souffleur.sock"


@dataclass
class Config:
    deepgram_key_file: Path | None = None
    language: str = "multi"
    keyterms: list[str] = field(default_factory=list)
    record: bool = True
    recordings_dir: Path = field(default_factory=lambda: Path.home() / "souffleur")
    speakers: bool = False
    notes_dir: Path | None = None
    context: list[Path] = field(default_factory=list)

    def deepgram_key(self) -> str:
        if key := os.environ.get("DEEPGRAM_API_KEY"):
            return key.strip()
        candidates = [self.deepgram_key_file] if self.deepgram_key_file else []
        xdg_config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
        candidates += [xdg_config / "souffleur/deepgram-api-key"]
        for path in candidates:
            if path and path.is_file():
                return path.read_text().strip()
        raise RuntimeError("no Deepgram key: set DEEPGRAM_API_KEY or deepgram_key_file in config.toml")


_PATHS = {"deepgram_key_file", "recordings_dir", "notes_dir"}


def load(path: Path | None = None) -> Config:
    path = path or config_dir() / "config.toml"
    if not path.is_file():
        return Config()
    raw = tomllib.loads(path.read_text())
    unknown = set(raw) - set(Config.__dataclass_fields__)
    if unknown:
        raise ValueError(f"{path}: unknown keys {sorted(unknown)}")
    values = {key: Path(value).expanduser() if key in _PATHS else value for key, value in raw.items()}
    if "context" in values:
        values["context"] = [Path(item).expanduser() for item in values["context"]]
    return Config(**values)  # pyright: ignore[reportArgumentType]
