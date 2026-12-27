---
name: map-feature
description: Show items on a map (pins, price markers, cards, clustering) in a project made from this base. Use on your own whenever a request or design has a map with items ("خريطة", "على الماب"), without being asked.
---

# Map feature

`MAP_CARDS_CLUSTERING_GUIDE.md` and its isolate approach are the basis. `template/`
is that guide already fixed and tested: copy it, do not rewrite it.

## Order of authority
1. What the user says for this project.
2. The **latest official docs** of the map platform, read now (API, versions, keys,
   store rules).
3. This folder's guide and template.
4. This base's rules. Never broken.

## Steps
1. Inputs: provider (Google Maps unless said otherwise), what each pin shows, what a
   tap does, API keys per flavor (never committed), the design.
2. Read the current docs and record url and date in
   `test/features/map/map_evidence.json` under `docs`, and in
   `.claude/integrations.json` for the new package.
3. Add the package (`google_maps_flutter`), copy `template/lib` and `template/test`
   into the project, and replace `package:flutter_base/` with the app's name.
   Set the keys per flavor for Android and iOS.
4. Build the screen on `MapItemsController` and `MapItemsView`; design tokens for
   pin colors and sizes.
5. Verify every id in `requirements.json`: tests keep the id in their name; device
   proofs go in the same evidence file, shaped as in the calls skill.
6. Done only when `flutter analyze`, `python3 .claude/guard/guard.py check` and
   `python3 .claude/skills/map-feature/verify.py` all pass. Report what is blocked
   or not tried on a real device.
