"""Crops the five portraits of tools/cast/portraits.gd into one strip for the radio and the map.
  python tools/cast/sheet.py OUTDIR/ leaders.webp
"""
import sys

from PIL import Image

# The middle of each square and its side, in parts of the picture.
HEADS = [(.56, .46, .62), (.42, .37, .64), (.54, .39, .62), (.42, .41, .58), (.51, .61, .62)]
strip = Image.new("RGB", (5 * 192, 192))
for i, (x, y, side) in enumerate(HEADS):
    img = Image.open(f"{sys.argv[1]}leader{i}.png").convert("RGB")
    n = img.width
    box = [int((x - side / 2) * n), int((y - side / 2) * n), int((x + side / 2) * n), int((y + side / 2) * n)]
    strip.paste(img.crop(box).resize((192, 192), Image.LANCZOS), (i * 192, 0))
strip.save(sys.argv[2], quality=90)
