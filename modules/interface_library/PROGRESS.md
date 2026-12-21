# PROGRESS — interface library (TASK-ART-007)

Branch `claude/interface-weapon-library` (from `claude/visual-benchmark`).

## Done
1. Icon registry and baked icons (commit 1).
   - `core/il_icon_db.gd` (ids, categories, Russian names, quality), `core/il_icons.gd` (lookup, aliases, lazy cache).
   - `models/il_item_models.gd`: 3D models for items with no model elsewhere.
   - `tools/il_icon_bake.gd` + `tools/il_glyphs.gd`: bake tool and SVG glyphs.
   - 134 PNG icons, 128 px, with `.import` files (lossless, mipmaps).

## Not done yet
- UI components and theme demo, inventory demo, icon gallery, tests, README.
- Weapon library, combat animations; weapon icons (45 ids) and `skill_combat` wait for it.

## Next subtask
UI components (`components/`), then tests.
