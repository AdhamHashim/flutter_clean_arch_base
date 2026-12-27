# Flutter Base

A clean starting point for Flutter apps on Android, iOS and iPad, in Arabic and English.

## Requirements

- Flutter 3.50.4 (stable), with its bundled Dart
- Xcode for iOS, Android Studio for Android
- Python 3, for the project checks

## Start

```bash
make setup          # packages, env files, commit check
make development    # run the development app
make production     # run the production app
```

## Environments

There are two flavors, `development` and `production`. Each reads its values
from `env/<flavor>.env`, which is never committed. `env/<flavor>.env.example`
lists the names.

| Name | Meaning |
| --- | --- |
| `API_BASE_URL` | Backend address |
| `PHP_RESPONSE_MODE` | `true` when the backend answers with `key` and `msg` |
| `TLS_SHA256_PINS` | Certificate pins, primary and backup |

Production does not start without an HTTPS address and pins. No key or secret
is written in the code.

## Structure

```text
lib/main/              entry point per flavor, and startup (bootstrap/)
lib/src/config/        theme, colors, sizes, translations
lib/src/core/          shared code: network, storage, state, widgets
lib/src/features/      one folder per feature: data, domain, presentation
assets/                images, fonts, translations
test/                  tests
```

## How a feature works

- Three layers: `presentation` and `data` both depend on `domain`.
- Data comes from a remote and a local source. A screen shows the stored copy
  first, asks the server only when it is old, and keeps working offline.
- Screens handle loading, errors, empty lists and paging through
  `lib/src/core/state/`.
- Pull to refresh sends the first and last request of repeated pulls. Leaving a
  screen cancels its requests.
- Every screen fits phones and tablets, in both directions.
- Before building a widget, check
  [the reuse catalog](.claude/rules/reuse-catalog.md) and restyle what exists.

To start a feature, copy
`.claude/skills/flutter-base-production/feature-template/`.

## Texts

Add each text to `assets/translations/ar.json` and `en.json`, then run
`make generate`.

## Checks

```bash
make check     # analyze, tests and project rules
```

The rules also check screens against the design and measure performance on a
real device. They are listed in `.claude/rules/red-flags.md`.

## Working with AI agents

The rules live in one file, `AGENTS.md`: Codex and Cursor read it, and
`CLAUDE.md` imports it for Claude Code. All three use the rules and skills in
`.claude/`. In Codex, run `/hooks` once and trust the hooks.

## New project from this base

Copy the folder, then:

```bash
python3 .claude/scripts/new_project.py --description "What the app does"
```

It sets the name and description, here and in `pubspec.yaml`. Then change the
app id (`com.flutter.newproject`), the app name and the icons.
