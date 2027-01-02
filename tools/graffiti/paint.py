"""Paints the sheet of graffiti for graffiti.gd: graffiti.webp, 4 by 4 pictures of 512 by 256 points.

Everything is made here: letters from free fonts (Inter and Caladea) worked over as spray, roller or brush,
tags from the strokes below, and two stencils that tools/cast/portraits.gd photographs from the game's own
models (general.png and craft.png). Colors are the cheap ones: black, white, oxide red, grey, old blue.
  python tools/graffiti/paint.py graffiti.webp
"""
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

W, H = 1024, 512            # Twice the final size.
HERE = Path(__file__).parent
FAT = "/usr/share/fonts/opentype/inter/Inter-Black.otf"
BOLD = "/usr/share/fonts/opentype/inter/Inter-Bold.otf"
SIGN = "/usr/share/fonts/truetype/crosextra/Caladea-Bold.ttf"
BLACK, WHITE, RED, SILVER, NAVY = "1b1b1d", "d9d6cb", "7e2a20", "a5a8a8", "2b3c57"
rng = np.random.default_rng(86)


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def grain(size, seed=None):
    """Soft noise from 0 to 1, with spots of about this many points."""
    size = size if isinstance(size, tuple) else (size, size)
    small = rng.random((max(2, int(H / size[0]) + 3), max(2, int(W / size[1]) + 3)))
    big = nd.zoom(small, (H / (small.shape[0] - 2), W / (small.shape[1] - 2)), order=3)[:H, :W]
    low, high = np.percentile(big, (1, 99))
    return np.clip((big - low) / (high - low), 0, 1)


class Wall:
    """One picture: color with an opacity, painted from back to front."""

    def __init__(self):
        self.c = np.zeros((H, W, 3))
        self.a = np.zeros((H, W))

    def coat(self, m, color):
        m = np.clip(m, 0, 1)
        if isinstance(color, str):
            color = rgb(color)
        out = m + self.a * (1 - m)
        self.c = np.where(out[..., None] > 1e-4, (color * m[..., None] + self.c * (self.a * (1 - m))[..., None]) / np.maximum(out, 1e-4)[..., None], self.c)
        self.a = out

    def spray(self, mask, code, strength=.95, soft=1.6, uneven=.25):
        m = nd.gaussian_filter(mask.astype(float), soft) * strength
        self.coat(m * (1 - uneven * grain(38)) * (1 - .10 * rng.random((H, W))), code)

    def mist(self, mask, code, reach=24, strength=.4):
        """The fog of fine drops round a line."""
        d = nd.distance_transform_edt(~(mask > .5))
        fog = np.exp(-d / reach * 2.2) * strength
        speck = rng.random((H, W)) ** 2
        self.coat(fog * (.25 + 1.2 * speck), code)

    def drips(self, mask, code, n, long=90, wide=(3, 6)):
        """Paint runs down from the lower edge."""
        img = Image.new("L", (W, H))
        d = ImageDraw.Draw(img)
        xs = np.nonzero((mask > .5).any(0))[0]
        for _ in range(n):
            x = int(rng.choice(xs))
            y = int(np.nonzero(mask[:, x] > .5)[0][-1]) - 6
            w = rng.integers(*wide)
            end = y + int(rng.uniform(.2, 1.) ** 1.5 * long)
            d.line([(x, y), (x, end)], fill=255, width=int(w))
            d.ellipse([x - w * .7, end - w * .6, x + w * .7, end + w * 1.1], fill=255)
        self.coat(nd.gaussian_filter(np.array(img) / 255., 1.) * .9, code)

    def cut(self, keep):
        self.a = self.a * np.clip(keep, 0, 1)

    def wear(self, much=.5):
        """Years outside: rain runs down it, the sun eats it, and bits fall off. The shader adds the wall's own share."""
        much *= .72
        runs = grain((260, 9)) * .6 + grain((120, 4)) * .4
        self.cut(1 - much * .75 * np.clip(runs - .45, 0, 1) * 1.6)
        self.cut(1 - much * .45 * grain(90))
        chips = grain(16) * .5 + grain(6) * .3 + grain(60) * .4
        self.cut(1 - np.clip((chips - (1.02 - much * .42)) * 9, 0, 1))
        # Scratches.
        img = Image.new("L", (W, H))
        d = ImageDraw.Draw(img)
        for _ in range(int(14 * much)):
            x, y, a, n = rng.uniform(0, W), rng.uniform(0, H), rng.uniform(-.5, .5) + (np.pi / 2 if rng.random() < .4 else 0), rng.uniform(40, 200)
            d.line([(x, y), (x + np.cos(a) * n, y + np.sin(a) * n)], fill=200, width=int(rng.integers(1, 3)))
        self.cut(1 - np.array(img) / 255.)
        # Colors sink toward the grey of the dust.
        grey = self.c @ np.array([.3, .6, .1])
        self.c = self.c * (1 - .30 * much) + (grey[..., None] * .7 + .3 * rgb("a59c8c")) * .30 * much

    def save(self):
        x, y = np.meshgrid(np.arange(W), np.arange(H))
        fade = np.clip(np.minimum.reduce([x, W - 1 - x, y, H - 1 - y]) / 20., 0, 1)
        out = np.dstack([self.c, self.a * fade])
        return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA").resize((W // 2, H // 2), Image.LANCZOS)


def swell(mask, r):
    return nd.distance_transform_edt(~mask) < r


def shrink(mask, r):
    return nd.distance_transform_edt(mask) > r


def letters(text, font, high, mid, narrow=1., space=0, rock=0., most=W - 120):
    """A row of capitals of this height, squeezed or spread, as a mask. A long row is squeezed until it fits."""
    f = ImageFont.truetype(font, 400)
    tiles = []
    for ch in text:
        if ch == " ":
            tiles.append(None)
            continue
        box = f.getbbox(ch)
        tile = Image.new("L", (box[2] - box[0] + 8, box[3] - box[1] + 8))
        ImageDraw.Draw(tile).text((4 - box[0], 4 - box[1]), ch, font=f, fill=255)
        k = high / 292.
        tiles.append(tile.resize((max(4, int(tile.width * k * narrow)), int(tile.height * k)), Image.LANCZOS))
    gap = space + high * .07
    total = sum(high * .34 * narrow + gap if t is None else t.width + gap for t in tiles) - gap
    room = min(most, 2 * min(mid[0], W - mid[0]) - 56)
    if total > room:
        fixed = gap * (len(tiles) - 1)
        return letters(text, font, high, mid, narrow * (room - fixed) / (total - fixed) * .99, space, rock, most)
    x = mid[0] - total / 2
    out = Image.new("L", (W, H))
    for t in tiles:
        if t is None:
            x += high * .34 * narrow + gap
            continue
        turned = t.rotate(rng.uniform(-rock, rock), expand=True, resample=Image.BICUBIC)
        out.paste(255, (int(x), int(mid[1] - turned.height / 2 + rng.uniform(-rock, rock) * high * .006)), turned)
        x += t.width + gap
    return np.array(out) > 127


def rough(mask, r=4., size=7):
    """Edges that a hand or a roller leaves."""
    d = nd.distance_transform_edt(mask) - nd.distance_transform_edt(~mask)
    return d + (grain(size) - .5) * 2 * r > 0


def rolled(w, mask, code, drip=6):
    """Wall paint from a wide roller: dry lanes, hard ends, slow runs."""
    m = rough(mask, 3.5, 9)
    lanes = .72 + .28 * grain((70, 5))
    dry = np.clip(1.25 - 1.1 * np.clip(grain((34, 16)) - .62, 0, 1) * 2.6, 0, 1)
    w.coat(nd.gaussian_filter(m.astype(float), .9) * .96 * lanes * dry, code)
    w.drips(m, code, drip, 120, (4, 8))


def hatch(mask, step=21, width=15, angle=.5):
    """A fast filling: slanted strokes that do not reach every corner."""
    y, x = np.mgrid[0:H, 0:W]
    t = (x * np.cos(angle) + y * np.sin(angle) + 5 * grain(60)) % step
    lane = np.clip((width - np.abs(t - step / 2) * 2) / 6 + .5, 0, 1)
    return nd.gaussian_filter(shrink(mask, 4).astype(float), 2.5) * (.35 + .65 * lane)


def throw(text, fill, line, high=250, narrow=1.05, back=None, mid=(W / 2, H / 2 - 10), rock=4.):
    """Two colors in two minutes: a loose filling and one fat outline."""
    w = Wall()
    m = swell(letters(text, FAT, high, mid, narrow, -high * .11, rock), 9)
    if back:
        w.mist(swell(m, 12), back, 20, .5)
    w.coat(hatch(m) * .92 * (1 - .3 * grain(50)), fill)
    for k in range(4, 26, 3):        # A block shadow toward the lower right.
        w.spray(np.roll(m, (k, k), (0, 1)) & ~m, line, .9, 1.2, .15)
    inner = swell(letters(text, FAT, high, mid, narrow, -high * .11, 0.), 1)
    w.spray(m & ~shrink(m, 9), line, .96, 1.8, .12)
    w.mist(m & ~shrink(m, 9), line, 12, .25)
    w.drips(m, line, 4, 90)
    return w


# Strokes on a grid 4 wide and 6 high, for a hand that writes fast: few curves, long tails.
HAND = {
    "A": [[(-.4, 7), (2.2, -.4), (3.6, 6.2)], [(.2, 4.4), (4.6, 3.6)]], "B": [[(.3, 6.2), (0, -.4), (3.2, .9), (.5, 2.8), (3.9, 4.3), (-.4, 6.4)]],
    "C": [[(4.2, .2), (.2, 2.4), (.5, 5.4), (4.4, 6)]], "D": [[(.2, -.3), (0, 6.3), (4, 3.6), (-.6, -.2)]], "E": [[(4.2, -.2), (.2, .5), (.9, 3), (3, 2.7), (.3, 3.7), (.4, 6.1), (4.8, 5.6)]],
    "G": [[(4, .1), (.2, 2.6), (.6, 5.8), (3.7, 5.6), (3.9, 3.3), (1.9, 3.5)]], "H": [[(.5, -.6), (-.1, 6.4)], [(3.9, -.2), (3.5, 7)], [(-.5, 3.6), (4.6, 2.6)]],
    "I": [[(1.1, -.3), (.7, 6.3)]], "K": [[(.3, -.4), (0, 6.5)], [(4.4, -.6), (.3, 3.3), (5, 7)]], "L": [[(.7, -.7), (.1, 5.9), (4.9, 5.3)]],
    "M": [[(-.4, 6.6), (.7, -.3), (2.1, 4), (3.7, -.6), (4.4, 6.5)]], "N": [[(-.1, 6.4), (.3, -.2), (3.5, 6.2), (4.2, -.9)]], "O": [[(2.5, -.2), (.1, 2.7), (1.6, 6.1), (4, 3.5), (1.9, -.5)]],
    "R": [[(.1, 6.5), (.2, -.3), (3.7, 1.2), (.4, 3.3), (4.8, 6.9)]], "S": [[(4.3, -.3), (.4, 1.7), (3.8, 3.9), (-.5, 6.4)]], "T": [[(-.7, .5), (4.9, -.5)], [(2.3, 0), (1.7, 6.9)]],
    "U": [[(.1, -.4), (.5, 5.7), (3.1, 5.9), (3.9, -.6)]], "V": [[(-.2, -.4), (1.9, 6.4), (4.7, -1)]], "X": [[(-.2, -.3), (4.2, 6.5)], [(4.3, -.6), (-.5, 6.8)]], "Y": [[(0, -.4), (2.1, 3.2)], [(4.6, -.9), (.6, 7)]], "Z": [[(0, .2), (4.2, -.2), (-.2, 6), (4.9, 5.5)]],
    "1": [[(.2, 1.2), (1.8, -.5), (1.3, 6.5)]], "4": [[(3.1, 6.7), (3, -.5), (-.3, 4), (4.7, 3.7)]], "7": [[(-.1, .2), (4.3, -.3), (1, 6.8)]], "9": [[(3.9, .5), (.4, 1.6), (1.7, 3.3), (3.9, .2), (2.6, 6.8)]], " ": []}


def curve(points, n=22, tight=.72):
    """A line through a few points that hurries round the corners."""
    p = np.array([points[0]] + list(points) + [points[-1]], float)
    out = []
    for i in range(len(p) - 3):
        t = np.linspace(0, 1, n)[:, None]
        a, b, c, d = p[i:i + 4]
        soft = .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - 3 * c + d - a) * t ** 3)
        out.append(soft * (1 - tight) + (b + (c - b) * t) * tight)
    return np.concatenate(out)


def stroke(lines, width, ends=.55):
    """The can comes close in the middle of a stroke and leaves at its ends."""
    img = Image.new("L", (W, H))
    d = ImageDraw.Draw(img)
    for line in lines:
        n = len(line)
        for k, (x, y) in enumerate(line):
            r = width * .5 * (ends + (1 - ends) * min(1., 4. * min(k + 1, n - k) / n))
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    return np.array(img) > 127


def write(text, x, y, unit, slant=.30, rise=-.05):
    lines = []
    for ch in text:
        grow = rng.uniform(.88, 1.16)
        for s in HAND[ch]:
            lines.append(curve([(x + (px + (6 - py) * slant) * unit + rng.uniform(-.12, .12) * unit, y + ((py - 3) * grow + 3) * unit + rng.uniform(-.15, .15) * unit) for px, py in s]))
        step = (2.1 if ch in "I1" else 3.2 if ch == " " else 4.5) * unit
        x += step
        y += step * rise
    return lines


def tag(w, text, x, y, unit, code, width, tail=True, drip=2):
    lines = write(text, x, y, unit)
    if tail:
        n = len(text) * 4.5 * unit
        lines.append(curve([(x + n * .96, y + 5.2 * unit), (x - unit, y + 8.6 * unit), (x + n * .5, y + 7.3 * unit), (x + n * 1.02, y + 7.0 * unit)], 60))
    m = stroke(lines, width)
    w.mist(m, code, width * .9, .34)
    w.spray(m, code, .93, width * .11, .35)
    w.drips(m, code, drip, 120, (3, 5))


def stencil(w, mask, code, sheet=None):
    """Through a hole in cardboard: hard edges, thin spots, and a little spray past the board."""
    m = nd.gaussian_filter(mask.astype(float), 1.1)
    w.coat(m * (.95 - .55 * np.clip(grain(70) - .55, 0, 1) * 2) * (1 - .22 * (rng.random((H, W)) > .86)), code)
    if sheet:
        x0, y0, x1, y1 = sheet
        y, x = np.mgrid[0:H, 0:W]
        out = np.maximum.reduce([x0 - x, x - x1, y0 - y, y - y1]).astype(float)
        edge = np.where(out > 0, np.exp(-out / 13.), 0) * np.clip(grain((60, 120)) - .45, 0, 1) * 1.1
        w.coat(edge * (.3 + .7 * rng.random((H, W))), code)


def bridged(mask, every=46):
    """Stencil letters: thin bars keep the middles in place."""
    img = Image.new("L", (W, H))
    d = ImageDraw.Draw(img)
    label, n = nd.label(mask)
    for s in nd.find_objects(label):
        x = (s[1].start + s[1].stop) / 2
        d.rectangle([x - 3, s[0].start - 2, x + 3, s[0].stop + 2], fill=255)
    return mask & ~(np.array(img) > 127)


def photo(name, box):
    """One of the stencils, put into a box of the picture. 0 is paint and 1 is wall."""
    img = Image.open(HERE / name)
    if name == "general.png":
        img = img.crop((140, 205, 540, 605))       # Head and shoulders.
    out = Image.new("L", (W, H), 255)
    out.paste(img.resize((box[2] - box[0], box[3] - box[1]), Image.LANCZOS), box[:2])
    return np.array(out) / 255.


# ---- The pictures ----

def general_mask(box):
    face = nd.gaussian_filter(photo("general.png", box), 1.4)
    return face < .42


def aircraft(box):
    """craft.png lacks its glass, and the blur of the tail rotor is a square."""
    img = Image.open(HERE / "craft.png").copy()
    d = ImageDraw.Draw(img)
    d.rectangle([466, 250, 560, 380], fill=255)
    d.polygon([(456, 309), (530, 304), (556, 262), (574, 262), (556, 318), (456, 321)], fill=0)
    d.polygon([(104, 338), (168, 293), (232, 281), (300, 286), (300, 330)], fill=0)
    d.line([(226, 259), (560, 262)], fill=0, width=4)
    d.line([(0, 259), (226, 259)], fill=0, width=4)
    out = Image.new("L", (W, H), 255)
    out.paste(img.crop((0, 190, 600, 420)).resize((box[2] - box[0], box[3] - box[1]), Image.LANCZOS), box[:2])
    return np.array(out) < 128


def libre():
    w = throw("LIBRE", SILVER, BLACK, 262, 1.02)
    w.wear(.62)
    return w


def wanted():
    """The General through a stencil, his eyes sprayed over."""
    w = Wall()
    m = general_mask((312, 10, 712, 410)) & (np.arange(H)[:, None] < 404)
    stencil(w, m, BLACK, (296, 14, 728, 500))
    stencil(w, bridged(letters("LIAR", FAT, 66, (512, 452), .92, 6)), BLACK)
    bar = stroke([curve([(408, 196), (520, 186), (622, 199)], 60, .3), curve([(618, 210), (500, 203), (412, 213)], 60, .3)], 27, .8)
    w.mist(bar, RED, 16, .4)
    w.spray(bar, RED, .95, 2.2, .2)
    w.drips(bar, RED, 5, 170, (3, 6))
    w.wear(.5)
    return w


def for_sale():
    w = Wall()
    rolled(w, letters("THIS ISLAND", FAT, 150, (512, 138), .74, 6, 1.6), WHITE, 5)
    rolled(w, letters("IS NOT FOR SALE", FAT, 150, (512, 352), .56, 5, 1.6), WHITE, 7)
    w.wear(.6)
    return w


def posters():
    """The same poster three times, rained on and half torn off."""
    w = Wall()
    for i in range(3):
        x = 92 + i * 286 + int(rng.uniform(-8, 8))
        y = 24 + int(rng.uniform(-10, 14))
        pw, ph = 262, 440
        sheet = Image.new("L", (W, H))
        ImageDraw.Draw(sheet).polygon([(x + rng.uniform(-5, 5), y), (x + pw, y + rng.uniform(-7, 7)), (x + pw + rng.uniform(-4, 4), y + ph), (x, y + ph + rng.uniform(-5, 5))], fill=255)
        sheet = np.array(sheet) > 127
        paper = rgb("c9c0a8") * (1 - .16 * grain((90, 50))[..., None]) * (1 - .10 * (grain((7, 160)) > .8)[..., None])
        torn = grain(70) * .75 + grain(18) * .25
        keep = sheet & (torn < (.66, .80, .58)[i])
        rim = sheet & swell(keep, 7) & ~keep       # White fibres where it ripped.
        w.coat(nd.gaussian_filter(rim.astype(float), .8) * .8, "dcd8cc")
        w.coat(nd.gaussian_filter(keep.astype(float), .8) * .97, paper)
        face = photo("general.png", (x + 14, y + 72, x + pw - 14, y + 72 + pw - 28))
        yy, xx = np.mgrid[0:H, 0:W]
        dots = (np.sin((xx + yy) * .78) * np.sin((xx - yy) * .78) + 1) / 2
        inside = (xx > x + 14) & (xx < x + pw - 14) & (yy > y + 72) & (yy < y + 72 + pw - 28)
        w.coat((face < dots * .62 + .07) & inside & keep, "25221f")
        w.coat(letters("WHERE IS", FAT, 40, (x + pw / 2, y + 40), .9, 1) & keep, "25221f")
        w.coat(letters("THE MONEY", FAT, 42, (x + pw / 2, y + 356), .74, 1) & keep, RED)
        for k in range(3):
            w.coat((letters("X" * 24, BOLD, 9, (x + pw / 2, y + 392 + k * 14), .7, 0) & keep) * .6, "4a453d")
    w.wear(.42)
    return w


def quick():
    w = Wall()
    tag(w, "KAI 97", 130, 140, 33, BLACK, 22, True, 4)
    w.wear(.45)
    return w


def layers():
    """A corner that everybody has signed."""
    w = Wall()
    for text, x, y, u, c, t in (("RENZO", 70, 60, 17, "5c6a72", 13), ("MIKA", 560, 90, 23, NAVY, 15), ("TOVE", 130, 270, 25, RED, 17), ("SUR 41", 500, 300, 20, "35382f", 13), ("LUZ", 400, 170, 24, BLACK, 18), ("ZED", 790, 250, 17, WHITE, 11), ("NIX", 60, 190, 11, BLACK, 8), ("OTIS", 360, 50, 10, WHITE, 7)):
        tag(w, text, x, y, u, c, t, rng.random() < .6, 1)
        w.cut(1 - .10 * grain(40))
    w.wear(.6)
    return w


def buffed():
    """Somebody in charge rolled grey over it. Somebody else came back."""
    w = Wall()
    old = swell(letters("RESISTE", FAT, 236, (512, 236), .80, -14, 3.), 8)
    w.spray(old, NAVY, .9, 1.8, .3)
    w.spray(old & ~shrink(old, 8), BLACK, .9, 1.6)
    y, x = np.mgrid[0:H, 0:W]
    block = rough((x > 132) & (x < 800) & (y > 96 + 16 * np.sin(x * .02)) & (y < 372 + 12 * np.sin(x * .013 + 2)), 9, 24)
    lanes = .84 + .16 * grain((12, 130))
    w.coat(nd.gaussian_filter(block.astype(float), 1.2) * .93 * lanes, rgb("8f8b80") * (1 - .10 * grain((40, 160))[..., None]))
    w.drips(block, "8f8b80", 5, 70, (4, 8))
    tag(w, "STILL HERE", 200, 214, 14, BLACK, 11, True, 3)
    w.wear(.5)
    return w


def listen():
    w = Wall()
    m = aircraft((250, 60, 790, 267))
    stencil(w, m, BLACK, (222, 48, 800, 462))
    stencil(w, bridged(letters("WHEN YOU HEAR IT", FAT, 50, (512, 330), .78, 5)), BLACK)
    stencil(w, bridged(letters("OPEN THE GATE", FAT, 66, (512, 412), .78, 6)), BLACK)
    w.wear(.48)
    return w


def out():
    w = Wall()
    rolled(w, letters("MORENO", FAT, 190, (470, 150), .80, 8, 2.), RED, 8)
    rolled(w, letters("OUT", FAT, 190, (610, 372), .92, 10, 2.), RED, 6)
    w.wear(.55)
    return w


def days():
    """Somebody keeps count."""
    w = Wall()
    lines = []
    for row in range(3):
        for group in range(7 if row < 2 else 4):
            x, y = 120 + group * 116, 74 + row * 104
            for k in range(4):
                lines.append(curve([(x + k * 20 + rng.uniform(-3, 3), y + rng.uniform(-6, 6)), (x + k * 20 + rng.uniform(-6, 6), y + 74 + rng.uniform(-7, 7))]))
            lines.append(curve([(x - 16, y + 60 + rng.uniform(-6, 6)), (x + 78, y + 14 + rng.uniform(-6, 6))]))
    m = stroke(lines, 8, .7)
    w.mist(m, "2a2a2a", 7, .25)
    w.spray(m, "2a2a2a", .88, 1., .45)
    tag(w, "DAYS", 610, 296, 20, "2a2a2a", 10, False, 1)
    w.wear(.55)
    return w


def resiste():
    w = throw("RESISTE", "6f7f8c", BLACK, 190, .96, None, (512, 246), 2.)
    w.wear(.7)
    return w


def sign_ice():
    """A shop sign on the plaster, older than the war."""
    w = Wall()
    y, x = np.mgrid[0:H, 0:W]
    block = rough((x > 60) & (x < 964) & (y > 40) & (y < 470), 3, 20)
    w.coat(block * .80 * (1 - .25 * grain((120, 60))), "b9ab86")
    w.coat(rough((x > 60) & (x < 964) & (y > 372) & (y < 470), 2, 20) * .85, "7c3a2c")
    w.coat(rough(letters("COLD DRINKS", SIGN, 118, (512, 146), .92, 6), 1.4, 9) * .90, "6b2a22")
    w.coat(rough(letters("ICE  BAIT  FUEL", SIGN, 78, (512, 290), 1.0, 7), 1.2, 9) * .88, "2f4650")
    w.coat(rough(letters("OPEN EVERY DAY", BOLD, 46, (512, 420), 1., 9), 1., 9) * .85, "d3c8a8")
    w.wear(1.)
    return w


def sign_tyres():
    w = Wall()
    y, x = np.mgrid[0:H, 0:W]
    w.coat(rough(letters("TYRES", SIGN, 190, (430, 150), 1.05, 10), 1.6, 10) * .88, "28333c")
    w.coat(rough(letters("& BRAKES", SIGN, 110, (460, 340), 1., 8), 1.4, 9) * .85, "7c3a2c")
    arrow = stroke([np.linspace((150, 444), (800, 444), 60)], 18, 1.) | stroke([np.linspace((800, 444), (742, 408), 20), np.linspace((800, 444), (742, 480), 20)], 18, 1.)
    w.coat(rough(arrow, 1.5, 9) * .84, "28333c")
    w.wear(.95)
    return w


def watched():
    """A camera on its bracket, through a stencil."""
    w = Wall()
    img = Image.new("L", (W, H))
    d = ImageDraw.Draw(img)
    d.polygon([(372, 118), (640, 176), (622, 262), (354, 204)], fill=255)
    d.polygon([(650, 184), (694, 176), (676, 288), (632, 264)], fill=255)
    d.polygon([(352, 98), (664, 166), (661, 178), (349, 110)], fill=255)
    d.line([(446, 226), (414, 300), (330, 300)], fill=255, width=20)
    d.rectangle([306, 246, 326, 356], fill=255)
    d.line([(520, 214), (528, 178)], fill=0, width=5)
    for k in range(3):
        d.arc([700 + k * 36, 190 - k * 20, 760 + k * 36, 290 + k * 20], -56, 56, fill=255, width=9)
    stencil(w, np.array(img) > 127, BLACK, (262, 70, 868, 466))
    stencil(w, bridged(letters("THEY COUNT US", FAT, 62, (560, 414), .84, 6)), BLACK)
    w.wear(.45)
    return w


def eyes_open():
    w = Wall()
    tag(w, "NO GOLD", 120, 70, 23, WHITE, 17, False, 3)
    tag(w, "NO KINGS", 180, 270, 24, WHITE, 18, True, 4)
    w.wear(.5)
    return w


def water():
    """Painted by the river people on the piers: how high it came."""
    w = Wall()
    for y, text, c in ((96, "FLOOD 91", "39505c"), (238, "FLOOD 04", "39505c"), (372, "FLOOD 17", RED)):
        line = stroke([curve([(90, y + 40), (360, y + 37), (640, y + 42), (930, y + 38)], 90, .2)], 9, .9)
        w.spray(line, c, .85, 1.2, .4)
        w.coat(rough(letters(text, BOLD, 52, (250 if y != 238 else 300, y), .95, 7, 1.), 1.6, 8) * .88, c)
    w.wear(.75)
    return w


# The order is the number in graffiti_sites.gd. find.gd knows which wall each one suits.
PICTURES = [libre, wanted, for_sale, posters, quick, layers, buffed, listen, out, days, resiste, sign_ice, sign_tyres, watched, eyes_open, water]


def draw(i):
    global rng
    rng = np.random.default_rng(1086 + i)
    return PICTURES[i]().save()


if __name__ == "__main__":
    sheet = Image.new("RGBA", (2048, 1024))
    with Pool(4) as pool:
        for i, img in enumerate(pool.map(draw, range(len(PICTURES)), 1)):
            sheet.paste(img, (i % 4 * 512, i // 4 * 256))
    # Colors reach past their edges, so that small copies get no dark rim.
    a = np.array(sheet).astype(float)
    near = nd.distance_transform_edt(a[..., 3] < 8, return_distances=False, return_indices=True)
    a[..., :3] = a[near[0], near[1], :3]
    Image.fromarray(a.astype(np.uint8), "RGBA").save(sys.argv[1], quality=88, exact=True)
    print("PASS", len(PICTURES), "pictures")
