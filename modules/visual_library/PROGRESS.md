# Lepus: Abyss — Visual Library progress (TASK-ART-001 / ART-002)

Owner: Claude (parallel to Codex). Branch: `claude/adoring-goldberg-6mcs5d`.
All tracked files live in `modules/visual_library/` only.

## Status snapshot (checkpoint 1)

- Core: mesh builder, icosphere cache, biome palettes (8), shared material cache, quality tiers, public facade `VisualLibrary`.
- Shaders: prop, foliage, leaf, grass, terrain, water (high + simple), glow, fire.
- Generators: 78 registered assets (trees, plants, rocks, ores, dead wood, decor, surfaces, building pieces, camp props).
- Nodes: `VLFireFX`, `VLFlickerLight`.
- Tests: `tests/vl_test_runner.gd` — **3322 checks, 0 failures** (Godot 4.8 stable, headless, Linux).

Next: render gallery screenshots, fix visuals, demo scene, scatter (MultiMesh), weather/atmosphere, docs.

(This file is rewritten at every checkpoint; see the full version below once written.)
