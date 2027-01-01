"""Turns Poly Haven plant scans (CC0) into light models for a phone.

Needs Blender as a Python module (pip install bpy), NumPy, SciPy and Pillow.
  python nursery.py SCANS OUT species...
Each species becomes OUT/name.npz and OUT/name.png. grow.gd turns those into meshes and far pictures.

Leaves are grouped into clusters. A few clusters are drawn as pictures and every cluster becomes one
card that shows a picture. Each card keeps a rank, so a shader can fold cards away one by one with
distance while the others grow. That is why no swap between models is ever visible.
"""
import os
import sys
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

CELL = 256          # Pixels of one leaf picture.
SHEET = 1024        # The sheet of a species: leaf pictures on the left half, bark on the right.


def load(path, keep=None):
    """Triangles by material: corners, texture coordinates and the color image with its alpha."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    parts = {}
    for o in bpy.data.objects:
        if o.type != "MESH" or keep and not any(k in o.name for k in keep):
            continue
        m = o.data
        m.calc_loop_triangles()
        n = len(m.loop_triangles)
        co = np.empty(len(m.vertices) * 3, np.float32)
        m.vertices.foreach_get("co", co)
        mat = np.array(o.matrix_world)
        co = co.reshape(-1, 3) @ mat[:3, :3].T + mat[:3, 3]
        vi = np.empty(n * 3, np.int32)
        m.loop_triangles.foreach_get("vertices", vi)
        li = np.empty(n * 3, np.int32)
        m.loop_triangles.foreach_get("loops", li)
        uv = np.empty(len(m.loops) * 2, np.float32)
        m.uv_layers[0].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2)[li].reshape(-1, 3, 2)
        mi = np.empty(n, np.int32)
        m.loop_triangles.foreach_get("material_index", mi)
        # Blender is z up. Godot is y up with the front along minus z.
        tri = co[vi].reshape(-1, 3, 3)[:, :, [0, 2, 1]] * np.array([1, 1, -1])
        for i, s in enumerate(m.materials):
            pick = mi == i
            if pick.any():
                parts.setdefault(s.name, []).append((tri[pick], uv[pick]))
    out = {}
    for name, chunks in parts.items():
        node = bpy.data.materials[name].node_tree
        image = next(x.image for x in node.nodes if x.type == "TEX_IMAGE" and "diff" in x.image.name)
        w, h = image.size
        px = np.empty(w * h * 4, np.float32)
        image.pixels.foreach_get(px)
        px = px.reshape(h, w, 4)
        # Poly Haven ships the cut-out of the leaves as a separate picture.
        folder = os.path.join(os.path.dirname(path), "textures")
        for mask in sorted(os.listdir(folder)):
            kind = mask.rsplit("_alpha", 1)[0]
            if mask.endswith("_alpha.png") and (name.endswith(kind) or kind == "all"):
                a = np.asarray(Image.open(os.path.join(folder, mask)).convert("L").resize((w, h)), np.float32) / 255
                px[..., 3] = a[::-1]
        if not any(m.endswith("_alpha.png") for m in os.listdir(folder)) and name.startswith("periwinkle"):
            # This scan has no mask, only black around the leaves.
            px[..., 3] = np.clip(px[..., :3].sum(2) * 9 - .35, 0, 1)
        mask_of = px[..., 3].copy()
        if px[..., 3].min() < .5:
            # No dark rims around leaves: their color runs on into the clear part.
            px = spread(np.dstack([px[..., :3], np.where(px[..., 3] > .75, px[..., 3], 0)]))[..., :3]
            px = np.dstack([px, mask_of])
        out[name] = (np.concatenate([c[0] for c in chunks]), np.concatenate([c[1] for c in chunks]), px)
    return out


def area(tri):
    return .5 * np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1)


def sample(tri, uv, image, count, rng):
    """Random points spread evenly over the surface, with their color."""
    a = area(tri)
    i = rng.choice(len(tri), count, p=a / a.sum())
    r = np.sqrt(rng.random((count, 1)))
    s = rng.random((count, 1))
    w = np.concatenate([1 - r, r * (1 - s), r * s], 1)
    p = np.einsum("ij,ijk->ik", w, tri[i])
    t = np.einsum("ij,ijk->ik", w, uv[i])
    h, wd = image.shape[:2]
    c = image[(np.floor(t[:, 1] * h).astype(int)) % h, (np.floor(t[:, 0] * wd).astype(int)) % wd]
    return p, c


def clusters(p, k, rng, rounds=12):
    """k-means on points."""
    c = p[rng.choice(len(p), k, replace=False)]
    for _ in range(rounds):
        who = cKDTree(c).query(p, workers=-1)[1]
        n = np.bincount(who, minlength=k)
        for d in range(3):
            s = np.bincount(who, p[:, d], minlength=k)
            c[:, d] = np.where(n > 0, s / np.maximum(n, 1), c[:, d])
    return c, who


def picture(p, c, center, axes, half, size=CELL):
    """Looks at points along the third axis and keeps the nearest in each pixel."""
    over = 2
    n = size * over
    q = (p - center) @ axes.T
    x = ((q[:, 0] / half * .5 + .5) * n).astype(int)
    y = ((.5 - q[:, 1] / half * .5) * n).astype(int)
    ok = (x >= 0) & (x < n) & (y >= 0) & (y < n) & (c[:, 3] > .45)
    x, y, z, c = x[ok], y[ok], q[ok, 2], c[ok, :3]
    order = np.argsort(z)
    x, y, z, c = x[order], y[order], z[order], c[order]
    img = np.zeros((n, n, 4), np.float32)
    # Leaves deep inside the cluster lie in the shade of the others.
    depth = np.clip((z - z.min()) / max(1e-6, z.max() - z.min()), 0, 1) if len(z) else z
    img[y, x, :3] = c * (.62 + .38 * depth[:, None])
    img[y, x, 3] = 1
    # Fill pinholes between samples.
    for _ in range(2):
        hole = img[..., 3] == 0
        near = sum(np.roll(img, s, (0, 1)) for s in [(1, 0), (-1, 0), (0, 1), (0, -1)])
        fill = hole & (near[..., 3] >= 3)
        img[fill] = near[fill] / near[fill][:, 3:4]
    small = img.reshape(size, over, size, over, 4)
    a = small[..., 3].mean((1, 3))
    rgb = (small[..., :3] * small[..., 3:]).sum((1, 3)) / np.maximum(1e-6, small[..., 3].sum((1, 3)))[..., None]
    return np.dstack([rgb, a])


def spread(img):
    """Lets leaf color run out into the clear pixels, so edges never turn dark."""
    from scipy.ndimage import distance_transform_edt
    clear = img[..., 3] < .35
    if clear.all() or not clear.any():
        return img
    at = distance_transform_edt(clear, return_distances=False, return_indices=True)
    out = img.copy()
    out[..., :3] = img[at[0], at[1], :3]
    return out


def simplify(tri, uv, target):
    """Far fewer triangles of nearly the same shape. Each one borrows the texture of the closest old one."""
    import fast_simplification
    keys, inv = np.unique(np.round(tri.reshape(-1, 3), 5), axis=0, return_inverse=True)
    faces = inv.reshape(-1, 3)
    good = (faces[:, 0] != faces[:, 1]) & (faces[:, 1] != faces[:, 2]) & (faces[:, 0] != faces[:, 2])
    faces, uv, tri = faces[good], uv[good], tri[good]
    # Some scans hold every face twice, once for each side. Those would never simplify.
    _, first = np.unique(np.sort(faces, 1), axis=0, return_index=True)
    faces, uv, tri = faces[first], uv[first], tri[first]
    v, f = keys.astype(np.float32), faces.astype(np.int32)
    for hard in (5, 7, 9):
        if len(f) > target * 1.15:
            v, f = fast_simplification.simplify(v, f, target_count=int(target), agg=hard)
    new = v[f]
    fn = np.cross(new[:, 1] - new[:, 0], new[:, 2] - new[:, 0])
    # Face the same way as the old surface.
    tree = cKDTree(tri.mean(1))
    near = tree.query(new.mean(1))[1]
    old = np.cross(tri[near, 1] - tri[near, 0], tri[near, 2] - tri[near, 0])
    vn = np.zeros_like(v)
    for c in range(3):
        np.add.at(vn, f[:, c], fn)
    vn /= np.linalg.norm(vn, axis=1, keepdims=True) + 1e-12
    # Texture coordinates run on in a straight line from that old triangle.
    o, e1, e2 = tri[near, 0], tri[near, 1] - tri[near, 0], tri[near, 2] - tri[near, 0]
    d11, d12, d22 = (e1 * e1).sum(1), (e1 * e2).sum(1), (e2 * e2).sum(1)
    det = np.maximum(d11 * d22 - d12 * d12, 1e-16)
    q = new - o[:, None]
    q1, q2 = (q * e1[:, None]).sum(2), (q * e2[:, None]).sum(2)
    s = (d22[:, None] * q1 - d12[:, None] * q2) / det[:, None]
    t = (d11[:, None] * q2 - d12[:, None] * q1) / det[:, None]
    tex = uv[near, 0][:, None] + s[..., None] * (uv[near, 1] - uv[near, 0])[:, None] + t[..., None] * (uv[near, 2] - uv[near, 0])[:, None]
    flip = (fn * old).sum(1) < 0
    return new, np.clip(tex, -40, 40), vn[f], flip


def limbs(tri, joints, rng, least=0.):
    """Redraws branches as clean tapered tubes along their own middle lines."""
    from scipy.sparse.csgraph import minimum_spanning_tree, breadth_first_order
    from scipy.sparse import coo_matrix
    a = area(tri)
    i = rng.choice(len(tri), 90000, p=a / a.sum())
    p = tri[i].mean(1)
    c, who = clusters(p, joints, rng, 20)
    r = np.empty(joints)
    for j in range(joints):
        q = p[who == j] - c[j]
        if len(q) < 6:
            r[j] = .02
            continue
        axis = np.linalg.svd(q, full_matrices=False)[2][0]
        r[j] = np.median(np.linalg.norm(q - np.outer(q @ axis, axis), axis=1))
    d, n = cKDTree(c).query(c, k=9)
    usual = np.median(d[:, 1])
    row, col, w = np.repeat(np.arange(joints), 8), n[:, 1:].ravel(), d[:, 1:].ravel()
    ok = w < usual * 2.8
    g = minimum_spanning_tree(coo_matrix((w[ok], (row[ok], col[ok])), (joints, joints)))
    g = g + g.T
    tris, uvs, nms = [], [], []
    left = np.ones(joints, bool)
    while left.any():
        root = np.where(left)[0][np.argmax(r[left] - .02 * c[left][:, 1])]
        order, parent = breadth_first_order(g, root, False)
        left[order] = False
        if len(order) < 3:
            continue
        weight = r.copy() ** 2
        for j in order[::-1]:
            if parent[j] >= 0:
                weight[parent[j]] += weight[j]
        kids = {j: [] for j in order}
        for j in order[1:]:
            kids[parent[j]].append(j)
        # A branch never grows thicker towards its tip.
        for j in order[1:]:
            r[j] = min(r[j], r[parent[j]])
        starts = [(root, None)]
        while starts:
            j, before = starts.pop()
            path = [before, j] if before is not None else [j]
            while kids[j]:
                kids[j].sort(key=lambda k: weight[k])
                main = kids[j].pop()
                starts += [(k, j) for k in kids[j]]
                path.append(main)
                j = main
            if len(path) < 2 or r[path].max() < least:
                continue
            pts = c[path]
            for _ in range(3 if least else 0):
                if len(pts) > 2:
                    pts = np.vstack([pts[:1], pts[1:-1] * .5 + (pts[:-2] + pts[2:]) * .25, pts[-1:]])
            rad = r[path].copy()
            if before is not None:
                rad[0] = rad[1]
            rad[-1] *= .45
            sides = 7 if rad.max() > .16 else 5 if rad.max() > .07 else 4
            along = np.gradient(pts, axis=0)
            along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-9
            x = np.cross(along, [.31, .2, .93])
            x /= np.linalg.norm(x, axis=1, keepdims=True) + 1e-9
            y = np.cross(along, x)
            t = np.linspace(0, 2 * np.pi, sides + 1)
            ring = np.cos(t)[None, :, None] * x[:, None] + np.sin(t)[None, :, None] * y[:, None]
            v = pts[:, None] + ring * rad[:, None, None]
            far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
            uv = np.dstack([np.repeat((t / (2 * np.pi))[None], len(pts), 0) * max(1, round(rad.max() * 9)), np.repeat(far[:, None], sides + 1, 1) * .7])
            for k in range(len(pts) - 1):
                for m in range(sides):
                    for tri3 in ([(k, m), (k + 1, m), (k + 1, m + 1)], [(k, m), (k + 1, m + 1), (k, m + 1)]):
                        tris.append([v[q] for q in tri3])
                        uvs.append([uv[q] for q in tri3])
                        nms.append([ring[q] for q in tri3])
    return np.array(tris), np.array(uvs), np.array(nms)


def thick(tri, least, most=70):
    """Keeps the parts of the wood that are at least this wide. Twigs are in the leaf pictures."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    flat = np.round(tri.reshape(-1, 3), 4)
    _, inv = np.unique(flat, axis=0, return_inverse=True)
    f = inv.reshape(-1, 3)
    n = inv.max() + 1
    g = coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (n, n))
    _, lab = connected_components(g, False)
    part = lab[f[:, 0]]
    a = np.bincount(part, area(tri))
    lo = np.full((len(a), 3), np.inf)
    hi = np.full((len(a), 3), -np.inf)
    c = tri.mean(1)
    for d in range(3):
        np.minimum.at(lo[:, d], part, c[:, d])
        np.maximum.at(hi[:, d], part, c[:, d])
    length = np.linalg.norm(hi - lo, axis=1)
    wide = a / np.maximum(length, 1e-3) / np.pi
    # At most this many limbs: the simplifier cannot merge separate pieces.
    score = np.where(wide > least, wide * length, 0)
    rank = np.argsort(-score)[:most]
    good = np.zeros(len(a), bool)
    good[rank] = score[rank] > 0
    return good[part], wide, length


def frame(normal, up):
    """Right, up and towards the viewer for a card."""
    n = normal / np.linalg.norm(normal)
    u = up - n * (up @ n)
    if np.linalg.norm(u) < 1e-3:
        u = np.array([0, 1., 0]) - n * n[1] if abs(n[1]) < .9 else np.array([1., 0, 0]) - n * n[0]
    u /= np.linalg.norm(u)
    return np.stack([np.cross(u, n), u, n])


def crown(spec, folder, rng):
    """A plant from a scan: leaf cards, leaf pictures and simple wood."""
    parts = load(f"{folder}/{spec['scan']}/{spec['scan']}.gltf", spec.get("keep"))
    leafy = {k: v for k, v in parts.items() if any(k.endswith(x) for x in spec["leaf"])}
    woody = {k: v for k, v in parts.items() if k not in leafy}
    low = min(v[0][..., 1].min() for v in parts.values())
    high = max(v[0][..., 1].max() for v in parts.values())
    scale = spec["tall"] / (high - max(low, 0))
    trunk = np.concatenate([v[0][v[0][..., 1].max(1) < .25 / scale + max(low, 0)].reshape(-1, 3) for v in woody.values()])
    root = np.array([np.median(trunk[:, 0]), max(low, 0.), np.median(trunk[:, 2])])
    for group in (leafy, woody):
        for k, (tri, uv, im) in group.items():
            group[k] = (((tri - root) * scale).astype(np.float32), uv, im)
    # Clusters of leaves.
    sizes = {k: area(v[0]).sum() for k, v in leafy.items()}
    points = []
    for k, (tri, uv, im) in leafy.items():
        p, c = sample(tri, uv, im, int(500000 * sizes[k] / sum(sizes.values())), rng)
        points.append(p[c[:, 3] > .45])
    points = np.concatenate(points)
    centers, who = clusters(points, spec["cards"], rng)
    tree = cKDTree(centers)
    count = np.bincount(who, minlength=len(centers))
    # Soft outward direction and shade from the density of the crown around each cluster.
    thin = points[rng.choice(len(points), 40000)]
    reach = spec["tall"] * .17
    delta = centers[:, None, :] - thin[None, :8000, :]
    d2 = (delta ** 2).sum(2)
    g = np.exp(-d2 / (2 * reach ** 2))
    out_dir = (delta * g[..., None]).sum(1)
    out_dir /= np.linalg.norm(out_dir, axis=1, keepdims=True) + 1e-9
    above = np.clip(-(delta[..., 1]) / (np.sqrt(d2) + 1e-6), 0, 1)
    cover = (np.exp(-d2 / (2 * (reach * 1.3) ** 2)) * above).sum(1)
    shade = np.exp(-1.15 * cover / np.percentile(cover, 85))
    shade = .42 + .58 * (shade - shade.min()) / (shade.max() - shade.min())
    # One frame and size for each cluster.
    frames = np.empty((len(centers), 3, 3))
    half = np.empty(len(centers))
    for i in range(len(centers)):
        q = points[who == i] - centers[i]
        if len(q) < 8:
            q = rng.normal(0, .05, (8, 3))
        _, _, axes = np.linalg.svd(q - q.mean(0), full_matrices=False)
        n = axes[2] * (1 if axes[2] @ out_dir[i] >= 0 else -1)
        n = n + out_dir[i] * .35 + rng.normal(0, .12, 3)
        frames[i] = frame(n, out_dir[i] * .8 + np.array([0, .5, 0]))
        flat = np.abs(q @ frames[i][:2].T).max(1)
        half[i] = np.percentile(flat, 93)
    usual = np.median(half)
    half = np.clip(half, usual * .6, usual * 1.6) * spec.get('wide', 1.)
    # Thick wood stays a mesh. Thinner twigs go into the leaf pictures.
    bark = max(woody.items(), key=lambda kv: area(kv[1][0]).max() * len(kv[1][0]) ** .2)[1][2]
    keep, twigs = {}, {}
    for k, (tri, uv, im) in woody.items():
        ok, wide, length = thick(tri, spec["least"], spec.get("limbs", 70))
        keep[k] = (tri[ok], uv[ok])
        twigs[k] = (tri[~ok], uv[~ok], im)
    # The pictures: full clusters of ordinary size, each from a different part of the crown.
    fit = np.argsort(np.abs(half / usual - 1.) - .6 * np.clip(count / np.median(count) - 1, -1, .6))[:120]
    chosen = [fit[0]]
    while len(chosen) < 8:
        far = np.min([np.linalg.norm(centers[fit] - centers[c], axis=1) for c in chosen], 0)
        chosen.append(fit[far.argmax()])
    sheet = np.zeros((CELL * 2, CELL * 4, 4), np.float32)
    fill = []
    for j, i in enumerate(chosen):
        pts, cols = [], []
        for group, amount in ((leafy, 900000), (twigs, 250000)):
            for k, (tri, uv, im) in group.items():
                mid = tri.mean(1)
                near = np.linalg.norm(mid - centers[i], axis=1) < half[i] * 1.7
                if group is leafy:
                    near[near] = tree.query(mid[near])[1] == i
                elif near.any():
                    near[near] = tree.query(mid[near])[1] == i
                if near.sum() > 20:
                    p, c = sample(tri[near], uv[near], im, amount, rng)
                    if group is twigs:
                        c = c.copy()
                        c[:, 3] = 1
                    pts.append(p)
                    cols.append(c)
        img = picture(np.concatenate(pts), np.concatenate(cols), centers[i], frames[i], half[i] * 1.12)
        # A round fade keeps every picture clear at the edge of its square.
        y, x = np.mgrid[0:CELL, 0:CELL] / (CELL - 1) * 2 - 1
        img[..., 3] *= np.clip((1. - np.maximum(abs(x), abs(y))) * 14, 0, 1)
        fill.append(float((img[..., 3] > .5).mean()))
        r, c = j // 4, j % 4
        sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = spread(img)
    wt, wu, wn = [], [], []
    total = sum(area(v[0]).sum() for v in keep.values())
    for k, (tri, uv) in keep.items():
        if len(tri) < 10:
            continue
        if spec.get("joints") and not k.endswith("trunk"):
            a, b, n = limbs(tri, spec["joints"], rng)
        else:
            a, b, n, _ = simplify(tri, uv, max(60, int(spec["wood"] * (area(tri).sum() / total) ** .8)))
        wt.append(a)
        wu.append(b)
        wn.append(n)
    wood = [np.concatenate(x).astype(np.float32) if x else np.zeros((1, 3, 2 if i == 1 else 3), np.float32) for i, x in enumerate((wt, wu, wn))]
    # The order of folding away: the first cards are spread evenly over the crown and stay longest.
    order = [int(np.argmax(half * shade))]
    left = np.linalg.norm(centers - centers[order[0]], axis=1)
    for _ in range(len(centers) - 1):
        j = int(np.argmax(left * (.7 + .3 * rng.random(len(left)))))
        order.append(j)
        left = np.minimum(left, np.linalg.norm(centers - centers[j], axis=1))
    order = np.array(order)
    return dict(tall=spec["tall"], center=centers[order], frame=frames[order], half=half[order] * 1.12, cell=rng.integers(0, 8, len(centers)),
                shade=shade[order], out=out_dir[order], wood=wood[0], wood_uv=wood[1], wood_normal=wood[2],
                leaf=np.clip(sheet, 0, 1), bark=bark[::-1, :, :3], filled=float(np.mean(fill)), size=float(usual * 2))


def tube(points, radius, sides=8, turns=1, rise=.5):
    """A round stem along a line."""
    pts, rad = np.asarray(points, float), np.asarray(radius, float)
    along = np.gradient(pts, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-9
    x = np.cross(along, [.31, .2, .93])
    x /= np.linalg.norm(x, axis=1, keepdims=True) + 1e-9
    y = np.cross(along, x)
    t = np.linspace(0, 2 * np.pi, sides + 1)
    ring = np.cos(t)[None, :, None] * x[:, None] + np.sin(t)[None, :, None] * y[:, None]
    v = pts[:, None] + ring * rad[:, None, None]
    far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
    uv = np.dstack([np.repeat((t / (2 * np.pi))[None], len(pts), 0) * turns, np.repeat(far[:, None], sides + 1, 1) * rise])
    tri, tex, nm = [], [], []
    for k in range(len(pts) - 1):
        for m in range(sides):
            for three in ([(k, m), (k + 1, m), (k + 1, m + 1)], [(k, m), (k + 1, m + 1), (k, m + 1)]):
                tri.append([v[q] for q in three])
                tex.append([uv[q] for q in three])
                nm.append([ring[q] for q in three])
    return np.array(tri), np.array(tex), np.array(nm)


def strips(spec, folder, rng):
    """Ferns and broad leaves: every leaf of the scan becomes one bent strip with its own texture."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    parts = load(f"{folder}/{spec['scan']}/{spec['scan']}.gltf", spec.get("keep"))
    image = None
    leaves = []
    tris = [(tri, uv) for k, (tri, uv, im) in parts.items() if not spec.get("only") or spec["only"] in k]
    image = next(im for k, (tri, uv, im) in parts.items() if not spec.get("only") or spec["only"] in k)
    every = np.concatenate([t for t, _ in tris])
    root = np.array([every[..., 0].mean(), 0, every[..., 2].mean()])
    scale = spec["tall"] / every[..., 1].max()
    for tri, uv in tris:
        key = np.concatenate([np.round(tri.reshape(-1, 3), 4), np.round(uv.reshape(-1, 2), 4)], 1)
        _, inv = np.unique(key, axis=0, return_inverse=True)
        f = inv.reshape(-1, 3)
        g = coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (inv.max() + 1,) * 2)
        _, lab = connected_components(g, False)
        part = lab[f[:, 0]]
        for c in np.unique(part):
            pick = part == c
            leaves.append((((tri[pick] - root) * scale).reshape(-1, 3), uv[pick].reshape(-1, 2), area(tri[pick]).sum() * scale ** 2))
    leaves.sort(key=lambda x: -x[2])
    total = sum(x[2] for x in leaves)
    out, seen = [], 0
    for p, t, a in leaves[:spec["most"]]:
        seen += a
        mid = t.mean(0)
        axes = np.linalg.svd(t - mid, full_matrices=False)[2]
        q = (t - mid) @ axes.T
        # Roots first along the strip.
        if np.corrcoef(q[:, 0], np.linalg.norm(p * [1, .6, 1], axis=1))[0, 1] < 0:
            axes[0] *= -1
            q[:, 0] *= -1
        lo, hi = q.min(0), q.max(0)
        x = (q - lo) / (hi - lo + 1e-9)

        def basis(u, v):
            return np.stack([np.ones_like(u), u, u * u, u ** 3, v, v * v, u * v, u * v * v, u * u * v], 1)
        fit = np.linalg.lstsq(basis(x[:, 0], x[:, 1]) * 1., p, rcond=None)[0]
        n, w = spec["seg"], spec.get("across", 2)
        u, v = np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, w), indexing="ij")
        grid = basis(u.ravel(), v.ravel()) @ fit
        tex = (np.stack([u.ravel(), v.ravel()], 1) * (hi - lo) + lo) @ axes + mid
        out.append((grid.reshape(n + 1, w, 3), tex.reshape(n + 1, w, 2)))
    print(f"  {len(out)} of {len(leaves)} leaves hold {seen / total:.2f} of the area")
    order = np.argsort(rng.random(len(out)) - .5 * np.linspace(1, 0, len(out)))
    tri, tex, nm, center, rank, shade, sway = [], [], [], [], [], [], []
    for r, j in enumerate(order):
        grid, t = out[j]
        top = np.array([0, spec["tall"], 0])
        for k in range(grid.shape[0] - 1):
            for m in range(grid.shape[1] - 1):
                for three in ([(k, m), (k + 1, m), (k + 1, m + 1)], [(k, m), (k + 1, m + 1), (k, m + 1)]):
                    c = np.array([grid[q] for q in three])
                    tri.append(c)
                    tex.append([t[q] for q in three])
                    n = np.cross(c[1] - c[0], c[2] - c[0])
                    n /= np.linalg.norm(n) + 1e-9
                    n *= 1 if n[1] >= 0 else -1
                    up = c * [1, 0, 1]
                    nm.append([(lambda z: z / np.linalg.norm(z))(n * .8 + np.array([0, .55, 0]) + o / spec["tall"] * .35) for o in up])
                    center.append([grid[0].mean(0)] * 3)
                    rank.append([r / len(out)] * 3)
                    shade.append([.45 + .55 * min(1, max(0, q[1] / spec["tall"]) ** .6) for q in c])
                    sway.append([q[0] / (grid.shape[0] - 1) for q in three])
    return dict(tall=spec["tall"], image=image, tri=np.array(tri), uv=np.array(tex), normal=np.array(nm), center=np.array(center), rank=np.array(rank), shade=np.array(shade), sway=np.array(sway))


def feather(length, width, rng, pairs, droop, tint, ragged):
    """A palm leaf seen from above: a midrib with long thin leaflets."""
    over = 3
    h, w = width * over, length * over
    img = np.zeros((h, w, 4), np.float32)
    zy = h / 2
    for side in (-1, 1):
        for i in range(pairs):
            u = .07 + .9 * (i + rng.random() * .5) / pairs
            reach = (h * .49) * min(1, 2.9 * u ** .55) * (1 - .78 * max(0, (u - .62) / .38) ** 1.6) * rng.uniform(.9, 1.04)
            lean = .50 + .75 * u + rng.normal(0, .035)
            base = np.array([u * w, zy])
            way = np.array([np.sin(lean), side * np.cos(lean)])
            long = reach / max(.35, np.cos(lean))
            long = min(long, (w * .999 - base[0]) / max(.05, way[0]))
            steps = int(long * 1.3)
            thick = h * .0135 * rng.uniform(.8, 1.15)
            shade = rng.uniform(.82, 1.12)
            dry = rng.random() < .05
            for s in range(steps):
                t = s / steps
                c = base + way * long * t + np.array([droop * long * t * t, 0])
                half = thick * np.sin(np.pi * min(1, .16 + .84 * t) ** .8) ** .7 + .4
                across = np.array([-way[1], way[0]])
                for o in np.arange(-half, half + .5, .7):
                    x, y = (c + across * o).astype(int)
                    if 0 <= x < w and 0 <= y < h:
                        rib = abs(o) < half * .16
                        col = np.array(tint) * shade * (1.24 if rib else .9 + .22 * (o > 0)) * (.8 + .3 * t)
                        if dry or t > .9 + .1 * rng.random():
                            col = col * .4 + np.array([.42, .34, .17]) * .6
                        img[y, x, :3] = col
                        img[y, x, 3] = 0 if ragged and t > .55 and rng.random() < ragged else 1
    rib = np.abs(np.arange(h) - zy)[:, None] < (h * .016 * (1.15 - np.linspace(0, 1, w)))[None]
    img[rib] = [*(np.array(tint) * .6 + np.array([.30, .30, .13])), 1]
    small = img.reshape(width, over, length, over, 4)
    a = small[..., 3].mean((1, 3))
    rgb = (small[..., :3] * small[..., 3:]).sum((1, 3)) / np.maximum(1e-6, small[..., 3].sum((1, 3)))[..., None]
    return np.dstack([rgb, a])


def palm(spec, folder, rng):
    """A coconut or royal palm. No free scan of one exists, so this one is drawn and built here."""
    royal = spec["kind"] == "royal"
    tall = spec["tall"]
    sheet = np.zeros((512, 1024, 4), np.float32)
    green = [.150, .245, .075] if royal else [.190, .275, .080]
    sheet[:256] = spread(feather(1024, 256, rng, 74 if royal else 64, .10, green, 0))
    sheet[256:] = spread(feather(1024, 256, rng, 58 if royal else 50, .22, [c * f for c, f in zip(green, (1.35, 1.05, .9))], .0))
    # Bark with leaf rings.
    y, x = np.mgrid[0:512, 0:512] / 512
    noise = sum(np.sin(2 * np.pi * (x * a + y * b) + rng.random() * 6) * f for a, b, f in [(3, 5, .5), (11, 3, .35), (23, 9, .3), (41, 31, .25), (5, 37, .25)])
    rings = np.abs((y * (9 if royal else 15) + .012 * noise) % 1 - .5) * 2
    tone = .72 + .13 * noise * .5 - (.20 if royal else .34) * np.clip(rings - .78, 0, 1) / .22 + .05 * np.sin(x * 2 * np.pi * 46)
    bark = np.dstack([tone * c for c in ((.60, .585, .54) if royal else (.47, .41, .33))])
    wood = []
    lean = 0 if royal else spec.get("lean", 1.9)
    t = np.linspace(0, 1, 9)
    bend = np.stack([lean * (1 - (1 - t) ** 2.1) * .9, t * tall, lean * .28 * np.sin(t * 2.4)], 1)
    if royal:
        rad = .26 * np.array([1.45, 1.02, 1., 1.12, 1.22, 1.16, .98, .82, .70])
    else:
        rad = .165 * np.array([2.1, 1.25, 1.06, 1., .96, .92, .88, .86, .9])
    wood.append(tube(bend, rad, 9, 2, .32))
    top = bend[-1]
    way = bend[-1] - bend[-2]
    way /= np.linalg.norm(way)
    shaft = None
    if royal:
        shaft = tube([top, top + way * .7, top + way * 1.5, top + way * 2.1], [.2, .235, .17, .08], 8, 1, .4)
        top = top + way * 1.75
    fronds = []
    many = spec["fronds"]
    for i in range(many):
        rank = i / many
        yaw = i * 2.39996 + rng.normal(0, .12)
        # Young leaves stand up in the middle. Old ones hang.
        high = (1.28 - 1.62 * rank ** .85) if not royal else (1.15 - 1.38 * rank ** .9)
        high += rng.normal(0, .07)
        long = spec["leaf"] * (.72 + .33 * np.sin(np.pi * min(1, .25 + rank * .8))) * rng.uniform(.94, 1.06)
        sag = (1.05 if royal else 1.25) * (.7 + .5 * rank)
        out_v = np.array([np.cos(yaw), 0, np.sin(yaw)])
        side = np.array([-np.sin(yaw), 0, np.cos(yaw)])
        pts, p, ang = [], top + out_v * .07 - way * .22 * rank, high
        n = 6
        for k in range(n + 1):
            pts.append(p.copy())
            d = out_v * np.cos(ang) + np.array([0, np.sin(ang), 0])
            p = p + d * long / n
            ang -= sag * (.5 + k / n) / n * 1.6
        fronds.append((np.array(pts), side, out_v, long, rank, rng.integers(0, 2) if rank > .55 else 0, rng.uniform(-.35, .35)))
    return dict(tall=tall, kind="palm", wood=wood, shaft=shaft, fronds=fronds, top=top, leaf=sheet, bark=np.clip(bark, 0, 1), width=spec["width"])


def pine(spec, folder, rng):
    """A tall Caribbean pine: bare trunk, short whorls of branches and round tufts of needles from a scan."""
    small = crown(dict(scan="pine_sapling_small", leaf=["twig"], keep=["_a"], tall=1.3, cards=70, wood=200, least=.008, limbs=10), folder, rng)
    tall = spec["tall"]
    t = np.linspace(0, 1, 8)
    line = np.stack([.35 * np.sin(t * 2.2), t * tall * .96, .22 * np.sin(t * 3.1)], 1)
    wood = [tube(line, .24 * (1.25 - 1.12 * t ** .9), 8, 2, .45)]
    center, frames, half, out, shade = [], [], [], [], []
    level = .36
    while level < .97:
        at = np.array([np.interp(level, t, line[:, k]) for k in range(3)])
        k = (level - .36) / .61
        reach = spec["reach"] * (1.06 - k) ** .62 * (.55 + .45 * min(1, k * 5 + .35))
        for j in range(rng.integers(4, 6)):
            yaw = rng.random() * 2 * np.pi
            long = reach * rng.uniform(.7, 1.1)
            way = np.array([np.cos(yaw), rng.uniform(.05, .42) + .35 * k, np.sin(yaw)])
            way /= np.linalg.norm(way)
            tip = at + way * long + np.array([0, .12 * long, 0])
            mid = at + way * long * .55
            wood.append(tube([at, mid, tip], [.055 * (1.25 - k), .035 * (1.2 - k), .012], 4, 1, .6))
            tufts = max(2, int(long * 2.2))
            for m in range(tufts):
                f = .42 + .6 * (m + rng.random() * .6) / tufts
                c = (at + (tip - at) * f) + rng.normal(0, .24, 3) * (1.3 - f * .5)
                o = (c - at * np.array([1, 1, 1])) * np.array([1, .6, 1]) + np.array([0, .55, 0])
                o /= np.linalg.norm(o)
                n = o * .5 + rng.normal(0, .6, 3) + np.array([0, .35, 0])
                center.append(c)
                frames.append(frame(n, way * .7 + np.array([0, .8, 0])))
                half.append(rng.uniform(.60, .92))
                out.append(o)
                shade.append(.55 + .45 * min(1, f) * (.75 + .25 * k))
        level += rng.uniform(.030, .052)
    for m in range(5):
        center.append(line[-1] + np.array([0, .15 * m - .2, 0]))
        frames.append(frame(rng.normal(0, 1, 3) * [1, .2, 1], np.array([0, 1., 0])))
        half.append(.6)
        out.append(np.array([0, 1., 0]))
        shade.append(1.)
    n = len(center)
    order = rng.permutation(n)
    w = [np.concatenate([x[i] for x in wood]) for i in range(3)]
    small.update(tall=tall, center=np.array(center)[order], frame=np.array(frames)[order], half=np.array(half)[order], cell=rng.integers(0, 8, n), shade=np.array(shade)[order], out=np.array(out)[order], wood=w[0], wood_uv=w[1], wood_normal=w[2])
    return small


def tuft(spec, folder, rng):
    """Grass for the middle distance: crossed cards with clumps of scanned grass."""
    clumps = []
    for kind in spec["kinds"]:
        tri, uv, image = next(iter(load(f"{folder}/{spec['scan']}/{spec['scan']}.gltf", [kind]).values()))
        foot = np.array([tri[..., 0].mean(), 0, tri[..., 2].mean()])
        p, col = sample(tri - foot, uv, image, 420000, rng)
        clumps.append((p, col))
    sheet = np.zeros((CELL * 2, CELL * 4, 4), np.float32)
    for j in range(8):
        # Many clumps side by side, longest in the middle of the picture.
        pts, cols = [], []
        for i in range(26):
            p, col = clumps[rng.integers(0, 3) if i < 17 else rng.integers(3, len(clumps))]
            x = np.clip(rng.normal(0, .33), -.66, .66)
            yaw = rng.random() * 2 * np.pi
            c, n = np.cos(yaw), np.sin(yaw)
            q = np.stack([p[:, 0] * c - p[:, 2] * n, p[:, 1], p[:, 0] * n + p[:, 2] * c], 1)
            grow = rng.uniform(1.5, 2.3) * (1.15 - .75 * abs(x)) * spec["size"]
            q = q * [grow, grow * rng.uniform(1.9, 2.7), grow] + [x, 0, rng.uniform(-.2, .2)]
            # Dark at the foot, pale at the tips.
            tone = np.clip(.42 + .95 * q[:, 1:2] / .8, 0, 1.25) * rng.uniform(.85, 1.15)
            pts.append(q)
            cols.append(np.c_[col[:, :3] * tone, col[:, 3]])
        img = picture(np.concatenate(pts), np.concatenate(cols), np.array([0, .93, 0]), np.eye(3), 1.)
        # Pale and nearly gray: the game dyes it green, gold or red for each region.
        gray = img[..., :3] @ [.3, .6, .1]
        solid = img[..., 3] > .5
        gray = (gray / gray[solid].mean()) ** .6 * .46
        img[..., :3] = (gray[..., None] * .8 + img[..., :3] / img[solid][:, :3].mean(0) * .46 * .2).clip(0, 1)
        r, k = j // 4, j % 4
        sheet[r * CELL:(r + 1) * CELL, k * CELL:(k + 1) * CELL] = spread(img)
    tall = spec["tall"]
    tri, tex, nm, center, rank, shade, sway = [], [], [], [], [], [], []
    for i in range(3):
        a = i * np.pi / 3 + .2
        way = np.array([np.cos(a), 0, np.sin(a)])
        lean = np.array([-np.sin(a), 0, np.cos(a)]) * .16 * (1 if i % 2 else -1)
        cell = rng.integers(0, 8)
        half = tall * .5 * 1.25
        quad = np.array([-way * half + [0, tall, 0] + lean * tall, way * half + [0, tall, 0] + lean * tall, way * half + [0, -.04, 0], -way * half + [0, -.04, 0]])
        t = np.array([[0, 0], [1, 0], [1, 1], [0, 1]]) * [.984, .97] + [.008, .008]
        t = np.stack([(t[:, 0] + cell % 4) * .25, 1 - (t[:, 1] + cell // 4) * .5], 1)
        for three in ([0, 1, 2], [0, 2, 3]):
            tri.append(quad[three])
            tex.append(t[three])
            nm.append([np.array([0, 1, 0]) * .9 + quad[k] * [1, 0, 1] * .35 for k in three])
            center.append([[0, 0, 0]] * 3)
            rank.append([0] * 3)
            shade.append([1. if k < 2 else .42 for k in three])
            sway.append([.9 if k < 2 else 0. for k in three])
    return dict(tall=tall, image=sheet[::-1], tri=np.array(tri), uv=np.array(tex), normal=np.array(nm), center=np.array(center, float), rank=np.array(rank, float), shade=np.array(shade), sway=np.array(sway), sheet=True)


PLANTS = {
    # Trees from scans.
    "gnarled": dict(scan="island_tree_01", leaf=["leaves"], tall=9., cards=460, wood=900, least=.02, wide=1.34),
    "leaning": dict(scan="island_tree_02", leaf=["leaves"], tall=7.5, cards=430, wood=800, least=.02, wide=1.36),
    "savanna": dict(scan="tree_small_02", leaf=["leaves"], tall=9., cards=440, wood=700, least=.02, wide=1.3),
    "jacaranda": dict(scan="jacaranda_tree", leaf=["leaves"], tall=14., cards=760, wood=900, least=.07, joints=130, wide=1.22),
    # Built here, with leaves from scans.
    "coconut": dict(make=palm, kind="coconut", tall=10.5, fronds=25, leaf=4.5, width=1.5),
    "royal": dict(make=palm, kind="royal", tall=14.5, fronds=17, leaf=4.2, width=1.55),
    "pine": dict(make=pine, tall=17., reach=3.4),
    # Bushes.
    "laurel": dict(scan="searsia_lucida", keep=["_a_"], leaf=["leaves"], tall=2.2, cards=110, wood=90, least=.006, limbs=14, wide=1.15),
    "thicket": dict(scan="searsia_burchellii", leaf=["leaves"], tall=2.9, cards=170, wood=60, least=.02, limbs=12, wide=1.15),
    # Leaf by leaf.
    "pachira": dict(make=strips, scan="pachira_aquatica_01", keep=["leaves_d"], tall=2.6, most=90, seg=2),
    "fern": dict(make=strips, scan="fern_02", keep=["fern_02_b"], tall=.95, most=26, seg=4),
    "calathea": dict(make=strips, scan="calathea_orbifolia_01", keep=["01_a"], tall=.85, most=60, seg=3, across=3),
    "anthurium": dict(make=strips, scan="anthurium_botany_01", keep=["01_b"], tall=.9, most=90, seg=4, across=2),
    "periwinkle": dict(make=strips, scan="periwinkle_plant", keep=["01_LOD0", "02_LOD0"], tall=.55, most=150, seg=1),
    "rooibos": dict(scan="wild_rooibos_bush", keep=["bush_a"], leaf=["leaves", "bush"], tall=.9, cards=46, wood=30, least=.004, limbs=8, wide=1.2),
    "tuft": dict(make=tuft, scan="grass_medium_01", kinds=["large_a", "large_b", "large_c", "mid_a", "tall_a", "tall_b"], size=1.15, tall=1.),
    "scrub": dict(make=strips, scan="shrub_02", keep=["02_c"], tall=1.7, most=150, seg=2),
}
# Boulders: shape only. The game gives them the rock of the ground they stand on.
ROCKS = {
    "slab": ("namaqualand_boulder_02", None, 3.2), "block": ("namaqualand_boulder_04", None, 3.0), "dome": ("namaqualand_boulder_03", None, 3.4),
    "shelf": ("rock_moss_set_01", ["rock05"], 2.8), "lump": ("rock_moss_set_01", ["rock06"], 2.8),
}


def rock(name, folder, out):
    scan, keep, wide = ROCKS[name]
    tri, uv, _ = next(iter(load(f"{folder}/{scan}/{scan}.gltf", keep).values()))
    lo, hi = tri.min((0, 1)), tri.max((0, 1))
    tri = (tri - [(lo[0] + hi[0]) / 2, lo[1] * .5, (lo[2] + hi[2]) / 2]) * wide / max(hi[0] - lo[0], hi[2] - lo[2])
    sizes = []
    for tier, target in enumerate([700, 260, 90]):
        t, _, n, flip = simplify(tri, uv, target)
        t[flip], n[flip] = t[flip][:, ::-1], -n[flip][:, ::-1]
        h = np.clip(t[..., 1] / t[..., 1].max(), 0, 1)
        color = np.stack([.45 + .55 * h ** .7, h * 0, h * 0, h * 0], -1)
        rows = np.concatenate([t, n, t[..., :2] * 0, color, np.concatenate([t, np.full(t.shape[:2] + (1,), -1.)], -1)], -1)
        rows.astype(np.float32).tofile(f"{out}/{name}_{tier}.f32")
        sizes.append(len(t))
    print(f"{name}: triangles {sizes}, {tri[..., 1].max():.1f} m tall", flush=True)


# A plant may borrow the shape of another: new height, leaves and bark.
BORROW = {"kapok": ("jacaranda", "savanna", 23.)}


def spread_plant(d, share, wood_share, rng):
    """One list of corners: position, normal, texture, color and the point each leaf folds into."""
    rows = []

    def put(tri, normal, uv, color, custom):
        rows.append(np.concatenate([tri.reshape(-1, 3), normal.reshape(-1, 3), uv.reshape(-1, 2), color.reshape(-1, 4), custom.reshape(-1, 4)], 1))
    tall = d["tall"]

    def timber(t, u, n, shade=1.):
        h = np.clip(t[..., 1] / tall, 0, 1)
        color = np.stack([np.full(h.shape, shade), h ** 1.6 * .55, np.zeros(h.shape), np.zeros(h.shape)], -1)
        put(t, n, u, color, np.concatenate([t, np.full(t.shape[:2] + (1,), -1.)], -1))
    if d.get("kind") == "palm":
        for t, u, n in d["wood"]:
            timber(t, u, n)
        if d["shaft"] is not None:
            t, u, n = d["shaft"]
            h = np.full(t.shape[:2], .55)
            # The green crown shaft takes its color from the midrib of the leaf picture.
            put(t, n, np.stack([np.full(h.shape, .12), np.full(h.shape, .125)], -1), np.stack([np.full(h.shape, .9), h, h, np.ones(h.shape)], -1), np.concatenate([t, np.full(t.shape[:2] + (1,), -1.)], -1))
        n = 6 if share > .6 else 4 if share > .3 else 3
        for pts, side, out_v, long, rank, kind, roll in d["fronds"]:
            at = np.linspace(0, len(pts) - 1, n + 1)
            p = np.stack([np.interp(at, np.arange(len(pts)), pts[:, k]) for k in range(3)], 1)
            way = np.gradient(p, axis=0)
            way /= np.linalg.norm(way, axis=1, keepdims=True)
            up = np.cross(side, way)
            up *= np.sign(up[:, 1:2] + 1e-6) if False else 1
            up = np.where((up @ np.array([0, 1, 0]))[:, None] < 0, -up, up)
            f = at / (len(pts) - 1)
            for s in (-1, 1):
                # Leaflets hang on both sides of the rib, more so on old leaves.
                hang = .28 + .75 * rank
                edge = side * s * np.cos(hang) - up * np.sin(hang)
                edge = edge / np.linalg.norm(edge, axis=1, keepdims=True)
                wide = d["width"] * .5
                outer = p + edge * wide
                nn = up * np.cos(hang) + side * s * np.sin(hang) * .8 + np.array([0, .25, 0])
                nn /= np.linalg.norm(nn, axis=1, keepdims=True)
                v0 = .25 + .5 * kind
                for k in range(n):
                    for three in ([(k, 0), (k + 1, 0), (k + 1, 1)], [(k, 0), (k + 1, 1), (k, 1)]):
                        t = np.array([(p if q[1] == 0 else outer)[q[0]] for q in three])
                        u = np.array([[f[q[0]], v0 + s * q[1] * .247] for q in three])
                        light = .55 + .45 * (1 - rank) ** .5
                        col = np.array([[light * (.72 + .28 * f[q[0]]), .6 + .4 * f[q[0]], rng.random() * 0 + rank, 1] for q in three])
                        put(t[None], np.array([nn[q[0]] for q in three])[None], u[None], col[None], np.array([[*d["top"], 0.]] * 3)[None])
        return np.concatenate(rows).astype(np.float32)
    if "tri" in d:
        keep = d["rank"][:, 0] < share
        t = d["tri"][keep]
        color = np.stack([d["shade"][keep], d["sway"][keep], d["rank"][keep] * 7.3 % 1, np.ones(t.shape[:2])], -1)
        uv = d["uv"][keep].copy()
        uv[..., 1] = 1 - uv[..., 1]
        put(t, d["normal"][keep], uv, color, np.concatenate([d["center"][keep], d["rank"][keep][..., None]], -1))
        return np.concatenate(rows).astype(np.float32)
    t, u, n = d["wood"], d["wood_uv"], d["wood_normal"]
    if wood_share < 1:
        if wood_share < .3 and tall > 4:
            # Far away only the trunk and the main limbs remain, as a few round stems.
            t, u, n = limbs(t, 26, np.random.default_rng(4), least=.045)
        elif len(t) > 400:
            t, u, n, _ = simplify(t, u, len(t) * wood_share)
    # Shade the wood with the crown around it.
    near = cKDTree(d["center"]).query(t.mean(1))[1]
    dark = d["shade"][near] * np.where(t.mean(1)[:, 1] < d["center"][:, 1].min(), 1.15, .9)
    h = np.clip(t[..., 1] / tall, 0, 1)
    color = np.stack([np.repeat(np.clip(dark, 0, 1)[:, None], 3, 1), h ** 1.6 * .55, np.zeros(h.shape), np.zeros(h.shape)], -1)
    put(t, n, u, color, np.concatenate([t, np.full(t.shape[:2] + (1,), -1.)], -1))
    m = int(np.ceil(len(d["center"]) * share))
    c, fr, half, cell = d["center"][:m], d["frame"][:m], d["half"][:m], d["cell"][:m]
    corner = np.array([[-1, 1], [1, 1], [1, -1], [-1, -1]], float)
    quad = c[:, None] + (corner[None, :, :1] * fr[:, None, 0] + corner[None, :, 1:] * fr[:, None, 1]) * half[:, None, None]
    flip = np.random.default_rng(5).integers(0, 2, m)
    cu = corner[:, 0] * .5 + .5
    u = np.abs(flip[:, None] - cu[None]) * .992 + .004
    v = np.repeat((.5 - corner[:, 1] * .5)[None], m, 0) * .992 + .004
    uv = np.stack([(u + (cell % 4)[:, None]) * .25, (v + (cell // 4)[:, None]) * .5], -1)
    spoke = quad - c[:, None]
    spoke /= np.linalg.norm(spoke, axis=2, keepdims=True) + 1e-9
    nn = d["out"][:m, None] * .85 + fr[:, None, 2] * .30 + spoke * .42
    nn /= np.linalg.norm(nn, axis=2, keepdims=True)
    h = np.clip(quad[..., 1] / tall, 0, 1)
    lump = np.repeat(((np.arange(m) * .618) % 1)[:, None], 4, 1)
    color = np.stack([np.repeat(d["shade"][:m, None], 4, 1), h ** 1.3 * .6 + .4 * np.repeat((half / half.max())[:, None], 4, 1) * h, lump, np.ones(h.shape)], -1)
    custom = np.concatenate([np.repeat(c[:, None], 4, 1), np.repeat((np.arange(m) / len(d["center"]))[:, None, None], 4, 1)], -1)
    for pick in ([0, 1, 2], [0, 2, 3]):
        put(quad[:, pick], nn[:, pick], uv[:, pick], color[:, pick], custom[:, pick])
    return np.concatenate(rows).astype(np.float32)


def save(name, d, out, rng):
    os.makedirs(out, exist_ok=True)

    def picture_file(a, path, size=None):
        im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
        (im.resize(size, Image.LANCZOS) if size else im).save(path)
    if "tri" in d:
        im = d["image"][::-1]
        picture_file(im if d.get("sheet") else spread(im), f"{out}/{name}_leaf.png", None if d.get("sheet") else (512, 512))
    else:
        picture_file(d["leaf"], f"{out}/{name}_leaf.png")
        picture_file(d["bark"], f"{out}/{name}_bark.png", (512, 512))
    small = d["tall"] < 4
    sizes = []
    for tier, (share, wood) in enumerate([(1., 1.), (.55, .4), (.28, .14)] if not small else [(1., 1.), (.55, .5), (.28, .2)]):
        rows = spread_plant(d, share, wood, np.random.default_rng(3))
        rows.tofile(f"{out}/{name}_{tier}.f32")
        sizes.append(len(rows) // 3)
    print(f"{name}: triangles {sizes}", flush=True)


if __name__ == "__main__":
    for one in sys.argv[3:] or [*PLANTS, *BORROW, *ROCKS]:
        if one in ROCKS:
            rock(one, sys.argv[1], sys.argv[2])
            continue
        rng = np.random.default_rng(sum(map(ord, one)))
        if one in BORROW:
            body, dress, tall = BORROW[one]
            d = crown(PLANTS[body], sys.argv[1], np.random.default_rng(7))
            # Stretch the bare trunk, not the crown, and widen a little.
            k = 1.28
            bare = 3.2
            lift = tall - d["tall"] * k

            def move(p):
                q = p * k
                q[..., 1] += lift * np.clip(p[..., 1] / bare, 0, 1)
                return q
            d["center"], d["wood"] = move(d["center"]), move(d["wood"].astype(float))
            d["half"] = d["half"] * k
            d["tall"] = tall
            other = crown(PLANTS[dress], sys.argv[1], np.random.default_rng(8))
            d["leaf"], d["bark"] = other["leaf"], other["bark"]
        else:
            spec = PLANTS[one]
            d = spec.get("make", crown)(spec, sys.argv[1], rng)
        save(one, d, sys.argv[2], rng)
