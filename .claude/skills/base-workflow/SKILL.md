---
name: base-workflow
description: How a feature is built from request to review: phases, checklist, post-feature review, examples. Required at the start and the end of every feature.
---

# base-workflow

🚨 Red flags. Read every file below that touches the task **before** writing code, and build to it. A feature that breaks one is not done.

Every screen finishes through `.claude/skills/screen-done/SKILL.md`.

Where an example conflicts with these, these win: `.claude/rules/red-flags.md`, `.claude/rules/state.md`, `.claude/rules/data-and-requests.md`, `.claude/rules/ui-and-data.md`, `.claude/rules/project.md`. Older examples that show a remote data source only also need the local data source and `watch...`/`AsyncCubit.load` flow from `data-and-requests.md`. Some examples use widget or token names from the old project: use the widget that exists in `lib/src/core/`.

- [`rules/feature-prompt.md`](rules/feature-prompt.md): Full feature development workflow — fill in feature name, Figma link, and Postman link, then follow all phases from audit to verify.
- [`rules/feature-development.md`](rules/feature-development.md): Flutter feature development workflow — Figma MCP + Postman MCP + full phase checklist.
- [`rules/post-feature-review.md`](rules/post-feature-review.md): Automatic code review after completing any feature — finds and fixes critical issues, architecture violations, and quality gaps.
- [`rules/project-guide.md`](rules/project-guide.md): Flutter_Base — Claude / Cursor Project Context
- [`rules/examples.md`](rules/examples.md): 📚 EXAMPLES — استخدام الـ Network Layer مع Clean Architecture + Cubit
- [`rules/how-to-use-prompts.md`](rules/how-to-use-prompts.md): كيف تستخدم المشروع مع Claude Code و Cursor (2026)
- [`rules/feature-prompt-full.md`](rules/feature-prompt-full.md): Cursor entry-point prompt for any new Flutter_Base feature. Mirrors CLAUDE.md content exactly so the agent has full project context (mindset, conventions, Strict Six Rules, quick tactical reference, networking pipeline, notifications, mandatory pre-flight reading, workflow entry) — plus the two questions you must ask before writing code.
