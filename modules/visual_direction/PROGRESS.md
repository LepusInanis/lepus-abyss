# PROGRESS — modules/visual_direction

## TASK-ART-011 — World Graphics, Rendering & Mobile UI (branch `claude/world-graphics-ui-0.4.5`, from `claude/rpg-foundation-0.4.4`)

Ownership since 011: Character Studio owns characters / animals / monsters / weapons / gear;
Architecture owns buildings; Game Core owns logic. Here: world graphics, light, rendering
performance, HUD and menus. The old procedural models stay only as a fallback.

| Stage | Status | Notes |
|---|---|---|
| 011-1 night crash | **done in the sandbox**, device confirmation pending | `core/vd_shader_warmup.gd`, `docs/NIGHT_PERFORMANCE.md`, commit 934c1b8 |
| 011-2 touch scrolling | **done** | `ui/vd_touch_scroll.gd`, commit 394a91e |
| 011-3 talent tree | **done** | commit 2605b8d |
| 011-4 simpler interface | **done** (see below) | six main menus, HUD layout editor, drag and drop, activities |
| 011-5 world graphics, light contract, camera | **done** (see below) | ground, grass, water, 8 zones, atmosphere, lights at run time, cutaway |
| 011-6 contracts, docs, screenshots | **done** | `docs/INTEGRATION_011.md`, `docs/screenshots/*_011.jpg` |

### 011-4 — what changed

* HUD: no test bar, FPS or per-profession buttons. The old test sheet exists only in developer mode
  (Settings, or `--dev`). Position, size, opacity and left-handed layout: `ui/vd_hud_layout.gd`
  (data), `ui/vd_hud_editor.gd` (editor over the live HUD).
* Menus: Рюкзак, Персонаж, Строительство, Карта, Энциклопедия, Настройки; nested menus return to
  the parent and its tab. New: `menus/vd_settings.gd`, `vd_map.gd`, `vd_encyclopedia.gd`, `vd_journal.gd`.
* Backpack: 68 px cells, one bag at a time, finger / mouse drag (`ui/vd_item_drag.gd`), tap-tap kept.
  Loot: one / part / all / leave, refusal reasons on the row.
* Game inventory: `menus/vd_inv_remote.gd` shows snapshots and sends commands, never changes data itself.
* Stations: `menus/vd_activity.gd` gives forging, smelting, cooking and fishing their own hands-on
  view; `vd_activity_demo.gd` is DEMO logic for the preview only.
* Models: `creatures/vd_model_source.gd` takes Character Studio models through a provider and falls
  back to the old library; `ui/vd_model_view.gd` rotates and zooms them.

### 011-5 — what changed

* Ground: `world/vd_ground.gd` + new `vd_terrain.gdshader`. Layer weights instead of painted colours, so
  paths and shores have crisp organic edges on any mesh density. One RGBA detail texture (0.35 MB).
* Grass tufts carry the ground's colour; new cattails, ferns, lilies (every fourth reed clump became a
  lily: no more objects than before). Far grass sinks instead of dithering.
* Water: light web in the shallows, broken shore foam, travelling lines, sky at flat angles.
* Zones: `world/vd_zone.gd`, 8 data-only zones over shared models; density is capped at the forest's.
* `core/vd_atmosphere.gd`: sun, ambient, fog for the surface, dungeon, cave, tower, Abyss.
* `core/vd_light_budget.gd`: sources can be added, moved and removed while the game runs; 10 ready kinds.
* Cutaway: a clean circle instead of dither dots, shadows are never cut, walls keep their lower 0.9 m
  inside a building.

### 011 — results (sandbox: Linux, Godot 4.7.2, llvmpipe; not Android numbers)

* `tests/vd_test_runner.gd`: **2617 checks, 0 failed**, in the sandbox and in the assembled app project.
* Mobile caps, 1496×672, before (eebe380) -> after, median frame of 24, one run each: MEDIUM day 58 -> 55 ms,
  HIGH day 195 -> 178, HIGH night 195 -> 182, ULTRA night 249 -> 219. Draw calls 221 -> 223 (HIGH day),
  triangles 394k -> 378k, video memory +0.5 MB. These only rank the two versions on this machine.
* Touch input was simulated. The Studio adapter was tried by hand with `studio/glb` of ea86e02 (human,
  lepus, deer shown); those files are not copied here.

### Known issues / limits (011)

* **The night crash is not confirmed as fixed on the phone.** The preview 0.4.0 (code 5) is the diagnostic
  build: Settings -> Диагностика -> night test, then the report.
* The preview APK is signed with a disposable key unless PREVIEW_DEBUG_KEYSTORE_* secrets exist: remove the
  old preview before installing.
* Zones are shown on small patches; no zone is placed in a real world yet. Rock and earth patterns stretch on
  steep slopes (the texture is projected from above).
* `limit_grams` and the command names of `VDInvRemote` are a proposal for Game Core, not an agreed contract.
* `VDCreator` still builds the old `VDHero`: Character Studio has no list of appearance options yet.
* A headless run ends with one leaked CanvasItem warning in the section `menus`; the cause was not found.
* Fishing has its view (`VDActivity`), but no screen of the preview opens it.

### Next subtask and how to continue (Claude or Codex)

1. Owner: run the night test of 0.4.0 on the Pixel and send the report. If it still closes, start from
   `docs/NIGHT_PERFORMANCE.md` and the `last_failure` of the session log.
2. Game Core: adopt in the order of `docs/INTEGRATION_011.md` section 1 (warm-up and light budget first).
3. Agree on the inventory commands; then connect `VDBags` / `VDLoot` to the game.
4. Repeat the Studio adapter check with C03 71c774d or later.

## TASK-ART-010 — Character, Inventory & RPG Visual Foundation (branch `claude/rpg-foundation-0.4.4`, from `claude/visual-overhaul-0.4.3`)

Owner's addendum (priority): v2 on a Pixel 10 Pro XL drops to ~5 FPS in the evening / at night on
HIGH / ULTRA and then closes. Fix it first; add crash-surviving diagnostics; one comprehensive
Visual Preview v3.

| Stage | Status | Notes |
|---|---|---|
| 010-0 night performance + crash diagnostics | **done in the sandbox**, device confirmation pending (v3) | `docs/NIGHT_PERFORMANCE.md` |
| 010-1 nature + buildings | flora stage 1 **done** (bushes, stumps, logs, rocks, boulders, flowers, mushrooms); buildings / ground / water detail **not done** in 010 (deferred: the limit went to the stages the owner listed after it) | commit 6679d53 |
| 010-3 bags, armour, weapons on all races | **done**: `heroes/vd_gear.gd`, `VDHero.wear / set_weapons` | `gear_kits.jpg` |
| 010-2 races Lepus / Human / Draconid + creator | models **done (first pass)**: `heroes/vd_races.gd` (race defs, rigs, options, sockets), `heroes/vd_hero_builder.gd` (3 LODs, LOD0 5.2–6.5k tris), `heroes/vd_hero_anims.gd` (all 18 character-library clips retargeted), `heroes/vd_hero.gd` (CLCharacter-based node, sockets); creator **done**: `menus/vd_creator.gd` | `heroes_races_*.jpg`, `creator_*.jpg` |
| 010-4 physical inventory + loot UI (TASK-013 shapes) | **done** (demo data): `menus/vd_bags.gd`, `menus/vd_loot.gd`, `menus/vd_inv_model.gd`, 33 icons | `ui_bags.jpg`, `ui_loot_*.jpg` |
| 010-5 character menu (8 tabs) + profession stations | **done** (demo data): `menus/vd_character.gd`, `menus/vd_station.gd` | `ui_character_*.jpg`, `ui_station_*.jpg` |
| 010-6 bestiary (known facts only) + deer variants; talents naturalist / hunter / butchering | **done** (demo data): `menus/vd_bestiary.gd`, `creatures/*`, 3 talent directions | `ui_bestiary*.jpg`, `deer_variants.jpg`, `ui_talents_hunter.jpg` |
| 010-7 optimisation, contracts, Visual Preview v3 APK, PR | **done in the sandbox**: world frozen behind full-screen menus, `docs/INTEGRATION_010.md`, version 0.3.0 / code 4; APK through Actions (link in the PR) | |

### 010-0 — results (real, sandbox: Linux, Godot 4.7.2, Compatibility on llvmpipe; ratios only)

* `tests/vd_night_probe.gd`, v2 code path, HIGH: day 187 ms; evening 251 ms (MSAA + glow off: 115);
  night 240 ms (MSAA + glow off: 155). Glow adds intermediate render buffers (+9 MB texture memory
  at 1496×672, more with MSAA) that stay allocated; video memory 37.9 → 45.5 MB over time
  changes. Nodes / resources / objects do **not** grow on time changes.
* After the fix with mobile caps (`--mobile`): HIGH day 213 / evening 204 / night 200 ms; ULTRA
  221 / 223 / 235 ms; video memory constant (37.9 MB HIGH, 38.5 MB ULTRA). ULTRA night draw calls
  333 → 268 after the moon direction change (day 258).
* App run in the sandbox: «Ночной тест» completes all 8 steps and restores the settings; the
  session log survives a forced kill (`OS.kill`) and the next start reports «Прошлый запуск …
  завершился аварийно» with the last sample and event.
* `tests/vd_test_runner.gd`: **1389 checks, 0 failed** (new: mobile glow policy, light caps,
  pools / halos per source, light range / layer, focus assignment, 60 time changes without
  accumulation, overrides without rebuild, session log abnormal / clean exit).
* No FPS figure is claimed for the phone.

### 010-0 — changed files

`core/vd_light_budget.gd` (new), `shaders/vd_light_fake.gdshader` (new), `app/vd_session_log.gd`
(new), `app/vd_night_test.gd` (new), `core/vd_quality.gd` (mobile glow off, omni caps, overrides,
simulate_mobile), `world/vd_location.gd` (budget instead of fixed lights, small-plants layer,
exposure lift), `core/vd_style.gd` (night moon yaw B / C), `app/vd_preview.gd` (session log, auto
safe mode, night test panel, export, v3 label), `app/vd_diagnostics.gd` (text report),
`tests/vd_night_probe.gd` (new), `tests/vd_shot.gd` (`--mobile`), `tests/vd_test_runner.gd`,
`docs/NIGHT_PERFORMANCE.md`, `docs/perf_night_llvmpipe_{desktop,v3mobile}_HIGH.json`, export version 0.3.0-night.1 / code 3, `.github/workflows/visual-preview.yml` (push trigger for this branch),
`docs/screenshots/night_v2_vs_v3_mobile.jpg`, README.

### Known issues / limits (010)

* The phone's cause is a hypothesis (glow + MSAA intermediate buffers and per-pixel point lights
  on top of an already full HIGH / ULTRA frame); the night test on the phone must confirm it.
* Without post glow, the mobile evening / night is slightly darker and crisper than v2
  (exposure lift and halos compensate; see the comparison screenshot).
* Light pools are flat quads: on steep ground they can cut into the slope; fine for the location,
  for terrain with cliffs use a projected decal later.
* Android does not let the app read crash logs; the session log is the only post-mortem source.

### 010-2 — races (results)

* Triangles LOD0 / 1 / 2: Lepus 6490 / 3172 / 1279, Human 5404 / 2606 / 1237, Draconid
  5151 / 2642 / 1171 (budget 12000 / 4800 / 1800). One surface, shared CL body material.
* Same bone names as CLHumanoid (+ tail_2..4 for the Draconid): `VDHeroAnims` rebuilds every
  character-library clip per rig, scales hip / root position keys by hip height (sit, rest,
  sleep, bob), drives the extra tail bones. Tools from CLTools work in the right hand.
* Appearance (TASK-013 draft keys): height, build, face, eyes, covering (skin / fur / scales),
  hair + hair colour (human), ears (lepus: upright / lop / folded / short), horns + crest
  (draconid), markings, outfit, seed. No racial bonuses.
* Tests: 1426 checks, 0 failed (rig bones, budgets, weights, height, all clips, sit
  retarget, determinism, tail tracks, VDHero LODs / tools / sockets).
* Honest state: a clear step up from the chibi traveller (natural proportions, faces with
  lids / irises / brows, fingers at LOD0) but still a procedural first pass: no textures, simple
  cloth. Needs the owner's look on the phone before more detail.

### 010-2 — character creator (results)

* `menus/vd_creator.gd` (VDCreator, a VDMenu): studio SubViewport with a rotatable VDHero
  (drag), animation chips (stance, walk, run, chop, build, wave, sit) and a face close-up; race
  cards; height / build sliders; colour swatches (covering, eyes, hair colour) and chips for the
  other `VDRaces.OPTIONS` rows; demo outfits; Random / Reset / Apply. Build changes rebuild
  after 0.12 s (debounce); height only scales the node.
* Apply -> `VDPreview.apply_hero_look(look)` -> `VDLocation.set_hero_look(look)`: the hero of the
  demo location is rebuilt in place (keeps tool, position, camera target); saved in
  `user://preview.cfg` [hero] look and restored at start. The location hero is now a `VDHero`
  (default Lepus) instead of the character-library traveller.
* Menu entry "Создание персонажа" (`PANELS.creator`). No racial bonuses shown (not approved).
* Fixed on the way: the Draconid chest opening read as a purple stain with dark coverings
  (vertex-colour resolution) — removed; creator rim light neutral.
* Tests: 1434 checks, 0 failed (+ creator: opens, race switch, option rebuild, animation preview,
  apply to the location hero, saved, tool kept). Screenshots: `docs/screenshots/creator_races.jpg`,
  `creator_lepus.jpg` (`tests/vd_creator_shot.gd`).

### 010-3 — bags, armour, weapons (results)

* `heroes/vd_gear.gd` (VDGear): item defs in the TASK-013 shape (`bag.field` in slot `back`,
  bag kinds backpack / belt / extra / profession, slots, max grams, accepted categories — DEMO
  numbers); 9 bags (field and frame backpacks, belt pouch, belt satchel, shoulder satchel,
  herbalist bag, fishing creel, tool roll, hip quiver) and 9 armour pieces (hood, iron helmet,
  leather / iron pauldrons, leather / iron cuirass, bracers, greaves, cloak). Fitted to race
  width, build and skull from the body profile; skinned to the hero rig (straps, cuirass and
  cloak bend with the torso); everything worn merged into one mesh per LOD (2 LODs, cached).
* Race checks from the TASK-013 brief: horns through helmet / hood openings with rims, lepus
  ears through ear slits, the draconid tail through a cloak slit, shield and 2h weapons on the
  back moved out over a backpack, belt bags at the hips.
* Weapons: 9 defs from `modules/weapon_library` (sword, dagger, club, battle axe, hammer, spear,
  bow, two shields), stowed by class (1h on the left hip, others / shield on the back) or drawn
  (main hand; shield and bow in the left hand). `VDHero.wear / set_weapons / draw_weapons`;
  gear and weapons survive race rebuilds.
* Creator: demo kits (Путник, Воин, Охотник, Натуралист, Рыбак, Ремесленник) and "weapons in
  hand"; the location hero wears the chosen kit (saved, default Путник).
* **Bug fixed (affects LOD switching on any device):** the hero's LOD meshes had different AABBs,
  and visibility ranges measure the distance to each instance's AABB centre, so right at a LOD
  boundary both LODs could be hidden and the body vanished (seen in the gear gallery at 8.6 m).
  All hero LODs and gear now share one `custom_aabb`.
* LOD0 triangles of the kits: traveller 1300, warrior 1274, hunter 816, naturalist 1282,
  angler 448, crafter 560.
* Tests: 1541 checks, 0 failed (+ every item × race at both LODs: triangles, LOD order, skin
  weights; kit budgets; normalize; grams; cache; defs; hero gear meshes, shared AABB, stowed /
  drawn weapons, rebuild). Screenshot `docs/screenshots/gear_kits.jpg` (front / back / drawn).
* Limitations: drawn weapons use the idle arm pose (no combat clips yet — the weapon library's
  combat animations are unverified WIP); no cloth simulation; no textures.

### 010-4 — physical inventory and loot (results)

* `menus/vd_inv_model.gd` (VDInvModel): DEMO model in the TASK-013 snapshot shape; demo rules
  only to show results: accepted categories, no bags in bags, bag weight limits, carry limit
  40 kg (demo), stacks of one batch (def + quality), split = exactly one new ID, sort keeps IDs,
  hotbar follows the surviving ID on merge, a full bag cannot come off, loot fills partial
  stacks first then free slots (matching profession bag → backpack → extra → belt).
* `menus/vd_bags.gd` (menu "Рюкзак и сумки", replaces the 0.2 grid in the preview; the old
  `menus/vd_inventory.gd` stays as archive) and `menus/vd_loot.gd` (menu "Добыча"): see README.
  Both share the app's model, so loot lands in the bags shown by the inventory.
* 33 new icons from the real models (`tools/vd_icon_bake.gd` → `ui/icons/`): 9 bags, 9 armour
  pieces, 9 weapons, hide, antler, bone, sinew, fox pelt, feather. `VDUI.icon` checks them first.
* Tests: 1594 checks, 0 failed (+ demo mass, unique IDs, valid slots, refusals with reasons,
  split / merge / hotbar, batches, sort, unequip, take one / part / all / carry limit, snapshot,
  own icons; both panels open in the app). Screenshots: `ui_bags.jpg`, `ui_loot_butcher.jpg`,
  `ui_loot_chest.jpg`, `icons_010.jpg` (`tests/vd_inventory_shot.gd`).
* Limitations: no drag and drop (tap to select, tap the target); bag models and grids are not
  linked to the hero's worn kit in the preview (the inventory demo has its own bag set).

### 010-5 — character menu and profession stations (results)

* `menus/vd_character.gd` rewritten to the 8 tabs of the brief, with a header (level ring, XP,
  free talent / attribute points, "Внешность — в настройках") on every tab. Practical skills
  are progress rows with "Растёт: …" (how they grow) and an explicit note that they are not
  abilities. Equipment tab renders the hero (VDHero, look and kit from the app) in its own
  SubViewport, drag to rotate. Reputation shows met factions only, unknown ones as "???".
* `menus/vd_station.gd` (VDStation): 8 professions, 3 stations, 15 demo recipes; `reason(r)`
  returns the first blocking reason (station, skill, tool, missing ingredients with have/need);
  `craft_now(id)` consumes and gives through VDInvModel (`count_of`, `consume` added). The
  preview opens the smithy at the forge and cooking at the campfire; the workbench is in the
  prototype list. `tests/vd_app_shot.gd` takes `panel:tab` shots.
* 10 new icons in `tools/vd_icon_bake.gd` (43 own icons in total).
* Tests: 1645 checks, 0 failed (+ station coverage, recipe catalog consistency, every refusal
  kind, craft consumes and gives). Screenshots: `ui_character_gear.jpg`,
  `ui_character_skills.jpg`, `ui_station_smithy.jpg`, `ui_station_workbench.jpg`,
  `ui_station_campfire.jpg`.

### 010-6 — bestiary, creature variants, talent directions (results)

* `creatures/vd_creature_variants.gd` (VDCreatureVariants) + `creatures/vd_variant_animal.gd`
  (VDVariantAnimal extends CLAnimal): 5 deer variants built from the character-library deer
  without touching it — vertex recolour (albino, old, moon, elite) and reusable features
  (pink eyes, grey muzzle, neck ruff, crown / branch antlers, moon tips with a faint glow,
  back spots, bark plates, scar marks) added to the same builder, so 1 surface per LOD; shared
  rig and animation library; one AABB for the 3 LODs; meshes cached per variant and LOD.
* `creatures/vd_bestiary_data.gd` (DEMO knowledge of 9 creatures) and `menus/vd_bestiary.gd`
  (panel "Бестиарий"); the concept gallery is now listed as "Галерея моделей (инструмент
  разработчика)".
* Talent catalog: 15 directions; naturalist (hex), hunter (radial), butchering (columns).
* Tests: 1970 checks, 0 failed (+ variants: one surface, LOD order, caching, pairwise
  difference, CLAnimal API, shared AABB; bestiary: unknown facts absent, search over known
  only, loot ids in the catalog; the 3 new directions build valid acyclic graphs).
  Screenshots: `deer_variants.jpg` (tests/vd_variant_shot.gd), `ui_bestiary.jpg`,
  `ui_bestiary_unknown.jpg`, `ui_talents_hunter.jpg`.
* Limitations: variants exist for the deer only (the system takes any quadruped); the map
  link is a toast (the prototype has no map); colours were tuned under the studio light.

### 010-7 — optimisation and contracts (results)

* Full-screen menus no longer draw the world underneath: `VDPreview._freeze_world` keeps the
  last world frame as a half-size RGB backdrop and sets `Viewport.disable_3d` while a menu
  that does not allow movement is open (building / farming keep the live world).
  Sandbox, 1496×672, llvmpipe — draw calls / primitives with the menu open, before → after:
  bestiary 333 / 412k → 109 / 15.5k; character (equipment) 334 / 430k → 110 / 34k;
  smithy 268 / 400k → 44 / 4k; inventory 433 / 417k → 209 / 20k; loot 255 / 399k → 31 / 3k.
  Not an Android measurement.
* `docs/INTEGRATION_010.md`: contracts for Codex (light budget, session log, heroes and gear,
  inventory commands and reasons, character / station data, bestiary knowledge, variants,
  talents, measured triangle budgets).
* `export/*.in`: 0.3.0 / code 4, same package `org.lepusinanis.abyss.preview`.
* Tests: 1998 checks, 0 failed (+ world frozen only behind full-screen menus and restored).
* CI fix: since stage 3 (gear uses `WeaponLibrary`), the Actions smoke test failed because
  `tools/vd_assemble.sh` did not copy `modules/weapon_library`; it now does. Verified by
  assembling the CI build directory locally and running the test runner there (1998 / 0).

### Known issues / limits (whole 010)

* Races, creator, gear, bags and creature variants are a procedural first pass: owner review
  needed before more content is built on them; no textures, no cloth simulation.
* Drawn weapons use the idle arm pose (the weapon library's combat clips are not verified).
* All inventory, loot, recipe, skill, reputation, bestiary and talent values are demo data;
  rules are demonstrated by the adapters, the real ones belong to Codex (TASK-013).
* Inventory: tap to select, tap the target (no drag and drop yet). The inventory demo has its
  own bag set, not the kit worn in the creator.
* Creature variants: deer only; the map link is a toast.
* 010-1 buildings / ground / water detail not done.
* The night crash cause on the phone is not proven; v3 includes the night test and the
  crash-surviving session log to confirm it.
* Signing: the CI key is disposable (no PREVIEW_DEBUG_KEYSTORE_* secrets): uninstall the
  previous preview before installing v3.

### Next subtask and how to continue (Claude or Codex)

1. Owner tests v3 on the phone: night test (Settings → «Ночной тест»), races in the creator,
   bags, loot, stations, bestiary; then feedback decides the next art pass.
2. Then: 010-1 buildings / ground / water detail; more variants (wolf, boar, fox) through
   `VDCreatureVariants`; drag and drop in the bags; hand the adapters to Codex per
   `docs/INTEGRATION_010.md`.
3. Sandbox: `vdcheck.sh` for parsing, `tests/vd_test_runner.gd` headless, `tests/vd_night_probe.gd`
   / `tests/vd_shot.gd --mobile` / `tests/vd_app_shot.gd --shots=panel[:tab]` /
   `tests/vd_variant_shot.gd` under xvfb with `--rendering-driver opengl3`.

## TASK-ART-009 — Approved Visual Overhaul (branch `claude/visual-overhaul-0.4.3`, from `claude/visual-direction-0.4.2`)

Owner's decision: B (Detailed Fantasy) is the main style, C (Abyss Fantasy) a selectable style, A archived.
Priority if limits run short: house flicker → see-through → trees → B/C styles → talent filter.

| Stage | Status | Notes |
|---|---|---|
| 009C occlusion / flicker | **done** (sandbox-verified, not yet on device) | see below |
| 009B tree overhaul | **done** (B and C; A archived) | see below |
| 009A B/C independent of quality, Auto C at night, smooth transitions | **done** | see below |
| 009D talent filter + 12 tracks + large-graph performance | **done** | see below |
| 009E rework stages | stage 1 trees done; stages 2–8 planned (README) | |
| 009F performance re-check | **done** (sandbox) | README «Performance 0.4.3» |
| 009G Visual Preview v2, docs, PR | **done** — see «Delivery» | |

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

### 009B — trees

* New generator `world/vd_trees.gd` (VDTrees) for styles B and C; style A keeps the archived
  0.4.2 trees in `VDNature` (`trees_A_vs_B.jpg`).
* One branch skeleton per tree (trunk -> limbs -> branches -> tips) from one seed; LOD 0/1/2 are
  emitted from the same skeleton, so the silhouette survives the LOD switch.
* Bark with grooves and ridges, root flare, surface roots, moss on old trunks, dead grey limbs,
  a pale scar on the damaged oak; crowns of serrated leaf plates around small dark cores, normals
  bent away from the crown centre, lighter tips, darker interior, warm / cool shift per clump, gaps
  that show the branches; conifers as whorls of drooping needle sprays curling up at the tips,
  bare lower trunk with dead stubs on old pines, wind-bent pine with a snapped top; birch with
  white bark, dark lenticel dashes and dark rough base, three-stem leaning birch.
* Six variants per species: young, three adults, old, special; `pick_variant()` weights them
  (3 / 9 / 2 / 2 of 16). The number and positions of trees are unchanged (same RNG sequence).
* Wind: one wave for branches (trunks material) and leaves; sway weight grows from the trunk to
  the leaf tips; small leaf flutter (`flutter` uniform of vd_foliage).
* Triangles per tree (worst variant, test budget): oak 3769 / 1299 / 473 (3800 / 1400 / 600),
  pine 1790 / 617 / 177 (2000 / 700 / 250), birch 3535 / 1293 / 867 (3600 / 1600 / 900).
  Weighted average oak L0 ~2.8k (0.4.2 average 3.6k).
* LOW / MEDIUM use one mesh for the three adult shapes (4 meshes per species as before); tree
  chunks 16 m on HIGH / ULTRA, 12 m on LOW / MEDIUM (larger chunks measured worse).
* Same camera (`vd_shot --set=one --dist=27`, llvmpipe, not a device): draw calls / triangles
  LOW 85 / 45k -> 87 / 53k, MEDIUM 209 / 147k -> 195 / 197k, HIGH 268 / 395k -> 258 / 472k,
  ULTRA -> 299 / 577k.
* Screenshots: `trees_variants_B.jpg`, `trees_A_vs_B.jpg`, `trees_lod_B.jpg`,
  `trees_location_before_after.jpg`. Gallery script: `tests/vd_tree_gallery.gd`.
* Tests: 349 checks, 0 failed (tree checks: ages, budgets, LOD order, determinism, archive, canopy).

### 009A — looks B / C / Auto

* Geometry exists for B (main) and A (archive) only. C = B geometry + C light / fog / grading +
  water and fire colours + an abyss layer (crystals, obsidian standing stone with runes, violet
  light, motes) that dissolves in with `VDLocation.abyss` (dither via `vd_full`, no scaling).
* `VDLocation.configure(look, night, preset, time)`, `set_look(look, time)`; looks `B`, `C`,
  `auto` (C in the evening and at night), archive `A`; times `day`, `evening` (new light sets),
  `night`. With `smooth = true` look and time changes blend over 1.6 s (sun, ambient, fog, glow,
  material grading, lamps fading in at dusk, the abyss light and layer). B <-> C and time changes
  never rebuild; only a preset change does. The look works on every preset.
* Visual Preview: chips B / C / Авто, time chip День / Вечер / Ночь; A only with `--archive` or
  key 0 (development archive); saved style A of 0.1.0 is mapped to B.
* `VDMaterials.configure_look(geo, light, abyss, dusk, preset)`; `configure()` kept as wrapper.
* Measured (llvmpipe, same frame, HIGH): draw calls B / C day 262 / 288, evening 249 / 260,
  night 286 / 292; LOW evening 85 / 88. C adds the abyss layer (+3..26 draws).
* Screenshots: `looks_B_C_day_evening_night.jpg`, `looks_B_C_LOW.jpg`.
* Tests: 365 checks, 0 failed (look checks: no rebuild B <-> C on LOW and ULTRA, abyss layer
  visibility, auto by time, transition length ~1.6 s, sun energy step < 0.05 per frame, archive A).

### 009D — talent tree

**Filter bug (0.4.2), cause found in code:** with a filter on, matching talents were not marked
at all — only non-matches were dimmed, and the gold ring was drawn for text search only. A
locked matching talent therefore looked like a dimmed one. The specialization chips were not part
of the filter group, so their pressed state was never reset.

**Fix and redesign** (`menus/vd_talent_catalog.gd` new, `menus/vd_talent_view.gd` and
`menus/vd_talents.gd` rewritten):
* One predicate `VDTalentView.matches(i)` = text AND type AND state AND cost AND branch; one
  array `hit[]` recomputed on every change; highlight, the "Найдено N" counter, "Следующий" and
  the tests all use it. Every match gets the aqua halo whatever its state; non-matches fade.
* Separate visual channels: shape = type (circle passive, diamond active, hexagon keystone,
  ring root); fill = state (learned: branch colour; available: dark fill, white rim, glow; locked:
  grey); rank pips; gold double ring = selected; gold edges and dots = missing steps to the
  selection; aqua halo = match.
* Chips get their pressed state from the view's filter state (`_sync_chips`); "Сбросить" clears
  text, type, state, cost and branch.
* Card: branch and type, state, ranks, cost, effects per rank, requirements (all) and
  alternatives (one of) as tappable links, missing steps and path cost, Изучить / Путь / Назад
  (selection history).
* 12 directions with 12 different structures (radial, columns, lanes, clusters, grid, ring,
  pyramid, hex, orbits, depth; 44–136 demo talents each, 907 in total — visual demo, no balance)
  plus "Синтетика 3000 (тест)", labelled as performance test, not game content.
* Data in the TASK-013 shape: talent `{schema, id, revision, track, topic, tags, title_key,
  icon_id, ranks:[{cost, requires:{all|any:[{talent, rank}]}, effects}]}` and a separate layout
  `{schema, track, revision, positions, topics}`; explicit `<track>.root`; `validate()` checks
  duplicates, unknown requirements, positions, cycles and the root.
* Drawing: spatial grid (200 units) for talents and edges; only cells inside the screen plus a
  50 % margin are drawn; edges in 7 batched `draw_multiline` calls; overview draws dots + branch
  titles (staggered when close), names and costs only zoomed in (max 260 labels). Panning and
  small zoom steps move / scale the drawn canvas without redrawing; full redraw on data change,
  level-of-detail change, scale outside 0.8–1.25 or leaving the margin, and once the gesture
  rests (crisp text).
* Input: one finger pans after 12 px, a tap selects on release, a second finger cancels the tap
  and zooms around the midpoint; mouse drag / wheel; keys arrows/WASD, +/-, F (fit), Backspace.

**Measured** (sandbox llvmpipe, CPU time of the graph draw only, not a device):
synthetic 3000 — full redraw 15–20 ms in overview (3001 talents), 23–26 ms zoomed in
(679 talents, 1115 edges in the drawn area); 120 frames of drag at zoom 1.0 and in overview:
0 full redraws. Demo tree (mage, 136): 1.0–2.3 ms per full redraw. A full redraw on the
synthetic graph is a one-frame hitch on this CPU; on a phone it is unmeasured.

Tests (`vd_test_runner`): 1332 checks, 0 failed — 12 tracks valid, unique ids, TASK-013 fields,
demo stays < 1500 talents, synthetic labelled and valid; on 4 tracks × 25 filter cases the
highlighted set equals an independent predicate (0 mismatches), locked matches highlighted,
reset clears state and every chip, missing path to a keystone and learning it unlocks it,
back button, spatial grid holds every talent, zoomed view walks < 25 % of 3000.
Screenshots: `ui_talents.jpg`, `talents_filters_path.jpg`, `talents_structures.jpg`,
`talents_synthetic_3000.jpg` (`tests/vd_talent_shot.gd`).

### 009E / 009F / 009G

* 009E: rework order and state per stage in README «Rework stages»; only stage 1 (trees) is done.
  Stages 2–8 wait for the owner's go after looking at v2.
* 009F: `tests/vd_perf.gd` now covers looks B / C / A × 4 presets by day, B and C at evening and
  night, look switches (no rebuild, worst frame ≈ normal frame) and preset switches (rebuild
  0.4–1.7 s, one pause), static and video memory. Results: `docs/perf_llvmpipe.json`, README
  table. Software renderer only — not Android numbers.
* 009G: version 0.2.0 / code 2, same package `org.lepusinanis.abyss.preview`; the workflow now
  also triggers on `claude/visual-overhaul-0.4.3` (only change in `.github/workflows/visual-preview.yml`).
  Signing: no secret was created (not authorised); README «Persistent signing» has the owner's
  one-time procedure. Until then each CI APK has a disposable key → uninstall v1 before v2.

**Delivery (CI, real):** PR #13 https://github.com/LepusInanis/lepus-abyss/pull/13 ·
run 50887139276 (commit f4fedfe) **success** · artifact `lepus-abyss-visual-preview-Android-8`
https://github.com/LepusInanis/lepus-abyss/actions/runs/50887139276/artifacts/17474984041
(30.6 MB, kept until 2027-01-04). CI smoke test 1333 checks, 0 failed; `aapt` shows
`org.lepusinanis.abyss.preview` versionCode 2 / 0.2.0; apksigner v2 + v3 verified; disposable key
(certificate SHA-256 b62da40c…1428) → uninstall the 0.1.0 preview first. The first run of this
branch (50886791675) failed on a culling test that depended on the window size; fixed in f4fedfe.

**Fixed bugs (0.4.2 → 0.4.3):**
1. Houses flickered on approach: the whole house dithered whenever a loose box around it touched
   the camera ray, toggling every few frames at its edges (20 toggles on a zigzag walk; now 0).
2. Coplanar duplicate faces (house 216 → 204 pairs; foundation core lowered, `dedupe`).
3. Roof did not fade when the hero was behind the house (`vd_fade` reached walls only).
4. In 0.4.2 the whole house dithered (~70 %) even with the hero in front of it; now only objects
   really between camera and hero fade, and only around the hero.
5. Talent filter did not highlight matches (only dimmed the rest); specialization chips never reset.

**Known limitations:** README «Known limitations of 0.4.3».

**Next step:** owner tests Visual Preview v2 on the phone (house approach / behind / inside,
trees, B / C / Авто at evening and night, talents filter). Then rework stage 1 continues (bushes,
stumps, flowers, fallen trees in the new bark / leaf language), then stage 2 (ground, grass,
rocks, water).

**How to continue (Codex or Claude):** branch `claude/visual-overhaul-0.4.3`; sandbox recipe at the
end of this file; run `tests/vd_test_runner.gd` (1332 checks), screenshots with `vd_shot.gd`,
`vd_tree_gallery.gd`, `vd_app_shot.gd`, `vd_talent_shot.gd`, perf with `vd_perf.gd`. Integration
contracts: README «Contracts for Codex».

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
