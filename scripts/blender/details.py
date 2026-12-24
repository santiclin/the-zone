"""Детали зданий: лист кровли (1x1, тянется под размер), трансформатор, дощатый ящик, мешок с песком.
blender -b --factory-startup --python scripts/blender/details.py"""
import sys, os, random
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector, noise as mnoise
reset()
rng = random.Random(5)
Q = [(0, 0)] * 4


def box(m, c, s, rot=0.0, jitter=0.0):
    c = Vector(c); x, y, z = (v / 2 for v in s); ca, sa = math.cos(rot), math.sin(rot)
    p = []
    for sx, sy, sz in ((-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)):
        v = Vector((sx * x, sy * y, sz * z)) + Vector([rng.uniform(-jitter, jitter) for _ in range(3)])
        p.append(c + Vector((v.x * ca - v.y * sa, v.x * sa + v.y * ca, v.z)))
    for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): m.face([p[i] for i in f], Q)


def cyl(m, a, b, r, n=12, r2=None):
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); u = d.orthogonal().normalized(); w = d.cross(u); r2 = r2 or r
    A = [a + (u * math.cos(k * 2 * math.pi / n) + w * math.sin(k * 2 * math.pi / n)) * r for k in range(n)]
    B = [b + (u * math.cos(k * 2 * math.pi / n) + w * math.sin(k * 2 * math.pi / n)) * r2 for k in range(n)]
    for k in range(n): m.face([A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]], Q)
    m.face(A[::-1], [(0, 0)] * n); m.face(B, [(0, 0)] * n)


def finish(m, name, angle=.7):
    o = m.build(name, None); bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.shade_smooth_by_angle(angle=angle); return o


# гофрированный лист: x ширина 1, y длина 1, волна по z, рваный нижний край
s = Mesh(); W, L = 48, 6; H = .028
for side in (0, 1):
    g = []
    for i in range(L + 1):
        row = []
        for j in range(W + 1):
            x = j / W - .5; y = i / L - .5
            z = math.sin(j / W * 2 * math.pi * 6) * H + mnoise.noise(Vector((x * 2, y * 2, 1))) * .012 - side * .006
            if i == 0: y += abs(mnoise.noise(Vector((x * 9, 4, 0)))) * .05
            row.append(Vector((x, y, z)))
        g.append(row)
    for i in range(L):
        for j in range(W):
            f = [g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]]; s.face(f if side == 0 else f[::-1], Q)
sheet = finish(s, "Sheet", 1.2)

t = Mesh()
box(t, (0, 0, 2.3), (4.4, 2.6, 4)); box(t, (0, 0, 4.42), (4.9, 3.1, .28)); box(t, (0, 0, .16), (5, 3, .32))
for sx in (-1, 1):
    for k in range(9): box(t, (sx * 2.72, -1.1 + k * .275, 2.3), (.95, .07, 3.2))
    for z in (.95, 3.65): cyl(t, (sx * 2.7, -1.2, z), (sx * 2.7, 1.2, z), .13)
for k in range(9): box(t, (-1.6 + k * .4, -1.62, 2.3), (.07, .7, 3.0))
for x in (-1.35, 0, 1.35):
    cyl(t, (x, .3, 4.5), (x, .3, 5.0), .2)
    for q in range(4): cyl(t, (x, .3, 5.0 + q * .24), (x, .3, 5.12 + q * .24), .33, 14, .24); cyl(t, (x, .3, 5.12 + q * .24), (x, .3, 5.24 + q * .24), .15)
    cyl(t, (x, .3, 5.9), (x, .3, 6.25), .06)
cyl(t, (-1.7, -.9, 5.35), (1.7, -.9, 5.35), .46, 18)
for x in (-1.2, 1.2): box(t, (x, -.9, 4.75), (.16, .5, .5))
box(t, (1.3, 1.5, 2), (1.3, .5, 1.7)); cyl(t, (-1.2, 1.3, .8), (-1.2, 1.75, .8), .16)
trafo = finish(t, "Transformer")

c = Mesh(); X, Y, Z = 3.2, 2.4, 2.4
for a in range(6):
    w = X / 6
    for sy in (-1, 1): box(c, (-X / 2 + w * (a + .5), sy * (Y / 2 - .05), Z / 2), (w - .035, .1, Z - rng.uniform(0, .07)), 0, .008)
    box(c, (-X / 2 + w * (a + .5), 0, Z - .02), (w - .04, Y + rng.uniform(-.02, .06), .1), rng.uniform(-.008, .008), .008)
for a in range(5):
    w = Y / 5
    for sx in (-1, 1): box(c, (sx * (X / 2 - .05), -Y / 2 + w * (a + .5), Z / 2), (.1, w - .035, Z - rng.uniform(0, .07)), 0, .008)
for z in (.24, Z - .3):
    for sy in (-1, 1): box(c, (0, sy * (Y / 2 + .05), z), (X + .1, .1, .34), 0, .008)
    for sx in (-1, 1): box(c, (sx * (X / 2 + .05), 0, z), (.1, Y + .2, .34), 0, .008)
box(c, (0, 0, .06), (X - .1, Y - .1, .12))
crate = finish(c, "WoodCrate")
b = Mesh(); 
for sx in (-1, 1):
    for sy in (-1, 1):
        for z in (.24, Z - .3): box(b, (sx * (X / 2 + .07), sy * (Y / 2 + .07), z), (.16, .16, .4))
        for z in (.24, Z - .3):
            for q in (.45, .9, 1.35): cyl(b, (sx * q, sy * (Y / 2 + .1), z), (sx * q, sy * (Y / 2 + .125), z), .035, 6)
irons = finish(b, "WoodCrateIron")

export("details", [sheet, trafo, crate, irons])
sheet.scale = (2.6, 6, 2.6); sheet.location = (-6, 0, 1); trafo.location.x = 0; crate.location.x = irons.location.x = 5.4
preview("details", [sheet, trafo, crate, irons], (1300, 650), yaw=-28, pitch=22, dist=17, target=(0, 0, 2))
