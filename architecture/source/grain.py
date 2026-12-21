"""Seamless greyscale brush marks shared by all surfaces."""

from PIL import Image
import numpy as np

rng = np.random.default_rng(239)
y, x = np.mgrid[:256, :256] * (np.pi / 128)
noise = np.zeros((256, 256))
for n, a in [(4, 21), (8, 15), (16, 10), (32, 8), (64, 7), (128, 5)]:
    field = rng.random((n, n)) - 0.5
    tile = Image.fromarray(np.tile(field.astype("float32"), (3, 3)))
    noise += a * np.asarray(tile.resize((768, 768), Image.Resampling.BICUBIC))[256:512, 256:512]
noise += 4 * np.sin(y * 14 + 2 * np.sin(2 * x + np.sin(y * 3)) + noise * 0.087)
Image.fromarray(np.clip(189 + noise * 2, 0, 255).astype("uint8")).save("grain.png")
