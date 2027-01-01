# Side views of the four guns in white, one under another, for the button that changes guns.
# python tools/gear/rack.py gear
import json, struct, sys
import numpy as np
from PIL import Image, ImageDraw
W, H, BIG = 256, 96, 4


def sides(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + n])
    blob = raw[28 + n:]

    def read(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        kind = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(blob, kind, a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide)
    for node in doc["nodes"]:
        if "mesh" not in node or node["name"] in ("shell", "glass"): continue
        for part in doc["meshes"][node["mesh"]]["primitives"]:
            yield read(part["attributes"]["POSITION"])[read(part["indices"]).ravel()].reshape(-1, 3, 3)


out = Image.new("L", (W * BIG, H * BIG * 4))
pen = ImageDraw.Draw(out)
for row, name in enumerate(["rifle", "pistol", "shotgun", "longshot"]):
    tri = np.concatenate(list(sides(f"{sys.argv[1]}/{name}.glb")))
    p = tri[:, :, [2, 1]] * [1, -1]
    low, high = p.reshape(-1, 2).min(0), p.reshape(-1, 2).max(0)
    scale = min((W - 12) * BIG / (high[0] - low[0]), (H - 12) * BIG / (high[1] - low[1]))
    if name == "pistol": scale *= .82
    p = (p - (low + high) / 2) * scale + [W * BIG / 2, H * BIG * (row + .5)]
    for t in p: pen.polygon([tuple(v) for v in t], fill=255)
out = out.resize((W, H * 4), Image.LANCZOS)
white = Image.new("L", out.size, 255)
Image.merge("RGBA", (white, white, white, out)).save(f"{sys.argv[1]}/rack.png")
