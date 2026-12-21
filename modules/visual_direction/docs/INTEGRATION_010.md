# TASK-ART-010: integration contracts for Codex

Branch `claude/rpg-foundation-0.4.4` (base `claude/visual-overhaul-0.4.3`, PR #13).
Everything lives in `modules/visual_direction/`. The game's mechanics are not changed. All
numbers, recipes, knowledge and talents in this module are **demo data** to show the visuals.

The windows are written against small adapters. To connect a window, replace its adapter with
the game's data and route its buttons to the game's commands. The window only needs the
result of each command: `{ok: bool, reason: String, ...}`.

## 1. Night performance and light budget (priority fix)

* `core/vd_light_budget.gd` (VDLightBudget): any number of light sources costs two draw
  calls (ground light pools + halos in MultiMeshes, `shaders/vd_light_fake.gdshader`); only a
  small per-preset pool of real `OmniLight3D` follows the most important sources around the
  hero, with a fade. `lb.setup(defs, VDQuality.HIGH, height_fn)`, `lb.set_look(dusk, abyss)`,
  `lb.focus = hero.global_position`; defs `[pos, colour, energy, range, night_only, priority,
  (abyss)]`. Towns, forges and dungeons register their lamps the same way.
* Night glow and fog use a separate, cheaper path on mobile; see `docs/NIGHT_PERFORMANCE.md`.
* `app/vd_session_log.gd` writes `user://diagnostics/session_current.json` every few seconds (the previous run is kept as `session_previous.json`):
  phase, preset, style, FPS, lights, memory. It survives a crash. The next start shows the
  last unfinished session.
* The real device cause of the v2 night crash is **not proven**. The Compatibility-renderer
  `instance uniform` limit found in 009 is a known risk, not a confirmed cause.

## 2. Heroes (races, creator, gear)

```gdscript
var hero := VDHero.new()
hero.look = VDRaces.default_appearance(&"draconid")   # race + appearance options
add_child(hero)                                        # CLCharacter API: do_action, set_locomotion
hero.wear(["bag.frame", "armor.cuirass_iron", "armor.helm_iron"])
hero.set_weapons(["weapon.sword_iron", "weapon.shield_iron"], true)  # drawn / stowed
```

* `VDRaces`:
  * `IDS` are lepus, human and draconid.
  * `OPTIONS` defines the creator rows.
  * `get_def(race)` returns the name, rig proportions and sockets.
  * **No racial bonuses.**
* `VDGear.ITEMS` lists the bags (slots, max grams, accepted categories) and the armour.
  * `VDGear.WEAPONS` maps game ids to weapon-library models.
  * `VDGear.KITS` holds demo outfits.
  * `normalize(ids)` keeps one item per slot.
  * `grams(ids)` returns the weight.
* Gear meshes are cached per race, build and item set. They are skinned to the hero's
  skeleton. Each item set is one extra draw call per LOD.
* `menus/vd_creator.gd` (VDCreator) emits `applied(look)`. The preview saves the look in
  `user://preview.cfg`. In the game, store it in the character record. The appearance change
  belongs in the settings.

## 3. Physical inventory and loot (TASK-013 shape)

* `menus/vd_inv_model.gd` (VDInvModel) is the adapter. `snapshot()` has the TASK-013
  example shape:
  * `containers`: id, kind (equipped / backpack / belt / extra / profession / corpse /
    chest / ground), item, slots;
  * `items`: id, def, count, in, slot, quality, life;
  * `hotbar`.
* The commands the windows call are listed below. Codex replaces each one with the game's
  command that has the same meaning:

| Window action | Adapter call | Expected rule (as in TASK-013) |
|---|---|---|
| tap item, tap slot | `move(item, container, slot)` | merge same def + quality, else swap; refusal reason |
| "Отделить N" | `split(item, n)` | exactly one new id |
| "Сортировать" | `sort_bag(container)` | ids kept |
| quick bar | `assign_hotbar(index, item)` | hotbar follows the surviving id on merge |
| take off a bag | `can_unequip(bag)` | a non-empty bag cannot come off |
| loot: 1 / part / all | `take(item, "one" \| "quantity" \| "all", n)` | partial stacks first, then free slots; mass limit |
| loot: take everything | `take_all(source)` | same, per row with reasons |

* Refusal reasons are shown as given, for example "Перегруз: предел 40 кг",
  "Сумки не выдержат больше веса", "Нет свободных ячеек" or
  "Травничья сумка принимает только: …".
* Mass is in grams. `CARRY_LIMIT` (40 kg) and the per-bag limits are demo numbers.
* `VDUI.icon(def_or_icon_id)` loads the module's own icons first, from
  `ui/icons/<id with . replaced by _>.png` (43 icons from `tools/vd_icon_bake.gd`). Other
  ids fall back to `ILIcons` of the interface library.

## 4. Character menu and professions

* `menus/vd_character.gd` shows demo values. It needs:
  * level, XP and free points;
  * attributes;
  * practical skills `[icon, name, level, progress]` with a "how it grows" text;
  * directions of development;
  * effects;
  * known factions `[icon, name, standing -1..1, rank, known]`;
  * statistics.
* The equipment tab reads `hero_look` and `hero_kit` from the app.
* `menus/vd_station.gd` (VDStation):
  * `STATIONS` maps a station to its professions and to the station names it provides.
  * A recipe is `[id, profession, result def, count, ingredients [[def, n]], station,
    tools [defs], skill level, seconds]`.
  * `reason(recipe)` returns the first blocking reason in this order: station, skill, tool,
    missing ingredients with have / need.
  * `craft_now(id)` is the demo craft. In the game, the "Изготовить" button calls the game's
    craft command and only shows its result.
* A station opens only its own professions. The smithy opens at the forge and cooking opens
  at the campfire.

## 5. Bestiary and creature variants

* `creatures/vd_bestiary_data.gd` (VDBestiaryData) is the knowledge adapter.
  * Every fact has a study threshold.
  * `known(entry)` returns only the facts that have been learned, plus the `hidden` count.
  * Unknown facts are **absent** from what the window receives, so they cannot leak.
  * `matches(known, query)` searches known facts only.
  * Codex supplies the study degree and the knowledge sources (observation, hunting,
    butchering, books, stories).
* `creatures/vd_creature_variants.gd` (VDCreatureVariants):
  * A variant is `{species, base, name, rarity, scale, recolor, extras}`.
  * Its mesh is the character-library species mesh with recoloured vertices and reusable
    features added before commit. That gives 1 surface per LOD, with the rig, animations and
    `CLAnimal` states shared.
  * `create(id)` returns a `VDVariantAnimal`, which is a `CLAnimal`, so the future AI drives
    every variant the same way.
  * There are deer variants only for now. Adding a variant for another quadruped is a data
    entry.
* The full model gallery (`menus/vd_creature_gallery.gd`) is a developer tool. It is not a
    player menu.

## 6. Talents

* `menus/vd_talent_catalog.gd` has 15 demo directions (12 from 009 plus naturalist, hunter
  and butchering) in the TASK-013 talent and layout shape.
  * Ids are permanent. Requirements point to earlier talents (acyclic). Each direction has an
    explicit root.
  * `synthetic(n)` builds a performance-only graph. The filter fixes of 009 are kept.

## 7. Performance notes (measured on llvmpipe in the sandbox, NOT Android numbers)

| Item | LOD0 / LOD1 / LOD2 triangles |
|---|---|
| Hero lepus / human / draconid | 6490 / 5404 / 5151 (LOD0) |
| Gear kits | 448–1300 extra (LOD0) |
| Deer common (character library) | 1140 / 736 / 514 |
| Deer albino / old / moon / elite | 1188–1740 / 784–1204 / 562–702 |

* **Full-screen menus freeze the world.**
  * Before: about 400k primitives and 255–433 draw calls per frame were still rendered under
    an opaque menu.
  * Now: when a menu opens, the last world frame becomes a static half-size RGB backdrop
    (~4 MB on a QHD+ phone) and the main viewport skips 3D (`Viewport.disable_3d`).
  * Measured in the sandbox at 1496×672 with a menu open: 3k–34k primitives and 31–209 draw
    calls. The bestiary and the equipment tab still render their own one-model viewports.
  * Menus that keep the world visible (building, farming) are not frozen.
* There are 43 own icons, 128 px lossless, loaded on demand: about 2.8 MB of video memory
  when all of them are shown.
* No FPS value from this sandbox may be read as an Android measurement. Use the preview's
  diagnostics export on the device.
