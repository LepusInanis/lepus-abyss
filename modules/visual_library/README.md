# Lepus: Abyss: visual library

Procedural, stylized 3D environment, building and atmosphere assets for *Lepus: Abyss*
(TASK-ART-001 / TASK-ART-002). Everything is generated in GDScript at runtime from a
deterministic seed. The module ships no textures, models or other third-party files.

- **Engine:** Godot 4.4+ with typed GDScript. Tested on **4.5.1, 4.7.2 (the game's pinned version) and 4.8**.
- **Renderers:** Compatibility (OpenGL 3 / GLES3, primary target for Android), Mobile and Forward+.
- **Self-contained:** all files live in `res://modules/visual_library/`. Nothing outside it is
  read or written, and the library needs no project settings, autoloads, input actions or plugins.
- **Version:** `VisualLibrary.VERSION` (currently `0.2.0`).

Screenshots are in [`docs/screenshots/`](docs/screenshots). Status, test results and the
continuation point are in [`PROGRESS.md`](PROGRESS.md). Licensing is covered in [`LICENSES.md`](LICENSES.md).

| | |
|---|---|
| ![overview](docs/screenshots/demo_overview_high.jpg) | ![camp](docs/screenshots/demo_camp.jpg) |
| ![night](docs/screenshots/demo_camp_night.jpg) | ![abyss](docs/screenshots/demo_abyss.jpg) |
| ![in game](docs/screenshots/game_visual_library_day.jpg) | ![snow](docs/screenshots/weather_snow.jpg) |

---

## 1. Quick start

```gdscript
# One tree with LODs (a Node3D with LOD0..LOD2 MeshInstance3D children and visibility ranges)
var tree := VisualLibrary.create(&"tree_oak", 3, &"forest")
add_child(tree)

# A cached, shared ArrayMesh (e.g. for your own MultiMesh)
var mesh := VisualLibrary.get_mesh(&"rock_boulder", 1, 0, &"tundra")

# Mass placement with MultiMesh, LOD and quality-scaled density
var scatter := VLScatter.new()
scatter.size = Vector2(32, 32)
scatter.world_seed = 1234
scatter.chunk = Vector2i(0, 0)
scatter.biome = &"meadow"
scatter.height_fn = func(x: float, z: float) -> float: return my_height(x, z)
scatter.add_rule(&"tree_oak", 1.2)
scatter.add_rule(&"grass_tuft", 60.0, {"align_to_normal": 0.6})
add_child(scatter)
scatter.build()

# Sky, sun, fog, day-night and weather
var atmo := VLAtmosphere.new()
atmo.biome = &"meadow"
add_child(atmo)
var weather := VLWeather.new()
weather.atmosphere = atmo
weather.follow = $Camera3D
add_child(weather)
weather.kind = VLWeather.Kind.RAIN

# Quality tier (LOW / MEDIUM / HIGH / ULTRA)
VLQuality.set_level(VLQuality.detect_default())
```

## 2. Demo scene and tools

The demo scene is `res://modules/visual_library/demo/vl_demo.tscn`. It is a standalone island
(about 120 m across) with meadow, forest, a snowy mountain with ore outcrops, a beach, a pond, an
Abyss corruption zone and a camp with a cabin, shed, garden, campfire, chest, workbench and shelter.
It also has an asset gallery at x = 160.

- Controls: WASD or drag pans; Q/E or right-drag rotates; the wheel, Z/X or a pinch zooms.
- Buttons switch view, quality tier, weather and time of day, and toggle the day-night cycle.
  The label shows **measured** FPS, draw calls, objects and primitives.

The game's `project.godot` is not touched. To run anything, create an isolated project
outside the repository that links to this folder:

```bash
GODOT=/path/to/godot modules/visual_library/tools/vl_sandbox.sh /tmp/vl_sandbox test     # headless tests
GODOT=/path/to/godot modules/visual_library/tools/vl_sandbox.sh /tmp/vl_sandbox demo     # open the demo
xvfb-run -a modules/visual_library/tools/vl_sandbox.sh /tmp/vl_sandbox shots 2           # demo screenshots
xvfb-run -a modules/visual_library/tools/vl_sandbox.sh /tmp/vl_sandbox gallery           # galleries
```

| Script | Purpose |
|---|---|
| `tests/vl_test_runner.gd` | Headless suite. Exit code 0 means pass. Prints the triangle budget table. |
| `tests/vl_demo_shot.gd` | `-- <out_dir> [quality 0-3] [shot,shot]` renders demo views and prints draw calls. |
| `tests/vl_gallery_shot.gd` | `-- <out_dir> [biome] [category,...]` renders one image per category. |

## 3. Asset catalogue (80 assets)

Every asset has several deterministic **variants** (shape, size, colour jitter) and 1 to 3 **LODs**.
`VisualLibrary.list_assets(category)` and `get_info(id)` return the live list: variants, LOD
distances, radius, height, collision hint and shadow class.

| Category | Asset ids |
|---|---|
| tree | `tree_oak`, `tree_fruit`, `tree_pine`, `tree_birch`, `tree_palm`, `tree_dead`, `tree_abyss`, `tree_mushroom` |
| bush | `bush_round`, `bush_berry`, `bush_flowering` |
| plant / grass / flower | `fern`, `reeds`, `cactus`, `lily_pad`, `grass_tuft`, `grass_tall`, `grass_dry`, `flower_daisy`, `flower_tulip`, `flower_bell`, `flower_lunar`, `flower_patch` |
| mushroom | `mushroom_red`, `mushroom_brown`, `mushroom_glow` |
| rock / ore | `rock_boulder`, `rock_small`, `rock_slab`, `rock_spire`, `crystal_cluster`, `ore_copper`, `ore_iron`, `ore_gold`, `ore_silver`, `ore_coal`, `ore_crystal`, `ore_abyssite` |
| deadwood / decor | `log_fallen`, `stump`, `branch_pile`, `driftwood`, `seashell`, `bones` |
| surface | `terrain_patch` (heightfield demo), `water_plane` |
| building | `wall_wood`, `wall_wood_window`, `wall_wood_door`, `wall_stone`, `wall_stone_window`, `wall_stone_door`, `floor_wood`, `floor_stone`, `roof_thatch`, `roof_shingle`, `roof_shingle_ridge`, `roof_thatch_ridge`, `roof_hip_shingle`, `roof_hip_thatch`, `roof_gable_wood`, `door_wood`, `window_wood`, `fence_wood`, `fence_post`, `fence_gate`, `stairs_wood`, `pillar_wood`, `pillar_stone` |
| prop | `campfire`, `torch`, `lantern_post`, `lantern_hanging`, `chest_wood`, `workbench`, `shelter_lean_to`, `crate`, `barrel`, `bedroll`, `banner_lepus` |

Ground surfaces (grass, soil, sand, stone, snow and the Abyss layer) are one splat **terrain material**
(`VLMaterials.get_material(&"terrain", palette)`) driven by vertex colours, plus
`VLMaterials.surface_material(layer)` for single-layer tiles. Water comes in two quality
levels: a depth-tinted shader with foam and ripples, and an opaque fallback.

Animated and interactive parts are separate pivots created by `create()`:
`door` (the wall door leaf, hinged at its local origin), `gate` (the fence gate) and `lid` (the chest lid, hinged at the back).
Fire and light **attachments** become `VLFireFX` (flame cards, embers, flickering light) and
`VLFlickerLight` nodes. Use `create(id, v, biome, {"fx": false})` to skip them.

## 4. Public API

### `VisualLibrary` (static, `core/visual_library.gd`)

| Method | Description |
|---|---|
| `list_assets(category := "") -> PackedStringArray` | Registered ids, optionally filtered by category. |
| `list_categories()`, `has_asset(id)`, `get_info(id) -> Dictionary`, `lod_count(id)` | Registry queries. |
| `create(id, variant := 0, biome := &"meadow", opts := {}) -> Node3D` | Node with LOD children, part pivots and FX. `opts`: generator options, `"lods": false`, `"fx": false`. |
| `get_mesh(id, variant := 0, lod := 0, biome := &"meadow", opts := {}) -> ArrayMesh` | Cached shared mesh. Treat it as read-only. |
| `get_extras(...) -> Dictionary` | `{"parts": {name: {mesh, pivot}}, "attachments": [...]}` |
| `build(...) -> VLMeshBuilder` | Uncommitted geometry, for merging into your own meshes. |
| `seed_for(id, variant, extra_seed := 0) -> int` | Deterministic seed used by the generators. |
| `pick_variant(id, world_seed, cell: Vector2i) -> int` | Stable variant for a world cell. |
| `palette_of(biome) -> VLPalette` | Biome palette (StringName or VLPalette). |
| `make_collision_shape(id) -> CollisionShape3D` | Optional simple collision hint (cylinder, sphere, capsule, box, or a trimesh of LOD0 for composite pieces). The game owns physics. |
| `prewarm(ids, biome, variants := -1, lods := -1) -> int` | Builds meshes ahead of time, for loading screens. |
| `cache_stats()`, `clear_cache()` | Mesh cache diagnostics and reset. |
| `lod_camera_offset: float` (static var) | Added to every visibility range. For an orthographic or isometric camera, set it to the camera's distance from its focus point. |

Generator options that `opts` accepts: `"seed"` (extra seed), `"size"` (0 to 1, for trees, rocks and ores),
`"height"` (wall height for walls, doors, pillars and stairs; default 2.5 m), `"rise"` (hip roof height),
`"with_door"` (door walls), `"violet"` (lantern accent), `"span"` (gable) and `"fruit"` (oak).

### Other classes

| Class | File | Role |
|---|---|---|
| `VLMeshBuilder` | `core/vl_mesh_builder.gd` | Procedural geometry: box, tube, blob, blade, disc, heightfield and more. Handles vertex colours, wind data and surfaces. |
| `VLPalette` | `core/vl_palette.gd` | Biome colours: `meadow`, `forest`, `autumn`, `beach`, `desert`, `tundra`, `swamp`, `abyss`. |
| `VLMaterials` | `core/vl_materials.gd` | Shared materials, and the globals `set_wind`, `set_wetness`, `set_snow`, `set_grass_interactor`, `set_grass_fade` and `set_water_high_quality`. |
| `VLQuality` | `core/vl_quality.gd` | Tiers with `set_level`, `get_setting` and `detect_default` (desktop selects HIGH; mobile selects MEDIUM, or LOW with the Compatibility renderer; web selects MEDIUM). |
| `VLScatter` | `nodes/vl_scatter.gd` | Chunked MultiMesh placement with one MultiMeshInstance3D per (asset, variant, LOD). `add_rule(id, density_per_100m2, opts)`. |
| `VLAtmosphere` | `nodes/vl_atmosphere.gd` | WorldEnvironment, sun and moon, sky, depth fog, and `time_of_day`, `advance_time`, `fog_amount`, `overcast`. |
| `VLWeather` | `nodes/vl_weather.gd` | `CLEAR`, `RAIN`, `STORM`, `SNOW` and `FOG`, with CPU particles that follow a node. Drives wetness, snow cover and wind. |
| `VLFireFX`, `VLFlickerLight` | `nodes/` | Animated fire, embers and light. |
| `VLIsoCamera` | `demo/vl_iso_camera.gd` | Demo isometric orthographic camera rig with mouse, keyboard and touch controls. |
| `VLFieldProvider` | `integration/vl_field_provider.gd` | Adapter for the game's `create_visual(kind, style)` provider contract (section 6). |

`VLScatter.add_rule` options: `scale_min`/`scale_max`, `max_variants`, `align_to_normal`,
`min_slope_normal_y`, `random_tilt`, `y_offset`, `gameplay` (exempt from quality density
scaling), and `min_quality` (the rule is skipped below this tier). Callables `height_fn(x, z)`,
`mask_fn(x, z, id) -> float` and `normal_fn(x, z)` connect the scatter to any terrain.

## 5. Conventions

- **Scale and anchor.** 1 unit = 1 m, Y is up and the origin is the ground contact point. Exceptions:
  `lantern_hanging` hangs below its hook, roofs have their eaves at y = 0 and are placed on
  top of the walls, and the tests list every exception. Fronts face **+Z**. Rocks and ores sit slightly
  embedded, never floating, and a test checks this.
- **Building grid.** The cell is 2 m. Walls span x from -1 to 1, are centred on z = 0, run from y = 0 to the wall height (2.5 m by default) and face +Z outwards.
  Wood walls are 0.18 m thick and stone walls 0.3 m. Floors run from y = 0 to 0.2 over a 2 × 2 m tile. Slope roofs go from the eave at z = +1 to the ridge at z = -1.
  Doors are 1.0 × 2.0 m and hinged at their local origin. Windows are 0.9 × 0.85 m with the sill at 0.95 m.
- **Naming.** Asset ids use `category_variant` in snake_case. Scripts are named `vl_*.gd` with
  `class_name VL*`, and shaders are named `vl_*.gdshader`.
- **Vertex data.** `COLOR.rgb` holds the albedo, authored in sRGB and linearised in the shader on Forward+ and Mobile.
  `COLOR.a` is the cover mask: 1 means natural (moss or sand, plus snow), 0.5 means man-made (snow only) and 0 means no cover.
  `UV2.x` is the wind sway weight (on terrain it is the Abyss weight) and `UV2.y` is leaf flutter.
- **Surfaces.** One material per surface type is shared by all assets of a biome:
  `terrain, prop, metal, glass, foliage, leaf, grass, glow, water, fire`. A typical asset has 1 to 3 surfaces,
  so 1 to 3 draw calls.
- **Determinism.** The same id, variant, LOD, biome and options always give an identical mesh,
  using an FNV seed and PCG `RandomNumberGenerator`. Tests compare geometry fingerprints.

## 6. Integration with the game

The game branch (`docs/ARCHITECTURE.md`) defines an optional visual provider. The Expedition view
calls `provider.create_visual(kind, style)` and falls back to its built-in FieldKit whenever the
provider is missing or returns `null`. `VLFieldProvider` implements that contract:

```gdscript
# main.gd, before scene.setup(...): the only line the game needs
scene.provider = preload("res://modules/visual_library/integration/vl_field_provider.gd").new()
```

| kind | Library model | Normalisation |
|---|---|---|
| `tree` | `tree_oak`, `tree_pine`, `tree_birch` or `tree_fruit`, picked by style bucket | height 3.8 m |
| `stone` | `rock_boulder` | width 1.2 m |
| `camp` | `shelter_lean_to` plus `campfire` (with fire FX and light) | fits a 2 m footprint, centred |
| `wall`, `window`, `door`, `door_open` | `wall_wood*` (or `wall_stone*`) with height 2.05 m; `door_open` swings the leaf 100° | game grid |
| `fence` | `fence_wood` | |
| `base`, `floor` | `floor_stone`, `floor_wood`, lowered so the tops sit at 0.05 and 0.08 m | |
| `roof` | `roof_hip_shingle` (or thatch), eaves at 2.0 m | |
| `chest`, `bench`, `fire`, `crystal` | `chest_wood`, `workbench`, `campfire`, `crystal_cluster` | fits the game footprint |
| `traveler` and anything else | `null`, so FieldKit is used | |

Contract guarantees, checked by `_test_provider` in the test runner:

- Every call returns a new parentless node whose root transform is the identity, so the game is free to set position, rotation and scale.
- Contract sizes are met, and ground contact is at y = 0.
- No collision objects are created.
- Static kinds have no lights, particles or scripts.
- The same style always reuses the same shared mesh.

Options are public variables: `biome`, `tree_species`, `wall_material` (`wood` or `stone`),
`roof_material` (`shingle` or `thatch`) and `use_lods`.

**Integration steps for the game owner (Codex):**

1. Remove `modules/visual_library/*` from `exclude_filter` in both export presets.
2. Add the provider line above.
3. Optionally call `VLQuality.set_level(...)` from the game's quality setting (0 to 3 map to LOW to ULTRA).
   You can also call `VLMaterials.set_wind(...)` and `set_wetness(...)`/`set_snow(...)` from game weather.
4. Run the game tests. Then load a fixed seed with FieldKit and with the provider, compare object
   IDs and saves, and measure frame time on an Android device.

This has been verified in a temporary copy of the game branch (commit `7f734cd`) on Godot 4.7.2.
`scripts/test.sh` passes with the provider plugged in: 23, 93, 12 and 22 checks with 0 failures, and no errors
in the import log. `tests/capture.gd` renders the comparison screenshots in `docs/screenshots/game_*.jpg`.

## 7. Performance and quality scaling

| Setting | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| scatter density | 0.45 | 0.7 | 1.0 | 1.3 |
| LOD distance scale | 0.6 | 0.8 | 1.0 | 1.5 |
| variants per scattered asset | 2 | 3 | 4 | 6 |
| finest LOD | LOD1 | LOD0 | LOD0 | LOD0 |
| tree / prop / light shadows | off / off / off | on / off / off | on / on / off | on / on / on |
| water | opaque | depth + foam | depth + foam | depth + foam |
| embers / glow / SSAO | off / off / off | on / off / off | on / on / off | on / on / on |
| fog | depth | depth + height | depth + height | + volumetric (Forward+ only) |
| max lights | 2 | 4 | 8 | 16 |

These choices keep mobile cost down:

- **Geometry.** All geometry is low-poly flat-shaded, with vertex colours and no textures except one shared 256² noise texture.
  At LOD0, trees use 140 to 1600 triangles, grass tufts 24 to 48, and building pieces 24 to 1000. The full table is printed by the test runner.
- **Materials and draw calls.** About 10 materials per biome are shared by every asset. Scattered vegetation uses MultiMesh.
  The number of distinct variants per asset is capped per tier, because draw calls grow with variants × LODs.
- **Shaders.** Wind, snow and moss are computed in shaders, so CPU cost per frame is zero. Fire is shader-animated cards.
  Rain and snow are CPU particles that follow the camera.

Measured numbers come from a **software renderer** (Mesa llvmpipe, Compatibility, 1600×900, no GPU).
They are for **relative** comparison only and are **not** device benchmarks:

| Demo view | LOW draw calls / primitives | HIGH draw calls / primitives |
|---|---|---|
| island overview (whole map) | 297 / 73k | 989 / 367k |
| camp | 169 / 45k | 556 / 237k |
| camp at night | 154 / 44k | 508 / 219k |

The game branch ran the settlement capture with FieldKit and with `VLFieldProvider`, at 248 objects with the same scene on the same software renderer.
Frame time was 47.0 ms with FieldKit and 50.8 ms with the provider. Godot RAM was 45.2 MiB and 51.1 MiB.
**No FPS on a real Android or Windows device has been measured yet.**

## 8. Dependencies

- Godot 4.4+ engine features only: `ArrayMesh`, `MultiMesh`, `FastNoiseLite`, `CPUParticles3D`, `ProceduralSkyMaterial` and shader includes.
- No addons, autoloads, input actions, network access or third-party assets.
- `*.uid` files are Godot 4.4+ resource ids and should stay committed next to their scripts.
- `docs/` holds `.gdignore`, so screenshots are never imported into the game.
