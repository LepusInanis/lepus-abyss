# Licenses — modules/visual_direction

All content of this directory is original work made for Lepus: Abyss and is covered by the
repository's license:

* Models, terrain, water, vegetation, buildings and creatures are generated procedurally at run
  time by the GDScript in `core/` and `world/`. No external models, textures or sounds are used.
* Shaders in `shaders/` are original.
* UI is drawn in code. Item, action and skill icons come from `modules/interface_library`
  (original, see its LICENSES.md); the hero and the deer come from `modules/character_library`
  (original, see its LICENSES.md).
* Text uses Godot's built-in default font, shipped inside the engine under its own open licence
  (listed in the engine's COPYRIGHT.txt); no font file is stored here.
* `export/icon.svg` is original.
* Screenshots in `docs/screenshots/` are renders of this module.

No third-party assets. The art direction takes a well-known stylised online RPG only as a general
mood reference (readable shapes, soft colours); no models, textures or interface elements of any
existing game are copied.

Build tools downloaded by CI (not stored in the repository): Godot 4.7.2 and its export templates
(MIT, verified by SHA-512), Android SDK build-tools and platform-tools (verified by SHA-256).
