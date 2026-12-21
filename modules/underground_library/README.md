# Underground Library: caves, ancient ruins and the Abyss

**Lepus: Abyss, TASK-ART-004.** This is a procedural visual library for the underground part of the game. It covers 89 assets in 12 categories and 9 biomes, each biome with its own palette and atmosphere. It also includes a MultiMesh scatter, a chamber kit for the isometric cutaway, a light budget, particles, 4 quality tiers and a demo with nine territories.

- Everything is original and generated in code. There are no textures, models or downloaded files.
- Godot 4.4+ (tested on 4.5.1, 4.7.2 and 4.8), typed GDScript.
- The Compatibility renderer is the main target. The Mobile renderer (Vulkan) was also checked.
- Everything lives in `modules/underground_library/`. It does not depend on `visual_library` or `character_library`.
- **Not included** (by design): world generation, combat, AI, collisions. The library only answers *what something looks like*. *Where it goes* is decided by Codex's game code.

![Overview](docs/screenshots/ul_overview.jpg)

| | | |
|---|---|---|
| ![](docs/screenshots/ul_zone_1_stone.jpg) | ![](docs/screenshots/ul_zone_2_crystal.jpg) | ![](docs/screenshots/ul_zone_3_fungal.jpg) |
| ![](docs/screenshots/ul_zone_4_lake.jpg) | ![](docs/screenshots/ul_zone_5_ruins.jpg) | ![](docs/screenshots/ul_zone_6_mine.jpg) |
| ![](docs/screenshots/ul_zone_7_lava.jpg) | ![](docs/screenshots/ul_zone_8_ice.jpg) | ![](docs/screenshots/ul_zone_9_abyss.jpg) |

Per-category galleries are in `docs/screenshots/ul_gallery_*.jpg`. There is also a LOW vs ULTRA comparison (`ul_quality_low_vs_ultra.jpg`) and a shot from the Mobile/Vulkan renderer (`ul_vulkan_mobile_fungal.jpg`).

## 1. Quick start

```gdscript
# One object: a Node3D with 3 LODs plus its light and particles (if it has them).
var shroom := UndergroundLibrary.create(&"mushroom_giant", 1, &"fungal")
shroom.position = Vector3(4, 0, -2)
add_child(shroom)

# Lots of small items: MultiMesh, density follows the quality tier.
var moss := ULScatter.new().setup(&"glow_moss", &"fungal", 40, Vector2(16, 14), 7)
add_child(moss)

# Biome atmosphere (WorldEnvironment + weak fill light) and the light budget, once per scene.
add_child(ULAtmosphere.make(&"fungal"))
add_child(ULLightBudget.new())

# Quality: LOW / MEDIUM / HIGH / ULTRA; materials, scatter and lights update themselves.
ULQuality.set_level(ULQuality.detect_default())
```

Demo: `demo/ul_demo.tscn`. To run it without touching the main project, use `tools/ul_sandbox.sh <dir> demo` (section 8).

## 2. Asset catalogue (89)

Every asset has at least 1 variant (most have 2 to 4) and 3 LODs. Every asset can be built in **any** of the 9 biomes:
- a stalagmite is limestone in `stone`, glass ice in `ice` and basalt with molten cracks in `lava`;
- in `crystal` it grows crystals;
- in `fungal` it is covered in glowing moss;
- in `abyss` it carries violet veins.

The anchor is `floor` unless the table says otherwise.

| Category | Count | IDs |
|---|---|---|
| rock | 11 | `stalagmite`, `stalactite` (ceiling), `cave_column`, `boulder`, `rock_cluster`, `rubble`, `cave_wall`, `cave_arch`, `flowstone_pools`, `floor_slab`, `basalt_columns` |
| crystal | 6 | `crystal_cluster`, `crystal_giant`, `crystal_ceiling` (ceiling), `crystal_wall` (surface), `geode`, `crystal_shards` |
| mineral | 7 | `ore_amethyst`, `ore_emerald`, `ore_sapphire`, `ore_ruby`, `ore_gold`, `ore_moonstone`, `ore_abyssite` |
| flora | 9 | `mushroom_giant`, `mushroom_cluster`, `shelf_fungus` (surface), `glow_moss`, `cave_fern`, `hanging_vines` (ceiling), `glow_bulb_plant`, `spore_pod`, `root_tangle` |
| water | 3 | `lake`, `pool`, `waterfall` |
| lava | 5 | `lava_pool`, `lava_river`, `lava_fall`, `lava_crack`, `magma_vent` |
| ice | 6 | `ice_spike`, `icicles` (ceiling), `frozen_pool`, `ice_block`, `snow_drift`, `frost_crystal` |
| ruins | 13 | `pillar`, `pillar_broken`, `ruin_wall`, `ruin_arch`, `stairs_stone`, `bridge_stone`, `floor_tiles`, `ancient_door`, `altar`, `obelisk`, `statue_guardian`, `brazier`, `rune_stone` |
| mechanism | 3 | `mechanism_gear` (surface), `lever`, `pressure_plate` |
| mine | 12 | `mine_support`, `rail_straight`, `rail_curve`, `minecart`, `ladder`, `rope_bridge`, `scaffold`, `mine_lantern`, `plank_walkway`, `ore_pile`, `wood_stairs`, `mine_crates` |
| abyss | 9 | `void_rift`, `floating_monolith` (float), `abyss_shards` (float), `abyss_tendrils`, `eye_flower`, `bone_arch`, `abyss_crystal`, `void_pool`, `lepus_sigil` |
| artifact | 5 | `relic_orb`, `rune_tablet`, `relic_lantern`, `crystal_key`, `abyss_compass` |

`UndergroundLibrary.list_assets(category)` and `get_info(id)` return the same data at run time.

### Generator options (`opts`)

The game sets these through the `opts` argument of `create(...)` / `get_mesh(...)`. They are part of the cache key, so use a small fixed set of values.

| Asset | Option | Default |
|---|---|---|
| `cave_column`, `pillar` | `height` (m, floor to ceiling) | 4.5 / 4.0+ |
| `cave_wall`, `ruin_wall` | `width`, `height` | 4.0, 3.4 |
| `lake`, `lava_pool` | `radius` | by variant |
| `lava_river`, `rail_straight`, `plank_walkway` | `length` | 10 / 2 / 3 |
| `bridge_stone`, `rope_bridge` | `span` | 6+ / 8+ |
| `stairs_stone`, `wood_stairs` | `steps` | 5+ / 6+ |
| `floor_tiles` | `size` | 2.0 |
| `ancient_door` | `open` (0..1) | v0 closed, v1 ajar |
| `mine_support` | `width`, `height` | 3.0, 3.0 |
| `stalagmite`, `stalactite`, `boulder`, `crystal_cluster` | `scale` | 1.0 |
| `crystal_*`, `geode` | `mineral` (`amethyst` … `abyssite`) | biome colours |
| all | `seed` (int): a different shape with the same id/variant | 0 |

Node options, used by `create` only: `lights: false`, `particles: false`, `single_lod: true`.

## 3. API

### `UndergroundLibrary` (static)
| Method | Purpose |
|---|---|
| `create(id, variant=0, biome=&"", opts={}) -> Node3D` | Ready node: `LOD0..2` MeshInstance3D with visibility ranges, plus OmniLight3D (group `ul_lights`) and CPUParticles3D where the asset has them. The node has meta `ul_id`. The caller owns the transform. |
| `get_mesh(id, variant, lod, biome, opts) -> ArrayMesh` | Shared, cached mesh with one surface per material. Use it for your own MultiMesh or instancing. |
| `get_extras(id, variant, biome, opts) -> {lights, emitters, aabb}` | Light and particle points in the asset's local space. |
| `build(...) -> ULMeshBuilder` | Uncached build. Used by tests and custom tools. |
| `list_assets(category="")`, `list_categories()`, `list_biomes()`, `has_asset(id)`, `get_info(id)`, `lod_count(id)` | Catalogue. `get_info` returns `{category, variants, lod_count, anchor, default_biome, height}`, or `{}` for an unknown id. |
| `pick_variant(id, world_seed, cell: Vector2i) -> int` | Deterministic variant choice for a world cell. |
| `prewarm(ids, biome, variants=-1) -> int`, `cache_stats()`, `clear_cache()` | Builds meshes ahead of time (for a loading screen) and manages the cache. |
| `lod_camera_offset: float` | Added to every LOD distance. **For an orthographic or isometric camera, set it to the camera-to-focus distance** (section 5). |
| `ANCHORS`, `VERSION` | Constants. |

### `ULQuality` (static)
`LOW, MEDIUM, HIGH, ULTRA`; `set_level(l)`, `level`, `get_setting(key)`, `listen(callable)` / `unlisten`, `detect_default()`.
`detect_default()` returns:
- HIGH on desktop;
- MEDIUM on mobile;
- LOW on mobile with the Compatibility renderer.

| Setting | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| `lod_scale` (LOD distances) | 0.6 | 0.85 | 1.0 | 1.4 |
| `draw_distance` (m, end of the last LOD) | 45 | 60 | 80 | 120 |
| `density` (scatter) | 0.35 | 0.6 | 1.0 | 1.5 |
| `max_lights` (active OmniLights) | 2 | 4 | 8 | 12 |
| `particles` | none | ×0.5 | ×1 | ×1.5 |
| `glow` (bloom) | off | on | on | on |
| emissive pulse, foliage sway | off | on | on | on |
| fill-light shadows | off | on | on | on |
| OmniLight shadows | none | none | none | 2 nearest key lights |

### `ULAtmosphere` (static)
- `make(biome) -> Node3D`: WorldEnvironment plus a weak directional fill light.
- `environment(biome) -> Environment` and `apply(env, palette)`.
- `blend_into(env, from_biome, to_biome, t, fill=null)`: a smooth transition between territories, with no allocations.
- `make_fill(biome)`.

There is no sky underground:
- ambient light is a flat biome colour;
- depth comes from exponential fog;
- the fill light keeps silhouettes readable on small screens.

### `ULLightBudget` (Node)
Add it once per scene.
- Every 0.2 s it keeps the `max_lights` OmniLights of group `ul_lights` that are nearest the `focus` (or the point the camera is looking at) and have the highest priority (0 decorative … 2 key). The rest are hidden.
- On ULTRA, the two nearest key lights cast shadows.
- `refresh()` returns the number of active lights; `active_count()`.
- Emissive geometry keeps glowing without lights, so a cave stays readable even on LOW.

### `ULScatter` (Node3D)
- `setup(id, biome, count, area, seed)`, `radius` (disc), `points` (explicit), `height_func(x, z) -> y`, `lod`, `scale_range`, `visibility_end`, `variants`, `instance_count()`, `rebuild()`.
- It creates one MultiMeshInstance3D per variant and rebuilds itself when the quality tier changes.
- It does not create lights or particles. Use it for small items (`glow_moss`, `crystal_shards`, `rubble`, `mushroom_cluster`, `cave_fern`, `eye_flower`, `lava_crack`, `snow_drift`).

### `ULChamber` (static)
`create(biome, size: Vector2, seed, openings: Array[angle], opts) -> Node3D` builds a `Floor` and `Walls` pair:
- an uneven floor with patches;
- a ring of rock walls;
- walls on the camera side lowered (`cutaway` 0.25) so the inside stays visible from the isometric camera.

Gaps for passages are given in `openings`, as angles in radians (0 = +X, π/2 = +Z). `floor_mesh(...)` and `wall_mesh(...)` are available separately. **This is a single-room kit, not a world generator.**

### `ULParticles` (static)
`make(kind, extent, palette) -> CPUParticles3D` (or `null` on LOW). Kinds: `drip, ember, spore, snow, mote, bubble`. CPUParticles work the same on Compatibility and Vulkan.

### Low level: `ULPalette`, `ULMaterials`, `ULMeshBuilder`
- `ULPalette.preset(biome)`: 22 colours and parameters per biome (`rock*`, `floor*`, `accent*`, `glow*`, `water*`, `plant*`, `wood`, `metal`, `light_*`, `ambient*`, `fog*`, `background`).
- `ULMaterials.get_material(surface)`: 6 shared ShaderMaterials: `solid`, `glass` (crystals and ice, fresnel), `foliage` (sway and pulse), `water` (ripples, fresnel transparency), `lava` (flowing crust), `rift` (additive swirl of the Abyss).
- `ULMeshBuilder`: primitives (`blob`, `spike`, `prism`, `tube`, `box`, `disc`, `torus`, `grid`) for writing your own generators. Register one with the same signature `gen(b, pal, lod, variant, opts)`; see `generators/*.gd`.

## 4. Conventions

- **Scale:** 1 unit = 1 m. The character is about 1.7 m tall (`character_library`). A typical wall is 3.4 m, an opening 2.4–3 m wide, a step 0.24 m.
- **Anchors:**
  - `floor`: ground contact at y = 0. Liquids also sit on flat ground: the water level is +0.07 m inside a raised rim, so no hole is needed in the ground.
  - `ceiling`: the attach point is at y = 0 and the geometry hangs down. Put it at ceiling height (3.4–4 m in the demo).
  - `surface`: the attach point is on a wall and the geometry grows along +Z. Rotate the node so +Z points into the room.
  - `float`: the origin is on the floor and the geometry floats from about 0.6 m.
- **Orientation:** wide assets (`cave_wall`, `ruin_wall`, `ancient_door`, `ruin_arch`, `bridge_stone`, `rope_bridge`, `lava_river`, rails) run along X. Their front faces +Z. Stairs climb towards −Z.
- **Naming:** files are `ul_*`, classes are `UL*`, asset ids are `snake_case`, LOD nodes are `LOD0..2`, and the light group is `ul_lights`.
- **Determinism:** the shape depends only on `(id, variant, biome, opts.seed)`. Use `pick_variant` for a world cell.
- **Vertex colours:** RGB = sRGB albedo, A = 1 − glow. The shaders linearise colours outside Compatibility.

## 5. Integration requirements (for Codex)

1. **Files.** Keep the whole `modules/underground_library/` directory. There are no autoloads, `project.godot` changes or plugins. Classes are found through `class_name`. If an export preset excludes `modules/*`, remove this module from the exclusions (as with `visual_library`).
2. **Renderer.** Compatibility needs no extra settings. On Mobile/Forward+ the shaders linearise colours themselves, and `ULAtmosphere` raises the exposure slightly.
3. **Camera.** For an isometric orthographic camera, set `UndergroundLibrary.lod_camera_offset = <distance from camera to focus>` **before** `create(...)`. Without it, LOD visibility ranges are measured from the camera, which is 20–40 m away, and objects disappear.
4. **One per scene:** `ULLightBudget` (with `focus` = the player) and `ULAtmosphere.make(biome)` or your own WorldEnvironment with `ULAtmosphere.apply(env, ULPalette.preset(biome))`. For transitions between territories, call `blend_into` from `_process`.
5. **Quality.** Call `ULQuality.set_level(...)` from game settings. Live nodes update themselves. Objects created with `create` keep their LOD distances; recreate them, or accept the old distances until the area reloads.
6. **Placement** (world generation is Codex's job):
   - chambers via `ULChamber.create`, or your own walls from `cave_wall`;
   - large objects via `create`;
   - small items via `ULScatter`;
   - variant via `pick_variant(id, world_seed, cell)`.
7. **Collisions are not included.** Build them on the game side from `get_extras(...).aabb` or from simple shapes. `get_mesh(...).create_trimesh_shape()` is possible but expensive on mobile.
8. **Prewarm:** `UndergroundLibrary.prewarm(ids_of_this_biome, biome)` during loading. Building all 720 meshes of the default biomes takes about 0.6 s of CPU on a desktop.
9. **Gameplay state:**
   - an open door is the `open` option, i.e. a new mesh: switch between two variants;
   - gear rotation: use `ULGenRuins.gear(...)` in your own node, or rotate the `mechanism_gear` node;
   - a pressed lever or plate: `variant` 0/1.

## 6. Performance

Measured on Godot 4.7.2 with software rendering (Mesa llvmpipe in xvfb, no GPU). **These numbers are only for comparing settings; they are not device FPS. FPS on real Android or Windows devices has not been measured.**

| Measurement | Value |
|---|---|
| Building all 89 assets × 3 LODs (variant 0) | 267 meshes, about 0.3 s |
| `prewarm` of all variants × LODs in default biomes | 720 meshes, 580 ms, +16.7 MiB static memory (headless) |
| Triangles, LOD0 / LOD1 / LOD2, sum over 89 assets (variant 0) | 28,943 / 18,216 / 8,981 (LOD0 average 325) |
| Materials (shaders) in the whole library | 6 shared |
| Demo, one zone on screen with its neighbours, HIGH | 121–273 draw calls, 129k–270k primitives, 8 lights |
| Same, LOW (zones 3 and 5) | 90–128 draw calls, 47k–80k primitives, 2 lights |
| Same, ULTRA (zones 3 and 5) | 316–516 draw calls, 323k–408k primitives, 12 lights |
| Overview of all 9 zones, LOW / HIGH / ULTRA | 279 / 673 / 919 draw calls |

How the cost is kept down:
- 6 shared materials and no textures, so memory is vertex data only;
- 3 LODs with visibility ranges, plus a draw distance and fog that hides where it ends;
- MultiMesh for small items;
- no more than 2/4/8/12 dynamic lights;
- shadows only from the fill light on MEDIUM+ and from 2 lights on ULTRA;
- CPU particles only on MEDIUM+;
- no SSAO, SSR, volumetric fog or GI.

For Android: start with LOW or MEDIUM (`detect_default`), keep one zone in the scene at a time, and lower `ULChamber` `floor_res` if needed.

## 7. Known limitations

- FPS on real devices has not been measured; only software rendering was available (section 6).
- Ceiling objects (`stalactite`, `crystal_ceiling`, `icicles`, `hanging_vines`) hang in the air in the demo, because the isometric view has no ceiling. The game should place them under ceiling geometry or along the back walls.
- `ULChamber` walls are one mesh without LOD (about 16k triangles per 18×16 m room). On weak devices, use LOD1 `cave_wall` or a smaller room.
- `ancient_door` and the levers are static meshes (variants for each state). There is no opening animation; it is easy to add on the game side.
- Water and lava are surfaces over a raised rim. There is no real depth or refraction (a deliberate choice for Compatibility).
- Under Mobile/Forward+ the picture is a little darker than under Compatibility. Exposure is raised to 1.3, but further tuning on a device is possible.
- Godot 4.7: setting `Environment.fog_mode` **after** `fog_density` makes the fog opaque. `ULAtmosphere.apply` sets the mode first; keep that order in your own code.

## 8. Testing and screenshots

```bash
GODOT=/path/to/godot modules/underground_library/tools/ul_sandbox.sh /tmp/ulsb test        # headless tests
GODOT=... xvfb-run -a modules/underground_library/tools/ul_sandbox.sh /tmp/ulsb demo_shots  # 9 zones + overview
GODOT=... xvfb-run -a modules/underground_library/tools/ul_sandbox.sh /tmp/ulsb gallery     # 12 galleries
GODOT=... modules/underground_library/tools/ul_sandbox.sh /tmp/ulsb demo                    # window
```

The sandbox is created outside the repository and refuses a path inside it. The tests (`tests/ul_test_runner.gd`, 4599 checks) cover:
- the catalogue;
- non-empty LODs, LOD monotonicity and triangle budgets (LOD0 ≤ 2000, LOD2 ≤ 450);
- determinism and distinct variants;
- anchors (floor contact, hanging, floating);
- assembly in all 9 biomes and the response to the palette;
- the 9 palettes and 6 shared materials;
- quality tiers and listeners, atmosphere, particles;
- the chamber kit, `create` (LOD ranges, lights, particles, options);
- scatter density by tier, the light budget per tier;
- the demo (9 zones, light budget).

Results: `docs/test_report.txt`, progress: `PROGRESS.md`.
