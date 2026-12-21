# Underground Library: progress (TASK-ART-004 Caves and Ancient Ruins)

Branch `claude/underground-library`, stacked on `claude/character-library`, which is stacked on
`claude/adoring-goldberg-6mcs5d`. All tracked files are in `modules/underground_library/`.
No other library, Codex code, `project.godot`, root docs or CI were changed.

## 1. Done
- **Core:**
  - `ULMeshBuilder` (procedural primitives, vertex colour + glow, lights and particle hints);
  - `ULPalette` with 9 biomes: stone, crystal, fungal, lake, lava, ice, ruins, mine, abyss;
  - `ULMaterials` with 6 shared shaders: solid, glass, foliage, water, lava, rift;
  - `ULQuality` with 4 tiers;
  - `UndergroundLibrary` registry: 3 LODs, mesh cache, `create`, `prewarm`.
- **Assets: 89 in 12 categories.** Full list in README §2.
  - Stalactites and stalagmites, columns, cave walls and arches, flowstone pools.
  - Crystals: clusters, giants, ceiling, wall, geode, shards.
  - 7 rare minerals.
  - Glowing fungal forest: giant mushrooms, clusters, shelf fungi, moss, ferns, vines, bulbs, spore pods, roots.
  - Lake, pool, waterfall.
  - Lava pool, river, fall, cracks, vents, basalt columns.
  - Ice spikes, icicles, frozen pool, ice blocks, snow, frost crystals.
  - Ruins: pillars, walls, arches, stairs, bridge, tiles, ancient door, altar, obelisk, guardian statue, brazier, rune stone.
  - Mechanisms: gear, lever, pressure plate.
  - Mine: supports, rails, minecart, ladder, rope bridge, scaffold, lanterns, walkway, ore pile, stairs, crates.
  - Abyss: rift, floating monoliths, shard halo, tendrils, eye flowers, bone arch, crystal, void pool, Lepus sigil.
  - Artifacts: relic orb, rune tablet, relic lantern, crystal key, compass.
- **Nodes:**
  - `ULAtmosphere` (environment, fill light, blending);
  - `ULLightBudget`;
  - `ULParticles` (drip, ember, spore, snow, mote, bubble);
  - `ULScatter` (MultiMesh);
  - `ULChamber` (room kit with isometric cutaway).
- **Demo:** `demo/ul_demo.tscn` has 9 distinct territories, an isometric camera, atmosphere blending, quality switching, a HUD with FPS, draw calls and lights, and touch buttons.
- **Tests and tools:**
  - `tests/ul_test_runner.gd` (4599 checks);
  - `tests/ul_demo_shot.gd`, `tests/ul_gallery_shot.gd`;
  - `tools/ul_sandbox.sh`.
- **Docs:**
  - README (API, catalogue, conventions, integration, performance, limitations);
  - LICENSES (no third-party material);
  - `docs/test_report.txt`;
  - 24 screenshots in `docs/screenshots/`.

## 2. Not done / possible next steps
- FPS profiling on a real Android device and on Windows. Tune LOW and MEDIUM afterwards.
- LOD or a lighter variant for `ULChamber` walls (about 16k triangles per room).
- Animated parts: door opening, gear rotation, lever pull (meshes exist; animation is game-side).
- Collision helpers (`get_extras().aabb` exists; no shapes are generated).
- More Abyss variety: floating islands, inverted stalactites, impossible stairs.
- Integration into Codex's world: done by Codex (see README §5).

## 3. Changed files
Only `modules/underground_library/**`:
- `core/`: `underground_library.gd`, `ul_mesh_builder.gd`, `ul_palette.gd`, `ul_materials.gd`, `ul_quality.gd`.
- `shaders/`: `ul_common.gdshaderinc`, `ul_solid`, `ul_glass`, `ul_foliage`, `ul_water`, `ul_lava`, `ul_rift` (`.gdshader`).
- `generators/`: `ul_gen_rocks`, `ul_gen_crystals`, `ul_gen_fungi`, `ul_gen_liquids`, `ul_gen_ruins`, `ul_gen_mine`, `ul_gen_abyss` (`.gd`).
- `nodes/`: `ul_atmosphere`, `ul_light_budget`, `ul_particles`, `ul_scatter`, `ul_chamber` (`.gd`).
- `demo/`: `ul_demo.gd`, `ul_demo.tscn`.
- `tests/`: `ul_test_runner.gd`, `ul_demo_shot.gd`, `ul_gallery_shot.gd`.
- `tools/ul_sandbox.sh`.
- `README.md`, `LICENSES.md`, `PROGRESS.md`.
- `docs/.gdignore`, `docs/test_report.txt`, `docs/screenshots/*.jpg`.

## 4. Test results (real runs, see `docs/test_report.txt`)
- Godot 4.7.2, 4.8 and 4.5.1, headless: **4599 checks, 0 failures** on each.
- Compatibility rendering (llvmpipe): all 9 zones, the overview and 12 galleries. No shader errors.
- Mobile/Vulkan (lavapipe): 2 zones rendered, no shader errors.
- Demo cost per view: 121–273 draw calls on HIGH, 90–128 on LOW (2 zones measured), 316–516 on ULTRA (2 zones measured).
- Build cost: 720 meshes in 580 ms, +16.7 MiB.
- **FPS on real devices was not measured.**

## 5. Known issues
- On Mobile/Forward+ the picture is slightly darker than on Compatibility. Exposure is raised to 1.3; tune it on a device.
- Ceiling assets float in the demo, because there is no ceiling in the isometric cutaway.
- `ULChamber` walls are LOD0 only.
- Bugs found and fixed on the way:
  - Godot 4.7 fog became opaque when `fog_mode` was set after `fog_density`;
  - a checkerboard floor pattern, fixed by per-vertex grid colours;
  - liquids were sunk below the floor, so they are now raised basins;
  - `ULScatter` reused its point array between rebuilds, because member packed arrays share storage;
  - the fingerprint ignored colours.

## 6. Next subtask
Profile the demo on an Android phone (LOW and MEDIUM) and on Windows (HIGH). Record real FPS in `docs/test_report.txt`, then tune `ULQuality.SETTINGS` and `ULChamber` density.

## 7. How to continue (Codex or Claude)
1. `git fetch origin claude/underground-library && git checkout claude/underground-library`.
2. Run the tests: `GODOT=<godot 4.4+> modules/underground_library/tools/ul_sandbox.sh /tmp/ulsb test`. Expect `UL TESTS: 4599 checks, 0 failures`.
3. To render: `xvfb-run -a` with `... ul_sandbox.sh /tmp/ulsb demo_shots` or `gallery`.
4. New asset: add a static `gen(b, pal, lod, v, o)` to the matching `generators/ul_gen_*.gd` and register it in that file's `register()`. The tests pick it up automatically: LOD monotonic, budgets, anchors, biomes.
5. Keep all files in `modules/underground_library/`. Do not edit the other libraries or game code; Codex integrates them (README §5).
