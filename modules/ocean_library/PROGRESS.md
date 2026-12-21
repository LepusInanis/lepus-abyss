# Ocean library — PROGRESS (TASK-ART-005)

Branch `claude/ocean-library` (based on `claude/underground-library`). All files live in
`modules/ocean_library/`. No other directory is touched.

## Status: checkpoint 2 — demo scene

Done:
- Core: `OceanLibrary` registry (79 assets, 3 LODs each, 6 seas), `OLMeshBuilder`, `OLPalette`,
  `OLMaterials` (6 shared asset materials + 1 ocean material), `OLQuality` (4 tiers).
- Shaders: solid, glass, foliage (wind / current sway), creature (tail wiggle, bell pulse, wing
  flap), cloth (flutter), glow (additive), ocean (Gerstner waves, depth colour, shore foam).
- Generators: islands and coast, tropical / sea flora, reef, creatures, wrecks / ruins / treasure,
  boats and ships, harbour.
- Nodes: `OLOcean`, `OLAtmosphere`, `OLLightRays`, `OLSchool`, `OLFloater`, `OLScatter`,
  `OLLightBudget`, `OLParticles`.

Verified so far (Godot 4.7.2, Compatibility renderer, xvfb software GL):
- All 79 assets build at all LODs without script errors (smoke build: 237 meshes in ~0.65 s).
- Galleries of every category and a tropical island scene rendered and checked by eye.

- Demo `demo/ol_demo.tscn`: 8 territories (Palm Island, Coral Atoll, Lighthouse Harbour,
  Shipwreck Bay, Storm Sea, Misty Kelp Coast, Volcano Isle, Abyss Sea), close-up spots, dive view,
  weather and quality switching, HUD. Rendered at LOW and HIGH (Compatibility) and checked by eye.
- `tests/ol_demo_shot.gd` renders demo views to PNG with draw-call counts.

Not done yet: automated tests, README / API docs, screenshots in the repo, other Godot versions,
Vulkan Mobile check.

## Next subtask
`tests/ol_test_runner.gd`, then README, screenshots, test report.
