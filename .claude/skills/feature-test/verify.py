#!/usr/bin/env python3
"""Feature test check: each feature gets the checks that fit what it contains.

    python3 .claude/skills/feature-test/verify.py <feature>

What a feature contains is read from its code; `contains` in the evidence file
can add to it, never remove. It runs `flutter test test/features/<feature>`; a
requirement id counts only when a test with that id in its name passed.
"""
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
REQUIREMENTS = Path(__file__).with_name("requirements.json")
ID = re.compile(r"\[(F\d\d-\d\d)\]")
MIN_REASON = 20
DETECT = {
    "form": r"DefaultTextField|\bForm\(|AppOtpField|AppDropdown",
    "submit": r"AppButton|showConfirmDialog|LoadingButton",
    "data": r"PaginatedListWidget|AsyncBlocBuilder|ListView|GridView|AsyncCubit",
    "images": r"CachedImage|AppMedia|CustomAvatar|AppImagePickerField|Image\.(network|file|asset)",
    "counters": r"BadgeIcon|unreadCount|cartCount",
    "crud": r"\b(Create|Update|Delete|Edit|Add|Remove)\w*(UseCase|Params)\b",
    "status": r"(?i)favou?rite|\w+Status\b",
    "search": r"(?i)search|filter(?!Quality)",
    "tabs": r"TabBar|CustomNavigationBar|BottomNavigationBar",
    "notifications": r"(?i)notification(?!Listener)",
    "payment": r"(?i)payment|checkout",
    "account": r"(?i)\blog_?out\b|deleteAccount|\blogin\b",
}


def flutter() -> str:
    props = ROOT / "android/local.properties"
    if props.exists():
        for line in props.read_text().splitlines():
            if line.startswith("flutter.sdk="):
                return str(Path(line.split("=", 1)[1]) / "bin/flutter")
    return shutil.which("flutter") or "flutter"


def detect(code: str) -> set:
    return {tag for tag, pattern in DETECT.items() if re.search(pattern, code)}


def passed_ids(lines) -> set:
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
    return passed - bad


def problems(requirements, tags, passed, record, folder: Path, root: Path) -> list:
    evidence, na = record.get("evidence", {}), record.get("na", {})
    known = {r["id"] for r in requirements}
    found = [f"{i}: unknown requirement id" for i in sorted((set(evidence) | set(na) | passed) - known)]
    for r in requirements:
        rid = r["id"]
        if r["when"] != "always" and r["when"] not in tags:
            continue
        if rid in na:
            if r["when"] == "always":
                found.append(f"{rid}: applies to every feature, cannot be n/a")
            elif len(str(na[rid]).strip()) < MIN_REASON:
                found.append(f"{rid}: n/a needs a real reason")
        elif r["verify"] == "test":
            if rid not in passed:
                found.append(f"{rid}: no passing test: {r['text']}")
        elif r["verify"] == "file":
            report = folder / "backend-report.md"
            if not (report.is_file() and report.stat().st_size > 0):
                found.append(f"{rid}: {folder.name}/backend-report.md is missing: {r['text']}")
        else:
            shot = str(evidence.get(rid, {}).get("screenshot", "")).strip()
            path = root / shot
            if not (shot and path.is_file() and path.stat().st_size > 0):
                found.append(f"{rid}: no device screenshot: {r['text']}")
    return found


def main() -> int:
    if len(sys.argv) != 2 or not (ROOT / "lib/src/features" / sys.argv[1]).is_dir():
        print("usage: verify.py <feature folder under lib/src/features>", file=sys.stderr)
        return 2
    name = sys.argv[1]
    code = "\n".join(p.read_text(encoding="utf-8")
                     for p in (ROOT / "lib/src/features" / name).rglob("*.dart"))
    folder = ROOT / "test/features" / name
    record_file = folder / "feature_evidence.json"
    record = json.loads(record_file.read_text()) if record_file.is_file() else {}
    unknown = set(record.get("contains", [])) - set(DETECT)
    tags = detect(code) | (set(record.get("contains", [])) - unknown)
    requirements = json.loads(REQUIREMENTS.read_text())["requirements"]
    passed, failed = set(), False
    if folder.is_dir() and any(folder.rglob("*_test.dart")):
        run = subprocess.run([flutter(), "test", f"test/features/{name}", "--reporter", "json"],
                             cwd=ROOT, capture_output=True, text=True)
        passed, failed = passed_ids(run.stdout.splitlines()), run.returncode != 0
    found = problems(requirements, tags, passed, record, folder, ROOT)
    found += [f"unknown content in contains: {t}" for t in sorted(unknown)]
    if failed:
        found.insert(0, f"flutter test test/features/{name} failed")
    print(f"{name} contains: {', '.join(sorted(tags)) or 'nothing detected'}")
    if found:
        print(f"FEATURE NOT TESTED: {name} ({len(found)})\n" + "\n".join(found), file=sys.stderr)
        return 1
    print(f"{name}: every applicable requirement is proven.")
    for rid, reason in sorted(record.get("na", {}).items()):
        print(f"  n/a {rid}: {reason}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
