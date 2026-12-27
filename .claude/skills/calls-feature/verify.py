#!/usr/bin/env python3
"""Calls completion check: every requirement in requirements.json has proof.

Run from anywhere: python3 .claude/skills/calls-feature/verify.py
It runs `flutter test` itself; a requirement id counts only when a test with that
id in its name ran, passed and was not skipped.
"""
import json
import re
import shutil
import subprocess
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
REQUIREMENTS = Path(__file__).with_name("requirements.json")
EVIDENCE = ROOT / "test/features/calls/calls_evidence.json"
ID = re.compile(r"\[(K\d\d-\d\d)\]")
VIRTUAL = re.compile(r"simulator|emulator|sdk_gphone|محاكي", re.IGNORECASE)


def flutter() -> str:
    props = ROOT / "android/local.properties"
    if props.exists():
        for line in props.read_text().splitlines():
            if line.startswith("flutter.sdk="):
                return str(Path(line.split("=", 1)[1]) / "bin/flutter")
    return shutil.which("flutter") or "flutter"


def test_results(lines):
    """Return (ids with a passing test, ids with a failing or skipped test)."""
    names, passed, bad = {}, set(), set()
    for line in lines:
        try:
            event = json.loads(line)
        except ValueError:
            continue
        if not isinstance(event, dict):
            continue
        if event.get("type") == "testStart":
            names[event["test"]["id"]] = event["test"]["name"]
        elif event.get("type") == "testDone":
            ids = set(ID.findall(names.get(event.get("testID"), "")))
            ok = event.get("result") == "success" and not event.get("skipped")
            (passed if ok else bad).update(ids)
    return passed - bad, bad


def docs_read(record) -> bool:
    """At least one official page is recorded with the day it was read."""
    for entry in record.get("docs", []):
        try:
            date.fromisoformat(entry["read"])
        except (KeyError, TypeError, ValueError):
            continue
        if str(entry.get("url", "")).startswith("https://"):
            return True
    return False


def problems(requirements, passed, record, root):
    evidence, na = record.get("evidence", {}), record.get("na", {})
    known = {r["id"] for r in requirements}
    found = [f"{i}: unknown requirement id" for i in sorted((set(evidence) | set(na) | passed) - known)]
    if not docs_read(record):
        found.append("docs: record the official pages read (url and date)")
    for r in requirements:
        rid = r["id"]
        if rid in na:
            if r["when"] == "core":
                found.append(f"{rid}: core requirement cannot be n/a")
            elif not str(na[rid]).strip():
                found.append(f"{rid}: n/a needs a reason")
        elif r["verify"] == "test":
            if rid not in passed:
                found.append(f"{rid}: no passing test — {r['text']}")
        else:
            proof = evidence.get(rid, {})
            shot = str(proof.get("screenshot", "")).strip()
            path = root / shot
            device = str(proof.get("device", "")).strip()
            if not (shot and path.is_file() and path.stat().st_size > 0):
                found.append(f"{rid}: no screenshot — {r['text']}")
            elif r["verify"] == "real" and (not device or VIRTUAL.search(device)):
                found.append(f"{rid}: needs a physical device — {r['text']}")
    return found


def main() -> int:
    requirements = json.loads(REQUIREMENTS.read_text())["requirements"]
    record = json.loads(EVIDENCE.read_text()) if EVIDENCE.exists() else {}
    run = subprocess.run([flutter(), "test", "--reporter", "json"], cwd=ROOT,
                         capture_output=True, text=True)
    passed, _ = test_results(run.stdout.splitlines())
    found = problems(requirements, passed, record, ROOT)
    if run.returncode != 0:
        found.insert(0, "flutter test failed")
    if found:
        print(f"CALLS INCOMPLETE ({len(found)})\n" + "\n".join(found), file=sys.stderr)
        return 1
    na = record.get("na", {})
    print(f"Calls complete: {len(requirements) - len(na)} requirements proven, {len(na)} n/a.")
    for rid, reason in sorted(na.items()):
        print(f"  n/a {rid}: {reason}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
