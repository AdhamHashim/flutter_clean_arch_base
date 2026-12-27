# Project rules (always on)

## New project from this base
When `pubspec.yaml` still says `flutter_base` in a folder that is not the base,
run this before anything else, without being asked:

```bash
python3 .claude/scripts/new_project.py --description "<what the app does>"
```

It takes the name from the folder (`--name` overrides it), updates `name` and
`description`, and rewrites `package:` imports in tests and templates.

## Imports
- Inside `lib/`, the app's own files are imported relatively (`../../x.dart`),
  never with `package:<app>/`.
- Files outside `lib/` (tests) use `package:<app>/`; the script above renames them.

## Assets
`pubspec.yaml` declares folders (`assets/lottie/`), never single files. Each
subfolder needs its own line. Delete files the app stops using.

## Tablet and iPad
Every screen works on phones, tablets and iPad, in AR and EN, both ways up.
- Use `AppPageShell`, `AppContentBound`, `AppAdaptiveList`, `AppBreakpoints`.
- Decide by window width (`context.windowSizeClass`), never by device model.
- Add every new `*Screen` to `test/responsive/screens_responsive_test.dart`.
- Every new or changed screen is shot on an iPhone and an iPad simulator in AR
  and EN, then recorded (checked when the agent finishes, and in CI):
  `python3 .claude/guard/guard.py devices --screen <screen_file_name>
  --iphone-ar A.png --iphone-en B.png --ipad-ar C.png --ipad-en D.png`.
  Take each with `xcrun simctl io <udid> screenshot file.png`, open all four and
  fix what is wrong before recording.

## Feature shape
Copy `.claude/skills/flutter-base-production/feature-template/` (a complete
feature with its tests). Replace its names; do not ship it.

## Money
Saudi riyal amounts are shown with `RiyalPriceText` (the official symbol).

## Flavors and keys

- Exactly two flavors in every project: `development` and `production`.
- No key, secret or token is written in the project: not in Dart, the Android
  manifest or Gradle files, `Info.plist`, Xcode settings or CI files.
- Values live in `env/<flavor>.env` (git-ignored); `env/<flavor>.env.example`
  lists the names with empty values. Run and build with
  `--dart-define-from-file=env/<flavor>.env`, read with
  `String.fromEnvironment`.
- A key the native side needs (Google Maps) is read from the same file: Android
  through `manifestPlaceholders` in `build.gradle.kts`, iOS through a
  git-ignored `.xcconfig` generated from it.
- A built app can be unpacked: secret keys belong on the backend, and keys that
  must be in the app are restricted to the app id and signing certificate.

## Testing a feature
After building or changing a feature, follow `.claude/skills/feature-test/SKILL.md`
without being asked, as part of building it: the next feature does not start
until this one passes, unless the user says so. It picks the checks that fit what the feature contains and
`python3 .claude/skills/feature-test/verify.py <feature>` must pass (checked when
the agent finishes, and in CI).

## Confirmations and pictures
- A confirmation that calls a request is `showConfirmDialog`, never a dialog that
  closes before the request ends.
- A new project replaces `assets/svg/base_svg/app_logo.svg` with its logo; it is
  what a picture that fails to load shows.
