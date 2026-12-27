#!/usr/bin/env python3
"""Give a project made from the base its own pubspec name and description."""
import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RESERVED = {"test", "flutter", "dart", "lib"}


def package_name(text: str) -> str:
    name = re.sub(r"[^a-z0-9]+", "_", text.lower()).strip("_")
    if not name or name[0].isdigit() or name in RESERVED:
        sys.exit(f"'{text}' is not a usable package name; pass --name.")
    return name


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--name")
    parser.add_argument("--description")
    args = parser.parse_args()
    pubspec = ROOT / "pubspec.yaml"
    text = pubspec.read_text()
    old = re.search(r"(?m)^name: (\S+)", text).group(1)
    new = package_name(args.name or ROOT.name)
    description = args.description or f"{new.replace('_', ' ').title()} app."
    text = re.sub(r"(?m)^name: .*", f"name: {new}", text, count=1)
    quoted = description.replace("\\", "\\\\").replace('"', '\\"')
    text = re.sub(r"(?m)^description: .*", lambda _: f'description: "{quoted}"', text, count=1)
    pubspec.write_text(text)
    readme = ROOT / "README.md"
    if readme.is_file():
        head = f"# {new.replace('_', ' ').title()}\n\n{description}\n"
        readme.write_text(re.sub(r"\A# .*\n\n(?:.+\n)+", lambda _: head, readme.read_text(), count=1))
    changed = 0
    for folder in ("lib", "test", ".claude/skills"):
        for path in (ROOT / folder).rglob("*.dart"):
            source = path.read_text()
            updated = source.replace(f"package:{old}/", f"package:{new}/")
            if updated != source:
                path.write_text(updated)
                changed += 1
    print(f"{old} -> {new}: {changed} files updated. Now run flutter pub get, "
          "dart run build_runner build, flutter analyze and flutter test.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
