---
name: flutter-base-production
description: Maintain, extend, review, test, or release this reusable Flutter production base, including canonical widgets, Clean Architecture, BLoC/Cubit, networking/session, localization, flavors.
---

# Flutter Base Production

Read root `AGENTS.md` before editing. Inspect actual code and
commands.

For UI, Figma, icon or model-parsing work also read
`.claude/rules/ui-and-data.md`.

## 🚨 Red flags (always on, never ask to be reminded)

Read `.claude/rules/red-flags.md` before writing code. It overrides speed and convenience:

1. Any UI change is compared with the Figma frame on the running simulator or
   device and fixed until it matches (`python3 .claude/guard/guard.py visual ...`).
2. Code-writing and Clean Architecture rules are never broken.
3. Any integration is built from the platform's latest official docs, read at
   the time of the work.
4. The guard, its baseline and its records are never edited or bypassed.
5. Every screen is measured and reviewed for performance on a physical device;
   not measured is never passed (`.claude/rules/performance.md`).
6. Features are built to the rule library under `.claude/skills/base-*` and
   reviewed against it.
7. Views handle loading, data, errors and paging only through
   `lib/src/core/state/` (`.claude/rules/state.md`).
8. Use what `lib/src/core/` already has, restyled to the design, before
   building anything new (`.claude/rules/reuse.md` and `reuse-catalog.md`).

The task is done only when `python3 .claude/guard/guard.py check` passes.

## Execution contract

1. Classify work as root foundation, feature-owned,
   documentation/template, or product-specific.
2. Reuse canonical components and services before creating a new abstraction.
3. Preserve dependency direction, constructor injection, session/startup
   ownership, and localization at read time.
4. Never invent contracts, keys, credentials, results, or access. Never render
   untrusted backend/plugin exception text or log sensitive request data.
5. Add behavior-focused tests for affected branches, including async disposal,
   cancellation, concurrency, retry, locale/direction/theme, and accessibility.
6. Run analyze, tests and the guard check; build the affected flavor for native
   changes. Record exact evidence and blockers.
7. Keep Android/iOS IDs, flavors, names, icons, native splash, Maps/Firebase
   sources, signing, links, APNs, and stores in parity.

## Work read-first

1. Search the existing source before creating a component.
2. Identify the owning boundary: root, feature, template/docs,
   or product-specific code.
3. Keep business logic feature-owned and dependency direction inward.
4. Add behavior-focused tests for success, failure, cancellation, concurrency,
   disposal, retry, and lifecycle branches that the change affects.
5. Verify Arabic/English, RTL/LTR, themes, semantics, keyboard and safe-area
   behavior for reusable UI.
6. Run format, analyzer, tests and the guard check.

## Hard boundaries

- Add heavy integrations only when the product needs them.
- Do not retain `BuildContext`, translations, session data, or loading state in
  process-global helpers. Service lookup is allowed only at composition roots
  and documented legacy boundaries.
- Do not log URLs, headers, bodies, tokens, identifiers, PII, notification
  payloads, encryption material, or raw backend messages.
- Show `Failure.userMessage`: typed, localized text. It carries the server's
  `msg` only for validation, permission, conflict and account-state failures.
- Do not add pass-through use cases, cross-feature imports, giant utility
  files, unrelated flags, implicit navigation, or swallowed exceptions.
- Do not hardcode keys or silently change a backend contract.
- Never add caching, fake data, retries, or fallback navigation to conceal an
  upstream defect.
- Treat Android and iOS as one release surface: IDs, flavors, display names,
  icons, native splash, Maps/Firebase sources, signing, links, APNs, and store
  preparation must remain in parity.
- Never copy real service configuration or keys into the base.

## Approved foundations

- `DefaultTextField`: generic text entry; feature validation stays outside it.
- `AppDropdown`: pending selection applies only on Confirm; cancellation never
  commits. Supports static/paginated and single/multi modes.
- `AppButton`: primary, secondary, destructive, and text variants with async
  duplicate-submit protection and accessible targets.
- `AppStateView`: named content/loading/empty/error/offline/permission
  constructors, skeleton/retry/custom visual, and accessible state semantics.
- `AppMedia`: one safe asset/file/network image, SVG and optional-video
  contract; raw plugin errors are never UI copy.
- `AppImagePickerField`: injected camera/gallery, cancellation, recovery,
  replacement/removal and size/count validation.
- `AppPageShell`: normal/sliver page chrome with contextual Back; never disable
  Back globally.
- `AsyncCubit` and `PaginatedAsyncCubit`: typed failure, latest-result wins,
  cancellation recovery, disposal safety, and pagination request guards.
- `StartupCoordinator`, `UserCubit`, `SessionFailureCoordinator`, and the
  context-free session routing policy own startup/session transitions.

## Current supported surfaces

- UI: `AppButton`, `DefaultTextField`, `AppDropdown`, `AppStateView`,
  `AppMedia`, `AppImagePickerField`, `AppPageShell`, adaptive dialogs,
  standard sheets/messages, `AsyncBlocBuilder`, `PaginatedListWidget`.
- Infrastructure: typed `Failure`, `BaseRemoteSource`, cancellation, idempotent
  retry, scoped cache, encrypted offline queue, synchronized refresh,
  `StartupCoordinator`, `UserCubit`, and `SessionFailureCoordinator`.
- Add only when the product needs them: notifications, Remote Config, Maps,
  WebView, sockets, and provider-specific observability/analytics.
- Tooling: `dart run build_runner build` and
  `dart run .claude/scripts/generate_locale_keys.dart`.

## Local data and requests

Read `.claude/rules/data-and-requests.md` before screen, repository or request
work.

## Rule library (red flag)

Before writing a feature, read the files that touch it under
`.claude/skills/base-architecture`, `base-ui`, `base-figma`, `base-rtl`,
`base-navigation`, `base-workflow` and `base-api`. Before it is done, run
`python3 .claude/guard/guard.py review <feature>` and check it against every
file. Every screen is also measured for performance:
`.claude/rules/performance.md`.
