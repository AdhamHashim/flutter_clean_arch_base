---
name: base-ui
description: UI code rules: coding standards, widget patterns and efficiency, clean code, performance, scaffolds, search fields. Required before writing or changing any widget, screen or Dart file.
---

# base-ui

🚨 Red flags. Read every file below that touches the task **before** writing code, and build to it. A feature that breaks one is not done.

Where an example conflicts with these, these win: `.claude/rules/red-flags.md`, `.claude/rules/state.md`, `.claude/rules/data-and-requests.md`, `.claude/rules/ui-and-data.md`, `.claude/rules/project.md`. Older examples that show a remote data source only also need the local data source and `watch...`/`AsyncCubit.load` flow from `data-and-requests.md`. Some examples use widget or token names from the old project: use the widget that exists in `lib/src/core/`.

- [`rules/coding-standards.md`](rules/coding-standards.md): Master coding standards reference — colors, sizes, text styles, core widgets, extensions, helpers, forms, navigation, naming, entity safety, slivers, and platform config.
- [`rules/flutter-patterns.md`](rules/flutter-patterns.md): Widget patterns, file structure, key widgets reference, and screen/body patterns for Flutter_Base.
- [`rules/widget-efficiency.md`](rules/widget-efficiency.md): The "use the widget's own attribute before wrapping" rules for Flutter. Read BEFORE building any UI to pick the most semantic, minimum-depth widget tree (padding, alignment, spacing, decoration, gestures, text, images, lists/slivers, inputs, navigation, visibility, animation, Stack, M3 widgets, const). Reduces wrapper noise, prevents wasted rebuilds, and forces Material 3 modern widgets.
- [`rules/clean-code-and-refactoring.md`](rules/clean-code-and-refactoring.md): Keep Flutter_Base features clean, modular, and easy to change.
- [`rules/performance-and-memory.md`](rules/performance-and-memory.md): Performance tuning + memory/lifecycle checklist for Flutter_Base features.
- [`rules/scaffold-patterns.md`](rules/scaffold-patterns.md): Quick scaffold selection guide and status bar rules for Flutter_Base screens.
- [`rules/search-field-debounce.md`](rules/search-field-debounce.md): Real search field with rxdart debounce pattern — never use fake Container+Text search bars.
