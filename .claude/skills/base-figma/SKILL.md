---
name: base-figma
description: Figma to Flutter rules: reading the design, widget mapping, design tokens, task extraction. Required whenever a design, Figma link or screenshot is involved.
---

# base-figma

🚨 Red flags. Read every file below that touches the task **before** writing code, and build to it. A feature that breaks one is not done.

Where an example conflicts with these, these win: `.claude/rules/red-flags.md`, `.claude/rules/state.md`, `.claude/rules/data-and-requests.md`, `.claude/rules/ui-and-data.md`, `.claude/rules/project.md`. Older examples that show a remote data source only also need the local data source and `watch...`/`AsyncCubit.load` flow from `data-and-requests.md`. Some examples use widget or token names from the old project: use the widget that exists in `lib/src/core/`.

- [`rules/figma-to-flutter.md`](rules/figma-to-flutter.md): Convert Figma designs to Flutter code using Flutter_Base architecture with safety checks and token mapping.
- [`rules/figma-mcp-mapping.md`](rules/figma-mcp-mapping.md): Figma MCP to Flutter_Base token mapping — colors, sizes, padding, radius, fonts. Use when reading Figma nodes via MCP.
- [`rules/figma-widget-mapping.md`](rules/figma-widget-mapping.md): Comprehensive mapping from Figma MCP elements (Frame, Auto-layout, Instance, Vector, Text) to Flutter_Base widgets. Use when converting Figma designs.
- [`rules/design-tokens.md`](rules/design-tokens.md): Map Figma design values (colors, sizes, fonts, spacing) to Flutter_Base token classes.
- [`rules/figma-task-extractor.md`](rules/figma-task-extractor.md): Auto-extract screens from a Figma file and generate individual feature task files.
