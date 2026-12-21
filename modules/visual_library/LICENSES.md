# Licences and third-party material: `modules/visual_library/`

## Original work

All content in this directory was written for *Lepus: Abyss*. That covers the GDScript generators, the shaders,
the demo, the tests, the tools, the documentation and the screenshots rendered from this code.
It is distributed under the licence the project owner chooses for the repository. This module
does not set or change that licence.

The only visual assets are generated procedurally at runtime: meshes, vertex colours, noise
from Godot's `FastNoiseLite` and shader math. No image, model, font, sound or texture files
are shipped.

## Third-party material

**None.** No third-party assets, code snippets, fonts or textures are included or downloaded.

| Item | Source | Licence | Notes |
|---|---|---|---|
| Godot Engine (runtime only) | godotengine.org | MIT | Engine dependency, not bundled here |
| sRGB to linear formula in `shaders/vl_common.gdshaderinc` | IEC 61966-2-1 public standard | n/a | A mathematical definition, not copyrighted code |

## Screenshots

`docs/screenshots/*.jpg` were rendered from this module, and from a temporary copy of the game branch for
the `game_*` comparison images, using software rendering (Mesa llvmpipe). The `game_*`
images also show the game's own UI, character and FieldKit models, which belong to the same project.

## Rule for future additions

Any external asset must have a verified licence that is compatible with a public repository, for example CC0, CC-BY or MIT.
Add a row to the table above with the source URL, author, licence, any modification and the
required attribution, before the file is committed.
