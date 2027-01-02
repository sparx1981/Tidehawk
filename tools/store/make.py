"""Write the icon and the banner for the Google Play listing into store/.

Needs Pillow, NumPy and SciPy. Run from the project root: python tools/store/make.py
"""
import importlib.util
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location("icon", ROOT / "tools/icon/make.py")
icon = importlib.util.module_from_spec(spec)
spec.loader.exec_module(icon)


def square():
    """The artwork on a full square. The store rounds the corners itself."""
    image = Image.open(ROOT / "tools/icon/artwork.jpg").convert("RGB")
    body = icon.cutout(image)
    art = image.copy()
    art.putalpha(Image.fromarray((body * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.3)))
    rows, cols = np.where(body)
    art = art.crop((cols.min(), rows.min(), cols.max() + 1, rows.max() + 1))
    size, wide = 1024, 1060
    sheet = Image.new("RGBA", (size, size))
    sheet.paste(art.resize((wide, wide), Image.LANCZOS), ((size - wide) // 2,) * 2)
    solid = ndimage.binary_erosion(np.asarray(sheet)[:, :, 3] > 250, iterations=8)
    near = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    card = ndimage.gaussian_filter(np.asarray(sheet)[:, :, :3][near[0], near[1]].astype(float), (10, 10, 0))
    back = Image.fromarray(np.clip(card, 0, 255).astype("uint8")).convert("RGBA")
    return Image.alpha_composite(back, sheet).resize((512, 512), Image.LANCZOS)


def banner():
    """The title painting without its frame, 1024 x 500."""
    art = Image.open(ROOT / "tools/title/painted.webp").convert("RGB")
    wide = art.width - 52
    tall = round(wide * 500 / 1024)
    return art.crop((26, 18, 26 + wide, 18 + tall)).resize((1024, 500), Image.LANCZOS)


if __name__ == "__main__":
    out = ROOT / "store"
    square().save(out / "icon.png")
    banner().save(out / "banner.png")
