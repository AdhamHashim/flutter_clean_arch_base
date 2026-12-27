# Repository guidance

This is a reusable Flutter base, not a product. Read this file and `README.md`
before changing code.

Skills live in `.claude/skills/` (the single source for Claude, Codex and
Cursor). Codex and Cursor find them through the pointers in `.agents/skills/`,
written by `python3 .claude/scripts/sync_agents.py`.

## Rules to load before any work

This file is the one source for Claude, Codex and Cursor: `CLAUDE.md` imports it
and Cursor reads it. At the start of every task read these files in full (Claude
Code loads them by itself; Codex and Cursor do not):

- `.claude/rules/red-flags.md`
- `.claude/rules/project.md`
- `.claude/rules/state.md`
- `.claude/rules/reuse.md`
- `.claude/rules/reuse-catalog.md`
- `.claude/rules/data-and-requests.md`
- `.claude/rules/ui-and-data.md`
- `.claude/rules/performance.md`
- `.claude/rules/screen-checklist.md`

For maintaining the base itself also follow
`.claude/skills/flutter-base-production/SKILL.md`.

## Precedence and scope

User instructions win, then this file, then the active local skill, and current
source/tests. Inspect before editing and plan before a multi-file change. Work
only in the authorized project. Do not use Git, credentials, production
services, store submission, or destructive operations unless explicitly
authorized. Never fabricate file, command, Figma, device, backend, or release
evidence. Resolve Flutter from `android/local.properties`; do not hardcode a
personal SDK path.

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
9. A screen is done only when it passes `.claude/rules/screen-checklist.md`,
   worked through with `.claude/skills/screen-done/SKILL.md`.

The task is done only when `python3 .claude/guard/guard.py check` passes.

## Chat

Whenever a chat appears in a request or in the design, follow
`.claude/skills/chat-feature/SKILL.md` on your own and build every requirement,
including those the design does not show. It must be tested.

## Required workflow

1. Inspect existing infrastructure and shared widgets before adding anything.
2. Add a heavy integration (notifications, Remote Config, Maps, WebView,
   sockets) only when the product needs it.
3. Keep business-specific routes, endpoints, events, models, keys, and assets
   out of `core`.
4. Test success, failure, invalid input, timeout, cancellation, concurrency,
   retries, lifecycle/disposal, AR/EN, RTL/LTR, themes, text scaling, semantics,
   debug, and release where applicable.
5. Run `dart format` on changed Dart files, then `flutter analyze` and
   `flutter test`.
6. Verify the affected flavor in debug and release when native code or
   platform configuration changes. Never hide an upstream warning.

## Architecture

- Business features are feature-first: `presentation -> domain <- data`.
- Domain code must not import Flutter, Dio, Hive, plugins, or data-layer types.
- Use constructor injection within features. Service lookup belongs at the
  composition root and at documented legacy boundaries only.
- Preserve BLoC/Cubit, current routing/DI, flavors, localization, and
  compatibility adapters. Keep feature validation and business behavior
  feature-owned. Do not create global mutable UI/session state.
- Add a use case only for a business rule or meaningful coordination; do not
  create pass-through layers mechanically.
- Authentication/session state is centralized in `UserCubit`. Session-changing
  network failures go through `SessionFailureCoordinator`; navigation uses the
  context-free session routing policy.
- Only critical startup tasks may delay `runApp`. Firebase, notifications,
  tokens, sockets, analytics, persistence, and network access are not critical.

## Local data and requests

Before any screen, repository or request work, read
`.claude/rules/data-and-requests.md`. Every screen is local-first, has
pull-to-refresh and cancels its reads when closed.

## Design system and localization

Before UI, Figma, icon or model-parsing work, read `.claude/rules/ui-and-data.md`.

- Reuse `DefaultTextField`, `AppDropdown`, `AppStateView`, `AppButton`,
  `AppMedia`, `AppImagePickerField`, `AppPageShell`, `AsyncBlocBuilder`,
  `PaginatedListWidget`, dialogs/sheets/messages, spacing, typography, radii,
  and colors before creating variants.
- Do not add new image/video/viewer/picker wrappers. New media code uses the
  canonical media request and injected picker service.
- Confirmation selection remains pending until Confirm. Dismissal, Back, and
  swipe-down must not mutate the committed value.
- Feature validation and business rules never belong in shared widgets.
- UI must support Arabic/English, RTL/LTR, light/dark themes, large text, safe
  areas, keyboard insets, and accessibility semantics.
- Prefer `EdgeInsetsDirectional`, `AlignmentDirectional`, start/end, and
  direction-aware icons. Do not cache translations or retain a `BuildContext`.
- Extend a shared component when the behavior is genuinely shared. A distinct
  design may use a feature component, but document the deviation and test it.

## Security and release rules

- Never commit secrets, real endpoints, Firebase files, Maps keys, signing
  data, pins, tokens, identifiers, or test credentials.
- Production requires HTTPS, a non-placeholder endpoint, and primary plus
  backup SHA-256 certificate pins. Never add a permissive certificate callback.
- Never show raw backend or plugin error text: show `Failure.userMessage`
  (it carries the server's `msg` only for validation, permission, conflict and
  account-state failures).
- Never invent APIs, fields, keys, credentials, or command results.
- Do not log URLs, headers, bodies, tokens, notification payloads, personal
  data, queue plaintext, encryption material, or identifiers. Diagnostics must
  be debug-only and structurally redacted.
- Offline writes require an authenticated owner scope and authenticated
  encryption; session termination clears or isolates every user-scoped store.
- Use Photo Picker/image-picker behavior without broad Android storage access.
- A real release remains blocked until signing, backend, Firebase/notifications,
  Maps, deep links, and physical-device journeys are verified for that product.

## Identity and native parity

- The reusable identity is `flutter_base` / `Flutter Base`; Android and iOS
  production IDs are `com.flutter.newproject`, with a `.dev`
  suffix for development. A derived app must replace both platforms in the same change.
- Every native change must verify Android and iOS IDs, display names, flavors,
  launcher/AppIcon, native splash, signing, deep links, APNs, and store setup.
- Configure separate Android/iOS Firebase and Maps sources for development and
  production; never commit real keys or service files.

## Local commands

```bash
flutter analyze
flutter test
python3 .claude/guard/guard.py check
```

Generated source is reproduced with `dart run build_runner build` followed by
`dart run .claude/scripts/generate_locale_keys.dart`. Do not use the removed
`--delete-conflicting-outputs` build_runner option.

## Recurring mistakes to avoid (from QA across ~19 apps)

- **No tab/bottom-nav cache.** No `IndexedStack`/KeepAlive for main tabs; each selection rebuilds and reloads (local copy first, server when stale). Exactly one selected tab, one bottom nav.
- **Notifications are triggers, not truth.** FCM + `flutter_local_notifications` only (never awesome_notifications). If the open page concerns the same entity (scope + id), refresh it in place with `NotificationRefreshListener` (no new route, old data stays visible, no flicker); another entity only updates counters/lists; duplicates refresh once. Every type has a handler; block/delete ends the session to login; cold start routes once to the right page.
- **Refresh/loading.** Pull-to-refresh re-requests every call feeding the screen (also from empty/error) and keeps the data on screen; skeleton in the final card shape only when nothing is stored; separate initial/pagination/refresh/submit loading; pagination resets on refresh.
- **Writes.** Every write hits the API (no in-memory fake success); submit buttons are idempotent and respond on the first tap.
- **Forms.** Hints are labels ("يرجى إدخال …"), validation clears as soon as the value is valid, Arabic digits normalized, API-backed dropdown shows the loader on the arrow only.
- **Overlays** wrap their content (Figma height), never full page; Back is one step and keeps state; arrows correct in AR/EN via one shared widget.
- **No `setState`.** Use Cubit / `ValueNotifier` + `ValueListenableBuilder`.
- **Network log.** Debug request = red, response = green, secrets redacted.
- **Tests.** Do not read `lib/` source as text in tests; after `pumpWidget` with EasyLocalization give translations time (`tester.runAsync(Future.delayed(300ms))`); wait on the condition you assert (not on a proxy like `pendingCount == 0`); never rely on absolute ids/order of a singleton.
- **Verification.** Never trust an analyze/test result unless `pub get` succeeded and tests really ran; one analyze/test/build/device run at a time.

## Project, calls and maps

- Follow `.claude/rules/project.md`: new-project rename, relative imports,
  asset folders, tablet/iPad, feature shape.
- Calls in a request or design: `.claude/skills/calls-feature/SKILL.md`.
- Items on a map: `.claude/skills/map-feature/SKILL.md`.
Build every requirement on your own and test it.

## Rule library (red flag)

Before writing a feature, read the files that touch it under
`.claude/skills/base-architecture`, `base-ui`, `base-figma`, `base-rtl`,
`base-navigation`, `base-workflow` and `base-api`. Before it is done, run
`python3 .claude/guard/guard.py review <feature>` and check it against every
file. Every screen is also measured for performance:
`.claude/rules/performance.md`.
