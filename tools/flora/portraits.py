"""Packs the views of portrait.gd: color with outline, and the direction each leaf faces with its shade."""
import sys
import numpy as np
from PIL import Image
from nursery import spread
NAMES = "gnarled coconut pine savanna jacaranda kapok leaning royal".split()
FINE, ROUGH = 2, 4    # How much to shrink the colors and the directions.


SIDES, ROWS, WIDE = 16, 3, 10


def pack(a):
    """Ten frames to a row, on a sheet whose sides are powers of two."""
    f = a.shape[0] // ROWS
    high, wide = (1024, 2048) if f == 204 else (512, 1024)
    sheet = np.zeros((high, wide, a.shape[2]), np.float32)
    for n in range(SIDES * ROWS):
        row, side = divmod(n, SIDES)
        y, x = divmod(n, WIDE)
        sheet[y * f:(y + 1) * f, x * f:(x + 1) * f] = a[row * f:(row + 1) * f, side * f:(side + 1) * f]
    return sheet


def line(x):
    return np.where(x <= .04045, x / 12.92, ((x + .055) / 1.055) ** 2.4)


def shrink(a, over):
    h, w = a.shape[:2]
    return a.reshape(h // over, over, w // over, over, -1).mean((1, 3))


color, normal = [], []
for name in NAMES:
    one, two, three = (np.asarray(Image.open(f"{sys.argv[1]}/{name}_view{i}.png").convert("RGBA"), np.float32) / 255 for i in (1, 2, 3))
    a = one[..., 3:]
    cover = shrink(a, FINE)
    keep = np.maximum(cover, 1e-4)
    # Average in light, not in display values.
    rgb = shrink(line(one[..., :3]) * a, FINE) / keep
    rgb = np.where(rgb <= .0031308, rgb * 12.92, 1.055 * np.maximum(rgb, 1e-6) ** (1 / 2.4) - .055)
    color.append(pack(spread(np.dstack([rgb, cover]))))
    cover = shrink(a, ROUGH)
    keep = np.maximum(cover, 1e-4)
    way = shrink(line(two[..., :3]) * a, ROUGH) / keep
    deep = shrink(line(three[..., :1]) * a, ROUGH) / keep
    second = spread(np.dstack([way, cover]))[..., :3]
    dark = spread(np.dstack([deep, deep, deep, cover]))[..., :1]
    normal.append(pack(np.dstack([second, dark])))
    print(name, "covers %.3f" % cover.mean())
for file, rows, quality in (("far_color", color, 84), ("far_normal", normal, 86)):
    im = Image.fromarray((np.clip(np.vstack(rows), 0, 1) * 255 + .5).astype(np.uint8), "RGBA")
    im.save(f"{sys.argv[2]}/{file}.webp", quality=quality, method=4, exact=True)
    print(file, im.size)
