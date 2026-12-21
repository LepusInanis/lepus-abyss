# PROGRESS — interface library (TASK-ART-007)

Branch `claude/interface-weapon-library` (from `claude/visual-benchmark`).

## Done
1. Icon registry and baked icons (commit 1).
   - `core/il_icon_db.gd` (ids, categories, Russian names, quality), `core/il_icons.gd` (lookup, aliases, lazy cache).
   - `models/il_item_models.gd`: 3D models for items with no model elsewhere.
   - `tools/il_icon_bake.gd` + `tools/il_glyphs.gd`: bake tool and SVG glyphs.
   - 134 PNG icons, 128 px, with `.import` files (lossless, mipmaps).

2. UI components, demos and tests (commit 2).
   - `core/il_style.gd` palette + Theme; `components/`: ILSlot, ILMeter, ILTooltip, ILActionButton,
     ILTutorial, ILObjectiveMarker, ILPanel, ILToast, ILInventoryGrid.
   - `demo/il_inventory_demo.tscn` (HUD over a camp, bag with tabs, tutorial), `demo/il_icon_gallery.tscn`.
   - `tests/il_test_runner.gd`: 1836 checks, 0 failures (Godot 4.7.2, headless).
   - `tests/il_shot.gd`: 6 screenshots in `docs/screenshots/`.

## Not done yet
- README with the API.
- Weapon library, combat animations; weapon icons (45 ids) and `skill_combat` wait for it.

## Next subtask
Weapon library (`modules/weapon_library/`), then combat animations.
