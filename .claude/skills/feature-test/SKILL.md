---
name: feature-test
description: Test and close any feature before calling it done. Use on your own after building or changing a feature, and whenever the user asks to test, review or QA ("اعمل تست", "راجع الفيتشر", "قفّلها").
---

# Feature test

Work as a senior QA engineer and treat the project as going to production.
Never guess: if you cannot read the Figma node, take a screenshot of it; if that
fails too, stop and tell the user. Fix what you find, without over-engineering.

`requirements.json` lists the checks. Only those that fit the feature apply;
`verify.py` reads the code to decide which.

Testing is part of building, not a step for later: check against these rules
while you write, then review and test the whole feature. **Do not start the next
feature until this one passes.** If something blocks it (no backend, no design,
no device), say what, and let the user decide whether to move on.

## Once per project, before the first feature

- Each package with native setup (Firebase and others) is wired in Android and
  iOS from its current official docs, and the app starts on both.
- The native splash is set on both platforms. After it: home when a session is
  restored, otherwise intro, login or what this project's flow says. A
  notification that opened the app is handled here.

## Each feature

1. Read the design and the endpoints. Call every endpoint before wiring it and
   write `test/features/<feature>/backend-report.md`: what works, what is
   missing or extra, pagination, errors. The user sends it to the backend.
2. Match the design to the last detail (`.claude/rules/red-flags.md` 1):
   direction, colours, borders, radii, spacing, font sizes, icons (export the
   missing ones from Figma).
3. Run `python3 .claude/skills/feature-test/verify.py <feature>` to see what
   applies, then test each id. Name tests with it:
   `testWidgets('[F02-01] the last field stays above the keyboard', ...)`.
   The test must assert that behaviour.
4. Per screen: `guard.py visual`, `guard.py devices`, `guard.py perf`.
5. Done only when `verify.py` and `guard.py check` pass. Report what is blocked,
   every n/a with its reason, and what was not seen on a device.

## How to build what the checks ask

- Confirmations that call a request: `showConfirmDialog`. Results:
  `successDialog` or a dialog with the failure message.
- Keyboard: a scrolling form, `resizeToAvoidBottomInset`, `DefaultTextField`
  (`scrollPadding`), sheets through `showDefaultBottomSheet`.
- Pictures: `CachedImage` or `AppMedia`; replace
  `assets/svg/base_svg/app_logo.svg` with the project's logo.
- Names: `Validators.validateName`. Dates: pass `firstDate` and `lastDate`.
- Notifications: `.claude/skills/base-architecture/rules/notifications.md`.

## Evidence file

`test/features/<feature>/feature_evidence.json`:

```json
{"contains": ["payment"],
 "evidence": {"F12-02": {"screenshot": "test/features/orders/evidence/pay.png"}},
 "na": {"F07-02": "this list has add and delete only, the API has no edit"}}
```

`contains` adds content the code search missed. `na` needs a real reason and is
never accepted for checks that apply to every feature.
