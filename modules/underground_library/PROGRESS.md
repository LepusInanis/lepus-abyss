# Underground Library: progress (TASK-ART-004 Caves and Ancient Ruins)

Branch `claude/underground-library` (stacked on `claude/character-library`). All files are in
`modules/underground_library/`. This file is rewritten at every checkpoint.

## Done
- Core: `ULMeshBuilder`, `ULPalette` (9 biomes), 6 shared shaders/materials, `ULQuality` (4 tiers),
  `UndergroundLibrary` registry with 3 LODs, mesh cache, lights and particle hints.
- Generators: rocks, crystals and minerals, fungi and flora, water/lava/ice, ruins and mechanisms,
  abandoned mine, Abyss and artifacts (89 assets).
- Nodes: `ULLightBudget`, `ULParticles`, `ULAtmosphere`, `ULScatter` (MultiMesh), `ULChamber` (room kit).
- Demo `demo/ul_demo.tscn`: 9 zones (stone, crystal, fungal, lake, ruins, mine, lava, ice, abyss).

## In progress / next
- Test runner, quality-tier checks, Vulkan Mobile check, screenshots, README.

## Test results
- Headless build of all 89 assets x 3 LODs on Godot 4.7.2: no errors, 267 meshes in 286 ms.
- Gallery renders on Compatibility (xvfb, software GL): all categories visible.

## Known issues
- Godot 4.7: setting `Environment.fog_mode` after `fog_density` made the fog opaque; fixed by
  setting the mode first (see `ULAtmosphere.apply`).

## Continue
Read README.md once written; until then see `core/underground_library.gd` (API) and run
`tools/ul_sandbox.sh` (to be added) or a sandbox project with a symlink to this directory.
