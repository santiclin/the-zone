"""Где две поверхности лежат в одной плоскости и мерцают друг сквозь друга.
blender -b --factory-startup --python scripts/blender/coplanar.py -- art/out/town_works.glb [предмет..] -> art/out/coplanar.txt
Строка: предмет, материалы, площадь, где (в осях Blender)."""
import sys, os
import bpy
from mathutils import Vector
args = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.abspath(args[0]))
only = args[1:]; items = {}
for o in bpy.data.objects:
    if o.type != "MESH" or "__" not in o.name: continue
    name, mat = o.name.split("__")[:2]
    if only and name not in only: continue
    M = o.matrix_world; me = o.data; me.calc_loop_triangles()
    for t in me.loop_triangles:
        p = [M @ me.vertices[i].co for i in t.vertices]; n = (p[1] - p[0]).cross(p[2] - p[0])
        if n.length > .02: items.setdefault(name, []).append((mat, p, n.normalized()))
def clip(poly, a, b, n):   # отрезать всё справа от ребра a-b
    s = n.cross(b - a); out = []
    for i, q in enumerate(poly):
        r = poly[(i + 1) % len(poly)]; dq, dr = (q - a).dot(s), (r - a).dot(s)
        if dq >= 0: out.append(q)
        if (dq > 0) != (dr > 0) and abs(dq - dr) > 1e-9: out.append(q.lerp(r, dq / (dq - dr)))
    return out
def area(poly): return sum(((poly[i] - poly[0]).cross(poly[i + 1] - poly[0]) for i in range(1, len(poly) - 1)), Vector()).length / 2 if len(poly) > 2 else 0
rows = []
for name, T in items.items():
    G = {}
    for t in T:
        d = t[2].dot(t[1][0]); key = tuple(round(v * 50) for v in t[2])
        for q in (0, 1): G.setdefault((key, int(d // .02) + q), []).append((t, d))
    seen, hits = set(), {}
    for L in G.values():
        L.sort(key=lambda x: min(p.x for p in x[0][1]))
        for i, (A, da) in enumerate(L):
            ax = max(p.x for p in A[1])
            for B, db in L[i + 1:]:
                if min(p.x for p in B[1]) > ax + .001: break
                if abs(da - db) > .012 or (id(A), id(B)) in seen: continue
                seen.add((id(A), id(B)))
                if A[2].dot(B[2]) < .9995 or max(p.y for p in A[1]) < min(p.y for p in B[1]) or max(p.y for p in B[1]) < min(p.y for p in A[1]) or max(p.z for p in A[1]) < min(p.z for p in B[1]) - .01 or max(p.z for p in B[1]) < min(p.z for p in A[1]) - .01: continue
                poly = B[1]
                for j in range(3):
                    if len(poly) > 2: poly = clip(poly, A[1][j], A[1][(j + 1) % 3], A[2])
                s = area(poly)
                if s > .05:
                    c = sum(poly, Vector()) / len(poly); k = (*sorted((A[0], B[0])), tuple(round(v) for v in A[2]), round(A[2].dot(A[1][0]), 1)); h = hits.setdefault(k, [0, 0, c]); h[0] += s; h[1] += 1
    for k, h in hits.items(): rows.append((h[0], f"{name:14} {k[0]:14} {k[1]:14} {h[0]:8.1f} кв. {h[1]:4} шт. нормаль {k[2]} d {k[3]:7.1f} около {h[2].x:.1f} {h[2].y:.1f} {h[2].z:.1f}"))
rows.sort(reverse=True)
with open(os.path.join(os.path.dirname(os.path.abspath(args[0])), "coplanar.txt"), "w", encoding="utf-8") as f: f.write("\n".join(r[1] for r in rows) + "\n")
print("COPLANAR", len(rows), sum(r[0] for r in rows))
