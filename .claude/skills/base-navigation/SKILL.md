---
name: base-navigation
description: Navigation rules and multi-screen CRUD flows. Required when adding or changing routes, tabs or screen flows.
---

# base-navigation

🚨 Red flags. Read every file below that touches the task **before** writing code, and build to it. A feature that breaks one is not done.

Where an example conflicts with these, these win: `.claude/rules/red-flags.md`, `.claude/rules/state.md`, `.claude/rules/data-and-requests.md`, `.claude/rules/ui-and-data.md`, `.claude/rules/project.md`. Older examples that show a remote data source only also need the local data source and `watch...`/`AsyncCubit.load` flow from `data-and-requests.md`. Some examples use widget or token names from the old project: use the widget that exists in `lib/src/core/`.

- [`rules/navigation-patterns.md`](rules/navigation-patterns.md): Navigation patterns for Flutter_Base — Go.to() with arguments, back with result, refresh parent screen, named routes, and tab navigation.
- [`rules/multi-screen-flow.md`](rules/multi-screen-flow.md): Multi-screen feature flow patterns — list/detail/edit/create with proper data passing, refresh, and screen linking in Flutter_Base.
