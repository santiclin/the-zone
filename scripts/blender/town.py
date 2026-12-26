"""Припять и ЧАЭС: здания, вывески, парк, электростанция. Каждая сетка: <Предмет>__<Материал>.
Перед здания смотрит в -Y, основание на z = 0. Стены с проёмами, столкновения ставит Studio (scripts/studio/pripyat.luau, npp.luau).
blender -b --factory-startup --python scripts/blender/town.py -- city|park|npp|wild|stadium"""
import sys, os, random
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector, Matrix, noise as mnoise
PART = sys.argv[sys.argv.index("--") + 1]
reset()
rng = random.Random(1986)
Q = [(0, 0)] * 4
items = {}


class K:
    def __init__(s, name): s.name = name; s.m = {}
    def __call__(s, mat): return s.m.setdefault(mat, Mesh())
    def done(s, angle=.5):
        for mat, me in s.m.items():
            o = me.build(s.name + "__" + mat, None); bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
            bpy.ops.object.shade_smooth_by_angle(angle=angle); items.setdefault(s.name, []).append(o)


def box(m, c, s, r=(0, 0, 0), j=0.0, skip=()):
    c = Vector(c); R = Matrix.Rotation(r[2], 3, "Z") @ Matrix.Rotation(r[1], 3, "Y") @ Matrix.Rotation(r[0], 3, "X"); p = []
    for a, b, d in ((-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)):
        p.append(c + R @ (Vector((a * s[0] / 2, b * s[1] / 2, d * s[2] / 2)) + Vector([rng.uniform(-j, j) for _ in range(3)])))
    for i, f in enumerate(((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))):
        if i not in skip: m.face([p[i] for i in f], Q)


def lathe(m, a, b, prof, n=16, close=True):
    a, b = Vector(a), Vector(b); d = b - a; e = d.normalized(); u = e.orthogonal().normalized(); w = e.cross(u); R = []
    for t, r in prof: R.append([a + d * t + (u * math.cos(k * 2 * math.pi / n) + w * math.sin(k * 2 * math.pi / n)) * max(r, .0005) for k in range(n)])
    for A, B in zip(R, R[1:]):
        for k in range(n): m.face([A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]], Q)
    if close: m.face(R[0][::-1], [(0, 0)] * n); m.face(R[-1], [(0, 0)] * n)


def cyl(m, a, b, r, n=8): lathe(m, a, b, ((0, r), (1, r)), n)


def bar(m, a, b, w):
    """Уголок решётки: квадратный брус без торцов."""
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); u = d.orthogonal().normalized() * w / 2; v = d.cross(u)
    A = [a + u + v, a - u + v, a - u - v, a + u - v]; B = [p + (b - a) for p in A]
    for k in range(4): m.face([A[k], A[(k + 1) % 4], B[(k + 1) % 4], B[k]], Q)


class Wall:
    """Стена с проёмами. o: левый нижний угол снаружи, u: вправо, n: наружу."""
    def __init__(s, k, o, u, n, W, H, mat="Concrete", inner=0):
        s.k, s.o, s.u, s.n, s.W, s.H, s.mat, s.inner, s.holes = k, Vector(o), Vector(u), Vector(n), W, H, mat, inner, []
    def at(s, x, z, d=0): return s.o + s.u * x + Vector((0, 0, z)) + s.n * d
    def quad(s, m, x0, z0, x1, z1, d=0): m.face([s.at(x0, z0, d), s.at(x1, z0, d), s.at(x1, z1, d), s.at(x0, z1, d)], Q)
    def beam(s, m, x, z, d, w, h, t):
        """Брус на стене: центр (x, z), выступ d от плоскости до оси, размеры w, h, толщина t."""
        c = s.at(x, z, d); ang = math.atan2(s.u.y, s.u.x); box(m, c, (w, t, h), (0, 0, ang))
    def hole(s, x, z, w, h, kind="window", depth=.7): s.holes.append((x - w / 2, z - h / 2, x + w / 2, z + h / 2, kind, depth))
    def done(s):
        m = s.k(s.mat); xs = sorted({0, s.W, *[round(v, 3) for h in s.holes for v in (h[0], h[2])]}); zs = sorted({0, s.H, *[round(v, 3) for h in s.holes for v in (h[1], h[3])]})
        for x0, x1 in zip(xs, xs[1:]):
            run = None
            for z0, z1 in zip(zs, zs[1:]):
                cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
                if any(h[0] < cx < h[2] and h[1] < cz < h[3] for h in s.holes):
                    if run is not None: s.quad(m, x0, run, x1, z0)
                    run = None
                elif run is None: run = z0
            if run is not None: s.quad(m, x0, run, x1, s.H)
        for h in s.holes: s.fill(*h)
    def fill(s, x0, z0, x1, z1, kind, d):
        k, m = s.k, s.k(s.mat); w, h, cx, cz = x1 - x0, z1 - z0, (x0 + x1) / 2, (z0 + z1) / 2
        A = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        for (ax, az), (bx, bz) in zip(A, A[1:] + A[:1]): m.face([s.at(bx, bz), s.at(bx, bz, -d), s.at(ax, az, -d), s.at(ax, az)], Q)  # откос лицом внутрь проёма: наизнанку его не видно, в доме щели
        if kind == "open": return
        if kind == "loggia":
            s.quad(k("Plaster"), x0, z0, x1, z1, -d)
            side = 1 if rng.random() < .5 else -1; wx = cx + side * w * .18
            s.quad(k("Glass"), wx - w * .2, z0 + h * .36, wx + w * .2, z1 - h * .12, -d + .06); dx = cx - side * w * .24
            s.quad(k("Slate" if rng.random() < .5 else "Glass"), dx - w * .13, z0 + .1, dx + w * .13, z1 - h * .12, -d + .06)
            for x, ww in ((wx - w * .2, .22), (wx + w * .2, .22), (wx, .14), (dx - w * .13, .2), (dx + w * .13, .2)): s.beam(k("Wood"), x, z0 + h * .62, -d + .12, ww, h * .54, .18)
            s.beam(k("Wood"), wx, z0 + h * .36, -d + .14, w * .42, .2, .3); s.beam(k("Wood"), cx, z1 - h * .12, -d + .12, w * .8, .2, .18)
            if rng.random() < .78:
                s.beam(k("CorrodedMetal" if rng.random() < .55 else "Plaster"), cx, z0 + h * .2, .02, w, h * .36, .16)
            else:
                for i in range(8): s.beam(k("CorrodedMetal"), x0 + w * (i + .5) / 8, z0 + h * .19, -.05, .12, h * .38, .12)
            s.beam(k("CorrodedMetal"), cx, z0 + h * .39, .02, w, .18, .24); return
        r = rng.random()
        if r < .24: s.quad(k("Slate"), x0, z0, x1, z1, -d)   # выбито
        else: s.quad(k("Glass"), x0, z0, x1, z1, -d + .1)
        t = k("Wood"); n = max(1, round(w / 3.2)); f = -d + .22
        if r < .1: s.beam(t, x0 + w * .2, cz, f, .16, h, .16); return
        for i in range(n + 1): s.beam(t, x0 + w * i / n, cz, f, .26 if i in (0, n) else .18, h, .2)
        for z in (z0 + .1, z1 - .1) + ((z0 + h * .7,) if h > 4 else ()): s.beam(t, cx, z, f, w, .22, .2)
        s.beam(k("CorrodedMetal"), cx, z0 - .06, .14, w + .3, .12, .5)
        if r > .93:
            for i in range(3): s.beam(k("WoodPlanks"), cx, z0 + h * (i + .6) / 3.2, .1, w + .7, .8, .14)


def letters(k, mat, text, c, h, depth=.5, w=0):
    """Буквы вывески стоят на z = c.z, перед -Y, не шире w."""
    cu = bpy.data.curves.new("t", "FONT"); cu.body = text; cu.size = h * 1.38; cu.extrude = depth / 2; cu.align_x = "CENTER"; cu.resolution_u = 2; cu.space_character = 1.12
    o = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); c = Vector(c); m = k(mat)
    X = [v.co.x for v in me.vertices]; q = min(1, w / (max(X) - min(X))) if w else 1; mid = (max(X) + min(X)) / 2
    for f in me.polygons: m.face([c + Vector(((me.vertices[i].co.x - mid) * q, -me.vertices[i].co.z, me.vertices[i].co.y)) for i in f.vertices], [(0, 0)] * len(f.vertices))
    bpy.data.objects.remove(o)


def seams(k, wl, xs, zs):
    for x in xs: wl.beam(k("Rubber"), x, wl.H / 2, .02, .16, wl.H, .08)
    for z in zs: wl.beam(k("Rubber"), wl.W / 2, z, .02, wl.W, .16, .08)


FRONT, BACK, LEFT, RIGHT = ((1, 0, 0), (0, -1, 0)), ((-1, 0, 0), (0, 1, 0)), ((0, -1, 0), (-1, 0, 0)), ((0, 1, 0), (1, 0, 0))
def walls(k, W, D, H, z=0, mat="Concrete", cx=0, cy=0):
    """Четыре стены коробки W x D x H: перед, зад, левый торец, правый торец."""
    x, y = W / 2, D / 2; o = Vector((cx, cy, z))
    return (Wall(k, o + Vector((-x, -y, 0)), *FRONT, W, H, mat), Wall(k, o + Vector((x, y, 0)), *BACK, W, H, mat),
            Wall(k, o + Vector((-x, y, 0)), *LEFT, D, H, mat), Wall(k, o + Vector((x, -y, 0)), *RIGHT, D, H, mat))


def roof(k, W, D, z, h=1.6, cx=0, cy=0, mat="Concrete"):
    m = k(mat); box(k("Slate"), (cx, cy, z + .1), (W, D, .2))
    for s in (-1, 1): box(m, (cx, cy + s * (D / 2 - .3), z + h / 2), (W + .8, .8, h)); box(m, (cx + s * (W / 2 - .3), cy, z + h / 2), (.8, D, h))


def antennas(k, W, D, z, n):
    for _ in range(n):
        x, y, h = rng.uniform(-W * .4, W * .4), rng.uniform(-D * .3, D * .3), rng.uniform(6, 11); bar(k("CorrodedMetal"), (x, y, z), (x + rng.uniform(-.8, .8), y, z + h), .16)
        for i in range(4): bar(k("CorrodedMetal"), (x - 1.6 + i * .2, y, z + h - .6 - i * .8), (x + 1.6 - i * .2, y, z + h - .6 - i * .8), .1)


def panel_house(name, W, D, floors, H, entrances, seed, sides=(True, True)):
    global rng; rng = random.Random(seed); k = K(name); T = floors * H + 3; n = round(W / 9); b = W / n; f, bk, l, r = walls(k, W, D, T)
    for i in range(n):
        for q in range(floors):
            x, z = (i + .5) * b, 3 + (q + .5) * H
            door = q == 0 and i in entrances
            if door: f.hole(x, 3 + 3.4, 4.6, 6.8, "open", 1.2); f.quad(k("Slate"), x - 2.3, 3, x + 2.3, 9.8, -1.2)
            elif i % 3 == 1 and q > 0: f.hole(x, z, b - 1.6, H - 1.4, "loggia", 2.6)
            else: f.hole(x, z + .3, 4.6, 4.6)
            if i in entrances: bk.hole(W - x, z + .3, 3, 4.4)
            elif i % 3 == 0 and q > 0: bk.hole(x, z, b - 1.6, H - 1.4, "loggia", 2.6)
            else: bk.hole(x, z + .3, 4.6, 4.6)
    for wl, on in ((l, sides[0]), (r, sides[1])):
        if on:
            for q in range(floors): wl.hole(D * .5, 3 + (q + .5) * H + .3, 2.6, 4)
    xs, zs = [i * b for i in range(n + 1)], [3 + q * H for q in range(floors + 1)]
    seams(k, f, xs, zs); seams(k, bk, xs, zs); seams(k, l, (0, D / 2 + 4, D), zs); seams(k, r, (0, D / 2 + 4, D), zs)
    for wl in (f, bk, l, r): wl.done()
    for e in entrances:
        x = -W / 2 + (e + .5) * b; box(k("Concrete"), (x, -D / 2 - 3, 10.6), (8, 6.4, .7)); box(k("Concrete"), (x, -D / 2 - 2.6, 1.5), (7, 5.2, 3))
        for q in range(3): box(k("Concrete"), (x, -D / 2 - 5.8 - q * 1.2, 1.1 - q * .75), (7, 1.3, .75 + (1.1 - q * .75)))
        for s in (-1, 1): bar(k("CorrodedMetal"), (x + s * 3.6, -D / 2 - 5.6, 3), (x + s * 3.6, -D / 2 - 5.6, 10.4), .3)
    roof(k, W, D, T); antennas(k, W, D, T, 5)
    for e in entrances: x = -W / 2 + (e + .5) * b; box(k("Concrete"), (x, 1, T + 3.6), (9, 8, 7)); box(k("Slate"), (x, -3.06, T + 3.2), (3, .2, 5.6))
    k.done()


if PART == "city":
    panel_house("Slab9A", 108, 26, 9, 9, (2, 6, 10), 3)
    panel_house("Slab9B", 72, 26, 9, 9, (2, 5), 8)
    # шестнадцатиэтажка с гербом
    rng = random.Random(16); k = K("Tower16"); W, D, H, F = 54, 34, 8.6, 16; T = F * H + 3; f, bk, l, r = walls(k, W, D, T); n = 6; b = W / n
    for q in range(F):
        for i in range(n):
            z = 3 + (q + .5) * H
            if q == 0 and i in (2, 3): continue
            if i in (0, 5) and q: f.hole((i + .5) * b, z, b - 1.4, H - 1.4, "loggia", 2.6); bk.hole((i + .5) * b, z, b - 1.4, H - 1.4, "loggia", 2.6)
            else: f.hole((i + .5) * b, z + .2, 4.4, 4.4); bk.hole((i + .5) * b, z + .2, 4.4, 4.4)
        for wl in (l, r):
            wl.hole(D * .22, 3 + (q + .5) * H + .2, 3.4, 4.2); wl.hole(D * .78, 3 + (q + .5) * H + .2, 3.4, 4.2)
    f.hole(W / 2, 3 + 3.6, 9, 7.2, "open", 1.4); f.quad(k("Slate"), W / 2 - 4.5, 3, W / 2 + 4.5, 10.2, -1.4)
    zs = [3 + q * H for q in range(F + 1)]; seams(k, f, [i * b for i in range(n + 1)], zs); seams(k, bk, [i * b for i in range(n + 1)], zs); seams(k, l, (0, D / 2, D), zs); seams(k, r, (0, D / 2, D), zs)
    for wl in (f, bk, l, r): wl.done()
    box(k("Concrete"), (0, -D / 2 - 4, 11.2), (18, 8, .8)); box(k("Concrete"), (0, -D / 2 - 3.5, 1.5), (16, 7, 3)); box(k("Concrete"), (0, -D / 2 - 7.8, .7), (16, 2, 1.4))
    for s in (-1, 1): box(k("Concrete"), (s * 7.8, -D / 2 - 7, 5.5), (.9, .9, 11))
    roof(k, W, D, T); box(k("Concrete"), (0, 3, T + 4), (22, 14, 8)); antennas(k, W, D, T, 5)
    # герб на решётке: венок, серп и молот, звезда
    m = k("CorrodedMetal"); z0 = T + 1
    for x in (-10, -5, 0, 5, 10): bar(m, (x, -D / 2 + 2, z0), (x, -D / 2 + 2, z0 + 20), .3); bar(m, (x, -D / 2 + 2, z0 + 14), (x, -D / 2 + 8, z0), .24)
    for z in (4, 10, 16): bar(m, (-10, -D / 2 + 2, z0 + z), (10, -D / 2 + 2, z0 + z), .24)
    y, cz, g = -D / 2 + 1.2, z0 + 11, k("Metal")
    for s in (-1, 1):
        for i in range(15):
            t = -math.pi / 2 + s * (.25 + i * .165); c = Vector((math.cos(t) * 8.6, y, cz + math.sin(t) * 8.6)); box(g, c, (3.1, .35, 1.1), (0, -t - s * .9, 0)); box(g, c * 1 + Vector((-math.cos(t) * .9, 0, -math.sin(t) * .9)), (2.4, .35, .8), (0, -t + s * .5, 0))
    S = [Vector((math.sin(i * math.pi / 5) * (2 if i % 2 == 0 else .8), y - .2, cz + 9.4 + math.cos(i * math.pi / 5) * (2 if i % 2 == 0 else .8))) for i in range(10)]
    for i in range(10): g.face([Vector((0, y - .5, cz + 9.4)), S[(i + 1) % 10], S[i]], [(0, 0)] * 3)
    A = [(Vector((math.cos(t) * a - .4, y, cz + math.sin(t) * a))) for a in (3.6, 2.7) for t in [(-.75 + i * .19) * math.pi for i in range(9)]]
    for i in range(8): g.face([A[i], A[i + 1], A[i + 10], A[i + 9]], Q)
    box(g, (-3.4, y, cz - 3), (2.8, .3, .7), (0, -.75, 0)); box(g, (.3, y - .1, cz - .4), (.7, .3, 7), (0, .75, 0)); box(g, (-2.1, y - .1, cz + 2.1), (3.2, .4, 1.6), (0, .75 - math.pi / 2 + math.pi / 2, 0)); k.done()

    # Дворец культуры «Энергетик»: стеклянный фасад, ребристый козырёк, зал открыт
    rng = random.Random(22); k = K("Palace"); W, D, H = 84, 52, 30; f, bk, l, r = walls(k, W, D, H, mat="Plaster")
    for i in range(12):
        x = 3.5 + 7 * i
        if i in (5, 6): f.hole(x, 5.5, 6, 9, "open", 1)
        else: f.hole(x, 5.5, 6.2, 9, "open" if i in (2, 9) else "window", 1)
        f.hole(x, 18.5, 6.2, 13, "window", 1)
    for i in range(5): l.hole(6 + 10 * i, 20, 4, 9); r.hole(6 + 10 * i, 20, 4, 9)
    for i in range(6): bk.hole(9 + 13 * i, 18, 4, 6)
    bk.hole(12, 4.5, 6, 9, "open", 1)
    for wl in (f, bk, l, r): wl.done()
    for i in range(13): box(k("Concrete"), (-42 + 7 * i, -D / 2 - 5, 13), (1.1, 1.4, 26))
    box(k("Concrete"), (0, -D / 2 - 3, 27.6), (90, 8, 5.2)); box(k("Concrete"), (0, -D / 2 - 3.4, 11.6), (88, 6.6, .7))
    for i in range(45): box(k("Plaster"), (-44 + 2 * i, -D / 2 - 7.2, 27.6), (.7, .5, 5))
    for i in range(4): box(k("Concrete"), (0, -D / 2 - 7 - i * 1.4, .75 - i * .2), (92, 1.6 if i else 12, 1.5 - i * .4))
    roof(k, W, D, H); box(k("Concrete"), (0, 14, H + 6), (52, 22, 12)); box(k("Slate"), (0, 14, H + 12.1), (52, 22, .3))
    for i in range(27): box(k("Plaster"), (-26 + 2 * i, 2.8, H + 6), (.6, .4, 12))
    for x in range(-30, 31, 10): bar(k("CorrodedMetal"), (x, -D / 2 - 5, 30.2), (x, -D / 2 - 5, 36.6), .25); bar(k("CorrodedMetal"), (x, -D / 2 - 5, 35), (x, -D / 2 - 1, 30.2), .2)
    for z in (30.9, 34.6): bar(k("CorrodedMetal"), (-34, -D / 2 - 5, z), (34, -D / 2 - 5, z), .22)
    letters(k, "Metal", "ЭНЕРГЕТИК", (0, -D / 2 - 5.4, 30.6), 5.4, .7, 62); k.done()

    # гостиница «Полесье»
    rng = random.Random(31); k = K("Hotel"); W, D, F, H = 72, 24, 7, 8.4; T = 12 + F * H + 11; f, bk, l, r = walls(k, W, D, T); n = 12; b = W / n
    for i in range(n):
        for q in range(F):
            for wl in (f, bk): wl.hole((i + .5) * b, 12 + (q + .5) * H, 4.7, 5.4)
        f.hole((i + .5) * b, 6, 5, 8.6, "open" if i in (5, 6) else "window", 1); bk.hole((i + .5) * b, 6.5, 4, 5)
        for wl in (f, bk): wl.hole((i + .5) * b, T - 5.4, 5.3, 7.4, "window", 2)
    for q in range(F): l.hole(D / 2, 12 + (q + .5) * H, 3, 5.4); r.hole(D / 2, 12 + (q + .5) * H, 3, 5.4)
    for wl in (f, bk, l, r): wl.done()
    for i in range(n + 1):
        for s in (-1, 1): box(k("Plaster"), (-W / 2 + i * b, s * (D / 2 + .35), T / 2 + 5), (.8, .8, T - 11))
    for z in (11.6, T - 10.2, T - .6): box(k("Concrete"), (0, 0, z), (W + 2.4, D + 2.4, 1.1))
    box(k("Concrete"), (0, -D / 2 - 8, 11), (34, 16, 1)); box(k("Concrete"), (0, -D / 2 - 7, .5), (36, 14, 1))
    for x in (-15, -5, 5, 15): box(k("Concrete"), (x, -D / 2 - 14.6, 5.8), (1.1, 1.1, 10))
    roof(k, W, D, T); box(k("Concrete"), (18, 0, T + 4), (14, 12, 8)); antennas(k, W, D, T, 3)
    for x in range(-24, 13, 6): bar(k("CorrodedMetal"), (x, -8, T), (x, -8, T + 9), .25); bar(k("CorrodedMetal"), (x, -8, T + 7), (x, -3, T), .2)
    for z in (2.4, 7.6): bar(k("CorrodedMetal"), (-26, -8, T + z), (14, -8, T + z), .22)
    letters(k, "Metal", "ПОЛЕСЬЕ", (-6, -8.4, T + 2), 6, .7, 38); k.done()

    # универмаг: витрины и навес
    rng = random.Random(44); k = K("Store"); W, D, H = 90, 40, 24; f, bk, l, r = walls(k, W, D, H)
    for i in range(10):
        x = 4.5 + 9 * i; f.hole(x, 5.6, 8, 9.2, "open" if i in (1, 4, 5, 8) else "window", .9); f.hole(x, 17.4, 8, 7.4, "window", .9)
        if i % 2: bk.hole(x, 17, 5, 4)
    bk.hole(13.5, 4.5, 6, 9, "open", 1)
    for i in range(4): l.hole(5 + 10 * i, 17, 6, 5); r.hole(5 + 10 * i, 17, 6, 5)
    for wl in (f, bk, l, r): wl.done()
    box(k("Concrete"), (0, -D / 2 - 5, 11.6), (92, 10, 1)); box(k("CorrodedMetal"), (0, -D / 2 - 10, 11.6), (92, .4, 1.8)); box(k("Concrete"), (0, -D / 2 - 5, .3), (92, 11, .6))
    for i in range(11): cyl(k("Concrete"), (-45 + 9 * i, -D / 2 - 9, 0), (-45 + 9 * i, -D / 2 - 9, 11.2), .55, 10)
    roof(k, W, D, H, 2.4); letters(k, "Metal", "УНИВЕРМАГ", (-14, -D / 2 - .5, 21.6), 3.2, .5, 46); letters(k, "Metal", "ПРОДУКТЫ", (30, -D / 2 - .5, 21.6), 2.4, .4, 24); k.done()

    # школа / АБК станции: три этажа с лентами окон
    rng = random.Random(51); k = K("School"); W, D, F, H = 96, 24, 3, 10; T = 33; f, bk, l, r = walls(k, W, D, T); n = 12; b = W / n
    for i in range(n):
        for q in range(F):
            if not (q == 0 and i in (5, 6)): f.hole((i + .5) * b, 3 + (q + .5) * H + .4, 6.6, 5.6)
            bk.hole((i + .5) * b, 3 + (q + .5) * H + .4, 6.6, 5.6)
    f.hole(W / 2, 3 + 3.8, 9, 7.6, "open", 1.4); f.quad(k("Slate"), W / 2 - 4.5, 3, W / 2 + 4.5, 10.6, -1.4)
    for q in range(F): l.hole(D / 2, 3 + (q + .5) * H, 3, 5); r.hole(D / 2, 3 + (q + .5) * H, 3, 5)
    seams(k, f, [i * b * 2 for i in range(7)], (3, 13, 23)); seams(k, bk, [i * b * 2 for i in range(7)], (3, 13, 23))
    for wl in (f, bk, l, r): wl.done()
    box(k("Concrete"), (0, -D / 2 - 4, 11.4), (22, 8, .8)); box(k("Concrete"), (0, -D / 2 - 3.5, 1.5), (20, 7, 3)); box(k("Concrete"), (0, -D / 2 - 7.8, .7), (20, 2, 1.4))
    for s in (-1, 1): box(k("Concrete"), (s * 9.6, -D / 2 - 7, 5.6), (.9, .9, 11))
    roof(k, W, D, T); antennas(k, W, D, T, 2); k.done()

if PART == "park":
    k = K("Lamp"); m = k("Concrete"); lathe(m, (0, 0, 0), (0, 0, 20), ((0, .55), (.06, .5), (1, .28)), 10); bar(k("CorrodedMetal"), (0, 0, 19.6), (0, -4.6, 21.4), .24); box(k("Metal"), (0, -5.6, 21.6), (1.1, 2.6, .5), (-.2, 0, 0)); box(k("Glass"), (0, -5.6, 21.3), (.8, 2, .2), (-.2, 0, 0)); k.done()
    k = K("Bench")
    for s in (-1, 1): box(k("Concrete"), (s * 2.4, 0, .8), (.6, 1.9, 1.6))
    for i in range(4): box(k("WoodPlanks"), (0, -.75 + i * .5, 1.7), (6.4, .42, .2), (0, 0, rng.uniform(-.02, .02)))
    for i in range(2): box(k("WoodPlanks"), (0, 1.05, 2.5 + i * .7), (6.4, .16, .5), (-.12, 0, rng.uniform(-.02, .02)))
    k.done()
    k = K("Phone"); g = k("CorrodedMetal")   # телефонная будка
    for x in (-1.6, 1.6):
        for y in (-1.6, 1.6): box(g, (x, y, 4), (.24, .24, 8))
    box(g, (0, 0, 8.1), (3.8, 3.8, .5)); box(g, (0, 0, .15), (3.6, 3.6, .3)); box(k("Metal"), (.2, 1.3, 4.6), (1.5, .7, 2.2)); box(k("Rubber"), (-.75, .9, 4.8), (.35, .4, 1.4))
    for z in (2.2, 5.2):
        for x in (-1.6, 1.6): box(g, (x, 0, z), (.16, 3.2, .16))
        box(g, (0, 1.6, z), (3.2, .16, .16))
    for x in (-1.6, 1.6): box(k("Glass"), (x, 0, 3.8), (.08, 3, 2.8))
    letters(k, "Metal", "ТЕЛЕФОН", (0, -1.95, 7.95), .5, .1, 3.2); k.done()
    k = K("Kiosk"); g = k("CorrodedMetal"); box(g, (0, 0, 1.6), (9, 7, 3.2)); box(g, (0, 0, 8.4), (11, 9, .8)); box(k("Metal"), (0, 0, 7.4), (9.2, 7.2, 1.4))
    for x in (-4.4, -1.5, 1.5, 4.4):
        for y in (-3.4, 3.4): box(g, (x, y, 5), (.26, .26, 4))
    box(k("Glass"), (-2.9, -3.4, 5), (2.8, .1, 3.8)); box(k("Glass"), (2.9, -3.4, 5), (2.8, .1, 3.8)); box(k("Glass"), (4.4, 0, 5), (.1, 6.6, 3.8)); box(k("Slate"), (0, 3.3, 5), (8.6, .1, 3.8)); box(k("WoodPlanks"), (0, -3.9, 3.4), (8.6, 1.4, .2))
    letters(k, "Plaster", "СОЮЗПЕЧАТЬ", (0, -3.75, 7), 1, .15, 8.4); k.done()
    k = K("Stop"); g = k("Concrete"); box(g, (0, 3.6, 5), (22, .8, 10)); box(g, (0, 0, 10.4), (24, 10, .8), (.05, 0, 0)); box(g, (0, 0, .25), (24, 10, .5))   # остановка
    for x in (-10.6, 10.6): box(g, (x, .8, 5), (.8, 5.6, 10))
    box(k("WoodPlanks"), (0, 2.4, 2.2), (17, 1.6, .25)); 
    for x in (-7, 0, 7): box(g, (x, 2.4, 1.2), (.6, 1.3, 1.9))
    letters(k, "Metal", "ПРОСПЕКТ ЛЕНИНА", (0, -5.2, 10.9), 1.3, .2, 20); k.done()
    k = K("Bus"); rng = random.Random(7); b = k("Metal"); L, W, H = 32, 8.4, 8.4   # автобус вдоль Y, кабина в -Y
    for x, n_ in ((-W / 2, (-1, 0, 0)), (W / 2, (1, 0, 0))):
        wl = Wall(k, (x, L / 2 if x < 0 else -L / 2, 1.5), (0, -1 if x < 0 else 1, 0), n_, L, H, "Metal")
        for i in range(6): wl.hole(3.4 + i * 5, 5.6, 4.2, 3, "window", .25)
        wl.done()
    for y, u, n_ in ((-L / 2, (1, 0, 0), (0, -1, 0)), (L / 2, (-1, 0, 0), (0, 1, 0))):
        wl = Wall(k, (-W / 2 if y < 0 else W / 2, y, 1.5), u, n_, W, H, "Metal"); wl.hole(W / 2, 5.4, 7, 3.8, "window", .25); wl.done()
    box(b, (0, 0, 10), (W - .3, L - .4, .5)); box(b, (0, 0, 9.8), (W, L, .3)); box(k("CorrodedMetal"), (0, 0, 1.6), (W - .2, L - .2, .3)); box(k("Plaster"), (0, 0, 4), (W + .12, L + .12, .9), skip=(0, 1))
    for y in (-L / 2 - .25, L / 2 + .25): box(k("CorrodedMetal"), (0, y, 2.2), (W + .2, .5, .7))
    for x in (-3.7, 3.7):
        for y in (-10, 9): lathe(k("Rubber"), (x - .45, y, 1.4), (x + .45, y, 1.4), ((0, 1.2), (.15, 1.5), (.85, 1.5), (1, 1.2)), 18); lathe(k("CorrodedMetal"), (x - .5, y, 1.4), (x + .5, y, 1.4), ((0, .7), (1, .7)), 12)
    k.done()
    # автодром: навес на стойках и машинки
    k = K("Autodrom"); g = k("CorrodedMetal"); W, D = 54, 34; box(k("DiamondPlate"), (0, 0, .5), (W, D, .4)); box(k("Concrete"), (0, 0, .15), (W + 2, D + 2, .3)); box(k("Rubber"), (0, 0, 1.1), (W + .6, D + .6, .9), skip=(0, 1))
    for x in range(-27, 28, 9):
        for y in (-17, 17): bar(g, (x, y, 0), (x, y, 13), .5)
        bar(g, (x, -18.6, 13), (x, 18.6, 13), .45); bar(g, (x, -17, 13), (x, 0, 16), .3); bar(g, (x, 17, 13), (x, 0, 16), .3)
        for y in range(-15, 16, 5): bar(g, (x, y, 13), (x, y + (2.5 if y < 0 else -2.5), 16 - abs(y) / 17 * 3 + .4), .16)
    for y in (-18.6, -12, -6, 0, 6, 12, 18.6): bar(g, (-28, y, 13.2), (28, y, 13.2), .3)
    for i in range(20):
        if rng.random() < .72: x = -27 + 2.8 * i; box(k("Metal"), (x, rng.choice((-9, 9)), 14.9 + rng.uniform(-.1, .1)), (2.7, 17, .12), (rng.choice((0, 0)), rng.uniform(-.03, .03), 0))
    k.done()
    k = K("Bumper"); m = k("Plastic"); R = []   # машинка автодрома, нос в -Y
    for t, s, z in ((0, 1, .5), (1, 1.06, 1.1), (2, 1, 1.6), (3, .82, 1.9)): R.append([Vector((math.copysign(abs(math.cos(a)) ** .7, math.cos(a)) * 1.9 * s, math.copysign(abs(math.sin(a)) ** .7, math.sin(a)) * 2.9 * s, z)) for a in [i / 20 * 6.2832 for i in range(20)]])
    for A, B in zip(R, R[1:]):
        for i in range(20): m.face([A[i], A[(i + 1) % 20], B[(i + 1) % 20], B[i]], Q)
    m.face(R[-1], [(0, 0)] * 20); lathe(k("Rubber"), (0, 0, .35), (0, 0, .95), ((0, 2.5), (.5, 2.75), (1, 2.5)), 20); box(k("Rubber"), (0, 1.3, 2.4), (2.6, .5, 1.8), (-.2, 0, 0)); box(k("Rubber"), (0, .3, 1.98), (2.6, 1.6, .3))
    bar(k("Metal"), (0, -1.2, 1.8), (0, -.6, 2.9), .14); lathe(k("Metal"), (0, -.55, 2.9), (0, -.5, 3), ((0, .6), (1, .6)), 14); bar(k("CorrodedMetal"), (0, 2.4, 1.6), (0, 2.6, 8.6), .14); k.done()
    k = K("SwingBoats"); g = k("CorrodedMetal")   # качели-лодочки
    for x in (-9, -3, 3, 9): bar(g, (x, -4, 0), (x, 0, 13), .4); bar(g, (x, 4, 0), (x, 0, 13), .4); bar(g, (x, -2, 6.5), (x, 2, 6.5), .24)
    bar(g, (-9.4, 0, 13), (9.4, 0, 13), .5)
    for i, x in enumerate((-6, 0, 6)):
        a = (.28, -.1, .5)[i]; R_ = Matrix.Rotation(a, 3, "X"); P = lambda *v: Vector((x, 0, 13)) + R_ @ Vector(v)
        for sx in (-1.4, 1.4):
            for sy in (-2, 2): bar(g, P(sx, 0, 0), P(sx, sy, -9.4), .14)
        c = P(0, 0, -10.2); m = k("Plastic"); box(m, c, (3, 6, .3), (a, 0, 0))
        for s in (-1, 1): box(m, P(s * 1.5, 0, -9.6), (.2, 6.4, 1.4), (a, 0, 0)); box(m, P(0, s * 3.4, -9.1), (3, .2, 2.2), (a + s * .5, 0, 0)); box(k("WoodPlanks"), P(0, s * 2, -9.5), (2.8, 1, .2), (a, 0, 0))
    k.done()
    k = K("Slogan"); g = k("CorrodedMetal")   # лозунг на крыше
    letters(k, "Metal", "ХАЙ БУДЕ АТОМ РОБІТНИКОМ,", (-2, -.4, 9.4), 4.6, .5, 80); letters(k, "Metal", "А НЕ СОЛДАТОМ!", (0, -.4, 2.6), 4.6, .5, 48)
    for i in range(17): x = -40 + 5 * i; bar(g, (x, 0, 0), (x, 0, 15), .25); bar(g, (x, 0, 12), (x, 6, 0), .2)
    for z in (2.5, 7.3, 9.3, 14.2): bar(g, (-41, 0, z), (41, 0, z), .22)
    k.done()
    k = K("Stele"); m = k("Concrete")   # стела «Припять 1970»
    box(m, (0, 0, .8), (44, 8, 1.6)); letters(k, "Concrete", "ПРИПЯТЬ", (4, -.6, 1.6), 9, 2.4, 32); letters(k, "Metal", "1970", (-13, -1.4, 12), 3, .5, 9); box(m, (-19, 0, 8), (2.4, 4, 14)); k.done()
    k = K("NppSign"); m = k("Concrete"); box(m, (0, 0, .8), (70, 7, 1.6)); box(m, (0, 0, 7), (66, 2, 11)); letters(k, "Metal", "ЧЕРНОБЫЛЬСКАЯ", (4, -1.3, 8), 3.4, .5, 46); letters(k, "Metal", "АТОМНАЯ ЭЛЕКТРОСТАНЦИЯ", (4, -1.3, 3), 2.6, .5, 50)
    for a in (0, 1.047, 2.094):
        for i in range(24): t, u = i / 24 * 6.2832, (i + 1) / 24 * 6.2832; p = lambda q: Vector((-27 + math.cos(q) * 4.4 * math.cos(a) - math.sin(q) * 1.5 * math.sin(a), -1.3, 7 + math.cos(q) * 4.4 * math.sin(a) + math.sin(q) * 1.5 * math.cos(a))); bar(k("Metal"), p(t), p(u), .32)
    k.done()

if PART == "npp":
    # саркофаг: каскадная и контрфорсная стены, трубный накат кровли. 150 x 90, пролом в центре x = 0 у передней стены y = -40
    k = K("Sarc"); c, g, s = k("Concrete"), k("CorrodedMetal"), k("Metal")
    for i, (x0, x1, y0, h) in enumerate(((-86, -62, -30, 30), (-66, -40, -35, 48), (-44, -14, -38, 66), (14, 40, -38, 66), (-14, 14, -36, 66))):
        z0 = 28 if i == 4 else 0
        box(c, ((x0 + x1) / 2, (y0 + 44) / 2, (h + z0) / 2), (x1 - x0, 44 - y0, h - z0))
        for z in range(z0 + 6, h, 6): box(k("Rubber"), ((x0 + x1) / 2, y0 - .04, z), (x1 - x0, .12, .2))
        n = max(2, round((x1 - x0) / 6))
        for j in range(n + 1): box(c, (x0 + (x1 - x0) * j / n, y0 - .5, (h + z0) / 2), (1.1, 1.6, h - z0))
        box(g, ((x0 + x1) / 2, y0 + 2, h + .6), (x1 - x0 + 1, 5, 1.2))
    for x in (-34, -24, 24, 34):   # контрфорсы
        m = c; P = [Vector((x + sx * 1.6, y, z)) for sx in (-1, 1) for y, z in ((-38, 0), (-50, 0), (-43, 34), (-38, 58))]; m.face([P[3], P[2], P[1], P[0]], Q); m.face(P[4:], Q)
        for a, b_ in ((1, 2), (2, 3)): m.face([P[a], P[b_], P[b_ + 4], P[a + 4]][::-1], Q); m.face([P[a], P[b_], P[b_ + 4], P[a + 4]], Q)
    box(c, (0, 8, 78), (88, 66, 26)); W2 = Wall(k, (-44, -25, 66), (1, 0, 0), (0, -1, 0), 88, 26, "Metal")
    for i in range(22): box(s, (-42 + 4 * i, -25.5, 79), (3.7, .5, 25), (0, 0, 0), .06)   # щиты фронтона
    for i in range(6): box(g, (-36 + i * 14.4, -26, 80), (.8, 1, 26))
    for z in (72, 86): box(g, (0, -26, z), (88, 1, .8))
    for i in range(30): x = -43.5 + 3 * i; cyl(s, (x, -28, 93), (x, 10, 108), 1.35, 8); cyl(s, (x, 10, 108), (x, 43, 95), 1.35, 8)   # трубный накат
    for x in (-44.6, 44.6):
        for a, b_, d in (((x, -27, 91), (x, 10, 91), (x, 10, 106)), ((x, 10, 91), (x, 42, 91), (x, 10, 106))): s.face([Vector(a), Vector(b_), Vector(d)], [(0, 0)] * 3); s.face([Vector(d), Vector(b_), Vector(a)], [(0, 0)] * 3)
    cyl(g, (-50, 10, 110), (50, 10, 110), 1.6, 10); box(c, (52, 4, 45), (26, 78, 90)); box(g, (52, 4, 91), (28, 80, 2)); box(c, (52, 10, 98), (18, 40, 14))
    for i in range(5): box(c, (41 + i * 5.5, -35.6, 45), (1.2, 1.4, 90))
    for i in range(6):   # пояс щитов на восточной стене
        for j in range(3): box(g, (43.6 + j * 8, -35.6, 12 + i * 13), (5, .5, 8), (0, rng.uniform(-.02, .02), 0))
    for i in range(16): box(c, (rng.uniform(-70, 40), rng.uniform(-54, -44), .6), (rng.uniform(2, 6), rng.uniform(1, 4), rng.uniform(.6, 2)), (rng.uniform(-.3, .3), rng.uniform(-.3, .3), rng.uniform(0, 3)), .2)
    k.done(.4)
    # вентиляционная труба ВТ-2 в решётке: 24 x 24, 170
    k = K("Stack"); n = 28; H = 170; rad = lambda z: 7.4 if z < 20 else 5.2 + 2.2 * max(0, 1 - (z - 20) / 26)
    for i in range(17):
        z0, z1 = i * 10, i * 10 + 10; lathe(k("Plaster" if i in (8, 9, 12, 13, 16) else "Metal"), (0, 0, z0), (0, 0, z1), ((0, rad(z0)), (.985, rad(z1)), (1, rad(z1) + .25)), n, False)
    g = k("CorrodedMetal"); lathe(k("Slate"), (0, 0, 169), (0, 0, 169.2), ((0, 5), (1, 5)), 20); hw = lambda z: 11.5 - z / H * 3.2
    C4 = ((-1, -1), (1, -1), (1, 1), (-1, 1)); lv = list(range(0, 145, 12))
    for a, b_ in zip(lv, lv[1:]):
        for q in range(4):
            p, r_ = C4[q], C4[(q + 1) % 4]; f = lambda c_, z: Vector((c_[0] * hw(z), c_[1] * hw(z), z)); cyl(g, f(p, a), f(p, b_), .42, 6); bar(g, f(p, a), f(r_, b_), .3); bar(g, f(r_, a), f(p, b_), .3); bar(g, f(p, b_), f(r_, b_), .4)
    for z in (36, 60, 84, 108, 132, 158):
        R = rad(z) + 3; lathe(g, (0, 0, z), (0, 0, z + .3), ((0, R), (1, R)), 20)
        for i in range(16): t, u = i / 16 * 6.2832, (i + 1) / 16 * 6.2832; A, B = Vector((math.cos(t) * R, math.sin(t) * R, z)), Vector((math.cos(u) * R, math.sin(u) * R, z)); bar(g, A, A + Vector((0, 0, 3)), .16); bar(g, A + Vector((0, 0, 3)), B + Vector((0, 0, 3)), .16)
    for s_ in (-.7, .7): bar(g, (s_, -rad(60) - .6, 20), (s_, -5.9, 168), .14)
    k.done()
    # третий блок: 100 x 84
    rng = random.Random(3); k = K("Unit3"); f, bk, l, r = walls(k, 100, 84, 52)
    for i in range(10):
        f.hole(5 + 10 * i, 40, 7, 9); f.hole(5 + 10 * i, 12, 5, 6)
        for q in (0, 1): f.beam(k("Plaster"), 5 + 10 * i, 25.5, .2, 9.4, 11, .4)
    for wl in (f, bk, l, r):
        for x in range(0, int(wl.W) + 1, 10): wl.beam(k("Concrete"), min(max(x, .6), wl.W - .6), 26, .5, 1.2, 52, 1)
        wl.done()
    roof(k, 100, 84, 52); f, bk, l, r = walls(k, 72, 58, 40, 52, "Plaster", 6, 4)
    for wl in (f, bk, l, r):
        for x in range(0, int(wl.W) + 1, 6): wl.beam(k("Concrete"), min(max(x, .4), wl.W - .4), 20, .3, .7, 40, .6)
        for z in (10, 20, 30): wl.beam(k("Rubber"), wl.W / 2, z, .04, wl.W, .2, .1)
        wl.done()
    roof(k, 72, 58, 92, 2, 6, 4); box(k("Concrete"), (-10, 6, 99), (24, 30, 14)); box(k("Slate"), (-10, 6, 106.1), (24, 30, .3))
    for i in range(5): lathe(k("Metal"), (22 + i * 4, -12, 92), (22 + i * 4, -12, 99), ((0, 1), (.8, 1), (.82, 1.6), (1, 1.6)), 10)
    for i in range(9): bar(k("CorrodedMetal"), (-52, -30 + i * 7, 5 + i * 5.6), (-52, -23 + i * 7, 10.6 + i * 5.6), .5)
    k.done()
    # пролёт машинного зала: 60 x 56 x 46
    k = K("Turbohall"); f, bk, l, r = walls(k, 60, 56, 46)
    for wl in (f, bk):
        for i in range(6): wl.hole(5 + 10 * i, 32, 8.4, 16, "window", .8); wl.hole(5 + 10 * i, 9, 6, 6)
        for i in range(7): wl.beam(k("Concrete"), min(max(10 * i, .6), 59.4), 23, .6, 1.3, 46, 1.2)
        wl.beam(k("Concrete"), 30, 44.4, .5, 60, 2, 1)
        wl.done()
    m = k("CorrodedMetal"); 
    for sy in (-1, 1): m.face([Vector((-30 * sy, sy * 28.6, 46)), Vector((30 * sy, sy * 28.6, 46)), Vector((30 * sy, 0, 52)), Vector((-30 * sy, 0, 52))][::1 if sy < 0 else 1], Q)
    box(k("Metal"), (0, 0, 54), (58, 12, 5)); box(m, (0, 0, 57), (60, 14, .8)); box(k("Concrete"), (0, 0, 46.2), (60, 56, .6)); 
    for i in range(8): box(k("Glass"), (-26 + i * 7.4, -6.1, 54), (6, .2, 3.4)); box(k("Glass"), (-26 + i * 7.4, 6.1, 54), (6, .2, 3.4))
    k.done()
    # недостроенная градирня: R 46 внизу, 96 высотой
    rng = random.Random(9); k = K("Cooling"); n, L = 48, 12; prof = lambda t: 46 - 34 * t + 21 * t * t; c = k("Concrete"); top = [84 + 10 * mnoise.noise(Vector((math.cos(j / n * 6.2832) * 2, math.sin(j / n * 6.2832) * 2, 0))) + rng.uniform(-4, 4) for j in range(n)]
    for side, d in ((0, 0), (1, -1.6)):
        g_ = [[Vector((math.cos(j / n * 6.2832) * (prof(i / L) + d), math.sin(j / n * 6.2832) * (prof(i / L) + d), 12 + (top[j % n] - 12) * i / L)) for j in range(n)] for i in range(L + 1)]
        for A, B in zip(g_, g_[1:]):
            for j in range(n): q = [A[j], A[(j + 1) % n], B[(j + 1) % n], B[j]]; c.face(q if side == 0 else q[::-1], Q)
        if side: 
            for j in range(n): c.face([O[-1][j], O[-1][(j + 1) % n], g_[-1][(j + 1) % n], g_[-1][j]], Q); c.face([g_[0][j], g_[0][(j + 1) % n], O[0][(j + 1) % n], O[0][j]], Q)
        O = g_
    for j in range(n): 
        a, b_ = j / n * 6.2832, (j + 1) / n * 6.2832; p = lambda t, r_, z: Vector((math.cos(t) * r_, math.sin(t) * r_, z))
        if j not in (34, 35, 36, 37): bar(c, p(a, 48, 0), p(b_, 45.4, 12.4), 1.5); bar(c, p(b_, 48, 0), p(a, 45.4, 12.4), 1.5)   # вход со стороны фасада
        for q in range(4): bar(k("CorrodedMetal"), p(a, prof(1) - .8, top[j] - 1), p(a + q * .02, prof(1) - .8, top[j] + 2.5 + q), .14)
    k.done(.8)
    # опора ЛЭП, траверсы вдоль X
    k = K("Pylon"); g = k("CorrodedMetal"); H = 92; hw = lambda z: 8.4 * (1 - z / 60) + 1.6 if z < 60 else 1.6; lv = [0, 15, 28, 39, 49, 57, 63, 70, 77, 84, 92]
    for a, b_ in zip(lv, lv[1:]):
        for q in range(4): p, r_ = C4[q], C4[(q + 1) % 4]; f = lambda c_, z: Vector((c_[0] * hw(z), c_[1] * hw(z), z)); bar(g, f(p, a), f(p, b_), .55); bar(g, f(p, a), f(r_, b_), .3); bar(g, f(r_, a), f(p, b_), .3); bar(g, f(p, b_), f(r_, b_), .3)
    for z, w in ((63, 20), (74, 26), (85, 17)):
        for s_ in (-1, 1):
            tip = Vector((s_ * w, 0, z + 1.4))
            for y in (-1.6, 1.6): bar(g, (s_ * 1.6, y, z), tip, .4); bar(g, (s_ * 1.6, y, z + 4), tip, .35)
            for i in range(1, 5): t = i / 5; A = Vector((s_ * 1.6, -1.6, z)).lerp(tip, t); B = Vector((s_ * 1.6, 1.6, z)).lerp(tip, t); C_ = Vector((s_ * 1.6, -1.6, z + 4)).lerp(tip, t); bar(g, A, B, .2); bar(g, A, C_, .2)
            for i in range(7): lathe(k("Glass"), tip + Vector((0, 0, -.6 - i * .75)), tip + Vector((0, 0, -1 - i * .75)), ((0, .2), (.5, .65), (1, .2)), 8)
            bar(g, tip, tip + Vector((0, 0, -6)), .1)
    k.done()
    # секция забора ПО-2 с ромбами 10 x 9
    k = K("Fence"); c = k("Concrete"); box(c, (0, 0, 4.8), (9.8, .5, 8.8)); box(c, (0, 0, .5), (3, 2, 1.2))
    for i in range(6):
        for j in range(5):
            x, z = -4 + i * 1.6, 1.8 + j * 1.55
            for s_ in (-1, 1): P = [Vector((x, s_ * .25, z - .72)), Vector((x + .74, s_ * .25, z)), Vector((x, s_ * .25, z + .72)), Vector((x - .74, s_ * .25, z))]; A = Vector((x, s_ * .5, z)); [c.face([P[q], P[(q + 1) % 4], A] if s_ < 0 else [P[(q + 1) % 4], P[q], A], [(0, 0)] * 3) for q in range(4)]
    k.done(.1)

C4 = ((-1, -1), (1, -1), (1, 1), (-1, 1))
if PART == "wild":
    # секция антенны «Дуга»: мачта слева, пролёт 60, высота 112, вибраторы смотрят в -Y
    def mast(k, x):
        g = k("CorrodedMetal"); H = 112; hw = lambda z: 3.4 - z / H * 1.6; lv = [i * 8 for i in range(15)]; f = lambda c_, z: Vector((x + c_[0] * hw(z), c_[1] * hw(z), z))
        for a, b_ in zip(lv, lv[1:]):
            for q in range(4): p, r_ = C4[q], C4[(q + 1) % 4]; bar(g, f(p, a), f(p, b_), .6); bar(g, f(p, a) if (a // 8) % 2 else f(r_, a), f(r_, b_) if (a // 8) % 2 else f(p, b_), .32); bar(g, f(p, b_), f(r_, b_), .32)
        for z, y in ((40, 14), (76, 26), (108, 38)): bar(g, (x - 1, 1, z), (x - 1, y, 0), .5); bar(g, (x + 1, 1, z), (x + 1, y, 0), .5); bar(g, (x, 1, z * .5), (x, y * .5, z * .5), .3)
        box(k("Concrete"), (x, 0, .8), (10, 10, 1.6))
    k = K("Duga"); mast(k, -30); g = k("CorrodedMetal")
    for i in range(7):
        z = 10 + i * 16.4
        for y in (-1.6, 1.6): bar(g, (-30, y, z), (30, y, z), .5)
        bar(g, (-30, 0, z + 2.6), (30, 0, z + 2.6), .4)
        for j in range(10): x = -30 + j * 6; bar(g, (x, -1.6, z), (x + 6, 1.6, z), .22); bar(g, (x, 0, z + 2.6), (x + 3, -1.6, z), .22); bar(g, (x + 3, -1.6, z), (x + 6, 0, z + 2.6), .22)
        for j in range(8):   # клетки вибраторов
            x = -26.2 + j * 7.5
            for s_ in (-1, 1): z1 = z + s_ * .5 - 1.6; lathe(k("Metal"), (x, -4.4, z1), (x, -4.4, z1 + s_ * 6.2), ((0, .1), (.16, .75), (.84, .75), (1, .1)), 7, False)
            bar(g, (x, -1.6, z), (x, -4.4, z - 1.6), .22)
    for j in range(20): x = -28.5 + j * 3; bar(k("Metal"), (x, 1.9, 6), (x, 1.9, 111), .1)
    k.done(.8); k = K("DugaMast"); mast(k, 0); k.done()
    # сухогруз «Скадовск»: нос в -X, длина 124, палуба на 15, надстройка на корме, рубка открыта
    k = K("Ship"); h = k("Metal"); r_ = k("CorrodedMetal"); n = 26; W = 13
    def half(t): return W * (min(1, (t / .26)) ** .62 if t < .26 else (1 - ((t - .86) / .14) ** 2 * .22 if t > .86 else 1))
    prof = ((0, .5), (1.2, .8), (4, .95), (7, .985), (12, 1), (17.4, 1.02)); G = []
    for i in range(n + 1):
        t = i / n; x = -62 + 124 * t; w = max(.25, half(t)); rake = 9 * max(0, 1 - t / .2); up = 4 * max(0, 1 - t / .24) ** 2
        G.append([Vector((x + rake * (1 - z / 17.4), s_ * w * q * (1 if t > .2 or z > 6 else .55 + .45 * max(t / .2, z / 6)), z + up * z / 17.4)) for s_, L_ in ((-1, prof[::-1]), (1, prof)) for z, q in L_])
    for A, B in zip(G, G[1:]):
        for j in range(11): (r_ if 2 <= j <= 8 else h).face([A[j], A[j + 1], B[j + 1], B[j]], Q); (r_ if 2 <= j <= 8 else h).face([A[j] * 1, B[j] * 1, B[j + 1] * 1, A[j + 1] * 1], Q)
    r_.face(G[-1][::-1], [(0, 0)] * 12); r_.face(G[-1], [(0, 0)] * 12)
    d = k("WoodPlanks")
    for i in range(1, n): A, B = (-56 if i == 1 else -62 + 124 * i / n), -62 + 124 * (i + 1) / n; a, b_ = (.4 if i == 1 else half(i / n) * .97), half((i + 1) / n) * .97; d.face([Vector((A, -a, 15)), Vector((B, -b_, 15)), Vector((B, b_, 15)), Vector((A, a, 15))], Q)
    for x in (-24, 2): box(r_, (x, 0, 16.2), (20, 15, 2.4)); [box(h, (x - 8 + i * 4, 0, 17.6), (3.7, 14.4, .4), (0, rng.uniform(-.03, .03), 0)) for i in range(5)]
    c = k("Plaster"); f, bk, l, r2 = walls(k, 34, 20, 10, 15, "Plaster", 41, 0)   # нижний ярус надстройки, вход с палубы
    for wl in (f, bk):
        for i in range(5): wl.hole(4 + 6.5 * i, 6, 2.6, 2.6, "window", .5)
    l.hole(10, 4, 5, 8, "open", .8); r2.hole(10, 6, 3, 2.6, "window", .5)
    for wl in (f, bk, l, r2): wl.done()
    box(h, (41, 0, 25.3), (38, 24, .6)); f, bk, l, r2 = walls(k, 26, 18, 9, 25.6, "Plaster", 43, 0)
    for wl in (f, bk):
        for i in range(4): wl.hole(3.5 + 6.3 * i, 5, 2.4, 2.4, "window", .5)
    for i in range(3): l.hole(3 + 6 * i, 5, 3.4, 3.2, "window", .5)
    for wl in (f, bk, l, r2): wl.done()
    box(h, (43, 0, 34.9), (30, 22, .6)); f, bk, l, r2 = walls(k, 14, 20, 8, 35.2, "Plaster", 38, 0)
    for wl, m_ in ((l, 5), (f, 3), (bk, 3)):
        for i in range(m_): wl.hole(wl.W * (i + .5) / m_, 4.6, wl.W / m_ - .8, 3.6, "window", .4)
    for wl in (f, bk, l, r2): wl.done()
    box(h, (38, 0, 43.5), (17, 23, .6)); lathe(r_, (52, 0, 35), (52, 0, 47), ((0, 3.4), (.8, 3), (1, 3.1)), 16); bar(r_, (38, 0, 43), (38, 0, 60), .6); bar(r_, (38, -5, 54), (38, 5, 54), .35); lathe(k("Glass"), (38, 0, 46), (38, 0, 48), ((0, 1), (.5, 1.2), (1, .4)), 10)
    for x in (-37, -11, 15): bar(r_, (x, 0, 15), (x, 0, 42), 1); bar(r_, (x, 0, 20), (x + 14, rng.uniform(-3, 3), 36), .6); bar(r_, (x, 0, 41), (x + 14, 0, 36), .14)
    for s_ in (-1, 1):   # леера
        for i in range(5, n):
            if s_ < 0 and 11 <= i <= 12: continue
            a, b_ = Vector((-62 + 124 * i / n, s_ * half(i / n) * .98, 17.4)), Vector((-62 + 124 * (i + 1) / n, s_ * half((i + 1) / n) * .98, 17.4)); bar(h, a, a + Vector((0, 0, 2.6)), .16); bar(h, a + Vector((0, 0, 2.6)), b_ + Vector((0, 0, 2.6)), .14); bar(h, a + Vector((0, 0, 1.3)), b_ + Vector((0, 0, 1.3)), .1)
    letters(k, "Plaster", "СКАДОВСК", (-30, -13.6, 12.6), 3, .3, 24); k.done(.6)
    k = K("Barge"); m = k("CorrodedMetal")   # ржавая баржа 80 x 24 x 9
    P = [[Vector((x, s_ * 12, z)) for s_ in (-1, 1)] for x, z in ((-34, 0), (-40, 9), (40, 9), (36, 0))]
    m.face([P[1][0], P[0][0], P[3][0], P[2][0]], Q); m.face([P[1][1], P[2][1], P[3][1], P[0][1]], Q); m.face([P[1][1], P[0][1], P[0][0], P[1][0]], Q); m.face([P[2][0], P[3][0], P[3][1], P[2][1]], Q)
    box(k("DiamondPlate"), (0, 0, 9), (79, 23.6, .3)); 
    for s_ in (-1, 1): box(m, (0, s_ * 11.4, 10), (80, .5, 2)); [box(m, (-36 + i * 8, s_ * 12.1, 5), (.5, .4, 7)) for i in range(10)]
    box(m, (-6, 0, 11), (46, 17, 4), skip=(1,)); box(k("Ground"), (-6, 0, 12), (45, 16, .3), (.02, .03, 0)); box(k("Plaster"), (30, 0, 13.4), (11, 12, 9)); box(k("Glass"), (24.4, 0, 14.6), (.2, 8, 3)); box(m, (30, 0, 18.2), (13, 14, .5)); k.done()
    # портальный кран
    k = K("Crane"); g = k("CorrodedMetal")
    for x in (-9, 9):
        for y in (-9, 9): bar(g, (x, y, 0), (x * .5, y * .5, 26), 1.3); box(k("Metal"), (x, y, .9), (4, 2, 1.8))
        bar(g, (x, -9, 8), (x, 9, 8), .7)
    for y in (-9, 9): bar(g, (-9, y, 8), (9, y, 8), .7); bar(g, (-8.5, y * .95, 9), (4.7, y * .52, 25), .4); bar(g, (8.5, y * .95, 9), (-4.7, y * .52, 25), .4)
    box(k("Metal"), (0, 0, 27), (12, 12, 1.4)); lathe(g, (0, 0, 27), (0, 0, 30), ((0, 4), (1, 4)), 16); box(k("Metal"), (0, 4, 35), (10, 15, 10)); box(k("Glass"), (3, -3.7, 34), (3.4, .2, 5)); box(k("Metal"), (0, 4, 40.4), (11, 16, .6)); box(k("Concrete"), (0, 13, 33), (9, 3, 5))
    A = lambda x, t: Vector((x * (1 - t * .7), -4 - 46 * t, 33 + 37 * t)); up = Vector((0, 1.4, 3))
    for i in range(12):
        a, b_ = i / 12, (i + 1) / 12
        for x in (-2.4, 2.4): bar(g, A(x, a), A(x, b_), .5); bar(g, A(x, a) + up * (1 - a * .6), A(x, b_) + up * (1 - b_ * .6), .4); bar(g, A(x, a), A(x, b_) + up * (1 - b_ * .6), .25)
        bar(g, A(-2.4, a), A(2.4, b_), .25); bar(g, A(2.4, b_), A(-2.4, b_), .25)
    bar(g, (0, 8, 40), (0, 8, 56), .9); bar(g, (0, 8, 56), A(0, .95), .2); tip = A(0, 1); bar(k("Rubber"), tip, tip - Vector((0, 0, 40)), .16); box(g, tip - Vector((0, 0, 41)), (2.4, 2.4, 3)); k.done()

if PART == "stadium":
    # трибуна 104 x 24, поле перед -Y; под рядами у задней стены раздевалки (пол на 0.6, открыты со стороны +Y)
    rng = random.Random(77); k = K("Stand"); c = k("Concrete"); r_ = k("CorrodedMetal"); L, T0, RISE, STEP, ROWS = 104, 3.4, 1.2, 2, 10; AISLE = (-39, -13, 13, 39)
    fw = Wall(k, (-L / 2, -12, 0), *FRONT, L, T0); fw.done()
    m = c; m.face([Vector((-L / 2, -12, T0)), Vector((L / 2, -12, T0)), Vector((L / 2, -8, T0)), Vector((-L / 2, -8, T0))], Q)
    for i in range(ROWS):
        y, z = -8 + i * STEP, T0 + (i + 1) * RISE
        m.face([Vector((-L / 2, y, z - RISE)), Vector((L / 2, y, z - RISE)), Vector((L / 2, y, z)), Vector((-L / 2, y, z))], Q)
        m.face([Vector((-L / 2, y, z)), Vector((L / 2, y, z)), Vector((L / 2, y + STEP, z)), Vector((-L / 2, y + STEP, z))], Q)
        xs = [-L / 2 + .6] + [v for a in AISLE for v in (a - 2, a + 2)] + [L / 2 - .6]
        for a, b in zip(xs[::2], xs[1::2]):   # лавки: по две доски, часть сгнила
            n = max(1, round((b - a) / 7.6)); w = (b - a) / n
            for j in range(n):
                x = a + w * (j + .5)
                for q in (-.28, .28):
                    if rng.random() < .8: box(k("WoodPlanks"), (x + rng.uniform(-.1, .1), y + 1.35 + q, z + .92 - (rng.random() < .1) * .5), (w - .3, .48, .16), (rng.uniform(-.05, .05), rng.uniform(-.02, .02), rng.uniform(-.02, .02)))
                box(r_, (a + w * j + .5, y + 1.35, z + .42), (.18, .9, .84), skip=(0,))
        for a in AISLE: box(c, (a, y - .5, z - RISE + .3), (3.6, 1, .6), skip=(0,))
    zt = T0 + ROWS * RISE; m.face([Vector((-L / 2, 12, zt)), Vector((L / 2, 12, zt)), Vector((L / 2, 12, zt)) + Vector((0, 0, .02)), Vector((-L / 2, 12, zt)) + Vector((0, 0, .02))], Q)
    for sx in (-1, 1):   # боковины ступенями
        for i in range(-2, ROWS):
            y0, y1, z = (-12, -8, T0) if i == -2 else (-8 + i * STEP, -8 + (i + 1) * STEP, T0 + (i + 1) * RISE)
            if i == -1: continue
            P = [Vector((sx * L / 2, y0, 0)), Vector((sx * L / 2, y1, 0)), Vector((sx * L / 2, y1, z)), Vector((sx * L / 2, y0, z))]; m.face(P if sx > 0 else P[::-1], Q)
        for i in range(ROWS): box(c, (sx * (L / 2 - .2), -7 + i * STEP, T0 + (i + 1) * RISE + 1.1), (.7, 2, 2.4))
    bk = Wall(k, (L / 2, 12, 0), *BACK, L, zt + 3.4)
    for x in (22, 52, 82): bk.hole(x, 4.9, 5.2, 8.6, "open", 1)
    for x in (6, 13, 31, 38, 45, 59, 66, 73, 91, 98): bk.hole(x, 6.6, 4.4, 3.4, "window", .8)
    for x in range(7, 104, 9): bk.hole(x, 13.4, 5.6, 1.6, "open", .8)
    bk.done(); seams(k, bk, [i * 8 for i in range(1, 13)], (10.6,)); iw = Wall(k, (-L / 2, 11.4, zt), *FRONT, L, 3.4); iw.done(); box(c, (0, 11.7, zt + 3.5), (L + .6, 1.4, .4))
    for i in range(14):   # стойки и фермы навеса
        x = -L / 2 + 1 + i * (L - 2) / 13; box(c, (x, 12.6, 15), (1, 1.2, 30)); A, B = Vector((x, 12.4, 29.4)), Vector((x, -10, 32.6)); up = Vector((0, 0, 2.4)); bar(r_, A, B, .34); bar(r_, A - up, B, .3); bar(r_, Vector((x, 12.2, 20)), Vector((x, 4, 28)), .3)
        for j in range(6): t, u = j / 6, (j + 1) / 6; lo = lambda q: (A - up).lerp(B, q); bar(r_, A.lerp(B, t), lo(u), .16); bar(r_, A.lerp(B, u), lo(u), .16)
    for y in (12, 7.6, 3.2, -1.2, -5.6, -10): z = 29.6 + (12.4 - y) / 22.4 * 3.2; bar(r_, (-L / 2, y, z), (L / 2, y, z), .26)
    for i in range(26):
        for j in range(5):
            if rng.random() < .82: y = 10 - j * 4.4; box(k("Metal"), (-L / 2 + 2 + i * 4, y, 29.95 + (12.4 - y) / 22.4 * 3.2 + rng.uniform(0, .08)), (3.96, 4.5, .1), (-.142 + rng.uniform(-.02, .02), rng.choice((0, 0, .05, -.04)), 0))
    box(k("Plaster"), (0, -10.6, 32.8), (60, .4, 3.4)); letters(k, "Metal", "АВАНГАРД", (0, -11, 31.5), 2.6, .3, 40)
    for x in (-L / 2 + .3, *[v for a in AISLE for v in (a - 2, a + 2)], L / 2 - .3): bar(r_, (x, -11.8, T0), (x, -11.8, T0 + 2.6), .16)
    xs = [-L / 2 + .3] + [v for a in AISLE for v in (a - 2, a + 2)] + [L / 2 - .3]
    for a, b in zip(xs[::2], xs[1::2]):
        for z in (1.4, 2.6): bar(r_, (a, -11.8, T0 + z), (b, -11.8, T0 + z), .14)
    k.done()
    k = K("Bleacher"); c = k("Concrete"); L = 40   # низкие ряды без навеса
    for i in range(4):
        y, z = -4 + i * 2, 1.4 + i * 1.1; box(c, (0, y + 1, z / 2), (L, 2, z), skip=(0,))
        for j in range(5):
            for q in (-.28, .28):
                if rng.random() < .75: box(k("WoodPlanks"), (-L / 2 + 4 + j * 8, y + 1.2 + q, z + .8), (7.7, .48, .16), (rng.uniform(-.06, .06), rng.uniform(-.03, .03), 0))
            for x in (.6, 7.4): box(k("CorrodedMetal"), (-L / 2 + j * 8 + x, y + 1.2, z + .36), (.18, .9, .72), skip=(0,))
    k.done()
    k = K("Goal"); g = k("Metal")   # ворота с рваной сеткой, поле в -Y
    for x in (-10.5, 10.5): cyl(g, (x, 0, -.3), (x, 0, 7.2), .22, 10); bar(k("CorrodedMetal"), (x, 0, 7.1), (x, 2.4, 6.8), .12); bar(k("CorrodedMetal"), (x, 2.4, 6.8), (x, 6, 0), .12)
    cyl(g, (-10.7, 0, 7.2), (10.7, 0, 7.2), .22, 10); bar(k("CorrodedMetal"), (-10.5, 2.4, 6.8), (10.5, 2.4, 6.8), .12); bar(k("CorrodedMetal"), (-10.5, 6, .1), (10.5, 6, .1), .12); n = k("Plaster")
    pt = lambda x, t: Vector((x, 2.4 + 3.6 * t, 6.8 * (1 - t))) + Vector((0, -.5 * math.sin(t * 3.14), -.35 * math.sin(t * 3.14)))
    torn = lambda x, t: (abs(x + 4) / 3.4) ** 2 + ((t - .55) / .3) ** 2 < 1
    for i in range(29):
        x = -10.5 + i * .75
        for j in range(9):
            if not torn(x, (j + .5) / 9): bar(n, pt(x, j / 9), pt(x, (j + 1) / 9), .05)
    for j in range(1, 9):
        for i in range(14):
            if not torn(-9.75 + i * 1.5, j / 9): bar(n, pt(-10.5 + i * 1.5, j / 9), pt(-9 + i * 1.5, j / 9), .05)
    k.done()
    k = K("FloodMast"); g = k("CorrodedMetal"); HM = 62; w = lambda z: 3.4 - 2.2 * z / HM   # прожекторная мачта, лампы в -Y
    for sx in (-1, 1):
        for sy in (-1, 1): bar(g, (sx * w(0), sy * w(0), 0), (sx * w(HM), sy * w(HM), HM), .5); box(k("Concrete"), (sx * w(0), sy * w(0), .4), (1.8, 1.8, 1.4))
    for i in range(9):
        a, b = i / 9 * HM, (i + 1) / 9 * HM
        for q in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            (x0, y0), (x1, y1) = q; bar(g, (x0 * w(a), y0 * w(a), a), (x1 * w(b), y1 * w(b), b), .2); bar(g, (x0 * w(b), y0 * w(b), b), (x1 * w(b), y1 * w(b), b), .2)
    for z in range(1, HM, 2): bar(g, (-.7, w(z) + .25, z), (.7, w(z) + .25, z), .12)
    for x in (-.7, .7): bar(g, (x, w(0) + .25, 0), (x, w(HM) + .25, HM), .14)
    box(g, (0, 0, HM), (13, 4, .4)); [bar(g, (-6.4, -1.8, HM + z), (6.4, -1.8, HM + z), .24) for z in (1, 4, 7, 10)]; [bar(g, (x, -1.8, HM), (x, -1.8, HM + 11), .24) for x in (-6.4, 0, 6.4)]
    for i in range(5):
        for j in range(3):
            if rng.random() < .86: p = Vector((-5.2 + i * 2.6, -2.3, HM + 2 + j * 3)); lathe(k("Metal"), p, p + Vector((0, -1.1, -.4)), ((0, .5), (1, 1.15)), 10); lathe(k("Glass"), p + Vector((0, -1.05, -.38)), p + Vector((0, -1.12, -.4)), ((0, 1.05), (1, 1.05)), 10)
    k.done()
    k = K("Scoreboard"); g = k("CorrodedMetal")
    for x in (-13, 13): bar(g, (x, .8, 0), (x, .8, 21), 1); bar(g, (x, 7, 0), (x, .8, 17), .5)
    box(k("Slate"), (0, 0, 15.5), (32, 1, 12)); [box(g, (0, -.1, z), (32.8, 1.4, .6)) for z in (9.4, 21.6)]; [box(g, (x, -.1, 15.5), (.6, 1.4, 12.6)) for x in (-16.2, 16.2)]
    letters(k, "Plaster", "АВАНГАРД", (-7.6, -.6, 17.4), 1.7, .1, 13); letters(k, "Plaster", "ГОСТИ", (8.6, -.6, 17.4), 1.7, .1, 9); letters(k, "Plaster", "0", (-7.6, -.6, 11), 4.4, .1, 5); letters(k, "Plaster", "0", (8.6, -.6, 11), 4.4, .1, 5); letters(k, "Plaster", ":", (0, -.6, 11.4), 3.4, .1, 3); k.done()
    k = K("StadiumGate"); c = k("Concrete"); r_ = k("CorrodedMetal")   # вход: пилоны, арка с буквами, кассы
    for s_ in (-1, 1):
        box(c, (s_ * 13, 0, 8.4), (3, 3.4, 16.8)); box(c, (s_ * 13, 0, 17), (3.8, 4.2, .6)); q = s_ * 21; w_ = Wall(k, (q - 6, -4, 0), *FRONT, 12, 9, "Plaster"); w_.hole(6, 5, 4.4, 3, "window", .5); w_.done()
        Wall(k, (q + 6, 4, 0), *BACK, 12, 9, "Plaster").done(); Wall(k, (q - 6, 4, 0), *LEFT, 8, 9, "Plaster").done(); Wall(k, (q + 6, -4, 0), *RIGHT, 8, 9, "Plaster").done(); box(c, (q, 0, 9.4), (13.4, 9.6, .8)); letters(k, "Metal", "КАССА", (q, -4.2, 7.1), 1.1, .16, 8)
        x = s_ * 11.2; lf = Matrix.Rotation(-s_ * (1.9 if s_ < 0 else .5), 3, "Z"); P = lambda a, z: Vector((x, 0, 0)) + lf @ Vector((-s_ * a, 0, z))   # створки
        for z in (.6, 5, 9): bar(r_, P(0, z), P(10, z), .3)
        for i in range(11): bar(r_, P(i, .6), P(i, 9 + math.sin(i / 10 * 3.14) * 1), .2)
    for z in (14.4, 17.4): bar(r_, (-12, -.6, z), (12, -.6, z), .4)
    for i in range(12): bar(r_, (-12 + i * 2, -.6, 14.4 if i % 2 else 17.4), (-10 + i * 2, -.6, 17.4 if i % 2 else 14.4), .2)
    letters(k, "Metal", "СТАДИОН", (0, -1, 17.8), 3, .4, 22); letters(k, "Metal", "АВАНГАРД", (0, -1, 14.6), 2.4, .4, 21); k.done()
    k = K("Dugout"); r_ = k("CorrodedMetal")   # скамейка запасных под навесом
    P = [(3, 0), (3.1, 4), (2.4, 6.4), (.6, 7.8), (-1.6, 8)]
    for i in range(9): x = -10 + i * 2.5; [bar(r_, (x, a[0], a[1]), (x, b[0], b[1]), .2) for a, b in zip(P, P[1:])]
    for i in range(8):
        for a, b in zip(P, P[1:]):
            if rng.random() < .8: x = -10 + i * 2.5; q = k("Metal"); V = [Vector((x, a[0], a[1])), Vector((x + 2.5, a[0], a[1])), Vector((x + 2.5, b[0], b[1])), Vector((x, b[0], b[1]))]; q.face(V, Q); q.face([v + Vector((0, .06, .06)) for v in V[::-1]], Q)
    for i in range(3): box(k("WoodPlanks"), (0, .9 + i * .55, 1.7), (19.4, .48, .18))
    for x in (-8, 0, 8): box(r_, (x, 1.4, .8), (.3, 1.6, 1.6))
    k.done()

objs = [o for L in items.values() for o in L]; big = 0
for o in objs:
    n = tris(o); big = max(big, n)
    if n > 4000: print("TRIS", o.name, n)
print("TOTAL", sum(tris(o) for o in objs), "MAX", big, "MESHES", len(objs)); export("town_" + PART, objs)
# просмотр
C_ = {"Concrete": (.42, .42, .39), "Plaster": (.62, .58, .48), "Glass": (.03, .05, .06), "Slate": (.01, .01, .01), "Wood": (.35, .3, .22), "WoodPlanks": (.3, .22, .15), "CorrodedMetal": (.25, .13, .08), "Metal": (.4, .42, .42), "Rubber": (.05, .05, .05), "Plastic": (.6, .4, .05), "DiamondPlate": (.2, .2, .2), "Ground": (.2, .15, .1)}
mats = {}
for o in objs:
    m = o.name.split("__")[1]
    if m not in mats: mats[m] = bpy.data.materials.new(m); mats[m].diffuse_color = (*C_[m], 1)
    o.data.materials.clear(); o.data.materials.append(mats[m])
sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "MATERIAL"; sc.display.shading.show_cavity = True; sc.display.shading.show_backface_culling = True; sc.display.shading.show_shadows = True; sc.render.resolution_x, sc.render.resolution_y = 1000, 800
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 2000; cam.data.lens = 40
for name, L in items.items():
    for o in objs: o.hide_render = o not in L
    V = [v.co for o in L for v in o.data.vertices]; lo = Vector([min(v[a] for v in V) for a in range(3)]); hi = Vector([max(v[a] for v in V) for a in range(3)]); ctr = (lo + hi) / 2; d = Vector((-.55, -1, .3)).normalized() * (hi - lo).length * 1.15
    cam.location = ctr + d; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); sc.render.filepath = os.path.join(OUT, "town", name + ".jpg"); sc.render.image_settings.file_format = "JPEG"; bpy.ops.render.render(write_still=True)
