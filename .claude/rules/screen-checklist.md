# 🚨 Definition of done for every screen

Applies to every screen or screen change, from the moment it is written. Nobody
has to ask. The method, step by step, is `.claude/skills/screen-done/SKILL.md`:
follow it before calling any screen finished.

| # | Standard | Proof | Source |
| --- | --- | --- | --- |
| 1 | Built from shared widgets restyled to the design, not new copies | guard | `reuse.md` |
| 2 | Loading, data, empty, error, refresh and paging through `core/state` | guard | `state.md` |
| 3 | Local-first, pull-to-refresh, reads cancelled on close | guard, tests | `data-and-requests.md` |
| 4 | Matches the Figma frame on the running app | `guard.py visual` | `red-flags.md` 1 |
| 5 | Phone and iPad, Arabic and English, iPad both ways up | responsive test, `guard.py devices` | `project.md` |
| 6 | Reviewed against the rule library | `guard.py review` | `red-flags.md` 6 |
| 7 | Measured on a physical device with DevTools | `guard.py perf` | `performance.md` |
| 8 | Formatted, analyzed, tested | command output | `AGENTS.md` |

A screen belongs to a feature. The feature is done only when its screens pass
this list and `feature-test` passes, and the next feature does not start before
that (`project.md`).

A step that could not be run is reported as **NOT VERIFIED** (performance:
**NOT MEASURED**) with the reason. It is never reported as passed, and the screen
is not done while one is open.
