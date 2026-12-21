# Lepus: Abyss: character library

Procedural, stylized, animated 3D characters and wildlife for *Lepus: Abyss* (TASK-ART-003):
the lepus traveller with appearances, outfits and tools, rabbits, foxes, deer, wolves, boars,
birds and fish. Meshes, skeletons and animations are generated in GDScript at runtime from
deterministic parameters. The module ships no models, textures or other third-party files.

- **Engine:** Godot 4.4+ with typed GDScript. Tested on **4.5.1, 4.7.2 (the game's pinned version) and 4.8**.
- **Renderers:** Compatibility (OpenGL 3 / GLES3, the Android target), Mobile and Forward+.
- **Self-contained:** all files live in `res://modules/character_library/`. It needs no project
  settings, autoloads, input actions or plugins. `modules/visual_library/` is optional: only
  `CLFieldProvider` and the demo props use it.
- **Version:** `CharacterLibrary.VERSION` (currently `0.1.0`).

Status, test results and the continuation point are in [`PROGRESS.md`](PROGRESS.md).
Licensing is in [`LICENSES.md`](LICENSES.md). Screenshots are in [`docs/screenshots/`](docs/screenshots).

| | |
|---|---|
| ![lineup](docs/screenshots/cl_lineup.jpg) | ![demo](docs/screenshots/cl_demo_close.jpg) |
| ![actions](docs/screenshots/cl_actions2.jpg) | ![animals](docs/screenshots/cl_animals.jpg) |
| ![birds and fish](docs/screenshots/cl_birds_fish.jpg) | ![in game](docs/screenshots/cl_in_game.jpg) |

## 1. Quick start

```gdscript
# The player character (preset, seed or a CLAppearance resource)
var hero := CharacterLibrary.create_character(&"traveler")
add_child(hero)
hero.set_locomotion(velocity.length())    # idle / walk / run, cadence matched to the speed
hero.do_action(&"chop")                   # equips the axe and loops the chop
hero.anim_event.connect(func(e: StringName) -> void:
	if e == &"hit": tree.damage(1))       # gameplay hook at the moment of impact

# Wildlife: same state names for every species
var fox := CharacterLibrary.create_animal(&"fox", 2)   # species, colour/size variant
add_child(fox)
fox.set_locomotion(speed)                 # idle / walk / run
fox.play_state(&"eat")                    # idle, walk, run, eat, sleep (+ species extras)

# Ambient fish: one MultiMesh, one draw call, animated in the vertex shader
var school := CharacterLibrary.create_fish_school(&"perch", 12, 2.5)
school.position = pond_center + Vector3(0, -0.4, 0)
add_child(school)
```

`fox.auto_locomotion = true` or `hero.auto_locomotion = true` makes a node pick idle, walk or run from
its own horizontal movement. The game then only moves the node.

## 2. Demo scene and tools

| File | Purpose |
|---|---|
| `demo/cl_demo.tscn` | Independent demo: camp by a pond with villagers working (chop, mine, dig/hoe/plant/water, build, fish, sit, rest, sleep, wave), wandering wildlife, flying birds, fish schools, a caught fish flopping. Orthographic isometric camera. Drag or one finger orbits, wheel or pinch zooms, `Space` pauses the animals, `1`/`2`/`3` scale LOD distances. The HUD shows the engine's measured FPS and draw calls. Uses visual-library props when `modules/visual_library/` exists, simple stand-ins otherwise. |
| `tests/cl_test_runner.gd` | Headless test suite (exit code 0 = pass). |
| `tests/cl_shot.gd` | Renders model and animation sheets: `lineup, actions, actions2, tools, closeup, animals, animals_actions, animals_close, birds_fish`. |
| `tests/cl_demo_shot.gd` | Renders the demo and prints draw calls, primitives, frame time and memory. |
| `tools/cl_sandbox.sh` | Creates a throw-away Godot project **outside** the repository that links this module (and the visual library), then runs `test`, `demo`, `shots` or `demo_shot`. |

```bash
GODOT=/path/to/godot modules/character_library/tools/cl_sandbox.sh /tmp/cl_sandbox test
xvfb-run -a env GODOT=/path/to/godot modules/character_library/tools/cl_sandbox.sh /tmp/cl_sandbox shots
```

## 3. Catalogue

### Traveller (`CLCharacter`, 1.7 m at height_scale 1)

- **Appearance** (`CLAppearance`, a `Resource`). The fields are fur and light fur, inner ear, eyes,
  ears (`up`, `lop`, `split`), ear length, girth, height and the outfit colours. Accessories are
  headwear (`none`, `hood`, `straw_hat`, `miner_helmet` with a glowing lamp, `bucket_hat`, `band`),
  a scarf in Lepus colours (ink, bone and violet), a cloak, a backpack with bedroll, a pouch,
  overalls and an apron.
  - **Outfit presets:** `traveler`, `farmer`, `miner`, `fisher`, `abyss`.
  - `CLAppearance.from_seed(n, outfit)` gives endless deterministic variants.
- **Tools** (`CLTools`): `axe, pickaxe, shovel, hoe, fishing_rod, hammer, watering_can, seed_pouch`.
  They come in 5 tiers: `stone, copper, iron, gold, abyssite`. Abyssite tools carry a glowing violet gem.
- **Actions** (`CLHumanoidAnims.CLIPS`; each action equips its tool automatically):

| Clip | Tool | Events | Notes |
|---|---|---|---|
| `idle`, `walk` (1.45 m/s), `run` (3.6 m/s) | | `walk`/`run`: none | locomotion |
| `chop`, `mine`, `dig`, `hoe`, `build` | axe, pickaxe, shovel, hoe, hammer | `hit` | wood, ore, digging, tilling, building |
| `plant` | seed pouch | `plant` | planting |
| `water` | watering can | | watering |
| `fish_cast` → `fish_wait`, `fish_reel` | fishing rod | `cast` | line + bobber drawn while waiting and reeling (can be turned off) |
| `sit`, `rest`, `sleep` | none | | sitting, lying down to rest, sleeping |
| `interact` → `idle`, `wave` → `idle` | | `use` | one-shot |

### Wildlife (`CLAnimal`)

| Family | Species | Variants | Clips |
|---|---|---|---|
| quadruped | `rabbit` (hop), `fox`, `deer` (antlers on even variants, spots on does), `wolf` (mane), `boar` (tusks, bristles) | 6 palettes each (one is an *abyss* palette with glowing eyes), size 0.88 to 1.12 | `idle, walk, run, eat, sleep, alert` |
| bird | `sparrow`, `robin`, `crow`, `gull` | 3 palettes each (some abyss-tinted with glowing eyes), size 0.9 to 1.1 | `idle, walk` (hop), `run` (= `fly`), `fly, glide, eat` (peck), `sleep` |
| fish | `perch`, `trout`, `carp` (incl. koi colours), `catfish` (whiskers), `lanternfish` (abyss, glowing lure and dots) | 2 to 3 palettes, size 0.8 to 1.25 | `idle, walk` (= swim), `run` (fast swim), `eat`, `flop` (caught) |

Gaits are procedural and differ by species:
- walking is a 4-beat lateral walk;
- the fox, deer and wolf gallop;
- the boar trots;
- the rabbit hops.

Every family shares the state names `idle, walk, run, eat`. `CharacterLibrary.species_info(s).states`
lists what a species has, so one AI script can drive every species.

## 4. Public API

### `CharacterLibrary` (static, `core/character_library.gd`)

| Function | Returns |
|---|---|
| `create_character(app = null)` | `CLCharacter`. `app` = seed `int`, preset `StringName` or `CLAppearance`. |
| `create_animal(species, variant = 0)` | `CLAnimal` |
| `create_fish_school(species, count = 10, radius = 2.0, variant = 0, seed = 0)` | `CLFishSchool` |
| `list_species(family = &"")` | `Array[StringName]`, optionally only `&"quadruped"`, `&"bird"` or `&"fish"` |
| `has_species(s)`, `family_of(s)` | |
| `species_info(s)` | `{family, size, walk, run, variants, lod_ranges, states}`. Speeds are in m/s at scale 1. |
| `character_actions()` | every humanoid clip name |
| `humanoid_mesh(app, lod)`, `animal_mesh(s, variant, lod, skinned = true)`, `tool_mesh(tool, tier, lod)` | cached shared `ArrayMesh` |
| `animal_rig(s)`, `animal_library(s)`, `animal_scale(s, variant)` | rig, shared `AnimationLibrary`, size multiplier |
| `prewarm(species = [], variants = 1)` | builds meshes and clips ahead of time, e.g. behind a loading screen |
| `cache_stats()`, `clear_cache()` | |

### Nodes

- **`CLActor`** (`nodes/cl_actor.gd`, base class)
  - Signals: `anim_event(name)` and `action_finished(clip)`.
  - Methods: `play(clip, blend, speed)` and `animation_names()`.
  - Static `lod_camera_offset`: add the camera-to-focus distance of an orthographic or isometric camera.
  - Exports: `anim_full_distance`, `anim_half_distance` and `pause_offscreen`.
- **`CLCharacter`**
  - Exports: `appearance` (setting it rebuilds), `auto_locomotion`, `auto_tools`, `tool_tier` and `draw_fishing_line`.
  - Movement and actions: `set_locomotion(speed)`, `do_action(clip)` and `stop_action()`.
  - Tools: `equip(tool, tier)` and `unequip()`.
  - Other: `get_height()`, plus `line_target` (the world point the line hangs to).
  - State: `action` holds the current non-locomotion clip and `tool` the equipped tool.
- **`CLAnimal`**
  - Exports: `species`, `variant` and `auto_locomotion`.
  - Methods: `set_locomotion(speed)`, `play_state(state)` and `rebuild()`.
  - State: `info` (species info) and `state`.
  - Standing still keeps `eat` and `sleep` playing.
- **`CLFishSchool`** (`MultiMeshInstance3D`): `setup(species, count, radius, variant, seed)` and `draw_distance`.

## 5. Conventions

- **Units and axes:** 1 unit = 1 m, Y up, **front faces +Z**, the left side is +X.
  `rotation.y = atan2(dir.x, dir.z)` turns a model to face `dir`, which is what the game does.
- **Origin:**
  - Characters, quadrupeds and perched birds have the origin at ground contact, centred between the feet.
  - Fish have it at the body centre. The game sets the swimming depth.
  - Flight altitude is the game's: `fly` and `glide` only tuck the legs and flap.
- **Scale:**
  - The traveller is 1.7 m at `height_scale` 1.
  - Animal sizes are real-world-ish. Unscaled LOD0 heights (and lengths with tail): rabbit
    0.39 m to the ear tips (0.47), fox 0.63 (1.13), deer 1.50 with antlers (1.14), wolf 0.95 (1.36),
    boar 0.71 (1.25), sparrow 0.13, crow 0.27, gull 0.29. Fish lengths: perch 0.28, trout 0.39,
    carp 0.46, catfish 0.60, lanternfish 0.36.
  - Variants scale the actor node, and meshes stay shared.
- **Skeletons:** `Skeleton3D` with identity rest rotations.
  - Humanoid bones: `root, hips, spine, chest, neck, head, eye_l/r, ear_l/r, upper_arm_l/r, lower_arm_l/r, hand_l/r, upper_leg_l/r, lower_leg_l/r, foot_l/r, tail`.
  - Quadruped bones: `root, hips, chest, neck, head, eye_l/r, ear_l/r, tail1/2, {fl,fr,bl,br}_{upper,lower,foot}`.
  - Bird bones: `root, body, neck, head, eye_l/r, wing_l/r, wing_l/r_tip, tail, leg_l/r`.
  - Fish bones: `root, head, spine1, spine2, tail, fin_l/r`.
  - To attach props, put a `BoneAttachment3D` on any bone. Held tools use `hand_r` with `CLTools.hold(tool)`.
- **Naming:**
  - Classes are prefixed `CL`, files `cl_*.gd`.
  - Species, tool, outfit and clip ids are lowercase `StringName`s.
  - Cached meshes are named `humanoid|<appearance hash>|<lod>` or `animal|<species>|<variant>|<lod>|<skinned>`.
- **Events:** clips call `_anim_event(name)` on the actor, which emits `anim_event`.
  - Names: `hit`, `plant`, `cast`, `use`, `step`, `bite`, `flap`, `flop`.
  - Callbacks are immediate (same frame).
  - Godot skips a looping clip's method keys if one update step is longer than the whole clip. That
    cannot happen with normal frame steps; off-screen catch-up is capped at 0.5 s.

## 6. Integration with the game

The game's provider contract (game branch, `docs/ARCHITECTURE.md`) is
`create_visual(kind, style) -> Node3D`. The library adds these kinds:

| Kind | Node |
|---|---|
| `traveler` | `CLHeroRoot`: identity root, child `CLCharacter` normalised to 1.7 m with `auto_locomotion` |
| `animal:<species>` | identity root with a `CLAnimal` child (`style` picks the variant), `auto_locomotion` on |
| `fish_school:<species>` | `CLFishSchool` (`style` picks the count and seed) |

Each call returns a new parentless node. The game owns the root's position, rotation and scale.
There are no collisions and no global settings changes. Meshes, skins and clips are shared.

**Option A, together with the visual library (the game's current setup).** In `main.gd`, replace
`VLFieldProvider.new()` with:

```gdscript
scene.provider = CLFieldProvider.new()   # extends VLFieldProvider, so `provider is VLFieldProvider` stays true
```

**Option B, standalone, chaining any other provider:**

```gdscript
var p := CLProvider.new()
p.fallback = VLFieldProvider.new()      # or the game's FieldKit, or null
scene.provider = p
```

Recommended game-side follow-ups. These live in Codex's code, so this module does not change them:

1. `expedition.gd` `update_view()` bobs the hero (`position.y += |sin(stride)| * 0.125`) and rolls it.
   `CLHeroRoot` cancels the roll exactly, but it cannot tell the bob from the terrain height. To avoid
   a doubled bounce, skip the bob for the library's hero:
   `var bob := 0.0 if hero is CLHeroRoot else absf(sin(stride)) * 0.125`.
2. Actions: call `hero.do_action(&"chop")` (or `mine`, `dig`, `hoe`, `build`, `plant`, `water`,
   `fish_cast`, `fish_reel`, `sit`, `rest`, `sleep`) when the player starts one, and `hero.stop_action()` when it ends.
   Moving cancels an action automatically. Use `hero.character.anim_event` (`hit`) to time hits and sounds.
3. Fishing: the game draws its own line from `hero.position + UP * 0.68`. The library's line is off
   for the provider hero (`draw_fishing_line = false`). To use the library's rod-tip line instead,
   set `provider.draw_fishing_line = true` and `hero.character.line_target = float_position`.
4. Tests: `tests/visuals.gd` checks `scene.hero is MeshInstance3D` (the FieldKit traveller). With the
   library hero, check `scene.hero is CLHeroRoot` instead.
5. Export: both presets in `export_presets.cfg` must not exclude `modules/character_library/*`.
6. Wildlife AI (not part of this module): spawn with `create_animal`, move the node, then call
   `set_locomotion(speed)` and `play_state(&"eat" / &"sleep" / &"alert")`. Read speeds and states from
   `species_info()`. The demo's `_update_wanderer()` shows a minimal non-AI choreography.

## 7. Performance and quality scaling

- **One material:** every character, animal and bird uses one shared `ShaderMaterial` (`cl_body`).
  Colour comes from vertex colours, with no textures, and emission comes from vertex alpha.
  - Each actor costs **1 draw call** (the visible LOD), plus 1 per held tool and its shadow pass.
  - Different appearances share the material, so the renderer can sort them together.
- **Mesh LOD:** 3 LODs per model through visibility ranges.
  - Characters switch at 14 / 32 m. Animals switch at size-scaled distances (`species_info().lod_ranges`).
  - Every range is offset by `CLActor.lod_camera_offset` for orthographic cameras.
  - LOD2 casts no shadow. Ranges have no margins: a margin acts as hysteresis and could hide every LOD at a boundary.
- **Animation LOD:**
  - The `AnimationPlayer` runs in manual mode.
  - It updates every frame up to 25 m, every 2nd frame up to 60 m and every 4th frame beyond that.
  - Off screen it does not update at all (`VisibleOnScreenNotifier3D`).
  - Clips are baked once per rig into shared `AnimationLibrary`s (24 to 50 keys per clip).
- **Fish schools:** a `MultiMesh` of the unskinned LOD1 fish, about 200 to 430 triangles per fish.
  Orbits and the body wave run in the vertex shader. One draw call per school, no skeleton, no CPU per fish.
- **Triangle counts** (real, from the test runner):

| Model | LOD0 | LOD1 | LOD2 |
|---|---|---|---|
| traveller (outfit dependent) | 1446 to 1880 | 793 to 1018 | 500 to 628 |
| rabbit / fox / deer / wolf / boar | 1408 / 1240 / 1140 / 1348 / 1080 | 780 / 736 / 736 / 776 / 660 | 542 / 546 / 514 / 558 / 468 |
| birds | 460 to 560 | 280 to 322 | 148 to 168 |
| fish | 436 to 484 | 328 to 432 | 220 to 268 |
| tools | 76 to 128 | 50 to 103 | 50 to 103 |

- **Measured (software rendering, no GPU, Mesa llvmpipe).** These numbers compare scenes with each
  other. They are **not** device FPS.
  - The demo overview shows 11 villagers, 21 wandering animals, 5 flyers and 2 schools: 175 draw
    calls and about 61k primitives, with static memory 53.8 MiB.
  - The demo close-up has 85 draw calls.
  - **No measurement on a real Android or Windows device has been made yet.**
- **For weak devices:**
  - Lower the LOD ranges (the demo's `1` key shows the effect).
  - Keep `pause_offscreen` on and reduce the wildlife count near the camera.
  - Use `fish_school` instead of individual fish, and `prewarm()` behind a loading screen.

## 8. Dependencies

Godot 4.4+ only. `CLFieldProvider` and the demo props optionally use `modules/visual_library/`
(classes `VLFieldProvider` and `VisualLibrary`). The demo loads them by path, so it still runs
without that module. No plugins, addons, autoloads or network access.
