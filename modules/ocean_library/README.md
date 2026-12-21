# Ocean Library: oceans, islands, reefs, ships and harbours

Procedural, original stylised 3D assets and scene nodes for the seas of Lepus: Abyss (TASK-ART-005).
Everything is generated in GDScript at runtime: no textures, no imported models, no third-party
assets (see `LICENSES.md`). Godot 4.4+ (tested 4.5.1, 4.7.2, 4.8), Compatibility renderer first,
Mobile / Forward+ supported.

- 79 assets in 14 categories, each with 1-4 deterministic variants and 3 LODs
- 6 seas with their own palettes: `tropical`, `temperate`, `arctic`, `volcanic`, `coral`, `abyss`
- 4 weathers: `calm`, `breezy`, `foggy`, `storm`
- animated ocean (one draw call), depth-based colour and transparency, shore foam, storm waves
- sky / sun / sea mist / underwater look, light shafts, fish schools, floating props, particles
- 4 quality tiers, LODs, 6 shared asset materials + 1 ocean material, MultiMesh, light budget
- demo scene with 8 territories, close-up spots and a dive view: `demo/ol_demo.tscn`

The library does **not** contain ship physics, AI, swimming or world generation (Codex owns
these). It gives the visuals and the hooks those systems need (`OLOcean.height_at`, `OLFloater`,
`OLGenIsland.height`, anchors, LOD and quality control).

![Palm Island](docs/screenshots/demo_palm_island.jpg)

## 1. Quick start

```gdscript
# Once per scene: sea + weather + atmosphere + light budget.
OceanLibrary.lod_camera_offset = 70.0          # distance of the iso camera from its focus (m)
var atm := OLAtmosphere.new(); atm.sea = &"tropical"; atm.weather = &"calm"; add_child(atm)
var ocean := OLOcean.new(); ocean.sea = &"tropical"; ocean.weather = &"calm"; ocean.follow = player
add_child(ocean)
ocean.set_depth_function(func(x, z): return -world_height(x, z), Rect2(-128, -128, 256, 256))
add_child(OLLightBudget.new())

# One object: Node3D with 3 LOD meshes (+ its lights and particles).
var palm := OceanLibrary.create(&"palm", 2, &"tropical")
palm.position = Vector3(4, OLGenIsland.height(4, 6, 0, 26.0), 6); add_child(palm)

# Many small objects: one MultiMesh per variant, density follows the quality tier.
add_child(OLScatter.new().setup(&"seagrass", &"tropical", 60, Vector2(20, 20), 7))

# A boat that bobs on the waves (visual only).
var boat := OLFloater.new(); boat.ocean = ocean; boat.length = 5.0
boat.add_child(OceanLibrary.create(&"fishing_boat", 0, &"temperate")); add_child(boat)

# Quality: LOW / MEDIUM / HIGH / ULTRA. Materials, ocean, scatter, schools, lights update themselves.
OLQuality.set_level(OLQuality.detect_default())
```

## 2. Asset catalogue (79)

`id (variants)`. Sizes are metres; 1 unit = 1 m like the other Lepus libraries.

| Category | Assets |
|---|---|
| terrain | `island` (4 kinds: round jungle isle, cliff isle, atoll, volcano; opts `radius`, `seed`, `kind`), `sand_ripples` (2; opts `size`) |
| rock | `sea_stack` (3), `rock_arch` (2), `beach_rocks` (3), `reef_rock` (3), `tide_pool` (2) |
| shore | `driftwood` (3) |
| flora | `palm` (4), `palm_cluster` (2), `banana_plant` (3), `fern` (3), `flower_bush` (3), `beach_grass` (3), `seagrass` (3), `kelp` (3; opts `height`), `seaweed` (3), `sea_lily` (2) |
| coral | `coral_branch` (4), `coral_brain` (3), `coral_fan` (3), `coral_table` (3), `coral_pillar` (3), `tube_sponge` (3), `anemone` (3), `reef_cluster` (4) |
| shell | `shell` (4: spiral conch, scallop, cowrie, cone), `starfish` (3), `sea_urchin` (2), `giant_clam` (2) |
| creature | fish: `reef_fish`, `striped_fish`, `parrot_fish`, `tuna`, `barracuda`, `puffer`, `lantern_fish` (4 colourways each); `shark` (2), `manta_ray` (2), `jellyfish` (4), `crab` (3), `sea_turtle` (2), `octopus` (3), `dolphin` (2), `seahorse` (3) |
| wreck | `shipwreck` (2), `capsized_boat` (2), `broken_mast` (2), `ship_anchor` (2), `cannon` (2) |
| ruin | `ruin_column` (3: standing, broken, toppled), `ruin_arch` (2), `statue_head` (2), `temple_steps` (2) |
| treasure | `sunken_chest` (3: closed, open with glowing gold, encrusted), `treasure_pile` (2), `amphora` (3) |
| artifact | `abyss_idol` (2), `trident_relic` (2), `pearl_shrine` (2) — Lepus black / white / violet accents |
| boat | `raft` (2), `rowboat` (3), `fishing_boat` (3), `outrigger_canoe` (2), `sailing_ship` (3; v2 = black / violet Lepus ship) |
| harbor | `pier` (3: plain, railing + bollards, end platform with lamp and ladder), `lighthouse` (3: red / white, black / white Lepus, stone), `harbor_crane` (2), `boathouse` (2), `warehouse` (2), `stilt_hut` (2), `buoy` (3), `bollard` (2), `crate_stack` (3), `barrels` (3), `net_rack` (2), `breakwater` (2), `lamp_post` (2) |
| fx | `lighthouse_beam` (1 LOD; opts `length`) — place it at `OLGenHarbor.lighthouse_top()` |

Common `opts` of `build` / `create`: `at` (offset) and `scale` for small reef pieces; `kind`, `radius`,
`seed` for `island`; `height` for `kelp`; hull options (`freeboard`, `draft`, `sheer`, `holes`) are
internal to the boat generators. `create` also understands `lights` (false), `particles` (false) and
`single_lod` (index).

Galleries: `docs/screenshots/gallery_*.jpg`.

## 3. API

### `OceanLibrary` (static)
| Call | Result |
|---|---|
| `list_assets(category := "")`, `list_categories()`, `list_seas()`, `has_asset(id)` | registry queries |
| `get_info(id)` | `{category, variants, lod_count, anchor, default_sea, height}`; `{}` if unknown |
| `create(id, variant, sea, opts) -> Node3D` | LOD meshes (`visibility_range`), lights (group `ol_lights`), particles; `null` if unknown |
| `get_mesh(id, variant, lod, sea, opts) -> ArrayMesh` | cached mesh with the shared materials (use it for your own MultiMesh) |
| `build(id, variant, lod, sea, opts) -> OLMeshBuilder` | uncached raw build (tests, baking) |
| `get_extras(id, variant, sea, opts)` | `{lights: [...], emitters: [...]}` in local space |
| `pick_variant(id, world_seed, cell: Vector2i)` / `seed_for(id, variant, sea)` | deterministic choices |
| `prewarm(ids, sea, variants)`, `cache_stats()`, `clear_cache()` | loading screens / memory |
| `lod_camera_offset` | added to every LOD distance; set it to the iso camera distance |

`sea = &""` uses the asset's default sea. The same `(id, variant, sea, opts)` always gives the same mesh.

### `OLQuality` (static)
`set_level(l)`, `level`, `get_setting(key)`, `listen(callable)`, `unlisten(callable)`, `detect_default()`
(Android / iOS → MEDIUM, or LOW when the mobile renderer is Compatibility; web → MEDIUM; desktop → HIGH). Tiers `LOW, MEDIUM, HIGH, ULTRA`:

| Setting | LOW | MEDIUM | HIGH | ULTRA |
|---|---|---|---|---|
| LOD distance scale | 0.6 | 0.85 | 1.0 | 1.4 |
| draw distance (m, + camera offset) | 70 | 100 | 140 | 220 |
| scatter / school density | 0.35 | 0.6 | 1.0 | 1.5 |
| dynamic lights (OLLightBudget) | 2 | 4 | 8 | 12 (2 with shadows) |
| particles | off | 0.5 | 1.0 | 1.5 |
| glow / sun shadows | off / off | on / on | on / on | on / on |
| ocean grid step / detailed patch | 4 m / 120 m | 3 m / 160 m | 2 m / 220 m | 1.5 m / 300 m |
| Gerstner waves | 2 | 3 | 4 | 4 |
| underwater light shafts | off | off | on | on |
| foliage sway / caustics | off / off | on / 0.45 | on / 0.6 | on / 0.7 |
| creature wiggle, pulse, flap | halved | full | full | full |

### `OLOcean` (Node3D)
One ocean mesh that follows `follow` and reaches the horizon (1600 m). Node global Y = water level.
- `sea`, `weather`, `follow`, `surface_alpha` (0..1; the demo uses 0.18 for its dive view),
  `depth_scale`, `default_depth` (m outside the depth map)
- `set_depth_function(func(x, z) -> depth_m, rect: Rect2, res := 256)` / `set_depth_image(img, rect)`:
  seabed depth (positive = below the surface). Drives the water colour (shallow → deep → abyss),
  transparency, shore foam and wave damping near the coast. Without it the sea is deep everywhere.
- `depth_at(x, z)`, `sample(x, z) -> {height, normal}`, `height_at(x, z)`: CPU mirror of the shader
  waves (same formula, same time), for floating props, splashes and gameplay checks.
- `WEATHER` (amplitude, speed, crest foam, clarity), `WAVES`, `triangle_count()`.
- Setting `sea` also forwards the palette and the water level (node Y) to the asset materials
  (`OLMaterials.set_sea`): underwater tint, caustics and shallow-water colours follow it.

The ocean material is shared, so **use one OLOcean per scene** (the sea and weather are global).

### `OLAtmosphere` (Node3D)
WorldEnvironment + sun + procedural sky. `sea`, `weather`, `underwater` (or give `camera` and
`water_level` to switch automatically), `fog_scale` (0.3; lower it for far cameras),
`underwater_fog_scale`, `sun_rotation`, `blend_to(other_sea, t)` for transitions, `apply()`.

### Other nodes
- `OLFloater` (Node3D): children bob and tilt with `ocean.sample`. `ocean`, `tilt`, `length`, `smooth`.
- `OLSchool` (MultiMeshInstance3D): an orbiting school of one fish species in one draw call.
  `species`, `variant`, `sea`, `count`, `radius`, `height`, `speed`, `seed_value`, `active_count()`.
- `OLScatter` (Node3D): `setup(id, sea, count, area, seed)`; or set `points` (explicit positions,
  thinned by density) or `radius` (disc). `height_func(x, z)`, `scale_range`, `visibility_end`, `lod`.
- `OLLightRays` (MeshInstance3D): underwater light shafts, one draw call, HIGH / ULTRA only.
  `count`, `area`, `depth`, `sea`, `enabled`.
- `OLLightBudget` (Node): enables the best N library lights by priority and distance to `focus`
  (else the camera). `refresh()`, `active_count()`, `make_light(dict)`.
- `OLParticles.make(kind, extent, palette)`: `bubble`, `plankton`, `spray`, `ember`, `sparkle`,
  `rain`, `spindrift` (CPUParticles3D, Compatibility-safe; `null` on LOW).

### Islands and coast helpers (`OLGenIsland`, static)
- `height(x, z, kind, radius, seed)`: terrain height of the `island` asset (local space, sea = 0).
  Use it to place objects on an island and to build the ocean depth map.
- `depth(x, z, origin, kind, radius, seed)`: `-height` relative to an island placed at `origin`.
- `land_points(kind, radius, seed, count, min_h, max_h, max_slope := 0.45, pick_seed := 0)`:
  deterministic spots on land within a height band (palms on the beach, huts on the hill...).
- `OLGenHarbor.lighthouse_top()`, `PIER_LEN`, `PIER_W`, `DECK_Y`: snapping a pier chain, the beam.

### Low level
`OLPalette.preset(sea)` (colours, fog, ambient), `OLMaterials` (`get_material(surface)`,
`ocean_material()`, `set_sea(palette, water_level)`, `count()`), `OLMeshBuilder` (primitives; the
generators are good examples).

## 4. Conventions

- **Scale**: 1 unit = 1 m. Measured LOD0 bounds (variant 0): rowboat 3.6 m long, fishing boat 7 m,
  sailing ship 19.6 m long / 16 m tall, palm 8 m, lighthouse 16 m, warehouse 10 x 5.6 m, shipwreck
  13 m, shark 2.4 m, tuna 1.3 m, reef fish 0.3 m, crab 0.6 m, kelp 6.4 m.
- **Anchors** (`get_info(id).anchor`):
  - `ground`: origin on the ground / seabed, object rests on y = 0 (min y within -0.7..0.12).
  - `waterline`: origin on the water surface; hulls, piers and buoys cross y = 0. Put them on the
    water level or inside an `OLFloater`.
  - `swim`: origin at the body centre; creatures face -Z (Godot forward), head at -Z.
- **Orientation**: boats and fish face -Z; piers run along -Z from the origin (`PIER_LEN` per module).
- **Naming**: snake_case ids, classes prefixed `OL`, everything under `modules/ocean_library/`.
- **Vertex data**: `COLOR.rgb` albedo (sRGB), `COLOR.a` = 1 - glow; `UV` = world xz (caustics);
  `UV2` = animation weights (foliage sway, cloth flutter, creature wiggle x, bell pulse y > 0, wing
  flap y < 0). Animation is done in the vertex shaders: no skeletons, no AnimationPlayers.
- **Surfaces / materials**: `solid`, `glass`, `foliage`, `creature`, `cloth`, `glow` + the ocean.

## 5. Integration requirements (for Codex)

1. Nothing to register: all classes are `class_name` scripts. Keep `modules/ocean_library/` in the
   export (exclude `demo/`, `tests/`, `tools/`, `docs/` if you want a smaller build).
2. Add one `OLAtmosphere`, one `OLOcean`, one `OLLightBudget` to each sea scene. If the game already
   has its own WorldEnvironment, either remove it in sea scenes or skip `OLAtmosphere` (the ocean
   still tints the assets; without an OLOcean call `OLMaterials.set_sea(OLPalette.preset(sea),
   water_level)` yourself).
3. Set `OceanLibrary.lod_camera_offset` to the distance between the iso camera and its focus (the
   demo uses 70) and `OLAtmosphere.fog_scale` if the camera is much closer or farther.
4. Give the ocean a depth map that matches the world: `ocean.set_depth_function(func(x, z): return
   water_level - ground_height(x, z), rect)` after a chunk / island is generated. Re-bake when the
   player moves to another region (the demo bakes 220 x 220 m at 176²).
5. Islands from the library: place `island` at `origin` and use `OLGenIsland.height(...)` for
   object placement and collision heights (the mesh follows it exactly; tested).
6. Boats: keep game physics in Codex systems; for visuals parent the boat mesh to an `OLFloater`
   or read `ocean.sample(x, z)` yourself. `sailing_ship` sails and flags flutter in the shader.
7. Under water: set `atm.underwater` (or `atm.camera`) when the player dives; optionally lower
   `ocean.surface_alpha` and enable `OLLightRays`. Assets below the water level get the sea's
   underwater tint and caustics automatically.
8. Quality: call `OLQuality.set_level` from the game's settings menu. If the game has its own
   quality setting, map it 1:1 to the 4 tiers.
9. Mixing with the other Lepus libraries is fine: they use separate materials and quality classes.
   Total materials stay small (OL uses 7).

## 6. Performance

- Draw calls: one per surface per LOD in view; scatter and schools are MultiMesh (one call per
  variant). The ocean is always one call. The demo territories measure 66-142 draw calls at HIGH and
  45-102 at LOW (Godot 4.7.2, Compatibility, software GL, 1280x720; `tests/ol_demo_shot.gd`).
- Triangles: asset LOD0 ≤ 2000 (island ≤ 9000), LOD2 ≤ 450 (tested for every variant). The ocean
  mesh is 7 688 triangles on LOW and 42 632 on HIGH.
- Memory: all 79 assets x all variants x all LODs (643 meshes) build in 0.9 s on the test machine
  (CPU, headless) and are cached per `(id, variant, sea)`;
  `clear_cache()` frees them. No textures except the 176² R8 depth map.
- Shaders: vertex animation only, no screen-reading effects (no refraction / SSR), so they work on
  Compatibility / GLES3. Underwater fog and caustics are cheap analytic functions.
- Lights: at most 2 / 4 / 8 / 12 OmniLights are enabled (OLLightBudget), shadows only on ULTRA.
- **No FPS numbers are claimed**: nothing has been measured on a real Android or Windows device yet.
  The software-renderer FPS in the screenshots' HUD is meaningless for real hardware.

## 7. Known limitations

- Waves are visual: the CPU mirror (`sample`) matches the shader, but there is no buoyancy physics.
- The ocean has no refraction or real reflections (Compatibility first); transparency + depth colour
  stand in for them. On Vulkan Mobile the image is slightly lighter / hazier than on Compatibility.
- Dive view keeps the camera above the surface and makes the water see-through; a real underwater
  camera works (OLAtmosphere handles it) but the ocean surface is not drawn from below.
- Creatures animate in place (wiggle, pulse, flap); paths and behaviour are up to the game.
- The island asset is a single mesh up to 9000 triangles at LOD0: fine for a few islands in view,
  for a big archipelago use LOD1/2 for distant ones (automatic via `create`).
- One sea / weather at a time per scene (shared materials); use `OLAtmosphere.blend_to` for
  transitions.

## 8. Testing and screenshots

```
modules/ocean_library/tools/ol_sandbox.sh /tmp/olsb test        # headless test suite
xvfb-run -a modules/ocean_library/tools/ol_sandbox.sh /tmp/olsb demo_shots
xvfb-run -a modules/ocean_library/tools/ol_sandbox.sh /tmp/olsb gallery
modules/ocean_library/tools/ol_sandbox.sh /tmp/olsb demo         # interactive demo
```
The sandbox is a throw-away project outside the repository that links to this module; the game's
`project.godot` is never touched. Set `GODOT=/path/to/godot`.

Demo controls: `1-8` / `Tab` / arrows: territory, `P`: close-up spot, `U`: dive view, `W`: weather,
`Q`: quality, `+ -` / wheel: zoom, drag: pan. Touch buttons at the bottom do the same.

Results: `docs/test_report.txt` and `PROGRESS.md`. Screenshots: `docs/screenshots/`.
