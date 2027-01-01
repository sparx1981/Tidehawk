"""Packs the wall and roof textures into two sheets that the game reads as texture arrays.

  python surfaces.py TEXTURES OUT
TEXTURES holds NAME_Diffuse.jpg, NAME_nor_gl.jpg and NAME_arm.jpg from Poly Haven (CC0).
The average of each layer becomes mid grey, so every building can have its own paint.
"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

# In the order of walls/trim.gd, and how much of its own color each keeps.
LAYERS = [("concrete_wall_003", .55), ("concrete_wall_008", .6), ("corrugated_iron_02", .5), ("wood_planks_grey", .8), ("clay_roof_tiles_02", .3),
          ("stone_block_wall", .7), ("rusty_metal_02", .62), ("thatch_roof_angled", .8), ("gravel_concrete_02", .7), ("painted_metal_shutter", .5), ("red_brick_03", .3)]
# Calmer stains, and deeper folds in sheets of iron.
CONTRAST = {"concrete_wall_003": .34, "rusty_metal_02": .6, "corrugated_iron_02": 2.4, "painted_metal_shutter": 1.5}
GREY, SIDE = .20, 512


def linear(c): return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def screen(c): return np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
def read(path): return np.asarray(Image.open(path).convert("RGB").resize((SIDE, SIDE), Image.LANCZOS)).astype(np.float32) / 255


def main():
    src, out = sys.argv[1:3]
    colors, bumps = [], []
    for name, keep in LAYERS:
        c = linear(read(f"{src}/{name}_Diffuse.jpg"))
        broad = np.stack([gaussian_filter(c[..., k], 90, mode="wrap") for k in range(3)], -1)
        c = c / np.maximum(broad, .004) ** .6
        grey = c.mean(-1, keepdims=True)
        # Paint shows through: only the difference from the usual color stays, such as rust or moss.
        usual = c[grey[..., 0] > np.quantile(grey, .6)].mean(0)
        c = c / usual * usual.mean()
        c = np.clip(grey + (c - c.mean(-1, keepdims=True)) * keep, 0, None)
        strength = CONTRAST.get(name, 1.)
        c = np.clip(c[grey[..., 0] > np.quantile(grey, .6)].mean(0) * (1 - strength) + c * strength, 0, None)
        c = np.clip(c / c.mean((0, 1)).mean() * GREY, 0, 1)
        arm = read(f"{src}/{name}_arm.jpg")
        colors.append(screen(c))
        n = read(f"{src}/{name}_nor_gl.jpg")
        bumps.append(np.dstack([n[..., 0], n[..., 1], arm[..., 1], arm[..., 0]]))
        print(name, "spread", round(float(c.std()), 3))
    for list_, file, mode in [(colors, "skin", "RGB"), (bumps, "bump", "RGBA")]:
        sheet = (np.concatenate(list_) * 255 + .5).astype(np.uint8)
        Image.fromarray(sheet, mode).save(f"{out}/{file}.webp", quality=82, alpha_quality=80, method=4, exact=True)


main()
