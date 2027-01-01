"""Packs the ground textures into two sheets that the game reads as texture arrays.

  python soils.py TEXTURES OUT
TEXTURES holds NAME_Diffuse.jpg, NAME_nor_gl.jpg and NAME_arm.jpg from Poly Haven (CC0).
Each layer is flattened so it does not show repeats, and its average becomes mid grey:
land.gdshader gives each landscape its own colors. Alpha holds the height, for natural edges.
"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

LAYERS = ["coast_sand_02", "leafy_grass", "aerial_grass_rock", "withered_grass", "red_dirt_mud_01", "brown_mud_leaves_01",
          "mud_forest", "dry_ground_rocks", "forrest_ground_01", "coast_land_rocks_01", "cliff_side"]
GREY = .20
SIDE, FINE = 1024, 512


def linear(c): return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def screen(c): return np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)


def read(path, side): return np.asarray(Image.open(path).convert("RGB").resize((side, side), Image.LANCZOS)).astype(np.float32) / 255


def main():
    src, out = sys.argv[1:3]
    colors, bumps = [], []
    for name in LAYERS:
        c = linear(read(f"{src}/{name}_Diffuse.jpg", SIDE))
        # Take out broad light and dark areas, which would repeat across a hill.
        broad = np.stack([gaussian_filter(c[..., k], 90, mode="wrap") for k in range(3)], -1)
        c = c / np.maximum(broad, .004) ** .8
        c = c / c.mean((0, 1)) * GREY
        # Keep some of the color differences between leaves, stalks and stones.
        grey = c.mean(-1, keepdims=True)
        c = np.clip(grey + (c - grey) * .9, 0, 1)
        arm = read(f"{src}/{name}_arm.jpg", FINE)
        height = gaussian_filter(grey[..., 0], 2, mode="wrap")
        height = np.clip(.5 + (height - height.mean()) / height.std() * .2, 0, 1)
        colors.append(np.dstack([np.clip(screen(c), 0, 1), height]))
        n = read(f"{src}/{name}_nor_gl.jpg", FINE)
        bumps.append(np.dstack([n[..., 0], n[..., 1], arm[..., 1], arm[..., 0]]))
        print(name, "spread", round(float(c.std()), 3))
    for list_, file in [(colors, "soil_color"), (bumps, "soil_bump")]:
        sheet = (np.concatenate(list_) * 255 + .5).astype(np.uint8)
        Image.fromarray(sheet, "RGBA").save(f"{out}/{file}.webp", quality=80, alpha_quality=80, method=4, exact=True)


main()
