"""Cut the icon artwork from its white surround and write the Android icon layers.

Needs Pillow, NumPy and SciPy. Run from the project root: python tools/icon/make.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
LAYER = 432     # Android draws layers of 108 dp, and the launcher shows the middle 72 dp.
SHOWN = 288
ART = 300       # A little larger than the visible part, so the frame always reaches the edge.


def cutout(image):
    """Remove the pale surround and its shadow, which touch the picture's border."""
    a = np.asarray(image).astype(float)
    top, low = a.max(2), a.min(2)
    pale = ((top - low) / np.maximum(top, 1) < .16) & (top > 110)
    label, _ = ndimage.label(pale)
    rim = set(np.unique(np.concatenate([label[0], label[-1], label[:, 0], label[:, -1]]))) - {0}
    body = ndimage.binary_opening(~np.isin(label, list(rim)), iterations=4)
    label, count = ndimage.label(body)
    sizes = ndimage.sum(body, label, range(1, count + 1))
    body = ndimage.binary_fill_holes(label == 1 + int(np.argmax(sizes)))
    return ndimage.binary_erosion(body, iterations=3)


def main():
    image = Image.open(ROOT / "tools/icon/artwork.jpg").convert("RGB")
    body = cutout(image)
    alpha = Image.fromarray((body * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.3))
    art = image.copy()
    art.putalpha(alpha)
    rows, cols = np.where(body)
    art = art.crop((cols.min(), rows.min(), cols.max() + 1, rows.max() + 1))

    # Carry the cardboard of the frame outward to fill the whole layer.
    size = LAYER * 2
    small = art.resize((ART * 2, ART * 2), Image.LANCZOS)
    sheet = Image.new("RGBA", (size, size))
    sheet.paste(small, ((size - ART * 2) // 2,) * 2)
    solid = ndimage.binary_erosion(np.asarray(sheet)[:, :, 3] > 250, iterations=5)
    near = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    card = np.asarray(sheet)[:, :, :3][near[0], near[1]].astype(float)
    smooth = ndimage.gaussian_filter(card, (7, 7, 0))
    rng = np.random.default_rng(4)
    grain = ndimage.gaussian_filter(rng.normal(size=(size, size)), (.7, 3.)) * 7.
    smooth += grain[:, :, None]
    back = Image.fromarray(np.clip(smooth, 0, 255).astype("uint8"))

    out = ROOT / "branding"
    back.resize((LAYER, LAYER), Image.LANCZOS).save(out / "launcher-background.png")
    sheet.resize((LAYER, LAYER), Image.LANCZOS).save(out / "launcher-foreground.png")
    art.resize((192, 192), Image.LANCZOS).save(out / "launcher.png")


if __name__ == "__main__":
    main()
