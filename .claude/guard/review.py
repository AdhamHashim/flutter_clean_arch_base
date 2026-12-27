"""Every feature is reviewed against every rule file under .claude/skills/base-*."""
from __future__ import annotations

import hashlib
import re
from pathlib import Path

from rules import GENERATED, ROOT

MIN_NOTE = 10


def features() -> list:
    base = ROOT / "lib/src/features"
    return sorted(p.name for p in base.glob("*") if p.is_dir() and any(p.rglob("*.dart")))


def fingerprint(folders) -> str:
    digest = hashlib.sha256()
    for folder in folders:
        for f in sorted((ROOT / folder).rglob("*.dart")):
            if not f.name.endswith(GENERATED):
                digest.update(f.relative_to(ROOT).as_posix().encode())
                digest.update(f.read_bytes())
    return digest.hexdigest()[:16]


def rule_files() -> list:
    return sorted(p.relative_to(ROOT / ".claude/skills").as_posix()
                  for p in (ROOT / ".claude/skills").glob("base-*/rules/*.md"))


def path_of(feature: str) -> Path:
    return ROOT / f".claude/reviews/{feature}.md"


def template(feature: str) -> Path:
    """Writes a fresh, unticked review for the feature as it is now."""
    target = path_of(feature)
    target.parent.mkdir(parents=True, exist_ok=True)
    lines = [f"# Rule review: {feature}", "",
             f"sources: {fingerprint([f'lib/src/features/{feature}'])}", "",
             "Read each file, check the feature against it, then tick it and write what you checked",
             "or why it does not apply.", ""]
    lines += [f"- [ ] {name}: " for name in rule_files()]
    target.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return target


def problems() -> list:
    out = []
    for feature in features():
        target = path_of(feature)
        hint = f"python3 .claude/guard/guard.py review {feature}"
        if not target.is_file():
            out.append(f"{feature}: [rule-review] not reviewed against the rules. Run: {hint}")
            continue
        text = target.read_text(encoding="utf-8")
        if f"sources: {fingerprint([f'lib/src/features/{feature}'])}" not in text:
            out.append(f"{feature}: [rule-review] the code changed after the review. Run: {hint}")
            continue
        missing = [name for name in rule_files()
                   if not re.search(rf"(?m)^- \[x\] {re.escape(name)}: \S.{{{MIN_NOTE - 1},}}$", text)]
        if missing:
            out.append(f"{feature}: [rule-review] {len(missing)} rule files not ticked with a note, "
                       f"first: {missing[0]}")
    return out
