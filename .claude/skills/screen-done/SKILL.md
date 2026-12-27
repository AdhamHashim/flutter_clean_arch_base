---
name: screen-done
description: The method that takes any screen from design to done - reuse, state, Figma match, iPhone and iPad in Arabic and English, review, performance, report. Use on your own for every new or changed screen.
---

# screen-done

The standards are the table in `.claude/rules/screen-checklist.md`. This is how
to meet them, in order. Fix a failure, then repeat that step.

## Before writing

1. Read the Figma frame. No design: ask.
2. Read `.claude/rules/reuse-catalog.md`. For each element in the frame, name the
   shared widget that covers it. A different look is a restyle or a variant of
   that widget, never a copy in the feature.
3. Pick the cubit and view from the table in `.claude/rules/state.md`.
4. Copy the shape of `.claude/skills/flutter-base-production/feature-template/`.
5. Read the `.claude/skills/base-*` files that touch the screen.

## While writing

6. Add the screen to `test/responsive/screens_responsive_test.dart` with mocked
   data and the text that proves the data showed.
7. Add tests for success, failure, empty and the screen's actions.

## Check on the machine

8. `dart format` the changed files, then `flutter analyze` and `flutter test`,
   one at a time.
9. Run the development flavor on an iPhone simulator:

   ```bash
   flutter run --flavor development --dart-define-from-file=env/development.env -t lib/main/main_development.dart -d <simulator id>
   ```

   Open the screen with the same data, language and theme as the frame, then
   compare and fix until it matches:

   ```bash
   python3 .claude/guard/guard.py visual --screen <name> --design <figma.png> --covers <files>
   ```

10. Screenshot and look at each of these. Include empty, error and loading where
    they can be reached, the keyboard open on forms, and every sheet and dialog.

    | Device | Arabic | English |
    | --- | --- | --- |
    | iPhone | required | required |
    | iPad portrait | required | required |
    | iPad landscape | required | required |

    `xcrun simctl io <simulator id> screenshot <file.png>` takes the picture.
    Change language with the app's own switch. Look for overflow, clipped text,
    wrong side or arrow direction, content stretched across the iPad, and
    anything under the notch or home indicator. Then record the four portrait
    shots:

    ```bash
    python3 .claude/guard/guard.py devices --screen <screen_file_name> --iphone-ar a.png --iphone-en b.png --ipad-ar c.png --ipad-en d.png
    ```

## Finish

11. `python3 .claude/guard/guard.py review <feature>` and check the screen
    against every file it lists.
12. Measure on a physical device and review in DevTools:
    `.claude/rules/performance.md`.
13. When the feature's screens are done, `.claude/skills/feature-test/SKILL.md`,
    then `python3 .claude/guard/guard.py check`.

## Report

Say for each of the eight standards: passed with its proof, or NOT VERIFIED /
NOT MEASURED with the reason. Include the visual score, any mask, every remaining
difference and where the screenshots are.
