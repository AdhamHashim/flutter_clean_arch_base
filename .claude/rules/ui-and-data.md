# UI, design handoff and data safety rules

Active rules. They restore, in short form, project conventions that were only in
the archived legacy skills. `AGENTS.md` and current source win on conflict.

## RTL and localization

- Arabic and English are both supported. Never force `TextDirection.rtl` on a
  screen, sheet or dialog; direction comes from the active locale. Use
  `Directionality` only around a single run that needs its own direction, such
  as a phone number or code.
- Use directional APIs: `EdgeInsetsDirectional`, `AlignmentDirectional`,
  `PositionedDirectional`, `TextAlign.start`/`end`, `paddingStart`/`marginStart`.
  Do not use left/right variants.
- In an RTL `Row` the first child is on the right. Check direction-sensitive
  icons (back, arrows, chevrons) in both languages.
- Every user-facing string goes in both `assets/translations/ar.json` and
  `en.json`, then run `dart run .claude/scripts/generate_locale_keys.dart`.

## Reading Figma

- Read the node and take a screenshot before writing UI. If Figma cannot be
  read, say so and stop; do not guess the design.
- The screenshot is the truth for which side each element is on. Keep the child
  order as read, compare the result with the screenshot, and reverse it only if
  the result is mirrored.
- Font size: 13 or smaller stays as designed; 14 to 18 is reduced by 1 or 2;
  20 or larger is reduced by 2.
- Font weight: match the Figma number with the `TextStyle` extension (400
  `.regular`, 500 `.medium`, 600 `.semiBold`, 700 `.bold`). `FontWeightManager`
  names map to different numbers, so do not pick from it by name.
- Use the existing colors, spacing, radii and canonical widgets. Add a token
  only when no existing one matches.

## Icons

- Use exported assets through `AppAssets` and `IconWidget`, not Material
  `Icons.*`, when the design provides an icon. Ask for a missing asset.
- If the asset already includes its color, background or border, use it as it
  is: no `color:` and no decorated `Container` around it.
- Pass `color:` only to a single-color icon that must follow the theme or state.
- A tappable icon needs a semantic label and a 48dp target.

## Entity and parsing safety

- Parse in `data/` models, not in domain entities.
- Read payloads with the `JsonGetters` extension
  (`core/shared/extensions/json_extensions.dart`): `getInt`, `getString`,
  `getBool`, `getDouble`, `getList`, `getObject`, `getObjectList`. No `as` casts
  or `int.parse` on backend values.
- Unknown enum values map to an explicit fallback instead of throwing.
- Give an entity an `initial()` factory when a skeleton needs placeholder data.
- A safe fallback must not hide a broken contract: a missing required id or an
  unexpected response shape is a parse failure.
