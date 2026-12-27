---
name: base-rtl
description: Arabic/English, RTL/LTR, localization and accessibility rules. Required for any user-facing screen or text.
---

# base-rtl

🚨 Red flags. Read every file below that touches the task **before** writing code, and build to it. A feature that breaks one is not done.

Where an example conflicts with these, these win: `.claude/rules/red-flags.md`, `.claude/rules/state.md`, `.claude/rules/data-and-requests.md`, `.claude/rules/ui-and-data.md`, `.claude/rules/project.md`. Older examples that show a remote data source only also need the local data source and `watch...`/`AsyncCubit.load` flow from `data-and-requests.md`. Some examples use widget or token names from the old project: use the widget that exists in `lib/src/core/`.

- [`rules/rtl-arabic.md`](rules/rtl-arabic.md): RTL Arabic rules, layout mirroring prevention, directional APIs, and localization for Flutter_Base.
- [`rules/accessibility.md`](rules/accessibility.md): Basic accessibility (a11y) rules for Flutter_Base — semantic labels, tap targets, and contrast.
