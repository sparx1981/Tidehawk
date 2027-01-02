"""Plan the road network: proper town crossings, square side roads and nothing on top of anything.

Reads source.json, the least-cost paths from tools/island/bake.py, and writes network.json.
The game finds the junctions by itself: an end that touches another road becomes one.
Needs NumPy. Run from the project root: python tools/roads/plan.py
"""
import json
import sys
from itertools import permutations
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
WIDE, ROAD, SPUR = 3.1, 2.6, 2.3
VERGE = 1.36
LAND = None


def path(route, step=3., straight=False):
    """The curve roads.gd bakes from control points, as Godot's Curve2D draws it."""
    r = np.array(route, float)
    out = [r[0]]
    for i in range(len(r) - 1):
        ta = np.zeros(2) if straight else (r[i + 1] - r[max(i - 1, 0)]) / 6
        tb = np.zeros(2) if straight else (r[min(i + 2, len(r) - 1)] - r[i]) / 6
        n = max(2, int(np.hypot(*(r[i + 1] - r[i])) / step) + 2)
        t = np.linspace(0, 1, n)[1:, None]
        out += list((1 - t)**3 * r[i] + 3 * (1 - t)**2 * t * (r[i] + ta) + 3 * (1 - t) * t * t * (r[i + 1] - tb) + t**3 * r[i + 1])
    return np.array(out)


def spaced(p, step):
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    n = max(1, round(s[-1] / step))
    return np.stack([np.interp(np.linspace(0, s[-1], n + 1), s, q) for q in p.T], 1)


def bezier(a, ta, b, tb, n=40):
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t)**3 * a + 3 * (1 - t)**2 * t * (a + ta) + 3 * (1 - t) * t * t * (b - tb) + t**3 * b


def unit(v): return v / max(np.hypot(*v), 1e-9)


def away(p, q):
    """Distance from every point of p to the nearest point of q."""
    return np.sqrt(((p[:, None] - q[None])**2).sum(2)).min(1)


def bend(p):
    """Sharpest curvature along evenly spaced points."""
    q = spaced(p, 4.)
    a, b = np.diff(q[:-1], axis=0), np.diff(q[1:], axis=0)
    turn = np.abs(np.arctan2(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0], (a * b).sum(1)))
    return turn.max() / 4. if len(turn) else 0.


def ground(p):
    """Height of the land from island.f32, the coarse grid of world_scale.gd."""
    global LAND
    if LAND is None: LAND = np.fromfile(ROOT / "island.f32", "<f4").reshape(404, 557)
    q = np.stack([(p[:, 1] + 7016.7) / 19.95, (p[:, 0] + 5566.05) / 19.95])
    i = np.clip(np.floor(q).astype(int), 0, [[402], [555]])
    u, v = q - i
    at = lambda r, c: LAND[i[0] + r, i[1] + c]
    return (1 - u) * ((1 - v) * at(0, 0) + v * at(0, 1)) + u * ((1 - v) * at(1, 0) + v * at(1, 1))


def climb(p):
    """Cost of ground steeper than a road may be."""
    q = spaced(p, 9.)
    step = np.hypot(*np.diff(q, axis=0).T)
    return np.maximum(np.abs(np.diff(ground(q))) / step - .1, 0).max() * 90


def frontier():
    """The paved roads in world_scale.gd, with the scenic loop of pass_district.gd."""
    text = (ROOT / "world_scale.gd").read_text()
    block = text[text.index("const FRONTIER_ROADS=["):]
    block = block[:block.index("\n]\n")]
    consts = {"PORT": (3700., -2420.), "CITADEL+CitadelStreets.APPROACH+Vector2(-": None}
    roads = []
    import re
    for line in re.split(r"\n \[|, *\n? *Pass\.SPUR", block)[1:]:
        points = []
        for m in re.finditer(r"CITADEL\+CitadelStreets\.APPROACH(?:\+Vector2\(([-\d.]+),([-\d.]+)\))?|PORT(?:\+Vector2\(([-\d.]+),([-\d.]+)\))?|Vector2\(([-\d.]+),([-\d.]+)\)", line):
            if m.group(0).startswith("CITADEL"):
                points.append((4224 + float(m.group(1) or 0), -3000 + float(m.group(2) or 0)))
            elif m.group(0).startswith("PORT"):
                points.append((3700 + float(m.group(3) or 0), -2420 + float(m.group(4) or 0)))
            else:
                points.append((float(m.group(5)), float(m.group(6))))
        if points:
            roads.append(points)
    spur = (ROOT / "pass_district.gd").read_text()
    spur = spur[spur.index("const SPUR=["):]
    spur = [tuple(map(float, m)) for m in re.findall(r"Vector2\(([-\d.]+),([-\d.]+)\)", spur[:spur.index("]")])]
    roads.insert(2, spur)
    assert len(roads) == 4, [len(r) for r in roads]
    return [path(r, 2., i == 2) for i, r in enumerate(roads)]


def main():
    data = json.loads((ROOT / "tools/roads/source.json").read_text())
    towns = [np.array(t, float) for t in data["towns"]]
    lots = np.array([l[1:5] for l in data["lots"]], float)
    wide = frontier()
    long = [path(r) for r in data["roads"][:25]]
    half = [58. if i % 2 else 38. for i in range(16)]
    axes = np.array([(1, 0), (0, 1), (-1, 0), (0, -1)], float)

    def lot_gap(p):
        """Clearance between the edge of a road and the nearest building."""
        d = np.abs(p[:, None] - lots[None, :, :2]) - lots[None, :, 2:] / 2
        return np.hypot(*np.maximum(d, 0).transpose(2, 0, 1)).min() - ROAD * VERGE

    def town_of(p):
        d = [np.hypot(*(p - t)) for t in towns]
        return int(np.argmin(d)) if min(d) < 1. else -1

    # Side roads that used to leave a town on top of another road now branch off that road.
    # The value says which end, and which road takes it.
    onto = {(0, 0): "F0", (11, 1): "F3", (12, 0): "F3", (15, 1): "F0", (16, 0): "F0", (17, 1): "F0",
            (18, 1): "F0", (19, 0): "N4", (21, 1): "F0", (22, 1): "F3", (24, 0): "N1", (24, 1): "F0"}
    ends = {}
    for i, r in enumerate(long):
        for e in (0, 1):
            t = town_of(r[-e])
            if t >= 0 and (i, e) not in onto:
                ends.setdefault(t, []).append((i, e))

    def toward(i, e):
        """The road as it leads to this end."""
        return long[i] if e else long[i][::-1]

    gate = {}
    for t, group in ends.items():
        # Give every arriving road its own street, with the least turning in total.
        bearing = []
        for i, e in group:
            p = toward(i, e)
            out = p[np.hypot(*(p - towns[t]).T) > 130]
            bearing.append(unit(out[-1] - towns[t]))
        best = min(permutations(range(4), len(group)),
                   key=lambda pick: sum(np.arccos(np.clip(bearing[k] @ axes[a], -1, 1))**2 for k, a in enumerate(pick)))
        for (i, e), a in zip(group, best):
            gate[i, e] = a

    def enter_town(i, e):
        t = town_of(long[i][-e])
        axis = axes[gate[i, e]]
        mouth = towns[t] + axis * (half[t] + 8.)
        p = toward(i, e)
        d = np.hypot(*(p - towns[t]).T)
        best = None
        for radius in range(100, 330, 10):
            k = len(d) - 1 - int(np.argmax(d[::-1] > radius))
            if d[k] < radius - 8 or k < 2: continue
            a, ta = p[k], unit(p[k] - p[k - 1])
            span = np.hypot(*(mouth - a))
            for h0 in (.3, .42, .55):
                for h1 in (.3, .42, .55, .7):
                    curve = bezier(a, ta * span * h0, mouth, -axis * span * h1)
                    gap = lot_gap(curve)
                    if gap < 1.2: continue
                    cost = max(0, bend(curve) - 1 / 60) * 900 + bend(curve) * 60 + radius * .012
                    cost += 3 * (np.hypot(*np.diff(curve, axis=0).T).sum() / span - 1)
                    if best is None or cost < best[0]: cost += climb(curve)
                    if best is None or cost < best[0]: best = (cost, k, curve)
        assert best, ("no way into town", t, i)
        return np.vstack([p[:best[1]], best[2], towns[t][None]])

    done = {"F%d" % i: r for i, r in enumerate(wide)}
    taken = {name: [] for name in list(done) + ["N%d" % i for i in range(25)]}
    for i, near in ((0, [(-185, -214), (-1580, -1418)]), (1, []), (3, [(488, -2827), (3697, -2473)])):
        for p in near: taken["F%d" % i].append(np.array(p, float))

    def join(p, host, name):
        """Branch off another road, square to it and clear of its other junctions."""
        gap = away(p, host)
        best = None
        for k in range(len(p) - 1, 2, -1):
            left = np.hypot(*np.diff(p[k:], axis=0).T).sum() if k < len(p) - 1 else 0
            if left > 1400: break
            if k % 3 or gap[k] < 26 or gap[:k].min() < 20: continue
            a, ta = p[k], unit(p[k] - p[k - 1])
            d = np.hypot(*(host - a).T)
            for j in range(4, len(host) - 4, 6):
                if d[j] > 170 or d[j] > gap[k] * 1.9 + 20: continue
                b = host[j]
                if any(np.hypot(*(b - q)) < 46 for q in taken[name]): continue
                if min(np.hypot(*(b - host[0])), np.hypot(*(b - host[-1]))) < 46: continue
                if min(np.hypot(*(b - t)) for t in towns) < 78: continue
                run = unit(host[j + 3] - host[j - 3])
                square = np.array([-run[1], run[0]])
                if square @ (b - a) < 0: square = -square
                for h0 in (.3, .45):
                    for h1 in (.35, .5):
                        for lean in (-.25, 0., .25):
                            into = unit(square + run * lean)
                            curve = bezier(a, ta * d[j] * h0, b, into * d[j] * h1)
                            cost = max(0, bend(curve) - 1 / 45) * 900 + bend(curve) * 60 + abs(lean) * 4 + left * .004
                            cost += 3 * (np.hypot(*np.diff(curve, axis=0).T).sum() / d[j] - 1)
                            if best is None or cost < best[0]: cost += climb(curve)
                            if best is not None and cost >= best[0]: continue
                            # It must not run beside the road it joins.
                            back = np.hypot(*(curve - b).T)
                            if np.any((back > 16) & (away(curve, host) < np.minimum(back * .62, 24))): continue
                            if lot_gap(curve) < 1.2: continue
                            best = (cost, k, curve, b)
        assert best, ("no junction", name)
        taken[name].append(best[3])
        return np.vstack([p[:best[1]], best[2]])

    order = [i for i in range(25) if i not in (19, 24)] + [19, 24]
    for i in order:
        for e in (0, 1):
            if (i, e) in onto:
                long[i] = join(toward(i, e), done[onto[i, e]], onto[i, e])
            elif town_of(long[i][-e]) >= 0:
                long[i] = enter_town(i, e)
            else:
                # The end already meets the last point of a paved road.
                long[i] = toward(i, e)
                long[i] = np.vstack([long[i][np.hypot(*(long[i] - wide[1][-1]).T) > 60], bezier(
                    *(lambda q, t: (q, t * 24, wide[1][-1], unit(np.array([-52., -61.])) * 24))(
                        long[i][np.hypot(*(long[i] - wide[1][-1]).T) > 60][-1],
                        unit(np.diff(long[i][np.hypot(*(long[i] - wide[1][-1]).T) > 60][-2:], axis=0)[0])))])
            if not e: long[i] = long[i][::-1]
        done["N%d" % i] = long[i]

    roads = []
    for i, r in enumerate(long):
        keep = spaced(r, 7.)
        roads.append(keep.round(2).tolist())
    # Streets without a road stop behind the last building.
    for t, c in enumerate(towns):
        used = {gate[k] for k in gate if town_of(np.array(data["roads"][k[0]][-k[1]])) == t}
        for a in range(4):
            if a not in used: roads.append([c.tolist(), (c + axes[a] * half[t]).tolist()])
    spurs = []
    for pad, a, road in (((-1580, -1450), (-1580, -1418), 0), ((460, -2830), (487, -2827), 3), ((2150, -4010), None, 1), ((3700, -2420), (3697, -2472), 3)):
        pad = np.array(pad, float)
        start = wide[road][-1] if a is None else wide[road][np.argmin(np.hypot(*(wide[road] - a).T))]
        spurs.append([start.round(3).tolist(), (pad + unit(start - pad) * 4.6).round(3).tolist()])
    # The roads along the rim of the gorge, from both ends of the dam.
    spurs += [[[p[0], p[1]] for p in line] for line in json.loads((ROOT / "tools/roads/rim.json").read_text())]
    data["roads"] = roads
    data["spurs"] = spurs
    if "--dry" not in sys.argv:
        (ROOT / "network.json").write_text(json.dumps(data, separators=(",", ":")) + "\n")
    print("Roads", len(roads), "spurs", len(spurs), "length %.1f km" % (sum(np.hypot(*np.diff(np.array(r), axis=0).T).sum() for r in roads) / 1000))
    return wide, [np.array(r) for r in roads], [np.array(r) for r in spurs]


if __name__ == "__main__":
    main()
