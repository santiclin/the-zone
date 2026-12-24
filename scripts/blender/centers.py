"""Центры габаритов объектов GLB в осях Roblox: по ним восстанавливается начало координат после импорта.
python scripts/blender/centers.py art/out/veg_pine.glb ..."""
import json, struct, sys
for path in sys.argv[1:]:
    with open(path, "rb") as f:
        f.read(12); n, _ = struct.unpack("<II", f.read(8)); d = json.loads(f.read(n))
    for node in d["nodes"]:
        if "mesh" not in node: continue
        lo, hi = [1e9] * 3, [-1e9] * 3
        for p in d["meshes"][node["mesh"]]["primitives"]:
            a = d["accessors"][p["attributes"]["POSITION"]]
            lo = [min(x, y) for x, y in zip(lo, a["min"])]; hi = [max(x, y) for x, y in zip(hi, a["max"])]
        t = node.get("translation", [0, 0, 0])
        c = [(x + y) / 2 + z for x, y, z in zip(lo, hi, t)]
        print('["%s"]=Vector3.new(%.4f,%.4f,%.4f),' % (node["name"], *c))
