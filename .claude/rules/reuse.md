# Red flag 8: reuse what the base already has

Before building any widget, helper, extension or service, read
`.claude/rules/reuse-catalog.md` (every shared piece, generated from the code).

1. **It exists:** use it.
2. **The design looks different:** this covers everything in
   `lib/src/core/widgets/`, whatever the design shows (buttons, sliders, fields,
   dialogs, sheets, avatars, navigation bar, empty states, prices and the rest):
   restyle the shared widget to match the project's design, so every screen gets
   the new look from one place. Do not build another one in the feature.
   - A look shared by the whole project goes in the theme
     (`lib/src/config/themes/`) or the tokens (colours, sizes, fonts).
   - A property the widget cannot take yet becomes a parameter on it.
   - Keep what it already does: RTL, tablet layout, loading, duplicate-tap
     guard, keyboard and screen-reader support, its tests.
3. **One design needs two styles of the same widget:** add a variant to it
   (like `AppButtonVariant`), not a second widget.
4. **Dialogs and sheets** are shown with the shared function; the widget that
   fills one is named `...Body`, never `...Dialog` or `...Sheet`.
5. **It really does not exist:** build it in `lib/src/core/widgets/` when more
   than one feature can use it, with a `///` line saying when to use it, then
   run `python3 .claude/scripts/widget_catalog.py`.

Unused shared widgets are not clutter: new projects draw on them. Delete one
only when the owner asks.

The guard refuses: a raw Flutter widget in a feature where the base has its own,
a feature widget that rebuilds a shared one (named like any of them and never
using it), a shared widget the check does not know yet, and a stale catalog.
