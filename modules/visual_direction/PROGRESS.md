# PROGRESS — modules/visual_direction

## TASK-ART-009 — Approved Visual Overhaul (branch `claude/visual-overhaul-0.4.3`, from `claude/visual-direction-0.4.2`)

Owner's decision: B (Detailed Fantasy) is the main style, C (Abyss Fantasy) a selectable style, A archived.
Priority if limits run short: house flicker → see-through → trees → B/C styles → talent filter.

| Stage | Status | Notes |
|---|---|---|
| 009C occlusion / flicker | **done** (sandbox-verified, not yet on device) | see below |
| 009B tree overhaul | next | |
| 009A B/C independent of quality, Auto C at night, smooth transitions | pending | |
| 009D talent filter + 12 tracks + large-graph performance | pending | |
| 009E/F/G rework stage 1, perf, Visual Preview v2 APK, docs, PR | pending | |

### 009C — what was found (evidence, sandbox; not a proof of the device cause)

`tests/vd_flicker_probe.gd` (headless) replays hero routes around the house and the forge and lists
coplanar front faces in the building meshes.

* Old 0.4.2 logic (axis-aligned box of the whole building incl. lantern, step stone, barrel,
  woodpile and eaves, grown by 0.2 m): with the hero **in front of** the house (fully visible) the
  whole house dithered to 70 % (91/91 frames on "along the wall"); walking back and forth at the
  front switched it on/off **20 times in 91 frames** — matches "the house blinks on approach".
  The dither then covered the entire house, not the part over the hero.
* Coplanar overlapping faces (z-fighting candidates): house 216 pairs / 0.64 m² (foundation top vs
  stone bands), forge 34, garden 41, dock 32. After the fix the house has 204 (exact duplicates
  removed, foundation core lowered); the rest are small overlaps between separate parts.
* The earlier note "the forge never fades" was a probe error (the probe always read the house).

### 009C — fix

* `core/vd_occlusion.gd` (VDOcclusion): rays camera → hero chest and head against a tight oriented
  box (walls + roof only) per building, sphere + capsule per tree; hysteresis (on after 0.12 s, off
  after 0.35 s); amount eases at 3.2/s. Roof hides smoothly while the hero is inside the footprint.
  Nothing is ever scaled; small things are never registered. Orthogonal cameras supported.
* Shaders (`vd_cut` in `vd_common.gdshaderinc`): only a soft screen circle around the hero is cut,
  and only fragments nearer to the camera than the hero; everything else stays opaque.
* `VDMesh.dedupe()` drops exact duplicate triangles when a mesh is committed.
* New probe results (fixed 60 Hz steps): house approach front / walk past / along the wall / zigzag
  at the front: **0 occluding frames, 0 toggles**; behind / close behind: 1 toggle, smooth fade to
  1.0 with no jump > 0.2 per frame; forge far / close behind: 1 toggle each.
* Screenshot: `docs/screenshots/occlusion_before_after.jpg` (left off, right on: house behind,
  inside, forge behind).
* Tests: `vd_test_runner.gd` 264 checks, 0 failed (8 new occlusion checks).
* Not verified on a device: dither shimmer at render scale < 1 (4×4 Bayer) is still possible on
  the phone; to check in Visual Preview v2.

---

# TASK-ART-008 Grand RPG Visual Direction (previous stage)

Branch: `claude/visual-direction-0.4.2` (from `claude/interface-weapon-library`, which contains all
earlier libraries: visual, character, underground, ocean, benchmark, interface, weapon WIP).
Status: **prototypes complete — stopped, waiting for the owner's choice of art direction.**
No mass rework of existing models was started (as instructed).

## Done

| Priority | Item | Where |
|---|---|---|
| 1 | One location in three styles A / B / C, same camera and objects; day / night | `world/`, `core/vd_style.gd` |
| 1 | Location content: hero (rabbit) with an axe, clearing, forest, rocks and boulders, lake, wooden house, small forge, garden, fishing dock + boat, burning and extinguished campfire, deer, dew slime | `world/vd_location.gd` |
| 1 | Four presets with visible differences, LOD, shared materials, MultiMesh, light budget, see-through fade of occluders only | `core/vd_quality.gd`, `core/vd_materials.gd` |
| 2 | Visual Preview app + Android APK in GitHub Actions artifacts | `app/`, `export/`, `tools/`, `.github/workflows/visual-preview.yml` |
| 3 | Mobile HUD (heart, bars, joystick, quick bar without text and fists slot, durability on slots, use / pick-up / context / dodge / block, inventory / build / book / settings) | `ui/` |
| 4 | Inventory, building mode, farming, character window | `menus/` |
| 5 | Tutorial overlay (one hint, holes for target and hero, arrow, progress, success, delay, no left strip) | `menus/vd_tutorial.gd`, `shaders/vd_spotlight.gdshader` |
| 6 | Talent trees (2 × 210 nodes, zoom, pan, search, filters, specializations, crossing links) | `menus/vd_talents.gd`, `menus/vd_talent_view.gd` |
| 7 | Creature concept gallery (6 concepts) | `world/vd_creatures.gd`, `menus/vd_creature_gallery.gd` |
| — | Screenshots, perf table, README, LICENSES | `docs/`, `README.md`, `LICENSES.md` |

Also fixed while building the app: the location's shaders no longer use `instance uniform`
(Compatibility buffer overflow with ~400 MultiMesh chunks, see README), and the abyss emission
no longer clips to white on LOW / MEDIUM (no glow there).

## Not done / out of scope

* Real Android measurements: not possible here (no device). The APK's diagnostics export is the
  way to get them; please send the report from the Pixel 10 Pro XL.
* The cause of the game's ULTRA crash is not known (the game is Codex's code; not changed).
* Encyclopedia screen: only a toast in the preview (not in the priority list).
* Settings screen with appearance change: the preview's settings button opens the preview menu;
  an appearance editor was not made.
* Weapon library (TASK-ART-007) stays WIP on its branch; not used here except the hero's axe.
* No game mechanics; nothing integrated into the game.

## Files

All new files are in `modules/visual_direction/` plus `.github/workflows/visual-preview.yml`
(the APK build the task asked for; it only builds this module's standalone app on this branch).
No other directory, `project.godot`, README.md or AGENTS.md was changed.

## Test results (real)

* `tests/vd_test_runner.gd`, Godot 4.7.2 headless: **256 checks, 0 failed** (palettes, presets,
  mobile caps, no instance uniforms, icons, creature data, export preset package id and empty
  keystore fields, location build for 3 styles × LOW/ULTRA, light budget, deterministic rebuild,
  app parts, walkability, settings save, crash sentinel, every menu panel opens, quick-bar re-tap,
  diagnostics report keys and export).
* CI run 50850273535 (commit 2e8d1bb): success; tests in CI 257 checks, 0 failed; APK
  verified with apksigner (v2 + v3), package `org.lepusinanis.abyss.preview` 0.1.0 (1), no
  INTERNET permission, 30.5 MB artifact 17457099756. PR: #11 (base claude/interface-weapon-library).
* Screenshots: rendered with llvmpipe (software) at 1496×672, see `docs/screenshots/`.
* `tests/vd_perf.gd` on llvmpipe: table in README (relative only, not Android).
* Not tested: install and run on a phone; Windows export (preset exists, not built).

## Known issues

* Software-renderer frame times only rank presets; LOW ≈ 26 ms, ULTRA ≈ 190–250 ms on llvmpipe.
* `Documents/` export may be refused by Android scoped storage; the clipboard copy always works.
* CI builds without the `PREVIEW_DEBUG_KEYSTORE_*` secrets use a new key each time: uninstall the
  previous preview before installing a new build.
* The talent tree draws labels only above zoom 0.95 (by design); at the start zoom only shapes.
* The creature gallery uses the style chosen in the preview at the moment it is opened.

## Next step

**Owner**: install the APK, compare A / B / C (day and night, MEDIUM and HIGH), check the HUD and
menus on the phone, export diagnostics on every preset (especially ULTRA), and choose a style (or a
mix, e.g. "B's vegetation with A's colours, C only in the Abyss").

**Then (Claude or Codex)**:
1. Write the chosen style into `VDStyle` as the reference and remove the others from the app.
2. Start the approved rework library by library (nature first), keeping the old libraries until
   Codex has switched.
3. Turn the approved HUD / menus into game UI with Codex (signals → game systems).

## How to continue (Codex or Claude)

```sh
git fetch origin claude/visual-direction-0.4.2 && git checkout claude/visual-direction-0.4.2
# sandbox for tests and screenshots (outside the repo):
modules/visual_direction/tools/vd_assemble.sh /tmp/vd-build
godot --headless --path /tmp/vd-build --import
godot --headless --path /tmp/vd-build --script res://modules/visual_direction/tests/vd_test_runner.gd
xvfb-run godot --path /tmp/vd-build --rendering-driver opengl3 --resolution 1496x672 \
  --script res://modules/visual_direction/tests/vd_shot.gd -- --out=/tmp/shots --set=styles
xvfb-run godot --path /tmp/vd-build --rendering-driver opengl3 --resolution 1496x672 \
  --script res://modules/visual_direction/tests/vd_app_shot.gd -- --out=/tmp/shots --shots=hud,inventory
```

Tip: a GDScript parse error makes Godot wait in the debugger; run scripts with `< /dev/null` and a
`timeout`, and check scripts with `--check-only` first.
