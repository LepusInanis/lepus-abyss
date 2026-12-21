# Licenses — visual benchmark

Everything in `modules/visual_benchmark/` is original work for Lepus: Abyss and follows the
repository's license. No third-party code, fonts, images or audio are included.

- `export/icon.svg`: original, drawn for this tool.
- UI font: the engine default font; the monospace font of the results screen is a `SystemFont`
  (fonts installed on the device), nothing is bundled.
- `export/godot.sha512` holds the public SHA-512 checksums of the official Godot 4.7.2 downloads.
- `.github/workflows/visual-benchmark.yml` uses the official GitHub actions `actions/checkout` and
  `actions/upload-artifact` (pinned commits) and downloads Godot (MIT) and the Android SDK
  build-tools at build time; nothing of them is stored in the repository.
- Tools used only for testing (not distributed): Godot 4.5.1 / 4.7.2 / 4.8 (MIT), Mesa llvmpipe
  and xvfb (software rendering), ImageMagick (screenshot resizing).
