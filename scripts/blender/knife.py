"""Полевой нож: штык с пилой на обухе, стальное навершие с дужкой под ремешок, гарда с кольцом.
Начало координат в рукояти: гарда на +Y, навершие на -Y, лезвие вниз (-Z). Единица = 1 stud.

Запуск: blender -b --factory-startup --python scripts/blender/knife.py
-> art/out/knife.glb, knife_centers.txt, knife_mesh.json (сетка для solve_grips.py)"""
import sys, os, json
sys.path.insert(0, os.path.dirname(__file__))
from gunlib import *

BLADE = shader("blade", (.34, .345, .35), .30, 1, .5, (.62, .62, .60), .5)
EDGE = shader("edge", (.60, .60, .59), .2, 1, .3, (.7, .7, .68), .3)
GRIP = shader("grip", (.040, .026, .019), .58, 0, .5, (.13, .085, .06), 2.2)
ALLOY = shader("alloy", (.25, .25, .245), .34, 1, .8, (.55, .54, .52), .7)


def loft(sections, mat, bevel=0.0, n=6):
    """sections: (y, ширина, высота, скругление, сдвиг по z)."""
    bm = bmesh.new()
    rings = [[bm.verts.new((x, y, z + dz)) for x, z in outline(w, h, min(r, w / 2 - 1e-4, h / 2 - 1e-4), n)] for y, w, h, r, dz in sections]
    for A, B in zip(rings, rings[1:]):
        for k in range(len(A)): bm.faces.new((A[k], A[(k + 1) % len(A)], B[(k + 1) % len(A)], B[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1])
    return put(bm, mat, bevel)


def bent(path, r, mat, n=10):
    """Пруток по точкам path."""
    bm = bmesh.new(); rings = []; u = None
    for i, p in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        d = (Vector(b) - Vector(a)).normalized(); u = u or d.orthogonal(); u = (u - d * u.dot(d)).normalized(); w = d.cross(u)   # рамка переносится вдоль пути и не скачет
        rings.append([bm.verts.new(Vector(p) + (u * math.cos(t) + w * math.sin(t)) * r) for t in (2 * math.pi * k / n for k in range(n))])
    for A, B in zip(rings, rings[1:]):
        for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1])
    return put(bm, mat)


begin("Knife")
# ---------------------------------------------------------------- клинок
Y0, Y1, TIP = .115, .60, .80                 # пята, начало скоса обуха, остриё
SAW = (.27, .53)
def spine(y):
    if y <= Y1: return .058
    q = (y - Y1) / (TIP - Y1); return .058 - .082 * (q ** .8)            # щучий скос обуха
def edge(y):
    if y <= .60: return -.066
    q = (y - .60) / (TIP - .60); return -.066 + .042 * q ** 2.2
ys = sorted(set([Y0 + (TIP - Y0) * i / 60 for i in range(61)]))
half = .0165
bm = bmesh.new(); rows = []
for y in ys:
    s, e = spine(y), edge(y); q = max(0, (y - Y1) / (TIP - Y1)); t = half * (1 - .75 * q); tall = s - e
    g = 0 if y < .16 or y > .60 else min(1, (y - .16) / .03, (.60 - y) / .05)
    b = e + tall * (.34 if y > .15 else .34)                              # начало спуска
    side = [(t * (.92 if q == 0 else .55), s), (t, s - tall * .10), (t, s - tall * .20), (t - .0065 * g, s - tall * .25), (t - .0065 * g, s - tall * .42), (t, s - tall * .47), (t, b), (.0012, e)]
    ring = [(x, z) for x, z in side] + [(-x, z) for x, z in reversed(side)]
    rows.append([bm.verts.new((x, y, z)) for x, z in ring])
for A, B in zip(rows, rows[1:]):
    n = len(A)
    for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
bm.faces.new(rows[0]); bm.faces.new(rows[-1])
blade = put(bm, BLADE)
blade.data.materials.append(EDGE)
for f in blade.data.polygons:                                            # заточка светлее
    if max(abs(blade.data.vertices[i].co.x) for i in f.vertices) > .001 and min(abs(blade.data.vertices[i].co.x) for i in f.vertices) < .002: f.material_index = 1
teeth = []
k = 0; y = SAW[0]
while y < SAW[1]:                                                        # пила: косые пропилы через обух
    teeth.append(box((0, y, .061), (.08, .013, .022), ALLOY, 0, ("X", .62))); y += .0235
cut(blade, teeth)
box((0, Y0 + .012, -.004), (.044, .05, .116), ALLOY, .006)                # пятка
# ---------------------------------------------------------------- гарда: пластина с крюком снизу и кольцом сверху
extrude(outline(.082, .186, .036), .078, .104, ALLOY, (0, -.006), bevel=.006)
hook = [(0, .091, -.092), (0, .096, -.108), (0, .108, -.124), (0, .127, -.135), (0, .142, -.136)]
bent(hook, .0125, ALLOY)
bent([(math.cos(a) * .036, .091, .118 + math.sin(a) * .036) for a in (2 * math.pi * i / 28 for i in range(29))], .0105, ALLOY)
# ---------------------------------------------------------------- рукоять: бакелит с кольцевыми желобками
S = [(.080, .080, .112, .036, 0), (.066, .092, .128, .044, 0)]
for i in range(9):
    y = .046 - i * .036; swell = 1 + .10 * math.sin(math.pi * (i + .5) / 9)
    w, h = .094 * swell, .132 * swell
    S += [(y + .012, w, h, .046 * swell, 0), (y - .010, w, h, .046 * swell, 0), (y - .014, w * .93, h * .945, .043 * swell, 0), (y - .020, w * .93, h * .945, .043 * swell, 0)]
S += [(-.268, .092, .128, .044, 0), (-.276, .086, .120, .04, 0)]
loft(S, GRIP)
# ---------------------------------------------------------------- навершие
loft([(-.270, .090, .124, .042, 0), (-.276, .098, .134, .046, 0), (-.292, .098, .134, .046, 0), (-.298, .088, .120, .042, 0)], ALLOY)
loft([(-.292, .082, .112, .040, 0), (-.345, .070, .094, .034, 0), (-.372, .078, .104, .038, 0)], ALLOY)
loft([(-.366, .092, .122, .045, 0), (-.372, .104, .138, .05, 0), (-.392, .104, .138, .05, 0), (-.398, .094, .126, .046, 0)], ALLOY)
loft([(-.396, .080, .108, .039, 0), (-.418, .078, .104, .038, 0), (-.428, .064, .088, .031, 0)], ALLOY)
lathe([(-.425, .020), (-.4315, .020), (-.434, .016)], HOLE, (0, 0, 0), n=20)
box((0, -.4335, 0), (.030, .004, .005), ALLOY, 0)
for x in (-1, 1):                                                        # защёлка
    lathe([(x * .047, .017), (x * .060, .017), (x * .063, .013)], GREY, (0, -.334, 0), "X", 20, .0015)
# дужка под ремешок: огибает навершие со стороны обуха
arc = [(0, -.382 - .0, .060)]
for i in range(15):
    a = math.pi * i / 14
    arc.append((0, -.384 - math.sin(a) * .062, .062 - (1 - math.cos(a)) * .062))
bent([(x, y, z) for x, y, z in arc], .0085, ALLOY)
bent([(math.sin(a) * .066, -.355 - .012 * math.cos(a), math.cos(a) * .082) for a in (math.pi * (i / 20 * 2) for i in range(21))], .0075, ALLOY)

if __name__ == "__main__":
    joined, final = bake_all("knife_", int(os.environ.get("KNIFE_SIZE", 1024)))
    for o in joined:
        o.data.materials.clear(); o.data.materials.append(final); o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons))
    centers("knife", joined); export("knife", joined)
    me = joined[0].data; me.calc_loop_triangles()
    json.dump({"knife_field/body": {"v": [[round(v.co.x, 5), round(v.co.z, 5), round(-v.co.y, 5)] for v in me.vertices], "f": [list(t.vertices) for t in me.loop_triangles]}}, open(os.path.join(OUT, "knife_mesh.json"), "w"))
    print("TRIS", len(me.loop_triangles))
    preview("knife", joined, (1500, 700), yaw=90, pitch=8, dist=2.0)
    preview("knife_top", joined, (1200, 800), yaw=150, pitch=30, dist=1.6)
