"""Per-screen performance records. See .claude/rules/performance.md."""
from __future__ import annotations

import json
import subprocess
from datetime import date
from pathlib import Path

from review import fingerprint
from rules import ROOT

RECORDS = ROOT / ".claude/perf/records"
TARGETS = ROOT / ".claude/perf/targets"
CONFIG = ROOT / ".claude/guard/config.json"
NOTES = ("widget_tree", "rebuilds", "memory", "animations")
MIN_NOTE = 20


def screens() -> dict:
    """screen name -> feature folder that the measurement covers."""
    out = {}
    for f in sorted((ROOT / "lib/src/features").glob("*/presentation/view/*_screen.dart")):
        out[f.stem] = f.relative_to(ROOT).parents[2].as_posix()
    return out


def limits() -> dict:
    return json.loads(CONFIG.read_text())["performance"]


def over_limits(metrics: dict) -> list:
    out = []
    for name, limit in limits().items():
        value = metrics.get(name)
        if value is None:
            out.append(f"{name} was not measured")
        elif value > limit:
            out.append(f"{name} {value:g} > {limit:g}")
    return out


def problems() -> list:
    out = []
    for screen, folder in screens().items():
        record = RECORDS / f"{screen}.json"
        if not record.is_file():
            out.append(f"{screen}: [performance] NOT MEASURED. See .claude/rules/performance.md")
            continue
        data = json.loads(record.read_text())
        if data.get("sources") != fingerprint([folder]):
            out.append(f"{screen}: [performance] NOT MEASURED since the code changed")
            continue
        bad = over_limits(data.get("metrics", {}))
        bad += [f"DevTools note '{n}' is missing" for n in NOTES
                if len(str(data.get("devtools", {}).get(n, ""))) < MIN_NOTE]
        if bad:
            out.append(f"{screen}: [performance] " + "; ".join(bad))
    return out


def physical_device(device: str) -> dict:
    listed = subprocess.run(["flutter", "devices", "--machine"], cwd=ROOT, capture_output=True, text=True,
                            check=True).stdout
    for item in json.loads(listed[listed.index("["):]):
        if item["id"] == device:
            if item.get("emulator"):
                raise ValueError("a simulator/emulator gives misleading numbers; use a physical device")
            return item
    raise ValueError(f"device {device} is not connected")


def measure(screen: str, device: str, flavor: str) -> list:
    """Runs the screen's perf target in profile mode and records the numbers."""
    folder = screens().get(screen)
    target = TARGETS / f"{screen}_perf.dart"
    if folder is None or not target.is_file():
        raise ValueError(f"need the screen and {target.relative_to(ROOT)} (copy .claude/scripts/perf/target.dart.txt)")
    info = physical_device(device)
    env = ROOT / f"env/{flavor}.env"
    if not env.is_file():
        raise ValueError(f"env/{flavor}.env is missing; copy env/{flavor}.env.example and fill it")
    output = ROOT / "build/perf.json"
    output.unlink(missing_ok=True)
    subprocess.run(["flutter", "drive", "--profile", "--no-dds", "-d", device, "--flavor", flavor,
                    f"--dart-define-from-file=env/{flavor}.env",
                    "--driver=.claude/scripts/perf/driver.dart",
                    f"--target={target.relative_to(ROOT).as_posix()}"], cwd=ROOT, check=True)
    metrics = json.loads(output.read_text())
    record = RECORDS / f"{screen}.json"
    record.parent.mkdir(parents=True, exist_ok=True)
    old = json.loads(record.read_text()) if record.is_file() else {}
    sources = fingerprint([folder])
    record.write_text(json.dumps({
        "screen": screen, "sources": sources, "date": date.today().isoformat(),
        "device": info.get("name"), "mode": "profile", "metrics": metrics,
        "devtools": old.get("devtools", {}) if old.get("sources") == sources else {n: "" for n in NOTES},
    }, indent=2) + "\n")
    return over_limits(metrics)
