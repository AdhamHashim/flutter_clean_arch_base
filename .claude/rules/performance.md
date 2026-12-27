# 🚨 Performance review of every screen

A screen is not done until it has been measured and reviewed. Nobody has to ask.
A screen that could not be measured is reported as **NOT MEASURED**, never as
passed.

## 1. While writing

Follow `.claude/skills/base-ui/rules/performance-and-memory.md` and
`widget-efficiency.md`. Widget tests already fail on undisposed objects
(`test/flutter_test_config.dart`).

## 2. Measure on a physical device, profile mode

Simulators and debug builds give misleading numbers. Do this for every new or
changed `*_screen.dart`, when the screen is finished.

1. Find the phone: `flutter devices`. None connected: ask the user once to
   connect one and say which screens are waiting. Until then they are
   **NOT MEASURED**.
2. Check `env/development.env` has the values the screen needs.
3. Copy `.claude/scripts/perf/target.dart.txt` to
   `.claude/perf/targets/<screen_file_name>_perf.dart` and fill the TODOs. It
   must reach the screen with realistic data (a long list, real images), scroll
   to the end, open every sheet and dialog, play every animation and go back.
4. `python3 .claude/guard/guard.py perf <screen_file_name> --device <id>`

The limits are under `performance` in `.claude/guard/config.json`:

| Number | Limit |
| --- | --- |
| Average frame build / raster | 8 ms / 8 ms |
| Worst frame build / raster | 32 ms / 48 ms |
| Frames over budget | 2% |
| Memory growth after opening and leaving 5 times | 20 MB |

Over a limit: fix the cause, then measure again. Do not raise a limit; ask the
owner.

## 3. Review in DevTools

Run `flutter run --profile --flavor development
--dart-define-from-file=env/development.env -t lib/main/main_development.dart`
(debug for the inspector and rebuild counts) and open the DevTools link it
prints. Use your DevTools or browser tools; if you have none, ask the user to
open the link and send screenshots of the four views. Write what you found and
fixed under `devtools` in `.claude/perf/records/<screen>.json`:

| Field | Look at | Passes when |
| --- | --- | --- |
| `widget_tree` | Inspector: depth, needless wrappers, lists built lazily | every long list is a builder or sliver; no wrapper without an effect |
| `rebuilds` | Performance view and rebuild counts | an action rebuilds and repaints only what it changes |
| `memory` | Memory view: snapshot before opening and after leaving | the screen, its cubits, controllers and players are gone; images are decoded near their shown size |
| `animations` | Frame chart while each animation runs | no frame over budget; `RepaintBoundary` around what repaints alone |

Each note says what was looked at, what was seen and what was fixed. If DevTools
was not opened, leave the field empty and say so. Never invent a finding.

## 4. Report

In the final reply give each screen's numbers against the limits, what was fixed,
and every screen that is still NOT MEASURED.
