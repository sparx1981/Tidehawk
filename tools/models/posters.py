"""Paints the enemy's posters: four wide ones, and the long banner of the cathedral lying on its side.
Run from the project root: python3 tools/models/posters.py
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H, S = 512, 256, 3          # One poster, and how much larger it is painted.
INK, RED, CREAM, GOLD, SMOKE = (27, 24, 22), (150, 44, 30), (226, 208, 168), (205, 148, 52), (74, 62, 52)
FONT = "/usr/share/fonts/truetype/freefont/FreeSansBold.ttf"


def page(color):
    im = Image.new("RGB", (W * S, H * S), color)
    return im, ImageDraw.Draw(im)


def rays(d, c, a, b, n=18, turn=0.):
    far = (W + H) * S
    d.rectangle([0, 0, W * S, H * S], fill=a)
    for i in range(n):
        u, v = (2 * math.pi * (i + turn) / n, 2 * math.pi * (i + turn + .5) / n)
        d.polygon([c, (c[0] + far * math.cos(u), c[1] + far * math.sin(u)), (c[0] + far * math.cos(v), c[1] + far * math.sin(v))], fill=b)


def words(im, text, box, color):
    """Fills a box with one line, as a stencil cutter would."""
    f = ImageFont.truetype(FONT, 200)
    l, t, r, b = f.getbbox(text)
    line = Image.new("L", (r - l, b - t), 0)
    ImageDraw.Draw(line).text((-l, -t), text, font=f, fill=255)
    x0, y0, x1, y1 = [int(v * S) for v in box]
    line = line.resize((x1 - x0, y1 - y0), Image.LANCZOS)
    im.paste(Image.new("RGB", line.size, color), (x0, y0), line)


def badge(d, x, y, r, a, b):
    """The mark of the garrison: two chevrons in a ring."""
    x, y, r = x * S, y * S, r * S
    d.ellipse([x - r, y - r, x + r, y + r], fill=a)
    d.ellipse([x - r * .84, y - r * .84, x + r * .84, y + r * .84], fill=b)
    for k in (-.34, .16):
        d.polygon([(x - r * .56, y + r * (k + .40)), (x, y + r * (k - .10)), (x + r * .56, y + r * (k + .40)), (x + r * .56, y + r * (k + .12)), (x, y + r * (k - .38)), (x - r * .56, y + r * (k + .12))], fill=a)


def pts(d, points, x, y, k, color):
    d.polygon([((x + p[0] * k) * S, (y + p[1] * k) * S) for p in points], fill=color)


def soldier(d, x, y, k, a, b):
    """Head and shoulders from the side, under a helmet."""
    pts(d, [(-62, 110), (-58, 62), (-34, 44), (-22, 40), (-22, 20), (24, 20), (22, 40), (44, 48), (66, 68), (72, 110)], x, y, k, a)
    pts(d, [(-26, -14), (34, -14), (40, 2), (36, 8), (38, 20), (30, 34), (6, 38), (-24, 26)], x, y, k, b)
    pts(d, [(4, 18), (38, 12), (38, 22), (30, 34), (8, 38)], x, y, k, a)
    pts(d, [(-38, 4), (-38, -14), (-30, -38), (-8, -50), (16, -48), (34, -34), (40, -12), (50, -8), (50, -3), (-24, -3), (-28, 6)], x, y, k, a)


def gunship(d, x, y, k, a):
    pts(d, [(-58, -4), (-44, -18), (-14, -22), (20, -20), (34, -8), (112, -14), (124, -36), (134, -36), (130, -6), (112, 0), (36, 10), (18, 20), (-30, 20), (-54, 10)], x, y, k, a)
    pts(d, [(-106, -34), (96, -34), (96, -30), (-106, -30)], x, y, k, a)
    pts(d, [(-8, -36), (2, -36), (4, -20), (-10, -20)], x, y, k, a)
    pts(d, [(-28, 26), (26, 26), (26, 32), (-28, 32)], x, y, k, a)
    pts(d, [(-64, 10), (-46, 12), (-46, 17), (-78, 15), (-78, 11)], x, y, k, a)


def peace():
    im, d = page(CREAM)
    rays(d, (118 * S, 110 * S), CREAM, GOLD, 16, .2)
    d.rectangle([0, 196 * S, W * S, H * S], fill=RED)
    soldier(d, 118, 86, 1.02, INK, (176, 128, 92))
    words(im, "ORDER", (236, 30, 488, 104), INK)
    words(im, "IS PEACE", (236, 118, 488, 176), RED)
    badge(d, 458, 226, 20, CREAM, RED)
    words(im, "KEEP THE CURFEW", (24, 214, 404, 240), CREAM)
    return im


def sky():
    im, d = page(RED)
    rays(d, (256 * S, 300 * S), RED, (176, 62, 36), 30)
    gunship(d, 150, 92, 1.12, INK)
    gunship(d, 404, 52, .46, INK)
    gunship(d, 428, 104, .34, INK)
    d.rectangle([0, 160 * S, W * S, H * S], fill=INK)
    words(im, "THE SKY IS OURS", (26, 178, 486, 238), CREAM)
    badge(d, 46, 38, 24, INK, GOLD)
    return im


def eye():
    im, d = page(INK)
    x, y = 256 * S, 88 * S
    up = [(x + math.cos(a) * 176 * S, y + 46 * S - math.sin(a) * 116 * S) for a in np.linspace(.42, math.pi - .42, 60)]
    low = [(px, 2 * (up[0][1]) - py) for px, py in reversed(up)]
    d.polygon(up + low, fill=CREAM)
    y = up[0][1]
    d.ellipse([x - 62 * S, y - 62 * S, x + 62 * S, y + 62 * S], fill=RED)
    d.ellipse([x - 30 * S, y - 30 * S, x + 30 * S, y + 30 * S], fill=INK)
    d.ellipse([x + 6 * S, y - 30 * S, x + 24 * S, y - 12 * S], fill=CREAM)
    d.rectangle([0, 170 * S, W * S, H * S], fill=GOLD)
    words(im, "WE SEE YOU", (58, 184, 454, 242), INK)
    return im


def report():
    im, d = page((188, 158, 104))
    d.rectangle([0, 0, 190 * S, H * S], fill=INK)
    # A radio handset in a fist.
    pts(d, [(-26, -96), (-18, -96), (-18, -34), (30, -34), (30, 96), (-32, 96), (-32, -34), (-26, -34)], 96, 130, 1.06, GOLD)
    for k in range(5):
        pts(d, [(-20, -18 + k * 9), (18, -18 + k * 9), (18, -14 + k * 9), (-20, -14 + k * 9)], 96, 130, 1.06, INK)
    pts(d, [(-46, 34), (40, 28), (48, 42), (46, 84), (20, 104), (-40, 104), (-52, 78)], 96, 130, 1.06, (176, 128, 92))
    for k in range(3):
        pts(d, [(-50, 50 + k * 16), (34, 46 + k * 16), (34, 49 + k * 16), (-50, 53 + k * 16)], 96, 130, 1.06, SMOKE)
    words(im, "REPORT", (212, 34, 490, 108), INK)
    words(im, "STRANGERS", (212, 124, 490, 180), RED)
    words(im, "REWARD  500", (212, 204, 428, 230), INK)
    badge(d, 464, 218, 22, INK, (188, 158, 104))
    return im


def banner():
    """Drawn lying down: its top is on the left."""
    im = Image.new("RGB", (H * S, W * S), RED)
    d = ImageDraw.Draw(im)
    for a, b in ((0, 14), (242, 256)):
        d.rectangle([a * S, 0, b * S, W * S], fill=INK)
    for a, b in ((20, 24), (232, 236)):
        d.rectangle([a * S, 0, b * S, W * S], fill=GOLD)
    badge(d, 128, 150, 84, CREAM, INK)
    for k, text in enumerate(("ORDER", "ABOVE", "ALL")):
        words(im, text, (46, 276 + k * 62, 210, 322 + k * 62), CREAM)
    return im.rotate(90, expand=True)


def weather(im, rng, cloth=False):
    """Sun, rain and poor paste."""
    x = np.asarray(im.resize((W, H), Image.LANCZOS)).astype(float) / 255
    noise = lambda size, seed: np.asarray(Image.fromarray((rng.random((H // size + 2, W // size + 2)) * 255).astype("u1")).resize((W, H), Image.BICUBIC)).astype(float) / 255
    big, mid, fine = noise(64, 0), noise(14, 1), noise(2, 2)
    dust = np.array([.70, .62, .50])
    x = x * (1 - .16 - .14 * big[..., None]) + dust * (.16 + .14 * big[..., None])
    x *= .86 + .22 * mid[..., None] * .6 + .08 * fine[..., None]
    drip = np.asarray(Image.fromarray((rng.random((2, W // 3)) * 255).astype("u1")).resize((W, H), Image.BICUBIC)).astype(float) / 255
    fall = np.linspace(1, .25, H)[:, None] if not cloth else .25
    x *= 1 - .30 * np.clip(drip * 1.9 - 1.05, 0, 1)[..., None] * (fall[..., None] if not cloth else fall)
    if not cloth:
        for c in range(1, 4):           # Sheets that do not quite meet.
            u = int(W * c / 4)
            x[:, u:u + 1] *= .72
            x[:, u + 1:u + 2] *= 1.08
        x[H // 2:H // 2 + 1] *= .76
        # Torn corners show the boards behind.
        torn = noise(20, 3) * .6 + noise(6, 4) * .4
        edge = np.minimum.reduce([np.arange(W)[None, :] + 0 * np.arange(H)[:, None], (W - 1 - np.arange(W))[None, :] + 0 * np.arange(H)[:, None], 1.6 * np.arange(H)[:, None] + 0 * np.arange(W)[None, :], 1.6 * (H - 1 - np.arange(H))[:, None] + 0 * np.arange(W)[None, :]])
        gone = torn - .25 > .40 * np.clip(edge / 22., 0, 1.9)
        rim = np.asarray(Image.fromarray((gone * 255).astype("u1")).filter(ImageFilter.MaxFilter(3))) > 0
        x[rim] = np.array([.80, .76, .66]) * (.8 + .2 * fine[rim][:, None])
        x[gone] = np.array([.34, .28, .21]) * (.7 + .5 * mid[gone][:, None])
    return Image.fromarray((np.clip(x, 0, 1) * 255).astype("u1"))


if __name__ == "__main__":
    sheet = Image.new("RGB", (W * 2, H * 3), INK)
    for k, make in enumerate((peace, sky, eye, report)):
        sheet.paste(weather(make(), np.random.default_rng(40 + k)), (W * (k % 2), H * (k // 2)))
    sheet.paste(weather(banner(), np.random.default_rng(44), True), (0, H * 2))
    sheet = sheet.crop((0, 0, W * 2, H * 3))
    sheet.save("walls/posters.webp", quality=90, method=6)
    print("PASS", sheet.size)
