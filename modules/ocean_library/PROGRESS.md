# Ocean library — PROGRESS (TASK-ART-005)

Branch `claude/ocean-library`, based on `claude/underground-library`. All files are in
`modules/ocean_library/`; no other directory, previous library, Codex system, `project.godot`,
README, AGENTS.md or workflow was changed.

## 1. Status: complete, ready for review — PR #7 into `claude/underground-library` (stacked on #5)

## 2. Done
- Core: `OceanLibrary` registry (79 assets, 14 categories, 1-4 variants, 3 LODs), `OLMeshBuilder`,
  `OLPalette` (6 seas), `OLMaterials` (6 shared asset materials + 1 ocean material), `OLQuality`
  (LOW / MEDIUM / HIGH / ULTRA).
- Shaders: solid, glass, foliage (wind / current sway), creature (tail wiggle, bell pulse, wing
  flap), cloth (flutter), glow (additive, fog-free), ocean (Gerstner waves, depth colour and
  transparency, shore foam, storm crests, sky fresnel, underside). Underwater tint and caustics on
  every asset below the water level.
- Assets: islands (4 kinds) and coast rocks, palms and tropical plants, kelp / seagrass / seaweed,
  corals and reef clusters, shells / starfish / urchins / clams, 15 sea creatures (7 fish species,
  shark, manta, jellyfish, crab, turtle, octopus, dolphin, seahorse), wrecks, underwater ruins,
  chests / treasure / amphorae, Abyss artifacts, raft / rowboat / fishing boat / outrigger /
  sailing ships, piers, lighthouses with beam, crane, boathouse, warehouse, stilt hut, buoys,
  bollards, crates, barrels, net racks, breakwater, lamp posts.
- Nodes: `OLOcean`, `OLAtmosphere` (sky, sun, sea mist, storm, underwater), `OLLightRays`,
  `OLSchool` (MultiMesh), `OLFloater`, `OLScatter` (MultiMesh), `OLLightBudget`, `OLParticles`.
- Demo `demo/ol_demo.tscn`: 8 territories (Palm Island, Coral Atoll, Lighthouse Harbour,
  Shipwreck Bay, Storm Sea, Misty Kelp Coast, Volcano Isle, Abyss Sea), close-up spots, dive view,
  weather and quality switching, touch buttons, HUD.
- Tests `tests/ol_test_runner.gd` (4436 checks), renderers `tests/ol_demo_shot.gd`,
  `tests/ol_gallery_shot.gd`, sandbox `tools/ol_sandbox.sh`.
- Docs: `README.md` (API, catalogue, conventions, integration, performance, limitations),
  `LICENSES.md`, `docs/test_report.txt`, 24 screenshots in `docs/screenshots/`.

## 3. Not done / open
- FPS, frame time and memory on a real Android phone and a Windows PC (no device available).
- LOW / MEDIUM tuning after those measurements.
- Game integration (Codex): depth map from the world generator, boats on `OLFloater` or real
  physics, dive camera, settings menu → `OLQuality`.

## 4. Files
`core/` (ocean_library, ol_mesh_builder, ol_palette, ol_materials, ol_quality),
`shaders/` (ol_common.gdshaderinc, ol_solid, ol_glass, ol_foliage, ol_creature, ol_cloth, ol_glow,
ol_ocean), `generators/` (ol_gen_island, ol_gen_flora, ol_gen_reef, ol_gen_creatures,
ol_gen_wrecks, ol_gen_boats, ol_gen_harbor), `nodes/` (ol_ocean, ol_atmosphere, ol_light_rays,
ol_school, ol_floater, ol_scatter, ol_light_budget, ol_particles), `demo/` (ol_demo.gd,
ol_demo.tscn), `tests/` (ol_test_runner, ol_demo_shot, ol_gallery_shot), `tools/ol_sandbox.sh`,
`docs/` (screenshots, test_report.txt, .gdignore), README.md, LICENSES.md, PROGRESS.md, `*.uid`.

## 5. Real test results (details: docs/test_report.txt)
- Test suite: 4436 checks, 0 failures on Godot 4.7.2, 4.8 and 4.5.1 (headless).
- Demo at HIGH (Compatibility, software GL, 1280x720): 66-142 draw calls per territory view,
  8 / 8 lights; at LOW: 45-102 draw calls, 2 / 2 lights. Ocean 42 632 / 7 688 triangles.
- Vulkan Mobile (lavapipe): renders without shader errors, colours match Compatibility after the fix.
- All 643 meshes (every asset, variant and LOD) build in 0.9 s headless.
- No FPS claim: nothing was measured on real devices.

## 6. Known issues
- The coral atoll view is the heaviest (142 draw calls / 195 k primitives on HIGH): use MEDIUM or
  LOW on phones until measured.
- Mobile (Vulkan) looks slightly lighter / hazier than Compatibility.
- No refraction or real reflections on the water (Compatibility first).
- The dive view is "see-through water from above"; the surface is not drawn from below.
- Creatures animate in place; one sea / weather per scene (shared materials).

## 7. Continue here (Codex or Claude)
1. Sandbox: `modules/ocean_library/tools/ol_sandbox.sh /tmp/olsb test` (set `GODOT=`); renders:
   `xvfb-run -a ... demo_shots` / `gallery`. Never edit the game's project.godot for tests.
2. Next subtask: profile `demo/ol_demo.tscn` on an Android phone (Compatibility) and on Windows at
   each tier (HUD shows FPS, draw calls, lights, ocean triangles), then tune `OLQuality.SETTINGS`
   (density, draw distance, ocean_step) and the reef scatter counts in `ol_demo.gd`.
3. Integration steps for Codex: README section 5.
4. Adding an asset: write `static func my_asset(b, pal, lod, v, opts)` in a generator, register it in
   that generator's `register()`, run the test suite (it checks budgets, anchors, LODs, seas).
5. Rules: files only in `modules/ocean_library/`; commit + push after each subtask; update this file.
