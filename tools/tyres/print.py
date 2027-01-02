#!/usr/bin/env python3
"""The lettering on every tyre: one half turn of the sidewall, rolled out flat. White letters on black.

    python3 tools/tyres/print.py        (needs Pillow and the Inter font, both free)

motor_pool.gd lays it round the sidewall twice, and paintwork.gdshaderinc prints it on the rubber.
"""
import os
from PIL import Image, ImageDraw, ImageFont

TEXT = "POLYMORPHIC STUDIOS"
FONT = "/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf"
W, H = 2048, 128            # Half a turn, by the height of the printed band.
SHARE = 150 / 180           # How much of the half turn the words fill.
CAP = 92                    # Height of the letters.

font = ImageFont.truetype(FONT, 127)
top, foot = font.getbbox("H")[1], font.getbbox("H")[3]
widths = [font.getlength(c) for c in TEXT]
space = (W * SHARE - sum(widths)) / (len(TEXT) - 1)
page = Image.new("L", (W, H), 0)
pen = ImageDraw.Draw(page)
x = W * (1 - SHARE) / 2
for c, wide in zip(TEXT, widths):
    pen.text((x, (H - (foot - top)) / 2 - top), c, font=font, fill=255)
    x += wide + space
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "materials", "tyre.png")
page.resize((W // 2, H // 2), Image.LANCZOS).save(out, optimize=True)
print(os.path.normpath(out), "letters", foot - top, "of", H, "gap", round(space, 1))
