#!/usr/bin/env python3
"""Red-flag guard. Usage: python3 .claude/guard/guard.py <command> (see .claude/rules/red-flags.md)."""
from __future__ import annotations

import argparse
import json
import os
import re
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
import devices  # noqa: E402
import perf  # noqa: E402
import review  # noqa: E402
import rules  # noqa: E402
import visual  # noqa: E402
from rules import ROOT  # noqa: E402

PROTECTED = (r"(\.claude/guard/(?!visual/)|\.claude/rules/red-flags\.md|\.claude/settings(\.local)?\.json"
             r"|\.cursor/hooks\.json|\.codex/hooks\.json|\.claude/skills/(?:chat-feature|calls-feature|map-feature|feature-test)/(?:verify\.py|requirements\.json))")
GATE_HINT = ("Fix the code. Do not edit the guard, its baseline or its records. "
             "If a rule is truly wrong here, stop and ask the user.")


# skill folder -> the code that means a project uses it
FEATURE_CHECKS = {
    "chat-feature": ("lib/src/features/chat", "test/features/chat"),
    "calls-feature": ("lib/src/features/calls", "test/features/calls"),
    "map-feature": ("lib/src/core/map", "test/features/map"),
}


def feature_problems(finishing: bool) -> list:
    """The skills' completion checks. Slow (they run flutter test) and they fail
    until the feature is complete, so they run in CI and when an agent finishes a
    turn that touched the feature, never on a work-in-progress commit."""
    problems = []
    for skill, (code, tests) in FEATURE_CHECKS.items():
        verify = ROOT / f".claude/skills/{skill}/verify.py"
        if not (ROOT / code).is_dir() or not verify.is_file():
            continue
        if not os.environ.get("CI"):
            if not finishing:
                continue
            changed = subprocess.run(["git", "status", "--porcelain", "--", code, tests],
                                     cwd=ROOT, capture_output=True, text=True)
            if changed.returncode == 0 and not changed.stdout.strip():
                continue
        run = subprocess.run([sys.executable, str(verify)], cwd=ROOT, capture_output=True, text=True)
        if run.returncode != 0:
            problems.append("\n".join((run.stderr or run.stdout).strip().splitlines()[:25]))
    if finishing or os.environ.get("CI"):
        problems += tested_problems()
        problems += review.problems() + devices.problems() + perf.problems()
    return problems


def tested_problems() -> list:
    """Every feature passes the checks that fit its content (feature-test skill)."""
    verify = ROOT / ".claude/skills/feature-test/verify.py"
    out = []
    features = ROOT / "lib/src/features"
    for folder in sorted(p for p in features.glob("*") if p.is_dir() and any(p.rglob("*.dart"))):
        if not os.environ.get("CI"):
            changed = subprocess.run(
                ["git", "status", "--porcelain", "--", f"lib/src/features/{folder.name}",
                 f"test/features/{folder.name}"], cwd=ROOT, capture_output=True, text=True)
            if changed.returncode == 0 and not changed.stdout.strip():
                continue
        run = subprocess.run([sys.executable, str(verify), folder.name], cwd=ROOT,
                             capture_output=True, text=True)
        if run.returncode != 0:
            out.append("\n".join((run.stderr or run.stdout).strip().splitlines()[:30]))
    return out


def catalog_problems() -> list:
    run = subprocess.run([sys.executable, str(ROOT / ".claude/scripts/widget_catalog.py"), "--check"],
                         cwd=ROOT, capture_output=True, text=True)
    return [run.stderr.strip()] if run.returncode else []


def identity_problems() -> list:
    """A project made from the base must not keep the base's package name."""
    if rules.package_name() != "flutter_base" or "base" in ROOT.name.lower():
        return []
    return ['New project still named flutter_base. Run: python3 .claude/scripts/new_project.py '
            '--description "<what the app does>"']


def agent_sync_problems() -> list:
    run = subprocess.run([sys.executable, str(ROOT / ".claude/scripts/sync_agents.py"), "--check"],
                         cwd=ROOT, capture_output=True, text=True)
    return [run.stderr.strip()] if run.returncode else []


def gate(finishing: bool = False) -> list:
    problems = rules.new_violations()
    pending = visual.unverified()
    if pending:
        problems.append(
            "UI changed without a passing visual check:\n  " + "\n  ".join(pending)
            + "\n  Run the app on the simulator/device, export the Figma frame as PNG, then:\n"
              "  python3 .claude/guard/guard.py visual --screen NAME --design FIGMA.png --covers FILE...")
    return problems + agent_sync_problems() + catalog_problems() + identity_problems() + feature_problems(finishing)


def cmd_check(args) -> int:
    paths = [Path(p).resolve().relative_to(ROOT).as_posix() for p in args.files] or None
    problems = rules.new_violations(paths) if (args.code_only or paths) else gate()
    if problems:
        print("RED FLAG\n" + "\n".join(problems) + "\n" + GATE_HINT, file=sys.stderr)
        return 1
    print("Guard passed.")
    return 0


def cmd_visual(args) -> int:
    masks = [tuple(float(v) for v in m.split(",")) for m in args.mask]
    try:
        report = visual.compare(args.screen, Path(args.design), args.covers,
                                Path(args.actual) if args.actual else None, args.device,
                                args.ignore_top, args.ignore_bottom, masks)
    except (ValueError, OSError) as error:
        print(f"RED FLAG: {error}", file=sys.stderr)
        return 1
    print(json.dumps(report, indent=2))
    print(f"\nOpen .claude/guard/visual/{args.screen}/side_by_side.png and list every remaining difference "
          "(spacing, size, weight, color, radius, icon, order). A passing score is not proof of a match.")
    return 0 if report["passed"] else 1


def cmd_review(args) -> int:
    if args.feature not in review.features():
        print(f"RED FLAG: no feature named {args.feature}", file=sys.stderr)
        return 1
    print(f"Fill {review.template(args.feature).relative_to(ROOT)}")
    return 0


def cmd_perf(args) -> int:
    try:
        bad = perf.measure(args.screen, args.device, args.flavor)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        print(f"NOT MEASURED: {error}", file=sys.stderr)
        return 1
    if bad:
        print("RED FLAG, over the limits:\n" + "\n".join(bad), file=sys.stderr)
        return 1
    print("Numbers are within limits. Now fill the DevTools notes in the record.")
    return 0


def cmd_devices(args) -> int:
    try:
        devices.record(args.screen, {slot: getattr(args, slot) for slot in devices.SLOTS})
    except (ValueError, OSError, struct.error) as error:
        print(f"RED FLAG: {error}", file=sys.stderr)
        return 1
    print(f"Recorded. Now open the four images in .claude/guard/visual/devices/{args.screen}/ and fix "
          "clipped text, overflow, wrong direction and stretched layouts, then shoot again.")
    return 0


def require_human() -> None:
    if not sys.stdin.isatty():
        sys.exit("RED FLAG: only the project owner may run this, from their own terminal.")


def cmd_owner(args) -> int:
    """baseline / waive: the only ways to accept something the guard rejects."""
    first_time = args.command == "baseline" and not rules.BASELINE.exists() and not visual.VERIFIED.exists()
    if not first_time:
        require_human()
        if input(f"Type yes to {args.command}: ").strip() != "yes":
            return 1
    if args.command == "baseline":
        count = rules.write_baseline()
        rules.KNOWN_DEPS.write_text(json.dumps(sorted(rules.dependencies()), indent=2) + "\n")
        if first_time:
            visual.accept(visual.ui_files(), "template")
        print(f"Baseline written: {count} accepted violations.")
    else:
        visual.accept([Path(f).as_posix() for f in args.files], f"owner waiver: {args.reason}")
        print("Waived.")
    return 0


def cmd_install(_args) -> int:
    if (ROOT / ".git").exists():
        current = subprocess.run(["git", "config", "--get", "core.hooksPath"], cwd=ROOT,
                                 capture_output=True, text=True).stdout.strip()
        if current in ("", ".claude/guard"):
            subprocess.run(["git", "config", "core.hooksPath", ".claude/guard"], cwd=ROOT, check=False)
        else:
            print(f"core.hooksPath already set to {current}; call .claude/guard/pre-commit there.", file=sys.stderr)
    return 0


# ------------------------------------------------------------- agent adapters
def tampering(tool: str, data: dict) -> str | None:
    command = data.get("command") or ""
    if isinstance(command, list):
        command = " ".join(command)
    if tool == "apply_patch" or command.startswith("*** Begin Patch"):
        patch = command or data.get("input", "")
        if re.search(r"(?m)^\*\*\* (?:Add|Update|Delete) File: .*" + PROTECTED, patch) or re.search(
                r"(?m)^\*\*\* Move to: .*" + PROTECTED, patch):
            return "guard files are owner-only"
        return None
    path = str(data.get("file_path") or data.get("path") or data.get("target_file") or "")
    if path and re.search(PROTECTED, path.replace("\\", "/")):
        return "guard files are owner-only"
    if command:
        if re.search(r"--no-verify|\bgit\b[^;&|]*\bcommit\b[^;&|]*\s-n\b|core\.hooksPath", command):
            return "skipping the commit check is not allowed"
        if re.search(r"guard\.py\s+(?:baseline|waive)", command):
            return "only the project owner may accept violations"
        writes = r"(?:\bsed\s+-i|\brm\b|\bmv\b|\bcp\b|\btee\b|>|\btruncate\b|\bchmod\b|\bpython3?\s+-c)"
        # "2>&1" and "> /dev/null" only hide or merge output; they write no file.
        plain = re.sub(r"\d?>&\d|[&\d]?>>?\s*/dev/null\b", " ", command)
        if re.search(PROTECTED, command) and re.search(writes, plain):
            return "guard files are owner-only"
    return None


def edited_paths(data: dict) -> list:
    raw = [data[k] for k in ("file_path", "path", "target_file") if isinstance(data.get(k), str)][:1]
    patch = data.get("command") or data.get("input") or ""
    if isinstance(patch, str):
        raw += re.findall(r"(?m)^\*\*\* (?:Add File|Update File|Move to): (.+)$", patch)
    out = []
    for item in raw:
        path = Path(item.strip())
        path = path if path.is_absolute() else ROOT / path
        try:
            rel = path.resolve().relative_to(ROOT).as_posix()
        except ValueError:
            continue
        if (rel.startswith("lib/") and rel.endswith(".dart")
                and not rel.endswith(rules.GENERATED) and path.is_file()):
            out.append(rel)
    return out


def stop_budget_left(session: str) -> bool:
    """Blocks the end of a turn a few times, then lets the user see the failure."""
    limit = json.loads(visual.CONFIG.read_text())["max_stop_blocks"]
    counter = Path(tempfile.gettempdir()) / f"guard-stop-{re.sub(r'[^A-Za-z0-9-]', '', session)[:60]}"
    used = int(counter.read_text()) if counter.exists() else 0
    if used >= limit:
        counter.unlink()
        return False
    counter.write_text(str(used + 1))
    return True


def cmd_hook(args) -> int:
    event = json.load(sys.stdin)
    tool = event.get("tool_name", "")
    tool_input = event.get("tool_input") or event
    cursor = args.agent == "cursor"
    if args.event == "pre":
        reason = tampering(tool, tool_input)
        if cursor:
            out = {"permission": "deny" if reason else "allow"}
            if reason:
                out["agent_message"] = out["user_message"] = f"RED FLAG: {reason}."
            print(json.dumps(out))
            return 0
        if reason:
            print(f"RED FLAG: {reason}.", file=sys.stderr)
            return 2
    elif args.event == "post":
        paths = edited_paths(tool_input)
        problems = rules.new_violations(paths) if paths else []
        text = "RED FLAG, fix now:\n" + "\n".join(problems) + "\n" + GATE_HINT if problems else ""
        if cursor:  # Cursor cannot block after an edit; it feeds the text back.
            print(json.dumps({"additional_context": text} if text else {}))
            return 0
        if text:
            print(text, file=sys.stderr)
            return 2
    else:
        problems = gate(finishing=True)
        if not problems:
            if args.agent != "claude":
                print("{}")
            return 0
        text = ("RED FLAG, the task is not done:\n" + "\n".join(problems) + "\n" + GATE_HINT
                + "\nIf no device or design is available, tell the user plainly that the UI is NOT verified.")
        if cursor:
            print(json.dumps({"followup_message": text} if event.get("status") == "completed" else {}))
            return 0
        if stop_budget_left(str(event.get("session_id", "default"))):
            print(text, file=sys.stderr)
            return 2
        print(json.dumps({"systemMessage": "Guard still failing; do not treat this task as done.\n"
                                           + "\n".join(problems)}))
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    check = sub.add_parser("check")
    check.add_argument("files", nargs="*")
    check.add_argument("--code-only", action="store_true")
    check.set_defaults(run=cmd_check)
    vis = sub.add_parser("visual")
    vis.add_argument("--screen", required=True)
    vis.add_argument("--design", required=True)
    vis.add_argument("--covers", nargs="+", required=True)
    vis.add_argument("--actual")
    vis.add_argument("--device", choices=("auto", "ios", "android"), default="auto")
    vis.add_argument("--ignore-top", type=float, default=0.06)
    vis.add_argument("--ignore-bottom", type=float, default=0.04)
    vis.add_argument("--mask", action="append", default=[], help="x,y,w,h as fractions, for live data only")
    vis.set_defaults(run=cmd_visual)
    sub.add_parser("baseline").set_defaults(run=cmd_owner)
    waive = sub.add_parser("waive")
    waive.add_argument("files", nargs="+")
    waive.add_argument("--reason", required=True)
    waive.set_defaults(run=cmd_owner)
    sub.add_parser("install").set_defaults(run=cmd_install)
    rev = sub.add_parser("review")
    rev.add_argument("feature")
    rev.set_defaults(run=cmd_review)
    measure = sub.add_parser("perf")
    measure.add_argument("screen")
    measure.add_argument("--device", required=True)
    measure.add_argument("--flavor", default="development")
    measure.set_defaults(run=cmd_perf)
    shots = sub.add_parser("devices")
    shots.add_argument("--screen", required=True)
    for slot in devices.SLOTS:
        shots.add_argument("--" + slot.replace("_", "-"), required=True)
    shots.set_defaults(run=cmd_devices)
    hook = sub.add_parser("hook")
    hook.add_argument("agent", choices=("claude", "codex", "cursor"))
    hook.add_argument("event", choices=("pre", "post", "stop"))
    hook.set_defaults(run=cmd_hook)
    args = parser.parse_args()
    return args.run(args)


if __name__ == "__main__":
    sys.exit(main())
