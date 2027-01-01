"""Draws the map of landscapes: which plants, soil and grass belong where.

  python regions.py HEIGHT.f32 OUT
HEIGHT.f32 is island.f32 with the city, pass and beaches worked in, as saved by regions.gd.
Writes OUT/regions.u8 (one landscape per 20 m square) and OUT/regions_a.png and OUT/regions_b.png (soft shares for the ground).
"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt, label

COAST, DELTA, FARM, DRY, RAINFOREST, RIDGE, TOWN = range(7)
W, H, CELL = 557, 404, 19.95
ORIGIN = np.array([-279.3, -213.75]) - np.array([265, 341]) * CELL
# Middle, landscape and weight. A larger weight pushes the border outwards, in metres.
SEEDS = [
    ((-1580, -1450), RAINFOREST, 500), ((-2900, -2300), RAINFOREST, 300), ((-700, -900), RAINFOREST, 100), ((-350, -2300), RAINFOREST, -100),
    ((-3300, -4300), DRY, 300), ((-1900, -4700), DRY, 300), ((-700, -5300), DRY, 0), ((-3900, -5000), DRY, 0),
    ((460, -2830), RIDGE, 200), ((1300, -3600), RIDGE, 500), ((2150, -4010), RIDGE, 500), ((400, -4300), RIDGE, 200), ((1700, -5200), RIDGE, 0),
    ((900, -1300), FARM, 400), ((2000, -1500), FARM, 400), ((2700, -2300), FARM, -100), ((-4250, -3300), FARM, -100),
    ((3700, -2420), TOWN, 250), ((4320, -3070), TOWN, 350), ((3500, -4400), RAINFOREST, 300), ((2900, -5300), RAINFOREST, 100),
    ((-4300, -1500), DELTA, 100), ((2900, -900), DELTA, 100), ((-3600, -1000), DELTA, -100),
]


def noise(rng, size, amount):
    """Soft bumps of about the given size in metres."""
    n = gaussian_filter(rng.normal(size=(H, W)), size / CELL / 2.5)
    return n / n.std() * amount


def main():
    h = np.fromfile(sys.argv[1], "<f4").reshape(H, W)
    rng = np.random.default_rng(74)
    z, x = np.mgrid[0:H, 0:W]
    px = ORIGIN[0] + x * CELL + noise(rng, 900, 210) + noise(rng, 260, 50)
    pz = ORIGIN[1] + z * CELL + noise(rng, 900, 210) + noise(rng, 260, 50)
    best = np.full((H, W), 1e9)
    kind = np.zeros((H, W), np.uint8)
    for (sx, sz), k, weight in SEEDS:
        d = np.hypot(px - sx, pz - sz) - weight
        near = d < best
        best[near] = d[near]
        kind[near] = k
    land = h > .5
    # Lakes do not count: the jungle comes down to their banks.
    waters, _ = label(~land)
    sea = distance_transform_edt(waters != waters[0, 0]) * CELL
    # Palms grow on low ground near the sea. Mangroves keep the low ground of the deltas.
    low = (h < 20 + noise(rng, 300, 4)) & (sea < 250 + noise(rng, 400, 70))
    kind[low & (kind != DELTA) & (kind != TOWN)] = COAST
    kind[(kind == DELTA) & (h > 30)] = RAINFOREST
    # Pines on every high top.
    kind[(h > 190 + noise(rng, 500, 18)) & (kind != TOWN)] = RIDGE
    # The islands and the cape by the start, where flight code draws finer borders.
    near = (x >= 262) & (x <= 286) & (z >= 338) & (z <= 360)
    real = np.stack([ORIGIN[0] + x * CELL, ORIGIN[1] + z * CELL], -1)
    kind[near] = np.where(real[near][:, 0] > -30, COAST, np.where(real[near][:, 1] < -62, DELTA, FARM))
    kind.tofile(f"{sys.argv[2]}/regions.u8")
    soft = []
    for k in range(7):
        soft.append(gaussian_filter((kind == k).astype(float), .9))
    soft = np.stack(soft + [np.zeros((H, W))], -1)
    a = (np.clip(soft, 0, 1) * 255 + .5).astype(np.uint8)
    Image.fromarray(a[..., :4], "RGBA").save(f"{sys.argv[2]}/regions_a.png")
    Image.fromarray(a[..., 4:], "RGBA").save(f"{sys.argv[2]}/regions_b.png")
    share = [round(float(((kind == k) & land).sum() * CELL ** 2 / 1e6), 1) for k in range(7)]
    print("km2 of coast, delta, farm, dry, rainforest, ridge, town:", share)


main()
