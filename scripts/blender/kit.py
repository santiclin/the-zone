"""Набор предметов вместо «кубиков». Каждая сетка: <Предмет>__<Материал>; Studio вписывает предмет в размеры старой детали.
blender -b --factory-startup --python scripts/blender/kit.py -- a|b|c"""
import sys, os, random
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector, Matrix, noise as mnoise
PART = sys.argv[sys.argv.index("--") + 1]
reset()
rng = random.Random(11)
Q = [(0, 0)] * 4
objs, items = [], {}


class K:
    """Сборщик одного предмета: k("Wood") даёт сетку этого материала."""
    def __init__(s, name): s.name = name; s.m = {}
    def __call__(s, mat): return s.m.setdefault(mat, Mesh())
    def done(s, angle=.6):
        for mat, me in s.m.items():
            n = s.name + "__" + mat; o = me.build(n, None); bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
            bpy.ops.object.shade_smooth_by_angle(angle=angle); objs.append(o); items.setdefault(s.name, []).append(o)


def box(m, c, s, r=(0, 0, 0), j=0.0, taper=1.0):
    c = Vector(c); R = Matrix.Rotation(r[2], 3, "Z") @ Matrix.Rotation(r[1], 3, "Y") @ Matrix.Rotation(r[0], 3, "X"); p = []
    for a, b, d in ((-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)):
        k = taper if d > 0 else 1
        p.append(c + R @ (Vector((a * s[0] / 2 * k, b * s[1] / 2 * k, d * s[2] / 2)) + Vector([rng.uniform(-j, j) for _ in range(3)])))
    for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): m.face([p[i] for i in f], Q)


def lathe(m, a, b, prof, n=16, close=True):
    """prof: (t вдоль a-b, радиус)."""
    a, b = Vector(a), Vector(b); d = b - a; e = d.normalized(); u = e.orthogonal().normalized(); w = e.cross(u); R = []
    for t, r in prof: R.append([a + d * t + (u * math.cos(k * 2 * math.pi / n) + w * math.sin(k * 2 * math.pi / n)) * max(r, .0005) for k in range(n)])
    for A, B in zip(R, R[1:]):
        for k in range(n): m.face([A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]], Q)
    if close: m.face(R[0][::-1], [(0, 0)] * n); m.face(R[-1], [(0, 0)] * n)


def cyl(m, a, b, r, n=10): lathe(m, a, b, ((0, r), (1, r)), n)


def tube(m, pts, r, n=8):
    for a, b in zip(pts, pts[1:]): cyl(m, a, b, r, n)


def ring(m, c, R, r, axis=2, n=20):
    pts = []
    for i in range(n + 1):
        t = i / n * 2 * math.pi; v = [math.cos(t) * R, math.sin(t) * R]; v.insert(axis, 0); pts.append(Vector(c) + Vector(v))
    tube(m, pts, r, 6)


def blob(m, c, s, seed, rough=.25, sub=2, flat=1.0, freq=1.2):
    """Камень или мешок: икосфера с шумом."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1); o = bpy.context.object; c = Vector(c); V = []
    for v in o.data.vertices:
        p = v.co.copy(); q = Vector((abs(p.x) ** flat * (1 if p.x > 0 else -1), abs(p.y) ** flat * (1 if p.y > 0 else -1), abs(p.z) ** flat * (1 if p.z > 0 else -1)))
        q *= 1 + mnoise.noise(p * freq + Vector((seed * 3.7, seed, 0))) * rough + mnoise.noise(p * freq * 3 + Vector((seed, 0, 5))) * rough * .35
        V.append(c + Vector((q.x * s[0] / 2, q.y * s[1] / 2, q.z * s[2] / 2)))
    for f in o.data.polygons: m.face([V[i] for i in f.vertices], [(0, 0)] * 3)
    bpy.data.objects.remove(o)


if PART == "a":
    k = K("Gondola"); P = k("CorrodedMetal")   # кабинка колеса обозрения 4.2 x 3.8 x 4.6
    box(P, (0, 0, -2.1), (3.6, 3.2, .16))
    n = 16
    for ring_i, (z0, r0, z1, r1) in enumerate(((-2.1, 1.7, -1.6, 2.0), (-1.6, 2.0, -.75, 2.05))):
        for i in range(n):
            if i in (3, 4) and ring_i == 1: continue
            a, b = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi; f = lambda t, r, z: Vector((math.cos(t) * r * 1.02, math.sin(t) * r * .93, z))
            q = [f(a, r0, z0), f(b, r0, z0), f(b, r1, z1), f(a, r1, z1)]; P.face(q, Q); P.face([v * .985 for v in q][::-1], Q)
    k2 = k("Metal")
    pts = [Vector((math.cos(i / 24 * 2 * math.pi) * 2.09, math.sin(i / 24 * 2 * math.pi) * 1.9, -.74)) for i in range(25)]; tube(k2, pts, .06, 6)
    for sx in (-1, 1):
        for sy in (-1, 1): tube(k2, [(sx * 1.42, sy * 1.3, -1.9), (sx * 1.42, sy * 1.3, 1.3)], .055, 8)
    lathe(k("Plastic"), (0, 0, 1.25), (0, 0, 2.3), ((0, 2.1), (.05, 2.1), (.3, 1.75), (.62, 1.0), (.85, .35), (1, .1)), 18)
    for sy in (-1, 1): box(k("WoodPlanks"), (0, sy * 1.05, -1.35), (2.6, .7, .12)); box(k("WoodPlanks"), (0, sy * 1.45, -.95), (2.6, .1, .5))
    k.done()

    k = K("Dish"); m = k("CorrodedMetal"); n, rr = 32, 7   # тарелка: ось X, раструб в +X
    g = [[Vector((-1.0 + 2.0 * (i / rr) ** 2, math.cos(j / n * 2 * math.pi) * 11 * i / rr, math.sin(j / n * 2 * math.pi) * 11 * i / rr)) for j in range(n)] for i in range(1, rr + 1)]
    for A, B in zip(g, g[1:]):
        for j in range(n):
            q = [A[j], B[j], B[(j + 1) % n], A[(j + 1) % n]]; m.face(q, Q); m.face([v + Vector((-.12, 0, 0)) for v in q][::-1], Q)
    m.face(g[0][::-1], [(0, 0)] * n); m.face([v + Vector((-.12, 0, 0)) for v in g[0]], [(0, 0)] * n)
    s = k("Metal")
    for j in range(12):
        t = j / 12 * 2 * math.pi
        for i in range(1, rr): a = Vector((-1.25 + 2 * (i / rr) ** 2, math.cos(t) * 11 * i / rr, math.sin(t) * 11 * i / rr)); b = Vector((-1.25 + 2 * ((i + 1) / rr) ** 2, math.cos(t) * 11 * (i + 1) / rr, math.sin(t) * 11 * (i + 1) / rr)); cyl(s, a, b, .12, 5)
    ring(s, (1.0, 0, 0), 11, .14, 0, 32); ring(s, (-.35, 0, 0), 6.2, .12, 0, 24)
    for j in range(3): t = j / 3 * 2 * math.pi + .5; cyl(s, (.1, math.cos(t) * 8, math.sin(t) * 8), (5.6, 0, 0), .09, 6)
    lathe(s, (4.9, 0, 0), (6.2, 0, 0), ((0, .7), (.4, .7), (1, .3)), 12); lathe(s, (-2.4, 0, 0), (-.9, 0, 0), ((0, 1.2), (.6, 1.6), (1, 2)), 14)
    k.done()

    k = K("Shade"); m = k("Metal")   # эмалированный абажур на шнуре, лампа в начале координат
    prof = ((0, .1), (.12, .12), (.3, .17), (.42, .2), (.62, .55), (.9, .92), (1, .95)); lathe(m, (0, 0, .75), (0, 0, -.05), prof, 22, False); lathe(m, (0, 0, .74), (0, 0, -.04), [(t, r - .02) for t, r in prof][::-1] and [(1 - t, r - .025) for t, r in prof][::-1], 22, False)
    cyl(k("Plastic"), (0, 0, .7), (0, 0, 2.2), .03, 6); lathe(k("Plastic"), (0, 0, .15), (0, 0, .6), ((0, .11), (1, .13)), 10)
    k.done()
    k = K("Tube"); m = k("Metal")   # люминесцентный светильник 2.4 x 1 x .4 с решёткой
    box(m, (0, 0, .12), (2.4, .8, .16)); box(m, (0, .42, .0), (2.4, .05, .34), (.35, 0, 0)); box(m, (0, -.42, 0), (2.4, .05, .34), (-.35, 0, 0))
    for sx in (-1, 1): box(m, (sx * 1.15, 0, -.02), (.12, .5, .2))
    for i in range(9): x = -1.05 + i * .2625; tube(m, [(x, -.44, -.02), (x, -.25, -.2), (x, .25, -.2), (x, .44, -.02)], .014, 4)
    k.done()
    k = K("Lantern"); m = k("CorrodedMetal")   # керосиновый фонарь .7 x .7 x .9
    lathe(m, (0, 0, -.45), (0, 0, -.2), ((0, .3), (.15, .33), (.7, .33), (1, .16)), 16); lathe(m, (0, 0, .2), (0, 0, .45), ((0, .22), (.2, .22), (.5, .13), (.8, .15), (1, .05)), 14)
    for sx in (-1, 1): tube(m, [(sx * .27, 0, -.25), (sx * .3, 0, 0), (sx * .25, 0, .28), (sx * .1, 0, .34)], .025, 6)
    for z in (-.12, .12): ring(m, (0, 0, z), .19, .01, 2, 14)
    tube(m, [(math.cos(t) * .28, 0, .32 + math.sin(t) * .3) for t in [i / 10 * math.pi for i in range(11)]], .012, 5); lathe(k("Glass"), (0, 0, -.2), (0, 0, .2), ((0, .13), (.35, .19), (.7, .16), (1, .12)), 16, False)
    k.done()

    k = K("Bed"); m = k("CorrodedMetal")   # железная койка 3.4 x 7.2 x 1.3 (спинки выше габарита)
    for sy, h in ((-1, 1.9), (1, 1.4)):
        for sx in (-1, 1): cyl(m, (sx * 1.6, sy * 3.5, -.65), (sx * 1.6, sy * 3.5, h - .35), .07, 8)
        tube(m, [(-1.6, sy * 3.5, h - .4), (-1.45, sy * 3.5, h - .15), (1.45, sy * 3.5, h - .15), (1.6, sy * 3.5, h - .4)], .07, 8); cyl(m, (-1.6, sy * 3.5, .35), (1.6, sy * 3.5, .35), .05, 6)
        for i in range(6): x = -1.15 + i * .46; cyl(m, (x, sy * 3.5, .35), (x, sy * 3.5, h - .15), .03, 5)
    for sx in (-1, 1): box(m, (sx * 1.58, 0, .28), (.1, 7, .22))
    for i in range(11): box(m, (0, -3.2 + i * .64, .32), (3.1, .12, .04))
    k.done()
    k = K("Mattress"); m = k("Fabric"); X, Y = 14, 26; g = []   # матрас с подушкой и скомканным одеялом 3.2 x 6.8 x .6
    for side in (1, -1):
        g = [[Vector(((i / X - .5) * 3.1, (j / Y - .5) * 6.7, side * (.24 * (1 - max(abs(i / X - .5) * 2, 0) ** 8) * (1 - (abs(j / Y - .5) * 2) ** 14)) + mnoise.noise(Vector((i * .4, j * .35, 2))) * .07 - (.08 if side > 0 else .05))) for i in range(X + 1)] for j in range(Y + 1)]
        for a, b in zip(g, g[1:]):
            for i in range(X): q = [a[i], a[i + 1], b[i + 1], b[i]]; m.face(q if side > 0 else q[::-1], Q)
    blob(k("Leather"), (.05, 2.65, .36), (2.3, 1.15, .5), 3, .12, 3, .72); b = k("Rubber"); g = []
    for j in range(15):
        g.append([Vector(((i / X - .5) * 3.5, -3.3 + j * .24, .3 + mnoise.noise(Vector((i * .55, j * .5, 7))) * .16 - (.42 if i in (0, X) else .1 if i in (1, X - 1) else 0) + (.1 if j > 12 else 0))) for i in range(X + 1)])
    for a, c in zip(g, g[1:]):
        for i in range(X): q = [a[i], a[i + 1], c[i + 1], c[i]]; b.face(q, Q); b.face([v - Vector((0, 0, .03)) for v in q][::-1], Q)
    k.done(1.2)
    k = K("Locker"); m = k("Metal")   # 2.2 x 2.2 x 6.2, дверца в -Y
    box(m, (0, .08, 0), (2.2, 2.0, 6.2)); box(m, (-.02, -1.0, .05), (2.0, .1, 5.9), (0, 0, -.03))
    for z in (2.3, 2.1, 1.9, -2.2, -2.4): box(m, (0, -1.07, z), (1.1, .05, .07), (.5, 0, 0))
    box(k("CorrodedMetal"), (.78, -1.12, .1), (.1, .14, .6)); box(k("CorrodedMetal"), (0, .05, -3.0), (2.24, 2.1, .2)); box(k("CorrodedMetal"), (0, -1.075, 1.3), (.7, .03, .3))
    for z in (2.2, 0, -2.2): cyl(k("CorrodedMetal"), (-1.03, -1.04, z - .2), (-1.03, -1.04, z + .2), .05, 6)
    k.done()
    k = K("Cabinet"); m = k("CorrodedMetal"); d = k("Metal"); p = k("Plastic")   # шкаф управления 5.2 x 2.4 x 7.2
    box(m, (0, .1, 0), (5.2, 2.2, 7.2)); box(m, (0, .1, -3.45), (5.3, 2.35, .3)); box(m, (0, .05, 3.55), (5.3, 2.35, .14))
    for sx in (-1, 1):
        box(d, (sx * 1.28, -1.03, -1.55), (2.4, .1, 3.5)); box(p, (sx * .25, -1.1, -1.4), (.08, .1, .6))
        for i in range(5): box(d, (sx * 1.28, -1.1, -2.7 + i * .16), (1.5, .05, .07), (.5, 0, 0))
    box(d, (0, -1.03, 1.75), (4.9, .1, 2.7))
    for r in range(2):
        for i in range(4): x, z = -1.8 + i * 1.2, 2.45 - r * .95; lathe(p, (x, -1.05, z), (x, -1.17, z), ((0, .36), (.8, .36), (1, .32)), 16)
    for i in range(9): x = -2 + i * .5; lathe(p, (x, -1.05, .75), (x, -1.16, .75), ((0, .1), (1, .08)), 8); cyl(d, (x, -1.1, .78), (x, -1.25, .86), .025, 5)
    for i in range(4): x = -1.5 + i * 1; tube(k("Rubber"), [(x, .3, 3.5), (x + .1, .3, 4.0), (x + .35, .7, 4.5)], .09, 6)
    k.done()
    k = K("Desk"); m = k("WoodPlanks"); w = k("Wood")   # стол или прилавок 8 x 3.4 x 3
    for i in range(5): box(w, (0, -1.4 + i * .7, 1.4), (8 + rng.uniform(-.06, .06), .68, .16), (0, 0, 0), .01)
    for sx in (-1, 1):
        box(m, (sx * 2.95, 0, -.1), (1.7, 2.9, 2.8))
        for i in range(3): box(w, (sx * 2.95, -1.5, .85 - i * .9), (1.45, .08, .75)); box(k("CorrodedMetal"), (sx * 2.95, -1.58, .85 - i * .9), (.45, .08, .07))
    box(m, (0, 1.35, .1), (4.4, .1, 2.4)); box(w, (0, -1.35, 1.1), (4.3, .12, .4))
    k.done()
    k = K("Spool"); m = k("WoodPlanks")   # стол из кабельной катушки 4.8 x 4.8 x 3
    for z in (1.42, -1.42): lathe(m, (0, 0, z - .1), (0, 0, z + .1), ((0, 2.38), (1, 2.38)), 28)
    for i in range(16): t = i / 16 * 2 * math.pi; box(m, (math.cos(t) * .95, math.sin(t) * .95, 0), (.1, .34, 2.7), (0, 0, t))
    for i in range(6): t = i / 6 * 2 * math.pi; lathe(k("CorrodedMetal"), (math.cos(t) * 1.3, math.sin(t) * 1.3, 1.5), (math.cos(t) * 1.3, math.sin(t) * 1.3, 1.57), ((0, .13), (1, .1)), 6)
    lathe(k("CorrodedMetal"), (0, 0, 1.5), (0, 0, 1.54), ((0, .5), (1, .5)), 16)
    k.done()
    k = K("Pallets"); m = k("WoodPlanks")   # 6.4 x 4.6 x 2.8
    for s in range(4):
        z0, rz, dx = -1.4 + s * .7, rng.uniform(-.05, .05), rng.uniform(-.12, .12)
        for y in (-2, 0, 2): box(m, (dx, y, z0 + .32), (6.1, .34, .36), (0, 0, rz), .01)
        for i in range(8):
            if rng.random() > .1: box(m, (dx - 2.75 + i * .786, 0, z0 + .56), (.6, 4.4, .11), (0, 0, rz + rng.uniform(-.012, .012)), .012)
        for i in range(4): box(m, (dx - 2.7 + i * 1.8, 0, z0 + .08), (.55, 4.4, .1), (0, 0, rz), .01)
    k.done()

if PART == "b":
    k = K("Sandbags"); m = k("Fabric"); s = 0   # 6.5 x 2.2 x 2.8
    for row in range(5):
        for lay in (0, 1) if row < 4 else (0,):
            cnt = 5 if row % 2 == 0 else 4
            for i in range(cnt):
                s += 1; x = (i - (cnt - 1) / 2) * 1.32 + rng.uniform(-.05, .05); y = (-.5 if lay == 0 else .5) if row < 4 else 0
                blob(m, (x, y + rng.uniform(-.05, .05), -1.12 + row * .54), (1.5, 1.12, .7), s, .13, 2, .68, 1.4)
    k.done(1.2)
    k = K("Rubble"); c = k("Concrete"); b = k("Brick"); s = 0   # 6.5 x 5 x 2.2
    for i in range(46):
        r = math.sqrt(rng.random()); t = rng.uniform(0, 6.28); x, y = math.cos(t) * r * 2.9, math.sin(t) * r * 2.2; z = -1.0 + (1 - r) * 1.7 * rng.uniform(.5, 1); q = rng.uniform(.4, 1.3) * (1.2 - r * .5)
        box(b if i % 3 == 0 else c, (x, y, z), (q * 1.3, q * rng.uniform(.6, 1), q * rng.uniform(.3, .6)), [rng.uniform(-.6, .6) for _ in range(3)], q * .09)
    blob(c, (0, 0, -1.0), (5.6, 4.2, 1.5), 4, .4, 3)
    for i in range(5): a = Vector((rng.uniform(-2, 2), rng.uniform(-1.5, 1.5), -.4)); tube(k("CorrodedMetal"), [a, a + Vector((rng.uniform(-.3, .3), .2, .9)), a + Vector((rng.uniform(-.9, .9), rng.uniform(-.6, .6), 1.5))], .035, 5)
    k.done()
    for i, sd in enumerate((2, 7, 12)): k = K("Boulder%d" % (i + 1)); blob(k("Rock"), (0, 0, 0), (2, 2, 2), sd, .62, 4, .8, .95); k.done(1.0)
    k = K("Log"); m = k("Wood"); n, L = 14, 12; g = []   # бревно вдоль X 6.2 x 1.4 x 1.4
    for i in range(L + 1): g.append([Vector((-3.1 + 6.2 * i / L, math.cos(j / n * 6.2832) * .68, math.sin(j / n * 6.2832) * .68)) * 1 + Vector((0, 0, 0)) + Vector((0, 1, 1)) * mnoise.noise(Vector((i * .5, math.cos(j / n * 6.2832), math.sin(j / n * 6.2832) + 3))) * .07 for j in range(n)])
    for a, b in zip(g, g[1:]):
        for j in range(n): m.face([a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]], Q)
    e = k("WoodPlanks"); e.face(g[0][::-1], [(0, 0)] * n); e.face(g[-1], [(0, 0)] * n); cyl(m, (.9, .3, .4), (1.2, .55, 1.0), .13, 7); cyl(m, (-1.6, -.3, .4), (-1.8, -.6, .85), .1, 7)
    k.done(.9)
    k = K("Boat"); m = k("WoodPlanks"); N = 18; S = []   # лодка 5.2 x 12.5 x 1.8
    for i in range(N + 1):
        t = i / N * 2 - 1; w = 2.5 * (1 - max(0, t) ** 2.4 * .97 - max(0, -t) ** 3 * .35); h = .9 + t * t * .25; f = -.85 + max(0, t) ** 3 * .7
        S.append([Vector((x * w, -t * 6.2, z)) for x, z in ((-1, h), (-.93, .3), (-.72, f + .25), (0, f), (.72, f + .25), (.93, .3), (1, h))])
    for a, b in zip(S, S[1:]):
        for j in range(6): q = [a[j], a[j + 1], b[j + 1], b[j]]; m.face(q[::-1], Q); m.face([v * .965 + Vector((0, 0, .06)) for v in q], Q)
    for i in (3, 9, 14): p = S[i]; box(m, (0, p[0].y, .4), (abs(p[1].x) * 2, .9, .1))
    for i in range(N):
        for sx in (0, 6): a, b = S[i][sx], S[i + 1][sx]; cyl(k("Wood"), a, b, .1, 6)
        if i % 3 == 0: 
            for j in range(6): cyl(k("Wood"), S[i][j] * .95 + Vector((0, 0, .08)), S[i][j + 1] * .95 + Vector((0, 0, .08)), .06, 5)
    k.done()
    k = K("WellCrib"); m = k("Wood")   # сруб колодца 4.6 x 4.6 x 3.2
    for i in range(6):
        z = -1.33 + i * .53
        for s in (-1, 1): cyl(m, (-2.3, s * 1.8, z), (2.3, s * 1.8, z), .27, 9); cyl(m, (s * 1.8, -2.3, z + .26), (s * 1.8, 2.3, z + .26), .27, 9)
    for s in (-1, 1): box(k("WoodPlanks"), (s * 1.8, 0, 1.62), (.8, 4.4, .12)); box(k("WoodPlanks"), (0, s * 1.8, 1.62), (2.8, .8, .12))
    lathe(k("CorrodedMetal"), (.9, -1.8, 1.7), (.9, -1.8, 2.5), ((0, .3), (1, .42)), 14); tube(k("CorrodedMetal"), [(.9 + math.cos(t) * .42, -1.8, 2.5 + math.sin(t) * .4) for t in [i / 8 * math.pi for i in range(9)]], .02, 5)
    k.done()
    k = K("Hatch"); m = k("CorrodedMetal"); d = k("Metal")   # люк 6.2 x 6.2 x .7
    lathe(m, (0, 0, -.35), (0, 0, .2), ((0, 3.1), (.55, 3.1), (.7, 2.85), (1, 2.6)), 32); ring(d, (0, 0, .55), 1.0, .09, 2, 20); cyl(d, (0, 0, .1), (0, 0, .58), .18, 10)
    for i in range(3): t = i / 3 * 6.2832; cyl(d, (0, 0, .55), (math.cos(t), math.sin(t), .55), .06, 6)
    for i in range(6): t = i / 6 * 6.2832 + .3; box(m, (math.cos(t) * 1.95, math.sin(t) * 1.95, .22), (1.3, .2, .16), (0, 0, t))
    for i in range(16): t = i / 16 * 6.2832; lathe(d, (math.cos(t) * 2.95, math.sin(t) * 2.95, .0), (math.cos(t) * 2.95, math.sin(t) * 2.95, .12), ((0, .11), (1, .09)), 6)
    for s in (-1, 1): box(d, (s * .8, 3.0, .1), (.5, .9, .4)); 
    cyl(d, (-1.3, 3.25, .15), (1.3, 3.25, .15), .13, 8)
    k.done()
    k = K("Guitar"); w = k("Wood"); n = 40; O = []   # корпус гитары 1.5 x .45 x 1.8, гриф вверх
    for i in range(n): t = i / n * 6.2832; z = math.sin(t) * .9; r = .75 * (1 - .3 * math.exp(-((z - .12) / .22) ** 2)) * (1 if z < .1 else .8); O.append((math.cos(t) * r, z))
    for a, b in zip(O, O[1:] + O[:1]): w.face([Vector((a[0], -.2, a[1])), Vector((a[0], .2, a[1])), Vector((b[0], .2, b[1])), Vector((b[0], -.2, b[1]))][::-1], Q)
    t = k("WoodPlanks"); t.face([Vector((a, -.2, b)) for a, b in O], [(0, 0)] * n); t.face([Vector((a, .2, b)) for a, b in O][::-1], [(0, 0)] * n)
    p = k("Plastic"); lathe(p, (0, -.2, .12), (0, -.212, .12), ((0, .25), (1, .25)), 20); box(p, (0, -.25, 1.35), (.2, .05, 2.6)); box(w, (0, -.17, 1.75), (.2, .12, 1.7)); box(w, (0, -.13, 2.85), (.3, .08, .55), (-.2, 0, 0)); box(w, (0, -.22, -.45), (.55, .06, .1))
    for i in range(6): x = -.075 + i * .03; cyl(k("Metal"), (x, -.29, -.45), (x, -.28, 2.6), .004, 4)
    for i in range(3):
        for s in (-1, 1): cyl(k("Metal"), (s * .1, -.12, 2.7 + i * .15), (s * .24, -.12, 2.7 + i * .15), .025, 6)
    k.done()
    k = K("Mailboxes"); m = k("CorrodedMetal"); d = k("Metal")   # 8.5 x 1.2 x 4.2
    box(m, (0, .05, 0), (8.5, 1.05, 4.2))
    for r in range(3):
        for c in range(6):
            x, z = -3.5 + c * 1.4, 1.35 - r * 1.35; o = rng.random() < .22; box(d, (x - (.55 if o else 0), -.52 - (.5 if o else 0), z), (1.24, .06, 1.2), (0, 0, 1.2 if o else 0))
            if not o: box(m, (x, -.56, z + .35), (.8, .03, .1)); lathe(m, (x + .4, -.55, z), (x + .4, -.6, z), ((0, .06), (1, .05)), 8)
    k.done()
    k = K("StoveFront"); m = k("CorrodedMetal")   # дверца, плита и чугунок для печи
    box(m, (0, 0, 0), (1.5, .16, 1.2)); box(m, (0, -.08, 0), (1.25, .12, .95)); cyl(m, (.45, -.2, -.1), (.45, -.2, .15), .05, 6); box(m, (0, 0, -1.15), (1.2, .14, .45))
    for s in (-1, 1): cyl(m, (-.7, -.1, s * .35 - .1), (-.7, -.1, s * .35 + .1), .06, 6)
    k.done()
    k = K("Horn"); m = k("CorrodedMetal"); lathe(m, (0, 1.1, 0), (0, -1.1, 0), ((0, .3), (.3, .34), (.35, .2), (.6, .32), (.85, .6), (1, .85), (.97, .78), (.7, .35)), 20); box(m, (0, .7, -.45), (.3, .5, .4)); k.done()
    k = K("Relay"); m = k("Metal"); box(m, (0, .05, 0), (2, 1.1, 3)); box(m, (0, -.52, .1), (1.8, .08, 2.6)); box(m, (0, 0, 1.58), (2.2, 1.4, .12), (.06, 0, 0)); p = k("Plastic")
    box(p, (.7, -.6, .2), (.1, .1, .4)); lathe(p, (-.4, -.55, .8), (-.4, -.64, .8), ((0, .28), (1, .26)), 14); cyl(k("CorrodedMetal"), (.6, 0, 1.6), (.6, 0, 4.2), .04, 6)
    for i in range(3): x = -.6 + i * .5; tube(k("Rubber"), [(x, 0, -1.5), (x, .1, -2.2), (x + .1, .3, -2.9)], .07, 6)
    k.done()
    k = K("PDA"); m = k("Plastic"); box(m, (0, 0, 0), (.85, 1.2, .16), (0, 0, 0), 0, .95); box(k("Rubber"), (0, 0, -.01), (.91, .9, .13)); cyl(k("Metal"), (.33, .55, .02), (.33, .95, .02), .035, 8)
    for i in range(4): box(k("Metal"), (-.27 + i * .18, -.5, .09), (.12, .08, .03))
    k.done()
    k = K("Case"); m = k("Metal"); box(m, (0, 0, -.06), (1.2, 1.4, .26)); box(m, (0, 0, .11), (1.16, 1.36, .1)); d = k("CorrodedMetal")
    for s in (-1, 1): box(d, (s * .35, -.71, .05), (.16, .05, .2)); box(d, (s * .5, 0, .02), (.06, 1.44, .4))
    tube(d, [(-.22, -.7, 0), (-.2, -.88, 0), (.2, -.88, 0), (.22, -.7, 0)], .03, 6); k.done()
    k = K("Papers"); m = k("Fabric"); box(m, (0, 0, -.1), (1.25, 1.55, .04), (0, 0, .03)); box(m, (0, 0, .1), (1.25, 1.55, .04), (.02, -.02, .03)); p = k("Plaster")
    for i in range(8): box(p, (rng.uniform(-.04, .06), rng.uniform(-.04, .04), -.07 + i * .02), (1.12, 1.45, .012), (0, 0, rng.uniform(-.07, .09)))
    tube(k("Leather"), [(-.66, 0, 0), (-.66, 0, .13), (.66, 0, .13), (.66, 0, 0)], .02, 5); k.done()
    k = K("Can"); m = k("Metal")   # банка вдоль X .42 x .5 x .5
    lathe(m, (-.21, 0, 0), (.21, 0, 0), ((0, .22), (0, .25), (.05, .25), (.08, .235), (.25, .235), (.28, .228), (.31, .235), (.68, .235), (.71, .228), (.74, .235), (.92, .235), (.95, .25), (1, .25), (1, .22), (.96, .215)), 24); lathe(k("Fabric"), (-.13, 0, 0), (.13, 0, 0), ((0, .2385), (1, .2385)), 24, False); k.done()
    k = K("Bandage"); m = k("Fabric"); lathe(m, (-.2, 0, 0), (.2, 0, 0), ((0, .05), (0, .165), (.04, .175), (.96, .175), (1, .165), (1, .05)), 22); box(m, (0, .1, -.165), (.4, .25, .02)); k.done()
    k = K("Pills"); m = k("Plastic"); lathe(m, (-.36, 0, 0), (.2, 0, 0), ((0, .1), (.03, .12), (.9, .12), (1, .08)), 18); lathe(k("Metal"), (.18, 0, 0), (.38, 0, 0), ((0, .1), (.1, .115), (1, .11)), 14); lathe(k("Plaster"), (-.28, 0, 0), (.08, 0, 0), ((0, .1215), (1, .1215)), 18, False); k.done()
    k = K("SignPlate"); m = k("CorrodedMetal"); X, Y = 10, 8; g = []   # погнутый знак 2.6 x .1 x 2.1
    for side in (0, 1):
        g = [[Vector(((i / X - .5) * 2.6, side * .035 + (abs(i / X - .5) ** 3) * .5 + (.14 if i > 8 and j > 6 else 0) + mnoise.noise(Vector((i * .4, j * .4, 0))) * .05, (j / Y - .5) * 2.1)) for i in range(X + 1)] for j in range(Y + 1)]
        for a, b in zip(g, g[1:]):
            for i in range(X): q = [a[i], a[i + 1], b[i + 1], b[i]]; m.face(q if side == 0 else q[::-1], Q)
    for z in (-.6, .6): lathe(k("Metal"), (0, -.03, z), (0, -.1, z), ((0, .1), (1, .08)), 6)
    k.done()

if PART == "c":
    k = K("Rack"); m = k("CorrodedMetal"); w = k("WoodPlanks")   # стеллаж с товаром 12 x 1.8 x 7.2
    for x in (-5.9, -2, 2, 5.9):
        for y in (-.8, .8): box(m, (x, y, 0), (.14, .1, 7.2))
        for z in (-3, 0, 3): tube(m, [(x, -.8, z - .6), (x, .8, z + .6)], .03, 5)
    LV = (-3.1, -1.2, .7, 2.6)
    for z in LV:
        for y in (-.45, .45): box(w, (0, y, z), (11.9, .84, .12), (0, 0, 0), .008)
    for li, z in enumerate(LV):
        x = -5.5
        while x < 5.4:
            q = rng.random(); z0 = z + .06; y = rng.uniform(-.25, .2)
            if q < .28:
                a, h = rng.uniform(.9, 1.5), rng.uniform(.6, 1.15); box(k("Leather" if q < .14 else "Wood"), (x + a / 2, y, z0 + h / 2), (a, 1.1, h), (0, 0, rng.uniform(-.08, .08)), .015); x += a + .15
            elif q < .55:
                for i in range(rng.randint(2, 4)):
                    for t in range(rng.randint(1, 2)): lathe(k("Metal"), (x + .2, y - .25 + rng.uniform(-.05, .05), z0 + t * .42), (x + .2, y - .25, z0 + .4 + t * .42), ((0, .19), (.04, .2), (.96, .2), (1, .19)), 12)
                    x += .43
                x += .1
            elif q < .72:
                for i in range(rng.randint(2, 5)): lathe(k("Glass"), (x + .13, y + rng.uniform(-.2, .1), z0), (x + .13, y, z0 + .85), ((0, .12), (.55, .125), (.72, .05), (1, .045)), 10); x += .3
                x += .1
            elif q < .86:
                a = rng.uniform(.9, 1.3); blob(k("Fabric"), (x + a / 2, y, z0 + .35), (a, 1.0, .72), li * 9 + x, .2, 2, .7); x += a + .1
            elif q < .94:
                for i in range(5): box(k("Plaster"), (x + .35 + rng.uniform(-.03, .03), y, z0 + .06 + i * .1), (.62, .85, .09), (0, 0, rng.uniform(-.12, .12)))
                x += .85
            else: x += rng.uniform(.3, .8)
    k.done()
    k = K("Radio"); m = k("Wood"); p = k("Plastic"); f = k("Fabric"); d = k("Metal")   # ламповый приёмник 2 x 1.4 x 1, лицо в -Y
    box(m, (0, .05, .02), (2, 1.25, .92)); box(m, (0, 0, .47), (2.06, 1.36, .07)); box(p, (0, 0, -.47), (1.9, 1.2, .06)); box(f, (-.42, -.59, .06), (1.0, .05, .66)); box(d, (.5, -.6, .22), (.76, .05, .3))
    for i in range(7): box(d, (-.85 + i * .145, -.625, .06), (.02, .03, .64))
    for x in (.24, .5, .76): lathe(p, (x, -.58, -.2), (x, -.74, -.2), ((0, .1), (.7, .1), (1, .08)), 14)
    k.done()
    k = K("Turbine"); m = k("CorrodedMetal"); d = k("Metal")   # ось X 14 x 8 x 8
    lathe(m, (-6.6, 0, 0), (6.6, 0, 0), ((0, 1.3), (.04, 1.6), (.05, 3.0), (.12, 3.5), (.13, 3.9), (.16, 3.9), (.17, 3.55), (.48, 3.55), (.49, 3.95), (.52, 3.95), (.53, 3.4), (.8, 2.9), (.81, 3.3), (.84, 3.3), (.85, 2.8), (.94, 2.2), (.95, 1.2), (1, 1.1)), 30)
    for xx, r in ((-4.65, 3.72), (.07, 3.75), (4.3, 3.1)):
        for i in range(18): t = i / 18 * 6.2832; cyl(d, (xx - .32, math.cos(t) * r, math.sin(t) * r), (xx + .32, math.cos(t) * r, math.sin(t) * r), .1, 6)
    for x in (-3.4, 3): box(m, (x, 0, -3.3), (1.4, 6.2, 1.5)); box(m, (x, 0, -3.85), (2, 7, .3))
    tube(m, [(-1.8, 0, 3.4), (-1.8, 0, 4.4), (-1.8, 2.4, 4.4), (-1.8, 3.8, 3.6), (-1.8, 3.8, -3.9)], .55, 14); tube(m, [(1.6, -2.6, 2.2), (1.6, -3.9, 2.2), (1.6, -3.9, -3.9)], .32, 10); ring(d, (-1.8, 1.2, 5.3), .6, .07, 2, 16); cyl(d, (-1.8, 1.2, 4.8), (-1.8, 1.2, 5.3), .09, 8)
    for i in range(7): cyl(d, (-6 + i * 2, -4, -2.2), (-6 + i * 2, -4, -3.9), .05, 6)
    cyl(d, (-6, -4, -2.2), (6, -4, -2.2), .06, 6); cyl(d, (-6, -4, -3), (6, -4, -3), .05, 6); cyl(d, (6.5, 0, 0), (7, 0, 0), .5, 14)
    k.done()
    k = K("PoleTop"); m = k("Wood"); p = k("Plaster"); d = k("CorrodedMetal")   # траверса 4.4 x .4 x .4 с изоляторами
    box(m, (0, 0, 0), (4.4, .3, .36), (0, 0, 0), .015)
    for x in (-1.95, -.9, .9, 1.95): cyl(d, (x, 0, .1), (x, 0, .42), .04, 6); lathe(p, (x, 0, .36), (x, 0, .82), ((0, .16), (.2, .17), (.25, .1), (.4, .1), (.45, .15), (.6, .15), (.65, .08), (.8, .1), (1, .06)), 12)
    for s_ in (-1, 1): tube(d, [(s_ * 1.2, 0, -.1), (0, 0, -1.3)], .05, 5)
    k.done()
    k = K("BlastDoor"); m = k("CorrodedMetal"); d = k("Metal")   # гермодверь .8 x 5.2 x 7.4 (лицо по X)
    box(m, (0, 0, 0), (.5, 5.0, 7.2))
    for y in (-2.35, 2.35): box(m, (0, y, 0), (.8, .4, 7.4))
    for z in (-3.5, 3.5): box(m, (0, 0, z), (.8, 5.2, .4))
    for s_ in (-1, 1):
        for z in (-2.2, 0, 2.2): box(d, (s_ * .3, 0, z), (.22, 4.5, .28))
        box(d, (s_ * .3, 0, 0), (.2, .28, 6.6)); ring(d, (s_ * .75, 0, 0), .85, .08, 0, 22); cyl(d, (0, 0, 0), (s_ * .78, 0, 0), .16, 10)
        for i in range(5): t = i / 5 * 6.2832; cyl(d, (s_ * .75, 0, 0), (s_ * .75, math.cos(t) * .85, math.sin(t) * .85), .05, 6)
        for y in (-2.35, 2.35):
            for i in range(9): z = -3.2 + i * .8; lathe(d, (s_ * .4, y, z), (s_ * .47, y, z), ((0, .09), (1, .07)), 6)
    k.done()
    k = K("Puddle"); m = k("Slate"); n = 48; P = []   # неровная лужа 12 x 12 x .18
    for rr_, z in ((1, -.09), (.9, .02), (.6, .06), (.25, .08)):
        P.append([Vector((math.cos(i / n * 6.2832) * 6 * rr_ * (1 - .28 * abs(mnoise.noise(Vector((math.cos(i / n * 6.2832) * 1.6, math.sin(i / n * 6.2832) * 1.6, 3))) * 1.6)), math.sin(i / n * 6.2832) * 6 * rr_ * (1 - .28 * abs(mnoise.noise(Vector((math.cos(i / n * 6.2832) * 1.6, math.sin(i / n * 6.2832) * 1.6, 3))) * 1.6)), z)) for i in range(n)])
    for a, b in zip(P, P[1:]):
        for i in range(n): m.face([a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]], Q)
    m.face(P[-1], [(0, 0)] * n); k.done(1.2)
    k = K("Crust"); m = k("Slate")   # вывернутые плиты грунта вокруг аномалии 12 x 12 x 1
    for i in range(38):
        t = i / 38 * 6.2832 * 2 + rng.uniform(-.1, .1); r = 2.6 + 3.1 * rng.random(); q = rng.uniform(.5, 1.35) * r / 4.5
        box(m, (math.cos(t) * r, math.sin(t) * r, -.1 + .12 * r / 6), (q * 1.5, q * 1.2, rng.uniform(.12, .3)), (rng.uniform(-.25, .25), -rng.uniform(.12, .5), t), q * .16)
    for i in range(34): t, r = rng.uniform(0, 6.28), rng.uniform(1.2, 5.8); blob(m, (math.cos(t) * r, math.sin(t) * r, .02), (rng.uniform(.12, .4),) * 3, i, .5, 1)
    k.done()
    k = K("Wheelset"); m = k("CorrodedMetal"); cyl(m, (0, -3.6, 0), (0, 3.6, 0), .16, 10)   # колёсная пара, ось поперёк пути
    for s_ in (-1, 1): lathe(m, (0, s_ * 2.35, 0), (0, s_ * 2.9, 0), ((0, 1.1) if s_ > 0 else (0, 1.1), (.2, 1.12), (.22, 1.0), (.3, .8), (.7, .8), (.75, .4), (1, .36)), 22); box(m, (0, s_ * 3.5, .1), (1.1, .5, .9)); box(m, (0, s_ * 3.6, .75), (2.6, .2, .25))
    k.done()
    for nm, body in (("GrenadeA", ((0, .1), (.08, .3), (.3, .42), (.5, .45), (.7, .42), (.92, .28), (1, .16))), ("GrenadeB", ((0, .16), (.08, .3), (.25, .4), (.5, .42), (.75, .38), (.92, .26), (1, .17)))):
        k = K(nm); m = k("Metal"); lathe(m, (0, 0, -.55), (0, 0, .25), body, 18); d = k("CorrodedMetal"); lathe(d, (0, 0, .22), (0, 0, .5), ((0, .15), (.4, .15), (.5, .12), (1, .1)), 12); tube(d, [(.05, 0, .46), (.2, 0, .5), (.4, 0, .3), (.47, 0, -.1)], .035, 6); ring(d, (-.2, 0, .42), .13, .015, 1, 14)
        if nm == "GrenadeB":
            for i in range(8):
                t = i / 8 * 6.2832
                for z, r in ((-.32, .34), (-.12, .41), (.08, .36)): box(m, (math.cos(t) * r, math.sin(t) * r, z), (.12, .24, .16), (0, 0, t))
        k.done()
    k = K("Bolt"); m = k("CorrodedMetal"); lathe(m, (-.45, 0, 0), (-.27, 0, 0), ((0, .17), (.15, .2), (.85, .2), (1, .17)), 6); lathe(m, (-.27, 0, 0), (.45, 0, 0), [(i / 24, .1 if i % 2 else .083) for i in range(25)], 12); lathe(k("Metal"), (.12, 0, 0), (.27, 0, 0), ((0, .19), (1, .19)), 6); k.done()

for o in objs: o["n"] = 1
export("kit_" + PART, objs)
# раскладка для просмотра
x = z = 0; rows = []
for n, L in items.items():
    lo = [min(v.co[a] for o in L for v in o.data.vertices) for a in range(3)]; hi = [max(v.co[a] for o in L for v in o.data.vertices) for a in range(3)]
    s = 4 / max(hi[a] - lo[a] for a in range(3))
    for o in L: o.scale = (s, s, s); o.location = (x * 5 - 12.5 - (lo[0] + hi[0]) / 2 * s, -z * 5 + 5, -lo[2] * s)
    x += 1
    if x == 6: x = 0; z += 1
preview("kit_" + PART, objs, (1500, 950), yaw=-12, pitch=40, dist=44, target=(0, 0, 0))
