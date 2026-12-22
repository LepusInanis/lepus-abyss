# TASK-ART-011: integration contracts

Branch `claude/world-graphics-ui-0.4.5` (base `claude/rpg-foundation-0.4.4`, PR #14). All files are in
`modules/visual_direction/`. No game rule is changed. `INTEGRATION_010.md` still applies; the
classes Game Core already uses (VDHeart, VDBar, VDUI, VDCreator, VDRaces, VDGear, VDHero) keep
their members.

**Demo data.** A screen shows demo values only when its host lacks the method named below. As soon as
the host has the method, only the host's values are shown.

## 1. Order of adoption

| Step | Take | Needs |
|---|---|---|
| 1. Night safety | `core/vd_shader_warmup.gd`, `core/vd_light_budget.gd`, `shaders/vd_light_fake.gdshader` | section 2 |
| 2. Scrolling | `ui/vd_touch_scroll.gd` | one node, no changes in the menus |
| 3. HUD layout | `ui/vd_hud*.gd`, `ui/vd_joystick.gd`, `ui/vd_round_button.gd` | section 5 |
| 4. Menus | `menus/*.gd`, `ui/*.gd` | sections 6–8 |
| 5. Ground, water, zones | `world/vd_ground.gd`, `world/vd_zone.gd`, `shaders/vd_terrain`, `vd_water`, `vd_foliage`, `vd_lit`, `vd_common`, `core/vd_atmosphere.gd` | section 3 |
| 6. Cutaway | `core/vd_occlusion.gd` | section 4 |

Do not import `export/`, `app/` or `tests/`: they are the preview and its checks.

## 2. Night: warm-up and lights

**Warm-up.** The stall came from compiling many shader variants in one frame. Run once behind the
loading screen, and again after a preset change or when a new region is streamed in (only new
combinations are compiled):

```gdscript
var w := VDShaderWarmup.new(); add_child(w)
await w.run(world_root, sun, environment, VDShaderWarmup.play_states(preset))
```

**Lights** (`rendering.view`: modules register sources with id, position, colour, range, priority):

```gdscript
var lights := VDLightBudget.new(); world.add_child(lights)
lights.setup([], quality, func(x, z): return ground_y(x, z))        # again after a preset change
lights.add_source({"id": "tide_square.lamp.3", "kind": &"lantern", "pos": p, "ground": floor_y})
lights.move_source("hero.torch", p)       # every frame is fine
lights.remove_source("tide_square.lamp.3")
lights.focus = hero.global_position       # every frame
lights.set_look(dusk, abyss)              # 0..1 each, when they change
```

* `kind` gives ready values: campfire, forge, torch, brazier, lantern, window, crystal, rune, magic,
  mushroom. `color`, `energy`, `range`, `priority` (lower = more important), `night_only`, `abyss`,
  `flicker` override them.
* Every source costs an instance in two shared draw calls (ground pool, halo). Real `OmniLight3D`:
  0 / 1 / 2 / 3 on mobile, 1 / 3 / 6 / 8 on desktop, for the whole world, without shadows.
* `setup()` clears the registrations, so sources must be registered again after it.
* **Architecture:** pass `building.view.lights` here instead of creating lights in building scenes. Give
  `ground` = the floor height, otherwise the pool is drawn 1.5 m below the source. Remove the sources
  of a floor that is not shown.
* Register sources of loaded regions only.

**Atmosphere.** `VDAtmosphere` owns the sun, the ambient light, fog and exposure for B / C at any time
of day, and `place` &"surface", &"dungeon", &"cave", &"tower", &"abyss". After `apply()` call
`VDMaterials.configure_look(&"B", atmosphere.light, abyss, dusk, preset)`. If Game Core keeps its own
sun, take only the values from `VDStyle.look_light(&"B", abyss, dusk)`.

## 3. World graphics

```gdscript
var g := VDGround.new(Rect2(x, z, 32, 32), preset.terrain_step)
g.build(height, paint)     # height(x, z); paint(x, z, y, slope) -> [Color base, Vector4(earth, sand, rock, wet), ao]
mi.mesh = g.mesh(VDMaterials.get_set(VDZone.style(&"autumn")).terrain)
```

* A border between layers lies where a weight crosses 0.5; the shader gives it a crisp natural edge.
  Neighbouring chunks join without seams.
* Water: `VDMaterials.get_set(style).water`; vertex UV.x = depth 0..1, UV.y = metres to the shore.
* Zones (`VDZone.DEFS`): forest, meadow, highland, autumn, swamp, snow, coast, steppe. A zone is a
  palette, a mix of plants and drifting air particles over the same models. `VDZone.mesh(zone, kind,
  variant, lod)`, `pick_tree(zone, roll)`, `amount(zone, kind)`. `amount` never exceeds 1, the forest's
  density. `VDZone.register(id, def)` adds the game's own zone.
* Kinds: oak, pine, birch, bush, fern, grass, flowers, mushrooms, reeds, lily, rock, boulder, stump, log,
  menhir, crystals. MultiMeshes of trees need colours and custom data (custom.x = cutaway).
* The shortest complete example is `build()` in `tests/vd_zone_shot.gd`.
* Placement, seeds and resource nodes stay with Game Core.

## 4. Cutaway and interiors (`camera.view.occlusion_role`)

| Role | Call | Behaviour |
|---|---|---|
| roof, upper | `add_building(body, roof, ...)`: materials in `roof` | open completely while the hero is inside the footprint |
| wall | the same call: materials in `body` | open as a clean circle over the hero; inside, the lower 0.9 m always stays |
| tree | `add_tree(...)` | circle with a wavy edge |
| prop, floor, furniture | do not register | never transparent |

The opening has no dither dots and no blending. Shadow passes are not cut, so shadows stay. Nothing is
scaled. The camera angle is not touched. Materials must use `vd_lit` / `vd_foliage` or include
`vd_common.gdshaderinc` and call `vd_cut` as those do.

## 5. HUD

* `VDHud.set_custom(layout)` / `custom()`. A layout is plain data (`VDHudLayout`); store it with the
  local settings. `VDHudLayout.normalize()` accepts any stored value.
* `VDHudEditor` edits the live HUD and calls `app.save_hud_layout(layout)`.
* Signals: `open_menu(id)` with inventory, character, build, map, book, settings.
* The test bar, FPS and the prototype list belong to the preview's developer mode, not to the HUD.

## 6. Menus: what the host provides

`menu.setup(host)`; the host is any Node. Full comments with shapes are at the top of each file.

| Screen | Host methods |
|---|---|
| `VDBags` | `inventory_model()` -> `VDInvRemote` |
| `VDLoot` | `loot_view()`, `loot_work(id)` |
| `VDCharacter` | `character_view()`, `open_panel(id, parent)` |
| `VDStation` | `workshop_view(station)`, `craft_start(id)`, `activity_view()`, `activity_act(type, data)`, `craft_cancel()` |
| `VDJournal` | `professions_view()` |
| `VDBestiary` | `bestiary_view()`, `open_map(place, parent)` |
| `VDMap` | `map_view()`, `map_mark(pos)` |
| `VDEncyclopedia` | `encyclopedia_view()`, `open_panel(id, parent)` |
| `VDSettings` | `settings_view()`, `settings_set(id, value)` |

**Inventory** (`inventory.view`, `loot.view`):

```gdscript
var inv := VDInvRemote.new()
inv.catalog = ...                                            # id -> VDInvModel.CATALOG row
inv.view = func(): return game.inventory_view()              # {state_rev, limit_grams, data: {containers, items, hotbar}}
inv.command = func(type, data): return game.execute(type, data)   # {ok, reason, state_rev}
inv.refresh()
```

Commands: `inventory.move`, `inventory.split`, `inventory.sort`, `hotbar.assign`, `loot.take`. Each
carries `state_rev`. `VDInvRemote` never changes an item itself; it shows the next snapshot.
**To agree with Game Core:** `limit_grams` and these command names are my proposal; contracts v1 name
the view types only.

**Hands-on professions:** `VDActivity.create(kind)` with forge, smelt, cook, fish; anything else gets a
plain ring. The game sends the state and receives `hit`, `bellows`, `stir`, `take`, `reel`. Timing and
quality belong to the game. `VDActivity.register(kind, script)` adds a craft. `vd_activity_demo.gd` is
only for the preview.

## 7. Models (Character Studio)

`VDModelSource.use_studio(preload("res://studio/studio_view.gd"))`, or `VDModelSource.provider` = an
object with `creature(ref, lod)` / `hero(view, lod)`. null means the old library is used. A variant the
studio has not made keeps the old model; it is not shown as an ordinary animal. Checked against `ea86e02`;
C03 has moved on since (71c774d), so repeat the check when it is taken. `VDCreator` still builds `VDHero`:
appearance options for studio bodies need a list of options from Character Studio first.

## 8. Full-screen menus

While an opaque menu is open the 3D render is off (`Viewport.disable_3d`) and one still picture is
behind it. The scene tree is not paused. Closing returns the render and frees the picture. A nested menu
returns to its parent and the same tab. The code to copy is `_freeze_world()`, `_open()`, `close_panel()` in
`app/vd_preview.gd`.
