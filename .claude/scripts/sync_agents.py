#!/usr/bin/env python3
"""One source for every agent: .claude/skills. Codex and Cursor read the
pointers in .agents/skills that this script writes. Run it after adding or
renaming a skill; `--check` only reports drift (the guard uses it)."""
from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / ".claude/skills"
TARGET = ROOT / ".agents/skills"


def expected() -> dict:
    out = {}
    for skill in sorted(SOURCE.glob("*/SKILL.md")):
        head = re.match(r"---\n(.*?)\n---", skill.read_text(encoding="utf-8"), re.S)
        fields = dict(re.findall(r"(?m)^(name|description): (.+)$", head.group(1) if head else ""))
        name = skill.parent.name
        out[name] = (f"---\nname: {name}\ndescription: {fields.get('description', name)}\n---\n\n"
                     f"Read and follow `.claude/skills/{name}/SKILL.md`; it is the single source.\n")
    return out


def drift() -> list:
    wanted = expected()
    have = {p.parent.name: p.read_text(encoding="utf-8") for p in TARGET.glob("*/SKILL.md")}
    return sorted({n for n in wanted if have.get(n) != wanted[n]} | (set(have) - set(wanted)))


def parity() -> list:
    """Codex and Cursor must get the same instructions as Claude."""
    agents = (ROOT / "AGENTS.md").read_text(encoding="utf-8")
    problems = [f"AGENTS.md does not list .claude/rules/{rule.name}"
                for rule in sorted((ROOT / ".claude/rules").glob("*.md"))
                if f".claude/rules/{rule.name}" not in agents]
    claude = (ROOT / "CLAUDE.md").read_text(encoding="utf-8")
    if "@AGENTS.md" not in claude or len(claude) > 400:
        problems.append("CLAUDE.md must only import AGENTS.md; write rules in AGENTS.md")
    cursor = ROOT / ".cursor/rules"
    for skill in ("chat-feature", "calls-feature", "map-feature"):
        if not any(f"skills/{skill}/SKILL.md" in f.read_text(encoding="utf-8") for f in cursor.glob("*.mdc")):
            problems.append(f"no Cursor rule points to the {skill} skill")
    return problems


def main() -> int:
    if "--check" in sys.argv:
        stale = drift()
        if stale:
            print("Codex/Cursor skills are out of date: " + ", ".join(stale)
                  + ". Run python3 .claude/scripts/sync_agents.py", file=sys.stderr)
        differences = parity()
        if differences:
            print("\n".join(differences), file=sys.stderr)
        return 1 if stale or differences else 0
    shutil.rmtree(TARGET, ignore_errors=True)
    for name, text in expected().items():
        (TARGET / name).mkdir(parents=True)
        (TARGET / name / "SKILL.md").write_text(text, encoding="utf-8")
        if (SOURCE / name / "agents").is_dir():  # Codex skill metadata
            shutil.copytree(SOURCE / name / "agents", TARGET / name / "agents")
    print(f"Wrote {len(expected())} skill pointers to {TARGET.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
