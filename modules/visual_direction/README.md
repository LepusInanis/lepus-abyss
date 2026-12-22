# Lepus: Abyss — Visual Direction 0.4.5 (TASK-ART-011: world graphics, rendering, mobile interface)

Branch `claude/world-graphics-ui-0.4.5` (from `claude/rpg-foundation-0.4.4`, PR #14). A library for Game
Core; nothing here is wired into the game. **Start with `docs/INTEGRATION_011.md`.** State and next steps:
`PROGRESS.md`.

| Part | Files | Screenshots |
|---|---|---|
| Night: shader warm-up, light budget, atmosphere | `core/vd_shader_warmup.gd`, `vd_light_budget.gd`, `vd_atmosphere.gd` | `world_looks_011.jpg` |
| Ground, grass, water, 8 natural zones | `world/vd_ground.gd`, `vd_zone.gd`, `vd_flora.gd`, `shaders/` | `world_zones_011.jpg` |
| Cutaway around the hero, interiors | `core/vd_occlusion.gd` | `cutaway_011.jpg` |
| HUD with a player layout | `ui/vd_hud.gd`, `vd_hud_layout.gd`, `vd_hud_editor.gd` | `ui_hud_011.jpg` |
| Six main menus, touch scrolling, drag and drop | `menus/`, `ui/vd_touch_scroll.gd`, `vd_item_drag.gd` | `ui_menus_011.jpg` |
| Hands-on crafts, talent tree | `menus/vd_activity.gd`, `vd_station.gd`, `vd_talents.gd` | `ui_crafts_011.jpg` |

The sections below describe 0.4.4 and earlier.

## Lepus: Abyss — Visual Direction 0.4.4 (TASK-ART-010, Visual Preview v3 — in progress)

Branch `claude/rpg-foundation-0.4.4` (from `claude/visual-overhaul-0.4.3`, PR #13). Nothing here
is wired into the game; Codex integrates. Progress and the continuation point: `PROGRESS.md`.

## 0.4.4 so far

| Part | Change | Docs / screenshots |
|---|---|---|
| **Night performance (priority)** | Owner: v2 at 5 FPS in the evening / at night on HIGH / ULTRA, then closed. Measured in the sandbox: glow (evening and night only) moves Compatibility to intermediate (with MSAA multisampled) buffers that stay allocated; up to 8 point lights. Fix: no post glow on mobile (look kept by emissive materials, halos, exposure lift); **`core/vd_light_budget.gd`** — any number of light sources in 2 draw calls (ground pools + halos), only 0/1/2/3 real point lights on mobile moving with the hero; grass on a layer mobile lights skip; moon direction with the day's shadow-caster count; **crash-surviving session log** (`app/vd_session_log.gd`); auto safe mode; **«Ночной тест»** diagnostic mode (`app/vd_night_test.gd`). Device cause **not proven**: v3 measures it on the phone. | `docs/NIGHT_PERFORMANCE.md`, `docs/screenshots/night_v2_vs_v3_mobile.jpg` |
| Nature stage 1 | `world/vd_flora.gd`: bushes, stumps, logs, rocks, boulders, flowers, mushrooms in style B / C (A archived), same density, triangle budgets. | `flora_B_gallery.jpg`, `flora_location_before_after.jpg` |
| Races | `heroes/`: **Lepus, Human, Draconid** (`VDRaces` race_def / appearance draft / rigs / sockets, `VDHeroBuilder` 3 LODs ≤ 6.5k tris, `VDHeroAnims` all 18 character clips retargeted, `VDHero` node). No racial bonuses (not approved). | `heroes_races_lineup.jpg`, `heroes_races_faces.jpg`, `heroes_races_poses.jpg`, `heroes_races_lods.jpg` |
| Character creator | `menus/vd_creator.gd`: rotatable 3D hero, race cards, appearance options, height / build, outfits, demo gear kits, animation preview, face close-up; Apply puts it on the location hero (saved). | `creator_races.jpg`, `creator_draconid_gear.jpg` |
| Bags, armour, weapons | `heroes/vd_gear.gd`: 9 bags (backpack, belt, extra, profession kinds) and 9 armour pieces fitted to race and build, skinned to the hero rig, **merged into one mesh per LOD**; 9 weapons from the weapon library stowed on belt / back or drawn. Horns through the helmet, ears through the hood, the tail through a cloak slit. | `gear_kits.jpg` |

| Physical inventory + loot | `menus/vd_bags.gd`: every worn bag its own grid (backpack, belt, extra, profession), used slots, bag weight limit, accepted categories, carried weight vs limit, rarity frames, stacks, durability; item card (quality, rarity, durability, unit / stack weight, known price, where); transfer / merge / swap by tapping, split (one new ID), sort (IDs kept), quick bar; the reason of every refusal. `menus/vd_loot.gd`: one window for a carcass, a chest and the ground — icon, name, count, weight, quality, rarity, durability, known price; take one / part / all; butchering and search progress reveal rows. **DEMO data and rules**: `menus/vd_inv_model.gd` (TASK-013 snapshot shape). 33 new icons (`ui/icons/`, `tools/vd_icon_bake.gd`). | `ui_bags.jpg`, `ui_loot_butcher.jpg`, `ui_loot_chest.jpg`, `icons_010.jpg` |

| Character menu + professions | `menus/vd_character.gd` (heart button): level, XP and free points on every tab; 8 tabs — Характеристики, Экипировка (rotatable hero with the worn kit, every slot, weapons, weight), Практические навыки (progress rows that grow by doing, not ability buttons), Направления развития, Таланты, Эффекты, Репутация (known factions only), Статистика; appearance stays in the settings. `menus/vd_station.gd`: the station opens only its professions (smithy: smithing, smelting; workbench: hand crafting, woodworking, leather, sewing; campfire: cooking; alchemy needs its own table); a recipe shows result, ingredients have/need, station, tools, skill, time and the reason it cannot be made; demo craft through the shared demo inventory. 10 more icons (ingots, nails, leather, cloth, thread, rope, handle, potion, roast). **DEMO recipes and levels.** | `ui_character_gear.jpg`, `ui_character_skills.jpg`, `ui_station_*.jpg` |

| Bestiary + creature variants + talents | `menus/vd_bestiary.gd`: met creatures only, known facts only (`creatures/vd_bestiary_data.gd`: every fact has a study threshold; unknown facts are absent from the data, not just hidden), search over known facts, group and rarity filters, rotatable model with known behaviour states, study degree and its sources, abilities, loot, habitats, map link, "ещё неизвестно N". `creatures/vd_creature_variants.gd` + `creatures/vd_variant_animal.gd`: data-driven variants over the character-library animals (recolour + reusable features in the same mesh: 1 surface per LOD, shared rig and animations); deer: common, albino, old large, moon (magic), elite. The old concept gallery stays as the developer tool "Галерея моделей". Talent directions 13–15: Натуралист, Охотник, Обработка добычи (TASK-013 format). **DEMO knowledge and talents.** | `ui_bestiary.jpg`, `ui_bestiary_unknown.jpg`, `deer_variants.jpg`, `ui_talents_hunter.jpg` |

| Optimisation + contracts | full-screen menus freeze the world (static backdrop + `disable_3d`): in the sandbox 255–433 → 31–209 draw calls and ~400k → 3–34k primitives with a menu open; contracts for Codex in `docs/INTEGRATION_010.md`; Visual Preview v3 = 0.3.0 (code 4). | — |

### Creature variants API

```gdscript
var deer := VDCreatureVariants.create(&"deer.albino")   # VDVariantAnimal = CLAnimal API
add_child(deer)
deer.set_locomotion(speed)            # or deer.play_state(&"eat" | &"sleep" | ...)
VDCreatureVariants.get_def(&"deer.old")   # {species, base, name, rarity, scale, recolor, extras}
VDBestiaryData.known(entry)            # only learned facts + "hidden" count
```

A new variant is one dictionary entry (species, base palette, recolour kind, feature ids,
scale, rarity); a new feature is one `match` branch in `_feature()` and is reusable by every
variant of any quadruped species.

### Heroes and gear API

```gdscript
var h := VDHero.new()
h.look = VDRaces.default_appearance(&"draconid")   # TASK-013 appearance draft (VDRaces.OPTIONS indices)
add_child(h)
h.wear(["bag.field", "bag.pouch", "armor.cloak"])  # VDGear.ITEMS ids, one per slot (VDGear.SLOTS)
h.set_weapons([&"weapon.sword_iron", &"weapon.shield_wood"], false)   # stowed; draw_weapons(true)
h.do_action(&"chop"); h.auto_locomotion = true     # CLCharacter behaviour (events "hit", "step" ...)
h.attach(&"back", node)                            # sockets: VDRaces.SOCKETS
VDGear.grams(h.gear)                               # demo grams of worn items (TASK-013: equipment counts)
```

Inventory data for Codex: the windows read a `VDInvModel` — replace it with the game's
snapshot (`containers`, `items`, `hotbar` as in the TASK-013 example) and route the buttons to
the game's commands (`move`, `split`, `sort_bag`, `assign_hotbar`, `take(id, "one" | "quantity" |
"all", n)`); the UI only needs `{ok, moved, reason}` back. Own icons: `VDUI.icon("bag.field")`
loads `ui/icons/bag_field.png`, other ids fall through to the interface library.

Gear cost: one extra draw call per visible LOD for all bags and armour together; LOD0 kits
448–1300 triangles, each item ≤ 1400 (tested); weapons one draw call each. Drawn weapons use the
idle arm pose; combat clips (weapon library, unverified WIP) are not wired yet.

### Light budget API (for towns, forges, dungeons)

```gdscript
var lb := VDLightBudget.new(); add_child(lb)
lb.setup(defs, VDQuality.HIGH, func(x, z): return ground_height(x, z))   # defs: [[pos, colour, energy, range, night_only, priority, (abyss)]]
lb.set_look(dusk, abyss)          # required after setup; cheap
lb.focus = player.global_position # each frame; real lights follow every 0.3 s with a short fade
lb.describe()                     # {sources, lit, omni, omni_on}
VDQuality.overrides = {"omni": 0, "glow": false, "msaa": 0, "scale": 0.75, "sun_shadow": false}  # diagnostics / safe mode
```

---

# 0.4.3 — TASK-ART-009 (Visual Preview v2, previous stage)

The owner tested Visual Preview 0.1.0 on a Pixel 10 Pro XL and approved **B — Detailed Fantasy**
as the main style and **C — Abyss Fantasy** as a selectable look; **A** stays as the development
archive. Branch `claude/visual-overhaul-0.4.3` (from `claude/visual-direction-0.4.2`, PR #11).
Nothing here is wired into the game; Codex integrates. Progress, measurements and the
continuation point: `PROGRESS.md`.

## What changed in 0.4.3

| Part | Change | Screenshots |
|---|---|---|
| 009C house flicker / see-through | `core/vd_occlusion.gd`: only objects really between camera and hero fade, with hysteresis; only the part over the hero opens (soft screen-space hole, only fragments nearer than the hero); the roof hides while the hero is inside; nothing is scaled; small things are never registered. Coplanar duplicate faces removed (`VDMesh.dedupe`, lowered house foundation core). | `occlusion_before_after.jpg` |
| 009B trees | `world/vd_trees.gd`: skeleton-grown oak, pine, birch; bark grooves, root flare, surface roots, visible branches, leaf-plate clumps, needle sprays; young / adult / old / damaged / unusual variants; same tree count; 3 LODs from one skeleton; wind shared by trunks and leaves. | `trees_variants_B.jpg`, `trees_A_vs_B.jpg`, `trees_lod_B.jpg`, `trees_location_before_after.jpg` |
| 009A looks | Look (B, C, Auto = C in the evening and at night) is independent of the preset; day / evening / night; 1.6 s blends of light, fog, grading, water, fire, lamps and the abyss layer; no rebuild on a look change. | `looks_B_C_day_evening_night.jpg`, `looks_B_C_LOW.jpg` |
| 009D talents | Filter bug fixed; 12 directions with different structures in the TASK-013 data shape; labelled synthetic 3000-talent graph; culling, batched edges, pan without redraw; path, alternatives, back. | `ui_talents.jpg`, `talents_filters_path.jpg`, `talents_structures.jpg`, `talents_synthetic_3000.jpg` |
| 009G app | Visual Preview **v2** (0.2.0, version code 2), same package `org.lepusinanis.abyss.preview`; chips B / C / Авто and День / Вечер / Ночь; A only with key 0 or `--archive`. | |

## Contracts for Codex

### Looks (009A)

```gdscript
location.configure(&"B", night, VDQuality.HIGH, &"day")   # builds once per geometry|preset
location.smooth = true                                      # blend later changes over 1.6 s
location.set_look(&"C", &"evening")                         # look: B, C, auto (A = archive)
VDLocation.abyss_goal(look, time)                           # 0..1: how much of C is shown
VDMaterials.configure_look(geo, light, abyss, dusk, preset)   # shared materials only
```

C is B's geometry plus light, fog, colour grading, water / fire colours and an "abyss layer"
(crystals, rune stone, violet light, motes) dissolved in by `abyss`. A second style therefore
costs no duplicated models or textures. Changing the preset rebuilds the scene; changing the look
or the time never does.

### Camera occlusion (009C)

* Works with the game's **orthogonal** camera (`modules/world/expedition.gd`, offset (12, 14, 12)):
  the ray origin is the hero point moved back along the camera's forward axis.
* Register only large objects: `add_building(body_mats, roof_mats, shape_xf, half, footprint_xf,
  footprint_half)` (tight box of walls and roof, not props), `add_tree(multimeshes, index, crown,
  crown_r, trunk_base, trunk_r)` (amount in `INSTANCE_CUSTOM.x`, MultiMesh needs
  `use_custom_data` and `use_colors`), `add_sphere(mats, center, r)`; shared materials that use
  the hole go to `add_materials`. Set `camera` and `target`; `update(delta)` runs in `_process`.
* Shaders: include `shaders/vd_common.gdshaderinc` and call `vd_cut(fade, full, hole, SCREEN_UV,
  VIEWPORT_SIZE, -VERTEX.z)`; uniforms `vd_fade`, `vd_full`, `vd_hole`. Buildings need **private
  material copies** (`VDMaterials.copy_of`): plain uniforms, no `instance uniform` (below).
* Timing: on after 0.12 s of hits, off after 0.35 s without, easing 3.2 / s; hole radius 2.3 × the
  hero's on-screen height. Small objects (resources, animals, grass) must not be registered.

### Trees (009B)

`VDTrees.build(kind, style, variant, lod, bark_mesh, leaf_mesh)`, `VDTrees.pick_variant(roll)`,
`VDTrees.lod_variant(v)` (LOW / MEDIUM merge adult shapes to save meshes), `VDTrees.height(kind,
variant)`, `VDTrees.canopy(kind, variant)` (crown spheres for occlusion and shading). Kinds `oak`,
`pine`, `birch` = the existing ids; style A keeps the archived generator in `VDNature`.

### Talents (009D)

`VDTalentCatalog.build(track)` returns `{track, title, color, talents, layout}` where a talent is
`{schema, id, revision, track, topic, tags, title_key, icon_id, ranks:[{cost, requires:{all|any:
[{talent, rank}]}, effects}]}` and the layout is separate `{schema, track, revision, positions,
topics}` — the TASK-013 format. `VDTalentView.load_track(dict)` accepts Codex's real data in the
same shape (only `title` is needed in addition to `title_key` until localisation is wired).
The demo names and effects are placeholders; Codex owns the progression.

### Compatibility renderer: instance uniforms

Observed in the sandbox (TASK-008): on the Compatibility renderer every instance of a material
with an `instance uniform` reserves 16 of the 4096 slots of the instance-uniform buffer; about 400
MultiMesh chunks overflowed it ("Too many instances using shader instance variables"). The shaders
here use none. **This is not shown to be the cause of the game's crashes**; it is worth checking
whether the game's shaders use instance uniforms on many objects.

## Rework stages (009E)

Order agreed with the owner, one stage at a time, old resources kept in git, ids unchanged
(adapter if needed):

| # | Stage | State |
|---|---|---|
| 1 | Trees and nature | **trees done** (B/C); bushes, flowers, stumps next |
| 2 | Ground, grass, rocks, water | not started (look C already changes water colours) |
| 3 | Houses | occlusion and flicker fixed; models not yet reworked |
| 4 | Character and equipment | not started |
| 5 | Tools and weapons | not started |
| 6 | Animals | not started |
| 7 | UI and VFX | talents done; the rest from 0.4.2 |
| 8 | Underground and ocean libraries | not started |

## Persistent signing of the preview (owner's action)

The workflow reads three optional repository secrets. Without them each build is signed with a
new disposable key, and a new APK does not install over the old one. To make every later build
install as an update (once; nothing secret goes into the repository):

```sh
keytool -genkeypair -v -keystore preview-debug.keystore -alias lepuspreview \
  -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Lepus Abyss Preview"
gh secret set PREVIEW_DEBUG_KEYSTORE_BASE64 --repo LepusInanis/lepus-abyss < <(base64 -w0 preview-debug.keystore)
gh secret set PREVIEW_DEBUG_KEYSTORE_USER --repo LepusInanis/lepus-abyss --body lepuspreview
gh secret set PREVIEW_DEBUG_KEYSTORE_PASSWORD --repo LepusInanis/lepus-abyss   # asks for the password
```

Keep the keystore file offline. Builds made before the secrets exist still need an uninstall
once. The CI writes the certificate fingerprint to `signing.txt` in the artifact so two builds
can be compared.

## Performance 0.4.3 (sandbox, llvmpipe — relative only, not Android)

`tests/vd_perf.gd` → `docs/perf_llvmpipe.json`, 1496×672, Compatibility renderer on the Mesa
software rasteriser. Frame times only rank the cases against each other; on the phone use the
app's diagnostics (FPS, 1 % low, P95 / P99, draw calls, memory) and «Экспорт».

| Look | Time | Preset | Draw calls | Triangles | Lights | Grass | Trees | Video MB | Static MB | Build ms | Frame ms |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| B | day | LOW | 60 | 39k | 1 | 0 | 202 | 21 | 45 | 492 | 24.8 |
| B | day | MEDIUM | 172 | 158k | 2 | 1307 | 202 | 24 | 50 | 624 | 54.9 |
| B | day | HIGH | 219 | 407k | 2 | 2901 | 202 | 37 | 55 | 1399 | 193.8 |
| B | day | ULTRA | 254 | 507k | 2 | 4995 | 202 | 53 | 56 | 1690 | 260.8 |
| C | day | LOW | 62 | 39k | 1 | 0 | 202 | 23 | 53 | 360 | 27.2 |
| C | day | MEDIUM | 174 | 159k | 3 | 1307 | 202 | 26 | 55 | 554 | 64.2 |
| C | day | HIGH | 244 | 431k | 3 | 2901 | 202 | 37 | 55 | 1316 | 192.3 |
| C | day | ULTRA | 282 | 544k | 3 | 4995 | 202 | 53 | 56 | 1374 | 273.2 |
| A (archive) | day | LOW | 56 | 34k | 1 | 0 | 202 | 23 | 53 | 239 | 30.8 |
| A (archive) | day | ULTRA | 252 | 348k | 2 | 1862 | 202 | 53 | 62 | 1379 | 189.5 |
| B | evening | HIGH | 217 | 399k | 5 | 2901 | 202 | 46 | 63 | — | 212.8 |
| B | night | HIGH | 269 | 477k | 5 | 2901 | 202 | 46 | 63 | — | 244.1 |
| C | evening | HIGH | 214 | 400k | 6 | 2901 | 202 | 46 | 63 | — | 218.3 |
| C | night | HIGH | 268 | 471k | 6 | 2901 | 202 | 46 | 63 | — | 257.7 |

| Switch | Preset | Rebuild | Worst frame during the switch (ms) | Normal frame (ms) |
|---|---|---|---:|---:|
| look B → C, C → B (1.6 s blend) | LOW | no | 37 / 42 | 25–27 |
| look B → C, C → B | HIGH | no | 255 / 252 | 192–194 |
| preset LOW → ULTRA | — | yes | 1680 (one pause) | — |
| preset ULTRA → MEDIUM / MEDIUM → LOW | — | yes | 773 / 370 | — |

Against 0.4.2 (same camera): B triangles rose with the new trees (LOW 35k → 39k, ULTRA
472k → 507k) while draw calls stayed close (LOW 56 → 60, ULTRA 262 → 254); the number and
placement of trees did not change (202), only the shapes and the variant mix. Shadows: one directional light, mobile caps unchanged (≤ 2048 atlas, MSAA ≤ 2×, ≤ 8 lights).
Transparency: the see-through is dithered alpha-scissor in opaque materials (no sorting, no
extra pass). The owner's 60 FPS screenshot on ULTRA is one moment, not a sustained measurement.

## Known limitations of 0.4.3

* No measurement on a phone by us; every number above is from the software renderer.
* Dither of the see-through hole at 3D render scale < 1 (LOW / MEDIUM on Android) may shimmer;
  not verified on a device.
* Stage 1 covers trees only; bushes, stumps, flowers and all later stages still use 0.4.2 shapes.
* Talents: names and effects are placeholders; a full redraw of the synthetic 3000 graph takes
  15–26 ms of CPU in the sandbox (one-frame hitch when the view leaves the drawn margin); panning
  itself does not redraw.
* Signing stays disposable until the owner adds the three secrets.

---

# 0.4.2 — TASK-ART-008 (previous stage, kept for reference)

Art-direction prototypes for the large RPG sandbox direction of Lepus: Abyss. They are
**waiting for the owner's decision**: nothing here is wired into the game, and the existing
libraries are not reworked until a style is approved.

* One prototype location in three art styles with the same camera, composition and objects:
  **A — Classic Fantasy**, **B — Detailed Fantasy**, **C — Abyss Fantasy**. Day and night.
* Four graphics presets (LOW, MEDIUM, HIGH, ULTRA) with visible differences.
* A compact mobile RPG HUD and menu prototypes: inventory, building mode, farming, character
  window, talent trees, tutorial, creature concept gallery.
* **Lepus: Abyss — Visual Preview**: a standalone Android / Windows app to look at all of it on
  the phone (package `org.lepusinanis.abyss.preview`), built by GitHub Actions.

Everything is procedural and original (see `LICENSES.md`). Godot 4.7.2 (tested version),
GDScript, Compatibility renderer first.

## Screenshots

`docs/screenshots/` (1496×672, the Pixel 10 Pro XL landscape aspect at half resolution, rendered
with the software renderer llvmpipe on Linux — colours and shapes are right, performance is not
representative):

| File | Content |
|---|---|
| `compare_styles_day.jpg`, `style_{A,B,C}_day.jpg` | the three styles, same frame |
| `compare_styles_night.jpg`, `style_{A,B,C}_night.jpg` | night lighting |
| `style_{A,B,C}_close.jpg` | close camera |
| `compare_quality_B.jpg`, `quality_*.jpg` | style B at LOW / MEDIUM / HIGH / ULTRA |
| `ui_hud.jpg` | mobile HUD |
| `ui_inventory.jpg`, `ui_build.jpg`, `ui_farm.jpg`, `ui_character.jpg` | menus |
| `ui_talents.jpg`, `ui_tutorial.jpg`, `ui_creatures.jpg` | talents, tutorial, gallery |
| `ui_menu_diag_C_night.jpg` | preview menu and diagnostics overlay (style C, night) |

## The three styles

| | A — Classic Fantasy | B — Detailed Fantasy | C — Abyss Fantasy |
|---|---|---|---|
| Idea | closest to the reference: soft colours, clean, very readable | richer materials, denser vegetation, stronger light | own identity: natural world with mysterious elements |
| Shapes | round 5-lobe crowns, sparse grass | 8-lobe crowns with fringe, dense grass | cooler crowns, crystals, rune menhir, motes |
| Light | soft sun, high ambient | strong sun, deeper shadows, warm rim | cooler light, violet accents (moderate), glowing abyss crystals |
| Colours | warm greens, red roofs | saturated greens, warm path | blue-green foliage, slate roofs, violet water glow |

The palettes and light settings are data in `core/vd_style.gd` (`PAL`, `SHAPE`, `LIGHT`); a new
style is a new key there.

## Directory

```
core/        VDStyle (palettes, shapes, light), VDQuality (presets), VDMaterials (shared materials),
             VDMesh (procedural mesh builder), VDCamera (RPG camera with pinch zoom)
shaders/     vd_lit, vd_foliage, vd_terrain, vd_water, vd_fire, vd_spotlight (tutorial dim)
world/       VDNature (trees, bushes, rocks...), VDBuildings (house, forge, garden, dock, boat,
             campfires, props), VDCreatures + VDCreature (concepts), VDLocation (the scene)
ui/          VDUI (colours, helpers), VDHud, VDJoystick, VDRoundButton, VDSlot, VDBar, VDHeart
menus/       VDMenu (base), VDInventory, VDBuild, VDFarm, VDCharacter, VDTalents + VDTalentView,
             VDTutorial, VDCreatureGallery
app/         VDPreview (the preview app, vd_preview.tscn), VDDiagnostics
export/      project.godot.in, export_presets.cfg.in, icon.svg, godot.sha512 (standalone app)
tools/       vd_assemble.sh, vd_export_android.sh
tests/       vd_test_runner.gd (headless checks), vd_shot.gd, vd_app_shot.gd (screenshots),
             vd_perf.gd (relative cost table)
docs/        screenshots, perf_llvmpipe.json
```

Dependencies (by path `res://modules/...`): `character_library` (hero, deer), `interface_library`
(icons via `ILIcons`), and `visual_library` only because a class of the character library extends
one of its classes.

## Graphics presets

| | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| Geometry LOD (trees, buildings) | 2 | 1 | 0 | 0 |
| Grass density | none | 0.45 | 1.0 | 1.7 |
| Terrain grid step | 1.0 m | 0.75 m | 0.5 m | 0.4 m |
| Sun shadows | off | 1024, 28 m | 2048, 40 m, 2 splits | 4096 (2048 on mobile), 55 m |
| Dynamic lights (budget) | 1 | 3 | 6 | 10 (8 on mobile) |
| 3D resolution scale | 0.75 | 0.85 | 1.0 | 1.0 |
| MSAA | off | off | 2× | 4× (2× on mobile) |
| Glow, rim light, terrain detail | — | detail | all | all, stronger |
| Fire cards, floating motes | 2, none | 3, few | 4, all | 5, more |

Shared materials: one set per style (`VDMaterials.get_set(style)`): about ten materials for the
whole location. Trees are MultiMesh chunks (12 m) with two LOD levels switched by visibility range;
grass, flowers, rocks and mushrooms are MultiMeshes. Only the house and the forge have private
material copies (for the see-through fade).

**See-through**: a tree crown or a building fades (dithered, no transparency sorting) only while
it is between the camera and the hero. Lying resources, animals and small props are never scaled
or faded by distance to the hero.

### ULTRA on Android and the crash sentinel

The cause of the ULTRA crash in the game is not known. Measures in this module:

* mobile caps: shadow atlas ≤ 2048, MSAA ≤ 2×, ≤ 8 lights, 3D scale ≤ 1.0;
* the preview app writes `user://preset.pending` before a preset is applied and removes it after
  6 s of rendering. If the app dies in between, the next start reports the preset in the toast and
  in the diagnostics (`previous_unfinished_preset`) and starts one preset lower;
* **found during this task**: on the Compatibility renderer each object whose material declares
  `instance uniform` reserves 16 of 4096 slots of the instance-uniform buffer. The ~400 MultiMesh
  chunks of the location overflowed it ("Too many instances using shader instance variables").
  The shaders here no longer use instance uniforms. Codex may want to check whether the game's
  shaders use them on many objects; this is a hint, not a proven cause of the game's crash.

## Mobile HUD (`ui/vd_hud.gd`)

Landscape, two thumbs, safe area aware (`VDUI.safe_margins`, used on mobile only).

* **Left thumb**: floating joystick (`VDJoystick`, appears where the thumb lands in the lower-left
  zone, multi-touch).
* **Top left**: the heart portrait (`VDHeart`, opens the character window), health and stamina
  bars with a damage trail (`VDBar`), small status effect icons.
* **Top right**: inventory, building, encyclopedia, settings — icons only.
* **Right thumb**: big "use" button showing the active item; around it dodge, block (hold) and
  pick-up (with a count badge); the context button appears only near something to interact with
  and shows what it does (sit at the fire, fish at the dock, open the garden...).
* **Bottom**: quick bar of 8 slots. No text above it. Durability is a thin bar on the slot
  (green / yellow / red); exact values are in the item card of the inventory. There is no fists
  slot: tapping the active slot again puts the item away (empty hands), long press opens the
  inventory to reassign.

Signals: `open_menu(id)` (inventory, build, book, settings, character), `use_item(slot, item)`,
`pick_up`, `interact`, `dodge`, `block(active)`, `slot_changed(slot)`. Items are dictionaries
`{id, name, quality 0..4, count?, durability?, max_durability?, action?}`; `id` is an icon id of
`ILIcons`. `hud.items = [...]; hud.refresh()`. `hud.toast(text, icon_id)` for short results.
`hud.target_rect(id)` gives the screen rectangle of a control for the tutorial.
`hud.set_compact(true)` leaves only the stick, the heart and the bars (building mode).

## Menu prototypes (`menus/`)

Contract (used by the preview app, reusable in the game): a `Control` with `signal closed`,
optional `setup(app)` and optional `allows_movement := true` (the world stays playable) /
`full_hud := true` (the whole HUD stays usable). `VDMenu` gives the common frame: oversized soft
backdrop, panel inside the safe area, header with icon, title, tabs and close button; subclasses
implement `_build_tab(id)`.

* **Inventory** — equipment around the character, graphic slots with quality edges and durability,
  category filter, item card with exact values, quick-bar assignment (select item, tap a slot).
* **Building** — continuous mode: categories, piece cards with image, cost (red when missing) and
  requirements (locked cards say what is needed), transparent green / red preview on a 0.5 m grid
  in front of the hero, rotate, confirm (stays in the mode), exit. The hero keeps walking.
* **Farming** — beds with growth stage, moisture and ripening drawn on each plot, dry-plot drop,
  ripe glow, card with exact values, seed choice and only the actions that fit the plot.
* **Character** (heart) — Характеристики, Общий уровень, Навыки (практические), Направления
  развития (hybrid builds), Таланты (opens the tree), Эффекты, Статистика. Appearance belongs to
  the settings.
* **Talents** — two demo trees (Искатель приключений, Кузнец), 210 talents each: pinch zoom,
  drag, search (Enter focuses the first match), filters (active / passive / available / learned),
  specialization chips, crossing links between neighbouring specializations, active / passive /
  keystone shapes, locked / available / learned states, requirements, free points, preview card.
  Data: `VDTalentView.generate(tree_id)` → `{nodes: [{id, name, branch, tier, kind, pos, parents,
  state, cost, req, effect}], branches}`. No progression system.
* **Tutorial** — one instruction at a time (icon, short line, progress dots), soft dim with clear
  holes around the target and the hero, bouncing arrow, the dim lifts and a check mark plays when
  the step is done; the result stays visible 1.4 s before the next hint. Steps are data
  `{text, icon, target, done: Callable}`; targets are HUD ids (`stick`, `use`, `interact`,
  `hotbar`, `heart`, `inventory`, `build`), `slot:N` or `place:<location place>`.
  The dim is drawn by `shaders/vd_spotlight.gdshader` on a rectangle 64 px larger than the screen
  on every side, so the light strip at the left edge seen on Android cannot appear.
* **Creature gallery** — deer (ordinary), Росяной слизень, Мшистый голем, Корнелап,
  Кристаллоспин, Затменный заяц (legendary) in one line-up with a studio light; drag turns the
  selected one. Concepts only.

## Visual Preview app

| | |
|---|---|
| Name | Lepus: Abyss — Visual Preview (`Lepus Abyss Preview` on the launcher) |
| Package | `org.lepusinanis.abyss.preview` (game: `org.lepusinanis.abyss`, benchmark: `...abyss.benchmark`) |
| Data | own user folder `LepusAbyssVisualPreview`; never reads the game's saves; no INTERNET permission |
| Main scene | `app/vd_preview.tscn` |

Controls: the top pill switches style A / B / C, day / night, the preset (tap cycles) and shows
FPS (tap: detailed diagnostics). «Меню» opens the prototype list, camera zoom, diagnostics export
and «Скрыть UI» (tap the top edge to bring it back). Pinch zooms the camera. Desktop: WASD,
1 2 3 styles, N night, Q preset, H hide UI, F1 diagnostics, wheel zoom, Esc back.

Diagnostics (`VDDiagnostics`): FPS now / average / minimum / 1 % low, frame time average / P95 /
P99 over the last 600 frames, draw calls, primitives, objects, static and video memory, renderer,
GPU, resolution, 3D scale, MSAA, style, preset, lights. «Экспорт» copies the text report to the
clipboard (reliable on Android) and writes JSON + text to `user://diagnostics/` and, where the
system allows it, to `Documents/LepusAbyssPreview/`. Temperature, battery, power and GPU load are
not available through Godot and are reported as such.

### Build

CI: `.github/workflows/visual-preview.yml` runs on every push to `claude/visual-direction-0.4.2`
or `claude/visual-overhaul-0.4.3` that touches this module, the interface or the character library: verified Godot 4.7.2 and export
templates (SHA-512), headless tests, verified Android build-tools (SHA-256), debug APK (arm64),
`apksigner verify`, package and permission check, artifact `lepus-abyss-visual-preview-Android-N`
kept 14 days. `workflow_dispatch` (Android or Windows) appears once the workflow is on the default
branch.

Local:

```sh
modules/visual_direction/tools/vd_assemble.sh /tmp/vd-build        # outside the repository
godot --headless --path /tmp/vd-build --import
godot --headless --path /tmp/vd-build --script res://modules/visual_direction/tests/vd_test_runner.gd
ANDROID_HOME=... JAVA_HOME=... modules/visual_direction/tools/vd_export_android.sh /tmp/vd-build
```

**Signing**: without the optional secrets `PREVIEW_DEBUG_KEYSTORE_BASE64`, `_USER`, `_PASSWORD`
every CI build is signed with a new disposable debug key, so Android will not install a new build
over the old one: uninstall the preview first (its settings and exported reports in the app
folder are deleted with it). With the secrets every build has the same signature. No key is
stored in the repository or in the artifact.

## Integration notes for Codex (after the owner chooses a style)

1. Do not copy the prototypes into the game as they are; take the chosen style's palette, light
   and shapes (`VDStyle`) and the techniques (shared materials, MultiMesh chunks with LOD,
   dithered see-through) into the game's own world code.
2. HUD: `VDHud` can be added to a `CanvasLayer`; connect its signals to the game's actions and fill
   `items` from the game's quick bar. The icons are `ILIcons` ids, so the registry of the
   interface library maps game ids to images.
3. Tutorial: `VDTutorial.steps` is data; replace `done` callables with checks of the game's state.
4. Keep Compatibility-renderer limits in mind: no instance uniforms on many objects, ≤ 8 lights
   per scene on mobile, MSAA ≤ 2×, shadow atlas ≤ 2048.

## Performance

`tests/vd_perf.gd` → `docs/perf_llvmpipe.json`. Measured on llvmpipe (Mesa software renderer,
Linux, 1496×672): **relative only, not Android numbers**. Real device numbers come from the
preview app's diagnostics.

| Style | Preset | Draw calls | Triangles | Lights | Grass instances | Video MB | Build ms | Frame ms (llvmpipe) |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| A | LOW | 56 | 34k | 1 | 0 | 20 | — | 26.2 |
| A | MEDIUM | 153 | 111k | 2 | 487 | 23 | 302 | 49.1 |
| A | HIGH | 218 | 280k | 2 | 1094 | 35 | 511 | 159.9 |
| A | ULTRA | 247 | 326k | 2 | 1862 | 50 | 651 | 193.2 |
| B | LOW | 56 | 35k | 1 | 0 | 21 | 218 | 26.8 |
| B | MEDIUM | 182 | 138k | 2 | 1307 | 24 | 476 | 59.0 |
| B | HIGH | 231 | 382k | 2 | 2901 | 36 | 544 | 198.7 |
| B | ULTRA | 262 | 472k | 2 | 4995 | 52 | 864 | 252.0 |
| C | LOW | 58 | 35k | 1 | 0 | 23 | 154 | 25.8 |
| C | MEDIUM | 178 | 136k | 3 | 959 | 26 | 331 | 56.7 |
| C | HIGH | 249 | 362k | 3 | 2189 | 37 | 556 | 180.1 |
| C | ULTRA | 290 | 470k | 3 | 3740 | 53 | 715 | 219.5 |

Day scenes; lights are the ones inside the view (night adds windows and lanterns up to the
budget). A at LOW was already built when timing started. Style A is the cheapest, B the most
expensive (dense grass); C sits between them.
