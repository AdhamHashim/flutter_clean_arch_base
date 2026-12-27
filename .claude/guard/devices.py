"""Every screen needs a screenshot on iPhone and iPad, in Arabic and English.
The record holds the feature's fingerprint, so changed code must be shot again."""
from __future__ import annotations

import hashlib
import json
import shutil
import struct
from datetime import date
from pathlib import Path

from perf import screens
from review import fingerprint
from rules import ROOT

RECORD = ROOT / ".claude/guard/devices.json"
SHOTS = ROOT / ".claude/guard/visual/devices"
SLOTS = ("iphone_ar", "iphone_en", "ipad_ar", "ipad_en")


def size(file: Path) -> tuple:
    head = file.read_bytes()[:24]
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{file} is not a PNG")
    return struct.unpack(">II", head[16:24])


def wrong_device(slot: str, width: int, height: int) -> str | None:
    """A phone screen is long (about 19.5:9); an iPad is close to 4:3."""
    ratio = max(width, height) / min(width, height)
    if slot.startswith("iphone") and ratio < 1.7:
        return f"{slot}: {width}x{height} is not an iPhone screenshot"
    if slot.startswith("ipad") and (ratio > 1.55 or min(width, height) < 1488):
        return f"{slot}: {width}x{height} is not an iPad screenshot"
    return None


def load() -> dict:
    return json.loads(RECORD.read_text()) if RECORD.is_file() else {}


def record(screen: str, shots: dict) -> None:
    folder = screens().get(screen)
    if folder is None:
        raise ValueError(f"no screen named {screen}")
    seen = {}
    for slot in SLOTS:
        file = Path(shots[slot])
        problem = wrong_device(slot, *size(file))
        if problem:
            raise ValueError(problem)
        digest = hashlib.sha256(file.read_bytes()).hexdigest()[:16]
        if digest in seen:
            raise ValueError(f"{slot} and {seen[digest]} are the same image; switch the language and shoot again")
        seen[digest] = slot
    target = SHOTS / screen
    target.mkdir(parents=True, exist_ok=True)
    for slot in SLOTS:
        if Path(shots[slot]).resolve() != (target / f"{slot}.png").resolve():
            shutil.copyfile(shots[slot], target / f"{slot}.png")
    data = load()
    data[screen] = {"sources": fingerprint([folder]), "date": date.today().isoformat(),
                    "shots": {slot: digest for digest, slot in seen.items()}}
    RECORD.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")


def problems() -> list:
    data, out = load(), []
    for screen, folder in screens().items():
        entry = data.get(screen)
        if entry and entry.get("sources") == fingerprint([folder]):
            continue
        since = " since the code changed" if entry else ""
        out.append(f"{screen}: [devices] not shown on iPhone and iPad in AR and EN{since}. Run: "
                   f"python3 .claude/guard/guard.py devices --screen {screen} "
                   "--iphone-ar A.png --iphone-en B.png --ipad-ar C.png --ipad-en D.png")
    return out
