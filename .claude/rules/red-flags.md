# 🚨 Red flags

These rules apply to every task without the user repeating them. A task that
breaks one of them is not done.

## 1. The UI must match the design on the running device

For every screen or widget you add or change:

1. Read the Figma node and export the frame as PNG. No design, no UI work: ask.
2. Run the app on the booted simulator or connected device and open that screen
   with the same data, language and theme as the frame.
3. Compare:
   `python3 .claude/guard/guard.py visual --screen NAME --design FIGMA.png --covers FILE...`
4. Open `.claude/guard/visual/NAME/side_by_side.png`. Compare spacing, sizes, fonts,
   weights, colors, radii, borders, shadows, icons, alignment and order.
5. Fix every difference and run step 3 again until none is left. Then check the
   other language (AR/EN) by eye.
6. In your final reply, give the score, any `--mask` used and why, and every
   difference that remains. If you could not run the comparison, write
   "UI NOT verified" and why.

`--mask` is only for live data (dates, avatars, server text). The only other way
past this check is `waive`, which the owner runs from their own terminal.

## 2. Architecture and code rules

- `presentation -> domain <- data`. Domain is pure Dart. Presentation never
  imports data or Dio. No feature imports another. Core never imports a feature.
- No new raw colors, Material icons, raw sizes, hardcoded text, raw Material
  inputs/buttons, `Widget _buildX()` methods, `setState`, tab caches, `print`,
  lint suppressions, or files over 400 lines.
- Directional APIs only, and every translation key exists in `ar.json` and `en.json`.
- Reuse the shared widgets in `lib/src/core/widgets/` before creating new ones.

Not checked by machine, still binding: business logic lives in Cubits, not in
widgets; comments explain why; no pass-through layers; reuse before creating.

UI, icon, Figma and parsing details: `.claude/rules/ui-and-data.md`.
Local data and requests (also checked): `.claude/rules/data-and-requests.md`.

A project with `lib/src/features/chat/` must also pass the chat skill's
`verify.py`: checked in CI and when an agent finishes a turn that changed the
chat, not on work-in-progress commits.

## 3. Integrations come from the latest official docs

Before implementing any integration (SDK, package, platform service, backend
API), read the platform's current official documentation, at the time of the
work. Never build from memory, an old snippet or a blog. Follow what the docs
say today, including native setup, and use the current stable package version.
In your final reply, link the pages you used.

For every package added to a `pubspec.yaml`, record it in
`.claude/integrations.json`:
`{"package_name": {"docs": "https://...", "checked": "YYYY-MM-DD"}}`.
The guard fails without that record. It cannot tell whether the page was really
read or followed, and it does not see integrations that add no package.

## 4. Never weaken the guard

Do not edit `.claude/guard/`, the hook files or this file, do
not skip the commit check, and do not run `baseline` or `waive`. If a rule is
wrong for a case, stop and ask the owner.

## 5. Every screen is measured and reviewed for performance

Speed, memory, widget tree, rebuilds/renders and animations, with DevTools on a
physical device: `.claude/rules/performance.md`. Not measured is never passed.

## 6. Features are built to the rule library

Before writing a feature, read the `.claude/skills/base-*` files that touch it.
When it is finished, `python3 .claude/guard/guard.py review <feature>` and check
it against every file. Then test it with the `feature-test`
skill until its `verify.py` passes.

## 7. One way to handle screen state

Every view goes through `lib/src/core/state/`: `.claude/rules/state.md`. The
guard refuses a feature with its own state base or hand-made loading and error
handling.

## 8. Reuse before building

Use what `lib/src/core/` already has, restyled to the design, before writing
anything new: `.claude/rules/reuse.md`.

## How it is enforced

| When | What runs | Effect |
| --- | --- | --- |
| Agent edits a Dart file (Claude, Codex, Cursor) | code rules on that file | agent is told to fix it |
| Agent tries to finish (Claude, Cursor, Codex) | code rules + visual records | sent back to work, up to 3 times |
| `git commit` | code rules + visual records | commit refused |
| CI step `python3 .claude/guard/guard.py check` | code rules + visual records | build fails |
| Agent finishes, and CI | rule review per feature, performance record per screen | sent back / build fails |

`.claude/guard/baseline.json` holds violations that already existed. They are
accepted; any extra one fails. After fixing old ones, the owner can tighten it
with `python3 .claude/guard/guard.py baseline`.

## Setup on a new machine or project

- The commit check is turned on when a session starts (all three tools);
  `python3 .claude/guard/guard.py install` does it by hand.
- Codex: open the project, run `/hooks` and trust the hooks. Until then Codex
  skips them and only the commit check and CI protect the project.
- Cursor and Claude Code read their hook files from the project.

## Limits

The visual check proves that a screenshot was taken and is close to the design
(pixel difference under the limits in `.claude/guard/config.json`). It does not
prove every detail matches, or that the screenshot came from the right screen.
Text rules are pattern based, so review still matters. An agent with shell access
can get around local hooks; the CI gate and your review are the backstop.
