"""Припять и ЧАЭС: здания, вывески, парк, электростанция. Каждая сетка: <Предмет>__<Материал>.
Перед здания смотрит в -Y, основание на z = 0. Стены с проёмами, столкновения ставит Studio (scripts/studio/pripyat.luau, npp.luau).
blender -b --factory-startup --python scripts/blender/town.py -- city|park|npp|wild|stadium|hamlet|arena|scrap|farm|lake|works|pool|hub|tavern|stele|ship|base|plant"""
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


FLUSH = PART in ("works", "pool", "hub", "ship", "base", "plant", "gates", "grounds")   # раздвигать грани, лёгшие в одну плоскость
boxes = 0
def box(m, c, s, r=(0, 0, 0), j=0.0, skip=()):
    global boxes
    if FLUSH:   # чем меньше деталь, тем сильнее она выступает: два куска в одной плоскости мерцают друг сквозь друга
        boxes += 1; big = max(s); e = .012 + (max(0, .05 - .008 * math.log2(max(big, 1))) + boxes % 5 * .012 if big < 40 else 0); e = min(e, min(s) * .4); s = [v + 2 * e for v in s]
    elif PART == "tavern":
        boxes += 1; e = min(.003 + boxes % 7 * .003, min(s) * .15); s = [v + 2 * e for v in s]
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
        if kind == "cut": return
        A = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        for (ax, az), (bx, bz) in zip(A, A[1:] + A[:1]): m.face([s.at(bx, bz), s.at(bx, bz, -d), s.at(ax, az, -d), s.at(ax, az)], Q)  # откос лицом внутрь проёма: наизнанку его не видно, в доме щели
        if kind == "open": return
        if kind == "gone": rng.random(); return   # выбито насквозь, рама не нужна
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
    q = .3 if FLUSH else 0
    for s in (-1, 1): box(m, (cx, cy + s * (D / 2 - .3), z + (h - q) / 2), (W + .8, .8, h + q)); box(m, (cx + s * (W / 2 - .3), cy, z + (h - q) / 2), (.8, D - q * 2, h + q - .1))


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

    # гостиница «Полісся»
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

if PART in ("hamlet", "arena", "scrap", "farm", "lake", "works", "pool", "hub", "tavern", "stele", "ship", "base", "plant", "gates", "hotel"):   # общее; упоры печатаются в art/out/town_<часть>_solid.txt
    SOL = {}
    def sol(c, s, yaw=0.0): SOL.setdefault(k.name, []).append((c[0], c[2], -c[1], s[0], s[2], s[1], yaw))
    def runs(wl, holes, pad=0.0):
        """Столбцы стены без проёмов: (x0, x1, z0, z1)."""
        xs = sorted({0, wl.W, *[v for h in holes for v in (h[0], h[2])]}); out = []
        for a, b in zip(xs, xs[1:]):
            z = 0
            for h in sorted([h for h in holes if h[0] < (a + b) / 2 < h[2]], key=lambda h: h[1]) + [(0, wl.H, 0, wl.H)]:
                if h[1] - z > .05: out.append((a, b, z, h[1]))
                z = max(z, h[3])
        return out
    def solids(wl, t=.7):
        ang = math.atan2(wl.u.y, wl.u.x)
        for a, b, z0, z1 in runs(wl, wl.holes): sol(wl.at((a + b) / 2, (z0 + z1) / 2, -t / 2), (b - a, t, z1 - z0), ang)
    def courses(wl, mat, miss, h=.8):
        """Обшивка вразбежку: доски поверх глухой подложки, часть обломана."""
        z = 0
        while z < wl.H - .2:
            zz = z + h / 2; cuts = sorted([(q[0], q[2]) for q in wl.holes if q[1] < zz < q[3]]) + [(wl.W, wl.W)]; x = 0
            for a, b in cuts:
                while a - x > .3:
                    e = min(a, x + rng.uniform(7, 13)); e = a if a - e < 2 else e; q = e
                    if rng.random() < miss: q = x + (e - x) * rng.uniform(.25, .8)
                    wl.beam(k(mat), (x + q) / 2, zz, .1 + rng.uniform(-.03, .05), q - x - .04, h - .05, .2); x = e
                x = max(x, b)
            z += h
    def inner(wl, mat="Plaster", d=.6):
        w = Wall(k, wl.o + wl.u * (wl.W - d) - wl.n * d, -wl.u, -wl.n, wl.W - 2 * d, wl.H, mat)
        w.holes = [(max(0, wl.W - d - h[2]), h[1], min(w.W, wl.W - d - h[0]), h[3], "cut", 0) for h in wl.holes]; w.done(); return w
    def sash(wl, h, trim="Plaster"):
        """Рама с осколками и наличник."""
        x0, z0, x1, z1 = h[:4]; cx, cz, w, hh = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0; t = k(trim)
        for x in (x0, x1): wl.beam(t, x, cz, .3, .55, hh + .5, .14)
        wl.beam(t, cx, z0 - .15, .42, w + 1.1, .3, .4); wl.beam(t, cx, z1 + .3, .32, w + 1.3, .6, .18); wl.beam(t, cx, z1 + .72, .36, w * .62, .4, .16)
        if rng.random() < .8:
            for x in (x0 + .12, cx, x1 - .12): wl.beam(t, x, cz, -.35, .18, hh, .16)
            for z in (z0 + .1, z0 + hh * .66, z1 - .1): wl.beam(t, cx, z, -.35, w, .18, .16)
        g = k("Glass")
        for sx, sz, dx, dz in ((x0 + .2, z0 + .2, 1, 1), (x1 - .2, z1 - .2, -1, -1), (cx + .1, z0 + .2, 1, 1)):
            if rng.random() < .6:
                P = [wl.at(sx, sz, -.36), wl.at(sx + dx * rng.uniform(.5, 1.3), sz, -.36), wl.at(sx + dx * .2, sz + dz * rng.uniform(.8, 1.8), -.36)]; g.face(P, [(0, 0)] * 3); g.face(P[::-1], [(0, 0)] * 3)
        if rng.random() < .4:
            for i in range(2):
                c = wl.at(cx, z0 + hh * (.3 + i * .4), .5); box(k("WoodPlanks"), c, (w + 1.4, .14, .7), (0, rng.uniform(-.16, .16), math.atan2(wl.u.y, wl.u.x)))
    def roofing(W, D, z, RH, miss, gone=(), ov=1.6, mat="Metal"):
        """Двускатная крыша, конёк вдоль X: стропила, обрешётка, листы. gone: (скат, x0, x1) обвалился."""
        a = math.atan2(RH, D / 2); L = (D / 2 + ov) / math.cos(a); top = z + RH; lost = lambda s, x: any(g[0] == s and g[1] < x < g[2] for g in gone)
        pt = lambda s, x, t, up=0: Vector((x, s * (D / 2 + ov) * t, top - RH / (D / 2) * (D / 2 + ov) * t + up))
        n = round(W / 3.6)
        for s in (-1, 1):
            for i in range(n + 1):
                x = -W / 2 - ov * .6 + (W + ov * 1.2) * i / n; broke = lost(s, x); bar(k("Wood"), pt(s, x, 0 if not broke else rng.uniform(.6, .85), -.3), pt(s, x, 1, -.3), .42)
            for t in (.04, .27, .5, .73, .96):
                q = -W / 2 - ov * .6
                while q < W / 2 + ov * .6 - .1:
                    e = min(q + W / n, W / 2 + ov * .6)
                    if not lost(s, (q + e) / 2) and rng.random() > miss * .3: bar(k("Wood"), pt(s, q, t, -.02), pt(s, e, t, -.02), .22)
                    q = e
            m = round((W + ov * 1.2) / 3.3); w = (W + ov * 1.2) / m
            for i in range(m):
                for j in range(4):
                    x = -W / 2 - ov * .6 + w * (i + .5); t = (j + .5) / 4
                    if lost(s, x) or rng.random() < miss: continue
                    slip = rng.random() < miss * .5; box(k(mat), pt(s, x, t, .2 + j * -.02) + Vector((0, s * slip * .8, -slip * .5)), (w + .12, L / 4 + .5, .1), (-s * a + rng.uniform(-.015, .015), rng.uniform(-.02, .02), slip * rng.uniform(-.25, .25)))
        for i in range(n):
            x = -W / 2 + W * (i + .5) / n
            if not (lost(-1, x) and lost(1, x)) and rng.random() > miss: box(k(mat), (x, 0, top + .28), (W / n + .1, 1.3, .12))
    def gables(W, D, z, RH, miss, mat="Wood"):
        for s in (-1, 1):
            x = s * W / 2; T = [Vector((x, -D / 2, z)), Vector((x, D / 2, z)), Vector((x, 0, z + RH))]; m = k(mat); m.face(T if s > 0 else T[::-1], [(0, 0)] * 3); I = [v - Vector((s * .16, 0, 0)) for v in T]; m.face(I[::-1] if s > 0 else I, [(0, 0)] * 3)
            n = round(D / 1.1)
            for i in range(n):
                y = -D / 2 + D * (i + .5) / n; hh = RH * (1 - abs(y) / (D / 2)) - .1
                if rng.random() > miss and hh > .4: box(m, (x + s * .08, y, z + hh / 2), (.16, D / n - .06, hh), (0, 0, rng.uniform(-.02, .02)))
            box(k("Plaster"), (x + s * .16, 0, z + RH * .36), (.2, 2.4, 2.4)); box(k("Slate"), (x + s * .22, 0, z + RH * .36), (.12, 1.7, 1.7))
    def stove(x, y, z, top):
        p, b = k("Plaster"), k("Brick"); box(p, (x, y, z + 2.6), (5, 4.6, 5.2), j=.05); box(b, (x, y, z + .3), (5.2, 4.8, .6)); box(p, (x, y, z + 5.4), (5.5, 5.1, .4))
        box(k("Slate"), (x - .5, y - 2.36, z + 3.1), (2.2, .1, 1.7)); box(b, (x - .5, y - 2.6, z + 2.1), (2.8, .7, .25)); box(k("Slate"), (x + 1.6, y - 2.36, z + 1.2), (.9, .1, .7))
        box(p, (x + 1.2, y + .8, z + 7.6), (2.2, 2.2, 4.2)); q = z + 9.6
        while q < top: box(b, (x + 1.2, y + .8, q + .42), (1.9, 1.9, .8), (0, 0, rng.uniform(-.02, .02))); q += .84
        box(b, (x + 1.2, y + .8, top + .2), (2.4, 2.4, .4)); sol((x, y, z + 2.8), (5, 4.6, 5.6)); sol((x + 1.2, y + .8, z + 9), (2, 2, 7))

if PART == "hamlet":   # мёртвая деревня: избы, пожарище, сарай, башня, погреб
    def hut(name, W, D, H, RH, seed, miss, front, back, side, door, gone=(), notch=None, ceil=.08):
        global rng, k; rng = random.Random(seed); k = K(name); P = 1.1; b = k("Brick")
        for s in (-1, 1): box(b, (0, s * (D / 2 - .4), P / 2 - .6), (W + .2, 1, P + 1.2)); box(b, (s * (W / 2 - .4), 0, P / 2 - .6), (1, D - 1.4, P + 1.2))
        f, bk, l, r = walls(k, W, D, H, P, "Wood")
        f.hole(door, 4.1, 4.8, 8.2, "cut")
        for x in front: f.hole(x, 5.2, 3.6, 3.8, "cut")
        for x in back: bk.hole(x, 5.2, 3.6, 3.8, "cut")
        for w_ in (l, r)[:side]: w_.hole(D / 2, 5.2, 3.6, 3.8, "cut")
        if notch: f.hole(notch[0], H - notch[2] / 2, notch[1], notch[2], "cut")
        for w_ in (f, bk, l, r):
            w_.done(); inner(w_); courses(w_, "Wood", miss); solids(w_)
            for h in w_.holes:   # откосы на всю толщину
                x0, z0, x1, z1 = h[:4]; A = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
                for (ax, az), (bx, bz) in zip(A, A[1:] + A[:1]): k("Wood").face([w_.at(bx, bz, .2), w_.at(bx, bz, -.6), w_.at(ax, az, -.6), w_.at(ax, az, .2)], Q)
                if h[3] - h[1] < 4: sash(w_, h) if h[3] < H - .2 else None
        for x in (-1, 1):
            for y in (-1, 1): box(k("Wood"), (x * W / 2, y * D / 2, P + H / 2), (.9, .9, H))
        for s in (-.45, 2.85 - .45 + 2.4): f.beam(k("Plaster"), door - 2.4 + s + (.2 if s < 0 else 0), 4.1, .3, .5, 8.4, .16)
        f.beam(k("Plaster"), door, 8.5, .32, 6, .6, .18)
        n = round(W / 1.05)
        for i in range(n):   # пол и потолок
            x = -W / 2 + .6 + (W - 1.2) * (i + .5) / n; w_ = (W - 1.2) / n - .05
            if rng.random() > .05: box(k("WoodPlanks"), (x, 0, P - .12), (w_, D - 1.3, .24), (0, rng.uniform(-.03, .03), 0))
            open_ = any(g[1] < x < g[2] for g in gone)
            if rng.random() > (.82 if open_ else ceil): box(k("WoodPlanks"), (x, 0, P + H + .1), (w_, D - .8, .16), (rng.uniform(-.01, .01), rng.uniform(-.04, .04), 0))
        for y in (-D / 4, D / 4): bar(k("Wood"), (-W / 2 + .4, y, P + H - .2), (W / 2 - .4, y, P + H - .2), .5)
        sol((0, 0, P - .5), (W, D, 1)); g = [q for q in gone]
        x0, x1 = -W / 2, W / 2
        if g: x0, x1 = (x0, g[0][1]) if g[0][2] > W / 2 - 1 else (g[0][2], x1)
        sol(((x0 + x1) / 2, 0, P + H + .1), (x1 - x0, D, .4))
        gables(W, D, P + H, RH, miss); roofing(W, D, P + H, RH, miss, gone)
        dx = -W / 2 + door; m = k("WoodPlanks")   # крыльцо
        for i in range(6): box(m, (dx - 2.9 + i * 1.16, -D / 2 - 1.9, P - .12), (1.1, 3.6, .22), (rng.uniform(-.02, .02), 0, 0))
        box(k("Wood"), (dx, -D / 2 - 4.3, .3), (5.4, 1.1, .3)); box(k("Wood"), (dx, -D / 2 - 1.9, P - .5), (6.6, 3.2, .4)); sol((dx, -D / 2 - 1.9, P - .5), (7, 3.8, 1)); sol((dx, -D / 2 - 4.3, .22), (5.4, 1.2, .45))
        for s in (-1, 1): bar(k("Wood"), (dx + s * 3.1, -D / 2 - 3.4, -.3), (dx + s * 3.1 + rng.uniform(-.2, .2), -D / 2 - 3.4, P + 7.8), .46); bar(k("Wood"), (dx + s * 3.1, -D / 2 - 3.4, P + 2.6), (dx + s * 3.1, -D / 2, P + 2.6), .24)
        for i in range(5):
            if rng.random() < .8: box(k("Metal"), (dx - 3 + i * 1.5, -D / 2 - 2, P + 8.3), (1.56, 5, .1), (.2, 0, rng.uniform(-.03, .03)))
        c = Vector((dx - 2.3, -D / 2 - .1, P)); R = Matrix.Rotation(-1.9 + rng.uniform(-.3, .5), 3, "Z")   # дверь висит на петле
        for i in range(5): box(m, c + R @ Vector((.45 + i * .9, 0, 4)), (.86, .16, 7.7), (0, 0, math.atan2(R[1][0], R[0][0])))
        for z in (1.4, 6.4): box(m, c + R @ Vector((2.25, .14, z)), (4.2, .14, .6), (0, 0, math.atan2(R[1][0], R[0][0])))
        return P
    P = hut("HutWhole", 26, 18, 9, 8, 21, .05, (4.6, 21.6), (6, 13, 20), 2, 13); stove(-8.5, 3.6, P, P + 9 + 8 + 2); k.done()
    P = hut("HutHoled", 24, 17, 8.8, 7.6, 34, .22, (4, 20), (6, 18), 1, 11, ((1, -5, 6),), None, .3); stove(7, 3, P, P + 8.8 + 7.6 + 1.6)
    for a, b in (((-3, 7, P + 9), (1, 1, P + .3)), ((3, 7, P + 9), (2, -1, P + .3)), ((0, 6, P + 8), (-3, 2, P + .3))): bar(k("Wood"), a, b, .42)
    k.done()
    P = hut("HutFallen", 24, 17, 8.6, 7.6, 55, .3, (4.4,), (6, 18), 2, 10, ((-1, 1, 13), (1, 4, 13)), (19.4, 7, 4), .45); stove(-7.4, 3, P, P + 8.6 + 5)
    for i in range(9):   # обвал внутри
        x, y = rng.uniform(2, 10.5), rng.uniform(-6, 6); a = Vector((x, y, P + rng.uniform(.3, 1))); bar(k("Wood"), a, a + Vector((rng.uniform(-5, 5), rng.uniform(-6, 6), rng.uniform(.6, 6.4))), .42)
    for i in range(12): box(k("Metal"), (rng.uniform(2, 10.5), rng.uniform(-6.6, 6.6), P + rng.uniform(.2, 1.5)), (3.4, 3, .1), (rng.uniform(-.5, .5), rng.uniform(-.5, .5), rng.uniform(0, 3)))
    for i in range(10): box(k("WoodPlanks"), (rng.uniform(1.5, 10.5), rng.uniform(-6.6, 6.6), P + rng.uniform(.2, 1.2)), (1, rng.uniform(3, 8), .2), (rng.uniform(-.2, .2), rng.uniform(-.2, .2), rng.uniform(0, 3)))
    sol((6.5, 1, P + .7), (6, 7, 1.4)); k.done()

    rng = random.Random(8); k = K("Burnt"); W, D = 24, 17; b = k("Brick")   # пожарище: цоколь, головни, печь с трубой
    for s in (-1, 1): box(b, (0, s * (D / 2 - .4), 0), (W + .2, 1, 2)); box(b, (s * (W / 2 - .4), 0, 0), (1, D - 1.4, 2)); sol((0, s * (D / 2 - .4), .5), (W, 1, 1)); sol((s * (W / 2 - .4), 0, .5), (1, D - 1.4, 1))
    for w_ in walls(k, W, D, 9, 1, "Wood"):
        x = 0
        while x < w_.W - .5:
            e = min(w_.W, x + rng.uniform(2, 4.5)); top = max(0, rng.gauss(1.8, 1.6)); z = 0
            while z < top and not (w_.n.y < 0 and 9 < (x + e) / 2 < 15): w_.beam(k("Wood"), (x + e) / 2, z + .4, -.4, e - x, .78, .7); z += .8
            if z > .7: sol(w_.at((x + e) / 2, z / 2, -.4), (e - x, .7, z), math.atan2(w_.u.y, w_.u.x))
            x = e
    for x, y, h in ((-W / 2, -D / 2, 6.4), (W / 2, -D / 2, 3.2), (-W / 2, D / 2, 8.4), (W / 2, D / 2, 5), (0, D / 2, 4.2)): bar(k("Wood"), (x * .97, y * .96, 0), (x * .97 + rng.uniform(-.5, .5), y * .96, h), .8)
    m = k("Slate"); box(m, (0, 0, .35), (W - 1.6, D - 1.6, .3)); sol((0, 0, .2), (W - 1.6, D - 1.6, .6))
    for i in range(16): a = Vector((rng.uniform(-10, 10), rng.uniform(-6.5, 6.5), .7)); bar(k("Wood"), a, a + Vector((rng.uniform(-6, 6), rng.uniform(-5, 5), rng.uniform(0, 2.6))), rng.uniform(.3, .6))
    for i in range(26): box(b, (rng.uniform(1, 9), rng.uniform(-5, 6), rng.uniform(.5, .9)), (.9, .45, .35), [rng.uniform(-.6, .6) for _ in range(3)])
    stove(3, 1.5, .4, 19); k.done()

    rng = random.Random(12); k = K("Barn"); W, D, H, RH = 36, 22, 11, 8.5   # сарай: щелястые доски, ворота нараспашку
    for x, y, u, n, L in ((-W / 2, -D / 2, (1, 0), (0, -1), W), (-W / 2, D / 2, (1, 0), (0, 1), W), (-W / 2, -D / 2, (0, 1), (-1, 0), D), (W / 2, -D / 2, (0, 1), (1, 0), D)):
        q, ang, fr = .5, math.atan2(u[1], u[0]), n == (0, -1); gate = lambda v: fr and W / 2 - 6 < v < W / 2 + 6
        while q < L:
            if not gate(q) and rng.random() > .07: hh = H - (rng.random() < .15) * rng.uniform(.5, 4); box(k("WoodPlanks"), (x + u[0] * q, y + u[1] * q, .2 + (H - hh) * (rng.random() < .5) + hh / 2), (.92, .16, hh), (0, rng.uniform(-.025, .025), ang))
            q += 1.02
        for z in (1.4, 6, 10.6):
            for a, b_ in (((0, W / 2 - 6), (W / 2 + 6, W)) if fr and z < 10 else ((0, L),)): p_ = lambda v: Vector((x + u[0] * v - n[0] * .3, y + u[1] * v - n[1] * .3, z)); bar(k("Wood"), p_(a), p_(b_), .4)
        for a, b_ in ((0, W / 2 - 6), (W / 2 + 6, W)) if fr else ((0, L),): v = (a + b_) / 2; sol((x + u[0] * v, y + u[1] * v, H / 2), (b_ - a, .6, H), ang)
        for i in range(5):
            v = L * i / 4
            if not gate(v): bar(k("Wood"), (x + u[0] * v - n[0] * .4, y + u[1] * v - n[1] * .4, -.5), (x + u[0] * v - n[0] * .4, y + u[1] * v - n[1] * .4, H), .7)
    for s in (-1, 1): bar(k("Wood"), (s * 6, -D / 2, -.5), (s * 6, -D / 2, H), .8)
    for x in (-9, 0, 9):
        bar(k("Wood"), (x, -D / 2, H - .2), (x, D / 2, H - .2), .6); bar(k("Wood"), (x, -D / 2 + 3, H), (x, 0, H + RH - 1), .3); bar(k("Wood"), (x, D / 2 - 3, H), (x, 0, H + RH - 1), .3)
    for s, t in ((-1, 2.5), (1, 1.1)):   # створки
        c = Vector((s * 6, -D / 2 - .3, .3)); R = Matrix.Rotation(-t if s > 0 else math.pi + t, 3, "Z"); ang = math.atan2(R[1][0], R[0][0]); R = Matrix.Rotation(ang, 3, "Z"); d = 1
        for i in range(6): box(k("WoodPlanks"), c + R @ Vector((.5 + i * .96, 0, 4.9)), (.9, .16, 9.6 - (rng.random() < .3) * 1.5), (0, 0, ang))
        for z in (1.6, 8): box(k("Wood"), c + R @ Vector((2.9, .16, z)), (5.8, .18, .7), (0, 0, ang))
        sol(c + R @ Vector((2.9, 0, 4.8)), (5.8, .4, 9.4), ang)
    for i in range(16):   # настил сеновала над левой третью
        if rng.random() > .12: box(k("WoodPlanks"), (-W / 2 + .7 + i * .8, 0, H * .62), (.76, D - 1, .2), (0, rng.uniform(-.03, .03), 0))
    sol((-W / 2 + 6.5, 0, H * .62), (12.6, D - 1, .3)); [bar(k("Wood"), (-W / 2 + 13, y, -.4), (-W / 2 + 13, y, H), .6) for y in (-7, 0, 7)]; [bar(k("Wood"), (-W / 2 + .4, y, H * .62 - .3), (-W / 2 + 13, y, H * .62 - .3), .44) for y in (-7, 0, 7)]
    gables(W, D, H, RH, .12, "WoodPlanks"); roofing(W, D, H, RH, .2, ((1, 2, 9),)); k.done()

    rng = random.Random(61); k = K("WaterTower"); m, r_ = k("Metal"), k("CorrodedMetal"); ZP = 34   # башня Рожновского: ствол, бак, площадка, лестница спереди
    box(k("Concrete"), (0, 0, .3), (9, 9, 1.8)); lathe(m, (0, 0, 1), (0, 0, 61), [((z - 1) / 60, r) for z, r in ((1, 2.5), (2, 2.5), (2.2, 1.9), (43, 1.9), (46.4, 5.2), (58, 5.2), (61, .4))], 20)
    for z in (9, 17, 25, 33.4, 42.6): lathe(r_, (0, 0, z), (0, 0, z + .4), ((0, 2.06), (1, 2.06)), 20)
    for z in (46.6, 50.4, 54.2, 57.8): lathe(r_, (0, 0, z), (0, 0, z + .24), ((0, 5.3), (1, 5.3)), 20)
    for i in range(4): t = math.pi / 4 + i * math.pi / 2; d = Vector((math.cos(t), math.sin(t), 0)); bar(r_, d * 1.8 + Vector((0, 0, ZP - 5)), d * 7.4 + Vector((0, 0, ZP - .3)), .34)
    for i in range(-11, 12):
        x = i * .5   # решётчатый настил с люком у лестницы
        for y0, y1 in (((-3, 5.6),) if abs(x) < 1.9 else ((-5.6, 5.6),)): bar(r_, (x, y0, ZP), (x, y1, ZP), .14)
    for y in (-3, 0, 3, 5.6): bar(r_, (-5.6, y, ZP - .1), (5.6, y, ZP - .1), .26)
    for s in (-1, 1): bar(r_, (s * 2, -5.6, ZP - .1), (s * 5.6, -5.6, ZP - .1), .26); bar(r_, (s * 2, -5.6, ZP - .1), (s * 2, -3, ZP - .1), .26); bar(r_, (s * 2, -5.6, ZP), (s * 2, -5.6, ZP + 3.2), .2)
    for z in (1.6, 3.2):
        for a, b_ in (((-5.6, -5.6), (-2, -5.6)), ((2, -5.6), (5.6, -5.6)), ((5.6, -5.6), (5.6, 5.6)), ((5.6, 5.6), (-1, 5.6)), ((-5.6, 5.6), (-5.6, -5.6))): bar(r_, (*a, ZP + z), (*b_, ZP + z), .16)
    for i in range(5):
        for x, y in ((-5.6, -5.6 + i * 2.8), (5.6, -5.6 + i * 2.8), *(((-5.6 + i * 2.8, -5.6),) if i != 2 else ()), (-5.6 + i * 2.8, 5.6)): bar(r_, (x, y, ZP), (x, y, ZP + 3.2), .16)
    for x in (-.8, .8): bar(r_, (x, -4.1, .8), (x, -4.1, ZP + 3.4), .2)
    for i in range(33): bar(r_, (-.8, -4.1, 1.6 + i), (.8, -4.1, 1.6 + i), .13)
    for z in (8, 16, 24, 32): [bar(r_, (x, -4.1, z), (x * .8, -1.7, z), .16) for x in (-.8, .8)]
    bar(r_, (3, 0, 1), (3, 0, 44), .3); bar(r_, (3, 0, 44), (3.6, 0, 47), .3); bar(r_, (0, 0, 61), (0, 0, 66), .14)
    sol((0, 0, .3), (9, 9, 1.8)); sol((0, 0, 22), (3.4, 3.4, 42)); sol((0, 0, 52), (8.6, 8.6, 13))
    for c, s in (((0, 1.3, ZP - .1), (11.4, 8.6, .4)), ((-3.85, -4.3, ZP - .1), (3.7, 2.8, .4)), ((3.85, -4.3, ZP - .1), (3.7, 2.8, .4)), ((-3.85, -5.7, ZP + 1.6), (3.7, .3, 3.4)), ((3.85, -5.7, ZP + 1.6), (3.7, .3, 3.4)), ((5.7, 0, ZP + 1.6), (.3, 11.4, 3.4)), ((-5.7, 0, ZP + 1.6), (.3, 11.4, 3.4)), ((2.3, 5.7, ZP + 1.6), (6.6, .3, 3.4))): sol(c, s)
    k.done()

    rng = random.Random(5); k = K("Cellar"); g, b = k("Ground"), k("Brick"); L, HW = 26, 5.2   # погреб под насыпью: портал в -Y, свод внутри
    N = 14; bulge = lambda t: max(0, 1 - max(0, (t - .62) / .38) ** 2) ** .5
    ring = lambda t: [Vector((-math.cos(i / N * math.pi) * (12 * (.35 + .65 * bulge(t))) + mnoise.noise(Vector((i * .7, t * 9, 1))) * .7, -L / 2 + 1 + t * (L + 6), max(0, math.sin(i / N * math.pi)) ** .75 * 11.4 * bulge(t) + mnoise.noise(Vector((i * .7, t * 9, 7))) * .5 - .5)) for i in range(N + 1)]
    R_ = [ring(t / 13) for t in range(14)]
    for A, B in zip(R_, R_[1:]):
        for i in range(N): g.face([A[i], A[i + 1], B[i + 1], B[i]], Q)
    cl = lambda v: Vector((max(-7.9, min(7.9, v.x)), v.y, v.z))
    for a_, b_ in zip(R_[0], R_[0][1:]):   # торец насыпи по бокам от портала
        if abs(a_.x) > 7.9 or abs(b_.x) > 7.9: g.face([a_, cl(a_), cl(b_), b_], Q)
    f = Wall(k, (-8, -L / 2, -.6), *FRONT, 16, 11.4, "Brick"); f.hole(8, 4.7, 5, 8.2, "open", 1.6); f.done(); bw = Wall(k, (8, -L / 2 + 1.6, -.6), *BACK, 16, 11.4, "Brick"); bw.hole(8, 4.7, 5, 8.2, "cut"); bw.done()
    for s in (-1, 1): box(b, (s * 8, -L / 2 + .8, 5.1), (.5, 1.7, 11.4)); box(b, (s * 10.2, -L / 2 + .6, 2), (4.8, 1, 5.2)); box(k("Concrete"), (s * 10.2, -L / 2 + .6, 4.7), (5, 1.3, .3))
    box(k("Concrete"), (0, -L / 2 + .8, 11), (17, 2.4, .6)); box(k("Concrete"), (0, -L / 2 - .1, 8.6), (6.6, .5, .9))
    arch = [Vector((-HW, 0, 0)), Vector((-HW, 0, 5.6))] + [Vector((-math.cos(i / 8 * math.pi) * HW, 0, 5.6 + math.sin(i / 8 * math.pi) * 3.2)) for i in range(1, 8)] + [Vector((HW, 0, 5.6)), Vector((HW, 0, 0))]
    y0, y1 = -L / 2 + 1.6, L / 2 - 1
    for A, B in zip(arch, arch[1:]): b.face([A + Vector((0, y0, 0)), A + Vector((0, y1, 0)), B + Vector((0, y1, 0)), B + Vector((0, y0, 0))], Q)
    b.face([v + Vector((0, y1, 0)) for v in arch][::-1], [(0, 0)] * len(arch)); box(g, (0, 0, .1), (HW * 2, L - 2, .3))
    for y in (-4, 4): [bar(k("Wood"), (s * 4.7, y, 0), (s * 4.7, y, 6), .5) for s in (-1, 1)]; bar(k("Wood"), (-5, y, 6), (5, y, 6), .5)
    c = Vector((-2.4, -L / 2 - .2, 0)); ang = -2.2; R = Matrix.Rotation(ang, 3, "Z")
    for i in range(5): box(k("WoodPlanks"), c + R @ Vector((.45 + i * .92, 0, 4)), (.88, .2, 7.8), (0, 0, ang))
    cyl(k("CorrodedMetal"), (1.5, 5, 8), (1.5, 5, 13.6), .5, 10); lathe(k("CorrodedMetal"), (1.5, 5, 13.9), (1.5, 5, 14.7), ((0, 1), (1, .05)), 10)
    for s in (-1, 1): sol((s * 5.6, 0, 4.6), (.8, L, 9.2)); sol((s * 5.2, -L / 2 + .8, 5), (5.4, 1.6, 11)); sol((s * 8.2, 1.6, 2.6), (4.6, L - 1, 5.2))
    sol((0, L / 2 - .7, 4.6), (11, .8, 9.2)); sol((0, 0, 9.4), (11, L, .8)); sol((0, -L / 2 + .8, 9.6), (5.2, 1.6, 2)); sol((0, L / 2 + 2, 3), (12, 5, 6)); k.done()

    rng = random.Random(3); k = K("Cart"); w = k("WoodPlanks"); d_ = k("Wood")   # телега без одного колеса
    T = Matrix.Rotation(.16, 3, "Y"); O = Vector((0, 0, 2.5)); tp = lambda v: O + T @ Vector(v)
    for i in range(6): box(w, tp((-1.9 + i * .76, 0, 0)), (.7, 9 - (i == 4) * 3, .16), (0, .16, 0))
    for s in (-1, 1):
        for z in (.5, 1.2): box(w, tp((s * 2.35, 0, z)), (.14, 9, .56), (0, .16, 0))
        for y in (-3, 3): bar(d_, tp((s * 2.3, y, -.4)), tp((s * 2.7, y, 1.7)), .26)
        bar(d_, tp((s * 1.6, -4.4, -.3)), (s * 1.9, -11, .3), .3)
    for y in (-3, 3): bar(d_, tp((-3.1, y, -.6)), tp((3.1, y, -.6)), .4)
    def wheel(c, ax, r=1.9):
        c, ax = Vector(c), Vector(ax).normalized(); u = ax.orthogonal().normalized(); v = ax.cross(u); q = lambda i, r_=r, n=16: c + (u * math.cos(i / n * 6.2832) + v * math.sin(i / n * 6.2832)) * r_
        for i in range(16): bar(d_, q(i), q(i + 1), .32); bar(k("CorrodedMetal"), q(i, r + .17), q(i + 1, r + .17), .12)
        for i in range(8): bar(d_, c, q(i * 2), .18)
        cyl(d_, c - ax * .4, c + ax * .4, .42, 8)
    for x, y in ((-3.1, -3), (-3.1, 3), (3.1, 3)): p_ = tp((x, y, -.6)); wheel((p_.x, p_.y, 1.95 if x < 0 else 1.7), (1, 0, .1))
    wheel((5.6, -2, .3), (.1, .15, 1)); sol((0, 0, 1.8), (5.6, 9, 3.4)); k.done()

    rng = random.Random(4); k = K("WarnSign"); w = k("WoodPlanks")   # щит при въезде
    for x in (-3.4, 3.4): bar(k("Wood"), (x, .2, -.6), (x + rng.uniform(-.2, .2), .2, 8), .5)
    for i in range(4): box(w, (rng.uniform(-.2, .2), -.1, 4 + i * 1.02), (9.4 + rng.uniform(-.6, .6), .2, .98), (0, rng.uniform(-.015, .015), 0))
    letters(k, "Plaster", "КРОВОСОСЫ", (0, -.24, 6.2), 1, .06, 8.2); letters(k, "Plaster", "ДАЛЬШЕ НЕ ХОДИ", (0, -.24, 4.3), .8, .06, 8.2); sol((0, 0, 4), (8, .6, 8)); k.done()

    rng = random.Random(9); k = K("Bones"); m = k("Plaster")   # куча костей у лежбища
    def bone(a, b_, r): a, b_ = Vector(a), Vector(b_); lathe(m, a, b_, ((0, r * 1.1), (.05, r * 1.9), (.14, r), (.86, r), (.95, r * 1.9), (1, r * 1.1)), 7)
    def ball(c, s, n=8):
        c = Vector(c); V = [[c + Vector((math.cos(j / n * 6.2832) * math.sin(i / 6 * math.pi) * s[0], math.sin(j / n * 6.2832) * math.sin(i / 6 * math.pi) * s[1], math.cos(i / 6 * math.pi) * s[2])) for j in range(n)] for i in range(7)]
        for A, B in zip(V, V[1:]):
            for j in range(n): m.face([A[j], B[j], B[(j + 1) % n], A[(j + 1) % n]], Q)
    for i in range(16): t, r = rng.uniform(0, 6.28), rng.uniform(0, 2.4); a = Vector((math.cos(t) * r, math.sin(t) * r, rng.uniform(.1, .5))); t = rng.uniform(0, 6.28); bone(a, a + Vector((math.cos(t) * 1.7, math.sin(t) * 1.7, rng.uniform(-.1, .4))), .1)
    for i in range(6):   # рёбра
        P_ = [Vector((-1 + i * .42, -.9 + 1.0 * (1 - math.cos(j / 6 * 3.0)), .15 + math.sin(j / 6 * 3.0) * 1.15)) for j in range(7)]
        for a, b_ in zip(P_, P_[1:]): bar(m, a, b_, .1)
    bone((-1.4, -.9, .2), (1.6, -.9, .2), .14)
    for x, y, q in ((2.1, .9, .4), (-2, 1.3, 2.2)):
        ball((x, y, .5), (.55, .5, .46)); bone((x, y, .4), (x + math.cos(q) * 1.4, y + math.sin(q) * 1.4, .25), .2); [box(k("Slate"), (x + math.cos(q + s) * .46, y + math.sin(q + s) * .42, .66), (.2, .2, .2)) for s in (-.6, .6)]
    k.done()

if PART == "arena":
    # ангар: зал с распорядителем, за сеткой ринг, над ним галереи. Ворота в торце -X, конёк вдоль X
    k = K("Arena"); W, D, H, RH = 66, 50, 17, 7; X, G, ZG = -16.5, 19.4, 8.6; r_ = k("CorrodedMetal"); c_ = k("Concrete"); door = (D / 2 - 6, 0, D / 2 + 6, 11)
    wl = walls(k, W, D, H, 0, "Brick"); wl[2].hole(D / 2, 5.5, 12, 11, "open", 1.2)
    for w_ in wl[:2]: [w_.hole(6 + i * 9, 13.4, 5.6, 3.2, "window", 1.2) for i in range(7)]
    for y in (7, 43): wl[2].hole(y, 13.4, 5, 3.2, "window", 1.2)
    for y in (9, 41): wl[3].hole(y, 13.4, 5, 3.2, "window", 1.2)
    for n, w_ in enumerate(wl):
        w_.done(); inner(w_, "Plaster", 1.15); keep = w_.holes; w_.holes = [q for q in keep if q[4] == "open"]; solids(w_, 1.2); w_.holes = keep
        for a, b in (((0, 19), (31, 50)) if n == 2 else ((0, w_.W),)): w_.beam(c_, (a + b) / 2, .7, .1, b - a + .4, 1.6, .5)
        for i in range(round(w_.W / 9) + 1):
            x = w_.W * i / round(w_.W / 9)
            if n != 2 or abs(x - D / 2) > 7: w_.beam(k("Brick"), x, H / 2, .25, 1.5, H, .7)
        w_.beam(c_, w_.W / 2, H - .4, .3, w_.W + .8, .9, .9)
    wl[2].beam(c_, D / 2, 11.5, .2, 14, 1.1, .8)
    gables(W, D, H, RH, .02, "Metal"); roofing(W, D, H + .3, RH, .035, (), 1.6)
    for x in [-29 + i * 8.4 for i in range(8)]:   # фермы
        bar(r_, (x, -D / 2 + 1, H - .5), (x, D / 2 - 1, H - .5), .5); up = lambda y: H - .5 + (RH - .4) * (1 - abs(y) / (D / 2)); Y = [-24, -18, -12, -6, 0, 6, 12, 18, 24]
        for a, b in zip(Y, Y[1:]): bar(r_, (x, a, up(a)), (x, b, up(b)), .42); bar(r_, (x, a, H - .5), (x, a, up(a)), .24); bar(r_, (x, a if a < 0 else b, H - .5), (x, b if a < 0 else a, up(b if a < 0 else a)), .24)
    box(c_, (0, 0, .1), (W - 2, D - 2, .4)); sol((0, 0, -.7), (W - 1, D - 1, 2))
    box(k("Ground"), (7.6, 0, .32), (47.8, D - 2.4, .24)); sol((7.6, 0, .2), (47.8, D - 2.4, .44))
    # барьер с сеткой между залом и рингом
    for s_ in (-1, 1):
        box(c_, (X, s_ * 13.9, 2), (1.1, 20.4, 3.8)); box(c_, (X, s_ * 13.9, 4), (1.4, 20.6, .3))
        for y, h_ in ((3.7, 13), (7.6, 13), (11.5, 13), (15.4, 13), (19.4, 13), (23.9, ZG - .4)): bar(r_, (X, s_ * y, 0), (X, s_ * y, h_), .34)
        for z, y in ((4.4, 23.9), (ZG - .5, 23.9), (12.9, 19.4)): bar(r_, (X, s_ * 3.7, z), (X, s_ * y, z), .24)
        def net(y0, y1, z0, z1, st=.6):   # ромбы проволоки, обрезанные по рамке
            w, h_ = y1 - y0, z1 - z0
            for i in range(1, int((w + h_) / st) + 1):
                t = i * st; A_, B_ = (min(t, w), max(0, t - w)), (max(0, t - h_), min(t, h_))
                for f_ in (lambda y: y0 + y, lambda y: y1 - y): bar(r_, (X, s_ * f_(A_[0]), z0 + A_[1]), (X, s_ * f_(B_[0]), z0 + B_[1]), .07)
        net(3.7, 19.4, 4.4, 12.8); net(19.4, 23.9, 4.4, ZG - .5)   # выше настила галерея открыта: сюда выходит лестница
    bar(r_, (X, -3.7, 12.9), (X, 3.7, 12.9), .3); bar(r_, (X, -3.7, 8.8), (X, 3.7, 8.8), .4)
    for i in range(10): bar(r_, (X, -3.3 + i * .73, 8.8), (X, -3.3 + i * .73, 12.9), .12)
    for x, face in ((X, -1), (31.4, -1)):   # ворота бойца и ворота противника
        box(k("Metal"), (x, 0, 4.5), (.3, 7, 8.2)); [bar(r_, (x + face * .2, y, .4), (x + face * .2, y, 8.6), .34) for y in (-3.4, -1.1, 1.1, 3.4)]; [bar(r_, (x + face * .24, -3.4, z), (x + face * .24, 3.4, z), .34) for z in (.8, 4.4, 8.3)]
        if x == X: [bar(r_, (x + .2, y, .4), (x + .2, y, 8.6), .3) for y in (-3.4, 0, 3.4)]; [bar(r_, (x + .24, -3.4, z), (x + .24, 3.4, z), .3) for z in (.8, 4.4, 8.3)]
        for i in range(7): box(k("Plastic" if i % 2 else "Rubber"), (x + face * .42, -3 + i, 6.4), (.06, 1, .7))
    for y in (-4.2, 4.2): box(c_, (31.3, y, 4.8), (1.2, 1.2, 9.6))
    box(c_, (31.3, 0, 9.6), (1.2, 9.6, 1.1))
    sol((X, 0, 4.3), (.8, D - 2, 8.6)); sol((X, 0, 12.8), (.5, 2 * G - .6, 8.6))
    # галереи и лестницы к ним
    for s_ in (-1, 1):
        y1 = 23.8; yc = s_ * (G + y1) / 2
        for i in range(49):
            if rng.random() > .02: box(k("WoodPlanks"), (-17 + i, yc, ZG - .1), (.95, y1 - G + .2, .2), (rng.uniform(-.008, .008), 0, 0))
        sol((7.4, yc, ZG - .2), (49.4, y1 - G + .4, .4))
        for y in (G + .1, y1 - .4): bar(r_, (-17.4, s_ * y, ZG - .4), (31.6, s_ * y, ZG - .4), .5)
        for i in range(6): x = -16.6 + i * 9.4; bar(r_, (x, s_ * (G + .1), 0), (x, s_ * (G + .1), ZG + 3.4), .46); sol((x, s_ * (G + .1), ZG / 2), (.6, .6, ZG)); bar(r_, (x, s_ * (G + .1), ZG - 2.6), (x + 2.4 * (1 if i < 5 else -1), s_ * (G + .1), ZG - .5), .24)
        for z in (1.7, 3.4): bar(r_, (-16.6, s_ * (G + .1), ZG + z), (31.6, s_ * (G + .1), ZG + z), .2)
        for i in range(60): x = -16.4 + i * .8; bar(r_, (x, s_ * (G + .1), ZG), (x, s_ * (G + .1), ZG + 3.4), .07)
        sol((7.4, s_ * G, ZG + 1.8), (49, .3, 3.6))
        n = 14
        for i in range(n): x, z = -27.4 + 10.2 * (i + .5) / n, .3 + (ZG - .3) * (i + 1) / n; box(k("WoodPlanks"), (x, yc, z - .1), (.9, y1 - G - .3, .2)); sol((x, yc, z - .35), (.74, y1 - G, .7))   # до стены остаётся площадка в четыре шага
        for y in (G + .2, y1 - .3): bar(r_, (-27.5, s_ * y, .2), (-17.2, s_ * y, ZG - .3), .4)
        for z in (0, 3.2): bar(r_, (-27.3, s_ * (G + .1), .4 + z), (-17.2, s_ * (G + .1), ZG + z), .2)
        for i in range(8): t = i / 7; bar(r_, (-27.3 + 10.1 * t, s_ * (G + .1), .4 + (ZG - .4) * t), (-27.3 + 10.1 * t, s_ * (G + .1), 3.6 + (ZG - .4) * t), .16)
        # створка ворот снаружи на рельсе
        for i in range(7): box(k("Metal"), (-W / 2 - .75, s_ * (6.6 + i), 5.6), (.14, .97, 11), (0, 0, rng.uniform(-.02, .02)))
        for z in (1, 5.4, 10.4): bar(r_, (-W / 2 - .95, s_ * 6.2, z), (-W / 2 - .95, s_ * 13.2, z), .34)
        bar(r_, (-W / 2 - .95, s_ * 6.4, 1), (-W / 2 - .95, s_ * 13, 10.4), .24); sol((-W / 2 - .8, s_ * 9.7, 5.5), (.5, 7, 11), 0)
    bar(r_, (-W / 2 - .8, -14, 11.5), (-W / 2 - .8, 14, 11.5), .4)
    # бетонные блоки на ринге
    for x, y, a, two in ((-5, -10, .1, 0), (-3, 9, 1.5, 1), (10, -2, .75, 0), (19, 11, 1.4, 0), (18, -12, .15, 1), (26, 2, 1.62, 0)):
        for q in range(1 + two): box(c_, (x, y, 1.95 + q * 3.05), (6.4, 2.4, 3), (0, 0, a + q * .12), .05); [bar(r_, (x + v * math.cos(a), y + v * math.sin(a), 3.4 + q * 3.05), (x + v * math.cos(a) + .5, y + v * math.sin(a), 3.8 + q * 3.05), .14) for v in (-2, 2)]
        sol((x, y, 1.9 + two * 1.5), (6.4, 2.4, 3.1 + two * 3), a)
    for i in range(60): x, y = rng.uniform(-14, 30), rng.uniform(-22, 22); q = rng.uniform(.15, .5); box(c_, (x, y, .45), (q, q * .8, q * .5), [rng.uniform(-.5, .5) for _ in range(3)])
    k.done()

    k = K("ArenaSign")   # вывеска над воротами
    for i in range(4): box(k("Metal"), (-7.2 + i * 4.8, 0, 2.2), (4.7, .16, 4.4), (0, rng.uniform(-.01, .01), 0))
    for z in (0, 2.2, 4.4): bar(k("CorrodedMetal"), (-9.8, .3, z), (9.8, .3, z), .3)
    letters(k, "Plaster", "АРЕНА", (0, -.25, .75), 2.9, .3, 15)
    for x in (-6, 0, 6): bar(k("CorrodedMetal"), (x, .2, 4.4), (x, -2.4, 5.4), .16); lathe(k("CorrodedMetal"), (x, -2.4, 5.5), (x, -2.7, 4.7), ((0, .2), (.4, .4), (1, .9)), 10)
    k.done()

    k = K("ArenaLamp")   # подвесной светильник: верёвка вверх, свет вниз
    bar(k("CorrodedMetal"), (0, 0, 0), (0, 0, 3.2), .1); lathe(k("CorrodedMetal"), (0, 0, .2), (0, 0, -1), ((0, .3), (.3, .5), (1, 1.5)), 14, False); lathe(k("Metal"), (0, 0, -1), (0, 0, .1), ((0, 1.44), (.75, .46), (1, .2)), 14, False)
    k.done()

if PART in ("scrap", "farm"):
    def tyre(c, ax, r=1.55, w=.9):
        c, ax = Vector(c), Vector(ax).normalized(); lathe(k("Rubber"), c - ax * w / 2, c + ax * w / 2, ((.12, r * .56), (0, r * .74), (.06, r * .93), (.26, r), (.74, r), (.94, r * .93), (1, r * .74), (.88, r * .56), (.12, r * .56)), 14, False)
    def disc(c, ax, r, mat="CorrodedMetal", w=.3):
        c, ax = Vector(c), Vector(ax).normalized(); lathe(k(mat), c - ax * w / 2, c + ax * w / 2, ((0, r), (.4, r * .55), (.6, r * .55), (1, r)), 12)

if PART == "scrap":   # «Свалка»: кучи лома, плющеные машины, бульдозер, будка копателей
    def barrel(c, ax):
        c, ax = Vector(c), Vector(ax).normalized(); lathe(k("CorrodedMetal" if rng.random() < .7 else "Metal"), c - ax * 1.6, c + ax * 1.6, ((0, 1), (.03, 1.05), (.32, 1), (.34, 1.06), (.37, 1), (.63, 1), (.66, 1.06), (.69, 1), (.97, 1.05), (1, 1)), 12)
    def shell(o, a, tilt, squash=1.0, mat="CorrodedMetal"):
        """Кузов легковушки без стёкол и колёс."""
        R = Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(tilt[0], 3, "X") @ Matrix.Rotation(tilt[1], 3, "Y"); m = k(mat); p = lambda x, y, z: Vector(o) + R @ Vector((x + mnoise.noise(Vector((x, y, z)) * .6 + Vector(o)) * .22, y, z * squash + mnoise.noise(Vector((x * .9, y, 3)) + Vector(o)) * .3 * (1.3 - squash)))
        S = [(-4.6, .7, 1.7, 1.7), (-4.4, .5, 2.4, 1.85), (-2.2, .5, 2.7, 1.9), (2.1, .5, 2.75, 1.9), (4.2, .5, 2.6, 1.85), (4.6, .7, 1.9, 1.7)]
        ring = [[p(x, -w, lo), p(x, -w, hi), p(x, w, hi), p(x, w, lo)] for x, lo, hi, w in S]
        for A, B in zip(ring, ring[1:]):
            for j in range(4): f = [A[j], A[(j + 1) % 4], B[(j + 1) % 4], B[j]]; m.face(f, Q); m.face(f[::-1], Q)
        m.face(ring[0][::-1], Q); m.face(ring[-1], Q)
        C = [p(-2, -1.55, 2.7), p(-1.2, -1.35, 4.3), p(1.3, -1.35, 4.35), p(2.4, -1.6, 2.7)]; D = [p(-2, 1.55, 2.7), p(-1.2, 1.35, 4.3), p(1.3, 1.35, 4.35), p(2.4, 1.6, 2.7)]
        f = [C[1], C[2], D[2], D[1]]; m.face(f, Q); m.face(f[::-1], Q)
        for E in (C, D):
            for a_, b_ in zip(E, E[1:]): bar(m, a_, b_, .24)
            bar(m, (E[1] + E[2]) / 2, p(.1, -1.6 if E is C else 1.6, 2.7), .24)
        for q in ((0, 0), (3, 3)): bar(m, C[q[0]], D[q[1]], .2)
        for x in (-2.9, 2.9) if squash > .5 else (): [disc(p(x, s * 1.95, .9), R @ Vector((0, 1, 0)), .95, "Slate", .2) for s in (-1, 1)]
    def heap(name, seed, R_, H_, n, cars):
        global rng, k; rng = random.Random(seed); k = K(name); top = lambda x, y: H_ * max(0, 1 - (math.hypot(x, y * 1.25) / R_) ** 1.4) + mnoise.noise(Vector((x * .3, y * .3, seed))) * .8
        g = k("Ground"); N, M_ = 18, 7; L_ = [[Vector((math.cos(j / N * 6.2832) * R_ * i / M_, math.sin(j / N * 6.2832) * R_ * i / M_ / 1.25, 0)) for j in range(N)] for i in range(M_ + 1)]
        for row in L_:
            for v in row: v.z = top(v.x, v.y) - .6 - (2.4 if row is L_[-1] else 0)
        for A, B in zip(L_, L_[1:]):
            for j in range(N): g.face([A[j], B[j], B[(j + 1) % N], A[(j + 1) % N]], Q)
        for i in range(n):
            t, d = rng.uniform(0, 6.283), R_ * math.sqrt(rng.random()) * .95; x, y = math.cos(t) * d, math.sin(t) * d / 1.25; z = top(x, y); q = rng.random(); r3 = [rng.uniform(-.7, .7), rng.uniform(-.7, .7), rng.uniform(0, 6.3)]; v = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-.1, .8))).normalized()
            if q < .26: box(k("CorrodedMetal" if rng.random() < .75 else "Metal"), (x, y, z + .1), (rng.uniform(2, 5), rng.uniform(1.4, 3), .1), r3, .22)          # лист
            elif q < .44: a = Vector((x, y, z - .6)); cyl(k("CorrodedMetal"), a, a + v * rng.uniform(3, 7.5), rng.uniform(.12, .42), 8)                          # труба
            elif q < .56: a = Vector((x, y, z - .5)); bar(k("CorrodedMetal"), a, a + v * rng.uniform(4, 8), rng.uniform(.3, .6))                               # балка
            elif q < .68: tyre((x, y, z + .3), (v.x * .5, v.y * .5, 1), rng.uniform(1.1, 1.7))
            elif q < .77: barrel((x, y, z + .5), v)
            elif q < .85: box(k("Plaster"), (x, y, z + .8), (2, 1.9, rng.choice((2.6, 4.4))), r3, .06); box(k("Slate"), (x, y, z + .8), (1.2, 2.02, 1.2), r3)       # плита, холодильник
            elif q < .93: box(k("Concrete"), (x, y, z), (rng.uniform(2, 4.4), rng.uniform(1.4, 2.6), rng.uniform(.5, .9)), r3, .15)
            else: box(k("WoodPlanks"), (x, y, z + .2), (rng.uniform(3, 6), .8, .2), r3)
        for i in range(n // 5):   # торчащая арматура
            t, d = rng.uniform(0, 6.283), R_ * rng.uniform(.1, .8); a = Vector((math.cos(t) * d, math.sin(t) * d / 1.25, 0)); a.z = top(a.x, a.y) - .3; b_ = a + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(1.6, 3.4))); c = b_ + Vector((rng.uniform(-1.6, 1.6), rng.uniform(-1.6, 1.6), rng.uniform(-.6, .8))); bar(k("CorrodedMetal"), a, b_, .1); bar(k("CorrodedMetal"), b_, c, .1)
        for x, y, a, tl, sq in cars: shell((x, y, top(x, y) - .5), a, tl, sq); sol((x, y, top(x, y) + 1), (8.4, 3.8, 3 * sq), a)
        for f_, zf in ((.84, .3), (.6, .62), (.34, .9)): sol((0, 0, H_ * zf / 2 - .8), (R_ * 1.7 * f_, R_ * 1.7 * f_ / 1.25, H_ * zf + .4), .4)
        k.done()
    heap("ScrapHeapA", 11, 15, 7, 74, ((-5, -4, .5, (.25, -.2), .9), (6, 3, 2.3, (-.4, .15), .75)))
    heap("ScrapHeapB", 23, 12, 5, 58, ((1, -3, -.4, (.5, .1), .8),))
    heap("ScrapHeapC", 37, 9, 3.4, 40, ())

    rng = random.Random(4); k = K("CarStack")   # плющеные кузова стопками
    for x, n in ((0, 4), (5, 2)):
        for i in range(n): shell((x, rng.uniform(-.3, .3), i * 1.75 - .3), math.pi / 2 + rng.uniform(-.12, .12), (rng.uniform(-.04, .04), rng.uniform(-.04, .04)), .42, "CorrodedMetal" if (i + n) % 3 else "Metal")
        sol((x, 0, n * .9), (4.2, 9.4, n * 1.8))
    k.done()
    rng = random.Random(6); k = K("TyrePile")
    for x, y, n in ((0, 0, 6), (3.3, .4, 4), (1.5, 3, 5), (-3, 1.2, 3)):
        for i in range(n): tyre((x + rng.uniform(-.2, .2), y + rng.uniform(-.2, .2), .45 + i * .9), (rng.uniform(-.05, .05), rng.uniform(-.05, .05), 1), 1.6)
        sol((x, y, n * .45), (2.8, 2.8, n * .9))
    for x, y, a in ((-3, -3.4, .4), (4.8, -3, 1.4), (6.4, 3.4, 2.2)): tyre((x, y, .7), (math.cos(a) * .7, math.sin(a) * .7, .8), 1.6)
    k.done()
    k = K("ConcreteRings")   # кольца для колодцев
    for x, y, z, ax in ((0, 0, 2.6, (1, .1, 0)), (5.6, .8, 2.6, (1, -.15, 0)), (-1, 7, 1.7, (0, .06, 1))):
        c, a = Vector((x, y, z)), Vector(ax).normalized(); lathe(k("Concrete"), c - a * 1.8, c + a * 1.8, ((0, 2.1), (0, 2.6), (1, 2.6), (1, 2.1), (0, 2.1)), 20, False)
        if a.z > .5: sol((x, y, 1.7), (4.6, 4.6, 3.6))
        else: [sol((x, y + s * 2.2, 2.6), (3.6, .7, 3.4)) for s in (-1, 1)]; sol((x, y, 4.9), (3.6, 3.4, .5)); sol((x, y, .2), (3.6, 3.2, .5))
    k.done()

    rng = random.Random(15); k = K("Dozer"); m, r_ = k("Metal"), k("CorrodedMetal"); s_ = k("Slate")   # бульдозер, отвал в -Y
    for s in (-1, 1):
        x = s * 3.5; P_ = [(-5.2, 1.3), (-4.4, .25), (4.2, .25), (5.2, 1.5), (4.6, 2.9), (-4.4, 2.6)]
        for (y0, z0), (y1, z1) in zip(P_, P_[1:] + P_[:1]):
            L = math.hypot(y1 - y0, z1 - z0); n = max(1, round(L / .75))
            for i in range(n): t = (i + .5) / n; box(r_, (x, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t), (1.7, L / n - .08, .22), (math.atan2(z1 - z0, y1 - y0), 0, 0))
        for y, z, r in ((-4.2, 1.45, 1), (4.2, 1.6, 1.15)): cyl(s_, (x - .5, y, z), (x + .5, y, z), r, 14)
        for i in range(5): cyl(s_, (x - .5, -2.8 + i * 1.4, .9), (x + .5, -2.8 + i * 1.4, .9), .55, 10)
        box(m, (x, 0, 1.6), (.7, 7.6, .8)); bar(r_, (s * 4.7, 0, 1.4), (s * 4.7, -7.4, 1.2), .6)
    box(m, (0, -2, 3.6), (3.8, 6, 3)); box(m, (0, -2.2, 5.2), (3.4, 5.4, .3)); box(r_, (0, -5.1, 3.5), (3.4, .2, 2.6)); [box(s_, (0, -5.22, 2.6 + i * .42), (2.8, .1, .2)) for i in range(5)]
    box(m, (0, 2.6, 3), (5, 3.8, 1.8)); cyl(r_, (1, -2.6, 5.2), (1, -2.6, 7.4), .25, 10)
    for x in (-2.3, 2.3): [bar(m, (x, y, 3.8), (x, y, 8.4), .34) for y in (.9, 4.4)]; box(m, (x, 2.6, 4.7), (.16, 3.5, 1.8))
    box(m, (0, 2.6, 8.5), (5.2, 4.2, .3), (.02, .03, 0)); box(m, (0, .9, 4.7), (4.6, .16, 1.8)); box(s_, (0, 3, 4.6), (2, 1.8, .4)); box(s_, (0, 3.9, 5.6), (2, .4, 1.8)); [bar(s_, (x, 1.6, 4), (x * 1.2, 1.7, 5.6), .1) for x in (-.5, .1, .7)]
    B_ = [Vector((0, -7.5 - .7 * math.cos((i / 6 - .5) * 2.4) * -1.2, .1 + i * .62)) for i in range(7)]
    for A, B in zip(B_, B_[1:]):
        F_ = [Vector((-5.4, A.y, A.z)), Vector((5.4, A.y, A.z)), Vector((5.4, B.y, B.z)), Vector((-5.4, B.y, B.z))]; r_.face(F_, Q); r_.face(F_[::-1], Q)
    for x in (-5.4, 0, 5.4): bar(r_, (x, -6.2, .4), (x, -6.4, 3.6), .3)
    for s in (-1, 1): bar(r_, (s * 1.7, -5, 3.4), (s * 1.7, -6.4, 1.6), .3)
    sol((0, 0, 1.6), (9, 10.4, 3.2)); sol((0, -2, 4.4), (3.8, 6, 2)); sol((0, -6.8, 2), (10.8, 1.4, 4)); sol((0, 2.6, 6), (5, 3.8, 5.2)); k.done()

    rng = random.Random(19); k = K("DigShack"); m, r_ = k("Metal"), k("CorrodedMetal"); W, D, H = 16, 12, 8   # будка из листов: вход в -Y
    for x, y in ((-W / 2, -D / 2), (W / 2, -D / 2), (-W / 2, D / 2), (W / 2, D / 2), (-2, -D / 2), (3.2, -D / 2)): bar(k("Wood"), (x, y, -.6), (x, y, H + (1.4 if y < 0 else 0)), .5)
    def sheets(o, u, L, h0, h1, skip=()):
        n = round(L / 1.9)
        for i in range(n):
            x = L * (i + .5) / n
            if any(a < x < b for a, b in skip): continue
            h = h0 + (h1 - h0) * i / n; p_ = Vector(o) + Vector((*u, 0)) * x; box(rng.choice((m, r_, r_)), (p_.x + rng.uniform(-.05, .05), p_.y, h / 2), (2.1, .1, h - rng.uniform(0, .5)), (0, rng.uniform(-.03, .03), math.atan2(u[1], u[0])))
    sheets((-W / 2, -D / 2 - .2, 0), (1, 0), W, H + 1, H + 1, ((6, 11.2),)); sheets((-W / 2, D / 2 + .2, 0), (1, 0), W, H, H); sheets((-W / 2 - .2, -D / 2, 0), (0, 1), D, H + 1, H, ()); sheets((W / 2 + .2, -D / 2, 0), (0, 1), D, H + 1, H, ((4.6, 7.4),))
    box(m, (W / 2 + .2, 0, 1.6), (.1, 2.8, 3.2)); box(r_, (.6, -D / 2 - .2, H + .4), (5.2, .1, 1.2))
    a = math.atan2(1.4, D)
    for i in range(9): box(rng.choice((m, r_)), (-W / 2 - .3 + i * 2.08, 0, H + .9), (2.2, D + 2.4, .1), (-a, rng.uniform(-.02, .02), 0))
    for i in range(5): tyre((-6 + i * 3, rng.uniform(-3.4, 3.4), H + 1.4), (0, .12, 1), 1.3)
    box(k("WoodPlanks"), (0, 0, .12), (W - .6, D - .6, .3)); sol((0, 0, 0), (W - .4, D - .4, .5))
    for c, s in (((-5, -D / 2 - .1, 4.4), (6, .4, 8.8)), ((5.6, -D / 2 - .1, 4.4), (4.8, .4, 8.8)), ((.6, -D / 2 - .1, H + .5), (5.2, .4, 1.4)), ((0, D / 2 + .1, 4), (W, .4, 8)), ((-W / 2 - .1, 0, 4.2), (.4, D, 8.4)), ((W / 2 + .1, 0, 4.2), (.4, D, 8.4)), ((0, 0, H + .9), (W + 1, D + 2, .3))): sol(c, s)
    k.done()

if PART == "farm":   # «Тёмная долина»: коровник, силосная башня, контора, трактор, загон, тюки, стела
    rng = random.Random(1974); k = K("Cowshed"); W, D, H, RH = 72, 28, 10, 7.5; c_, r_ = k("Concrete"), k("CorrodedMetal")
    wl = walls(k, W, D, H, 0, "Brick")
    for w_ in wl[:2]: [w_.hole(6 + i * 7.5, 6.6, 3.4, 2.8, "cut") for i in range(9)]
    for w_ in wl[2:]: w_.hole(D / 2, 4.6, 10, 9.2, "cut")
    wl[1].hole(38, 8.2, 9, 3.6, "cut")   # пролом над обвалом
    for n, w_ in enumerate(wl):
        w_.done(); inner(w_, "Plaster", 1.1); solids(w_, 1.1)
        for h in w_.holes:
            x0, z0, x1, z1 = h[:4]; A = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
            for (ax, az), (bx, bz) in zip(A, A[1:] + A[:1]): k("Brick").face([w_.at(bx, bz), w_.at(bx, bz, -1.1), w_.at(ax, az, -1.1), w_.at(ax, az)], Q)
            if h[3] - h[1] < 3: sash(w_, h, "Wood")
        for a, b in ([(0, D / 2 - 5), (D / 2 + 5, D)] if n > 1 else [(0, W)]): w_.beam(c_, (a + b) / 2, .5, .1, b - a + .3, 1.2, .5)
        for i in range(round(w_.W / 7.5) + 1):
            x = min(w_.W - .1, 2.2 + i * 7.5) if n < 2 else w_.W * i / round(w_.W / 7.5)
            if n < 2 or abs(x - D / 2) > 5.8: w_.beam(k("Brick"), x, H / 2, .2, 1.2, H, .5)
        for q in range(5): w_.beam(k("Plaster"), rng.uniform(4, w_.W - 4) if n < 2 else rng.choice((3, w_.W - 3)), rng.uniform(1.6, 3), .03, rng.uniform(2, 4), rng.uniform(.8, 2), .1)
    gone = ((1, -8, 9), (-1, -3, 4)); gables(W, D, H, RH, .06, "WoodPlanks"); roofing(W, D, H, RH, .07, gone, 1.6)
    box(c_, (0, 0, .05), (W - 2, D - 2, .4)); sol((0, 0, -.7), (W - 1, D - 1, 1.9))
    for s in (-1, 1):
        for i in range(9):
            x = -W / 2 + 6 + i * 7.5; bar(k("Wood"), (x, s * 5, 0), (x, s * 5, H + RH * .6), .6); sol((x, s * 5, 5), (.6, .6, 10))
            if not -9 < x < 10: bar(k("Wood"), (x, s * 5, H - .3), (x, s * (D / 2 - .8), H - .3), .44)
            for z in (1.4, 3, 4.4):   # перегородки стойл
                if rng.random() > .14: bar(r_, (x, s * 5.2, z), (x, s * (D / 2 - 1.4), z - (rng.random() < .1) * .8), .16)
            sol((x, s * 9.4, 2.4), (.3, 8, 4.4))
        bar(k("Wood"), (-W / 2 + 3, s * 5, H + RH * .6), (-10, s * 5, H + RH * .6), .5); bar(k("Wood"), (12, s * 5, H + RH * .6), (W / 2 - 3, s * 5, H + RH * .6), .5)
        for a, b in ((-W / 2 + 6, -9), (11, W / 2 - 6)): box(c_, ((a + b) / 2, s * (D / 2 - 2.2), 1), (b - a, .3, 1.8)); box(c_, ((a + b) / 2, s * (D / 2 - 1.5), .5), (b - a, 1.6, .5))
        for i in range(8): x = -W / 2 + 9.7 + i * 7.5; box(k("Ground"), (x, s * 9, .3), (6, 6, .3), (0, 0, rng.uniform(-.1, .1)), .3)
    for i in range(14): a = Vector((rng.uniform(-8, 9), rng.uniform(0, 11), rng.uniform(.4, 1.4))); bar(k("Wood"), a, a + Vector((rng.uniform(-6, 6), rng.uniform(-5, 5), rng.uniform(.4, 6))), .42)   # обвал
    for i in range(20): box(k("Metal"), (rng.uniform(-8, 9), rng.uniform(-3, 11), rng.uniform(.4, 1.8)), (3.4, 3, .1), (rng.uniform(-.5, .5), rng.uniform(-.5, .5), rng.uniform(0, 3)))
    for i in range(30): box(k("Brick"), (rng.uniform(-10, 11), rng.uniform(4, 12.4), rng.uniform(.3, .7)), (.9, .5, .4), [rng.uniform(-.6, .6) for _ in range(3)])
    sol((1, 7, 1), (9, 6, 1.4))
    for i in range(7):   # фонари под коньком
        x = -31 + i * 10
        if not -9 < x < 10: bar(r_, (x, 0, H + RH - .5), (x, 0, H + 1), .08); lathe(r_, (x, 0, H + 1.2), (x, 0, H + .3), ((0, .2), (.4, .4), (1, 1)), 10, False)
    for s in (-1, 1):   # створка ворот на рельсе
        bar(r_, (s * (W / 2 + .5), -12.4, 9.7), (s * (W / 2 + .5), 12.4, 9.7), .3)
        for i in range(5): box(k("WoodPlanks"), (s * (W / 2 + .5), s * (5.6 + i * 1.1), 4.8), (.2, 1.05, 9.4), (0, 0, 0), .03)
        for z in (1.4, 8): bar(k("Wood"), (s * (W / 2 + .7), s * 5.2, z), (s * (W / 2 + .7), s * 10.6, z), .4)
    k.done()

    rng = random.Random(41); k = K("Silo"); b, r_ = k("Brick"), k("CorrodedMetal"); R0, HS, N = 8, 44, 24   # силосная башня: внутри пусто, проём в -Y
    pt = lambda i, r, z: Vector((math.sin(i / N * 6.2832) * r, -math.cos(i / N * 6.2832) * r, z))
    crown = [HS - (3.5 + 5 * abs(math.sin(i * 1.7)) if 8 < i < 14 else 0) for i in range(N)]   # край сзади обвалился
    dz = 7.6
    for i in range(N):
        j = (i + 1) % N; a0 = 0 if i not in (0, N - 1) else dz; t0, t1 = crown[i], crown[j]
        b.face([pt(i, R0, a0), pt(j, R0, a0), pt(j, R0, t1), pt(i, R0, t0)], Q); b.face([pt(j, R0 - .9, a0), pt(i, R0 - .9, a0), pt(i, R0 - .9, t0), pt(j, R0 - .9, t1)], Q); b.face([pt(i, R0, t0), pt(j, R0, t1), pt(j, R0 - .9, t1), pt(i, R0 - .9, t0)], Q)
        ang = (i + .5) / N * 6.2832; w = 2 * R0 * math.tan(math.pi / N) + .1
        if a0: sol((math.sin(ang) * 7.6, -math.cos(ang) * 7.6, (dz + 14) / 2), (w, 1, 14 - dz), ang)
        else: sol((math.sin(ang) * 7.6, -math.cos(ang) * 7.6, HS / 2), (w, 1, HS), ang)
    for i, q in ((1, 1), (N - 1, -1)): F_ = [pt(i, R0, 0), pt(i, R0, dz), pt(i, R0 - .9, dz), pt(i, R0 - .9, 0)]; b.face(F_, Q); b.face(F_[::-1], Q)
    F_ = [pt(N - 1, R0, dz), pt(0, R0, dz), pt(1, R0, dz), pt(1, R0 - .9, dz), pt(0, R0 - .9, dz), pt(N - 1, R0 - .9, dz)]; b.face(F_[::-1], [(0, 0)] * 6); b.face(F_, [(0, 0)] * 6)
    for z in (9, 17, 25, 33): lathe(r_, (0, 0, z), (0, 0, z + .5), ((0, R0 + .06), (0, R0 + .22), (1, R0 + .22), (1, R0 + .06)), N, False)
    lathe(k("Concrete"), (0, 0, -1), (0, 0, .35), ((0, R0 + .6), (1, R0 + .6)), N); sol((0, 0, -.4), (16.6, 16.6, 1.5))
    for x in (-.8, .8): bar(r_, (R0 + 1, x, 1), (R0 + 1, x, HS + 2), .2)
    for i in range(43): bar(r_, (R0 + 1, -.8, 1.6 + i), (R0 + 1, .8, 1.6 + i), .12)
    for z in (6, 14, 22, 30, 38): [bar(r_, (R0 + 1, x, z), (R0 - .2, x, z), .14) for x in (-.8, .8)]
    for i in range(9): t = -2 + i * .5; a = Vector((math.cos(t) * (R0 - .6), math.sin(t) * (R0 - .6), HS)); bar(r_, a, (0, 0, HS + 5), .22)
    for i in range(6): t = -1.75 + i * .5; F_ = [Vector((math.cos(t) * R0, math.sin(t) * R0, HS + .1)), Vector((math.cos(t + .48) * R0, math.sin(t + .48) * R0, HS + .1)), Vector((math.cos(t + .3) * .8, math.sin(t + .3) * .8, HS + 4.8)), Vector((math.cos(t) * .8, math.sin(t) * .8, HS + 4.8))]; k("Metal").face(F_, Q); k("Metal").face(F_[::-1], Q)
    for i in range(22): t, d = rng.uniform(0, 6.28), rng.uniform(1, 6); box(b, (math.cos(t) * d, math.sin(t) * d, .5), (.9, .5, .4), [rng.uniform(-.7, .7) for _ in range(3)])
    k.done()

    rng = random.Random(52); k = K("FarmOffice"); W, D, H, P = 34, 20, 10.4, 1.2; c_ = k("Concrete")   # контора: крыльцо в -Y, две комнаты
    f, bk, l, r = wl = walls(k, W, D, H, P, "Brick"); f.hole(10, 4, 5, 8, "cut")
    for x in (3.6, 18, 24, 30): f.hole(x, 5.4, 3.8, 4.4, "cut")
    for x in (5, 14, 24): bk.hole(x, 5.4, 3.8, 4.4, "cut")
    l.hole(D / 2, 5.4, 3.8, 4.4, "cut"); r.hole(D / 2, 5.4, 3.8, 4.4, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", 1); solids(w_, 1)
        for h in w_.holes:
            x0, z0, x1, z1 = h[:4]; A = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
            for (ax, az), (bx, bz) in zip(A, A[1:] + A[:1]): k("Brick").face([w_.at(bx, bz), w_.at(bx, bz, -1), w_.at(ax, az, -1), w_.at(ax, az)], Q)
            if h[1] > .2: sash(w_, h, "Wood")
        w_.beam(c_, w_.W / 2, H - .3, .2, w_.W + .5, .7, .6)
    box(c_, (0, 0, P / 2 - .5), (W + .6, D + .6, P + .9)); box(k("WoodPlanks"), (0, 0, P + .02), (W - 2, D - 2, .1)); sol((0, 0, P / 2 - .5), (W + .6, D + .6, P + 1.06))
    p_ = k("Plaster"); X = 2   # перегородка с дверью
    for a, b in ((-D / 2 + 1, -2), (3, D / 2 - 1)): box(p_, (X, (a + b) / 2, P + H / 2), (.6, b - a, H)); sol((X, (a + b) / 2, P + H / 2), (.6, b - a, H))
    box(p_, (X, .5, P + 9.2), (.6, 5, H - 8)); sol((X, .5, P + 9.2), (.6, 5, H - 8))
    box(p_, (0, 0, P + H - .1), (W - 1, D - 1, .3)); sol((0, 0, P + H + .1), (W, D, .6)); roof(k, W, D, P + H, 1.2)
    box(c_, (-7, -D / 2 - 2, P - .5), (7.4, 3.6, 1)); box(c_, (-7, -D / 2 - 4.4, .15), (7.4, 1.3, .6)); sol((-7, -D / 2 - 2, P - .5), (7.4, 3.8, 1)); sol((-7, -D / 2 - 4.4, .15), (7.4, 1.3, .6))
    box(c_, (-7, -D / 2 - 2, P + 9), (8, 4.6, .4)); [bar(k("CorrodedMetal"), (-7 + s * 3.6, -D / 2 - 3.8, P), (-7 + s * 3.6, -D / 2 - 3.8, P + 9), .3) for s in (-1, 1)]
    c = Vector((-9.5, -D / 2 - .1, P)); ang = -2.1; R = Matrix.Rotation(ang, 3, "Z"); box(k("Wood"), c + R @ Vector((2.4, 0, 4)), (4.7, .22, 7.8), (0, 0, ang))
    box(k("Metal"), (8, -D / 2 - .2, P + 9), (12, .14, 1.5)); letters(k, "Plaster", "КОНТОРА", (8, -D / 2 - .3, P + 8.55), .95, .08, 9)
    antennas(k, W, D, P + H + .3, 1); k.done()

    rng = random.Random(82); k = K("Tractor"); m, r_, s_ = k("Metal"), k("CorrodedMetal"), k("Slate")   # колёсный трактор, нос в -Y
    box(m, (0, -2.6, 4), (2.2, 5, 2.1)); box(r_, (0, -5.16, 3.9), (2, .14, 1.9)); [box(s_, (0, -5.24, 3.2 + i * .32), (1.6, .08, .16)) for i in range(5)]; box(s_, (0, -1, 2.6), (1.7, 7.4, 1))
    box(m, (0, 1.9, 3.4), (4.2, 3.4, 1)); box(s_, (0, 2.3, 4.2), (1.7, 1.5, .5)); box(s_, (0, 3.1, 5), (1.7, .3, 1.6))
    for x in (-1.9, 1.9): [bar(m, (x, y, 3.6), (x * .94, y * .94 + .1, 8), .26) for y in (.1, 3.5)]; bar(m, (x, .1, 5.4), (x, 3.5, 5.4), .2)
    box(m, (0, 1.9, 8.1), (4.3, 4.1, .26), (.03, -.02, 0)); box(m, (0, .1, 4.6), (3.8, .14, 1.4)); cyl(r_, (.7, -3, 5), (.7, -3, 8), .18, 8); bar(s_, (0, .6, 4.4), (0, 1.4, 5.6), .12); lathe(s_, (0, 1.3, 5.5), (0, 1.5, 5.6), ((0, .8), (1, .8)), 12)
    for s in (-1, 1):
        tyre((s * 2.9, 2.2, 2.7), (1, 0, 0), 2.7, 1.3); disc((s * 2.9, 2.2, 2.7), (1, 0, 0), 1.6, "CorrodedMetal", .5); box(m, (s * 2.9, 2.2, 5.6), (1.5, 3.6, .14), (0, 0, 0)); box(m, (s * 2.9, .2, 5), (1.5, .9, .14), (.9, 0, 0))
        if s > 0: tyre((s * 1.9, -4, 1.35), (1, .12, 0), 1.35, .7)   # левое колесо снято
        disc((s * 1.9, -4, 1.35), (1, .12, 0), .8, "CorrodedMetal", .4)
    bar(r_, (-2, -4, 1.4), (2, -4, 1.4), .4); box(k("WoodPlanks"), (-1.9, -4, .5), (1.3, 1.2, .9)); sol((0, 1.6, 3), (7.2, 5.4, 6)); sol((0, -3, 2.6), (4.6, 5, 5)); k.done()

    rng = random.Random(31); k = K("Paddock"); r_ = k("CorrodedMetal")   # секция загона 12 в длину
    for x in (-6, 0, 6): bar(r_, (x, 0, -.8), (x + rng.uniform(-.1, .1), 0, 4.4), .36)
    for i, z in enumerate((1.4, 2.8, 4.1)): bar(r_, (-6, 0, z), (6, 0, z + (0, -.3, 0)[i]), .24)
    sol((0, 0, 2.2), (12, .4, 4.4)); k.done()
    rng = random.Random(33); k = K("HayBale"); g = k("Ground")   # тюк, осевший набок
    lathe(g, (-2.4, 0, 2.2), (2.4, 0, 2.2), ((0, .3), (.01, 1.3), (.02, 2.2), (.08, 2.55), (.3, 2.6), (.5, 2.52), (.7, 2.62), (.92, 2.5), (.98, 2.2), (.99, 1.2), (1, .3)), 18)
    for i in range(46): t, x = rng.uniform(0, 6.28), rng.uniform(-2.3, 2.3); a = Vector((x, math.cos(t) * 2.5, 2.2 + math.sin(t) * 2.5)); bar(g, a, a + Vector((rng.uniform(-.5, .5), math.cos(t) * .25 + rng.uniform(-.3, .3), math.sin(t) * .25 - .15)), .03)
    sol((0, 0, 2.2), (4.8, 4.4, 4.4)); k.done()

    rng = random.Random(70); k = K("KolhozSign"); c_ = k("Concrete")   # стела на повороте
    box(c_, (0, 0, .5), (15, 4, 1.4)); box(c_, (-5.6, 0, 8), (2.2, 1.6, 15), j=.04); box(c_, (1.4, 0, 6), (11.6, 1, 5), j=.03)
    letters(k, "Metal", "КОЛХОЗ", (1.6, -.55, 7.1), .9, .16, 7); letters(k, "Metal", "ТЁМНАЯ ДОЛИНА", (1.6, -.55, 5.4), 1.05, .16, 10.4); letters(k, "Metal", "ОСНОВАН В 1931", (1.6, -.55, 4.1), .6, .12, 7)
    for i in range(9):   # колос
        z = 9 + i * .62
        for s in (-1, 1): bar(k("Metal"), (-5.6, -.86, z), (-5.6 + s * .7, -.9, z + .8), .26)
    bar(k("Metal"), (-5.6, -.86, 2), (-5.6, -.86, 14.8), .2); sol((0, 0, .5), (15, 4, 1.4)); sol((-5.6, 0, 8), (2.2, 1.6, 15)); sol((1.4, 0, 6), (11.6, 1, 5)); k.done()

if PART == "lake":   # «Янтарь»: полевая лаборатория, насосная, метеомачта, прибор на треноге, палатка
    rng = random.Random(77); k = K("FieldLab"); m, r_, c_, p_ = k("Metal"), k("CorrodedMetal"), k("Concrete"), k("Plaster"); L, D, P = 40, 20, 1.2
    PR = [(-10, P), (-10, 8.6), (-7.4, 11.8), (7.4, 11.8), (10, 8.6), (10, P)]; IN = [(-9.3, P), (-9.3, 8.4), (-7, 11.1), (7, 11.1), (9.3, 8.4), (9.3, P)]
    DX0, DX1, DZ = -10.6, -5.4, 8.2   # проём в передней стенке
    def skin(me, pr, x0, x1, flip):
        for (y0, z0), (y1, z1) in zip(pr, pr[1:]):
            spans = [(x0, x1, z0, z1)] if (y0, z0) != pr[0] else [(x0, DX0, z0, z1), (DX1, x1, z0, z1), (DX0, DX1, DZ, z1)]
            for a, b, q0, q1 in spans:
                f_ = [(a, y0, q0), (b, y0, q0), (b, y1, q1), (a, y1, q1)]; me.face(f_ if flip else f_[::-1], Q)
        for x, s in ((x0, -1), (x1, 1)):
            f_ = [(x, y, z) for y, z in pr]; me.face(f_ if (s > 0) == (not flip) else f_[::-1], [(0, 0)] * len(f_))
    skin(m, PR, -L / 2, L / 2, True); skin(p_, IN, -L / 2 + .7, L / 2 - .7, False)
    for i in range(9):   # шпангоуты
        x = -L / 2 + i * 5
        for (y0, z0), (y1, z1) in zip(PR, PR[1:]):
            if i in (2, 3) and y0 == -10 and y1 == -10: continue
            n = Vector((0, z1 - z0, y0 - y1)).normalized() * .12; bar(r_, Vector((x, y0, z0)) - n, Vector((x, y1, z1)) - n, .42)
        for y, z in ((-7.4, 11.8), (7.4, 11.8)): bar(r_, (x, y, z + .1), (x, -y, z + .1), .3) if y < 0 else None
    for s in (-1, 1):
        for z in (4.8, 8.4): bar(k("Rubber"), (-L / 2, s * 10.06, z), (L / 2, s * 10.06, z), .14) if s > 0 else [bar(k("Rubber"), (a, -10.06, z), (b, -10.06, z), .14) for a, b in ((-L / 2, DX0 - 1.6), (DX1 + 1.6, L / 2))]
    for x, s in [(x, s) for s in (-1, 1) for x in ((2.5, 12.5, 17.5) if s < 0 else (-17.5, -7.5, 2.5, 12.5))]:   # иллюминаторы
        lathe(r_, (x, s * 9.95, 6.4), (x, s * 10.3, 6.4), ((0, 1.35), (1, 1.35), (1, .95), (.4, .95)), 14, False); disc_ = [(x + math.cos(i * .4488) * .98, s * 10.12, 6.4 + math.sin(i * .4488) * .98) for i in range(14)]
        k("Glass").face(disc_ if s < 0 else disc_[::-1], [(0, 0)] * 14); back = [(q[0], s * 9.24, q[2]) for q in disc_]; k("Glass").face(back[::-1] if s < 0 else back, [(0, 0)] * 14)
        lathe(r_, (x, s * 9.3, 6.4), (x, s * 9.1, 6.4), ((0, 1.3), (1, 1.3), (1, .95), (0, .95)), 14, False)
    box(c_, (0, 0, .1), (L + 3, D + 3, 1.6)); box(k("DiamondPlate"), (0, 0, P + .02), (L - 1.4, D - 1.4, .12)); sol((0, 0, .15), (L + 3, D + 3, 2.1))
    for a, b in ((-L / 2, DX0), (DX1, L / 2)): sol(((a + b) / 2, -9.65, 5), (b - a, .7, 8))
    sol(((DX0 + DX1) / 2, -9.65, 9), (DX1 - DX0, .7, 1.6)); sol((0, 9.65, 5), (L, .7, 8)); [sol((s * (L / 2 - .35), 0, 6), (.7, D, 11)) for s in (-1, 1)]; sol((0, 0, 11.5), (L, 16, .7)); [sol((0, s * 8.7, 10.2), (L, 3, 1.2)) for s in (-1, 1)]
    # тамбур: стенки, наружный проём, козырёк, откинутая дверь
    X, Y0 = -8, -17
    for s in (-1, 1): box(m, (X + s * 4, -13.4, P + 4), (.5, 7.2, 8)); sol((X + s * 4, -13.4, P + 4), (.5, 7.2, 8)); box(m, (X + s * 3.35, Y0, P + 4), (1.5, .5, 8)); sol((X + s * 3.35, Y0, P + 4), (1.5, .5, 8))
    box(m, (X, Y0, P + 7.65), (5.4, .5, .7)); box(m, (X, -13.5, P + 8.2), (9, 7.8, .5)); sol((X, -13.5, P + 8.2), (9, 7.8, .5)); box(c_, (X, -14, .1), (10.4, 8.4, 1.6)); box(k("DiamondPlate"), (X, -13.7, P + .02), (7.6, 7.4, .12)); sol((X, -14, .15), (10.4, 8.4, 2.1))
    box(c_, (X, -19, -.1), (7, 2, 1)); sol((X, -19, -.1), (7, 2, 1.4))
    for x in (X - 2.7, X + 2.7): bar(k("Rubber"), (x, Y0 - .3, P), (x, Y0 - .3, P + 7.3), .26); bar(k("Rubber"), (x, -10.2, P), (x, -10.2, 8.2), .3)
    bar(k("Rubber"), (X - 2.7, Y0 - .3, P + 7.3), (X + 2.7, Y0 - .3, P + 7.3), .26); bar(k("Rubber"), (X - 2.7, -10.2, 8.2), (X + 2.7, -10.2, 8.2), .3)
    c = Vector((X - 2.8, Y0 - .3, P)); R = Matrix.Rotation(-1.95, 3, "Z"); box(r_, c + R @ Vector((2.6, 0, 3.7)), (5.2, .5, 7.2), (0, 0, -1.95)); lathe(m, c + R @ Vector((3, -.5, 4)), c + R @ Vector((3, .5, 4)), ((0, .9), (0, 1.1), (1, 1.1), (1, .9)), 12, False)
    sol(c + R @ Vector((2.6, 0, 3.7)), (5.2, .5, 7.2), -1.95)
    box(r_, (10.2, -10.42, 3), (15.6, .1, 2.1)); letters(k, "Plaster", "ЛАБОРАТОРИЯ № 7", (10.2, -10.5, 2.4), 1.35, .08, 14.4); box(k("Plastic"), (X, Y0 - .28, P + 8.2), (8.6, .1, .5))
    # крыша: купол локатора, вентиляция, антенны, трубы по торцу
    lathe(c_, (9, 0, 11.8), (9, 0, 16.6), ((0, 2.6), (.2, 2.6), (.2, 3), (.5, 2.9), (.72, 2.3), (.9, 1.3), (1, .1)), 18); lathe(r_, (9, 0, 11.8), (9, 0, 12.9), ((0, 2.9), (1, 2.9)), 18)
    for x, y, w in ((-2, 2.6, 4), (-13, -1.4, 3.4)):
        box(m, (x, y, 13), (w, 3.4, 2.4)); lathe(r_, (x, y, 14.2), (x, y, 14.7), ((0, 1.3), (1, 1.3), (1, 1.05), (.2, 1.05)), 14); [bar(k("Rubber"), (x - w / 2 - .02, y - 1.4, 12.3 + i * .4), (x - w / 2 - .02, y + 1.4, 12.3 + i * .4), .14) for i in range(5)]
    for x, y, h in ((-17, 4, 15), (-15.4, 4.8, 10), (2.6, -5, 8)): bar(r_, (x, y, 11.7), (x, y, 11.7 + h), .22); [bar(r_, (x - 1.4 + i * .3, y, 11.4 + h - i), (x + 1.4 - i * .3, y, 11.4 + h - i), .1) for i in range(3)]
    for y in (-3, -1.4, .2): lathe(r_, (L / 2 + .5, y, 0), (L / 2 + .5, y, 8.4), ((0, .38), (1, .38)), 9); lathe(r_, (L / 2 + .5, y, 8.2), (L / 2 - 1.6, y, 11.9), ((0, .38), (1, .38)), 9)
    box(m, (L / 2 + 1, 4.6, 3), (1.8, 5, 4.4)); [box(k("Plastic"), (L / 2 + 1.92, 3.4 + i * 1.2, 3.8), (.06, .8, .5)) for i in range(3)]; sol((L / 2 + 1, 4.6, 3), (1.8, 5, 4.4))
    for i in range(6): lathe(k("Glass"), (-15 + i * 6, 0, 11.05), (-15 + i * 6, 0, 10.8), ((0, .9), (1, .75)), 12)
    k.done()

    rng = random.Random(29); k = K("PumpHouse"); W, D, H, P = 26, 18, 13, .8; b, c_, r_, m = k("Brick"), k("Concrete"), k("CorrodedMetal"), k("Metal")   # насосная: ворота в -Y, трубы уходят в +Y
    f, bk, l, r = wl = walls(k, W, D, H, P, "Brick"); f.hole(8, 4.4, 7, 8.8, "cut")
    for x in (17, 22.4): f.hole(x, 7, 3.4, 6, "cut")
    for x in (4.6, 13, 21.4): bk.hole(x, 8, 3.4, 5, "cut")
    for q in (l, r): q.hole(5, 7, 3.4, 6, "cut"); q.hole(13, 7, 3.4, 6, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", 1); solids(w_, 1)
        for h in w_.holes:
            x0, z0, x1, z1 = h[:4]; A = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
            for (ax, az), (bx, bz) in zip(A, A[1:] + A[:1]): b.face([w_.at(bx, bz), w_.at(bx, bz, -1), w_.at(ax, az, -1), w_.at(ax, az)], Q)
            if h[1] > .2:   # рамы в мелкую клетку, часть стёкол выбита
                for i in range(4): w_.beam(r_, x0 + (x1 - x0) * i / 3, (z0 + z1) / 2, -.5, .14, z1 - z0, .14)
                for i in range(5):
                    w_.beam(r_, (x0 + x1) / 2, z0 + (z1 - z0) * i / 4, -.5, x1 - x0, .14, .14)
                    for j in range(3):
                        if i < 4 and rng.random() < .45: w_.quad(k("Glass"), x0 + (x1 - x0) * j / 3, z0 + (z1 - z0) * i / 4, x0 + (x1 - x0) * (j + 1) / 3, z0 + (z1 - z0) * (i + 1) / 4, -.5)
        w_.beam(c_, w_.W / 2, H - .5, .25, w_.W + .6, 1, .7); w_.beam(c_, w_.W / 2, .5, .15, w_.W + .4, 1, .5) if w_ is not f else None
    box(c_, (0, 0, P / 2 - .7), (W + 1, D + 1, P + 1.4)); sol((0, 0, P / 2 - .7), (W + 1, D + 1, P + 1.4)); roof(k, W, D, P + H, 1.4); box(c_, (0, 0, P + H - .2), (W - 1, D - 1, .3)); sol((0, 0, P + H + .2), (W, D, .8))
    box(c_, (-5, -D / 2 - 1.8, 0), (8.6, 3.4, 1)); sol((-5, -D / 2 - 1.8, 0), (8.6, 3.4, 1))
    c = Vector((-8.4, -D / 2 - .2, P)); R = Matrix.Rotation(-1.7, 3, "Z"); box(r_, c + R @ Vector((1.8, 0, 4.2)), (3.5, .2, 8.2), (0, .03, -1.7)); box(r_, (-1.2, -D / 2 + 1.6, P + 3.9), (3.5, .2, 8.2), (.38, 0, .1))
    for x in (2, 8):   # насосы: улитка, мотор, труба сквозь заднюю стену к воде
        lathe(m, (x - 1, 1, P + 2.4), (x + 1, 1, P + 2.4), ((0, .4), (0, 1.9), (.2, 2.3), (.8, 2.3), (1, 1.9), (1, .4)), 16); lathe(r_, (x, -1.6, P + 2.4), (x, -5.4, P + 2.4), ((0, .7), (.05, 1.5), (.9, 1.5), (1, .8)), 14); box(c_, (x, -1.6, P + .4), (4, 8.6, .9)); bar(r_, (x, 1, P + 2.4), (x, -2, P + 2.4), .5)
        lathe(r_, (x, 2, P + 2.6), (x, D / 2 + 6, P + 2.2), ((0, 1), (1, 1)), 12, False); lathe(r_, (x, D / 2 + 6, P + 2.5), (x, D / 2 + 26, -7), ((0, 1), (1, 1)), 12, False); [lathe(m, (x, y, P + 2.5), (x, y + .5, P + 2.5), ((0, 1.4), (1, 1.4)), 12) for y in (4, D / 2 + 1, D / 2 + 5.6)]
        lathe(m, (x, 5.4, P + 5.2), (x, 5.4, P + 5.4), ((0, .9), (0, 1.1), (1, 1.1), (1, .9)), 12, False); bar(m, (x, 5.4, P + 3.4), (x, 5.4, P + 5.4), .2); [bar(m, (x - 1, 5.4, P + 5.3), (x + 1, 5.4, P + 5.3), .12)]
        sol((x, -1, P + 1.9), (4, 9.4, 3.8)); sol((x, D / 2 + 3, P + 2.4), (2, 7, 2)); box(c_, (x, D / 2 + 4, P / 2 - .2), (2.6, 1.6, 3.2)); sol((x, D / 2 + 16, -2.4), (2, 1, 2))
    box(m, (-11, 3, P + 3.4), (1.6, 7, 6.6)); [box(k("Rubber"), (-10.16, 1 + i * 2, P + 4.6), (.08, 1.4, 2)) for i in range(3)]; sol((-11, 3, P + 3.4), (1.6, 7, 6.6))
    letters(k, "Plaster", "НАСОСНАЯ", (5.8, -D / 2 - .16, P + 10.6), 1.3, .1, 9)
    for i in range(24): box(b, (rng.uniform(-10, 11), rng.uniform(-7, 7), P + .2), (.9, .5, .4), [rng.uniform(-.5, .5) for _ in range(3)])
    k.done()

    rng = random.Random(8); k = K("WeatherMast"); r_, m = k("CorrodedMetal"), k("Metal"); HT = 44; leg = [Vector((math.cos(i * 2.0944) * 1.5, math.sin(i * 2.0944) * 1.5, 0)) for i in range(3)]
    for i in range(3):
        a, b_ = leg[i], leg[(i + 1) % 3]; bar(r_, a, a * .5 + Vector((0, 0, HT)), .26)
        for j in range(16): t0, t1 = j / 16, (j + 1) / 16; q = lambda v, t: v * (1 - .5 * t) + Vector((0, 0, HT * t)); bar(r_, q(a, t0), q(b_, t1), .12); bar(r_, q(a, t1), q(b_, t1), .12)
    for i in range(3): d = leg[i] * 9; bar(k("Rubber"), leg[i] * .6 + Vector((0, 0, 36)), d, .08); box(k("Concrete"), d, (1.6, 1.6, 1))
    for z, an in ((HT, 0), (34, 1.1), (25, 2.4)):
        e = Vector((math.cos(an), math.sin(an), 0)) * 3.4; bar(m, Vector((0, 0, z)) - e, Vector((0, 0, z)) + e, .18)
        for s in (-1, 1): lathe(m, Vector((0, 0, z)) + e * s, Vector((0, 0, z + 1.4)) + e * s, ((0, .3), (.7, .5), (1, .1)), 8)
    for i in range(3): a = i * 2.0944; v = Vector((math.cos(a) * 1.2, math.sin(a) * 1.2, HT + 3)); bar(m, (0, 0, HT + 3), v, .1); lathe(m, v, v + Vector((-math.sin(a) * .5, math.cos(a) * .5, 0)), ((0, .4), (.6, .3), (1, .02)), 8, False)
    bar(m, (0, 0, HT), (0, 0, HT + 3.2), .16); lathe(k("Glass"), (0, 0, HT + 3.2), (0, 0, HT + 4), ((0, .3), (.6, .3), (1, .05)), 8); box(m, (1.7, 0, 5), (1.2, 2, 2.8)); box(k("Concrete"), (0, 0, 0), (5, 5, 1)); sol((0, 0, 4), (3, 3, 9)); k.done()

    k = K("Probe"); r_, m = k("CorrodedMetal"), k("Metal")   # прибор на треноге
    for i in range(3): a = i * 2.0944 + .5; bar(r_, (math.cos(a) * 1.7, math.sin(a) * 1.7, -.3), (math.cos(a) * .2, math.sin(a) * .2, 3.4), .16); bar(r_, (math.cos(a) * 1.05, math.sin(a) * 1.05, 1.3), (0, 0, 1.6), .08)
    box(m, (0, 0, 4), (1.7, 1.2, 1.3)); box(k("Rubber"), (0, -.62, 4.1), (1.2, .06, .7)); box(k("Plastic"), (0, 0, 4.7), (1.8, 1.3, .12)); bar(r_, (.6, .3, 4.7), (.6, .3, 7.6), .08); lathe(m, (-.4, .1, 4.7), (-.4, .1, 5.9), ((0, .3), (.3, .3), (.35, .5), (.8, .5), (1, .1)), 10)
    lathe(k("Glass"), (.6, .3, 7.6), (.6, .3, 8), ((0, .14), (.5, .18), (1, .03)), 8); sol((0, 0, 2.4), (1.8, 1.5, 5)); k.done()

    rng = random.Random(4); k = K("ArmyTent"); f_ = k("Fabric"); w_ = k("Wood"); LT, HW, HS, HR = 24, 8, 5.4, 10.4   # палатка: вход в -X и +X не нужен, полы откинуты спереди (-Y торец)
    N = 9; ys = [-LT / 2 + LT * i / (N - 1) for i in range(N)]; sag = [.0 if i % 2 == 0 else .35 for i in range(N)]
    def ring(i, d=0): return [Vector((-HW - 1 + d, ys[i], -.2)), Vector((-HW + d + sag[i] * .4, ys[i], HS - sag[i] - d * .4)), Vector((-HW / 2, ys[i], (HS + HR) / 2 - sag[i] - .15 - d)), Vector((0, ys[i], HR - sag[i] * .5 - d)), Vector((HW / 2, ys[i], (HS + HR) / 2 - sag[i] - .15 - d)), Vector((HW - d - sag[i] * .4, ys[i], HS - sag[i] - d * .4)), Vector((HW + 1 - d, ys[i], -.2))]
    for i in range(N - 1):
        A, B, A2, B2 = ring(i), ring(i + 1), ring(i, .12), ring(i + 1, .12)
        for j in range(6): f_.face([A[j], A[j + 1], B[j + 1], B[j]], Q); f_.face([B2[j], B2[j + 1], A2[j + 1], A2[j]], Q)
    for i, s in ((0, -1), (N - 1, 1)):   # торцы: сзади глухой, спереди проход
        R_ = ring(i); y = ys[i]; parts = [[R_[0], (Vector((-2.6, y, -.2))), Vector((-2.6, y, 7.4)), R_[2], R_[1]], [Vector((2.6, y, -.2)), R_[6], R_[5], R_[4], Vector((2.6, y, 7.4))], [R_[2], Vector((-2.6, y, 7.4)), Vector((2.6, y, 7.4)), R_[4], R_[3]]]
        if s > 0: parts.append([Vector((-2.6, y, -.2)), Vector((2.6, y, -.2)), Vector((2.6, y, 7.4)), Vector((-2.6, y, 7.4))])
        for q in parts: f_.face(q, [(0, 0)] * len(q)); f_.face([v + Vector((0, -s * .1, 0)) for v in q][::-1], [(0, 0)] * len(q))
    for s in (-1, 1): box(f_, (s * 3.6, -LT / 2 - .5, 3.5), (2.2, .5, 7.2), (0, 0, s * .3), .16); [bar(k("Rubber"), (s * (HW - .2), y, HS), (s * (HW + 5), y, 0), .07) for y in ys[::2]]; [bar(w_, (s * (HW + 5), y, -.6), (s * (HW + 5.3), y, .9), .2) for y in ys[::2]]
    for y in (-LT / 2 + .4, 0, LT / 2 - .4): cyl(w_, (0, y, -.3), (0, y, HR - .2), .2, 7)
    for s in (-1, 1): sol((s * HW, 0, 2.7), (.6, LT, 5.8)); sol((s * 5.3, -LT / 2, 3.6), (5.2, .5, 7.4))
    sol((0, LT / 2, 4.5), (2 * HW, .5, 9)); k.done()

if PART in ("works", "pool", "hub", "ship", "base", "plant", "gates", "hotel"):   # проёмы, рамы в клетку, створки
    def jambs(w_, h, m, d):
        x0, z0, x1, z1 = h[:4]; A = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        for (ax, az), (bx, bz) in zip(A, A[1:] + A[:1]):
            if az == bz and az < .05: continue   # порога нет: под проёмом лежит плита
            m.face([w_.at(bx, bz), w_.at(bx, bz, -d), w_.at(ax, az, -d), w_.at(ax, az)], Q)
    def grid(w_, h, m, nx, nz, live=.5, d=-.5):
        """Рама в мелкую клетку, часть стёкол выбита."""
        x0, z0, x1, z1 = h[:4]
        for i in range(nx + 1): w_.beam(m, x0 + (x1 - x0) * i / nx, (z0 + z1) / 2, d, .16, z1 - z0, .16)
        for j in range(nz + 1): w_.beam(m, (x0 + x1) / 2, z0 + (z1 - z0) * j / nz, d, x1 - x0, .16, .16)
        for i in range(nx):
            for j in range(nz):
                if rng.random() < live: w_.quad(k("Glass"), x0 + (x1 - x0) * i / nx, z0 + (z1 - z0) * j / nz, x0 + (x1 - x0) * (i + 1) / nx, z0 + (z1 - z0) * (j + 1) / nz, d); w_.k("Glass").face([w_.at(x0 + (x1 - x0) * a / nx, z0 + (z1 - z0) * b_ / nz, d - .02) for a, b_ in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))], Q)
    def leaf(m, hinge, ang, w, h, z, t=.22):
        c = Vector(hinge); R = Matrix.Rotation(ang, 3, "Z"); box(m, c + R @ Vector((w / 2, 0, z + h / 2)), (w, t, h), (0, 0, ang)); return R

if PART == "works":   # завод «Агропром»: сборочный цех, контора в два этажа, котельная, труба, комбайн, станок
    # ------------------------------------------------------------ сборочный цех 64 x 40, ворота в -Y, пролом сзади, дверь в контору справа
    rng = random.Random(1961); k = K("WorksHall"); W, D, H, P, T = 64, 40, 19, .8, 6; b, c_, r_, m = k("Brick"), k("Concrete"), k("CorrodedMetal"), k("Metal")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Brick"); f.hole(13, 6.5, 13, 13, "cut")
    for x in (27, 39, 51): f.hole(x, 9.6, 8, 9, "cut")
    f.hole(59.6, 9.6, 4, 9, "cut")
    for x in (7, 19, 31, 57): bk.hole(x, 13.6, 8, 5, "cut")
    bk.hole(45, 4.6, 8, 9.2, "cut")   # пролом
    for y in (9, 20, 31): l.hole(y, 9.6, 6.6, 9, "cut")
    r.hole(16, 4.3, 5, 8.6, "cut"); r.hole(31, 9.6, 6.6, 9, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", 1); solids(w_, 1)
        for h in w_.holes:
            jambs(w_, h, b, 1)
            if h[1] > .2: grid(w_, h, r_, round((h[2] - h[0]) / 1.6), round((h[3] - h[1]) / 1.8)); w_.beam(c_, (h[0] + h[2]) / 2, h[1] - .2, .2, h[2] - h[0] + .8, .4, .7); w_.beam(c_, (h[0] + h[2]) / 2, h[3] + .35, .06, h[2] - h[0] + 1, .7, .3)
        n = round(w_.W / 12.5)
        for i in range(n + 1):
            x = min(max(w_.W * i / n, .8), w_.W - .8)
            if all(not (h[0] - 1 < x < h[2] + 1) for h in w_.holes): w_.beam(b, x, H / 2 - .15, .3, 1.6, H - .3, .7)
        w_.beam(c_, w_.W / 2, H - .4, .4, w_.W + 1.2, .9, .9)
    for i in range(26):   # рваный край пролома и куча кирпича
        a = i / 26 * math.pi; box(b, (45 * -1 + 32 + math.cos(a) * 4.1, D / 2 - .5, P + math.sin(a) * 9), (rng.uniform(.8, 1.7), 1.1, rng.uniform(.5, 1)), (0, rng.uniform(-.3, .3), 0))
    for i in range(70): a, d_ = rng.uniform(0, 6.283), rng.random() ** 1.4 * 6; box(b, (-13 + math.cos(a) * d_, D / 2 + .5 + math.sin(a) * d_ * .8, P * (.4 if math.sin(a) > 0 else 1) + .3 + max(0, 1 - d_ / 6) * .8), (.95, .5, .45), [rng.uniform(-.7, .7) for _ in range(3)])
    box(c_, (0, 0, P / 2 - 1.2), (W + 1, D + 1, P + 2.4)); sol((0, 0, P / 2 - 1.2), (W + 1, D + 1, P + 2.4)); box(c_, (-19, -D / 2 - 3.4, -.5), (15, 6.8, 2)); sol((-19, -D / 2 - 3.4, -.5), (15, 6.8, 2))
    # шедовая крыша: четыре зуба, остекление смотрит в -X
    ZR = P + H
    for i in range(4):
        x0, x1 = -W / 2 + 16 * i, -W / 2 + 16 * (i + 1)
        for s in (-1, 1):
            y = s * D / 2; V = [Vector((x0, y, ZR)), Vector((x1, y, ZR)), Vector((x0, y, ZR + T))]; q = V if s < 0 else V[::-1]; b.face(q, [(0, 0)] * 3); b.face([v - Vector((0, s * .9, 0)) for v in q[::-1]], [(0, 0)] * 3); L_ = math.hypot(16, T); box(c_, ((x0 + x1) / 2, y - s * .3, ZR + T / 2 + .2), (L_, 1.5, .4), (0, math.atan2(T, 16), 0))
        gl = Wall(k, (x0, D / 2, ZR), *LEFT, D, T, "Brick"); h = (1, .7, D - 1, T - .5); gl.holes = [(*h, "cut", 0)]; gl.done(); gl.holes = []; grid(gl, h, r_, 24, 3, .55, 0)
        a = math.atan2(T, 16)
        for j in range(4):
            for q in range(12):
                if rng.random() < .1: continue
                t = (j + .5) / 4; box(m, (x0 + 16 * t, -D / 2 + D * (q + .5) / 12, ZR + T * (1 - t) + .25 - (j % 2) * .16 - (q % 2) * .08), (math.hypot(16, T) / 4 + .4, D / 12 + .1, .14), (0, a, rng.uniform(-.012, .012)))
        for q in range(7): y = -D / 2 + 1 + (D - 2) * q / 6; bar(r_, (x0, y, ZR + T - .2), (x1, y, ZR), .4); bar(r_, (x0, y, ZR), (x1, y, ZR), .4); [bar(r_, (x0 + 16 * t, y, ZR), (x0 + 16 * t2, y, ZR + T * (1 - t2)), .22) for t, t2 in ((.25, 0), (.25, .5), (.75, .5))]
    sol((0, 0, ZR + 1.4), (W, D, 1.6))
    # колонны, подкрановые балки, мостовой кран
    for x in (-20, -4, 12, 28):
        for s in (-1, 1): box(c_, (x, s * 18, P + 7.6), (1.5, 1.7, 15.2)); box(c_, (x, s * 18, P + .5), (2.3, 2, 1)); sol((x, s * 18, P + 7.6), (1.5, 1.7, 15.2))
    for s in (-1, 1): box(r_, (0, s * 17.6, P + 15.7), (62, .9, 1)); box(r_, (0, s * 17.6, P + 16.4), (62, .3, .4))
    for d_ in (-1.4, 1.4): box(k("Plastic"), (-3 + d_, 0, P + 16.9), (.8, 35.6, 1.3))
    for s in (-1, 1): box(r_, (-3, s * 17.4, P + 16.9), (5, 1.4, 1.1))
    box(m, (-3, -4, P + 18), (4, 3.4, 1.6)); [bar(k("Rubber"), (-3 + d_, -4, P + 17), (-3 + d_ * .4, -4, P + 9), .12) for d_ in (-.6, .6)]; box(r_, (-3, -4, P + 8.6), (1, .8, 1.3)); lathe(r_, (-3, -4.2, P + 7), (-3, -3.8, P + 7), ((0, .5), (0, .8), (1, .8), (1, .5)), 10, False)
    box(m, (-3, 12, P + 14.2), (4, 3.4, 4.2)); box(k("Glass"), (-3, 10.25, P + 14.8), (3.4, .06, 2))
    # антресоль вдоль задней стены и лестница на неё
    ZG = 10; box(k("DiamondPlate"), (0, 14.95, ZG - .15), (62, 8.1, .3)); sol((0, 14.95, ZG - .25), (62, 8.1, .5)); box(k("DiamondPlate"), (-27.9, 8.35, ZG - .15), (6.2, 5.1, .3)); sol((-27.9, 8.35, ZG - .25), (6.2, 5.1, .5))
    for i in range(9): x = -30 + i * 7.5; box(r_, (x, 11.1, ZG - .8), (.4, .5, 1)); bar(r_, (x, 11.1, P), (x, 11.1, ZG - .3), .45); bar(r_, (x, 11.1, ZG - .6), (x, 19, ZG - .6), .5)
    box(r_, (0, 11, ZG - .6), (61.6, .3, .9))
    def rail(a, c, n):
        a, c = Vector(a), Vector(c)
        for i in range(n + 1): p = a.lerp(c, i / n); bar(r_, p, p + Vector((0, 0, 3.2)), .18)
        for z in (1.6, 3.2): bar(r_, a + Vector((0, 0, z)), c + Vector((0, 0, z)), .16)
    rail((-24.8, 11, ZG), (4, 11, ZG), 9); rail((9, 11, ZG), (30.6, 11, ZG), 7); rail((-30.6, 5.9, ZG), (-24.9, 5.9, ZG), 2); rail((-30.7, 5.9, ZG), (-30.7, 11, ZG), 1)   # в ограждении дыра: x 4..9
    sol((-9.6, 11.2, ZG + 1.6), (27.2, .2, 3.2)); sol((19.8, 11, ZG + 1.6), (21.6, .3, 3.2)); sol((-28, 5.7, ZG + 1.6), (5.4, .2, 3.2))
    N = 10; XT, YS = -24.8, 8.4
    for i in range(N): z = P + (ZG - P) * (i + 1) / N; x = XT + (N - 1 - i) * 1.5 + .75; box(k("DiamondPlate"), (x, YS, z - .12), (1.6, 4.8, .24)); sol((x, YS, z - .3), (1.6, 4.8, .6))
    for s in (-1, 1): y = YS + s * 2.45; bar(r_, (XT + 1.5 * N, y, P), (XT, y, ZG - .2), .4); bar(r_, (XT + 1.5 * N, y, P + 3.2), (XT, y, ZG + 3.2), .16); [bar(r_, (XT + 1.5 * N * t, y, ZG + (P - ZG) * t), (XT + 1.5 * N * t, y, ZG + (P - ZG) * t + 3.2), .16) for t in (0, .25, .5, .75, 1)]
    # створки ворот: одна распахнута, другая лежит
    leaf(r_, (-25.4, -D / 2 - .4, P), -1.85, 6.4, 12.8, 0); box(r_, (-9.6, -D / 2 - 4.4, P - .1), (6.4, 12.8, .22), (.03, 0, .3)); [box(m, (-22 + i * 0, -D / 2 - .4, P + 13.6), (14, .3, .5)) for i in (0,)]
    letters(k, "Plaster", "СБОРОЧНЫЙ ЦЕХ", (10, -D / 2 - .1, P + 15.4), 2, .16, 26); letters(k, "Metal", "СЛАВА ТРУДУ", (0, 18.96, P + 14.2 + 2.4), 1.2, .1, 16)
    # разметка пола, мусор
    for y in (-9, 5): box(k("Plastic"), (2, y, P + .02), (54, .4, .04))
    for i in range(46): box(rng.choice((b, c_, r_)), (rng.uniform(-30, 30), rng.uniform(-17, 9), P + .2), (rng.uniform(.4, 1.2), rng.uniform(.3, .7), rng.uniform(.15, .4)), [rng.uniform(-.4, .4) for _ in range(3)])
    k.done()

    # ------------------------------------------------------------ контора 44 x 22: два этажа, лестница в среднем пролёте, левая дверь в цех
    rng = random.Random(1964); k = K("WorksOffice"); W, D, P, F = 44, 22, .8, 11; H = F * 2 + 1.2; pl, c_, r_, w_d = k("Plaster"), k("Concrete"), k("CorrodedMetal"), k("Wood")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Plaster"); f.hole(22, 4.3, 5.4, 8.6, "cut")
    for fl in (0, 1):
        for x in (4.6, 11, 33, 39.4): f.hole(x, fl * F + 6, 4, 5, "cut"); bk.hole(x, fl * F + 6, 4, 5, "cut")
        r.hole(6, fl * F + 6, 4, 5, "cut"); l.hole(17, fl * F + 6, 4, 5, "cut") if fl else None
    f.hole(22, F + 6, 7, 5, "cut"); bk.hole(22, 11.4, 4, 9, "cut"); r.hole(16, 4.2, 4.4, 8.4, "cut"); r.hole(16, F + 6, 4, 5, "cut"); l.hole(6, 4.3, 5, 8.6, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", .9); solids(w_, .9)
        for h in w_.holes:
            jambs(w_, h, pl, .9)
            if h[1] > .2: grid(w_, h, w_d, 2, 2 if h[3] - h[1] < 6 else 4, .6, -.4); w_.beam(c_, (h[0] + h[2]) / 2, h[1] - .15, .25, h[2] - h[0] + .8, .3, .6)
        w_.beam(k("Brick"), w_.W / 2, .7, .12, w_.W + .3, 1.4, .3) if w_ is bk else None
        w_.beam(c_, w_.W / 2, F + .2, .1, w_.W + .3, .6, .3); w_.beam(c_, w_.W / 2, H - .3, .35, w_.W + 1, .7, .8)
        for i in range(9):   # штукатурка осыпалась до кирпича
            x, z = rng.uniform(1.5, w_.W - 1.5), rng.choice((rng.uniform(.4, 2.6), rng.uniform(9.2, 13), rng.uniform(21, 22.6)))
            if all(not (h[0] - 1.4 < x < h[2] + 1.4 and h[1] - .8 < z < h[3] + .8) for h in w_.holes): [w_.beam(k("Brick"), x + rng.uniform(-1, 1), z + j * .45, .03, rng.uniform(.8, 2.2), .42, .07) for j in range(rng.randint(2, 4))]
    box(c_, (0, 0, P / 2 - 1.2), (W + .8, D + .8, P + 2.4)); sol((0, 0, P / 2 - 1.2), (W + .8, D + .8, P + 2.4))
    roof(k, W, D, P + H, 1.3); box(c_, (0, 0, P + H - .3), (W - 1, D - 1, .6)); sol((0, 0, P + H), (W, D, 1.2)); antennas(k, W, D, P + H, 2)
    for i in range(3): box(c_, (0, -D / 2 - 2.4 + i * .7, -.1 + i * .3 - .3), (9 - i * .8, 5 - i * .9, .9)); 
    sol((0, -D / 2 - 2.2, -.1), (9, 4.4, 1)); box(c_, (0, -D / 2 - 2.2, P + 9.6), (10, 4.6, .5)); [bar(r_, (s * 4.4, -D / 2 - 4, 0), (s * 4.4, -D / 2 - 4, P + 9.4), .4) for s in (-1, 1)]; sol((0, -D / 2 - 2.2, P + 9.6), (10, 4.6, .5))
    letters(k, "CorrodedMetal", "РМЗ «АГРОПРОМ»", (0, -D / 2 - 4.5, P + 10), 2.1, .3, 24)
    # перекрытие с проёмом лестницы
    for c, s in (((-14.2, 0), (14.6, 20.4)), ((14.2, 0), (14.6, 20.4)), ((0, -7.2), (14, 6))): box(c_, (*c, P + F - .3), (*s, .6)); sol((*c, P + F - .3), (*s, .6))
    # перегородки: две во всю глубину, двери спереди
    def part_wall(x, z, holes):
        a, q = Wall(k, (x - .3, D / 2 - .9, z), *LEFT, D - 1.8, F - .6, "Plaster"), Wall(k, (x + .3, -D / 2 + .9, z), *RIGHT, D - 1.8, F - .6, "Plaster")
        for y, w, h in holes: q.hole(y + D / 2 - .9, h / 2, w, h, "cut"); a.hole(D / 2 - .9 - y, h / 2, w, h, "cut")
        a.done(); q.done(); solids(q, .6)
        for h in q.holes: jambs(q, h, w_d, .6); [q.beam(w_d, xx, h[3] / 2, -.3, .3, h[3], .8) for xx in (h[0], h[2])]; q.beam(w_d, (h[0] + h[2]) / 2, h[3], -.3, h[2] - h[0] + .6, .3, .8)
        for w_ in (a, q): w_.beam(w_d, w_.W / 2, .25, .04, w_.W, .5, .1) if False else None
    for z in (P, P + F): part_wall(-7.2, z, [(-7.1, 5.4, 8)]); part_wall(7.2, z, [(-7.1, 5.4, 8)])
    leaf(w_d, (-7.5, -4.2, P), 1.9, 5, 7.8, 0); leaf(w_d, (7.5, -4.2, P), 1.2, 5, 7.8, 0); leaf(w_d, (-7.5, -4.2, P + F), 1.8, 5, 7.8, 0)
    # крашеная панель по низу стен
    for z in (P, P + F):
        for x0, x1 in ((-21.1, -7.5), (7.5, 21.1)):
            pass
    # лестница в два марша
    n = 6; rise = F / 12
    for i in range(n):
        # ступени от стены до косоура и от площадки до самой плиты этажа; подступёнок закрывает просвет
        for x, y, z in ((3.86, -3.6 + 1.35 * i + .675, P + rise * (i + 1)), (-3.86, 4.5 - 1.45 * i - .725, P + F / 2 + rise * (i + 1))): box(c_, (x, y, z - .49), (6.1, 1.45, .98)); sol((x, y, z - .3), (6.1, 1.45, .6))
    box(c_, (0, 7.3, P + F / 2 - .3), (13.8, 5.6, .6)); sol((0, 7.3, P + F / 2 - .3), (13.8, 5.6, .6))
    for x, a, c in ((.8, (-3.6, P), (4.5, P + F / 2)), (-.8, (4.5, P + F / 2), (-4.2, P + F))):
        bar(r_, (x, a[0], a[1] + 3.2), (x, c[0], c[1] + 3.2), .18); bar(c_, (x, a[0], a[1] - .1), (x, c[0], c[1] - .1), .5); [bar(r_, (x, a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t), (x, a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t + 3.2), .14) for t in (0, .2, .4, .6, .8, 1)]
    bar(r_, (.8, -4, P + F + 3.2), (6.9, -4, P + F + 3.2), .18); bar(r_, (.8, -4, P + F + 1.6), (6.9, -4, P + F + 1.6), .14); [bar(r_, (x, -4, P + F), (x, -4, P + F + 3.2), .16) for x in (.8, 2.8, 4.8, 6.9)]; sol((3.8, -4, P + F + 1.6), (6.2, .3, 3.2))
    k.done()

    # ------------------------------------------------------------ котельная 22 x 16: два котла, трубы к цеху
    rng = random.Random(1967); k = K("BoilerHouse"); W, D, H, P = 22, 16, 13, .6; b, c_, r_, m = k("Brick"), k("Concrete"), k("CorrodedMetal"), k("Metal")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Brick"); f.hole(6, 4.6, 6, 9.2, "cut"); f.hole(15.6, 7.4, 6, 6, "cut"); r.hole(8, 7.4, 6, 6, "cut"); bk.hole(5, 10, 4, 3, "cut"); bk.hole(17, 10, 4, 3, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", .9); solids(w_, .9)
        for h in w_.holes: jambs(w_, h, b, .9); (grid(w_, h, r_, max(2, round((h[2] - h[0]) / 1.5)), max(2, round((h[3] - h[1]) / 1.6)), .4), w_.beam(c_, (h[0] + h[2]) / 2, h[1] - .2, .2, h[2] - h[0] + .8, .4, .6)) if h[1] > .2 else None
        w_.beam(c_, w_.W / 2, H - .4, .3, w_.W + .8, .8, .7)
    box(c_, (0, 0, P / 2 - 1), (W + .8, D + .8, P + 2)); sol((0, 0, P / 2 - 1), (W + .8, D + .8, P + 2)); roof(k, W, D, P + H, 1.1); box(c_, (0, 0, P + H - .2), (W - 1, D - 1, .4)); sol((0, 0, P + H + .1), (W, D, .8)); box(c_, (-5, -D / 2 - 1.8, -.2), (7.4, 3.4, 1.2)); sol((-5, -D / 2 - 1.8, -.2), (7.4, 3.4, 1.2))
    leaf(r_, (-8, -D / 2 - .1, P), -1.9, 5.8, 9, 0)
    for x in (-1.6, 5.6):   # котёл: лежачий барабан, топка, дверца, манометр
        box(b, (x, 3, P + 1.6), (5, 8, 3.2)); lathe(m, (x, -.9, P + 5), (x, 6.9, P + 5), ((0, 1.6), (0, 2.4), (.04, 2.6), (.96, 2.6), (1, 2.4), (1, 1.6)), 20); [lathe(r_, (x, y, P + 5), (x, y + .3, P + 5), ((0, 2.72), (1, 2.72)), 20) for y in (.6, 3, 5.4)]
        box(r_, (x, -1.1, P + 1.7), (2.4, .3, 1.9)); box(k("Slate"), (x, -1.27, P + 1.7), (1.5, .08, 1.1)); lathe(r_, (x, -1.1, P + 5), (x, -.8, P + 5), ((0, 1), (1, 1.1)), 14); lathe(k("Plaster"), (x + 1.5, -1.1, P + 6), (x + 1.5, -.9, P + 6), ((0, .5), (1, .5)), 12); lathe(r_, (x, 3, P + 7.4), (x, 3, P + H - .4), ((0, .6), (1, .6)), 10); sol((x, 3, P + 3.8), (5.2, 8, 7.6))
    lathe(r_, (-1.6, 3, P + 9.4), (5.6, 3, P + 9.4), ((0, .5), (1, .5)), 10); lathe(r_, (5.6, 3, P + 10.6), (W / 2 + 1, 3, P + 10.6), ((0, .7), (1, .7)), 10); [lathe(m, (1 + i * 2, 3, P + 9.4), (1 + i * 2, 2, P + 9.4), ((0, .1), (.8, .1), (.8, .7), (1, .7)), 12) for i in range(2)]
    box(k("Slate"), (-8.4, 5, P + .8), (3.6, 4.6, 1.6), (0, 0, .1), .5); sol((-8.4, 5, P + .8), (3.6, 4.6, 1.6)); [box(k("Slate"), (rng.uniform(-10, -5), rng.uniform(1, 6), P + .2), (.6, .5, .5), [rng.uniform(-.7, .7) for _ in range(3)]) for _ in range(26)]
    letters(k, "Plaster", "КОТЕЛЬНАЯ", (4.4, -D / 2 - .1, P + 11), 1.1, .1, 10); k.done()

    # ------------------------------------------------------------ труба 74
    k = K("Chimney"); b, c_, r_ = k("Brick"), k("Concrete"), k("CorrodedMetal"); HT = 74; rr = lambda z: 4 - 1.7 * z / HT
    box(c_, (0, 0, .6), (11, 11, 4)); sol((0, 0, .6), (11, 11, 4)); lathe(b, (0, 0, 2), (0, 0, HT), [(t / 10, rr(HT * t / 10)) for t in range(11)], 24, False); lathe(k("Slate"), (0, 0, HT - .4), (0, 0, HT - .3), ((0, .01), (1, rr(HT))), 24, False)
    for z in range(8, 70, 9): lathe(r_, (0, 0, z), (0, 0, z + .5), ((0, rr(z) + .12), (1, rr(z) + .12)), 24)
    lathe(c_, (0, 0, HT - 3), (0, 0, HT), ((0, rr(HT)), (.2, rr(HT) + .5), (.9, rr(HT) + .5), (1, rr(HT))), 24)
    for i in range(int((HT - 4) / 1.6)): z = 3.4 + i * 1.6; y = -rr(z) - .5; bar(r_, (-.6, y, z), (.6, y, z), .1)
    for s in (-1, 1): bar(r_, (s * .6, -rr(2.6) - .5, 2.6), (s * .6, -rr(HT) - .5, HT), .12)
    for z in (27, 55): lathe(r_, (0, 0, z), (0, 0, z + .2), ((0, rr(z)), (0, rr(z) + 2), (1, rr(z) + 2), (1, rr(z))), 24, False); [bar(r_, (math.cos(a) * (rr(z) + 1.9), math.sin(a) * (rr(z) + 1.9), z), (math.cos(a) * (rr(z) + 1.9), math.sin(a) * (rr(z) + 1.9), z + 2.8), .1) for a in [q * math.pi / 8 for q in range(16)]]; lathe(r_, (0, 0, z + 2.7), (0, 0, z + 2.85), ((0, rr(z) + 1.9), (0, rr(z) + 2.05), (1, rr(z) + 2.05), (1, rr(z) + 1.9)), 24, False)
    sol((0, 0, 14), (6.6, 6.6, 26)); sol((0, 0, 50), (5, 5, 48)); k.done()

    # ------------------------------------------------------------ комбайн: жатка в -Y
    rng = random.Random(5); k = K("Harvester"); m, r_, s_, ru = k("Metal"), k("CorrodedMetal"), k("Slate"), k("Rubber")
    def wheel_(x, y, R, w):
        s = 1 if x > 0 else -1; lathe(ru, (x - w / 2, y, R - .3), (x + w / 2, y, R - .3), ((0, R * .62), (.05, R * .92), (.2, R), (.8, R), (.95, R * .92), (1, R * .62)), 20); lathe(r_, (x - w / 2 + .1, y, R - .3), (x + w / 2 - .1, y, R - .3), ((0, R * .62), (.4, R * .3), (.6, R * .3), (1, R * .62)), 14)
        for i in range(14): a = i * math.pi / 7; box(ru, (x, y + math.cos(a) * R, R - .3 + math.sin(a) * R), (w * .9, .3, .25), (a, 0, 0))
    for s in (-1, 1): wheel_(s * 3.9, -2.2, 2.5, 1.9); wheel_(s * 3, 7.2, 1.5, 1.2)
    box(m, (0, 3, 5.4), (5.6, 13, 4)); box(m, (0, 4.6, 8.2), (5.2, 7.6, 2)); box(r_, (0, 10.2, 5), (5.2, 2, 3), (.35, 0, 0)); box(s_, (0, 11.2, 4.4), (4.4, .3, 1.6), (.35, 0, 0))
    for x in (-1.6, 0, 1.6): box(r_, (2.84, 1 + x * 2.4, 5.4), (.1, 3, 2.8)); box(r_, (-2.84, 1 + x * 2.4, 5.4), (.1, 3, 2.8))
    box(m, (0, -4.9, 7.8), (4.6, 3.6, .4)); box(m, (0, -4.9, 11.9), (5, 4, .35)); [bar(m, (sx * 2.2, -4.9 + sy * 1.7, 8), (sx * 2.2, -4.9 + sy * 1.7, 11.8), .3) for sx in (-1, 1) for sy in (-1, 1)]; box(k("Glass"), (0, -6.62, 10.1), (4.1, .06, 3.1)); box(k("Glass"), (2.22, -4.9, 10.1), (.06, 3.1, 3.1)); box(s_, (0, -4.2, 8.9), (1.6, 1.5, 1.8)); lathe(r_, (0, -5.8, 8.8), (.0, -5.6, 9), ((0, .7), (1, .7)), 12)
    lathe(r_, (-1.8, 6, 9.2), (-1.8, 6, 12), ((0, .3), (1, .3)), 8); lathe(m, (3, 3.4, 8.8), (6.6, 0, 11), ((0, .5), (1, .5)), 10)   # выхлоп, выгрузной шнек
    box(m, (0, -7.6, 4.2), (2.8, 5, 1.8), (.42, 0, 0)); box(m, (0, -10.3, 2.4), (15, .4, 3.2), (-.12, 0, 0)); box(r_, (0, -11.8, .9), (15, 3, .3)); [box(m, (s * 7.6, -11.6, 2), (.3, 3.8, 3)) for s in (-1, 1)]; lathe(r_, (-7.4, -11.1, 1.8), (7.4, -11.1, 1.8), ((0, .5), (1, .5)), 10)
    for i in range(24): x = -7 + i * .6; bar(r_, (x, -13.2, .95), (x, -14, .9), .12)
    for i in range(5):   # мотовило
        a = i * 1.2566 + .3; y, z = -12.6 + math.cos(a) * 2, 3.4 + math.sin(a) * 2; box(k("Wood"), (0, y, z), (14, .16, .5), (a, 0, 0)); [bar(r_, (x, -12.6, 3.4), (x, y, z), .12) for x in (-6.6, 0, 6.6)]
    bar(r_, (-7.4, -12.6, 3.4), (7.4, -12.6, 3.4), .3); sol((0, 3, 5.2), (6, 14, 8)); sol((0, -4.9, 8), (5, 4, 8)); sol((0, -11.8, 2.4), (15.4, 5, 4.4)); sol((0, -7.6, 4), (3, 5, 3)); [sol((s * 3.9, -2.2, 2.2), (1.9, 5, 4.6)) for s in (-1, 1)]; k.done()

    # ------------------------------------------------------------ токарный станок
    k = K("Lathe"); m, r_ = k("Metal"), k("CorrodedMetal"); box(m, (-2.6, 0, 1.4), (2.2, 2.2, 2.8)); box(m, (2.6, 0, 1.2), (1.8, 2, 2.4)); box(m, (0, 0, 2.9), (8, 2, .7)); box(m, (-2.9, 0, 4.2), (2.4, 2.1, 2)); lathe(r_, (-1.7, 0, 4.2), (-1, 0, 4.2), ((0, .5), (.1, .9), (1, .9)), 12); lathe(r_, (-1, 0, 4.2), (2, 0, 4.2), ((0, .28), (1, .28)), 8); box(m, (2.6, 0, 3.9), (1.4, 1.3, 1.3)); box(r_, (.6, -.3, 3.6), (1.4, 2.2, .7)); lathe(r_, (.6, -1.5, 3.5), (.6, -1.7, 3.5), ((0, .5), (1, .5)), 10); [lathe(k("Plastic"), (-3.4 + i * .8, -1.06, 4.5), (-3.4 + i * .8, -1.2, 4.5), ((0, .2), (1, .2)), 8) for i in range(2)]; box(r_, (0, .2, .5), (3.4, 2, .3)); sol((0, 0, 2.5), (8.2, 2.3, 5)); k.done()

if PART == "pool":   # автопарк: ремонтные боксы, диспетчерская в два этажа, навес, КПП
    # ------------------------------------------------------------ боксы 60 x 24: трое ворот в -Y, справа кладовая; в среднем боксе смотровая яма
    rng = random.Random(1974); k = K("PoolGarage"); W, D, H, P = 60, 24, 14, .5; b, c_, r_, m = k("Brick"), k("Concrete"), k("CorrodedMetal"), k("Metal")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Brick")
    for x in (8.5, 22.5, 36.5): f.hole(x, 5.6, 11, 11.2, "cut")
    f.hole(48, 4, 4.6, 8, "cut"); f.hole(55, 6.4, 4.4, 4.6, "cut")
    for x in (5, 23.5, 37.5): bk.hole(x, 10.4, 8, 3.4, "cut")
    bk.hole(51.5, 4, 5, 8, "cut"); l.hole(12, 9, 7, 5, "cut"); r.hole(12, 7, 6, 5, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", 1); solids(w_, 1)
        for h in w_.holes:
            jambs(w_, h, b, 1)
            if h[1] > .2: grid(w_, h, r_, max(2, round((h[2] - h[0]) / 1.5)), max(2, round((h[3] - h[1]) / 1.6)), .5); w_.beam(c_, (h[0] + h[2]) / 2, h[1] - .2, .2, h[2] - h[0] + .8, .4, .7)
            w_.beam(c_, (h[0] + h[2]) / 2, h[3] + .35, .08, h[2] - h[0] + 1.2, .7, .4)
        w_.beam(c_, w_.W / 2, H - .4, .3, w_.W + .9, .9, .8); w_.beam(c_, w_.W / 2, .5, .14, w_.W + .3, 1, .3) if w_ is not f else None
    for x in (1.3, 15.5, 29.5, 43.5, 58.8): f.beam(b, x, H / 2, .35, 1.8, H, .9)
    # пол с ямой: x -9.5..-5.5, y -8..7
    for x0, x1, y0, y1 in ((-30.4, -9.5, -12.4, 12.4), (-5.5, 30.4, -12.4, 12.4), (-9.5, -5.5, -12.4, -8), (-9.5, -5.5, 7, 12.4)): c = ((x0 + x1) / 2, (y0 + y1) / 2, P / 2 - 1); s_ = (x1 - x0, y1 - y0, P + 2); box(c_, c, s_); sol(c, s_)
    for c, s_ in (((-9.8, -.5, -2.4), (.6, 15.6, 5)), ((-5.2, -.5, -2.4), (.6, 15.6, 5)), ((-7.5, -8.3, -2.4), (5.2, .6, 5)), ((-7.5, 7.3, -2.4), (5.2, .6, 5)), ((-7.5, -.5, -4.6), (4.6, 16, .8))): box(c_, c, s_); sol(c, s_)
    for i in range(6): z = P - .75 * (i + 1); y = 6.4 - 1.15 * i; box(c_, (-7.5, y, (z - 4.2) / 2), (3.9, 1.2, z + 4.2)); sol((-7.5, y, (z - 4.2) / 2), (3.9, 1.2, z + 4.2))
    for s in (-1, 1): box(r_, (-7.5 + s * 2.15, -.5, P + .08), (.35, 15.4, .3))
    box(c_, (-9, -D / 2 - 2.8, -.45), (44, 5.6, 1.7)); sol((-9, -D / 2 - 2.8, -.45), (44, 5.6, 1.7))
    # перегородка кладовой, балки, тельфер
    for d_, y0, y1, z0, z1 in ((0, -11, -2.5, 0, H), (0, 2.1, 11, 0, H), (0, -2.5, 2.1, 8, H)): box(k("Plaster"), (13.4, (y0 + y1) / 2, P + (z0 + z1) / 2), (.7, y1 - y0, z1 - z0)); sol((13.4, (y0 + y1) / 2, P + (z0 + z1) / 2), (.7, y1 - y0, z1 - z0))
    for x in (-22, -14.5, 0, 7): box(c_, (x, 0, P + H - .9), (1, 22, 1.4))
    box(r_, (-8, 3, P + H - 2), (43, .5, .9)); box(m, (-18, 3, P + H - 3.2), (2.6, 1.6, 1.6)); [bar(k("Rubber"), (-18 + d_, 3, P + H - 4), (-18 + d_ * .3, 3, P + 6.6), .1) for d_ in (-.5, .5)]; lathe(r_, (-18, 2.8, P + 5.9), (-18, 3.2, P + 5.9), ((0, .4), (0, .7), (1, .7), (1, .4)), 10, False)
    box(c_, (0, 0, P + H + .1), (W - 1, D - 1, .6)); roof(k, W, D, P + H + .3, 1.3); sol((0, 0, P + H + .3), (W, D, 1)); [lathe(r_, (x, 4, P + H), (x, 4, P + H + 4), ((0, .5), (.8, .5), (.8, .9), (1, .9)), 10) for x in (-24, -4, 20)]
    # ворота: первые распахнуты, вторые выбиты, третьи закрыты наполовину
    def gate(hinge, ang, w=5.4, h=11): 
        R = leaf(r_, hinge, ang, w, h, 0, .2); c = Vector(hinge)
        for z in (.8, h / 2, h - .8): box(m, c + R @ Vector((w / 2, -.16, z)), (w, .2, .5), (0, 0, ang))
        q = c + R @ Vector((w / 2, 0, h / 2)); sol(q, (w, .4, h), ang)
    y = -D / 2 - .3; gate((-27, y, P), -1.75); gate((-16, y, P), -1.2); gate((1, y, P), 0); gate((12, y, P), -2.5)
    box(r_, (-10.6, -D / 2 - 6.4, .36), (5.4, 11, .22), (0, .02, .5)); gate((-2, y, P), -1.62)
    for i, x in enumerate((8.5, 22.5, 36.5)): letters(k, "Plaster", str(i + 1), (x - 30, -D / 2 - .1, P + 11.9), 1.3, .14)
    letters(k, "Plaster", "АВТОПАРК № 4", (21.3, -D / 2 - .12, P + 9.7), 1.4, .2, 12.4)
    for i in range(40): box(rng.choice((b, c_, r_)), (rng.uniform(-28, 11) , rng.choice((rng.uniform(8, 10.6), rng.uniform(-10.6, -9))), P + .15), (rng.uniform(.3, .9), rng.uniform(.3, .6), rng.uniform(.15, .35)), [rng.uniform(-.3, .3) for _ in range(3)])
    k.done()

    # ------------------------------------------------------------ диспетчерская 28 x 18: два этажа, лестница вдоль задней стены, наверху слева глухая комната
    rng = random.Random(1975); k = K("PoolOffice"); W, D, P, F = 28, 18, .6, 10; H = F * 2 + 1; pl, c_, r_, w_d = k("Plaster"), k("Concrete"), k("CorrodedMetal"), k("Wood")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Plaster"); f.hole(8, 4.1, 5, 8.2, "cut")
    f.hole(19.6, 5.4, 6, 4.6, "cut"); f.hole(25, 5.4, 3, 4.6, "cut"); r.hole(6, 5.4, 4.6, 4.6, "cut"); l.hole(13, 5.4, 4, 4.6, "cut"); bk.hole(24, 4.1, 4.6, 8.2, "cut")
    for x in (4.6, 10.6, 18, 24): f.hole(x, F + 5.4, 3.8, 4.6, "cut")
    r.hole(6, F + 5.4, 4.6, 4.6, "cut"); r.hole(14.4, F + 5.4, 3, 4.6, "cut"); bk.hole(12, F + 5.4, 5, 4.6, "cut"); l.hole(12, F + 5.4, 4, 4.6, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", .9); solids(w_, .9)
        for h in w_.holes:
            jambs(w_, h, pl, .9)
            if h[1] > .2: grid(w_, h, w_d, 2, 2, .5, -.4); w_.beam(c_, (h[0] + h[2]) / 2, h[1] - .15, .25, h[2] - h[0] + .8, .3, .6)
        w_.beam(k("Brick"), w_.W / 2, .7, .12, w_.W + .3, 1.4, .3) if w_ in (l, r) else None
        w_.beam(c_, w_.W / 2, F + .2, .1, w_.W + .3, .6, .3); w_.beam(c_, w_.W / 2, H - .3, .35, w_.W + 1, .7, .8)
        for i in range(8):
            x, z = rng.uniform(1.5, w_.W - 1.5), rng.choice((rng.uniform(.4, 2.2), rng.uniform(8.6, 12), rng.uniform(18.6, 20)))
            if all(not (h[0] - 1.4 < x < h[2] + 1.4 and h[1] - .8 < z < h[3] + .8) for h in w_.holes): [w_.beam(k("Brick"), x + rng.uniform(-1, 1), z + j * .45, .03, rng.uniform(.8, 2.2), .42, .07) for j in range(rng.randint(2, 4))]
    # l: наверху окно комнаты пленного заколочено досками
    h = l.holes[-1]; [l.beam(k("WoodPlanks"), 12, h[1] + .7 + i * 1.15, .16, 5.4, .8, .14) for i in range(4)]
    box(c_, (0, 0, P / 2 - 1.2), (W + .8, D + .8, P + 2.4)); sol((0, 0, P / 2 - 1.2), (W + .8, D + .8, P + 2.4))
    roof(k, W, D, P + H, 1.2); box(c_, (0, 0, P + H - .3), (W - 1, D - 1, .6)); sol((0, 0, P + H), (W, D, 1.2)); antennas(k, W, D, P + H, 2)
    box(c_, (-6, -D / 2 - 1.8, -.3), (8, 3.6, 1.4)); sol((-6, -D / 2 - 1.8, -.3), (8, 3.6, 1.4)); box(c_, (-6, -D / 2 - 2, P + 9), (8.4, 4.2, .5)); sol((-6, -D / 2 - 2, P + 9), (8.4, 4.2, .5)); [bar(r_, (-6 + s * 3.7, -D / 2 - 3.6, 0), (-6 + s * 3.7, -D / 2 - 3.6, P + 8.8), .35) for s in (-1, 1)]
    box(c_, (-10, D / 2 + 1.4, -.3), (6, 2.8, 1.4)); sol((-10, D / 2 + 1.4, -.3), (6, 2.8, 1.4))
    letters(k, "CorrodedMetal", "ДИСПЕТЧЕРСКАЯ", (5.6, -D / 2 - .3, P + 8.5), 1.2, .2, 14)
    # перекрытие: проём x -4.5..8.4, y 3.8..8.1
    for x0, x1, y0, y1 in ((-13.2, 13.2, -8.2, 3.8), (-13.2, -4.5, 3.8, 8.2), (8.4, 13.2, 3.8, 8.2)): c = ((x0 + x1) / 2, (y0 + y1) / 2, P + F - .3); s_ = (x1 - x0, y1 - y0, .6); box(c_, c, s_); sol(c, s_)
    N = 14
    for i in range(N): z = P + F * (i + 1) / N; x = -7 + 1.1 * i + .55; box(c_, (x, 5.95, z - .3), (1.15, 4.3, .6)); sol((x, 5.95, z - .36), (1.15, 4.3, .72))
    bar(c_, (-7, 3.9, P - .1), (8.4, 3.9, P + F - .4), .5); bar(r_, (-7, 3.9, P + 3.2), (8.4, 3.9, P + F + 3), .16); [bar(r_, (-7 + 15.4 * t, 3.9, P + F * t), (-7 + 15.4 * t, 3.9, P + F * t + 3.2), .13) for t in (0, .2, .4, .6, .8, 1)]
    for x0, x1 in ((.4, 8.2),): [bar(r_, (x0, 3.6, P + F + z), (x1, 3.6, P + F + z), .16) for z in (1.6, 3.2)]; [bar(r_, (x0 + (x1 - x0) * t, 3.6, P + F), (x0 + (x1 - x0) * t, 3.6, P + F + 3.2), .15) for t in (0, .33, .66, 1)]; sol(((x0 + x1) / 2, 3.6, P + F + 1.6), (x1 - x0, .3, 3.2))
    def slab(x0, x1, y0, y1, z0, z1): c = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2); s_ = (x1 - x0, y1 - y0, z1 - z0); box(pl, c, s_); sol(c, s_)
    Z1, Z2, TF, TR = P, P + F, P + F - .6, P + H - .6
    slab(1.7, 2.3, -8.1, -2.4, Z1, TF); slab(1.7, 2.3, 2, 3.6, Z1, TF); slab(1.7, 2.3, -2.4, 2, Z1 + 7.8, TF)
    slab(-.3, .3, -8.1, -3.6, Z2, TR); slab(-.3, .3, .8, 3.8, Z2, TR); slab(-.3, .3, -3.6, .8, Z2 + 7.6, TR); slab(-13.1, .3, 3.5, 4.1, Z2, TR)
    for x, a, z in ((2, (-2.4, 2), Z1), (0, (-3.6, .8), Z2)): [box(w_d, (x, y, z + 3.9), (.9, .3, 7.8)) for y in a]; box(w_d, (x, sum(a) / 2, z + 7.7), (.9, a[1] - a[0] + .6, .3))
    leaf(w_d, (.4, .7, Z2), .35, 4.2, 7.4, 0); leaf(w_d, (-9.3 + .9, -D / 2 + 1, Z1), 1.75, 4.8, 8, 0)
    k.done()

    # ------------------------------------------------------------ навес 56 x 26 на четыре места по 14: открыт в -Y, грузовик входит целиком
    rng = random.Random(1976); k = K("PoolShed"); W, D, H = 56, 26, 16; b, c_, r_, m = k("Brick"), k("Concrete"), k("CorrodedMetal"), k("Metal")
    bw = Wall(k, (W / 2, D / 2, 0), *BACK, W, H - 2.4, "Brick"); bw.hole(12, 4, 5, 8, "cut"); bw.done(); solids(bw, .8); jambs(bw, bw.holes[0], b, .8); q = Wall(k, (-W / 2, D / 2 - .8, 0), *FRONT, W, H - 2.4, "Plaster"); q.holes = [(W - 14.5, 0, W - 9.5, 8, "cut", 0)]; q.done(); bw.beam(c_, W / 2, H - 2.3, -.4, W + .4, .4, 1.1)
    for s, nn in ((-1, LEFT), (1, RIGHT)): box(b, (s * (W / 2 - .4), 0, 3), (.8, D - 4, 6)); sol((s * (W / 2 - .4), 0, 3), (.8, D - 4, 6)); box(c_, (s * (W / 2 - .4), 0, 6.1), (1.1, D - 3.8, .3))
    zr = lambda y: H - (y + D / 2) / D * 2.4
    for i in range(5): x = -W / 2 + .8 + (W - 1.6) * i / 4; box(c_, (x, -D / 2 + .8, zr(-D / 2) / 2 - .4), (1.2, 1.2, zr(-D / 2) - .8)); box(c_, (x, -D / 2 + .8, .5), (1.9, 1.9, 1)); sol((x, -D / 2 + .8, zr(-D / 2) / 2 - .4), (1.2, 1.2, zr(-D / 2) - .8)); bar(r_, (x, -D / 2 - 1.4, zr(-D / 2) + .1), (x, D / 2, zr(D / 2) - .2), .6); [bar(r_, (x, -D / 2 + 1, H - 3), (x, -D / 2 + 4, zr(-D / 2 + 4)), .25)]
    for t in range(9): y = -D / 2 - 1.2 + (D + 1.2) * t / 8; bar(r_, (-W / 2 - .6, y, zr(y) + .4), (W / 2 + .6, y, zr(y) + .4), .28)
    a = -math.atan2(2.4, D)
    for i in range(16):
        for j in range(5):
            if rng.random() < .13: continue
            y = -D / 2 - 1.3 + (D + 1.6) * (j + .5) / 5; box(m, (-W / 2 + W * (i + .5) / 16, y, zr(y) + .66 + (j % 2) * .04), (W / 16 + .14, (D + 1.6) / 5 + .4, .12), (a + rng.uniform(-.01, .01), rng.uniform(-.012, .012), rng.uniform(-.02, .02)))
    [sol((0, -D / 2 + D * (q + .5) / 4, zr(-D / 2 + D * (q + .5) / 4) + .5), (W, D / 4, .6)) for q in range(4)]; box(c_, (0, 0, -.6), (W, D, 1.5)); sol((0, 0, -.6), (W, D, 1.5))
    k.done()

    # ------------------------------------------------------------ КПП 11 x 8, окно в -Y
    rng = random.Random(1977); k = K("PoolGate"); W, D, H, P = 11, 8, 8.6, .4; c_, r_ = k("Concrete"), k("CorrodedMetal")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Brick"); f.hole(5.5, 5, 6.4, 3.6, "cut"); r.hole(4.6, 3.8, 4, 7.6, "cut"); l.hole(4, 5, 3.4, 3.6, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", .7); solids(w_, .7)
        for h in w_.holes: jambs(w_, h, k("Brick"), .7); (grid(w_, h, k("Wood"), 3 if w_ is f else 2, 1, .4, -.3), w_.beam(c_, (h[0] + h[2]) / 2, h[1] - .15, .3, h[2] - h[0] + .8, .3, .8)) if h[1] > .2 else None
        w_.beam(k("Plaster"), w_.W / 2, 1.5, .06, w_.W + .16, 3, .14) if w_ in (f, l, bk) else None
    box(c_, (0, 0, P / 2 - 1), (W + .6, D + .6, P + 2)); sol((0, 0, P / 2 - 1), (W + .6, D + .6, P + 2)); box(c_, (0, -.4, P + H + .3), (W + 2, D + 2.4, .7)); sol((0, -.4, P + H + .3), (W + 2, D + 2.4, .7)); box(k("Slate"), (0, -.4, P + H + .7), (W + 1.6, D + 2, .12)); box(c_, (W / 2 + 1.2, .6, -.5), (2.4, 5, 1.4)); sol((W / 2 + 1.2, .6, -.5), (2.4, 5, 1.4))
    leaf(k("Wood"), (W / 2 + .1, 2.6, P), -.5, 3.9, 7.4, 0); letters(k, "Plaster", "КПП", (0, -D / 2 - .1, P + 7.4), .9, .1); lathe(r_, (-3, 1, P + H), (-3, 1, P + H + 2.6), ((0, .3), (1, .3)), 8); k.done()

if PART == "hub":   # «Перекрёсток»: заводская территория вокруг привала. Спальный ангар, гаражи, контора с башней, галерея над воротами, баки, трубы, навес, вагончик, забор
    def arch(w_, h, rise, d, m, n=10):
        """Полукруглый верх у прямого проёма."""
        x0, x1, z1 = h[0], h[2], h[3]; cx, hw = (x0 + x1) / 2, (x1 - x0) / 2; P = [(cx - hw * math.cos(i * math.pi / n), z1 - rise + rise * math.sin(i * math.pi / n)) for i in range(n + 1)]
        for (ax, az), (bx, bz) in zip(P, P[1:]):
            m.face([w_.at(ax, az), w_.at(bx, bz), w_.at(bx, z1), w_.at(ax, z1)], Q); m.face([w_.at(ax, z1, -d), w_.at(bx, z1, -d), w_.at(bx, bz, -d), w_.at(ax, az, -d)], Q); m.face([w_.at(bx, bz), w_.at(ax, az), w_.at(ax, az, -d), w_.at(bx, bz, -d)], Q)
            w_.beam(k("Brick"), (ax + bx) / 2, (az + bz) / 2 + .35, .1, .9, .8, .3)
    def leafs(m, r_, hinge, ang, w, h, glass=0, flip=1):
        """Створка ворот: лист, рама, раскосы, ржавый низ; сверху полоса стёкол."""
        c = Vector(hinge); R = Matrix.Rotation(ang, 3, "Z"); g = lambda x, y, z: c + R @ Vector((x, y, z)); hh = h - glass
        box(m, g(w / 2, 0, hh / 2), (w, .2, hh), (0, 0, ang)); box(r_, g(w / 2, -.13, .8), (w - .1, .06, 1.5), (0, 0, ang))
        for x in (.15, w / 2, w - .15): box(m, g(x, 0, h / 2), (.3, .34, h), (0, 0, ang))
        for z in (.15, hh * .5, hh, h - .1): box(m, g(w / 2, 0, z), (w, .34, .26), (0, 0, ang))
        if glass: box(k("Glass"), g(w / 2, 0, h - glass / 2), (w - .4, .06, glass - .3), (0, 0, ang))
        for _ in range(5): box(r_, g(rng.uniform(.6, w - .6), -.12, rng.uniform(2, hh - 1)), (rng.uniform(.3, 1.1), .04, rng.uniform(.3, 1.3)), (0, 0, ang))
        box(k("Rubber"), g(w - .7, -.24, hh * .42), (.2, .2, .9), (0, 0, ang)); sol(g(w / 2, 0, h / 2), (w, .4, h), ang)
    def lattice(m, x, y, h, w=1.1):
        """Стойка из двух швеллеров с планками."""
        for s in (-1, 1): box(m, (x, y + s * w / 2, h / 2), (.7, .22, h))
        for i in range(int(h / 1.6)): [box(m, (x + s * .33, y, .9 + i * 1.6), (.08, w, .5)) for s in (-1, 1)]
        box(k("Concrete"), (x, y, .3), (1.6, w + 1, 1)); sol((x, y, h / 2), (.9, w + .3, h))

    # ------------------------------------------------------------ спальный ангар 56 x 36, конёк вдоль X, ворота в торце -X
    rng = random.Random(2001); k = K("HubHall"); W, D, H, RH, P = 56, 36, 16, 7, .5; b, c_, r_, m = k("Brick"), k("Concrete"), k("CorrodedMetal"), k("Metal")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Brick"); l.hole(D / 2, 6, 15, 12, "cut"); r.hole(8, 4, 5, 8, "cut"); r.hole(24, 9, 10, 5, "cut")
    for w_ in (f, bk):
        for i in range(6): w_.hole(5.5 + i * 9, 7.6, 6.2, 8, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", 1); solids(w_, 1)
        for h in w_.holes:
            jambs(w_, h, b, 1)
            if h[1] > .2: grid(w_, h, r_, 4, 5, .62); w_.beam(c_, (h[0] + h[2]) / 2, h[1] - .2, .2, h[2] - h[0] + .8, .4, .7)
            w_.beam(c_, (h[0] + h[2]) / 2, h[3] + .4, .1, h[2] - h[0] + 1.2, .8, .4)
        if w_ is not l:
            for i in range(round(w_.W / 9) + 1): w_.beam(b, min(max(w_.W * i / round(w_.W / 9), .7), w_.W - .7), H / 2, .25, 1.4, H, .7) if w_ in (f, bk) else None
            w_.beam(c_, w_.W / 2, .7, .12, w_.W + .4, 1.6, .4) if w_ is not r else None
        w_.beam(c_, w_.W / 2, H - .4, .35, w_.W + .9, .9, .9)
    for x in (1, D - 1): l.beam(b, x, H / 2, .25, 2, H, .7)
    for y in (D / 2 - 8.2, D / 2 + 8.2): l.beam(c_, y, 6.6, .3, 1.4, 13.2, 1)
    l.beam(c_, D / 2, 13, .35, 18.6, 1.6, 1.2); g_ = (D / 2 - 6, 17.2, D / 2 + 6, 19.6); l.H = H
    gables(W, D, P + H, RH, .0, "Brick"); l.quad(k("Slate"), g_[0], g_[1], g_[2], g_[3], .06); [l.beam(r_, g_[0] + 12 * i / 6, 18.4, .1, .2, 2.4, .2) for i in range(7)]; [l.beam(c_, D / 2, z, .12, 12.8, .35, .4) for z in (17.1, 19.7)]
    roofing(W, D, P + H + .3, RH, .05, ((1, 6, 13),), 1.6)
    for s in (-1, 1):   # карниз торца
        for q in (-1, 1): bar(c_, (s * (W / 2 + .3), q * (D / 2 + 1.4), P + H - .3), (s * (W / 2 + .3), 0, P + H + RH + .1), .7)
    for x in [-22 + i * 11 for i in range(5)]:   # фермы и колонны
        up = lambda y: P + H - .7 + (RH - .4) * (1 - abs(y) / (D / 2)); Y = [-17, -11.3, -5.7, 0, 5.7, 11.3, 17]; bar(c_, (x, -17, P + H - .7), (x, 17, P + H - .7), .8)
        for a, e in zip(Y, Y[1:]): bar(c_, (x, a, up(a)), (x, e, up(e)), .7); bar(c_, (x, a, P + H - .7), (x, a, up(a)), .45); bar(c_, (x, a if a < 0 else e, P + H - .7), (x, e if a < 0 else a, up(e if a < 0 else a)), .45)
        for s in (-1, 1): box(c_, (x, s * 16.2, P + H / 2 - .4), (1.3, 1.5, H - .8)); sol((x, s * 16.2, P + H / 2), (1.3, 1.5, H))
    box(c_, (0, 0, P / 2 - 1), (W + .6, D + .6, P + 2)); sol((0, 0, P / 2 - 1), (W + .6, D + .6, P + 2)); box(c_, (-W / 2 - 2.6, 0, -.55), (5.4, 17, 1.7)); sol((-W / 2 - 2.6, 0, -.55), (5.4, 17, 1.7)); box(c_, (W / 2 + 1.4, -10, -.5), (2.8, 7, 1.6)); sol((W / 2 + 1.4, -10, -.5), (2.8, 7, 1.6))
    for s in (-1, 1): sol((0, s * D / 4, P + H + RH / 2 + .6), (W, .01 + D / 2, .8))
    leafs(m, r_, (-W / 2 - .4, 7.3, P), math.pi - .35, 7.2, 11.8, 2.4); leafs(m, r_, (-W / 2 - .4, -7.3, P), math.pi / 2, 7.2, 11.8, 2.4)
    for i in range(40): box(rng.choice((b, c_, r_)), (rng.uniform(-25, 25), rng.choice((-1, 1)) * rng.uniform(12.5, 15), P + .12), (rng.uniform(.3, 1), rng.uniform(.3, .6), rng.uniform(.12, .3)), [rng.uniform(-.3, .3) for _ in range(3)])
    k.done()

    # ------------------------------------------------------------ гаражи 60 x 20: четыре ворот с арками в -Y; второй бокс открыт, четвёртый приоткрыт
    rng = random.Random(2002); k = K("HubGarages"); W, D, H, P = 60, 20, 13, .4; b, c_, r_, m = k("Brick"), k("Concrete"), k("CorrodedMetal"), k("Metal")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Brick")
    for i in range(4): f.hole(7.5 + 15 * i, 5, 10, 10, "cut")
    bk.hole(52.5, 9, 6, 3, "cut"); bk.hole(22.5, 9, 6, 3, "cut"); bk.hole(37.5, 9, 6, 3, "cut"); bk.hole(7.5, 9, 6, 3, "cut")
    for w_ in wl:
        w_.done(); inner(w_, "Plaster", .9); solids(w_, .9)
        for h in w_.holes:
            jambs(w_, h, b, .9)
            if h[1] > .2: grid(w_, h, r_, 4, 2, .6)
            else: arch(w_, h, 2.8, .9, b)
        w_.beam(c_, w_.W / 2, H - .35, .35, w_.W + 1, .8, .9)
        [w_.beam(k("Plaster"), w_.W / 2, z, .03, w_.W + .06, .1, .06) for z in (1.6, 10.8)] if w_ is not f else None
    for i in range(5): f.beam(b, min(max(15 * i, .8), W - .8), H / 2, .3, 1.6, H, .7)
    for i in range(1, 4): x = -W / 2 + 15 * i; box(k("Plaster"), (x, 0, P + H / 2), (.7, D - 1.6, H)); sol((x, 0, P + H / 2), (.7, D - 1.6, H))
    box(c_, (0, 0, P / 2 - 1), (W + .5, D + .5, P + 2)); sol((0, 0, P / 2 - 1), (W + .5, D + .5, P + 2)); box(c_, (0, -D / 2 - 2, -.5), (W, 4, 1.6)); sol((0, -D / 2 - 2, -.5), (W, 4, 1.6))
    box(c_, (0, 0, P + H + .1), (W - 1, D - 1, .5)); roof(k, W, D, P + H + .2, .9); sol((0, 0, P + H + .3), (W, D, 1)); [lathe(r_, (x, 3, P + H), (x, 3, P + H + 3.4), ((0, .45), (.8, .45), (.8, .85), (1, .85)), 10) for x in (-22, 8, 23)]
    y = -D / 2 - .1
    for i, (a1, a2) in enumerate(((0, 0), (-1.9, 2.1), (0, 0), (0, .9))):
        x = -W / 2 + 7.5 + 15 * i; back = .55 if i in (0, 2) or a1 == 0 else 0
        leafs(m, r_, (x - 4.95, y + (.5 if a1 == 0 else -.2), P), a1, 4.95, 9.9 if a1 else 9.9); leafs(m, r_, (x + 4.95, y + (.5 if a2 == 0 else -.2), P), math.pi + a2 * (1 if a2 else 0), 4.95, 9.9)
    for i in range(4): letters(k, "Plaster", str(i + 1), (-W / 2 + 7.5 + 15 * i, -D / 2 - .14, P + 10.9), 1.1, .12)
    k.done()

    # ------------------------------------------------------------ контора из панелей 46 x 20, два этажа, справа лестничная башня; внутрь хода нет
    rng = random.Random(2003); k = K("HubAdmin"); W, D, H, P = 46, 20, 21, .8; c_, r_ = k("Concrete"), k("CorrodedMetal")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Concrete"); f.hole(12, 4, 5, 8, "open", 1.4); f.quad(k("Wood"), 9.5, 0, 14.5, 8, -1.3)
    for x in (4.5, 20, 27.5, 35, 41.5): f.hole(x, 5.4, 4.8, 4.8)
    for x in (4.5, 12, 20, 27.5, 35, 41.5): f.hole(x, 15.4, 4.8, 5)
    for x in range(6): [bk.hole(4.5 + x * 7.4, z, 4.8, 4.8) for z in (5.4, 15.4)]
    for w_ in (l, r): [w_.hole(x, z, 4, 4.8) for x in (6, 14) for z in (5.4, 15.4)]
    for w_ in wl:
        seams(k, w_, [w_.W * i / round(w_.W / 7.6) for i in range(round(w_.W / 7.6) + 1)], (3, 10.4, 18.6)); w_.done()
        for h in w_.holes:
            if h[1] > .2 and h[1] < 8: [w_.beam(r_, h[0] + (h[2] - h[0]) * (i + .5) / 6, (h[1] + h[3]) / 2, .12, .14, h[3] - h[1] + .3, .14) for i in range(6)]; [w_.beam(r_, (h[0] + h[2]) / 2, z, .12, h[2] - h[0] + .3, .14, .14) for z in (h[1] + .5, h[3] - .5)]
        for _ in range(7):
            x, z = rng.uniform(2, w_.W - 2), rng.choice((rng.uniform(.5, 1.8), rng.uniform(9, 11.6), rng.uniform(19, 20)))
            [w_.beam(k("Brick"), x + rng.uniform(-.8, .8), z + j * .45, .03, rng.uniform(1, 2.6), .42, .07) for j in range(rng.randint(2, 4))] if all(not (h[0] - 2 < x < h[2] + 2 and h[1] - 1.4 < z < h[3] + 1.4) for h in w_.holes) else None
        w_.beam(k("Brick"), w_.W / 2, .6, .1, w_.W + .2, 1.4, .3)
    roof(k, W, D, P + H, 1.3); sol((0, 0, (P + H) / 2 + .6), (W, D, P + H + 1.2)); antennas(k, W, D, P + H, 2)
    box(c_, (-11, -D / 2 - 2.2, 9.6), (9, 4.6, .6)); box(c_, (-11, -D / 2 - 2.2, 0), (9, 4.4, 1.6)); sol((-11, -D / 2 - 2.2, 0), (9, 4.4, 1.6)); [bar(r_, (-11 + s * 4, -D / 2 - 4, .6), (-11 + s * 4, -D / 2 - 4, 9.4), .35) for s in (-1, 1)]
    TW, TD, TH = 13, 14, 40; tx = W / 2 + TW / 2 - .2; tw = walls(k, TW, TD, TH, P, "Plaster", tx, -1.5)   # башня
    for i in range(5): tw[0].hole(TW / 2, 6 + i * 7, 5.4, 4.2, "window")
    for w_ in tw: w_.done(); w_.beam(c_, w_.W / 2, TH - .5, .3, w_.W + .8, 1.2, .8); [w_.beam(c_, x, TH / 2, .16, 1.1, TH, .5) for x in (.55, w_.W - .55)]
    [tw[0].beam(c_, TW / 2, 3 + i * 7, .14, 6.6, .6, .5) for i in range(6)]; roof(k, TW, TD, P + TH, 1.4, tx, -1.5); sol((tx, -1.5, (P + TH) / 2 + .6), (TW, TD, P + TH + 1.2))
    lx = -W / 2 - .7; [bar(r_, (lx, y, .4), (lx, y, P + H + 4), .2) for y in (5.4, 7)]; [bar(r_, (lx, 5.4, 1 + i * 1.1), (lx, 7, 1 + i * 1.1), .13) for i in range(22)]
    k.done()

    # ------------------------------------------------------------ галерея над воротами 58: снизу кирпич, сверху гофра, проезд 16 x 12.4 посередине
    rng = random.Random(2004); k = K("HubGallery"); b, c_, r_, m = k("Brick"), k("Concrete"), k("CorrodedMetal"), k("Metal"); L_, G, Z0, Z1, Y = 29, 8, 12.8, 20.4, 3.6
    for s in (-1, 1):
        w_ = Wall(k, (-L_ if s < 0 else G, -1, -1), *FRONT, L_ - G, Z0 + .6, "Brick"); w_.done(); q = Wall(k, (-G if s < 0 else L_, 1, -1), *BACK, L_ - G, Z0 + .6, "Brick"); q.done(); sol((s * (L_ + G) / 2, 0, Z0 / 2 - .7), (L_ - G, 2, Z0 + .6))
        box(c_, (s * (G + .8), 0, Z0 / 2 - .5), (1.8, 3, Z0 + 1)); sol((s * (G + .8), 0, Z0 / 2 - .5), (1.8, 3, Z0 + 1)); box(b, (s * L_, 0, Z0 / 2 - .7), (.4, 2, Z0 + .6))
        for x in (14, 20.5, 27): box(c_, (s * x, 0, Z0 / 2 - .5), (1.3, 2.8, Z0 + 1))
        box(c_, (s * (L_ + G) / 2, 0, .3), (L_ - G, 2.6, 1.6))
        for x in (11, 19, 27): [bar(r_, (s * x, q * 3, Z0), (s * x, q * 1, Z0 - 3), .3) for q in (-1, 1)]
    box(c_, (0, 0, Z0 + .2), (2 * L_, 2 * Y, .5)); sol((0, 0, (Z0 + Z1) / 2), (2 * L_, 2 * Y, Z1 - Z0 + .6))
    for s in (-1, 1):   # гофрированные борта с выбитыми окошками
        holes = [(x, Z0 + 4.4) for x in (-22, -13, 5, 14, 24)]; n = 96
        for i in range(n):
            x = -L_ + 2 * L_ * (i + .5) / n; mat = r_ if rng.random() < .75 else m; cut = any(abs(x - hx) < 1.6 for hx, _ in holes); d_ = .1 if i % 2 else 0
            for z0, z1 in (((Z0 + .3, Z0 + 3.4), (Z0 + 5.4, Z1)) if cut else ((Z0 + .3, Z1),)): box(mat, (x, s * (Y + d_), (z0 + z1) / 2), (2 * L_ / n + .03, .14, z1 - z0))
        for hx, hz in holes: box(k("Slate"), (hx, s * (Y - .15), hz), (3.4, .1, 2.1)); [box(r_, (hx + q * 1.65, s * (Y + .12), hz), (.2, .3, 2.2)) for q in (-1, 0, 1)]
        for z in (Z0 + .4, Z0 + 3.2, Z1 - .2): box(r_, (0, s * (Y + .22), z), (2 * L_, .16, .3))
    for s in (-1, 1): box(r_, (s * L_, 0, (Z0 + Z1) / 2), (.2, 2 * Y, Z1 - Z0))
    for i in range(24):
        for s in (-1, 1): box(m, (-L_ + 2 * L_ * (i + .5) / 24, s * 2.1, Z1 + .9), (2 * L_ / 24 + .06, 4.6, .12), (-s * .34, rng.uniform(-.02, .02), 0))
    leafs(m, r_, (-G, -1.2, .1), -1.75, 7.8, 11.6, 0); leafs(m, r_, (G, -1.2, .1), math.pi + 1.45, 7.8, 11.6, 0); k.done()

    # ------------------------------------------------------------ три ржавых бака, бак под куполом, эстакада труб, спуск
    rng = random.Random(2005); k = K("HubTanks"); r_, c_, m = k("CorrodedMetal"), k("Concrete"), k("Metal"); box(c_, (0, 0, .3), (42, 14, 2.6)); sol((0, 0, .3), (42, 14, 2.6))
    for i, h in enumerate((36, 34, 36)):
        x = -13.5 + 13.5 * i; lathe(r_, (x, 0, 1.4), (x, 0, h), ((0, 5.2), (.965, 5.2), (1, 1.2)), 24); sol((x, 0, h / 2), (8.6, 8.6, h)); sol((x, 0, h / 2), (8.6, 8.6, h), math.pi / 4)
        for j in range(7): z = 3 + j * (h - 5) / 6; lathe(r_, (x, 0, z), (x, 0, z + .34), ((0, 5.2), (0, 5.42), (1, 5.42), (1, 5.2)), 24, False)
        for q in range(8): a = q * math.pi / 4 + .2; box(r_, (x + math.cos(a) * 5.3, math.sin(a) * 5.3, 2.6), (.5, .5, 2.6), (0, 0, a))
        lathe(m, (x, 0, h - .3), (x, 0, h + 1.4), ((0, .9), (.7, .9), (.7, 1.3), (1, 1.3)), 10); [bar(m, (x + s * .7, -5.6, 1.6), (x + s * .7, -5.6, h - .6), .16) for s in (-1, 1)]; [bar(m, (x - .7, -5.6, 2.4 + j * 1.3), (x + .7, -5.6, 2.4 + j * 1.3), .11) for j in range(int((h - 4) / 1.3))]
    for z in (4.4, 6.2): cyl(r_, (-20, -3.6, z), (20, -3.6, z), .55, 10)
    k.done()
    rng = random.Random(2006); k = K("HubDome"); r_, p_, c_ = k("CorrodedMetal"), k("Plaster"), k("Concrete"); lathe(c_, (0, 0, -1), (0, 0, 12), ((0, 8.4), (1, 8.4)), 24); sol((0, 0, 10), (14.4, 14.4, 22)); sol((0, 0, 10), (14.4, 14.4, 22), math.pi / 4)
    for i in range(4): z = 12 + i * 2.6; lathe(p_, (0, 0, z), (0, 0, z + 2.6), ((0, 9), (1, 9)), 28); lathe(r_, (0, 0, z + 2.1), (0, 0, z + 2.6), ((0, 9), (0, 9.4), (1, 9.4), (1, 9)), 28, False)
    lathe(p_, (0, 0, 22.4), (0, 0, 26), [(math.sin(i * math.pi / 12), 9 * math.cos(i * math.pi / 12)) for i in range(7)], 28); lathe(r_, (0, 0, 25.8), (0, 0, 27), ((0, 1.4), (1, 1.4)), 12)
    for i in range(20): a, e = i * math.pi / 10, (i + 1) * math.pi / 10; A, B_ = Vector((math.cos(a) * 8.8, math.sin(a) * 8.8, 22.5)), Vector((math.cos(e) * 8.8, math.sin(e) * 8.8, 22.5)); bar(r_, A, A + Vector((0, 0, 2.6)), .16); bar(r_, A + Vector((0, 0, 2.6)), B_ + Vector((0, 0, 2.6)), .16); bar(r_, A + Vector((0, 0, 1.4)), B_ + Vector((0, 0, 1.4)), .12)
    k.done()
    k = K("HubPipe"); r_, m = k("CorrodedMetal"), k("Metal"); lattice(r_, -11.4, 0, 14.4); box(r_, (-11.4, 0, 14.6), (1, 5.4, .5))   # пролёт 24, стойка слева
    for y, q, z in ((-1.3, 1.15, 16), (1.5, .8, 15.7)):
        cyl(r_ if q > 1 else m, (-12, y, z), (12, y, z), q, 14); [lathe(r_, (x, y, z), (x + .5, y, z), ((0, q), (0, q + .28), (1, q + .28), (1, q)), 14, False) for x in (-10, -2, 6)]
    k.done()
    k = K("HubPipeEnd"); r_, m = k("CorrodedMetal"), k("Metal"); lattice(r_, .6, 0, 14.4); box(r_, (.6, 0, 14.6), (1, 5.4, .5))
    for y, q, z in ((-1.3, 1.15, 16), (1.5, .8, 15.7)):   # колено вниз
        mm = r_ if q > 1 else m; cyl(mm, (0, y, z), (3, y, z), q, 14); A = [Vector((3 + 2.4 * math.sin(i * math.pi / 12), y, z - 2.4 + 2.4 * math.cos(i * math.pi / 12))) for i in range(7)]; [cyl(mm, a - (e - a) * .22 * q, e + (e - a) * .22 * q, q, 14) for a, e in zip(A, A[1:])]; cyl(mm, A[-1], (5.4, y, -1), q, 14); lathe(r_, (5.4, y, 3), (5.4, y, 3.5), ((0, q), (0, q + .35), (1, q + .35), (1, q)), 14, False)
    sol((5.4, 0, 7), (2.4, 4.6, 15)); k.done()

    # ------------------------------------------------------------ навес на стальных стойках 40 x 18
    rng = random.Random(2007); k = K("HubCanopy"); W, D = 40, 18; r_, m, c_ = k("CorrodedMetal"), k("Metal"), k("Concrete"); zr = lambda y: 13.4 - (y + D / 2) / D * 1.8
    for i in range(5):
        x = -W / 2 + 1 + (W - 2) * i / 4
        for s in (-1, 1): y = s * (D / 2 - 1.4); box(r_, (x, y, zr(y) / 2 - .3), (.7, .7, zr(y))); box(c_, (x, y, .1), (1.6, 1.6, 1)); sol((x, y, 6), (.8, .8, 12.6))
        bar(r_, (x, -D / 2, zr(-D / 2)), (x, D / 2, zr(D / 2)), .4); bar(r_, (x, -D / 2 + 1, zr(0) - 1.6), (x, D / 2 - 1, zr(0) - 1.6), .26); Y = [-7.6 + 15.2 * j / 6 for j in range(7)]; [bar(r_, (x, a, zr(0) - 1.6 if j % 2 else zr(a)), (x, e, zr(e) if j % 2 else zr(0) - 1.6), .18) for j, (a, e) in enumerate(zip(Y, Y[1:]))]
    for t in range(6): y = -D / 2 + D * t / 5; bar(r_, (-W / 2 - .6, y, zr(y) + .3), (W / 2 + .6, y, zr(y) + .3), .24)
    for i in range(13):
        for j in range(4):
            if rng.random() < .2: continue
            y = -D / 2 + D * (j + .5) / 4; hang = rng.random() < .06; box(m if rng.random() < .6 else r_, (-W / 2 + W * (i + .5) / 13, y, zr(y) + .5 + (j % 2) * .04 - hang * .5), (W / 13 + .1, D / 4 + .4, .1), (-.1 + hang * .25 + rng.uniform(-.012, .012), rng.uniform(-.015, .015), rng.uniform(-.02, .02)))
    sol((0, 0, zr(0) + .5), (W, D, .5)); k.done()

    # ------------------------------------------------------------ вагончик 20 x 8 на колёсах, дверь в -Y
    rng = random.Random(2008); k = K("HubCabin"); W, D, H, P = 20, 8, 8.2, 2.4; m, r_, w_d = k("Metal"), k("CorrodedMetal"), k("Wood")
    f, bk, l, r = wl = walls(k, W, D, H, P, "Metal"); f.hole(5, 3.7, 3.2, 7, "open", .3); f.quad(w_d, 3.4, .2, 6.6, 7.2, -.25); f.hole(12, 5, 3.4, 2.8); f.hole(16.6, 5, 2.6, 2.8); bk.hole(6, 5, 3, 2.8); r.hole(4, 5, 3, 2.8)
    for w_ in wl:
        w_.done(); [w_.beam(m, x * 1.0, H / 2, .06, .12, H, .12) for x in [i * .9 + .2 for i in range(int(w_.W / .9))] if all(not (h[0] - .2 < x < h[2] + .2) for h in w_.holes)]; [w_.beam(r_, w_.W / 2, z, .1, w_.W + .2, .3, .2) for z in (.15, H - .15)]
    A = [(-1, 0), (-.7, .7), (0, 1), (.7, .7), (1, 0)]
    for (a, za), (e, ze) in zip(A, A[1:]): r_.face([Vector((-W / 2 - .3, a * 4.3, P + H + za)), Vector((-W / 2 - .3, e * 4.3, P + H + ze)), Vector((W / 2 + .3, e * 4.3, P + H + ze)), Vector((W / 2 + .3, a * 4.3, P + H + za))][::-1], Q)
    for s in (-1, 1): T_ = [Vector((s * (W / 2 + .3), a * 4.3, P + H + za)) for a, za in A]; r_.face(T_ if s > 0 else T_[::-1], [(0, 0)] * 5)
    box(r_, (0, 0, P - .3), (W, 5, .6)); [lathe(k("Rubber"), (x, s * 3.7, 1), (x, s * 2.7, 1), ((0, .7), (0, 1.2), (1, 1.2), (1, .7)), 14) for x in (-6.5, 6.5) for s in (-1, 1)]; [bar(r_, (x, -3.4, 1), (x, 3.4, 1), .3) for x in (-6.5, 6.5)]; bar(r_, (W / 2, -1.4, P - .4), (W / 2 + 4, 0, .5), .3); bar(r_, (W / 2, 1.4, P - .4), (W / 2 + 4, 0, .5), .3)
    for i in range(3): box(w_d, (-5, -D / 2 - .6 - i * .9, 1.9 - i * .8), (3.8, .9, .2)); sol((-5, -D / 2 - .6 - i * .9, .95 - i * .4), (3.8, .9, 1.9 - i * .8))
    for x in (-6.8, -3.2): bar(w_d, (x, -D / 2 - .1, 2), (x, -D / 2 - 2.8, .1), .3)
    lathe(r_, (6, 1, P + H + .6), (6, 1, P + H + 3), ((0, .3), (.8, .3), (.8, .6), (1, .6)), 8); sol((0, 0, (P + H) / 2 + .5), (W, D, P + H + 1)); k.done()

    # ------------------------------------------------------------ секция забора 10: рёбра и круглые окошки поверху
    rng = random.Random(2009); k = K("HubFence"); c_ = k("Concrete"); Z0, Z1, ZT = 7, 8.9, 9.4; n = 4; cw = 9 / n
    box(c_, (5 - .5, 0, 3.9), (1, 1.1, 11.8)); box(c_, (4.5, 0, 9.95), (1.3, 1.4, .4)); box(c_, (-.5, 0, 3), (9.1, .5, 8)); box(c_, (-.5, 0, .2), (9.1, .8, 2)); box(c_, (-.5, 0, 9.15), (9.1, .7, .5)); box(c_, (-.5, 0, 7), (9.1, .62, .16))
    for i in range(12): x = -4.7 + 9 * (i + .5) / 12 - .3; box(c_, (x, 0, 4), (.3, .72, 5.6))
    for i in range(n):
        x0 = -5 + cw * i; cx, cz, q = x0 + cw / 2, (Z0 + Z1) / 2, .66; N = 16; C = [(cx + q * math.cos(j * 2 * math.pi / N), cz + q * math.sin(j * 2 * math.pi / N)) for j in range(N + 1)]
        def edge(j): a = j * 2 * math.pi / N; u, v = math.cos(a), math.sin(a); t = min((cw / 2) / max(abs(u), 1e-6), ((Z1 - Z0) / 2) / max(abs(v), 1e-6)); return (cx + u * t, cz + v * t)
        E = [edge(j) for j in range(N + 1)]
        for j in range(N):
            for s in (-1, 1): F_ = [Vector((C[j][0], s * .25, C[j][1])), Vector((E[j][0], s * .25, E[j][1])), Vector((E[j + 1][0], s * .25, E[j + 1][1])), Vector((C[j + 1][0], s * .25, C[j + 1][1]))]; c_.face(F_ if s < 0 else F_[::-1], Q)
            if abs(E[j][0] - E[j + 1][0]) > 1e-4 and abs(E[j][1] - E[j + 1][1]) > 1e-4:   # угол клетки
                kx, kz = (cx + math.copysign(cw / 2, E[j][0] + E[j + 1][0] - 2 * cx), cz + math.copysign((Z1 - Z0) / 2, E[j][1] + E[j + 1][1] - 2 * cz))
                for s in (-1, 1): T_ = [Vector((E[j][0], s * .25, E[j][1])), Vector((kx, s * .25, kz)), Vector((E[j + 1][0], s * .25, E[j + 1][1]))]; c_.face(T_ if s < 0 else T_[::-1], [(0, 0)] * 3)
            c_.face([Vector((C[j][0], .25, C[j][1])), Vector((C[j + 1][0], .25, C[j + 1][1])), Vector((C[j + 1][0], -.25, C[j + 1][1])), Vector((C[j][0], -.25, C[j][1]))][::-1], Q)
    sol((0, 0, 4), (10, .8, 11.6)); k.done()

    # ------------------------------------------------------------ стальной щит с подпорками, щит объявления
    rng = random.Random(2010); k = K("HubShield"); m, r_ = k("Metal"), k("CorrodedMetal"); box(r_, (0, 0, 3.2), (5.4, .2, 6.4)); [box(m, (x, -.12, 3.2), (.3, .2, 6.4)) for x in (-2.55, 0, 2.55)]; [box(m, (0, -.12, z), (5.4, .2, .3)) for z in (.2, 3, 6.2)]; box(k("Slate"), (0, -.13, 4.9), (1.8, .06, .4))
    for x in (-2, 2): bar(m, (x, .1, 5), (x, 3, 0), .28); bar(m, (x, 0, .15), (x, 3.1, .15), .24)
    for _ in range(6): box(m, (rng.uniform(-2.2, 2.2), -.115, rng.uniform(.8, 5.8)), (rng.uniform(.4, 1.2), .03, rng.uniform(.3, 1)))
    sol((0, 0, 3.2), (5.4, .5, 6.4)); k.done()
    k = K("HubSign"); r_, m = k("CorrodedMetal"), k("Metal"); [box(r_, (-6 + .5 * i + .25, (i % 2) * .08, 3), (.52, .12, 6)) for i in range(24)]; [box(m, (0, .16, z), (12.2, .16, .25)) for z in (.4, 5.6)]; [box(m, (x, .1, 3), (.22, .4, 6.2)) for x in (-6, 6)]; k.done()

if PART == "tavern":   # бар «Перекрёсток»: подвал под старым залом. z = 0 — улица, пол зала на L. Перед (вход) в -Y
    L, TOP, IX, IY, LAND, YS = -5, 7, 22.7, 15.7, -4, -9.8
    rng = random.Random(100); V = Vector
    def slab(a, b, z0, z1, t=.8, holes=(), mat="Brick", solid=True):
        """Стена в толщину t от a до b; holes: (от, до, низ, верх) вдоль стены. Лицо справа по ходу."""
        a, b = V((*a, z0)), V((*b, z0)); W_ = (b - a).length; u = (b - a) / W_; n = V((u.y, -u.x, 0))
        f = Wall(k, a + n * t / 2, u, n, W_, z1 - z0, mat); r = Wall(k, b - n * t / 2, -u, -n, W_, z1 - z0, mat)
        f.holes = [(h[0], h[2] - z0, h[1], h[3] - z0, "open", t) for h in holes]; r.holes = [(W_ - h[1], h[2] - z0, W_ - h[0], h[3] - z0, "cut", 0) for h in holes]
        f.done(); r.done()
        if solid: solids(f, t)
        return f, r
    def peel(wl, cover, seed, d=.1, s=.62, lo=0):
        """Штукатурка с рваным краем поверх кирпича: чем выше, тем целее."""
        m = k("Plaster"); nx, nz = max(1, round(wl.W / s)), max(1, round((wl.H - lo) / s)); sx, sz = wl.W / nx, (wl.H - lo) / nz
        def val(x, z):
            if any(h[0] - .5 < x < h[2] + .5 and h[1] - .5 < z < h[3] + .5 for h in wl.holes): return -1
            q = V((x * .16, z * .2, seed)); return mnoise.noise(q) + .5 * mnoise.noise(q * 2.7) + .28 * mnoise.noise(q * 7) + (cover - .5) * 1.5 + (z / wl.H - .45) * .5
        g = [[val(i * sx, lo + j * sz) for j in range(nz + 1)] for i in range(nx + 1)]
        for j in range(nz):
            run = None
            for i in range(nx + 1):
                full = i < nx and min(g[i][j], g[i + 1][j], g[i][j + 1], g[i + 1][j + 1]) > 0
                if full and run is None: run = i
                if not full and run is not None: wl.quad(m, run * sx, lo + j * sz, i * sx, lo + (j + 1) * sz, d); run = None
                if i == nx or full: continue
                P = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; out = []
                for (a, b), (c, e) in zip(P, P[1:] + P[:1]):
                    v0, v1 = g[a][b], g[c][e]
                    if v0 > 0: out.append((a * sx, lo + b * sz, 0))
                    if (v0 > 0) != (v1 > 0): t = v0 / (v0 - v1); out.append(((a + (c - a) * t) * sx, lo + (b + (e - b) * t) * sz, 1))
                if len(out) < 3: continue
                m.face([wl.at(x, z, d) for x, z, _ in out], [(0, 0)] * len(out))
                for A_, B_ in zip(out, out[1:] + out[:1]):
                    if A_[2] and B_[2]: m.face([wl.at(A_[0], A_[1], d), wl.at(A_[0], A_[1], -.02), wl.at(B_[0], B_[1], -.02), wl.at(B_[0], B_[1], d)], Q)
    def lining(o, u, n, W_, z0, z1, cover, seed, holes=()):
        w_ = Wall(k, V((*o, z0)), u, n, W_, z1 - z0, "Brick"); w_.holes = [(h[0], h[2] - z0, h[1], h[3] - z0, "cut", 0) for h in holes]; w_.done(); solids(w_, .8)
        if cover: peel(w_, cover, seed)
        return w_
    def pier(x, y, w, d, z0, z1, solid=True):
        """Столб из отдельных кирпичей."""
        box(k("Brick"), (x, y, (z0 + z1) / 2), (w - .14, d - .14, z1 - z0)); m = k("Limestone"); h = .62; n = round((z1 - z0) / h); h = (z1 - z0) / n
        for i in range(n):
            z = z0 + h * (i + .5)
            for ax, half, W_ in ((0, d / 2, w), (1, w / 2, d)):
                for s_ in (-1, 1):
                    cuts = [-W_ / 2, *([0] if i % 2 else [-W_ * .24, W_ * .27]), W_ / 2]
                    for a, b in zip(cuts, cuts[1:]):
                        if rng.random() < .012: continue
                        c = (a + b) / 2; j = rng.uniform(-.045, .05); p = (x + c, y + s_ * (half - .1 + j), z) if ax == 0 else (x + s_ * (half - .1 + j), y + c, z)
                        box(m, p, ((b - a - .07, .3, h - .07) if ax == 0 else (.3, b - a - .07, h - .07)), (0, 0, rng.uniform(-.012, .012)), .012)
        if solid: sol((x, y, (z0 + z1) / 2), (w, d, z1 - z0))
    def ibeam(a, b, h=.95, w=.75, bolts=True, mat="CorrodedMetal"):
        """Двутавр вдоль X, Y или Z."""
        a, b = V(a), V(b); m = k(mat); c = (a + b) / 2; ln = (b - a).length; ax = max(range(3), key=lambda i: abs((b - a)[i]))
        S = lambda l_, w_, h_: ((l_, w_, h_), (w_, l_, h_), (w_, h_, l_))[ax]; up = (V((0, 0, 1)), V((0, 0, 1)), V((0, 1, 0)))[ax]; sd = (V((0, 1, 0)), V((1, 0, 0)), V((1, 0, 0)))[ax]
        for s_ in (-1, 1): box(m, c + up * s_ * (h / 2 - .06), S(ln, w, .12))
        box(m, c, S(ln, .13, h - .2))
        if bolts:
            e = (b - a) / ln
            for q in [.5 + i * 2.6 for i in range(int((ln - .5) / 2.6) + 1)]:
                for s_ in (-1, 1): box(m, a + e * q + sd * s_ * w * .3 - up * (h / 2 + .03), S(.17, .17, .1) if ax < 2 else (.17, .1, .17))
    def bottle(m, x, y, z, h=.95, r=.17): lathe(m, (x, y, z), (x, y, z + h), ((0, r * .9), (.04, r), (.58, r), (.74, r * .42), (.96, r * .36), (1, r * .44)), 9)
    def jar(x, y, z, h=.6, r=.24, fill_="Fabric"): lathe(k("Glass"), (x, y, z), (x, y, z + h), ((0, r), (.8, r), (.88, r * .8), (1, r * .8)), 10); lathe(k(fill_), (x, y, z + .03), (x, y, z + h * .66), ((0, r * .9), (1, r * .9)), 9); cyl(k("Metal"), (x, y, z + h), (x, y, z + h + .07), r * .86, 10)
    def tin(m, x, y, z, h=.42, r=.2): lathe(m, (x, y, z), (x, y, z + h), ((0, r), (.05, r * 1.05), (.1, r), (.9, r), (.95, r * 1.05), (1, r)), 10)

    # ------------------------------------------------------------ коробка: стены, плиты, ступени
    k = K("BarShell"); b, c_, r_ = k("Brick"), k("Concrete"), k("CorrodedMetal")
    west = lining((-IX, -IY), (0, 1, 0), (1, 0, 0), 2 * IY, L, TOP, .56, 3)
    north = lining((-IX, IY), (1, 0, 0), (0, -1, 0), 2 * IX, L, TOP, .5, 11)
    east = lining((IX, IY), (0, -1, 0), (-1, 0, 0), 2 * IY, L, TOP, .54, 23)
    south = lining((IX, -IY), (-1, 0, 0), (0, 1, 0), 2 * IX, L, TOP, 0, 0, ((IX - 2.7, IX + 2.7, 0, 7.01),))
    f, r = slab((-IX, YS), (IX, YS), L, TOP, .8, ((.5, 5.9, LAND, 3.6), (IX + 14.2, IX + 18.8, L + .01, 2.6)))   # между коридором и залом
    peel(r, .47, 31); q = Wall(k, (-4, YS - .4, 0), (1, 0, 0), (0, -1, 0), 8, TOP, "Brick"); peel(q, .34, 47, .08)
    f, r = slab((4.4, -IY), (4.4, YS), 0, TOP, .8, ((.75, 5.15, .5, 6.3),))      # окно охраны, лицо на восток
    slab((12.4, YS), (12.4, -IY), L, TOP, .7)                                  # будка и кладовая
    f, r = slab((1, 12.2), (IX, 12.2), L, TOP, .6, ((8.2, 11.9, L + .01, 2.5),)); peel(f, .55, 61)          # кухня и задняя комната
    slab((1, IY), (1, 12.2), L, TOP, .6)
    slab((-12.2, YS), (-12.2, -IY), 3.9, TOP, .8, (), "Brick")                 # перемычка над лестницей
    door = slab((-6.3, -17), (6.3, -17), -1.2, 8.1, 1.2, ((3.5, 9.1, 0, 7.2),))   # вход: проём старых ворот заложен
    box(c_, (0, -.2, L - 1.05), (2 * IX + .6, 2 * IY + 1, 1.7)); sol((0, 3, L - 1), (2 * IX, 2 * IY - 5.8, 2)); sol((17.5, -12.7, L - 1), (10.6, 6.4, 2))
    box(c_, (4, -13.1, -.6), (16.6, 6.8, 1.2)); sol((4, -13.1, -.6), (16.6, 6.8, 1.2)); box(c_, (0, -17.4, -.5), (12.4, 2.4, 1.03)); sol((0, -17.4, -.5), (12.4, 2.4, 1))
    for i in range(7): x = -4.8 - i * 1.06; z = -.5 * (i + 1); box(c_, (x, -12.75, z - .45), (1.1, 6, .9), (0, 0, 0), .02); box(r_, (x + .5, -12.75, z + .02), (.1, 5.9, .07)); sol((x, -12.75, z - .5), (1.06, 6, 1))
    box(c_, (-17.3, -12.75, LAND - .5), (11, 6.2, 1)); sol((-17.3, -12.75, LAND - .5), (11, 6.2, 1))
    box(k("Plaster"), (0, 0, TOP + .45), (2 * IX + .4, 2 * IY + .4, .9)); sol((0, 0, TOP + .5), (2 * IX, 2 * IY, 1))
    for i in range(6): box(k("Wood"), (-17.5, -15.2 + i * 1.02, 3.85 + rng.uniform(-.03, .03)), (10.4, .97, .16), (rng.uniform(-.02, .02), 0, 0))     # дощатый потолок над площадкой
    sol((-17.5, -12.7, 4.1), (10.6, 6.2, .3))
    for i in range(24): x = -11.4 + i * 1.0; box(k("Wood"), (x, -12.75, 6.88 + rng.uniform(-.03, .02)), (.94, 5.9, .14), (0, rng.uniform(-.02, .02), 0)) if x < 4 or x > 4.9 else None
    for y in (YS - .75, -IY + .35): ibeam((-IX, y, 3.45), (-11.7, y, 3.45), .6, .6); ibeam((-11.8, y, 6.45), (3.9, y, 6.45), .6, .6)
    ibeam((-11.7, -15.6, 3.5), (-11.7, -10.2, 3.5), .8, .7)
    for y in (-IY + .2, YS - .6): pier(-12.2, y, 1.3, .9, LAND - .4, 3.9)
    pier(-16.7, YS, 1.3, 1.3, L, 3.6); box(c_, (-19.8, YS, 3.95), (6.6, 1.25, .8))
    for y in (-15.2, -10.4): box(c_, (4.4, y, .3), (1, .5, .5))
    for i in range(36): x = rng.uniform(-IX + .5, 3); z = LAND if x < -12 else 0 if x > -3.6 else None; z is not None and box(rng.choice((b, c_)), (x, rng.choice((-15.3, -10.6)) + rng.uniform(-.3, .3), z + .06), (rng.uniform(.15, .6), rng.uniform(.12, .4), rng.uniform(.06, .22)), (0, 0, rng.uniform(0, 3)))
    k.done()

    # ------------------------------------------------------------ кирпичные столбы и стальной каркас
    k = K("BarPiers"); PX, PY, P3 = -6.5, -2.4, 8.6
    for x, y, w, d in ((PX, PY, 2.3, 2.3), (P3, PY, 2.3, 2.3), (PX, 10.3, 2.3, 2.3), (1, 11.6, 2, 2)): pier(x, y, w, d, L, TOP - .9)
    k.done()
    k = K("BarPilasters")
    for x, y, w, d in ((-IX + .35, PY, .9, 2.2), (-IX + .35, 10.3, .9, 2.2), (IX - .35, PY, .9, 2.2), (PX, YS + .75, 2.2, .8), (P3, YS + .75, 2.2, .8), (PX, IY - .3, 2.2, .8)): pier(x, y, w, d, L, TOP - .9)
    k.done()
    k = K("BarSteel"); r_ = k("CorrodedMetal")
    for y in (PY, 10.3): ibeam((-IX, y, TOP - .62), (IX if y < 0 else 1.5, y, TOP - .62), 1.15, .95)
    for x in (PX, P3): ibeam((x, YS + .4, TOP - .62), (x, IY if x < 0 else 11.9, TOP - .62), 1.05, .85)
    for i in range(1, 4): ibeam((-IX, PY + i * 3.17, TOP - .3), (PX, PY + i * 3.17, TOP - .3), .55, .45, False)
    for x, y, dx, dy in ((PX - 1.35, PY, -1, 0), (PX, PY + 1.35, 0, 1), (P3 - 1.35, PY, -1, 0), (P3, PY + 1.35, 0, 1), (PX - 1.35, 10.3, -1, 0), (PX, 10.3 - 1.35, 0, -1), (-IX + 1, PY, 1, 0), (IX - 1, PY, -1, 0), (P3 + 1.35, PY, 1, 0), (PX + 1.35, PY, 1, 0)):   # швеллеры с раскосами
        w, d = (.16, .9) if dx else (.9, .16); box(r_, (x, y, (L + TOP - 1.2) / 2), (w, d, TOP - 1.2 - L)); [box(r_, (x + (dx * .16 if dx else s_ * .4), y + (dy * .16 if dy else s_ * .4), (L + TOP - 1.2) / 2), ((.36, .12) if dx else (.12, .36)) + (TOP - 1.2 - L,)) for s_ in (-1, 1)]
        for i in range(9): z = L + .8 + i * 1.18; [box(r_, (x + (dx * .1 if dx else s_ * .24), y + (dy * .1 if dy else s_ * .24), z), (.16, .16, .16)) for s_ in (-1, 1)]
        a = V((x + dx * .1, y + dy * .1, TOP - 4)); bar(r_, a, a + V((dx * 2.5, dy * 2.5, 2.8)), .42); box(r_, (x, y, L + .1), (1 if dx else 1.3, 1.3 if dx else 1, .2))
    for y in (-8.6, -8.1): cyl(r_, (-15.5, y, 5.6), (IX, y, 5.6), .16 if y < -8.4 else .24, 8)      # трубы под потолком
    for x in (-12, -3, 4, 13, 20): box(r_, (x, -8.35, 5.95), (.14, 1.1, .5)); lathe(r_, (x + 1, -8.1, 5.6), (x + 1.3, -8.1, 5.6), ((0, .34), (1, .34)), 10)
    cyl(r_, (20.6, -8.1, 5.6), (20.6, -8.1, L), .2, 8); lathe(r_, (20.6, -8.4, -1), (20.6, -7.7, -1), ((0, .1), (.8, .1), (.8, .5), (1, .5)), 10)
    for y0, y1 in ((-1, 3.2), (5.2, 9)):   # батареи у западной стены
        for i in range(8): y = y0 + (y1 - y0) * (i + .5) / 8; box(r_, (-IX + .62, y, L + 1.35), (.42, .36, 1.9), (0, 0, 0), .02)
        for z in (.55, 2.15): cyl(r_, (-IX + .62, y0 - .3, L + z), (-IX + .62, y1 + .3, L + z), .11, 7)
    k.done()

    # ------------------------------------------------------------ пол: доски в рамах между столбами
    k = K("BarFloor"); m = k("Wood"); GX, GY = [-IX, PX, P3, IX], [YS + .4, PY, 4.2, 10.3, IY]
    box(k("Slate"), (0, 3, L - .17), (2 * IX, 25, .1))
    for i, (x0, x1) in enumerate(zip(GX, GX[1:])):
        for j, (y0, y1) in enumerate(zip(GY, GY[1:])):
            a0, a1, b0, b1 = x0 + .65, x1 - .65, y0 + .65, y1 - .65; along = (i + j) % 2; lo_, hi_ = (b0, b1) if along else (a0, a1); n = round((hi_ - lo_) / 1.12); w = (hi_ - lo_) / n
            for q in range(n):
                p = lo_ + w * (q + .5); s0, s1 = (a0, a1) if along else (b0, b1); cut = s0 + (s1 - s0) * rng.uniform(.25, .75) if s1 - s0 > 7 else s1
                for e0, e1 in ((s0, cut), (cut, s1)):
                    if e1 - e0 < .3: continue
                    z = L - .06 + rng.uniform(-.02, .02); c = ((e0 + e1) / 2, p) if along else (p, (e0 + e1) / 2); box(m, (*c, z), ((e1 - e0 - .05, w - .06, .16) if along else (w - .06, e1 - e0 - .05, .16)), (rng.uniform(-.006, .006), rng.uniform(-.002, .002), 0))
    for y in GY:
        for x0, x1 in zip(GX, GX[1:]): [box(m, ((x0 + x1) / 2, y + s_ * .33, L - .02), (x1 - x0 - .04, .6, .16)) for s_ in (-1, 1)]
    for x in GX: [box(m, (x + s_ * .33, (y0 + y1) / 2, L - .035), (.6, y1 - y0 - 1.36, .16)) for y0, y1 in zip(GY, GY[1:]) for s_ in (-1, 1)]
    for i in range(10): box(m, (17.5, -15.1 + i * .56, L - .03), (10, .52, .1))
    # помост у входа, ступень и перила
    for i in range(8): box(m, (-19 + rng.uniform(-.02, .02), YS + .7 + i * .62, LAND - .08), (7.4, .57, .16))
    box(m, (-15.5, -7.1, LAND - .55), (.2, 5, .9)); box(m, (-19, -4.7, LAND - .55), (7.3, .2, .9)); sol((-19, -7.05, LAND - .5), (7.4, 4.9, 1)); [box(m, (-14.75, -8.6 + i * 1, LAND - .57), (1.2, .94, .16)) for i in range(4)]; box(m, (-14.2, -7.1, L + .2), (.12, 4, .5)); sol((-14.75, -7.1, LAND - .75), (1.2, 4, .5))
    k.done()
    k = K("BarRail"); m = k("Wood")
    for x in (-22.2, -18.9, -15.65): box(m, (x, -4.75, LAND + 1.55), (.62, .62, 3.2), (0, 0, 0), .03)
    box(m, (-18.95, -4.75, LAND + 3.25), (7.5, .95, .42), (0, 0, 0), .03); box(m, (-18.95, -4.75, LAND + 1.6), (6.8, .24, .5), (0, 0, 0), .02); sol((-18.95, -4.75, LAND + 1.7), (7.4, .6, 3.5))
    k.done()

    # ------------------------------------------------------------ стойка: рамы, щиты, столешница, верхняя обвязка
    k = K("BarCounter"); m, g = k("Wood"), k("WoodPlanks"); Y0, Y1, HB = 3.4, 5.6, 3.7; ZT = L + HB
    def panel(x0, x1, y, face, ax="x"):
        """Секция: рама и утопленный щит из вертикальных досок."""
        P = (lambda t, d, z: (t, y + face * d, z)) if ax == "x" else (lambda t, d, z: (y + face * d, t, z)); S = (lambda a, b_, h: (a, b_, h)) if ax == "x" else (lambda a, b_, h: (b_, a, h)); w = x1 - x0; cx = (x0 + x1) / 2
        for x in (x0 + .3, x1 - .3): box(m, P(x, .02, L + HB / 2), S(.6, .34, HB))
        for z, h in ((.4, .8), (HB - .62, .5)): box(m, P(cx, 0, L + z), S(w - 1.1, .28, h))
        box(m, P(cx, .08, L + HB - .2), S(w, .5, .3)); n = round((w - 1.2) / .52)
        for i in range(n): box(g, P(x0 + .6 + (w - 1.2) * (i + .5) / n, -.12 + rng.uniform(-.02, .02), L + 1.83), S((w - 1.2) / n - .035, .14, 2.15), (0, 0, 0), .008)
    X = [1, 6.4, 11.8, 17.2, IX]
    for a, b_ in zip(X, X[1:]): panel(a, b_, Y0 + .3, -1)
    panel(Y0 + .5, 9, 1.3, -1, "y")
    k.done()
    k = K("BarTop"); m = k("WoodPlanks")
    for i in range(3):
        for a, b_ in ((.5, 8.4), (8.4, 15.6), (15.6, IX)): box(m, ((a + b_) / 2, Y0 + .15 + i * .83, ZT + .12 + rng.uniform(-.015, .015)), (b_ - a - .04, .79, .3), (0, 0, 0), .012)
    for i in range(3): box(m, (.95 + i * .83, 7.45, ZT + .12 + rng.uniform(-.015, .015)), (.79, 3.4, .3), (0, 0, 0), .012)
    sol(((1 + IX) / 2, Y0 + 1, L + HB / 2 + .1), (IX - .8, 2.4, HB + .3)); sol((1.8, 7.3, L + HB / 2 + .1), (2.3, 3.8, HB + .3))
    box(m, (12, Y1 - .1, L + 1.6), (21, .8, .14)); box(m, (1.4, 10.2, L + 1.7), (.18, 1.7, 3), (0, 0, 0), .02); sol((1.4, 10.1, L + 2), (.5, 2.2, 4))    # полка внутри, калитка
    k.done()
    k = K("BarFrame"); m = k("Wood"); ZF = 3.9
    for x in (1.5, 8.4, 15.6, IX - .35): box(m, (x, Y0 + .75, (ZT + ZF) / 2), (.56, .56, ZF - ZT)); box(m, (x, Y0 + .75, ZT + .5), (.74, .74, .5))
    box(m, (1.5, 9, (ZT + ZF) / 2), (.5, .5, ZF - ZT)); box(m, (12.1, Y0 + .75, 2.45), (IX - 1.4, .34, .42)); box(m, (12.1, Y0 + .75, ZT + .42), (IX - 1.4, .4, .26)); box(m, (12, Y0 + .72, ZF + .32), (IX - .7, .62, .8), (0, 0, 0), .02); box(m, (1.5, 6.7, ZF + .3), (.6, 5.6, .74)); box(m, (1.5, 6.6, 2.45), (.3, 5, .4))
    for x in (4.9, 12, 19.2): bar(k("CorrodedMetal"), (x, Y0 + .7, ZF + .6), (x, Y0 + .7, TOP), .09); bar(k("CorrodedMetal"), (x + .3, Y0 + .7, ZF + .6), (x + .3, Y0 + .7, TOP), .09)
    for x, s_ in ((1.8, 1), (8.1, -1), (8.7, 1), (15.3, -1)): bar(m, (x, Y0 + .75, 1.6), (x + s_ * 1, Y0 + .75, 2.4), .24)
    k.done()
    k = K("BarShutters"); m = k("Wood")
    for x, s_, a in ((1.85, 1, 1.15), (8.05, -1, .5), (8.75, 1, .75), (15.25, -1, 1.2), (15.95, 1, .55), (IX - .7, -1, .95)):   # створки жалюзи
        for leaf in range(2):
            w, z0, z1 = 1.5, ZT + .6, 2.2; ang = (a if leaf == 0 else a - 2.1) * s_ + (0 if s_ > 0 else math.pi); o = V((x, Y0 + .95, 0)) if leaf == 0 else o + V((math.cos(ang0), math.sin(ang0), 0)) * (w + .05)
            if leaf == 0: ang0 = ang
            e = V((math.cos(ang), math.sin(ang), 0)); p = lambda t, z: o + e * t + V((0, 0, z))
            for t in (.09, w - .09): box(m, p(t, (z0 + z1) / 2), (.18, .14, z1 - z0), (0, 0, ang))
            for z in (z0 + .1, (z0 + z1) / 2, z1 - .1): box(m, p(w / 2, z), (w - .3, .13, .2), (0, 0, ang))
            for i in range(13):
                z = z0 + .3 + (z1 - z0 - .6) * i / 12
                if abs(z - (z0 + z1) / 2) > .14 and rng.random() > .03: box(m, p(w / 2, z), (w - .3, .2, .035), (.7, 0, ang))
            if leaf == 0 and rng.random() < .35: break
    k.done()

    # ------------------------------------------------------------ кухня за стойкой
    k = K("BarKitchen"); m, e_, t_, r_ = k("Wood"), k("Metal"), k("Slate"), k("CorrodedMetal"); BY = 11.9
    def cabinet(x0, x1, z0, z1, d, n):
        w = (x1 - x0) / n; box(m, ((x0 + x1) / 2, BY - d / 2, (z0 + z1) / 2), (x1 - x0, d, z1 - z0))
        for i in range(n): cx = x0 + w * (i + .5); y = BY - d - .05; box(m, (cx, y, (z0 + z1) / 2), (w - .08, .12, z1 - z0 - .1)); [box(m, (cx + s_ * (w / 2 - .2), y - .06, (z0 + z1) / 2), (.2, .06, z1 - z0 - .3)) for s_ in (-1, 1)]; box(e_, (cx + w * .3 * (1 if i % 2 else -1), y - .12, z0 + .5 if z0 > L + 1 else z1 - .4), (.08, .1, .4))
    cabinet(16.6, 20, L + .3, L + 2.9, 2, 3); box(t_, (18.3, BY - 1.05, L + 3), (3.6, 2.25, .18)); sol((18.3, BY - 1, L + 1.5), (3.5, 2.2, 3))
    cabinet(13.2, 20, .9, 3.9, 1.1, 4)
    for z in (-.1,): box(m, (16.6, BY - .5, z), (6.8, 1, .12)); [box(m, (x, BY - .5, z - .3), (.12, .9, .5)) for x in (13.4, 16.6, 19.8)]
    x, y = 14.9, BY - 1.15   # плита
    box(e_, (x, y, L + 1.5), (2.7, 2.1, 2.9)); box(e_, (x, BY - .15, L + 3.5), (2.7, .14, 1.1)); box(t_, (x, y - 1.07, L + 1.35), (1.9, .06, 1)); bar(e_, (x - .9, y - 1.2, L + 2.05), (x + .9, y - 1.2, L + 2.05), .1); [lathe(t_, (x - .9 + .6 * i, y - 1.05, L + 2.6), (x - .9 + .6 * i, y - 1.2, L + 2.6), ((0, .15), (1, .12)), 8) for i in range(4)]
    for a in (-.62, .62):
        for q in (-.5, .5): lathe(t_, (x + a, y + q, L + 2.95), (x + a, y + q, L + 3.03), ((0, .42), (1, .36)), 12)
    lathe(e_, (x - .62, y - .5, L + 3.05), (x - .62, y - .5, L + 3.95), ((0, .5), (.06, .55), (.9, .55), (.95, .6), (1, .56), (1.12, .1), (1.2, .1)), 14); lathe(r_, (x + .62, y + .4, L + 3.05), (x + .62, y + .4, L + 3.75), ((0, .45), (.5, .5), (.9, .28), (1, .3)), 12); sol((x, y, L + 1.6), (2.8, 2.2, 3.4))
    x, y = 21.3, BY - 1.3    # холодильник
    box(e_, (x, y, L + 2.75), (2.4, 2.2, 5.1), (0, 0, 0), .01); box(e_, (x, y - 1.18, L + 3.55), (2.36, .22, 3.4)); box(e_, (x, y - 1.18, L + 1), (2.36, .2, 1.5)); lathe(t_, (x - .85, y - 1.4, L + 2.4), (x - .85, y - 1.4, L + 3.4), ((0, .07), (1, .07)), 8); box(t_, (x + .55, y - 1.31, L + 4.8), (.8, .04, .2)); box(t_, (x, y - .9, L + .12), (2.2, .4, .3)); sol((x, y, L + 2.7), (2.5, 2.5, 5.4)); box(r_, (x + .2, y, L + 5.6), (1.3, 1, .7))
    # стеллаж слева от прохода: доски и бутылки
    for z in (.2, 1.7, 3.1, 4.5, 5.9): box(m, (5.1, BY - .75, L + z), (6.4, 1.4, .14))
    for x in (2.05, 5.1, 8.15): box(m, (x, BY - .75, L + 3.1), (.16, 1.3, 6.2))
    sol((5.1, BY - .75, L + 3.1), (6.4, 1.5, 6.2))
    # мойка у восточной стены
    box(e_, (IX - .95, 8.6, L + 2.75), (1.8, 2.6, .5)); box(t_, (IX - .95, 8.6, L + 2.95), (1.3, 2, .14)); box(r_, (IX - .95, 8.6, L + 1.2), (.22, .22, 2.4)); bar(e_, (IX - .15, 8.6, L + 4), (IX - .9, 8.6, L + 4.1), .13); bar(e_, (IX - .9, 8.6, L + 4.1), (IX - .9, 8.6, L + 3.8), .12); sol((IX - .95, 8.6, L + 1.5), (1.8, 2.6, 3))
    # дверь на задний двор стоит полуоткрытой, коробка
    for a in (9.2, 12.9): box(m, (a + (.12 if a < 10 else -.12), 12.2, L + 3.75), (.3, .9, 7.5))
    box(m, (11.05, 12.2, 2.6), (4, .9, .34)); a = -.95; o = V((9.45, 12.5, L)); e = V((math.cos(1.1), math.sin(1.1), 0))
    box(m, o + e * 1.65 + V((0, 0, 3.65)), (3.3, .18, 7.1), (0, 0, 1.1)); [box(m, o + e * t + V((0, 0, 3.65)), (.4, .26, 7.1), (0, 0, 1.1)) for t in (.25, 1.65, 3.05)]; [box(m, o + e * 1.65 + V((0, 0, z)), (3.2, .25, .4), (0, 0, 1.1)) for z in (.4, 3.6, 6.9)]
    for z in (.3, 2, 3.7, 5.4): box(m, (17, 15, L + z), (9, 1.2, .14))
    for x in (12.6, 17, 21.4): box(m, (x, 15, L + 3), (.16, 1.2, 6))
    k.done()
    k = K("BarGoods"); g = k("Glass"); t_ = k("Metal")
    for z in (1.77, 3.17, 4.57, 5.97):
        x = 2.4
        while x < 8:
            q = rng.random(); y = BY - .75 + rng.uniform(-.3, .3)
            if abs(x - 5.1) < .25: x += .4; continue
            if q < .55: bottle(g, x, y, L + z, rng.uniform(.8, 1.05)); x += .42
            elif q < .8: tin(t_, x, y, L + z); [tin(t_, x, y, L + z + .43)] if rng.random() < .5 else None; x += .5
            else: jar(x, y, L + z); x += .56
    for i in range(12): x = 13.6 + i * .52; (jar(x, BY - .5, -.03, .55, .2, "Fabric") if i % 3 else tin(t_, x, BY - .5, -.03)) if abs(x - 16.6) > .2 else None
    for x, y in ((3.2, 4.2), (3.7, 4.7), (10.2, 4), (13.4, 4.4), (13.9, 4.1), (18.6, 4.5), (1.2, 8)): bottle(g, x, y, ZT + .29)
    for x, y in ((3.6, 3.7), (6.9, 4.2), (12.9, 3.8), (19.4, 3.9), (19.9, 4.5), (1.7, 7)): lathe(g, (x, y, ZT + .28), (x, y, ZT + .68), ((0, .13), (1, .17)), 9)
    for x, y in ((7.6, 3.8), (17.6, 4.2), (21.3, 4.4)): tin(t_, x, y, ZT + .28, .55, .17)
    for z in (.37, 2.07, 3.77, 5.47):
        for i in range(7): x = 13.2 + i * 1.25 + rng.uniform(-.2, .2); q = rng.random(); abs(x - 17) > .5 and (box(k("Cardboard"), (x, 15, L + z + .4), (.95, .9, .8), (0, 0, rng.uniform(-.1, .1))) if q < .55 else tin(t_, x, 15, L + z, .6, .3))
    k.done()

    # ------------------------------------------------------------ столы вдоль стен и посреди зала
    k = K("BarTables"); m = k("Wood")
    def table(x0, x1, y0, y1, wall_=None, h=3.45):
        """Высокий стол: доски вдоль, козлы или подкосы к стене."""
        lx, ly = x1 - x0, y1 - y0; long = lx > ly; n = 3; W_ = (ly if long else lx) / n
        for i in range(n): c = ((x0 + x1) / 2, y0 + W_ * (i + .5)) if long else (x0 + W_ * (i + .5), (y0 + y1) / 2); box(m, (*c, L + h), ((lx + rng.uniform(-.1, .1), W_ - .04, .22) if long else (W_ - .04, ly + rng.uniform(-.1, .1), .22)), (0, 0, 0), .012)
        sol(((x0 + x1) / 2, (y0 + y1) / 2, L + h - .1), (lx, ly, .5)); N = max(2, round(max(lx, ly) / 3.6)); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        for i in range(N):
            t = .5 + (max(lx, ly) - 1) * i / (N - 1); p = (lambda s_, z: V((x0 + t, cy + s_ * (ly / 2 - .3), L + z))) if long else (lambda s_, z: V((cx + s_ * (lx / 2 - .3), y0 + t, L + z)))
            for s_ in (-1, 1): bar(m, p(s_, 0), p(s_, h - .1), .3)
            bar(m, p(-1, h - .3), p(1, h - .3), .3)
            bar(m, p(wall_ or -1, h - 2.2), p(-(wall_ or -1), h - .3), .24); bar(m, p(-1, .7), p(1, .7), .22) if not wall_ else None
        sol((cx, cy, L + h / 2), (max(.5, lx - .8), max(.5, ly - .8), h))
    table(-IX + .1, -IX + 2.4, -1, 8.6, -1); table(-19, -8.4, YS + .5, YS + 2.6, -1) if False else table(-12.6, -7.9, YS + .5, YS + 2.5, -1); table(-15.4, -12.9, 1, 8.2); table(-4.9, 6.9, YS + .5, YS + 2.5, -1); table(IX - 2.4, IX - .1, PY + 1.4, 2.6, 1); table(12.6, 18.6, -5.6, -3.3)
    k.done()
    k = K("BarLitter"); g = k("Glass"); t_ = k("Metal"); pz = L + 3.57   # посуда на столах, окурки, газеты
    for x, y in ((-21.8, .4), (-21.2, 4.2), (-22, 7.6), (-14.6, 2.2), (-13.7, 6.6), (-2.2, -8.2), (3.9, -8.5), (-10, -8.3), (21.3, 1), (14, -4.2), (17.2, -4.8)): bottle(g, x, y, pz); tin(t_, x + .5, y + .3, pz)
    for x, y, a in ((-21.6, 2, .1), (-14.1, 4.4, 1.3), (1.2, -8.3, -.1), (15.6, -4.5, .3)): box(k("Fabric"), (x, y, pz + .02), (1.7, 1.2, .025), (0, 0, a)); box(k("Fabric"), (x + .4, y + .5, pz + .05), (1.1, 1.3, .02), (0, 0, a + .4))
    for x, y in ((-21.3, 6), (-13.8, 3), (5.4, -8.4), (13.3, -4.9)): lathe(t_, (x, y, pz), (x, y, pz + .12), ((0, .22), (1, .32), (.9, .27), (.3, .2)), 10)
    k.done()

    # ------------------------------------------------------------ сетка: отгороженный склад в глубине зала и дверь кладовой
    k = K("BarMesh"); r_ = k("CorrodedMetal"); m = k("Metal")
    def mesh(p0, p1, z0, z1, s=.55):
        """Рабица в раме."""
        p0, p1 = V((*p0, 0)), V((*p1, 0)); W_ = (p1 - p0).length; u = (p1 - p0) / W_; P = lambda x, z: p0 + u * x + V((0, 0, z)); H_ = z1 - z0; n = int((W_ + H_) / s) + 1
        for i in range(n):
            x = i * s
            a, b_ = (min(x, W_), z0 + max(0, x - W_)), (max(0, x - H_), z0 + min(x, H_)); bar(m, P(*a), P(*b_), .045)
            a, b_ = (max(0, W_ - x), z0 + max(0, x - W_)), (min(W_, W_ - x + H_), z0 + min(x, H_)); bar(m, P(*a), P(*b_), .045)
        for a, b_ in (((0, z0), (W_, z0)), ((0, z1), (W_, z1)), ((0, z0), (0, z1)), ((W_, z0), (W_, z1))): bar(r_, P(*a), P(*b_), .24)
        c = P(W_ / 2, (z0 + z1) / 2); sol(c, (W_, .3, H_), math.atan2(u.y, u.x))
    YM = 10.3; mesh((-IX + .9, YM), (-17.6, YM), L + .1, 4.2); mesh((-17.4, YM), (-13.6, YM), L + .1, 2.6); mesh((-13.4, YM), (PX - 1.3, YM), L + .1, 4.2); mesh((-17.4, YM), (-13.6, YM), 2.9, 4.2, .5); bar(r_, (-IX + .5, YM, 4.4), (PX - 1.2, YM, 4.4), .4)
    box(r_, (-14, YM - .15, L + 3.3), (.5, .2, .7)); mesh((14.4, YS + .5), (18.6, YS + .5), L + .1, 2.4)
    k.done()

    # ------------------------------------------------------------ будка охраны: рама, прутья, рифлёные листы со щелью
    k = K("BarBooth"); r_ = k("CorrodedMetal"); m = k("Metal"); WX = 3.95; A_, B_ = -IY + .75, -IY + 5.15
    for y in (A_, B_): box(r_, (WX + .1, y, 3.4), (.5, .5, 6.1)); [box(r_, (WX - .18, y, .8 + i * .9), (.12, .16, .16)) for i in range(7)]
    for z in (.5, 2.55, 4.7, 6.4): box(r_, (WX + .1, (A_ + B_) / 2, z), (.46, B_ - A_, .4)); [box(r_, (WX - .16, A_ + .5 + i * 1.1, z), (.1, .16, .16)) for i in range(4)]
    box(k("Wood"), (WX - .25, (A_ + B_) / 2, 2.85), (1, B_ - A_ + .1, .16))
    for i in range(9): y = A_ + .45 + i * .44; bar(r_, (WX, y, .6), (WX, y, 2.5), .11); bar(r_, (WX, y, 4.8), (WX, y, 6.3), .11); (i in (0, 1, 7, 8)) and bar(r_, (WX, y, 2.9), (WX, y, 4.6), .11)
    def corr(z0, z1):   # рифлёный лист, волна вдоль y
        n = round((z1 - z0) / .13); X_ = [(WX + .28 + (.07 if i % 2 else -.07), z0 + (z1 - z0) * i / n) for i in range(n + 1)]
        for (a, za), (b_, zb) in zip(X_, X_[1:]): f = [V((a, B_ - .2, za)), V((a, A_ + .2, za)), V((b_, A_ + .2, zb)), V((b_, B_ - .2, zb))]; m.face(f, Q); m.face(f[::-1], Q)
    corr(.7, 2.4); corr(4.85, 6.2); sol((4.2, (A_ + B_) / 2, 3.4), (.9, B_ - A_ + .4, 6.2))
    box(r_, (11.9, -12.7, 3.4), (.2, 3.4, 6.8)); [box(r_, (11.78, -12.7 + s_ * 1.4, 3.4), (.16, .3, 6.8)) for s_ in (-1, 1)]; box(m, (11.7, -11.6, 3.2), (.2, .2, .8))
    box(k("Wood"), (6.1, -12.8, 2.35), (1.9, 3.6, .2)); [box(k("Wood"), (6.1 + a, -12.8 + q, 1.2), (.24, .24, 2.3)) for a in (-.8, .8) for q in (-1.6, 1.6)]
    for z in (3.2, 4.6): box(k("Wood"), (8.6, YS - .85, z), (4, .8, .14))
    k.done()

    # ------------------------------------------------------------ вход: стальная дверь; решётка-паутина; доска объявлений; светильники
    k = K("BarDoor"); m, r_ = k("Metal"), k("CorrodedMetal")
    for x in (-2.75, 2.75): box(r_, (x, -17.55, 3.6), (.4, .5, 7.3))
    box(r_, (0, -17.55, 7.35), (5.9, .5, .45)); a = -math.pi / 2 + .75; o = V((2.6, -17.75, 0)); e = V((math.cos(a), math.sin(a), 0)); P = lambda t, z, d=0: o + e * t + V((e.y, -e.x, 0)) * d + V((0, 0, z))
    box(m, P(2.55, 3.6), (5.1, .22, 7), (0, 0, a))
    for t in (.15, 2.55, 4.95): box(r_, P(t, 3.6), (.32, .4, 7.05), (0, 0, a))
    for z in (.2, 2.6, 5, 7): box(r_, P(2.55, z), (5, .4, .3), (0, 0, a))
    for s_ in (-1, 1): bar(r_, P(4.5, 2.9, s_ * .35), P(4.5, 4.1, s_ * .35), .16); box(m, P(2.55, 5.9, s_ * .2), (1.6, .1, .5), (0, 0, a))
    for i in range(3): cyl(r_, V((2.7, -17.8, 1 + i * 2.5)), V((2.7, -17.8, 1.6 + i * 2.5)), .16, 8)
    sol(P(2.55, 3.6), (5.1, .4, 7.2), a); k.done()
    k = K("BarWeb"); r_ = k("CorrodedMetal"); C0 = V((0, 0, 0))   # начало в центре, лицом в -Y
    for i in range(8):
        a = i * math.pi / 4; u = V((math.cos(a), 0, math.sin(a))); v = V((math.cos(a + math.pi / 4), 0, math.sin(a + math.pi / 4))); bar(r_, C0, u * 1.05, .09)
        for q in (.38, .7, 1): bar(r_, u * q, v * q, .08 if q < 1 else .14)
    lathe(r_, (0, .05, 0), (0, -.12, 0), ((0, .16), (1, .1)), 8); box(k("Slate"), (0, .1, 0), (1.7, .03, 1.7), (0, .785, 0)); k.done()
    k = K("BarBoard"); m = k("Wood"); box(m, (0, .06, 0), (5.6, .14, 3.7)); [box(m, (x, -.04, 0), (.22, .24, 3.9)) for x in (-2.8, 2.8)]; [box(m, (0, -.04, z), (5.8, .24, .22)) for z in (-1.85, 1.85)]; k.done()
    k = K("BarTube"); m = k("Metal"); box(m, (0, 0, -.35), (4.4, .9, .22)); [box(m, (x, 0, -.5), (.16, .8, .3)) for x in (-2.1, 2.1)]; [bar(m, (x, 0, 0), (x, 0, -.3), .1) for x in (-1.6, 1.6)]; [lathe(k("Plaster"), (-2, y, -.58), (2, y, -.58), ((0, .09), (1, .09)), 8) for y in (-.2, .2)]; k.done()
    k = K("BarBulb"); bar(k("Rubber"), (0, 0, 0), (0, 0, -1.6), .06); lathe(k("CorrodedMetal"), (0, 0, -1.5), (0, 0, -2.05), ((0, .1), (.35, .16), (1, .95)), 14, False); lathe(k("Metal"), (0, 0, -2.05), (0, 0, -1.55), ((0, .92), (.65, .15), (1, .1)), 14, False); k.done()

if PART == "stele":   # въезд в Припять: знак по фотографии настоящего, пост, шлагбаум, колючая проволока. Перед в -Y
    rng = random.Random(1970); V = Vector
    k = K("PripSign"); c_, w, red, r_ = k("Concrete"), k("Plaster"), k("Plastic"), k("CorrodedMetal"); lt = k("Limestone"); ZB = 10.6; Y = 1.5
    def prism(m, pts, y0, y1):
        """Плита по контуру (x, z), против часовой стрелки, если смотреть спереди."""
        n = len(pts); m.face([V((x, y0, z)) for x, z in pts], [(0, 0)] * n); m.face([V((x, y1, z)) for x, z in pts][::-1], [(0, 0)] * n)
        for (ax, az), (bx, bz) in zip(pts, pts[1:] + pts[:1]): m.face([V((bx, y0, bz)), V((ax, y0, az)), V((ax, y1, az)), V((bx, y1, bz))], Q)
    prism(w, [(-23, ZB - 1.5), (-10, ZB - 2.75), (5, ZB - 4.25), (22.6, ZB - 5.9), (23, ZB - 5.5), (23, ZB)][0:1] + [(5, ZB - 4.25), (23, ZB - 5.95), (23, ZB), (-23, ZB)], -Y, Y)
    prism(w, [(7.6, 0), (16.6, 0), (16.9, ZB - 1.6), (7.3, ZB - 1.6)], -Y - .55, Y + .55); prism(c_, [(6.4, -.6), (17.8, -.6), (17.8, .45), (6.4, .45)], -Y - 1.6, Y + 1.6)
    box(red, (-1.95, 0, ZB + .12), (40, 2.1, .3))
    def glyph(x, R_, D_=()):
        """Буква из блоков: (x0, z0, x1, z1) в клетке 4.6 x 5.4."""
        for n_, (a, b, c, d) in enumerate(R_): e = .012 * n_; box(lt, (x + (a + c) / 2, 0, ZB + .27 + (b + d) / 2), (c - a, 2.3 + e, d - b), (0, 0, 0), .025)
        for P in D_: prism(lt, [(x + a, ZB + .27 + b) for a, b in P], -1.1, 1.1)
    # тонкие штрихи и широкие просветы: слово должно читаться с дороги
    P_ = [(0, 0, 1.25, 5.4), (3.35, 0, 4.6, 5.4), (1.2, 4.2, 3.4, 5.4)]
    A = [P_, [(0, 0, 1.25, 5.4), (1.2, 4.3, 4.6, 5.4), (3.35, 2, 4.6, 4.35), (1.2, 2, 3.4, 3.05)], [(0, 0, 1.25, 5.4), (3.35, 0, 4.6, 5.4)], P_,
         [(3.35, 0, 4.6, 5.4), (0, 4.3, 3.4, 5.4), (0, 2, 1.25, 4.35), (1.2, 2, 3.4, 3.05)], [(0, 4.2, 4.6, 5.4), (1.68, 0, 2.92, 4.25)], [(0, 0, 1.25, 5.4), (1.2, 0, 4.6, 1.1), (3.35, 1.05, 4.6, 3.3), (1.2, 2.25, 3.4, 3.3)]]
    X0 = -21.5
    for i, R_ in enumerate(A): glyph(X0 + i * 5.75, R_, ([[(1.2, .2), (3.4, 3.6), (3.4, 5.2), (1.2, 1.8)]] if i == 2 else [[(0, 0), (1.45, 0), (3.4, 2.05), (1.95, 2.05)]] if i == 4 else ()))
    # 1970: стальные цифры, девятка и ноль — кольца с точкой, как ядро с орбитой
    m = k("Metal"); yf = -Y - .85
    def ring(x, z, r, t=.5, a0=0, a1=math.tau):
        n = 26; q = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
        for a, b in zip(q, q[1:]): L_ = 2 * r * math.sin((b - a) / 2) + .07; c = (a + b) / 2; box(m, (x + r * math.cos(c), yf, z + r * math.sin(c)), (t, .5, L_), (0, -c, 0))
    box(m, (8.55, yf, 5.6), (.6, .5, 3.6)); box(m, (8.15, yf, 7), (.6, .5, .5), (0, .7, 0))
    ring(10.6, 6.3, 1.15); lathe(m, (10.6, yf - .25, 6.3), (10.6, yf + .25, 6.3), ((0, .36), (1, .36)), 12); ring(10.0, 6, 1.75, .5, -1.5, .1)
    box(m, (13.05, yf, 7.25), (1.9, .5, .5)); bar(m, (13.7, yf, 7.2), (12.7, yf, 3.9), .52); ring(15.35, 5.55, 1.35); lathe(m, (15.35, yf - .25, 5.55), (15.35, yf + .25, 5.55), ((0, .4), (1, .4)), 12)
    for x in (9, 11, 13, 15): bar(r_, (x, yf + .2, 5.6), (x, -Y - .5, 5.6), .12)
    # старость: сколы, трещины, арматура, потёки
    s_ = k("Slate"); sl = lambda x: ZB - 1.5 - (x + 23) / 28 * 2.75 if x < 5 else ZB - 4.25 - (x - 5) / 18 * 1.7
    for i in range(16):
        x = rng.uniform(-20, 21); z = rng.uniform(sl(x) + .3, ZB - .4)
        if 6.6 < x < 17.4: continue
        for q in range(rng.randint(3, 6)): a = rng.uniform(-1.2, 1.2) + (1.57 if i % 3 == 0 else 0); L_ = rng.uniform(.3, .8); d = V((math.cos(a), 0, math.sin(a))) * L_; o = V((x, -Y - .004, z)); (sl(x + d.x) < z + d.z < ZB) and box(s_, o + d / 2, (L_, .016, .035), (0, -a, 0)); x += d.x; z += d.z
    for x in (-22.2, -15, -4, 3, 21): box(c_, (x, -Y + .03, sl(x) + .16), (rng.uniform(.6, 1.6), .12, rng.uniform(.25, .5)), (0, .15, 0), .08); [bar(r_, (x + q, -Y + .1, sl(x) - .22), (x + q + .3, -Y + .1, sl(x) + .1), .06) for q in (-.2, .15)]
    for i in range(26): box(c_, (rng.uniform(-20, 21), rng.uniform(-4, 3), .1), (rng.uniform(.2, .7), rng.uniform(.2, .5), rng.uniform(.12, .3)), (rng.uniform(-.4, .4), 0, rng.uniform(0, 3)))
    # ограда: столбики с цепями, дорожка, венки
    H_ = [(-26 + i * 5.2, -10) for i in range(11)]; E_ = H_ + [(26, -4.8), (26, .4), (26, 5.6), (26, 9)] + [(20.8 - i * 5.2, 9) for i in range(10)] + [(-26, 5.6), (-26, .4), (-26, -4.8)]
    for i, (x, y) in enumerate(E_):
        lathe(r_, (x, y, -.8), (x + rng.uniform(-.12, .12), y, 2.7), ((0, .2), (.92, .2), (.92, .28), (.97, .28), (1, .08)), 8); x1, y1 = E_[(i + 1) % len(E_)]
        if i == 6 or rng.random() < .07: continue   # проход к знаку и порванные звенья
        n = 9; pt = lambda t: V((x + (x1 - x) * t, y + (y1 - y) * t, 2.3 - 1.25 * 4 * t * (1 - t)))
        for j in range(n): bar(r_, pt(j / n), pt((j + 1) / n), .13 if j % 2 else .17)
    for i in range(6): box(c_, (7.8 + rng.uniform(-.15, .15), -12.4 + i * 1.75, .04), (3.4, 1.6, .22), (rng.uniform(-.03, .03), 0, rng.uniform(-.05, .05)), .02)
    for x, y, r in ((9.6, -3.9, .8), (14.3, -3.7, .7), (12, -4.6, .55)):
        n = 14
        for i in range(n): a = i / n * math.tau; q = V((x + math.cos(a) * r, y + .25 * math.sin(a), .55 + r + math.sin(a) * r)); box(k("Fabric"), q, (.34, .3, .34), [rng.uniform(0, 3) for _ in range(3)]); i % 3 == 0 and box(red, q + V((0, -.2, 0)), (.24, .16, .24), (0, rng.uniform(0, 1.5), 0))
    sol((-9, 0, 9.6), (28, 3, 2.4)); sol((9, 0, 8.2), (28, 3, 5.2)); sol((12, 0, 4.4), (9.6, 4.2, 9)); sol((-1.95, 0, 13.6), (40, 2.3, 5.6)); k.done()

    k = K("PripKpp"); W, D, H, P = 11, 9, 9, .4; w_ = f, bk, l, r = walls(k, W, D, H, P, "Brick")   # будка поста
    f.hole(3, 3.6, 3.4, 7.2, "open", .7); f.hole(7.8, 5.6, 4.2, 3.4, "window", .4); l.hole(4.5, 5.6, 4, 3.4, "window", .4); r.hole(4.5, 5.6, 4, 3.4, "cut", .4); bk.hole(5.5, 6.4, 3, 2, "window", .4); r_, c_, m = k("CorrodedMetal"), k("Concrete"), k("Metal")
    for q in w_: q.done(); inner(q, "Plaster", .7); solids(q, .7); q.beam(c_, q.W / 2, H - .3, .16, q.W + .7, .7, .6); q.beam(c_, q.W / 2, .2, .1, q.W + .4, .8, .4) if q is not f else None
    for i in range(5): r.beam(r_, 2.7 + i * .9, 5.6, .05, .14, 3.4, .14)
    box(c_, (0, 0, -.1), (W + .4, D + .4, 1)); sol((0, 0, -.1), (W + .4, D + .4, 1)); box(c_, (0, -.8, P + H + .2), (W + 1.8, D + 3.2, .55)); sol((0, -.8, P + H + .2), (W + 1.8, D + 3.2, .6)); box(k("Slate"), (0, -.8, P + H + .5), (W + 1.4, D + 2.8, .1)); box(c_, (-2.5, -5.6, .02), (4, 2, .5))
    a = -2.1; o = V((-.85, -4.55, P)); e = V((math.cos(a), math.sin(a), 0)); box(m, o + e * 1.6 + V((0, 0, 3.55)), (3.2, .2, 7), (0, 0, a)); [box(r_, o + e * 1.6 + V((0, 0, z)), (3.2, .3, .3), (0, 0, a)) for z in (.3, 3.5, 6.8)]
    box(k("WoodPlanks"), (1.6, 2.6, P + 2.9), (6, 2, .2)); [box(k("Wood"), (x, 2.6, P + 1.4), (.2, 1.8, 2.8)) for x in (-1.2, 4.4)]; sol((1.6, 2.6, 1.8), (6, 2, 3)); lathe(r_, (4.3, -3, P), (4.3, -3, P + 2.8), ((0, .8), (.9, .8), (1, .5)), 10); cyl(r_, (4.3, -3, P + 2.8), (4.3, -3, P + H + 2.4), .24, 8)
    for i in range(3): box(k("Plastic" if i % 2 == 0 else "Plaster"), (2.3, -4.62, 2 + i * .55), (4.4, .1, .5))
    k.done()

    k = K("PripBarrier"); r_, c_ = k("CorrodedMetal"), k("Concrete")   # шлагбаум поднят
    box(c_, (0, 0, .3), (2, 2, 1.4)); box(r_, (-.35, 0, 2.2), (.2, 1, 3)); box(r_, (.35, 0, 2.2), (.2, 1, 3)); cyl(r_, (-.6, 0, 3.3), (.6, 0, 3.3), .16, 8); a = 1.15; e = V((0, 0, 1)) * math.sin(a) + V((0, 1, 0)) * 0 + V((1, 0, 0)) * math.cos(a); o = V((0, 0, 3.3))
    for i in range(12): cyl(k("Plastic" if i % 2 else "Plaster"), o + e * (i * 1.35 - .4), o + e * (i * 1.35 + .95), .2, 8)
    box(c_, o - e * 1.6, (1.3, 1.1, 1.3), (0, -a, 0)); bar(r_, o + e * 9, o + e * 9 + V((0, 0, -3.4)), .06); box(r_, o + e * 9 + V((0, 0, -3.6)), (.5, .1, .5)); sol((0, 0, 1.6), (1.6, 1.6, 4)); k.done()

    for name, broke in (("PripFence", 0), ("PripFenceTorn", 1)):   # пролёт колючей проволоки, 12 по X, столб слева
        rng = random.Random(7 + broke); k = K(name); c_, r_ = k("Concrete"), k("CorrodedMetal")
        for x in (0, 6): t = rng.uniform(-.05, .05) + broke * (.22 if x else 0); bar(c_, (x, 0, -1), (x + t * 3, t * 7, 7.6), .5); bar(c_, (x + t * 3, t * 7, 7.5), (x + t * 3, t * 7 - 1.1, 8.7), .32)
        for j in range(8):
            z = .7 + j * .95; cut = broke and j in (1, 2, 3, 4)
            for s0, s1 in ((0, 6), (6, 12)):
                n = 6; q = [V((s0 + (s1 - s0) * i / n, rng.uniform(-.05, .05), z - .16 * math.sin(math.pi * i / n))) for i in range(n + 1)]
                if cut and s0 == 6: q = [V((6 + i * .35, -.2 * i, z - i * i * .1)) for i in range(5)]
                for a, b in zip(q, q[1:]): bar(r_, a, b, .05); c = (a + b) / 2; bar(r_, c + V((-.1, .12, .1)), c + V((.1, -.12, -.1)), .04); bar(r_, c + V((.1, .12, -.1)), c + V((-.1, -.12, .1)), .04)
        if not broke: [bar(r_, (s0, 0, a), (s0 + 6, 0, b), .05) for s0 in (0, 6) for a, b in ((.7, 7.3), (7.3, .7))]; sol((6, 0, 3.6), (12, .4, 7.6))
        else: sol((3, 0, 3.6), (6, .4, 7.6))
        k.done()

    rng = random.Random(9); k = K("PripBlock"); c_ = k("Concrete"); prism(c_, [(-3, 0), (3, 0), (3, .7), (2.8, 1), (2.6, 2.7), (-2.6, 2.7), (-2.8, 1), (-3, .7)], -1, 1)   # бетонный блок с полосами
    for i in range(6): prism(k("Plastic" if i % 2 else "Plaster"), [(-2.7 + i * .86, 1.15), (-1.95 + i * .86, 1.15), (-1.5 + i * .82, 2.55), (-2.25 + i * .82, 2.55)], -1.05, 1.05)
    for x in (-1.6, 1.6): bar(k("CorrodedMetal"), (x - .3, 0, 2.6), (x - .3, 0, 3.1), .14); bar(k("CorrodedMetal"), (x + .3, 0, 2.6), (x + .3, 0, 3.1), .14); bar(k("CorrodedMetal"), (x - .36, 0, 3.05), (x + .36, 0, 3.05), .14)
    sol((0, 0, 1.4), (6, 2, 2.8)); k.done()

    k = K("PripRad"); r_, y_, t_ = k("CorrodedMetal"), k("Plastic"), k("Slate"); bar(r_, (0, .1, -1), (.15, .1, 5.2), .22); T = [(-1.75, 3.3), (1.75, 3.3), (0, 6.35)]   # треугольник с трилистником
    prism(t_, T, -.08, .04); c = V((0, 4.32)); I = [tuple(c + (V(p) - c) * .84) for p in T]; prism(y_, I, -.12, -.06); lathe(t_, (0, -.13, 4.32), (0, -.15, 4.32), ((0, .16), (1, .16)), 12)
    for i in range(3):
        a0 = math.pi / 2 + math.pi / 3 + i * math.tau / 3 - math.pi / 6; q = [(math.cos(a0 + j * math.pi / 15), math.sin(a0 + j * math.pi / 15)) for j in range(6)]; prism(t_, [(x * .26, 4.32 + z * .26) for x, z in q][::-1] + [(x * .82, 4.32 + z * .82) for x, z in q], -.15, -.11)
    k.done()

if PART == "ship":   # «Скадовск» заново: закрытый корпус, палубы, трапы, каюта и рубка. Нос в -X, палуба на 15, кубрик 34 x 20 вокруг (41, 0)
    rng = random.Random(1962); k = K("Ship"); h, r_, c, d, y_ = k("Metal"), k("CorrodedMetal"), k("Plaster"), k("WoodPlanks"), k("Plastic"); W, n = 13, 31; DK = 15
    V = lambda *a: Vector(a)
    def out(m, pts, to):   # грань лицом наружу
        a = (pts[1] - pts[0]).cross(pts[2] - pts[0]); m.face(pts if a.dot(V(*to)) > 0 else pts[::-1], [(0, 0)] * len(pts))
    X = [-62 + 124 * i / n for i in range(n + 1)]; half = lambda t: W * (min(1, t / .27) ** .6 if t < .27 else 1 - max(0, (t - .9) / .1) ** 2 * .06)
    Z = (0, 1.4, 4, 7, 7.5, 11, DK, 17.4); F = (.62, .82, .95, .99, .992, 1, 1, 1)
    def P(i, j, s):   # i — шпангоут, j — пояс, s — борт
        t = i / n; w = max(.35, half(t)); z = Z[j]; f = F[j]; nose = max(0, 1 - t / .22)
        return V(X[i] + 9 * nose * (1 - z / 17.4), s * w * (f - nose * .35 * max(0, 1 - z / 11)), z + 4.5 * nose ** 2 * z / 17.4)
    gate = lambda i, s: s < 0 and i in (13, 14)   # проём под сходни
    for s in (-1, 1):
        for i in range(n):
            for j in range(6): out(r_ if j < 3 else c if j == 3 else h, [P(i, j, s), P(i + 1, j, s), P(i + 1, j + 1, s), P(i, j + 1, s)], (0, s, 0))
            a, b_, a1, b1 = P(i, 6, s), P(i + 1, 6, s), P(i, 7, s), P(i + 1, 7, s); q = V(0, -s * .35, 0)
            if gate(i, s): continue
            out(h, [a, b_, b1, a1], (0, s, 0)); out(h, [a + q, b_ + q, b1 + q, a1 + q], (0, -s, 0)); o = V(0, s * .22, 0); u = V(0, 0, .28); T = [a1 + o, b1 + o, b1 + q * 1.7, a1 + q * 1.7]
            out(r_, [v + u for v in T], (0, 0, 1)); out(r_, [T[0], T[1], T[1] + u, T[0] + u], (0, s, 0)); out(r_, [T[2], T[3], T[3] + u, T[2] + u], (0, -s, 0)); out(r_, T, (0, 0, -1))
            for e, v in ((a, a1), (b_, b1)):
                if (gate(i - 1, s) and v is a1) or (gate(i + 1, s) and v is b1): box(r_, (e.x, e.y - s * .2, (e.z + v.z) / 2 + .1), (.4, .8, v.z - e.z + .3))
            if i % 2 == 0 and i > 3: box(h, (a.x, a.y - s * .6, DK + 1.1), (.18, .7, 2.2))   # стойки фальшборта
    for i in range(n):
        out(r_, [P(i, 0, -1), P(i + 1, 0, -1), P(i + 1, 0, 1), P(i, 0, 1)], (0, 0, -1)); out(d, [P(i, 6, -1), P(i + 1, 6, -1), P(i + 1, 6, 1), P(i, 6, 1)], (0, 0, 1))
    for i, s_ in ((n, 1), (0, -1)):
        for j in range(7): out(r_ if j < 3 else c if j == 3 else h, [P(i, j, -1), P(i, j, 1), P(i, j + 1, 1), P(i, j + 1, -1)], (s_, 0, 0))
    e = P(n, 6, 1); box(h, (62 - .2, 0, 16.2), (.4, 2 * e.y, 2.5)); box(r_, (61.95, 0, 17.55), (1, 2 * e.y + .8, .3))   # корма
    # швы обшивки, привальный брус, иллюминаторы, клюзы, грузовая марка
    for s in (-1, 1):
        for i in range(1, n):
            if i % 3 == 0:
                for j in range(3, 6): bar(h, P(i, j, s), P(i, j + 1, s), .14)
            bar(r_, P(i, 5, s) + V(0, s * .1, 0), P(i + 1, 5, s) + V(0, s * .1, 0), .5); bar(r_, P(i, 6, s) + V(0, s * .08, -.2), P(i + 1, 6, s) + V(0, s * .08, -.2), .4)
        for x in range(26, 60, 7): t = (x + 62) / 124; y = s * half(t); lathe(h, (x, y - s * .1, 12.9), (x, y + s * .22, 12.9), ((0, .95), (1, .95)), 14); lathe(k("Slate"), (x, y, 12.9), (x, y + s * .26, 12.9), ((0, .66), (1, .66)), 14)
        t = 5.2 / n; q = P(4, 5, s); lathe(r_, q + V(1, -s * .4, 1), q + V(1, s * .5, 1), ((0, 1), (1, 1)), 12); a = q + V(1.2, s * .8, -.4); bar(r_, a + V(0, 0, 1.4), a - V(0, 0, 3.4), .5); box(r_, a - V(0, 0, 3.4), (4.4, .6, .7)); [box(r_, a + V(w * 2.2, 0, -2.6), (.6, .7, 2)) for w in (-1, 1)]
        for _ in range(22): i = rng.randrange(6, n - 1); z = rng.uniform(8, 14); q = P(i, 5, s); box(r_, (q.x + rng.uniform(0, 3), q.y + (0 if s > 0 else 0), z), (rng.uniform(.6, 2.4), .07, rng.uniform(.6, 2.6)))
    def text(t, c_, size, ang, w):   # надпись лицом к (sin ang, -cos ang)
        kk = K("tmp"); letters(kk, "Plaster", t, (0, 0, 0), size, .24, w); R = Matrix.Rotation(ang, 3, "Z"); src = kk.m["Plaster"]
        for f in src.f: c.face([V(*c_) + R @ Vector(src.v[i]) for i in f], [(0, 0)] * len(f))
    text("СКАДОВСК", (-26, -13.05, 11.6), 2.5, 0, 17); text("СКАДОВСК", (-26, 13.05, 11.6), 2.5, math.pi, 17); text("СКАДОВСК", (62.1, 0, 11.9), 1.9, math.pi / 2, 14); text("ОДЕССА", (62.1, 0, 9.6), 1.1, math.pi / 2, 7)
    # трюмы под крышками
    for x in (-24, 1):
        for a, b_, w, e in ((0, -7.5, 20.4, .4), (0, 7.5, 20.4, .4), (-10, 0, .4, 15), (10, 0, .4, 15)): box(r_, (x + a, b_, DK + 1.3), (w, e, 2.6)) if e < 1 or w < 1 else None
        for i in range(5): box(h, (x - 8 + i * 4, 0, DK + 2.8 + (i % 2) * .07), (3.95, 14.8, .4)); [box(r_, (x - 8 + i * 4, y, DK + 3.1), (.9, .16, .3)) for y in (-5, 5)]
        for i in range(6): [box(r_, (x - 9 + i * 3.6, s * 7.8, DK + 1.2), (.25, .5, 2.2)) for s in (-1, 1)]
        sol((x, 0, DK + 1.5), (20.6, 15.2, 3))
    # мачты с грузовыми стрелами, лебёдки, вентиляторы, кнехты, шпиль
    for x, dr in ((-37.5, 1), (-11.5, 1), (15, -1)):
        lathe(r_, (x, 0, DK), (x, 0, 41), ((0, .75), (.6, .55), (1, .4)), 10); bar(r_, (x, -3.4, 36), (x, 3.4, 36), .4); box(h, (x, 0, DK + .5), (2.6, 2.6, 1)); sol((x, 0, DK + 6), (1.5, 1.5, 12))
        for s in (-1, 1): t = V(x + dr * 13, s * 3, 33); bar(r_, (x, s * .7, DK + 3.4), t, .5); bar(k("Rubber"), t, (x, s * 3.2, 36), .1); bar(k("Rubber"), t, t - V(0, 0, 7 + s), .08); box(r_, t - V(0, 0, 7.4 + s), (.6, .5, .9)); bar(k("Rubber"), (x, 0, 40.6), (x - dr * 6, s * 12.6, 17.6), .08)
        lathe(h, (x + dr * 0, -4.4, DK + 1.2), (x, -2.2, DK + 1.2), ((0, .9), (.1, .9), (.1, .5), (.9, .5), (.9, .9), (1, .9)), 12); box(r_, (x, -3.3, DK + .3), (1.6, 3.4, .6)); sol((x, -3.3, DK + 1), (1.8, 3.4, 2))
    for x, y in ((-37, 6), (-11.5, 6), (15.5, 8.6)): lathe(h, (x, y, DK), (x, y, DK + 3.6), ((0, .55), (1, .55)), 10); lathe(h, (x, y, DK + 3.6), (x - 1.1, y, DK + 4.4), ((0, .55), (.5, .8), (1, 1.05)), 10); sol((x, y, DK + 2), (1.2, 1.2, 4))
    for x, s in ((-44, 0), (20.5, 11.3), (20.5, -11.3), (-34, 10.6), (-34, -10.6), (60, 8), (60, -8)):
        if s: [cyl(r_, (x + q, s, DK), (x + q, s, DK + 1.2), .38, 10) for q in (-.8, .8)]; box(r_, (x, s, DK + .1), (3, 1.2, .24)); sol((x, s, DK + .6), (2.6, 1, 1.2))
        else: lathe(r_, (x, 0, DK), (x, 0, DK + 2.6), ((0, 1.5), (.2, 1.5), (.25, .9), (.8, .9), (.85, 1.4), (1, 1.2)), 14); sol((x, 0, DK + 1.3), (2.4, 2.4, 2.6)); [bar(r_, (x, 0, DK + .6), (x - 9, q * 4, DK + 1.6), .3) for q in (-1, 1)]
    # ------------------------------------------------------------ надстройка: кубрик, над ним каюта, над ней рубка
    def lamp_(x, y, z): lathe(k("Glass"), (x, y, z), (x, y, z + .7), ((0, .3), (.5, .4), (1, .2)), 8)
    f, bk, l, r2 = wl = walls(k, 34, 20, 10, DK, "Plaster", 41, 0)
    for w_ in (f, bk):
        for i in range(5): w_.hole(4 + 6.5 * i, 6, 2.6, 2.6, "cut")
    l.hole(10, 4.05, 5, 8, "cut")
    for w_ in wl:
        w_.done(); w_.beam(r_, w_.W / 2, .3, .06, w_.W, .6, .2)
        for q in w_.holes: jambs(w_, q, c, .6); [w_.beam(r_, (q[0] + q[2]) / 2 + a, (q[1] + q[3]) / 2 + b_, .08, *sz) for a, b_, sz in ((0, 1.4, (3, .25, .3)), (0, -1.4, (3, .25, .3)), (1.4, 0, (.25, 3, .3)), (-1.4, 0, (.25, 3, .3)))] if q[1] > .5 else None
    for x in (7.3, 12.7): l.beam(r_, x, 4.2, .1, .4, 8.4, .4)
    l.beam(r_, 10, 8.3, .1, 5.8, .4, .4); R = Matrix.Rotation(2.75, 3, "Z"); o = V(23.7, 2.6, DK + .15); q = o + R @ V(2.4, 0, 4); box(h, q, (4.8, .25, 7.8), (0, 0, 2.75)); [box(r_, o + R @ V(2.4, 0, z), (4.6, .4, .3), (0, 0, 2.75)) for z in (1, 4, 7)]; sol(q, (4.8, .3, 7.8), 2.75)
    def deck(x0, x1, y1, z, hole=None):   # палуба с кромкой, леером и проёмом под трап
        parts = [(x0, x1, -y1, y1)] if not hole else [(x0, hole[0], -y1, y1), (hole[1], x1, -y1, y1), (hole[0], hole[1], -y1, hole[2]), (hole[0], hole[1], hole[3], y1)]
        for a, b_, e, g in parts:
            if b_ - a > .05 and g - e > .05: box(h, ((a + b_) / 2, (e + g) / 2, z), (b_ - a, g - e, .6)); sol(((a + b_) / 2, (e + g) / 2, z), (b_ - a, g - e, .6))
        for s in (-1, 1): box(r_, ((x0 + x1) / 2, s * y1, z), (x1 - x0 + .3, .25, .8))
        for x in (x0, x1): box(r_, (x, 0, z), (.25, 2 * y1, .8))
    def rail(a, b_, z):   # леер на стойках, стоящих на палубе
        a, b_ = V(*a, z), V(*b_, z); L = (b_ - a).length; m_ = max(1, round(L / 3)); [bar(h, a.lerp(b_, i / m_), a.lerp(b_, i / m_) + V(0, 0, 3.2), .18) for i in range(m_ + 1)]; [bar(h, a + V(0, 0, q), b_ + V(0, 0, q), .16 if q > 3 else .1) for q in (3.2, 2.1, 1.1)]
        sol((a + b_) / 2 + V(0, 0, 1.6), (L, .25, 3.2), math.atan2(b_.y - a.y, b_.x - a.x))
    def stair(x0, x1, y, z0, z1, w=3.4):   # трап вдоль X от (x0, z0) к (x1, z1): ступени, косоуры, поручни
        m_ = math.ceil((z1 - z0) / .7); dx, dz = (x1 - x0) / m_, (z1 - z0) / m_
        for i in range(m_): zt = z0 + dz * (i + 1); xx = x0 + dx * (i + .5); box(k("DiamondPlate"), (xx, y, zt - .08), (abs(dx) + .12, w - .3, .16)); sol((xx, y, zt - .35), (abs(dx) + .1, w, .7))
        for s in (-1, 1):
            a, b_ = V(x0, y + s * w / 2, z0), V(x1, y + s * w / 2, z1); L = (b_ - a).length; box(r_, (a + b_) / 2 + V(0, 0, -.15), (L, .16, .9), (0, -math.atan2(z1 - z0, x1 - x0) if x1 > x0 else math.atan2(z1 - z0, x0 - x1), 0))
            bar(h, a + V(0, 0, 3), b_ + V(0, 0, 3), .16); [bar(h, a.lerp(b_, q), a.lerp(b_, q) + V(0, 0, 3), .14) for q in (0, .33, .66, 1)]
    A2, A3 = DK + 10.3, DK + 20
    deck(21.4, 61, 12.4, A2); stair(9.6 + 1, 21.4, -10.2, DK, A2 + .3, 3.6)
    for a, b_ in (((21.6, -8.2), (21.6, 12.2)), ((21.6, 12.2), (60.8, 12.2)), ((60.8, 12.2), (60.8, -12.2)), ((60.8, -12.2), (21.6, -12.2))): rail(a, b_, A2 + .3)
    f, bk, l, r2 = wl = walls(k, 28, 18, 9.1, A2 + .3, "Plaster", 44, 0)   # каюта капитана
    for w_ in (f, bk):
        for i in range(4): w_.hole(4 + 6.6 * i, 5, 2.4, 2.4, "cut")
    l.hole(9, 3.9, 4.6, 7.8, "cut"); l.hole(3.2, 5, 2.4, 2.4, "cut"); l.hole(14.8, 5, 2.4, 2.4, "cut"); r2.hole(9, 5, 3, 2.4, "cut")
    def fit(wl, H_):
        for w_ in wl:
            w_.done(); w_.beam(r_, w_.W / 2, .25, .06, w_.W, .5, .2); inner(w_, "Wood", .5); solids(w_, .5)
            for q in w_.holes:
                jambs(w_, q, c, .5)
                if q[1] > .3: w, hh = q[2] - q[0], q[3] - q[1]; cx, cz = (q[0] + q[2]) / 2, (q[1] + q[3]) / 2; [w_.beam(r_, cx, cz + s * hh / 2, .06, w + .5, .24, .28) for s in (-1, 1)]; [w_.beam(r_, cx + s * w / 2, cz, .06, .24, hh + .5, .28) for s in (-1, 1)]; sol(w_.at(cx, cz, -.25), (w, .16, hh), math.atan2(w_.u.y, w_.u.x)); (w_.quad(k("Glass"), q[0], q[1], q[2], q[3], -.3), w_.k("Glass").face([w_.at(x, z, -.32) for x, z in ((q[0], q[1]), (q[0], q[3]), (q[2], q[3]), (q[2], q[1]))], Q)) if rng.random() < .7 else None
    fit(wl, 9.1)
    deck(26.5, 59.5, 11, A3, (43, 49.6, 4.7, 8.6)); stair(53, 43, 6.65, A2 + .3, A3 + .3, 3.4)
    for a, b_ in (((26.7, -10.8), (59.3, -10.8)), ((59.3, -10.8), (59.3, 10.8)), ((59.3, 10.8), (26.7, 10.8)), ((26.7, 10.8), (26.7, -10.8))): rail(a, b_, A3 + .3)
    f, bk, l, r2 = wl = walls(k, 21, 19, 8.6, A3 + .3, "Plaster", 40, 0)   # рубка
    for i in range(5): l.hole(19 * (i + .5) / 5, 5.3, 3, 3.4, "cut")
    for w_ in (f, bk): [w_.hole(x if w_ is f else 21 - x, 5.3, 3.6, 3.4, "cut") for x in (3, 7.8)]
    f.hole(15.5, 3.9, 4.4, 7.8, "cut"); r2.hole(5, 5.3, 3, 3, "cut"); fit(wl, 8.6)
    ZR = A3 + 9.2; box(h, (40, 0, ZR), (25, 22.4, .6)); box(c, (40, 0, ZR - .36), (20.8, 18.8, .1)); sol((40, 0, ZR), (25, 22.4, .6)); [box(r_, (40, s * 11.2, ZR), (25.2, .25, .8)) for s in (-1, 1)]; [box(r_, (40 + s * 12.5, 0, ZR), (.25, 22.6, .8)) for s in (-1, 1)]
    # труба, мачта с огнями, локатор, прожектор, шлюпка на балках, спасательные круги
    lathe(r_, (55.6, 0, A3), (55.6, 0, 50), ((0, 2.8), (.55, 2.6), (.55, 2.7), (.72, 2.7), (.72, 2.6), (.97, 2.5), (.97, 2.8), (1, 2.8)), 18); lathe(k("Slate"), (55.6, 0, 49.9), (55.6, 0, 50.02), ((0, 2.4), (1, 2.4)), 16); lathe(y_, (55.6, 0, 42), (55.6, 0, 44), ((0, 2.72), (1, 2.7)), 18); sol((55.6, 0, 42), (5, 5, 15)); [bar(k("Rubber"), (55.6, s * 2, 49), (59, s * 10.6, A3 + .4), .08) for s in (-1, 1)]
    lathe(r_, (42, 0, ZR), (42, 0, 63), ((0, .5), (1, .22)), 8); bar(r_, (42, -5.4, 56), (42, 5.4, 56), .3); bar(r_, (42, -3, 59.6), (42, 3, 59.6), .22); [lamp_(42, y, z) for y, z in ((-5.2, 56.1), (5.2, 56.1), (0, 63))]; [bar(k("Rubber"), (42, 0, 60), q, .08) for q in ((29, 10, ZR), (29, -10, ZR), (52, 10, ZR), (52, -10, ZR))]; box(h, (42, 0, 52), (1, 6, .8), (0, 0, .5)); box(r_, (42, 0, 51.2), (1, 1, 1)); lathe(h, (31, -7, ZR + 1.6), (29.6, -7, ZR + 1.6), ((0, .5), (.3, .9), (1, 1)), 12); lathe(k("Glass"), (29.7, -7, ZR + 1.6), (29.56, -7, ZR + 1.6), ((0, .86), (1, .8)), 12); bar(r_, (30.4, -7, ZR), (30.4, -7, ZR + 1), .3)
    for s in (1,):   # шлюпка на правом борту
        S = [(-6.2, .15, 1.9), (-4.4, 1.25, .5), (-1.5, 1.75, .1), (1.5, 1.75, .1), (4.4, 1.3, .4), (6, .7, 1)]; o = V(41, s * 10.7, A2 + 2.4)
        for (a, w, b_), (e, w2, g) in zip(S, S[1:]):
            for q in (-1, 1): out(c, [o + V(a, q * w, 2.6), o + V(e, q * w2, 2.6), o + V(e, q * w2 * .45, g * .6), o + V(a, q * w * .45, b_ * .6)], (0, q, -.4)); bar(r_, o + V(a, q * w, 2.6), o + V(e, q * w2, 2.6), .22)
            out(c, [o + V(a, -w * .45, b_ * .6), o + V(e, -w2 * .45, g * .6), o + V(e, w2 * .45, g * .6), o + V(a, w * .45, b_ * .6)], (0, 0, -1)); out(k("Fabric"), [o + V(a, -w, 2.64), o + V(e, -w2, 2.64), o + V(e, 0, 3.3), o + V(a, 0, 3.3)], (0, -.3, 1)); out(k("Fabric"), [o + V(a, w, 2.64), o + V(e, w2, 2.64), o + V(e, 0, 3.3), o + V(a, 0, 3.3)], (0, .3, 1))
        for x in (-4, 4): bar(r_, (41 + x, 9.4, A2 + .3), (41 + x, 9.4, A2 + 6.6), .4); bar(r_, (41 + x, 9.4, A2 + 6.6), (41 + x, 11, A2 + 7.4), .4); bar(k("Rubber"), (41 + x, 10.8, A2 + 7.3), (41 + x, 10.7, A2 + 5), .1); box(r_, (41 + x, 10.7, A2 + 1.3), (.5, 2.4, 2))
        sol((41, 10.7, A2 + 3), (12, 3, 4.8))
    for x in (29, 53): [lathe(y_, (x, -12.36, A2 + 2), (x, -12.66, A2 + 2), ((0, 1.1), (0, .62), (1, .62), (1, 1.1), (0, 1.1)), 16, False)]
    # ------------------------------------------------------------ каюта и рубка внутри
    z = A2 + .3; b2 = k("Fabric")
    box(d, (50.6, -6.2, z + 1.5), (6.4, 3.6, .4)); box(b2, (50.6, -6.2, z + 1.95), (6.2, 3.4, .5)); box(c, (53, -6.2, z + 2.4), (1.4, 2.6, .5)); [box(d, (50.6 + s * 3.1, -6.2, z + 1.3), (.3, 3.8, 2.6)) for s in (-1, 1)]; sol((50.6, -6.2, z + 1.1), (6.6, 3.8, 2.2))
    box(d, (38, -7, z + 2.9), (6, 2.8, .25)); [box(d, (38 + s * 2.4, -7, z + 1.4), (1.2, 2.5, 2.8)) for s in (-1, 1)]; box(c, (37.4, -7, z + 3.05), (1.6, 1.2, .04), (0, 0, .2)); box(d, (38.6, -4.2, z + 1.8), (1.7, 1.7, .2)); [bar(d, (38.6 + a, -4.2 + b_, z), (38.6 + a, -4.2 + b_, z + 1.8), .2) for a in (-.7, .7) for b_ in (-.7, .7)]; box(d, (38.6, -3.4, z + 3), (1.7, .16, 2)); sol((38, -7, z + 1.5), (6, 2.8, 3))
    box(d, (34, 7.4, z + 3.4), (5, 1.6, 6.8)); [box(k("Slate"), (34, 6.55, z + q), (4.6, .1, 1.6)) for q in (1.2, 3.2, 5.2)]; [box(rng.choice((b2, c, r_, k("Brick"))), (32 + i * .36, 6.7, z + q), (.28, .7, rng.uniform(1, 1.4)), (0, 0, 0)) for i in range(11) for q in (3.1, 5.1)]; sol((34, 7.4, z + 3.4), (5, 1.6, 6.8)); box(r_, (56, 2.5, z + 1.5), (2, 2.4, 3)); box(h, (54.95, 2.5, z + 1.6), (.12, 1.8, 2.2)); sol((56, 2.5, z + 1.5), (2, 2.4, 3))
    z = A3 + .3; box(h, (32.6, 0, z + 1.9), (2.2, 13, 3.8)); box(k("Slate"), (32.9, 0, z + 3.9), (2.6, 13.2, .3), (0, .22, 0)); sol((32.6, 0, z + 2), (2.4, 13, 4)); [lathe(c, (33 + 0, y, z + 4), (33.05, y, z + 4.2), ((0, .5), (1, .5)), 12) for y in (-5.4, -4, -2.6, 3, 4.6)]; [box(rng.choice((y_, r_, c)), (33.5, -1.5 + i * .5, z + 3.95), (.25, .25, .25)) for i in range(7)]
    lathe(d, (35.7, 0, z), (35.7, 0, z + 3.4), ((0, .7), (.1, .4), (1, .4)), 10); sol((35.7, 0, z + 2), (1.4, 2, 4)); o = V(36.3, 0, z + 3.7)   # штурвал
    for i in range(16): a, b_ = i * math.tau / 16, (i + 1) * math.tau / 16; bar(d, o + V(0, math.cos(a) * 1.5, math.sin(a) * 1.5), o + V(0, math.cos(b_) * 1.5, math.sin(b_) * 1.5), .22)
    for i in range(8): a = i * math.tau / 8; bar(d, o, o + V(0, math.cos(a) * 2, math.sin(a) * 2), .16)
    lathe(y_, (33.8, -7.6, z), (33.8, -7.6, z + 3.4), ((0, .5), (.7, .4), (.75, .9), (1, .9)), 12); sol((33.8, -7.6, z + 1.7), (1.4, 1.4, 3.4)); bar(r_, (33.8, -7.6, z + 3), (33.1, -7.6, z + 4.4), .2)   # телеграф
    box(d, (47.4, -6.6, z + 1.6), (3.6, 4.6, 3.2)); box(c, (47.4, -6.6, z + 3.24), (3, 3.8, .05), (0, 0, .1)); sol((47.4, -6.6, z + 1.6), (3.6, 4.6, 3.2)); box(r_, (39, 8.4, z + 4.6), (3.4, 1.2, 2)); box(k("Glass"), (39, 7.75, z + 4.8), (1.4, .06, 1)); [box(d, (39 + s * 1.4, 8.6, z + 3.4), (.2, .8, .5)) for s in (-1, 1)]; [lathe(k("Rubber"), (39.7 + q, 7.8, z + 4.3), (39.7 + q, 7.6, z + 4.3), ((0, .2), (1, .2)), 8) for q in (0, .6)]
    # ограждение проёма трапа в рубке
    for a, b_ in (((43, 4.6), (49.6, 4.6)),): rail(a, b_, z)
    # упоры корпуса
    for i in range(n):
        a, b_ = P(i, 6, 1), P(i + 1, 6, 1); w = min(a.y, b_.y); sol(((a.x + b_.x) / 2, 0, (a.z + .0) / 2), (b_.x - a.x + .02, 2 * w, a.z))
        for s in (-1, 1):
            if not gate(i, s): m_ = (P(i, 6, s) + P(i + 1, 7, s)) / 2; dv = P(i + 1, 7, s) - P(i, 7, s); sol(m_ + V(0, -s * .1, 0), (V(dv.x, dv.y, 0).length + .1, .5, 2.9), math.atan2(dv.y, dv.x))
    sol((62, 0, 16.4), (.5, 2 * e.y if hasattr(e, "y") else 24, 3)); k.done(.6)

if PART in ("base", "plant", "gates", "hotel"):   # общее для военной базы и завода
    V = lambda *a: Vector(a)
    def out(m, pts, to):
        pts = [Vector(p) for p in pts]; a = (pts[1] - pts[0]).cross(pts[2] - pts[0]); m.face(pts if a.dot(V(*to)) > 0 else pts[::-1], [(0, 0)] * len(pts))
    def bx(m, c, s, r=(0, 0, 0)): box(m, c, s, r); sol(c, s, r[2])
    def prism(m, pts, y0, y1):   # выпуклый контур (x, z) вдоль Y
        n_ = len(pts); a = sum(pts[i][0] * pts[(i + 1) % n_][1] - pts[(i + 1) % n_][0] * pts[i][1] for i in range(n_)); pts = pts if a > 0 else pts[::-1]
        m.face([V(x, y0, z) for x, z in pts], [(0, 0)] * n_); m.face([V(x, y1, z) for x, z in pts[::-1]], [(0, 0)] * n_)
        for (ax, az), (bx_, bz) in zip(pts, pts[1:] + pts[:1]): m.face([V(ax, y1, az), V(bx_, y1, bz), V(bx_, y0, bz), V(ax, y0, az)], Q)
    def fence(a, b_, z, h=3.2, m=None, solid=True):   # перила на стойках
        m = m or k("CorrodedMetal"); a, b_ = V(*a, z), V(*b_, z); L = (b_ - a).length; n_ = max(1, round(L / 4)); [bar(m, a.lerp(b_, i / n_), a.lerp(b_, i / n_) + V(0, 0, h), .2) for i in range(n_ + 1)]; [bar(m, a + V(0, 0, q * h), b_ + V(0, 0, q * h), .16) for q in (1, .55)]
        if solid: sol((a + b_) / 2 + V(0, 0, h / 2), (L, .25, h), math.atan2(b_.y - a.y, b_.x - a.x))
    def flight(a, b_, w, m, side=None, rails=(1, 1), kos=None):   # лестница от a к b_ (нижняя и верхняя точки оси), вдоль X или Y
        a, b_ = V(*a), V(*b_); d = b_ - a; n_ = math.ceil(d.z / .72); f = V(d.x, d.y, 0); L = f.length; f = f / L; s_ = V(-f.y, f.x, 0); ang = math.atan2(f.y, f.x); dz = d.z / n_
        for i in range(n_): c = a + f * (L * (i + .5) / n_) + V(0, 0, dz * (i + 1) - .12); box(m, c, (L / n_ + .14, w - .1, .24), (0, 0, ang)); sol(c - V(0, 0, .25), (L / n_ + .1, w, .72), ang)
        km = kos or k("CorrodedMetal")
        for q, on in zip((-1, 1), rails):
            o = s_ * (q * w / 2); P0, P1 = a + o, b_ + o; u = V(0, 0, .55); t = s_ * (.12 * q)
            for e in (-t, t): out(km, [P0 + e - u * .6, P1 + e - u * .6, P1 + e + u * .6, P0 + e + u * .6], e)
            out(km, [P0 - t + u * .6, P1 - t + u * .6, P1 + t + u * .6, P0 + t + u * .6], (0, 0, 1)); out(km, [P0 - t - u * .6, P1 - t - u * .6, P1 + t - u * .6, P0 + t - u * .6], (0, 0, -1))
            if on: r_n = max(2, round(L / 3)); [bar(km, P0.lerp(P1, i / r_n), P0.lerp(P1, i / r_n) + V(0, 0, 3.1), .17) for i in range(r_n + 1)]; [bar(km, P0 + V(0, 0, h_), P1 + V(0, 0, h_), .17) for h_ in (3.1, 1.7)]
    def shell(W, D, H, P, mat, holes, glaze=None, lining="Plaster", t=.9, sill="Concrete", live=.5):
        """Коробка с проёмами: holes = {f|b|l|r: [(x, z, w, h)]}, z от пола; окна с рамой, двери пустые."""
        wl = walls(k, W, D, H, P, mat)
        for key, w_ in zip("fblr", wl):
            for q in holes.get(key, ()): w_.hole(*q[:4], "cut")
            w_.done(); solids(w_, t)
            if lining: inner(w_, lining, t)
            raw = [q[0] for q in holes.get(key, ()) if len(q) > 4]
            for h in w_.holes:
                w, hh = h[2] - h[0], h[3] - h[1]
                if any(abs((h[0] + h[2]) / 2 - x) < .2 for x in raw): continue
                jambs(w_, h, k(mat), t)
                if h[1] > .3:
                    grid(w_, h, k(glaze or "Wood"), max(1, round(w / 1.7)), max(1, round(hh / 1.9)), live); w_.beam(k(sill), (h[0] + h[2]) / 2, h[1] - .16, .22, w + .7, .32, .7); sol(w_.at((h[0] + h[2]) / 2, (h[1] + h[3]) / 2, -.45), (w, .2, hh), math.atan2(w_.u.y, w_.u.x))
                w_.beam(k(sill), (h[0] + h[2]) / 2, h[3] + .3, .06, w + 1, .6, .34)
        return wl
    def floor(W, D, P, m="Concrete", grow=.4, deep=2.4): bx(k(m), (0, 0, P / 2 - deep / 2), (W + grow, D + grow, P + deep))
    def slab(x0, x1, y0, y1, z, t=.6, m="Concrete"): bx(k(m), ((x0 + x1) / 2, (y0 + y1) / 2, z - t / 2), (x1 - x0, y1 - y0, t))
    def part_y(x, y0, y1, z, H, doors=(), t=.6, m="Plaster"):   # перегородка вдоль Y; doors = (y, ширина, высота)
        c = y0
        for y, w, h in sorted(doors): bx(k(m), (x, (c + y - w / 2) / 2, z + H / 2), (t, y - w / 2 - c, H)); bx(k(m), (x, y, z + (H + h) / 2), (t, w, H - h)); [box(k("Wood"), (x, y + s * (w / 2 + .1), z + h / 2), (t + .3, .3, h)) for s in (-1, 1)]; box(k("Wood"), (x, y, z + h + .1), (t + .3, w + .5, .3)); c = y + w / 2
        bx(k(m), (x, (c + y1) / 2, z + H / 2), (t, y1 - c, H))
    def gate(hinge, ang, w, h, m="Metal"):   # створка ворот: лист, рама, ржавый низ
        c = V(*hinge); R = Matrix.Rotation(ang, 3, "Z"); g = lambda x, y, z: c + R @ V(x, y, z); box(k(m), g(w / 2, 0, h / 2), (w, .22, h), (0, 0, ang)); box(k("CorrodedMetal"), g(w / 2, -.13, .7), (w - .1, .06, 1.3), (0, 0, ang))
        for x in (.2, w / 2, w - .2): box(k(m), g(x, 0, h / 2), (.34, .42, h), (0, 0, ang))
        for z in (.2, h * .5, h - .2): box(k(m), g(w / 2, 0, z), (w, .42, .34), (0, 0, ang))
        for _ in range(5): box(k("CorrodedMetal"), g(rng.uniform(.6, w - .6), -.13, rng.uniform(2, h - 1)), (rng.uniform(.3, 1.2), .05, rng.uniform(.3, 1.4)), (0, 0, ang))
        sol(g(w / 2, 0, h / 2), (w, .4, h), ang)
    def pipe(m, pts, r, n=12, flange=True):   # труба с коленами
        P = [V(*p) for p in pts]
        for i, (a, b_) in enumerate(zip(P, P[1:])):
            d = (b_ - a).normalized(); a1 = a if i == 0 else a + d * r * 1.1; b1 = b_ if i == len(P) - 2 else b_ - d * r * 1.1; cyl(m, a1, b1, r, n)
            for e in ((a1, d), (b1, -d)):
                if flange: cyl(m, e[0], e[0] + e[1] * .28, r * 1.28, n)
            if i < len(P) - 2:
                e = (P[i + 2] - b_).normalized(); prev = b1
                for j in range(1, 4): t = j / 3 * math.pi / 2; q = b_ - d * r * 1.1 * (1 - math.sin(t)) + e * r * 1.1 * (1 - math.cos(t)); cyl(m, prev, q + (q - prev) * .15, r * .99, n); prev = q
    def wheel(m, c, ax, R, w, hub=None, n=14):   # колесо с диском
        c, ax = V(*c), V(*ax); lathe(m, c - ax * w / 2, c + ax * w / 2, ((0, R * .55), (0, R * .9), (.18, R), (.82, R), (1, R * .9), (1, R * .55)), n, False)
        if hub: lathe(hub, c - ax * w * .42, c + ax * w * .42, ((0, .1), (0, R * .58), (.2, R * .58), (.5, R * .4), (.8, R * .58), (1, R * .58), (1, .1)), n, False)
    def loft(m, secs, cap=True):   # обшивка по одинаковым контурам
        for A, B in zip(secs, secs[1:]):
            n_ = len(A)
            for i in range(n_): m.face([A[i], B[i], B[(i + 1) % n_], A[(i + 1) % n_]], Q)
        if cap: m.face(secs[0], [(0, 0)] * len(secs[0])); m.face(secs[-1][::-1], [(0, 0)] * len(secs[-1]))
    def rubble(m_, cx, cy, R_, n_, z=0, h=1.2): [box(rng.choice(m_), (cx + math.cos(a) * d, cy + math.sin(a) * d, z + .2 + max(0, 1 - d / R_) * h * rng.random()), (rng.uniform(.5, 1.8), rng.uniform(.4, 1.1), rng.uniform(.3, .8)), [rng.uniform(-.6, .6) for _ in range(3)]) for a, d in ((rng.uniform(0, 6.283), rng.random() ** .7 * R_) for _ in range(n_))]
    def sheetroof(W, D, z0, z1, ov=1.4, miss=.05, mat="Metal", cx=0, cy=0, nx=None):   # односкатная крыша из листов: z0 у -Y, z1 у +Y
        L = math.hypot(D + 2 * ov, (z1 - z0) * (D + 2 * ov) / D); a = math.atan2(z1 - z0, D); n_ = nx or round((W + 2 * ov) / 3.4); w = (W + 2 * ov) / n_
        for i in range(n_):
            for j in range(3):
                t = (j + .5) / 3; y = -D / 2 - ov + (D + 2 * ov) * t; z = z0 + (z1 - z0) * (y + D / 2) / D
                if rng.random() < miss: continue
                box(k(mat), (cx - W / 2 - ov + w * (i + .5), cy + y, z + .3 + (i % 2) * .05), (w + .1, L / 3 + .4, .12), (a, rng.uniform(-.012, .012), 0))
        for j in range(5): y = -D / 2 + D * j / 4; box(k("Wood"), (cx, cy + y, z0 + (z1 - z0) * j / 4), (W + ov, .4, .4))
        for i in range(8): sol((cx, cy - D / 2 + D * (i + .5) / 8, z0 + (z1 - z0) * (i + .5) / 8 + .1), (W + ov, D / 8 + .1, .6))
    def barbed(x0, x1, y, z, rows=3, step=3):
        for i in range(rows):
            n_ = round((x1 - x0) / step); q = [V(x0 + (x1 - x0) * j / n_, y - i * .42, z + i * .5 + rng.uniform(-.06, .06)) for j in range(n_ + 1)]
            for a, b_ in zip(q, q[1:]): bar(k("CorrodedMetal"), a, b_, .06); c = (a + b_) / 2; bar(k("CorrodedMetal"), c + V(-.12, .1, .12), c + V(.12, -.1, -.12), .05)

if PART == "base":   # военная база: штаб, казарма, гаражи, вышка, мачта, КПП, забор, прожектор, руины, танк, УАЗ, фургон, тепловоз, вагон, путь, портал, платформа, сетка
    def wolf(m, wl, x, z, s):   # эмблема: волчья голова в профиль и щит под ней
        P = [(-1.6, -.5), (-1.7, .3), (-1, .9), (-.6, 1.7), (-.2, 1.05), (.2, 1.75), (.6, 1), (1.3, .5), (1.8, .1), (1.7, -.25), (1, -.35), (1.35, -.6), (.6, -.8), (.1, -1.5), (-.7, -1.2)]
        o = V(0, .1); T = [(0, 0)] + P
        for i in range(len(P)): a, b_ = P[i], P[(i + 1) % len(P)]; q = [wl.at(x + u * s, z + v * s, .06) for u, v in ((0, 0), b_, a)]; n_ = (q[1] - q[0]).cross(q[2] - q[0]); m.face(q if n_.dot(wl.n) > 0 else q[::-1], [(0, 0)] * 3)
        for i in range(4): wl.beam(m, x - 1.2 * s + i * .8 * s, z - 2.1 * s, .05, .55 * s, .5 * s, .06)
        wl.beam(k("Slate"), x + .75 * s, z + .35 * s, .09, .3 * s, .16 * s, .05)
    # ------------------------------------------------------------ штаб 60 x 28, два этажа, вход по широким ступеням
    rng = random.Random(3001); k = K("BaseHQ"); W, D, P, F2, H = 60, 28, 2, 11.6, 22.4; pl, c_, r_, b = k("Plaster"), k("Concrete"), k("CorrodedMetal"), k("Brick")
    up = F2 + 5.4; f, bk, l, r = wl = shell(W, D, H, P, "Plaster", {"f": [(30, 4.3, 6, 8.6), *[(x, 6, 4.8, 4.8) for x in (7, 17, 43, 53)], *[(x, up, 4.8, 4.8) for x in (17, 30, 43, 53)], (6.5, up - .3, 6.6, 6.4, 1)], "b": [*[(x, 6, 4.8, 4.8) for x in (7, 17, 43, 53)], *[(x, up, 4.8, 4.8) for x in (7, 17, 30, 43, 53)]], "l": [(8, 6, 4, 4.8), (20, up, 4, 4.8)], "r": [(20, 6, 4, 4.8), (8, up, 4, 4.8)]}, "Wood", "Plaster", 1)
    for w_ in wl:
        w_.beam(c_, w_.W / 2, H - .4, .3, w_.W + .6, .8, .8); w_.beam(pl, w_.W / 2, F2 - .3, .12, w_.W + .2, .6, .4)
        x = 0
        while x < w_.W:   # каменный низ
            e = rng.uniform(1.6, 3.4)
            for z in (-1.2, -.1, .9):
                if not (w_ is f and 25.5 < x + e / 2 < 34.5 and z > 0): w_.beam(k("Limestone"), min(x + e / 2, w_.W - .8), z + rng.uniform(-.05, .05), .1, min(e, w_.W - x) - .1, 1, .5)
            x += e
        for _ in range(9 if w_.W > 40 else 4):   # отбитая штукатурка
            x, z = rng.uniform(3, w_.W - 3), rng.uniform(2, H - 2)
            if all(not (h[0] - 1.6 < x < h[2] + 1.6 and h[1] - 1.6 < z < h[3] + 1.6) for h in w_.holes): [w_.beam(b, x + rng.uniform(-1.2, 1.2), z + rng.uniform(-1, 1), .02, rng.uniform(.8, 2.2), .42, .08) for _ in range(5)]
    for x in (.6, 24, 36, 59.4): f.beam(pl, x, H / 2, .3, 1.3, H, .7)
    for i in range(26): a = i / 26 * math.tau; f.beam(b, 6.5 + math.cos(a) * 3.5, up - .3 + math.sin(a) * 3.3, -.3, rng.uniform(.8, 1.6), rng.uniform(.5, 1), 1.1)   # пробоина
    rubble((b, pl, c_), -23.5, -17, 4.4, 40)
    wolf(k("Plastic"), f, 38.6, 6.2, .95)
    floor(W, D, P); hole = (6.9, 11.3, -6.5, 1.2)
    for a in ((-29, hole[0], -13, 13), (hole[1], 29, -13, 13), (hole[0], hole[1], -13, hole[2]), (hole[0], hole[1], hole[3], 13)): slab(*a, P + F2, .7)
    slab(-29.4, 29.4, -13.4, 13.4, P + H, .5)
    for x in (-11.5, 11.7): part_y(x, -13, 13, P, F2 - .7, ((8.6, 4.4, 8),)); part_y(x, -13, 13, P + F2, H - F2 - .5, ((8.6, 4.4, 8),))
    flight((9.1, -11.4, P), (9.1, 1.1, P + F2), 4, k("Concrete"), rails=(0, 1)); fence((6.9, -6.5), (6.9, 1.2), P + F2); fence((6.9, -6.5), (11.3, -6.5), P + F2)
    for z0 in (P, P + F2): [box(k("Wood"), (s * 5.8 if s < 0 else 0, 12.9, z0 + .4), (11, .2, .8)) for s in (-1,)]
    # крыльцо, козырёк, плиты
    for i in range(4): bx(c_, (0, -D / 2 - 3.2 - i * 1.2, P - .25 - i * .5 - 1), (15 - 0, 6.4 - 0 if i == 0 else 1.5, .5 + 2)) if i else bx(c_, (0, -D / 2 - 2.6, P / 2 - 1), (15, 5.2, P + 2))
    for s in (-1, 1): bx(c_, (s * 8.6, -D / 2 - 4.6, .6), (2.2, 9.4, 3.6)); box(pl, (s * 8.6, -D / 2 - 4.6, 2.5), (2.6, 9.8, .3)); bar(r_, (s * 5.4, -D / 2 - 5, P), (s * 5.4, -D / 2 - 5, P + 9.4), .4); sol((s * 5.4, -D / 2 - 5, P + 4.6), (.5, .5, 9.2))
    for i in range(5): box(k("Metal"), (-5.2 + i * 2.6, -D / 2 - 2.8, P + 9.9 - (i % 2) * .06), (2.7, 6.6, .12), (.11, 0, 0))
    for y in (-.6, -5.2): box(k("Wood"), (0, -D / 2 + y, P + 9.4 + (y + 5) * .11), (12.6, .4, .4))
    lathe(k("Glass"), (0, -D / 2 - 1.6, P + 9.3), (0, -D / 2 - 1.6, P + 8.5), ((0, .2), (.4, .5), (1, .2)), 10); lathe(r_, (0, -D / 2 - 1.6, P + 9.8), (0, -D / 2 - 1.6, P + 9), ((0, .1), (1, .9)), 12)
    roofing(W, D, P + H, 6.4, .03, ((-1, -29, -20),), 1.8); gables(W, D, P + H, 6.4, .1, "Wood"); [sol((0, s * (D / 4 - .2), P + H + 3), (W, D / 2, .8)) for s in (-1, 1)]
    for x in (-18, 14): box(b, (x, 3, P + H + 7), (2.4, 2.4, 6)); box(c_, (x, 3, P + H + 10), (3, 3, .4))
    pipe(r_, ((-29.2, -D / 2 - .5, P + H), (-29.2, -D / 2 - .5, .4)), .32, 8, False); pipe(r_, ((29.2, -D / 2 - .5, P + H), (29.2, -D / 2 - .5, .4)), .32, 8, False)
    k.done()

    # ------------------------------------------------------------ казарма 62 x 17
    rng = random.Random(3002); k = K("BaseBarrack"); W, D, P, H = 62, 17, .7, 9.6; pl, c_, r_ = k("Plaster"), k("Concrete"), k("CorrodedMetal")
    f, bk, l, r = wl = shell(W, D, H, P, "Plaster", {"f": [(12, 4, 4.6, 8), (48, 4, 4.6, 8), *[(x, 5.4, 4, 4) for x in (4.5, 20, 27, 34, 41, 56)]], "b": [(x, 5.6, 4, 3.6) for x in (6, 16, 26, 36, 46, 56)], "l": [(8.5, 5.4, 3.6, 3.6)], "r": [(8.5, 5.4, 3.6, 3.6)]}, "Wood", "Plaster", .8)
    for w_ in wl:
        w_.beam(c_, w_.W / 2, .2, .14, w_.W + .3, 1.8, .4)
        for _ in range(round(w_.W / 9)):
            x, z = rng.uniform(2, w_.W - 2), rng.uniform(2, H - 1.5)
            if all(not (h[0] - 1.4 < x < h[2] + 1.4) for h in w_.holes): [w_.beam(k("Brick"), x + rng.uniform(-.9, .9), z + rng.uniform(-.8, .8), .02, rng.uniform(.7, 1.8), .4, .08) for _ in range(4)]
    floor(W, D, P); part_y(0, -8, 8, P, H, ((-4, 4, 7.6),)); slab(-30.4, 30.4, -8, 8, P + H + .1, .3, "WoodPlanks")
    roofing(W, D, P + H, 4.6, .07, ((1, 6, 13),), 1.8); gables(W, D, P + H, 4.6, .05, "WoodPlanks"); [sol((0, s * 4.6, P + H + 2.2), (W, 9, .8)) for s in (-1, 1)]
    for x in (-19, 17): bx(c_, (x, -D / 2 - 1.6, P / 2 - .6), (6, 3.2, P + 1)); [bar(r_, (x + s * 2.7, -D / 2 - 2.9, P), (x + s * 2.7, -D / 2 - 2.9, P + 9), .26) for s in (-1, 1)]; box(k("Metal"), (x, -D / 2 - 1.6, P + 9.3), (7, 4.2, .14), (.14, 0, 0))
    R = -math.pi / 2 - .5; gate((-21.2, -D / 2 - .1, P), R, 4.4, 7.8, "Wood")
    for x in (-24, 10): cyl(r_, (x, 2, P + H), (x, 2, P + H + 8), .5, 10); cyl(r_, (x, 2, P + H + 7.6), (x, 2, P + H + 8.4), .8, 10)
    k.done()

    # ------------------------------------------------------------ гаражный ряд 96 x 26: шесть ворот, лозунг на крыше
    rng = random.Random(3003); k = K("BaseGarage"); W, D, P, H = 96, 26, .5, 15; c_, r_, b, pl = k("Concrete"), k("CorrodedMetal"), k("Brick"), k("Plaster")
    f, bk, l, r = wl = shell(W, D, H, P, "Concrete", {"f": [*[(8 + 16 * i, 6.2, 11.6, 12.4) for i in range(6)]], "b": [(8 + 16 * i, 11.6, 6, 2.8) for i in range(6)], "l": [], "r": [(7, 4, 4.4, 8)]}, "CorrodedMetal", "Brick", 1)
    for i in range(7): x = min(max(16 * i, .9), W - .9); f.beam(b if i in (0, 6) else pl, x, H / 2, .45, 1.8, H, .9); bx(c_, (x - W / 2, 0, P + H / 2), (1, D - 2, H)) if i in (2, 4) else None
    for i in range(6):
        x = -W / 2 + 8 + 16 * i; o, cl = (i in (1, 4)), .55; y = -D / 2 + (.4 if not o else -.2)
        f.beam(pl, 8 + 16 * i, 13.7, .1, 12.6, 1.8, .3); bx(c_, (x, -D / 2 - 3.4, -.35), (12.6, 7, 1.5)); box(c_, (x, -D / 2 - 7.6, -.25), (12.6, 2, .9), (.14, 0, 0))
        gate((x - 5.7, y, P), -2.2 if o else 0, 5.7, 12.2); gate((x + 5.7, y, P), math.pi + (2.3 if i == 4 else 1.9 if o else 0), 5.7, 12.2)
        box(k("Slate"), (x - 0, 2 if i in (1, 4) else 40, P + .03), (3.6, 15, .06)) if i in (1, 4) else None; [box(r_, (x + s * 2, 2, P + .12), (.4, 15.4, .3)) for s in (-1, 1)] if i in (1, 4) else None
    floor(W, D, P); slab(-W / 2, W / 2, -D / 2, D / 2, P + H + .7, .8); roof(k, W, D, P + H + .6, 1.2); fence((-W / 2 + 1, -D / 2 + 1), (W / 2 - 1, -D / 2 + 1), P + H + 1.8, 2.2, None, False)
    for i in range(7): x = -W / 2 + 16 * i; [bar(c_, (x, y, P + H - .6), (x, y + 6, P + H - .6), .9) for y in (-12, -6, 0, 6)]
    k2 = k; letters(k, "Fabric", "ТЯЖЕЛО В УЧЕНИИ — ЛЕГКО В БОЮ!", (-3, -D / 2 - .2, P + H + 2.6), 3.6, .4, 82)
    for x in range(-42, 40, 6): bar(r_, (x, -D / 2, P + H + 1.4), (x, -D / 2 + .2, P + H + 6), .22); bar(r_, (x, -D / 2 + .2, P + H + 5.6), (x, -D / 2 + 3, P + H + 1.6), .18)
    bar(r_, (-44, -D / 2 + .1, P + H + 2.8), (38, -D / 2 + .1, P + H + 2.8), .2); bar(r_, (-44, -D / 2 + .1, P + H + 5.4), (38, -D / 2 + .1, P + H + 5.4), .2)
    bx(b, (43, 2, P + H + 4), (4, 5, 7)); box(c_, (43, 2, P + H + 7.7), (4.8, 5.8, .4))
    k.done()

    # ------------------------------------------------------------ вышка: два яруса, марши внутри ствола
    rng = random.Random(3004); k = K("BaseTower"); g, m, d = k("CorrodedMetal"), k("Metal"), k("WoodPlanks"); S, Z1, Z2 = 5.6, 17.6, 35.2
    for sx in (-1, 1):
        for sy in (-1, 1): box(k("Concrete"), (sx * S, sy * S, .2), (2.4, 2.4, 1.8)); box(m, (sx * S, sy * S, (Z2 + 9) / 2), (.7, .7, Z2 + 9)); sol((sx * S, sy * S, (Z2 + 9) / 2), (.8, .8, Z2 + 9))
    for z0, z1 in ((1, 8.8), (8.8, Z1), (Z1, 26.4), (26.4, Z2)):
        for a, b_ in (((-S, -S), (S, -S)), ((S, -S), (S, S)), ((S, S), (-S, S)), ((-S, S), (-S, -S))):
            bar(m, (*a, z1), (*b_, z1), .5); lo = z0 + (3.6 if z0 in (1, Z1) else 0); 
            if not (z0 in (1, Z1) and a == (-S, S)): bar(g, (*a, z0), (*b_, z1), .32); bar(g, (*b_, z0), (*a, z1), .32)
    def clad(z0, z1, side):   # обшивка ствола досками и листом
        a, b_ = side; a, b_ = V(*a), V(*b_); L = (b_ - a).length; n_ = 9; u = (b_ - a) / L; o = V(u.y, -u.x) * .3; ang = math.atan2(u.y, u.x)
        for i in range(n_):
            if rng.random() < .1: continue
            c = a + u * (L * (i + .5) / n_) + o; hh = z1 - z0 - rng.uniform(0, .8); box(rng.choice((d, d, m)), (c.x, c.y, z0 + hh / 2), (L / n_ - .06, .16, hh), (0, 0, ang))
        c = (a + b_) / 2 + o; sol((c.x, c.y, (z0 + z1) / 2), (L, .3, z1 - z0), ang)
    for z0, z1 in ((4.6, 13.4), (22.4, 31)): [clad(z0, z1, q) for q in (((-S, -S), (S, -S)), ((S, -S), (S, S)), ((S, S), (-S, S)))]
    q = S - 2.1
    for z in (0, Z1):
        flight((-q - .2, -q, z + (.3 if z == 0 else 0)), (q, -q, z + 8.8), 3, k("DiamondPlate"), rails=(0, 1)); slab(q, S, -S, S, z + 8.8, .3, "DiamondPlate"); flight((q, q, z + 8.8), (-q - .2, q, z + Z1), 3, k("DiamondPlate"), rails=(0, 1))
    def deck_(R_, z, roof_):
        h0 = (-q - .2, q + .1, q - 1.6, q + 1.6)
        for a in ((-R_, h0[0], -R_, R_), (h0[1], R_, -R_, R_), (h0[0], h0[1], -R_, h0[2]), (h0[0], h0[1], h0[3], R_)): slab(*a, z, .5, "WoodPlanks")
        for s in (-1, 1): box(m, (0, s * R_, z - .4), (2 * R_ + .3, .4, .8)); box(m, (s * R_, 0, z - .4), (.4, 2 * R_ + .3, .8))
        for a, b_ in (((-R_, -R_), (R_, -R_)), ((R_, -R_), (R_, R_)), ((R_, R_), (-R_, R_)), ((-R_, R_), (-R_, -R_))): fence((a[0] * .98, a[1] * .98), (b_[0] * .98, b_[1] * .98), z, 3.4, m)
        for sx in (-1, 1):
            for sy in (-1, 1): bar(g, (sx * S, sy * S, z - 5), (sx * R_ * .95, sy * R_ * .95, z - .6), .4)
        fence((h0[1] + .1, h0[2]), (h0[0], h0[2]), z, 3.2, m) 
    deck_(9.6, Z1, 0); deck_(8, Z2, 1)
    for i in range(6): box(d, (-9.3, -7.5 + i * 3, Z1 + 1.6), (.16, 2.9, 2.6)); box(d, (-7 + i * 2.8, -9.3, Z1 + 1.6), (2.7, .16, 2.6))
    for s in (-1, 1): box(m, (0, s * 4.6, Z2 + 9.6), (19, 9.6, .16), (-s * .16, 0, 0)); [box(g, (x, s * 4.6, Z2 + 9.3), (.3, 9.4, .4), (-s * .16, 0, 0)) for x in (-8, 0, 8)]
    box(m, (0, 0, Z2 + 10.4), (19, 1.2, .2)); sol((0, 0, Z2 + 9.6), (19, 18.4, .6))
    lathe(m, (-6.6, -7, Z2 + 4), (-7.6, -8.4, Z2 + 3.8), ((0, .5), (.3, 1), (1, 1.1)), 12); lathe(k("Glass"), (-7.55, -8.33, Z2 + 3.81), (-7.65, -8.47, Z2 + 3.79), ((0, 1), (1, .95)), 12); bar(g, (-6.8, -7.2, Z2), (-6.8, -7.2, Z2 + 3.6), .3)
    k.done()

    k = K("BaseMast"); g = k("CorrodedMetal"); H = 40   # антенна на вышку
    w = lambda z: 1.6 * (1 - z / H * .72)
    for i in range(12):
        z0, z1 = H * i / 12, H * (i + 1) / 12; A = [V(sx * w(z0), sy * w(z0), z0) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; B = [V(sx * w(z1), sy * w(z1), z1) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for j in range(4): bar(g, A[j], B[j], .3); bar(g, A[j], B[(j + 1) % 4], .15); bar(g, B[j], B[(j + 1) % 4], .15)
    bar(g, (0, 0, H - 1), (0, 0, H + 6), .3)
    for i in range(8): a = i * math.tau / 8; bar(k("Metal"), (0, 0, H + 5), (math.cos(a) * 2.6, math.sin(a) * 2.6, H + 5.6), .14)
    for z in (14, 26): bar(k("Metal"), (-3.4, 0, z), (3.4, 0, z), .2); [bar(k("Metal"), (x, 0, z - 1.6), (x, 0, z + 1.6), .14) for x in (-3.2, -1.8, 1.8, 3.2)]
    sol((0, 0, 8), (3, 3, 16)); k.done()

    # ------------------------------------------------------------ КПП 20 x 15
    rng = random.Random(3005); k = K("BaseGuard"); W, D, P, H = 20, 15, 1.6, 10; pl, c_, r_ = k("Plaster"), k("Concrete"), k("CorrodedMetal")
    f, bk, l, r = wl = shell(W, D, H, P, "Plaster", {"f": [(15.4, 4.2, 4.6, 8.2), (6, 5.6, 5.4, 4)], "b": [(10, 6, 4, 3.4)], "r": [(7.5, 5.6, 5, 4)]}, "Metal", "Plaster", .8, live=.8)
    for w_ in wl: w_.beam(c_, w_.W / 2, -.1, .15, w_.W + .3, 2.8, .4); w_.beam(c_, w_.W / 2, H - .3, .3, w_.W + .7, .6, .7)
    wolf(k("Plastic"), l, 7.4, 6, 1.1); floor(W, D, P); slab(-9.4, 9.4, -7, 7, P + H + .3, .5)
    sheetroof(W, D, P + H + .4, P + H + 3, 1.6, .02); prism(k("Wood"), [(-9.9, P + H), (9.9, P + H), (9.9, P + H + 2.7), (-9.9, P + H + 2.7)], 7.2, 7.4)
    for s in (-1, 1): out(k("Wood"), [(s * 9.95, -7.5, P + H), (s * 9.95, 7.5, P + H), (s * 9.95, 7.5, P + H + 2.8), (s * 9.95, -7.5, P + H + .3)], (s, 0, 0)); out(k("Wood"), [(s * 9.8, -7.5, P + H), (s * 9.8, 7.5, P + H), (s * 9.8, 7.5, P + H + 2.8), (s * 9.8, -7.5, P + H + .3)], (-s, 0, 0))
    bx(c_, (5.4, -D / 2 - 1.8, P / 2 - 1), (6, 3.6, P + 2)); [bx(c_, (5.4, -D / 2 - 4.1 - i * 1, P - .35 - .5 * i - 1), (6, 1.1, .3 + 2)) for i in range(3)]
    for s in (-1, 1): a, b_ = V(5.4 + s * 2.8, -D / 2 - 3.4, P), V(5.4 + s * 2.8, -D / 2 - 6.6, .1); bar(r_, a, a + V(0, 0, 3.2), .2); bar(r_, b_, b_ + V(0, 0, 3.2), .2); bar(r_, a + V(0, 0, 3.2), b_ + V(0, 0, 3.2), .2); bar(r_, a + V(0, 0, 1.7), b_ + V(0, 0, 1.7), .16); bar(r_, a + V(0, 0, 3.2), a + V(0, 3.2, 3.2), .2); sol((a + b_) / 2 + V(0, 1.4, 1.8), (.25, 6.2, 3.4))
    box(k("WoodPlanks"), (-4, -5, P + 3), (7, 2.6, .25)); [bar(k("WoodPlanks"), (-4 + a, -5 + b_, P), (-4 + a, -5 + b_, P + 3), .3) for a in (-3.2, 3.2) for b_ in (-1, 1)]; sol((-4, -5, P + 1.6), (7, 2.6, 3.2)); box(k("Slate"), (-5, -5, P + 3.8), (1.8, 1, 1.4)); box(r_, (8.4, 4.4, P + 3), (1.8, 4, 6)); sol((8.4, 4.4, P + 3), (1.8, 4, 6))
    k.done()

    # ------------------------------------------------------------ забор: ребристая панель 12 x 9 с колючкой, столб слева; проломленный пролёт
    for name, broke in (("BaseFence", 0), ("BaseFenceTorn", 1)):
        rng = random.Random(3006 + broke); k = K(name); pl, c_ = k("Plaster"), k("Concrete"); box(c_, (0, 0, 3.8), (1, 1.3, 11.6)); box(c_, (6, 0, -.6), (11.6, .9, 2.8)); n_ = 9; w = 11 / n_
        for i in range(n_):
            x = .5 + w * (i + .5); hh = 8.4 if not broke else (8.4, 6.8, 5, 2.4, 1.2, 1.6, 3.8, 6.2, 8.4)[i]
            P_ = [(-w / 2, .22), (-w * .28, .22), (-w * .16, .5), (w * .16, .5), (w * .28, .22), (w / 2, .22)]
            for (a, y0), (b_, y1) in zip(P_, P_[1:]): out(pl, [(x + a, -y0, .8), (x + b_, -y1, .8), (x + b_, -y1, hh), (x + a, -y0, hh)], (0, -1, 0)); out(pl, [(x + a, y0, .8), (x + b_, y1, .8), (x + b_, y1, hh), (x + a, y0, hh)], (0, 1, 0)); out(pl, [(x + a, -y0, hh), (x + b_, -y1, hh), (x + b_, y1, hh), (x + a, y0, hh)], (0, 0, 1))
            if broke and i in range(1, 8): [bar(k("CorrodedMetal"), (x + q, 0, hh - .2), (x + q + rng.uniform(-.4, .4), rng.uniform(-.4, .4), hh + rng.uniform(.5, 1.6)), .1) for q in (-.3, .3)]
        if not broke:
            box(c_, (6, 0, 8.7), (11.4, 1.1, .7)); barbed(0, 12, -.5, 10.2); [bar(k("CorrodedMetal"), (x, 0, 9), (x, -1.4, 11.4), .2) for x in (0, 6)]; sol((6, 0, 4.2), (12, 1, 9.8)); sol((6, -.6, 10.4), (12, .4, 2.8))
        else: sol((1.6, 0, 3.6), (3.2, 1, 8)); sol((10.6, 0, 3.6), (2.8, 1, 8)); sol((6, 0, .4), (7, .9, 2.4)); rubble((pl, c_), 6, -2.6, 3.4, 26)
        k.done()
    k = K("BasePost"); box(k("Plaster"), (0, 0, 4), (2.2, 2.2, 10)); box(k("Concrete"), (0, 0, 9.2), (2.7, 2.7, .5)); [box(k("CorrodedMetal"), (0, 0, z), (2.36, 2.36, .7)) for z in (2.4, 5.4, 7.9)]; sol((0, 0, 4), (2.2, 2.2, 10)); k.done()   # столб ворот
    k = K("BaseStop"); m = k("CorrodedMetal"); P_ = [(math.cos(math.pi / 8 + i * math.pi / 4) * 1.7, math.sin(math.pi / 8 + i * math.pi / 4) * 1.7) for i in range(8)]; prism(k("Fabric"), P_, -.1, .08); prism(k("Plaster"), [(x * 1.08, z * 1.08) for x, z in P_], -.05, .05); letters(k, "Plaster", "СТОП", (0, -.16, -.55), 1.1, .1, 2.6); bar(m, (0, .1, 1.6), (0, .1, 2.6), .16); bar(m, (-.4, .1, 2.6), (6, .1, 2.6), .26); k.done()   # знак на вылете, крепится справа
    # ------------------------------------------------------------ прожекторная мачта
    k = K("BaseLamp"); lathe(k("Concrete"), (0, 0, -1), (0, 0, 24), ((0, 1), (.04, 1), (.05, .8), (1, .55)), 12); m = k("CorrodedMetal"); sol((0, 0, 11), (1.6, 1.6, 24))
    for y in (-1.5, 1.5): bar(m, (-3.4, y, 24), (3.4, y, 24), .28); bar(m, (-3.4, y, 26.4), (3.4, y, 26.4), .22); [bar(m, (x, y, 24), (x, y, 26.4), .2) for x in (-3.4, 0, 3.4)]
    [bar(m, (x, -1.5, 24), (x, 1.5, 24), .24) for x in (-3.4, 0, 3.4)]; box(k("DiamondPlate"), (0, 0, 24.1), (6.8, 3, .14)); [box(m, (s * .8, 0, 1 + i * 1.5), (.7, .16, .16)) for i in range(15) for s in (1,)]
    for i, x in enumerate((-2.9, -1, 1, 2.9)):
        for s in (-1, 1): a = V(x, s * 1.5, 26.9); lathe(k("Metal"), a, a + V(0, s * 1.1, -.35), ((0, .35), (.35, .8), (1, .95)), 12); lathe(k("Glass"), a + V(0, s * 1.08, -.34), a + V(0, s * 1.14, -.36), ((0, .86), (1, .8)), 12)
    k.done()

    # ------------------------------------------------------------ выгоревшее здание 46 x 26
    rng = random.Random(3007); k = K("BaseRuin"); W, D, P = 46, 26, 1.4; b, c_, m, r_, wd = k("Brick"), k("Concrete"), k("Metal"), k("CorrodedMetal"), k("Wood")
    bx(c_, (0, 0, P / 2 - 1.2), (W + 1, D + 1, P + 2.4)); box(k("Plastic"), (0, -D / 2 - .55, P - .5), (W + 1.2, .2, 1.2))
    def rag(o, u, n_, L, prof):   # стена с рваным верхом: prof — высоты через 2
        u, n_ = V(*u), V(*n_); ang = math.atan2(u.y, u.x)
        for i in range(int(L / 2)):
            t = i * 2 + 1; h = prof(t); door = prof(t, 1)
            if door and h > 6: q = V(*o) + u * t; box(b, q + V(0, 0, 8 + (h - 8) / 2 if h > 8 else 7), (2.02, .9, max(.6, h - 8)), (0, 0, ang)); lo = 2.6; box(b, q + V(0, 0, lo / 2), (2.02, .9, lo), (0, 0, ang)); sol(q + V(0, 0, lo / 2), (2, .9, lo), ang); continue
            if h > .3: q = V(*o) + u * t; box(b, q + V(0, 0, h / 2), (2.02, .9, h), (0, 0, ang)); sol(q + V(0, 0, h / 2), (2, .9, h), ang); [box(b, q + u * rng.uniform(-.8, .8) + V(0, 0, h + .2), (rng.uniform(.5, 1), .8, .5), (0, 0, ang)) for _ in range(2)]
    N = [rng.uniform(-1.2, 1.2) for _ in range(60)]
    rag((-W / 2, -D / 2, P), (1, 0, 0), (0, -1, 0), W, lambda t, d=0: ((t % 9) in (4, 5, 3) if d else (9 if t < 20 else max(.8, 9 - (t - 20) * .7) if t < 32 else 2.4) + N[int(t) % 60] * .6))
    rag((W / 2, D / 2, P), (-1, 0, 0), (0, 1, 0), W, lambda t, d=0: ((t % 9) in (4, 5, 3) if d else 10 - (3 if 14 < t < 24 else 0) + N[int(t + 7) % 60] * .5))
    rag((-W / 2, D / 2, P), (0, -1, 0), (-1, 0, 0), D, lambda t, d=0: (0 if d else 10 if t < 18 else 8)); rag((W / 2, -D / 2, P), (0, 1, 0), (1, 0, 0), D, lambda t, d=0: (0 if d else (0 if 9 < t < 16 else 4 + t * .22)))
    for i, x in enumerate((-18, -9, 0, 9, 18)):   # колонны и фермы: дальние стоят, ближние рухнули
        for y in (-8, 8): hh = 9.6 if y > 0 or i < 2 else (3.4, 2, 5)[i - 2]; bx(c_, (x, y, P + hh / 2), (1.3, 1.3, hh))
        fall = i >= 2; z0, z1 = P + 9.8, P + (9.8 if not fall else 1.6); A, B = V(x, 11, z0), V(x + (2 if fall else 0), -11, z1); T = lambda t: A.lerp(B, t) + V(0, 0, 3.4 * (1 - abs(2 * t - 1)))
        bar(r_, A, B, .5); [bar(r_, T(j / 6), T((j + 1) / 6), .45) for j in range(6)]; [bar(r_, A.lerp(B, j / 6), T(j / 6), .25) for j in range(1, 6)]; [bar(r_, A.lerp(B, j / 6), T((j + 1) / 6), .2) for j in range(5)]
    for i in range(46): x, y = rng.uniform(-W / 2, W / 2), rng.uniform(-11, 11); fall = x > -4; low = P + 1.6 + (y + 11) / 22 * 8.2; z = low + 3.4 * (1 - abs(y) / 11) + .4 if fall else P + 10.2 + 3.4 * (1 - abs(y) / 11); box(m, (x, y, z), (3.4, 5.4, .12), ((-.3 if y > 0 else .3) + (.36 if fall else 0), rng.uniform(-.06, .06) if fall else 0, rng.uniform(-.12, .12) if fall else 0))
    rubble((b, c_, wd), 10, -4, 11, 90, P, 2.6); rubble((b, c_), 12, -D / 2 - 3, 6, 40); [bar(wd, (rng.uniform(-6, 20), rng.uniform(-9, 4), P + rng.uniform(.3, 1)), (rng.uniform(-6, 20), rng.uniform(-9, 4), P + rng.uniform(1, 4)), .5) for _ in range(9)]
    sol((10, -4, P + .6), (12, 9, 1.6)); k.done()

    # ------------------------------------------------------------ техника. camo: грани дробятся, пятна по шуму
    def camo(mats, seed):
        class C_:
            def face(s, pts, uv):
                pts = [Vector(p) for p in pts]
                if len(pts) == 3: pts = pts + [pts[2]]
                if len(pts) != 4: mats[0].face(pts, uv); return
                A, B, C, D_ = pts; nu = max(1, min(14, round(max((B - A).length, (C - D_).length) / .7))); nv = max(1, min(14, round(max((D_ - A).length, (C - B).length) / .7))); G = lambda u, v: A.lerp(B, u).lerp(D_.lerp(C, u), v)
                for i in range(nu):
                    for j in range(nv):
                        q = [G(i / nu, j / nv), G((i + 1) / nu, j / nv), G((i + 1) / nu, (j + 1) / nv), G(i / nu, (j + 1) / nv)]; c = (q[0] + q[2]) / 2; t = mnoise.noise((c * .32 + V(seed, seed * .7, 0)).to_3d()); q2 = [p for n_, p in enumerate(q) if all((p - o).length > 1e-4 for o in q[:n_])]
                        if len(q2) > 2: mats[1 if t > .16 else 2 if t < -.2 else 0].face(q2, [(0, 0)] * len(q2))
        return C_()
    k = K("BaseTank"); a_ = camo((k("Metal"), k("Fabric"), k("Plaster")), 3); r_, t_ = k("CorrodedMetal"), k("Rubber")   # нос в -X
    L_ = [(-9.6, 2.2), (-8, 1), (7.6, 1), (9, 2.4), (8.8, 4), (-6.6, 4.3)]
    for y0, y1 in ((-3.1, 3.1),): prism(a_, L_, y0, y1)
    prism(a_, [(-6.4, 4.3), (-9.2, 2.9), (-9.4, 3.3), (-6.8, 4.75), (8.8, 4.75), (8.9, 4.2)], -5.1, -2.9) ; prism(a_, [(-6.4, 4.3), (-9.2, 2.9), (-9.4, 3.3), (-6.8, 4.75), (8.8, 4.75), (8.9, 4.2)], 2.9, 5.1)
    box(a_, (1.2, 0, 4.6), (15.4, 9.6, .7))
    for s in (-1, 1):
        T = [(-8.2, 1.5), (-8.7, 2.5), (-8, 3.6), (7.4, 3.8), (8.6, 2.9), (8.1, 1.7), (6.6, .1), (-6.4, .1)]; prism(t_, T, s * 4.05 - .85, s * 4.05 + .85)
        for i in range(6): wheel(k("Metal"), (-5.6 + i * 2.35, s * 4.6, 1.15), (0, 1, 0), 1.06, 1, r_)
        for x, z in ((-7.6, 2.5), (7.6, 2.7)): wheel(k("Metal"), (x, s * 4.6, z), (0, 1, 0), .85, 1, r_)
        for (ax, az), (bx_, bz) in zip(T, T[1:] + T[:1]):
            n_ = max(1, round(math.hypot(bx_ - ax, bz - az) / .75))
            for i in range(n_): u = (i + .5) / n_; box(r_, (ax + (bx_ - ax) * u, s * 4.05, az + (bz - az) * u), (.42, 1.86, .24), (0, -math.atan2(bz - az, bx_ - ax), 0))
        for x in (-3, 1, 5): box(a_, (x, s * 4.6, 5.3), (3.4, 1.2, .8))
    lathe(a_, (.4, 0, 4.8), (.4, 0, 7.3), ((0, 3.9), (.35, 3.95), (.75, 3), (1, 1.9)), 18); lathe(a_, (1.2, -1.5, 7), (1.2, -1.5, 8), ((0, 1.1), (.8, 1.05), (1, .8)), 12); lathe(a_, (.8, 1.5, 6.9), (.8, 1.5, 7.6), ((0, .9), (1, .8)), 12); bar(r_, (1.2, -1.5, 8.3), (-2.2, -1.5, 8.5), .26); box(r_, (1.4, -1.5, 8.3), (1.4, .4, .5))
    lathe(a_, (-2.8, 0, 6), (-13.8, 0, 6.6), ((0, .8), (.12, .5), (.45, .42), (.46, .62), (.6, .62), (.61, .4), (1, .36)), 12); cyl(k("Slate"), (-13.75, 0, 6.6), (-13.86, 0, 6.605), .24, 10)
    for y in (-2, 2): cyl(a_, (9.6, y - 1.7, 4.6), (9.6, y + 1.7, 4.6), .85, 12)
    box(a_, (-8.3, 0, 3.75), (1.5, 4, .2), (0, -.62, 0)); [lathe(k("Glass"), (-8.1, s * 2.5, 4), (-8.5, s * 2.5, 4.05), ((0, .3), (1, .34)), 10) for s in (-1, 1)]; [bar(k("Metal"), (3 + s * .4, 2.6, 6), (3.6 + s * .4, 2.6, 15), .07) for s in (0,)]; box(a_, (4.4, 0, 5.9), (2.6, 5.4, 1.4)); sol((0, 0, 2.6), (18.4, 10, 5.2)); sol((.4, 0, 6.2), (7.4, 7.4, 2.8)); sol((-8.6, 0, 6.3), (10.6, 1, 1)); k.done()

    def car(name, van):
        k = K(name); return k
    k = K("BaseUaz"); m, t_, gl, r_, fb = k("Metal"), k("Rubber"), k("Glass"), k("CorrodedMetal"), k("Fabric")   # УАЗ-469 с тентом, нос в -Y
    def prism_x(m_, pts, x0, x1):
        n_ = len(pts); cy, cz = sum(p[0] for p in pts) / n_, sum(p[1] for p in pts) / n_; out(m_, [(x1, y, z) for y, z in pts], (1, 0, 0)); out(m_, [(x0, y, z) for y, z in pts], (-1, 0, 0))
        for (ay, az), (by, bz) in zip(pts, pts[1:] + pts[:1]): out(m_, [(x0, ay, az), (x0, by, bz), (x1, by, bz), (x1, ay, az)], (0, (ay + by) / 2 - cy, (az + bz) / 2 - cz))
    prism_x(m, [(-5.4, 1.5), (5, 1.5), (5.2, 3.9), (-1.2, 3.9), (-5, 3.75), (-5.4, 3.2)], -2.15, 2.15); prism_x(fb, [(-1.2, 3.9), (5.1, 3.9), (4.9, 6.1), (3, 6.45), (-.5, 6.3)], -2.05, 2.05)
    box(gl, (0, -.92, 5.05), (3.7, .1, 1.7), (-.28, 0, 0)); [box(gl, (s * 2.08, y, 5.1), (.06, 1.9, 1.3)) for s in (-1, 1) for y in (.6, 3)]; [box(m, (s * 2.1, -.95 + 0, 5), (.16, .22, 2.4), (-.28, 0, 0)) for s in (-1, 1)]; box(m, (0, -.45, 6.2), (4.2, .2, .2))
    box(r_, (0, -5.6, 1.7), (4.9, .35, .6)); box(r_, (0, 5.3, 1.7), (4.6, .3, .5)); [box(k("Slate"), (-1 + i * .33, -5.42, 2.9), (.16, .06, .9)) for i in range(7)]
    for s in (-1, 1):
        lathe(gl, (s * 1.6, -5.3, 2.95), (s * 1.6, -5.48, 2.95), ((0, .42), (1, .4)), 12); lathe(m, (s * 1.6, -5.2, 2.95), (s * 1.6, -5.44, 2.95), ((0, .52), (1, .5)), 12); [box(m, (s * 2.35, y, 2.9), (.7, 2.6, .16)) for y in (-3.6, 3.2)]; [box(m, (s * 2.35, y + q * 1.35, 2.5), (.7, .14, 1), (q * .5, 0, 0)) for y in (-3.6, 3.2) for q in (-1, 1)]; [box(r_, (s * 2.18, y, 3.4), (.06, .5, .12)) for y in (.9, 2.9)]; [box(k("Slate"), (s * 2.17, y, 2.7), (.03, .06, 2.2)) for y in (-.6, 1.6, 3.4)]
        for y in (-3.6, 3.2): wheel(t_, (s * 2.1, y, 1.25), (1, 0, 0), 1.25, .9, r_, 16)
    wheel(t_, (0, 5.6, 3.2), (0, 1, 0), 1.2, .8, r_, 16); sol((0, -.1, 2.7), (4.8, 11, 2.6)); sol((0, 2, 5.1), (4.3, 6, 2.6)); k.done()

    k = K("BaseVan"); m, t_, gl, r_, w_ = k("Metal"), k("Rubber"), k("Glass"), k("CorrodedMetal"), k("Plaster")   # «буханка», нос в -Y
    S_ = [(-2.35, 1.3), (-2.4, 3.6), (-2.2, 5.6), (-1.6, 6.3), (1.6, 6.3), (2.2, 5.6), (2.4, 3.6), (2.35, 1.3)]; sec = lambda y, q, dz=0: [V(x * q, y, 1.3 + (z - 1.3) * (q * .5 + .5) + dz) for x, z in S_[::-1]]
    loft(w_, [sec(-6, .86), sec(-5.4, .97), sec(-4.4, 1), sec(5.4, 1), sec(5.9, .95)])
    for s in (-1, 1):
        [box(gl, (s * 2.34, y, 4.7), (.1, 1.7, 1.3), (0, -s * .1, 0)) for y in (-3.6, -.9, 1.6, 4)]; [box(k("Slate"), (s * 2.4, y, 3.4), (.05, .07, 3.6)) for y in (-4.7, -2.4, .2)]; box(m, (s * 2.42, .4, 3.3), (.05, 11, .14)); lathe(gl, (s * 1.5, -5.7, 3), (s * 1.5, -6.05, 3), ((0, .46), (1, .42)), 12); lathe(m, (s * 1.5, -5.7, 3), (s * 1.5, -6, 3), ((0, .6), (1, .56)), 12)
        for y in (-3.7, 3.4): wheel(t_, (s * 2.05, y, 1.2), (1, 0, 0), 1.2, .85, r_, 16); box(k("Slate"), (s * 2.42, y, 1.9), (.06, 2.9, 1.5))
        [box(r_, (s * 2.42, rng.uniform(-5, 5), rng.uniform(1.6, 3)), (.05, rng.uniform(.4, 1.4), rng.uniform(.3, .8))) for _ in range(6)]
    for s in (-1, 1): box(gl, (s * .86, -6.0, 4.6), (1.6, .1, 1.25))
    box(m, (0, -6.2, 1.5), (4.8, .35, .6)); box(m, (0, 6.05, 1.5), (4.6, .3, .5)); [box(k("Slate"), (-.9 + i * .3, -6.02, 2.7), (.14, .06, .6)) for i in range(7)]; [box(gl, (s * 1.05, 5.9, 4.6), (1.5, .1, 1.2)) for s in (-1, 1)]; box(k("Slate"), (0, 5.9, 3.6), (.06, .08, 3.8)); sol((0, 0, 3.6), (4.9, 12.2, 5.4)); k.done()

    # ------------------------------------------------------------ железная дорога: звено пути 24, тепловоз, крытый вагон, платформа, портал
    k = K("BaseTrack"); g = k("Ground"); prism(g, [(-4.6, -.6), (4.6, -.6), (3.4, .35), (-3.4, .35)], -12, 12); [box(k("WoodPlanks"), (rng.uniform(-.1, .1), -11.4 + i * 1.72, .5), (7.4, .8, .5), (0, 0, rng.uniform(-.03, .03))) for i in range(14)]
    for s in (-1, 1): box(k("CorrodedMetal"), (s * 2.35, 0, .82), (.7, 24, .16)); box(k("CorrodedMetal"), (s * 2.35, 0, 1.05), (.2, 24, .4)); box(k("Metal"), (s * 2.35, 0, 1.32), (.42, 24, .2))
    sol((0, 0, .1), (7.4, 24, 1.3)); [sol((s * 2.35, 0, 1), (.4, 24, .8)) for s in (-1, 1)]; k.done()
    def bogie(y, m, r_):
        for dy in (-2.2, 2.2):
            for s in (-1, 1): lathe(m, (s * 2.35 - .3, y + dy, 1.42 + 1.35), (s * 2.35 + .3, y + dy, 1.42 + 1.35), ((0, 1.35), (.5, 1.35), (.5, 1.5), (.7, 1.5), (.7, .6), (1, .6)), 16)
            cyl(m, (-2.2, y + dy, 2.77), (2.2, y + dy, 2.77), .3, 8)
        for s in (-1, 1): box(r_, (s * 3.1, y, 2.9), (.5, 6.6, .9)); [box(r_, (s * 3.2, y + q, 3.4), (.7, 1, 1.6)) for q in (-2.2, 2.2)]; [cyl(r_, (s * 3.2, y + q, 3), (s * 3.2, y + q, 4.4), .4, 8) for q in (-.7, .7)]
        box(r_, (0, y, 3.2), (5.6, 1.6, 1.2))
    k = K("BaseLoco"); gr, y_, r_, m, gl = k("Metal"), k("Plastic"), k("CorrodedMetal"), k("Slate"), k("Glass"); bogie(-12, m, r_); bogie(12, m, r_)   # маневровый тепловоз, кабина у +Y
    box(r_, (0, 0, 4.9), (8.4, 38, .9)); box(gr, (0, -6.5, 8.6), (5.6, 23, 6.4)); loft(gr, [[V(x, y, z) for x, z in ((-2.8, 11.8), (-2, 12.6), (2, 12.6), (2.8, 11.8))][::-1] for y in (-18, 5)]); box(y_, (0, -6.5, 6.6), (5.75, 23.1, .5)); box(y_, (0, -18.08, 8.6), (3.4, .06, 1)); 
    for i in range(6):
        for s in (-1, 1): box(m, (s * 2.84, -16 + i * 3.6, 9.2), (.08, 2.7, 3.4)); [box(gr, (s * 2.9, -16 + i * 3.6, 7.9 + q * .5), (.08, 2.6, .12)) for q in range(6)]
    f, bk, l, r = wl = walls(k, 7.8, 9, 9.6, 5.35, "Metal", 0, 11); 
    for w_ in wl: [w_.hole(w_.W * q, 6.3, w_.W * .36, 2.8, "window", .3) for q in (.27, .73)]; w_.done(); w_.beam(y_, w_.W / 2, 1.4, .05, w_.W + .05, .5, .1)
    box(gr, (0, 11, 15.2), (8.6, 10.4, .5)); [box(r_, (0, s * 19.2, 3.6), (8.2, .5, 2.4)) for s in (-1, 1)]; [lathe(r_, (x, s * 19.4, 4.2), (x, s * 20.6, 4.2), ((0, .4), (.7, .4), (.7, .9), (1, .85)), 12) for s in (-1, 1) for x in (-2.4, 2.4)]
    for s in (-1, 1): fence((s * 4, -18.6), (s * 4, 6.2), 5.35, 3.2, y_, False); fence((-4, s * 18.6), (4, s * 18.6), 5.35, 3.2, y_, False); lathe(gl, (s * 1.7, -18.05, 11), (s * 1.7, -18.3, 11), ((0, .6), (1, .55)), 12); [box(r_, (s * 4, q, 2.6 + j), (.9, 1.8, .16)) for q in (-17.6, 17.6) for j in (0, 1.2)]
    lathe(r_, (0, -4, 12.4), (0, -4, 14), ((0, .8), (1, .7)), 12); lathe(r_, (0, -11, 12.4), (0, -11, 13), ((0, 1.7), (1, 1.7)), 16); [box(r_, (rng.choice((-1, 1)) * 2.86, rng.uniform(-17, 4), rng.uniform(6, 11)), (.06, rng.uniform(.6, 2.4), rng.uniform(.4, 1.6))) for _ in range(16)]
    sol((0, 0, 3.2), (8.4, 38.4, 4.4)); sol((0, -6.5, 9), (5.8, 23, 7.4)); sol((0, 11, 10.2), (7.8, 9, 10)); k.done()
    k = K("BaseWagon"); b, r_, m = k("CorrodedMetal"), k("Metal"), k("Slate"); bogie(-10, m, r_); bogie(10, m, r_); box(r_, (0, 0, 4.9), (8, 33, .8)); W_ = 32.4   # крытый вагон, белёсая крыша дугой
    for s in (-1, 1):
        for i in range(11): y = -W_ / 2 + W_ * (i + .5) / 11; (box(b, (s * 3.8, y, 9.2), (.3, W_ / 11 - .06, 7.8)) if i not in (5,) or s < 0 else None); box(r_, (s * 3.98, y + W_ / 22, 9.2), (.3, .3, 7.8))
        box(b, (0, s * W_ / 2, 9.2), (7.9, .3, 7.8)); [box(r_, (x, s * (W_ / 2 + .2), 9.2), (.3, .3, 7.8)) for x in (-3.6, -1.2, 1.2, 3.6)]; box(r_, (s * 4, 0, 13), (.3, W_ + .4, .4)); box(r_, (s * 4, 0, 5.5), (.3, W_ + .4, .4))
        [lathe(m, (x, s * 16.4, 4.2), (x, s * 17.8, 4.2), ((0, .4), (.7, .4), (.7, .9), (1, .85)), 12) for x in (-2.4, 2.4)]
    box(b, (4.2, 4.2, 9.2), (.25, 3.6, 7.6)); A = [(math.cos(math.pi * i / 10) * -4.3, 13 + math.sin(math.pi * i / 10) * 1.9) for i in range(11)]; pl = k("Plaster")
    for (ax, az), (bx_, bz) in zip(A, A[1:]): out(pl, [(ax, -16.6, az), (bx_, -16.6, bz), (bx_, 16.6, bz), (ax, 16.6, az)], (0, 0, 1)); out(pl, [(ax, -16.4, az - .15), (bx_, -16.4, bz - .15), (bx_, 16.4, bz - .15), (ax, 16.4, az - .15)], (0, 0, -1))
    for s in (-1, 1): out(b, [(x, s * 16.3, z) for x, z in A], (0, s, 0)); out(b, [(x, s * 16.1, z) for x, z in A], (0, -s, 0))
    for i in range(12): y = -16 + i * 2.9; [bar(r_, (A[j][0], y, A[j][1] + .05), (A[j + 1][0], y, A[j + 1][1] + .05), .16) for j in range(10)]
    box(k("WoodPlanks"), (0, 0, 5.42), (7.4, 32, .2)); sol((0, 0, 3.4), (8, 33.4, 4)); sol((0, 0, 5), (7.6, 32.4, 1)); sol((-3.8, 0, 9.4), (.4, 32.4, 8)); [sol((3.8, s * 9.1, 9.4), (.4, 14, 8)) for s in (-1, 1)]; [sol((0, s * 16.2, 9.4), (7.8, .4, 8)) for s in (-1, 1)]; sol((0, 0, 14), (8, 33, 1.4)); k.done()
    rng = random.Random(3010); k = K("BasePlatform"); c_, g, m = k("Concrete"), k("CorrodedMetal"), k("Metal"); L = 72   # грузовая платформа вдоль Y, кромка к путям в -X
    bx(c_, (0, 0, 1.4), (12, L, 5.6)); box(k("Plaster"), (-5.6, 0, 4.24), (.7, L, .06)); [box(g, (-6.08, y, 2.6), (.2, .5, 2.4)) for y in range(-34, 35, 4)]
    for i in range(6): bx(c_, (0, -L / 2 - .6 - i * 1.15, 3.5 - i * .68 - 1.6), (8, 1.2, .68 + 3.2 - 1.2))
    for y in range(-30, 31, 12):
        for x in (-3.6, 4.4): box(m, (x, y, 10), (.7, .7, 11.6)); sol((x, y, 10), (.8, .8, 11.6)); box(c_, (x, y, 4.6), (1.6, 1.6, .8)); bar(g, (x, y, 13), (x + (-3 if x < 0 else 2), y, 15.6), .3)
        bar(m, (-8, y, 15.8), (7, y, 16.6), .6); bar(g, (-7, y, 14.9), (6, y, 14.9), .3); [bar(g, (-7 + i * 2.6, y, 14.9), (-7 + i * 2.6 + 1.3, y, 16), .2) for i in range(5)]
    for i in range(24):
        if rng.random() > .1: box(m, (-.5, -34.5 + i * 3, 16.6 + (i % 2) * .06), (16.4, 3.1, .12), (0, -.053, 0))
    [box(g, (x, 0, 16.2 + x * .053), (.4, L, .4)) for x in (-7.4, -.5, 6.4)]; sol((-.5, 0, 16.5), (16.4, L, .5)); fence((5.7, -L / 2 + 1), (5.7, L / 2 - 1), 4.2)
    k.done()
    k = K("BasePortal"); c_, pl, sl = k("Concrete"), k("Plaster"), k("Slate"); R_, H_, DP = 12, 3.4, 26   # портал на два пути, проём в -Y, тоннель глухой
    A = [(-R_, -1)] + [(-R_ * math.cos(math.pi * i / 16), H_ + R_ * math.sin(math.pi * i / 16)) for i in range(17)] + [(R_, -1)]
    for (ax, az), (bx_, bz) in zip(A, A[1:]):
        out(c_, [(ax, 0, az), (bx_, 0, bz), (bx_ * 1.0, 0, 22), (ax * 1.0, 0, 22)] if abs(ax - bx_) > .01 else [(ax, 0, az), (ax + (-.01), 0, az), (ax, 0, bz)], (0, -1, 0)) if abs(ax - bx_) > .01 else None
        mx, mz = (ax + bx_) / 2, (az + bz) / 2; out(c_, [(ax, 0, az), (bx_, 0, bz), (bx_, DP, bz), (ax, DP, az)], (-mx, 0, H_ - mz + .01)); q = 1.1; out(pl, [(ax, -.5, az), (bx_, -.5, bz), (bx_ * q, -.5, H_ + (bz - H_) * q), (ax * q, -.5, H_ + (az - H_) * q)], (0, -1, 0)); out(pl, [(ax * q, -.5, H_ + (az - H_) * q), (bx_ * q, -.5, H_ + (bz - H_) * q), (bx_ * q, .1, H_ + (bz - H_) * q), (ax * q, .1, H_ + (az - H_) * q)], (mx, 0, mz - H_ + .01)); out(pl, [(ax, -.5, az), (bx_, -.5, bz), (bx_, 0, bz), (ax, 0, az)], (-mx, 0, H_ - mz + .01))
    for s in (-1, 1): bx(c_, (s * 17, 1.4, 10.4), (10, 2.8, 23)); bx(c_, (s * 22.6, -2.4, 9), (2.6, 9, 20)); box(pl, (s * 22.6, -2.4, 19.2), (3.2, 9.6, .6)); sol((s * (R_ + .5), DP / 2, 7), (1, DP, 17)); [box(k("CorrodedMetal"), (s * 11.6, 1 + i * 4, 9), (.3, 4.1, .3)) for i in range(6)]
    box(c_, (0, 1.4, 20.6), (25, 2.8, 3)); box(pl, (0, .9, 22.3), (47, 4.4, .8)); sol((0, 1.4, 20.6), (25, 2.8, 3)); sol((0, DP / 2, 16.6), (24, DP, 2)); out(sl, [(-R_, DP, -1), (R_, DP, -1), (R_, DP, 16), (-R_, DP, 16)], (0, -1, 0)); sol((0, DP, 7), (24, 1, 18)); letters(k, "Plaster", "1967", (0, -.15, 19.6), 1.8, .3)
    g = k("Ground"); X_ = [-R_ + i * 2 for i in range(13)]; zz = lambda x, y: max(-.6, (y - DP + 15) * .95 + 1.3 * mnoise.noise(V(x * .3, y * .3, 2))); Y_ = [DP - 16 + j * 2 for j in range(9)]
    for x0, x1 in zip(X_, X_[1:]):
        for y0, y1 in zip(Y_, Y_[1:]): q = [V(x, y, zz(x, y)) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]; g.face(q, Q)
    for _ in range(80): x, y = rng.uniform(-10, 10), rng.uniform(DP - 15, DP - 1); box(rng.choice((c_, g)), (x, y, zz(x, y) + .1), (rng.uniform(.6, 2.2), rng.uniform(.5, 1.6), rng.uniform(.5, 1.4)), [rng.uniform(-.6, .6) for _ in range(3)])
    [sol((0, DP - 14 + i * 2, (i * 2 + 1) * .95 / 2 - .4), (23, 2, (i * 2 + 1) * .95)) for i in range(7)]; k.done()

    # ------------------------------------------------------------ мелочь двора
    rng = random.Random(3020); k = K("BaseNet"); g, fb = k("CorrodedMetal"), k("Fabric"); W, D = 34, 18   # маскировочная сеть на столбах
    z_ = lambda x, y: 10.4 - 1.5 * math.sin(math.pi * (x / W + .5) * 2.0) ** 2 * math.sin(math.pi * (y / D + .5)) + .35 * mnoise.noise(V(x * .4, y * .4, 0))
    for x in (-17, 0, 17):
        for y in (-9, 9): bar(g, (x, y, -1), (x, y, 10.6), .4); sol((x, y, 5), (.5, .5, 11))
    for i in range(38):
        for j in range(20):
            x0, y0 = -17 + i * W / 38, -9 + j * D / 20; x1, y1 = x0 + W / 38, y0 + D / 20; v = mnoise.noise(V(x0 * .55, y0 * .55, 5))
            if v < -.12: continue
            q = [V(a, b_, z_(a, b_) + rng.uniform(-.06, .06)) for a, b_ in ((x0 - .1, y0 - .1), (x1 + .1, y0 - .1), (x1 + .1, y1 + .1), (x0 - .1, y1 + .1))]; m_ = fb if v > .1 else k("Plastic"); m_.face(q, Q); m_.face([p - V(0, 0, .03) for p in q[::-1]], Q)
    for i in range(13): x = -17 + i * W / 12; Y = [-9 + j * 3 for j in range(7)]; [bar(k("Rubber"), (x, a, z_(x, a) - .05), (x, b_, z_(x, b_) - .05), .05) for a, b_ in zip(Y, Y[1:])]
    for i in range(30):   # свисающий край
        x0 = -17 + i * W / 30; hh = rng.uniform(1.4, 5); w = W / 30
        if rng.random() < .75: q = [V(x0, 9.1, 10.3), V(x0 + w, 9.1, 10.3), V(x0 + w * .9, 9.5, 10.3 - hh), V(x0 + w * .2, 9.5, 10.3 - hh * .8)]; m_ = rng.choice((fb, k("Plastic"))); m_.face(q, Q); m_.face([p + V(0, .03, 0) for p in q[::-1]], Q)
    k.done()
    k = K("BaseSign"); g = k("CorrodedMetal"); bar(g, (0, 0, -1), (0, 0, 13), .5); sol((0, 0, 6), (.6, .6, 13))
    for z, t_, w, a in ((11.4, "ГАРАЖ", 6.4, .25), (8.2, "СТО", 4.2, -.12)): R = Matrix.Rotation(a, 4, "Z"); s_ = len(k.m.get("Plaster", Mesh()).v) if "Plaster" in k.m else 0; box(k("Metal"), (0, -.3, z), (w, .14, 2.2)); letters(k, "Plaster", t_, (0, -.42, z - .6), 1.3, .08, w - 1)
    k.done()
    k = K("BaseRamp"); c_, g = k("WoodPlanks"), k("CorrodedMetal")   # эстакада: два колейных моста
    for s in (-1, 1):
        for i in range(5): h = .7 * (i + 1); sol((s * 2, -9.5 + i * 1.5, h - .4), (1.7, 1.55, .8))
        box(c_, (s * 2, -6.3, 1.78), (1.7, 8.75, .3), (.436, 0, 0)); box(c_, (s * 2, 2.4, 3.6), (1.7, 9.6, .3)); sol((s * 2, 2.4, 3.4), (1.7, 9.6, .7)); [bar(g, (s * 2 + q * .7, y, -.5), (s * 2 + q * .7, y, 3.5), .35) for y in (-2, 2.4, 7) for q in (-1, 1)]; bar(g, (s * 2, -2, .3), (s * 2, 7, 3.4), .2)
    [bar(g, (-2, y, 3.2), (2, y, 3.2), .25) for y in (-2, 2.4, 7)]; k.done()
    k = K("BaseSlabs"); [box(k("Concrete"), (rng.uniform(-.4, .4), rng.uniform(-.3, .3), .55 + i * 1.35), (13, 5, 1), (0, 0, rng.uniform(-.05, .05))) for i in range(5)]; [box(k("WoodPlanks"), (x, 0, 1.23 + i * 1.35), (.5, 5, .3)) for i in range(4) for x in (-4.5, 4.5)]; [bar(k("CorrodedMetal"), (x, y, 5.9), (x, y, 6.9), .14) for x in (-5, 5) for y in (-1.5, 1.5)]; sol((0, 0, 3.3), (13.2, 5.2, 6.6)); k.done()
    k = K("BaseBoard"); g, m, pl = k("CorrodedMetal"), k("Metal"), k("Plaster")   # щит наглядной агитации
    [bx(g, (x, .3, 4.4), (.5, .5, 11)) for x in (-6.5, 6.5)]; box(m, (0, 0, 6.6), (15, .3, 7)); [box(g, (0, -.05, z), (15.4, .5, .3)) for z in (3.1, 10.1)]; [box(g, (x, -.05, 6.6), (.3, .5, 7.2)) for x in (-7.6, 7.6)]; box(k("Fabric"), (0, -.18, 9), (14.4, .08, 1.9)); letters(k, "Plaster", "БДИТЕЛЬНОСТЬ", (0, -.28, 8.4), 1.2, .08, 13); sol((0, 0, 6.6), (15, .5, 7))
    for i, t_ in enumerate(("НАШЕ ОРУЖИЕ", "ВОЕННАЯ ТАЙНА", "ОХРАНЯЕТСЯ УСТАВОМ")): letters(k, "Slate", t_, (1.8, -.24, 6.7 - i * 1.4), .85, .06, 9.4)
    st = [(-5 + math.sin(i * math.pi / 5) * (1.8 if i % 2 == 0 else .72), 5.7 + math.cos(i * math.pi / 5) * (1.8 if i % 2 == 0 else .72)) for i in range(10)]
    for a, b_ in zip(st, st[1:] + st[:1]): out(k("Fabric"), [(-5, -.32, 5.7), (a[0], -.18, a[1]), (b_[0], -.18, b_[1])], (0, -1, 0))
    k.done()
    k = K("BaseBuffer"); g = k("CorrodedMetal"); [bar(g, (s * 2.35, 0, 1), (s * 2.35, 0, 5), .6) for s in (-1, 1)]; [bar(g, (s * 2.35, 5, 1.2), (s * 2.35, 0, 4.4), .5) for s in (-1, 1)]; box(k("Fabric"), (0, -.4, 4.4), (8.4, .9, 1.4)); [box(k("Plaster"), (x, -.88, 4.4), (1, .06, 1.36)) for x in (-3, -1, 1, 3)]; sol((0, 0, 3), (8.4, 1.4, 5)); k.done()   # тупиковый упор

if PART == "plant":   # завод: цех, контора, кирпичная пристройка, склад, водонапорная башня, кран, бензовоз, трубы, цистерна
    # ------------------------------------------------------------ цех 90 x 44: панели, ленты окон, насосная яма слева, балкон у задней стены
    rng = random.Random(4001); k = K("PlantHall"); W, D, P, H = 90, 44, .5, 24; c_, r_, b, m = k("Concrete"), k("CorrodedMetal"), k("Brick"), k("Metal")
    strip = lambda n_, w, a=15, z=14.6, h=5.4: [(a * (i + .5), z, w, h) for i in range(n_)]
    f, bk, l, r = wl = shell(W, D, H, P, "Concrete", {"f": [*strip(6, 12.4), (22.5, 6.2, 12, 12.4), (67.5, 6.2, 12, 12.4)], "b": strip(6, 12.4, z=18.4, h=4.6), "l": [(22, 6.4, 13, 12.8), (22, 18, 30, 4.6)], "r": [(6, 4.2, 5, 8.4), (22, 18, 30, 4.6)]}, "CorrodedMetal", "Brick", 1, live=.45)
    for w_ in wl:
        n_ = round(w_.W / 15) if w_.W > 60 else 3
        for i in range(n_ + 1): x = min(max(w_.W * i / n_, .8), w_.W - .8); w_.beam(c_, x, H / 2 - .4, .5, 1.6, H + .8, 1)
        for z in (3.4, 6.8, 10.2): w_.beam(k("Slate"), w_.W / 2, z, .01, w_.W, .1, .06) if w_ is bk else None
        w_.beam(c_, w_.W / 2, H - .4, .5, w_.W + 1.4, 1.2, 1.1); w_.beam(b, w_.W / 2, -.3, .1, w_.W + .3, 1.6, .4) if w_ is bk else None
        for _ in range(round(w_.W / 8)):
            x, z = rng.uniform(3, w_.W - 3), rng.uniform(3, 12)
            if all(not (h[0] - 1.6 < x < h[2] + 1.6 and z < h[3] + 1.4) for h in w_.holes): [w_.beam(b, x + rng.uniform(-1, 1), z + rng.uniform(-1, 1), .02, rng.uniform(.8, 2), .42, .08) for _ in range(5)]
    PX0, PX1, PY0, PY1, PZ = -37, -15, -12, 7, -7   # яма
    for a in ((-45.2, PX0, -22.2, 22.2), (PX1, 45.2, -22.2, 22.2), (PX0, PX1, -22.2, PY0), (PX0, PX1, PY1, 22.2)): bx(c_, ((a[0] + a[1]) / 2, (a[2] + a[3]) / 2, P - .7), (a[1] - a[0], a[3] - a[2], 1.4))
    bx(k("Slate"), ((PX0 + PX1) / 2, (PY0 + PY1) / 2, PZ - .5), (PX1 - PX0 + 2, PY1 - PY0 + 2, 1)); t_ = k("Plaster")
    for c, s in ((((PX0 + PX1) / 2, PY0 - .5), (PX1 - PX0 + 2, 1)), (((PX0 + PX1) / 2, PY1 + .5), (PX1 - PX0 + 2, 1)), ((PX0 - .5, (PY0 + PY1) / 2), (1, PY1 - PY0)), ((PX1 + .5, (PY0 + PY1) / 2), (1, PY1 - PY0))): bx(t_, (*c, (PZ - 1 + P - 1.4) / 2), (*s, P - 1.4 - PZ + 1)); box(k("Plastic"), (*c, PZ + 1.9), (s[0] + .06 if s[0] > 1 else 1.08, s[1] + .06 if s[1] > 1 else 1.08, 3.8))
    flight((PX1 - 1.4 - 9.4, PY1 - 1.8, PZ), (PX1 - .1, PY1 - 1.8, P), 3, k("DiamondPlate"), rails=(1, 0)); y_ = k("Metal")
    for a, b_ in (((PX0, PY0), (PX1, PY0)), ((PX0, PY0), (PX0, PY1)), ((PX0, PY1), (PX1, PY1)), ((PX1, PY0), (PX1, PY1 - 3.5))): fence(a, b_, P, 3.6, y_)
    for i, x in enumerate((-33.4, -28.6, -23.8)):   # насосы и толстые трубы с коленами
        bx(c_, (x, -6, PZ + .6), (3.4, 7, 1.2)); cyl(r_, (x, -8.6, PZ + 2.9), (x, -5.4, PZ + 2.9), 1.5, 14); cyl(m, (x, -5.4, PZ + 2.9), (x, -3.4, PZ + 2.9), 1.1, 12); sol((x, -6, PZ + 2.4), (3, 6, 3.4))
        pipe(r_, ((x, -7, PZ + 3.6), (x, -7, P + 4.4 + i * .6), (x, -14.6, P + 4.4 + i * .6), (x, -14.6, P - .4)), 1.05, 12); sol((x, -14.6, P + 2.4), (2.2, 2.2, 5.6))
        pipe(m, ((x, -3.4, PZ + 2.9), (x, 2, PZ + 2.9), (x, 2, PZ + 6), (x, 5 + 2, PZ + 6)), .7, 10); lathe(k("Plastic"), (x, -.6, PZ + 4), (x, -.6, PZ + 4.24), ((0, 1.1), (.5, 1.2), (1, 1.1)), 14); bar(r_, (x, -.6, PZ + 2.9), (x, -.6, PZ + 4.1), .24)
    pipe(r_, ((-44, 20.4, P + 11), (8, 20.4, P + 11)), .9, 12); pipe(r_, ((-44, 18.2, P + 9.2), (-10, 18.2, P + 9.2)), .7, 12) if False else None
    for x in range(-40, 10, 10): bar(m, (x, 21.4, P + 9.8), (x, 19.4, P + 9.8), .35)
    # балкон: верх на 13.9 над землёй
    Z = 13.9
    for x0, x1 in ((-38, -8), (-8, 22.5)): bx(k("DiamondPlate"), ((x0 + x1) / 2, 15.5, Z - .15), (x1 - x0, 5.6, .3)); box(m, ((x0 + x1) / 2, 12.8, Z - .6), (x1 - x0, .35, .8)); box(m, ((x0 + x1) / 2, 18.2, Z - .6), (x1 - x0, .35, .8))
    for x in (-38, -23, -8, 7, 22): bar(m, (x, 12.9, P), (x, 12.9, Z - .6), .7); sol((x, 12.9, P + 6), (.8, .8, 12.6)); bar(m, (x, 12.9, Z - .6), (x, 21.6, Z - .6), .5); bar(r_, (x, 13.1, Z - 4.4), (x, 17.4, Z - .8), .3)
    fence((-38, 12.8), (22.5, 12.8), Z, 3.4, y_); fence((-38, 12.8), (-38, 18.2), Z, 3.4, y_); fence((-38, 18.2), (22.5, 18.2), Z, 3.4, y_)
    flight((39.4, 15.5, P), (22.4, 15.5, Z), 4.6, k("DiamondPlate"), rails=(1, 1))
    # колонны, фермы, подкрановые балки, кран-балка
    for i in range(7):
        x = min(max(-45 + 15 * i, -43.6), 43.6)
        for s in (-1, 1): bx(c_, (x, s * 20.4, P + H / 2), (1.5, 1.6, H)); box(c_, (x, s * 19.2, P + 15.4), (1.3, 1.8, 1.4))
        T = lambda y: P + H + .2 + 4.6 * (1 - abs(y) / 22); Y = [-22 + 44 * j / 8 for j in range(9)]
        bar(r_, (x, -22, P + H), (x, 22, P + H), .6)
        for a, b_ in zip(Y, Y[1:]): bar(r_, (x, a, T(a)), (x, b_, T(b_)), .55); bar(r_, (x, a, P + H if a < 0 else T(a)), (x, b_, T(b_) if a < 0 else P + H), .3); bar(r_, (x, b_, P + H), (x, b_, T(b_)), .3)
    for s in (-1, 1): box(m, (0, s * 18.9, P + 16.6), (88, .8, 1.2)); box(r_, (0, s * 18.9, P + 17.3), (88, .3, .3))
    for d in (-1.2, 1.2): box(k("Plastic"), (12 + d, 0, P + 18.2), (.7, 38, 1.5))
    box(r_, (12, 6, P + 19.4), (3.4, 3, 1.4)); [bar(k("Rubber"), (12 + q, 6, P + 18.6), (12 + q, 6, P + 11.4), .12) for q in (-.4, .4)]; box(k("Plastic"), (12, 6, P + 10.8), (1.4, .9, 1.4)); bar(r_, (12, 6, P + 10.2), (12, 6, P + 9), .3)
    roofing(W, D, P + H + .3, 4.6, .05, ((-1, 4, 16), (1, -30, -22)), 1.6); gables(W, D, P + H, 4.6, .08, "Metal"); [sol((0, s * 11, P + H + 2.8), (W, 22.4, .8)) for s in (-1, 1)]
    for x, a in ((-28.5, -2.3), (16.5, -2.1)): gate((x, -22.3, P), a, 5.9, 12.2); gate((x + 12, -22.3, P), math.pi + 2.2, 5.9, 12.2)
    for x in (-22.5, 22.5): bx(c_, (x, -24.4, -.5), (13, 4.4, 1.8)); box(c_, (x, -27.2, -.1), (13, 1.9, .9), (.24, 0, 0))
    bx(c_, (-47, 0, -.5), (4, 14, 1.8)); bx(c_, (46.8, -16, -.5), (3.4, 7, 1.8)); pipe(r_, ((45.8, 20, P + H), (45.8, 20, .2)), .5, 10, False)
    k.done()

    # ------------------------------------------------------------ контора 56 x 20, три этажа, лестница на крышу
    rng = random.Random(4002); k = K("PlantOffice"); W, D, P, FH = 56, 20, .8, 11; H = FH * 3; c_, pl, r_, m = k("Concrete"), k("Plaster"), k("CorrodedMetal"), k("Metal")
    lent = lambda fl: [(13, fl * FH + 6, 22, 4.4), (33.5, fl * FH + 6, 14, 4.4)]; st = [(50, fl * FH + 9.4, 4.4, 5) for fl in range(3)]
    f, bk, l, r = wl = shell(W, D, H, P, "Plaster", {"f": [(13, 6, 22, 4.4), (34, 4.2, 6, 8.4), *lent(1), *lent(2), *st[:2]], "b": [(23, FH * q + 6, 20, 4.4) for q in range(3)] + [(43, FH * q + 6, 14, 4.4) for q in range(3)], "l": [(10, 6, 5, 4.4), (10, FH + 6, 5, 4.4), (10, 2 * FH + 6, 5, 4.4)]}, "CorrodedMetal", "Plaster", .9, live=.55)
    for w_ in wl:
        for q in range(4): w_.beam(c_, w_.W / 2, q * FH + (.2 if q else .4), .16, w_.W + .3, 1.2, .5)
        for q in range(3): w_.beam(c_, w_.W / 2, q * FH + 9.4, .1, w_.W + .1, .4, .3); w_.beam(c_, w_.W / 2, q * FH + 2.6, .1, w_.W + .1, .4, .3) if w_ is not f or q else None
        for _ in range(round(w_.W / 6)): x, z = rng.uniform(2, w_.W - 2), rng.choice((1.4, 12.6, 23.4)) + rng.uniform(-.5, .5); [w_.beam(k("Brick"), x + rng.uniform(-.8, .8), z + rng.uniform(-.4, .4), .02, rng.uniform(.7, 1.6), .4, .08) for _ in range(4)] if all(not (h[0] - 1.4 < x < h[2] + 1.4 and h[1] - .8 < z < h[3]) for h in w_.holes) else None
    floor(W, D, P); SX = 16.8
    for q in (1, 2): slab(-27.2, SX, -9.2, 9.2, P + FH * q, .6); slab(SX, 27.2, -9.2, -4.9, P + FH * q, .6)
    slab(-28, SX, -10, 10, P + H, .6); slab(SX, 28, -10, -4.9, P + H, .6)
    for q in range(3):
        z = P + FH * q; flight((19.6, -5, z), (19.6, 4, z + FH / 2), 4.4, k("Concrete"), rails=(0, 1)); slab(SX + .3, 27.2, 4, 9.2, z + FH / 2, .5); flight((24.6, 4, z + FH / 2), (24.6, -5, z + FH), 4.4, k("Concrete"), rails=(0, 1))
        part_y(SX, -9.2, 9.2, z, FH - .6, ((-7, 3.8, 8),)); part_y(-9, -9.2, 9.2, z, FH - .6, ((0, 4.2, 8),)) if q else None
    fence((22.1, -4.9), (17.2, -4.9), P + H, 3.2, m)
    # будка выхода на крышу
    z = P + H
    for c, s in (((22.4, -9.6), (11.2, .8)), ((22.4, 9.6), (11.2, .8)), ((27.6, 0), (.8, 18.4))): bx(pl, (*c, z + 4.4), (*s, 8.8)); 
    part_y(SX, -9.2, 9.2, z, 8.8, ((-7, 3.8, 7.6),), .8, "Plaster"); bx(c_, (22.4, 0, z + 9.1), (12.6, 20.8, .7)); box(k("Slate"), (22.4, 0, z + 9.5), (12, 20.2, .12))
    box(k("Slate"), (-5.6, 0, z + .1), (44.6, 19.4, .2))
    for a, b_ in (((-27.6, -9.6), (16.4, -9.6)), ((-27.6, 9.6), (16.4, 9.6)), ((-27.6, -9.6), (-27.6, 9.6))): d = (b_[0] - a[0], b_[1] - a[1]); bx(c_, ((a[0] + b_[0]) / 2, (a[1] + b_[1]) / 2, z + .8), (max(abs(d[0]), .7), max(abs(d[1]), .7), 1.6)); fence(a, b_, z + 1.6, 2.4, r_)
    letters(k, "CorrodedMetal", "СЛАВА ТРУДУ", (-6, -9.2, z + 3.6), 4.2, .4, 38); [bar(r_, (x, -8.8, z), (x, -8.9, z + 7.6), .24) for x in range(-24, 14, 6)]; [bar(r_, (x, -8.9, z + 6.4), (x, -5, z + .2), .2) for x in range(-24, 14, 12)]; [bar(r_, (-25, -8.9, z + q), (13, -8.9, z + q), .2) for q in (3.7, 7.4)]
    bx(k("Brick"), (-20, 5, z + 1.6), (4, 3, 3.2)); box(c_, (-20, 5, z + 3.4), (4.6, 3.6, .4)); [cyl(m, (x, 6, z), (x, 6, z + 3.4), .5, 10) for x in (-8, 2)]
    bx(c_, (6, -12.6, P / 2 - .5), (9, 5.4, P + 1)); bx(c_, (6, -15.7, P / 2 - .9), (9, 1.2, P + .1 + .3)); bx(c_, (6, -12.6, P + 9.6), (10.4, 6, .6)); [bx(r_, (6 + s * 4.6, -14.8, P + 4.6), (.45, .45, 9.4)) for s in (-1, 1)]
    k.done()

    # ------------------------------------------------------------ кирпичная пристройка 34 x 16 и беленый склад 50 x 14
    def low(name, seed, W, D, H, mat, holes, doors, rail):
        global rng
        k = K(name); globals()["k"] = k; P = .5; c_, r_, b = k("Concrete"), k("CorrodedMetal"), k("Brick")
        wl = shell(W, D, H, P, mat, holes, "Metal", "Plaster", .9, live=.5); floor(W, D, P)
        for w_ in wl:
            w_.beam(c_, w_.W / 2, H - .3, .25, w_.W + .5, .7, .6); w_.beam(c_, w_.W / 2, -.1, .12, w_.W + .3, 1.4, .4) if w_ is not wl[0] else None
            for i in range(round(w_.W * H / 26)):
                x, z = rng.uniform(1.4, w_.W - 1.4), rng.uniform(1.6, H - 1.6)
                if all(not (h[0] - 1.3 < x < h[2] + 1.3 and h[1] - 1 < z < h[3] + 1) for h in w_.holes): w_.beam(k("Limestone"), x, z, .015, rng.uniform(.9, 1.5), .42, .07)
        slab(-W / 2, W / 2, -D / 2, D / 2, P + H + .5, .7); roof(k, W, D, P + H + .5, .9)
        if rail: fence((-W / 2 + .6, -D / 2 + .6), (W / 2 - .6, -D / 2 + .6), P + H + 1.4, 2.2, r_, False)
        for x, w, h, a in doors: gate((x - w / 2, -D / 2 - .15, P), a, w / 2 - .05, h, "Metal"); gate((x + w / 2, -D / 2 - .15, P), math.pi - a * .8, w / 2 - .05, h, "Metal"); bx(c_, (x, -D / 2 - 1.6, -.4), (w + 1.4, 3.2, 1.6))
        return k
    rng = random.Random(4003); k = low("PlantAnnex", 4003, 34, 16, 11, "Brick", {"f": [(8, 4.4, 8, 8.8), (20, 6, 4, 3.6), (28, 6, 4, 3.6)], "l": [(8, 6, 4, 3.6)], "b": [(8, 7, 5, 3), (24, 7, 5, 3)]}, ((-9, 8, 8.6, -1.9),), 1); [cyl(k("Metal"), (x, 3, 11.6), (x, 3, 14.4), .5, 10) for x in (4, 9)]; k.done()
    rng = random.Random(4004); k = low("PlantStore", 4004, 50, 14, 10.4, "Limestone", {"f": [(6, 4.2, 6.4, 8.4), (15, 6, 3.4, 3.4), (21, 6, 3.4, 3.4), (29, 4, 3.8, 8), (36, 6, 4.4, 3.6), (44, 6, 4.4, 3.6)], "b": [(10, 7, 4, 2.6), (25, 7, 4, 2.6), (40, 7, 4, 2.6)], "r": [(7, 6, 4, 3.6)]}, ((-19, 6.4, 8.2, -2.2),), 1); k.done()

    # ------------------------------------------------------------ водонапорная башня
    rng = random.Random(4005); k = K("PlantWater"); b, c_, r_ = k("Brick"), k("Concrete"), k("CorrodedMetal")
    bx(b, (0, 0, 2.4), (13, 13, 6.8)); box(c_, (0, 0, 6), (13.8, 13.8, .6)); box(k("Metal"), (0, -6.6, 2.6), (3.4, .3, 5.6)); box(c_, (0, -6.7, 5.7), (4.4, .5, .5))
    lathe(b, (0, 0, 6), (0, 0, 40), ((0, 5.2), (.5, 4.5), (1, 3.9)), 22); sol((0, 0, 20), (8, 8, 30)); lathe(c_, (0, 0, 39), (0, 0, 56), ((0, 3.9), (.06, 4.4), (.32, 7.6), (.93, 8), (.94, 8.4), (1, 8.4)), 22); lathe(c_, (0, 0, 56), (0, 0, 58), ((0, 8.4), (1, .6)), 22)
    for z, R_ in ((13, 5.05), (22, 4.7), (31, 4.35), (37, 4.15)): lathe(r_, (0, 0, z), (0, 0, z + .5), ((0, R_), (1, R_)), 22, False)
    for i in range(4): a = i * math.pi / 2 + .5; z = 11 + i * 6; box(k("Slate"), (math.cos(a) * 4.8, math.sin(a) * 4.8, z), (1, 1.5, 2.6), (0, 0, a))
    for s in (-.7, .7): bar(r_, (-6.2 , s, 6), (-4.9, s, 40), .22); bar(r_, (-4.9, s, 40), (-8.8, s, 45), .22); bar(r_, (-8.8, s, 45), (-8.9, s, 59), .22)
    [bar(r_, (-6.2 + 1.3 * i / 24, -.7, 6 + i * 1.41), (-6.2 + 1.3 * i / 24, .7, 6 + i * 1.41), .16) for i in range(25)]; [bar(r_, (-8.8, -.7, 45.6 + i * 1.3), (-8.8, .7, 45.6 + i * 1.3), .16) for i in range(10)]
    for _ in range(26): a, z = rng.uniform(0, 6.28), rng.uniform(8, 38); R_ = 5.2 - (z - 6) * .038; box(k("Limestone"), (math.cos(a) * R_, math.sin(a) * R_, z), (.3, rng.uniform(.8, 1.5), .42), (0, 0, a))
    k.done()

    # ------------------------------------------------------------ башенный кран: рельсы, портал, башня 60, стрела 50
    rng = random.Random(4006); k = K("PlantCrane"); y_, r_, c_, m = k("Metal"), k("CorrodedMetal"), k("Concrete"), k("Slate"); q = 2; HT = 62
    for s in (-1, 1): box(r_, (s * 6, 0, .7), (.5, 44, .5)); box(k("Metal"), (s * 6, 0, 1.05), (.3, 44, .25)); [box(k("WoodPlanks"), (s * 6, -21 + i * 2.8, .25), (3, .8, .5)) for i in range(16)]; sol((s * 6, 0, .5), (.8, 44, 1.2))
    for sx in (-1, 1):
        for sy in (-1, 1): box(r_, (sx * 6, sy * 5.6, 2.1), (1.6, 3.4, 1.8)); [lathe(m, (sx * 6 - .35, sy * 5.6 + d, 1.9), (sx * 6 + .35, sy * 5.6 + d, 1.9), ((0, .75), (1, .75)), 12) for d in (-1, 1)]; bar(y_, (sx * 6, sy * 5.6, 3), (sx * q, sy * q, 9), .8); sol((sx * 5, sy * 4.6, 3), (2.6, 4, 5))
        box(r_, (sx * 6, 0, 3.2), (.9, 12.6, .9)); box(r_, (0, sx * 5.6, 3.2), (12.6, .9, .9))
    for i in range(5): bx(c_, (0, -2.2 + i * 1.1, 4.9), (6.6, 1, 2.4))
    n_ = 12
    for sx in (-1, 1):
        for sy in (-1, 1): bar(y_, (sx * q, sy * q, 3), (sx * q, sy * q, HT), .55)
    C4 = [(-q, -q), (q, -q), (q, q), (-q, q)]
    for i in range(n_):
        z0, z1 = 9 + (HT - 9) * i / n_, 9 + (HT - 9) * (i + 1) / n_
        for j in range(4): a, b_ = C4[j], C4[(j + 1) % 4]; bar(y_, (*a, z1), (*b_, z1), .3); a, b_ = (a, b_) if (i + j) % 2 else (b_, a); bar(y_, (*a, z0), (*b_, z1), .28)
    [bar(r_, (-1.2, -.5 + s, 4), (-1.2, -.5 + s, HT), .16) for s in (0, 1)]; [bar(r_, (-1.2, -.5, 5 + i * 1.6), (-1.2, .5, 5 + i * 1.6), .13) for i in range(35)]
    sol((0, 0, 33), (4.4, 4.4, 58)); box(r_, (0, 0, HT + .4), (6, 6, .8)); box(k("Plastic"), (0, -4.4, HT - 3.6), (4.4, 4.4, 5.4)); box(k("Glass"), (0, -6.64, HT - 3), (3.6, .1, 2.6)); [box(k("Glass"), (s * 2.24, -4.6, HT - 3), (.1, 3.2, 2.4)) for s in (-1, 1)]; box(r_, (0, -4.4, HT - .7), (4.8, 4.8, .4))
    AP = V(0, 0, HT + 13); [bar(y_, (sx * q, sy * q, HT + .6), AP, .5) for sx in (-1, 1) for sy in (-1, 1)]
    def boom(d, L, rise):   # решётчатая стрела вдоль Y
        z = HT + 1.6; e = lambda t, s, u: V(s * (1.5 - .8 * t), d * (2 + L * t), z + rise * t + u * (2.6 - 1.4 * t)); n_ = max(3, round(L / 4))
        for i in range(n_):
            t0, t1 = i / n_, (i + 1) / n_
            for s in (-1, 1): bar(y_, e(t0, s, 0), e(t1, s, 0), .32); bar(y_, e(t0, s, 0), e((t0 + t1) / 2, 0, 1), .2); bar(y_, e((t0 + t1) / 2, 0, 1), e(t1, s, 0), .2)
            bar(y_, e(t0, -1, 0), e(t1, 1, 0), .18); bar(y_, e(t1, -1, 0), e(t1, 1, 0), .2)
            if i: bar(y_, e(t0 - .5 / n_, 0, 1), e(t0 + .5 / n_, 0, 1), .32)
        return e
    e = boom(-1, 50, 9); g = boom(1, 15, 0); [bar(k("Rubber"), AP, e(t, s, 0), .12) for t in (.6, .97) for s in (-1, 1)]; [bar(k("Rubber"), AP, g(1, s, 0), .14) for s in (-1, 1)]; [box(c_, (0, 13.4 + i * 1.5, HT + .4), (3.8, 1.3, 3.8)) for i in range(3)]
    hk = e(.8, 0, 0); [bar(k("Rubber"), hk + V(s * .3, 0, 0), V(hk.x + s * .3, hk.y, 22), .1) for s in (-1, 1)]; box(k("Plastic"), (hk.x, hk.y, 21.4), (1.3, .8, 1.6)); [bar(k("Rubber"), (hk.x, hk.y, 20.6), (hk.x + sx * 2.4, hk.y + sy * 2, 17.4), .1) for sx in (-1, 1) for sy in (-1, 1)]; box(c_, (hk.x, hk.y, 16.9), (7, 4.6, 1))
    k.done()

    # ------------------------------------------------------------ грузовик-бензовоз и брошенная кабина, нос в -Y
    def cabin(k, z, col, whole=True):   # кабина ЗИЛ-130
        m, r_, gl, sl = k(col), k("CorrodedMetal"), k("Glass"), k("Slate")
        def px(m_, pts, x0, x1):
            n_ = len(pts); cy, cz = sum(p[0] for p in pts) / n_, sum(p[1] for p in pts) / n_; out(m_, [(x1, y, z + q) for y, q in pts], (1, 0, 0)); out(m_, [(x0, y, z + q) for y, q in pts], (-1, 0, 0))
            for (ay, az), (by, bz) in zip(pts, pts[1:] + pts[:1]): out(m_, [(x0, ay, z + az), (x0, by, z + bz), (x1, by, z + bz), (x1, ay, z + az)], (0, (ay + by) / 2 - cy, (az + bz) / 2 - cz))
        px(m, [(-12.2, 0), (-7.6, 0), (-7.6, 3.4), (-11.8, 2.9), (-12.2, 2.4)], -1.9, 1.9); px(m, [(-7.8, -.4), (-2.6, -.4), (-2.6, 5.9), (-3.4, 6.3), (-6.6, 6.2), (-7.8, 3.4)], -2.9, 2.9)
        box(gl, (0, -7.26, z + 4.75), (4.9, .1, 2.3), (-.405, 0, 0)); box(gl, (0, -2.56, z + 4.7), (3, .08, 1.3))
        for s in (-1, 1):
            box(gl, (s * 2.92, -4.9, z + 4.6), (.08, 2.6, 1.9)); [box(sl, (s * 2.92, y, z + 2.4), (.04, .07, 5)) for y in (-6.7, -3.2)]; box(r_, (s * 2.95, -3.8, z + 3.1), (.06, .6, .14)); px(m, [(-12.6, .6), (-12.2, 1.5), (-8.4, 1.6), (-7.4, .2), (-7.6, 0), (-8.8, 1), (-11.6, 1), (-12.3, .2)], *(sorted((s * 1.9, s * 3.2))))
            lathe(m, (s * 2.5, -11.9, z + 1.9), (s * 2.5, -12.7, z + 1.9), ((0, .3), (.5, .62), (1, .62)), 12); lathe(gl, (s * 2.5, -12.66, z + 1.9), (s * 2.5, -12.74, z + 1.9), ((0, .55), (1, .5)), 12); [box(r_, (s * 2.94, rng.uniform(-7, -3.4), z + rng.uniform(.2, 2)), (.04, rng.uniform(.5, 1.6), rng.uniform(.3, 1)))for _ in range(3)]
        [box(sl, (-1.4 + i * .4, -12.22, z + 1.4), (.2, .06, 1.6)) for i in range(8)]; box(r_, (0, -12.9, z - .5), (6.2, .4, .8))
    rng = random.Random(4007); k = K("PlantTanker"); r_, tr = k("CorrodedMetal"), k("Rubber"); cabin(k, 2.4, "Metal")
    [box(r_, (s * 1.3, 0, 2), (.4, 25, .7)) for s in (-1, 1)]; y_ = k("Plastic"); lathe(y_, (0, -1.6, 5.4), (0, 12.6, 5.4), ((0, 1.6), (.05, 2.7), (.95, 2.7), (1, 1.6)), 20); [lathe(r_, (0, y, 5.4), (0, y + .3, 5.4), ((0, 2.78), (1, 2.78)), 20, False) for y in (1, 5.4, 9.8)]
    lathe(r_, (0, 5.5, 8), (0, 5.5, 9), ((0, 1.1), (.7, 1.1), (.7, 1.3), (1, 1.3)), 14); [box(r_, (0, y, 2.9), (4.6, .6, 1.1)) for y in (0, 5.5, 11)]; box(r_, (0, 12.9, 3.4), (4, .5, 2)); [bar(r_, (1.6, 12.9, 3 + i * 1.2), (2.6, 12.9, 3 + i * 1.2), .14) for i in range(5)]; letters(k, "CorrodedMetal", "ОГНЕОПАСНО", (0, 0, 0), .01, .01) if False else None
    for y, dbl in ((-10, 0), (6.4, 1)):
        for s in (-1, 1): wheel(tr, (s * 2.6, y, 1.6), (1, 0, 0), 1.6, 1, r_, 16); wheel(tr, (s * 1.5, y, 1.6), (1, 0, 0), 1.6, .9, None, 16) if dbl else None; box(k("Metal"), (s * 2.5, y, 3.6), (1.7, 4, .14)) if dbl else None
    sol((0, -7.4, 4), (6.2, 11, 6)); sol((0, 5.4, 4.8), (5.4, 14.6, 6.8)); k.done()
    k = K("PlantCab"); cabin(k, .5, "Metal"); [box(k("CorrodedMetal"), (s * 1.3, 2, .5), (.4, 9, .7)) for s in (-1, 1)]; box(k("CorrodedMetal"), (0, 5.4, .5), (3, .4, .6)); sol((0, -7.4, 2.6), (6.2, 11, 6)); sol((0, 2, .5), (3, 9, .8)); k.done()

    # ------------------------------------------------------------ цистерна, трубы, штабель, ограда
    rng = random.Random(4008); k = K("PlantTank"); m, r_ = k("CorrodedMetal"), k("Metal"); R_ = 4.2; lathe(m, (-11, 0, R_ - .3), (11, 0, R_ - .3), ((0, 2), (.02, 3.6), (.05, R_), (.95, R_), (.98, 3.6), (1, 2)), 24); [lathe(r_, (x, 0, R_ - .3), (x + .3, 0, R_ - .3), ((0, R_ + .08), (1, R_ + .08)), 24, False) for x in (-8, -2.8, 2.6, 7.8)]
    lathe(r_, (1, 0, R_ * 2 - .6), (1, 0, R_ * 2 + .5), ((0, 1.2), (.7, 1.2), (.7, 1.5), (1, 1.5)), 14); sol((0, 0, R_ - .3), (22, R_ * 1.5, R_ * 1.9)); sol((0, 0, R_ - .3), (22, R_ * 1.95, R_ * 1.3)); k.done()
    def tubeo(m, a, b_, R_, t, n=18): lathe(m, a, b_, ((0, R_ - t), (0, R_), (1, R_), (1, R_ - t)), n, False); lathe(m, b_, a, ((0, R_ - t), (1, R_ - t)), n, False)
    k = K("PlantPipe"); R_ = 3.6; m = k("Concrete")   # бетонная труба, можно пройти пригнувшись
    tubeo(m, (0, -8, R_ - .5), (0, 8, R_ - .5), R_, .5, 20)
    A = V(0, 0, R_ - .5)
    for s in (-1, 1): sol((s * (R_ - .3), 0, R_ - .5), (.6, 16, R_ * 1.2)); sol((s * (R_ - 1.3), 0, R_ * 2 - 1.5), (1.4, 16, .7)); sol((s * (R_ - 1.3), 0, .4), (1.6, 16, .8))
    sol((0, 0, R_ * 2 - .75), (R_ * 1.2, 16, .5)); sol((0, 0, -.2), (R_ * 1.4, 16, .5)); lathe(m, (0, -8.4, R_ - .5), (0, -7, R_ - .5), ((0, R_ - .5), (0, R_ + .35), (1, R_ + .35), (1, R_)), 20, False); k.done()
    k = K("PlantStack"); m, w_ = k("CorrodedMetal"), k("WoodPlanks"); R_ = 1.7   # стальные трубы штабелем
    for i, (x, z) in enumerate(((-3.5, 0), (0, 0), (3.5, 0), (-1.75, 1), (1.75, 1))): tubeo(m, (x, -11 + rng.uniform(-.6, .6), .4 + R_ + z * R_ * 1.75), (x, 11 + rng.uniform(-.6, .6), .4 + R_ + z * R_ * 1.75), R_, .16, 16)
    for y in (-7, 7): box(w_, (0, y, .2), (11, .8, .5)); [bar(k("Metal"), (s * 5.4, y, 0), (s * 5.4, y, 4.4), .4) for s in (-1, 1)]; [bar(k("Rubber"), a, b_, .16) for a, b_ in zip([(-5.3, y, 2), (-3.4, y, 5.4), (-1.7, y, 6.95), (1.7, y, 6.95), (3.4, y, 5.4)], [(-3.4, y, 5.4), (-1.7, y, 6.95), (1.7, y, 6.95), (3.4, y, 5.4), (5.3, y, 2)])]
    sol((0, 0, 2), (10.6, 22, 4)); sol((0, 0, 5), (6.6, 22, 3.4)); k.done()
    k = K("PlantBarrel"); m = k("CorrodedMetal")   # бочка-очаг в кругу кирпичей
    tubeo(m, (0, 0, .4), (0, 0, 3.6), 1.25, .1, 16); [lathe(m, (0, 0, z), (0, 0, z + .16), ((0, 1.32), (1, 1.32)), 16, False) for z in (1.4, 2.5)]; box(k("Slate"), (0, 0, 2.6), (1.5, 1.5, .3)); [box(k("Brick"), (math.cos(a) * 2, math.sin(a) * 2, .3), (1.4, .8, .7), (0, 0, a + rng.uniform(-.4, .4))) for a in [i * math.tau / 9 for i in range(9)]]; sol((0, 0, 1.8), (2.4, 2.4, 3.4)); k.done()

if PART == "gates":   # шахта выхода из подземелья, транспортный коридор саркофага, бронированный затвор, секретная дверь
    # ------------------------------------------------------------ шахта: z = 0 — низ потолка, проём 4.8 x 4.8, лестница у стены +Y
    rng = random.Random(41); k = K("ExitShaft"); c_, r_, m, b = k("Concrete"), k("CorrodedMetal"), k("Metal"), k("Slate"); A, T = 2.4, 11.5
    for s in (-1, 1):
        for q, sz in (((s * (A + .3), 0, T / 2), (.6, 2 * A + 1.2, T)), ((0, s * (A + .3), T / 2), (2 * A, .6, T))): box(c_, q, sz)
        box(r_, (s * (A + .15), 0, -.1), (.5, 2 * A + .8, .5)); box(r_, (0, s * (A + .15), -.1), (2 * A, .5, .5))   # стальная обвязка проёма
        for z in (2.9, 5.8, 8.7): box(c_, (s * (A - .03), 0, z), (.12, 2 * A, .16)); box(c_, (0, s * (A - .03), z), (2 * A, .12, .16))
    n_, R_ = 24, 1.8
    for i in range(n_):   # горловина: квадрат сходится к кругу
        a0, a1 = i * math.tau / n_, (i + 1) * math.tau / n_; sq = lambda a: V(math.cos(a), math.sin(a), 0) * (A / max(abs(math.cos(a)), abs(math.sin(a)))) + V(0, 0, T - 1.3); ci = lambda a, z=T: V(math.cos(a) * R_, math.sin(a) * R_, z); mid = (a0 + a1) / 2
        out(c_, [sq(a0), sq(a1), ci(a1), ci(a0)], (-math.cos(mid), -math.sin(mid), -2)); out(r_, [ci(a0), ci(a1), ci(a1, T + .9), ci(a0, T + .9)], (-math.cos(mid), -math.sin(mid), 0))
    lathe(r_, (0, 0, T - .1), (0, 0, T + .12), ((0, R_ - .1), (1, R_ - .1)), 24, False)
    H_ = V(0, A - .35, T + .9); u = V(0, -math.sin(1.25), 0) * 0 + V(0, -math.cos(1.2), math.sin(1.2)); n2 = V(0, math.sin(1.2), math.cos(1.2)); C_l = H_ + u * 2   # откинутая крышка
    lathe(r_, C_l, C_l + n2 * .3, ((0, 1.95), (.5, 2), (1, 1.9)), 24); lathe(m, C_l - n2 * .5, C_l - n2 * .34, ((0, .75), (0, .9), (1, .9), (1, .75)), 16, False); [bar(m, C_l - n2 * .42, C_l - n2 * .42 + (u * math.cos(t) + V(1, 0, 0) * math.sin(t)) * .85, .12) for t in (0, 2.1, 4.2)]; bar(m, C_l, C_l - n2 * .5, .2)
    y = 1.72
    for s in (-1, 1): bar(m, (s * .85, y, -13.5), (s * .85, y, T + .6), .2); [bar(m, (s * .85, y, z), (s * .85, A, z), .14) for z in (1.4, 4.4, 7.4, 10)]
    for i in range(27): bar(m, (-.85, y, -13 + i * .9), (.85, y, -13 + i * .9), .15)
    for z in (1, 3.6, 6.2, 8.8):   # дуги ограждения внутри шахты
        P = [V(math.cos(t) * 1.75, y - math.sin(t) * 2.5, z) for t in [math.pi * i / 10 for i in range(11)]]; [bar(m, p, q, .13) for p, q in zip(P, P[1:])]
    for t in (.5, 1.2, 1.95, 2.65): bar(m, (math.cos(t) * 1.75, y - math.sin(t) * 2.5, .8), (math.cos(t) * 1.75, y - math.sin(t) * 2.5, 9), .1)
    cyl(k("Rubber"), (-2.2, -1.9, -.4), (-2.2, -1.9, T - 1), .1, 6); cyl(k("Rubber"), (-1.9, -2.2, -.4), (-1.9, -2.2, T - 1), .07, 6)
    sol((0, y, -6.7), (2, .3, 13.4)); k.done()

    # ------------------------------------------------------------ бронированный затвор 16 x 13, лицом в -Y, стена за ним
    def trefoil(m_, c, R, y):
        cx, cz = c; pt = lambda r, t: (cx + r * math.cos(t), cz + r * math.sin(t))
        prism(m_, [pt(R * .18, i * math.tau / 12) for i in range(12)], y - .04, y)
        for j in range(3):
            a = math.pi / 2 + math.pi + j * math.tau / 3
            for i in range(4): t0, t1 = a - math.pi / 6 + i * math.pi / 12, a - math.pi / 6 + (i + 1) * math.pi / 12; prism(m_, [pt(R * .3, t0), pt(R, t0), pt(R, t1), pt(R * .3, t1)], y - .04, y)
    def hazard(x0, x1, z, y, h=.7):
        n = max(2, round((x1 - x0) / .9)); w = (x1 - x0) / n
        for i in range(n): prism(k("Plastic" if i % 2 else "Slate"), [(x0 + w * i, z), (x0 + w * (i + 1), z), (x0 + w * (i + 1), z + h), (x0 + w * i, z + h)], y - .05, y)
    k = K("BlastGate2"); c_, r_, m, sl = k("Concrete"), k("CorrodedMetal"), k("Metal"), k("Slate"); W, H = 14, 11.4
    for s in (-1, 1): box(c_, (s * (W / 2 + .9), -.7, H / 2 + .4), (1.8, 2.6, H + .8)); box(r_, (s * (W / 2 - .1), -1.1, H / 2), (.6, 1.9, H)); [cyl(m, (s * (W / 2 + .9), -2.05, z), (s * (W / 2 + .9), -1.9, z), .22, 8) for z in (1, 3, 5, 7, 9, 11)]
    box(c_, (0, -.7, H + 1), (W + 3.6, 2.6, 1.6)); box(r_, (0, -1.1, H - .1), (W, 1.9, .6)); box(sl, (0, .2, H / 2), (W, .3, H)); box(m, (0, -.9, .06), (W, 1.4, .14))
    TE = [(0, 0), (.9, .8), (.9, 2.2), (0, 3), (0, 4.4), (.9, 5.2), (.9, 6.6), (0, 7.4), (0, 8.8), (.9, 9.6), (.9, H - .5)]   # зубья смыкания
    for s, gap in ((-1, .42), (1, .42)):
        x = lambda t: -gap + t if s < 0 else gap + t
        for (t0, z0), (t1, z1) in zip(TE, TE[1:] ):
            far = s * (W / 2 - .3); P = [(far, z0), (x(t0) - .9 * (s < 0) , z0), (x(t1) - .9 * (s < 0), z1), (far, z1)] if s < 0 else [(x(t0) - .1, z0), (far, z0), (far, z1), (x(t1) - .1, z1)]
            if abs(z1 - z0) > .05: prism(r_, P, -1, -.25)
        for z in (1.2, 3.7, 6.2, 8.7): box(m, (s * 4, -1.15, z), (4.6, .4, .5)); [cyl(m, (s * (4 + q), -1.5, z), (s * (4 + q), -1.3, z), .16, 8) for q in (-2, 0, 2)]
        box(m, (s * 6.2, -1.15, H / 2), (.5, .42, H - 1)); box(m, (s * 1.9, -1.12, H / 2), (.36, .36, H - 1)); cyl(m, (s * 4, -1.3, 5), (s * 4, -2, 5), .3, 10); lathe(r_, (s * 4, -2, 5), (s * 4, -1.8, 5), ((0, 1), (0, 1.2), (1, 1.2), (1, 1)), 18, False); [bar(r_, (s * 4, -1.9, 5), (s * 4 + math.cos(t) * 1.1, -1.9, 5 + math.sin(t) * 1.1), .16) for t in (.3, 1.87, 3.44, 5.01)]
        hazard(s * 4 - 2.9, s * 4 + 2.9, .5, -1.02, .5)
    hazard(-W / 2 - 1.7, W / 2 + 1.7, H + .55, -2.02, .8); trefoil(sl, (0, H + 1.6), .01, -2.05)
    box(m, (W / 2 + .9, -2.15, 4.6), (1, .3, 1.5)); box(sl, (W / 2 + .9, -2.32, 4.9), (.7, .06, .5)); [box(k("Plastic"), (W / 2 + .68 + .22 * i, -2.34, 4.3 - .22 * j), (.13, .06, .13)) for i in range(3) for j in range(2)]
    sol((0, -.6, H / 2), (W, 1.2, H)); [sol((s * (W / 2 + .9), -.7, H / 2 + .9), (1.8, 2.6, H + 1.8)) for s in (-1, 1)]; sol((0, -.7, H + 1), (W, 2.6, 1.6)); k.done()

    # ------------------------------------------------------------ секретная дверь: бетонная плита в стальной раме, пульт декодера. Проём 6.4 x 9
    k = K("SecretDoor"); c_, r_, m, sl = k("Concrete"), k("CorrodedMetal"), k("Metal"), k("Slate"); W, H = 6.4, 9
    for s in (-1, 1): box(r_, (s * (W / 2 + .25), -.3, H / 2), (.5, 1, H + .5))
    box(r_, (0, -.3, H + .25), (W + 1, 1, .5)); box(sl, (0, .05, H / 2), (W, .1, H)); box(c_, (-.35, -.2, H / 2), (W - .7, .3, H - .1)); [box(c_, (-.35, -.36, z), (W - .8, .08, .14)) for z in (2.9, 5.9)]
    [box(m, (W / 2 - 1, -.42, z), (1, .2, .36)) for z in (1.6, 4.4, 7.2)]; [cyl(r_, (W / 2 - 1.3, -.56, z), (W / 2 - 1.3, -.4, z), .13, 8) for z in (1.6, 4.4, 7.2)]; box(m, (0, -.66, H + .9), (W + 3, .4, .3)); [cyl(m, (x, -.95, H + .75), (x, -.6, H + .75), .36, 12) for x in (-2, 1.4)]; [box(m, (x, -.7, H + .1), (.4, .12, 1.4)) for x in (-2, 1.4)]
    x = W / 2 + 1.6; box(m, (x, -.25, 4.8), (1.5, .5, 2.3)); box(sl, (x, -.53, 5.4), (1.1, .06, .6)); [box(k("Plaster"), (x - .3 + .3 * i, -.54, 4.7 - .28 * j), (.2, .07, .18)) for i in range(3) for j in range(3)]; box(sl, (x + .02, -.54, 3.85), (.9, .07, .16)); cyl(k("Rubber"), (x, -.2, 6), (x, -.2, H + 1.4), .1, 6)
    sol((0, -.2, H / 2), (W + 1, .8, H)); k.done()

    # ------------------------------------------------------------ транспортный коридор: y = 0 — перед саркофага, проём 28 x 28; спуск на -12, тоннель до затвора на y = 54
    rng = random.Random(1986); k = K("NppCorridor"); c_, r_, m, sl, pl = k("Concrete"), k("CorrodedMetal"), k("Metal"), k("Slate"), k("Plaster"); D_, X, TR = -12, 13.4, 9; y0, y1, ye = 3, 31, 54
    zf = lambda y: 0 if y < y0 else D_ if y > y1 else D_ * (y - y0) / (y1 - y0)
    # боковые площадки, стены траншеи, стены зала
    for s in (-1, 1):
        bx(c_, (s * (TR + X) / 2, 13, -.35), (X - TR + .6, 27, 1.3)); box(c_, (s * (TR + .5), 14.5, -6.6), (1, 24, 13)); sol((s * (TR + .5), 14.5, -6.5), (1, 24, 12.6)); box(c_, (s * TR, 14.4, .5), (.8, 22.8, .5))
        box(c_, (s * X, 13, 14), (.7, 26, 28.4)); [box(c_, (s * (X - .5), y, 14), (1, 1.5, 28)) for y in (1.4, 9.4, 17.4, 25)]; [box(c_, (s * (X - .4), 13, z), (.5, 26, .3)) for z in (8, 16)]
        fence((s * TR, 4), (s * TR, 25.4), .6)
        box(r_, (s * (X - 1), 13, 22), (1, 26, 1.2)); box(m, (s * (X - 1), 13, 22.75), (.4, 26, .3))   # подкрановые балки
        box(c_, (s * 11.2, 40.4, -4.2), (2, 28.6, 17)); sol((s * 10.7, 40.4, -4.2), (1, 28.6, 17)); [box(c_, (s * 9.95, y, -4.4), (.9, 1.3, 16.4)) for y in (28.5, 35, 41.5, 48)]
    # пол двора, спуск, площадка внизу
    bx(c_, (0, -5.5, -.5), (27, 17.4, 1.1)); L = math.hypot(y1 - y0, D_); a = math.atan2(D_, y1 - y0); box(c_, (0, (y0 + y1) / 2, D_ / 2 - .45), (2 * TR + .4, L + .4, 1), (a, 0, 0)); [sol((0, y0 + (i + .5) * (y1 - y0) / 28, D_ * (i + .5) / 28 - .55), (2 * TR, 1.06, 1)) for i in range(28)]
    bx(c_, (0, 42.8, D_ - .5), (20.4, 24, 1)); box(c_, (0, 41, 4.6), (22, 28, 1)); sol((0, 41, 4.6), (22, 28, 1)); [box(r_, (0, y, 3.7), (20, .9, .9)) for y in (30, 35, 41.5, 48, 53)]
    bx(c_, (0, 26.6, 16.4), (2 * X, 1.2, 24.6)); box(r_, (0, 25.7, 4.5), (21, .7, 1)); bx(c_, (0, 54.8, -4), (21, 1.2, 17))
    # рельсы, шпалы, упорные скобы
    for i in range(46):
        y = -14 + i * 1.5; z = zf(y) + .12
        if y < 53: box(k("Wood"), (rng.uniform(-.1, .1), y, z), (8.6, .75, .34), (a if y0 < y < y1 else 0, 0, rng.uniform(-.03, .03)))
    for s in (-1, 1):
        P = [V(s * 2.9, -14, .5), V(s * 2.9, y0, .5), V(s * 2.9, y1, D_ + .5), V(s * 2.9, 53, D_ + .5)]
        for p, q in zip(P, P[1:]): e = (q - p).normalized(); up = V(0, -e.z, e.y); [out(r_ if w > .15 else m, [p + V(-w, 0, 0) + up * h, q + V(-w, 0, 0) + up * h, q + V(w, 0, 0) + up * h, p + V(w, 0, 0) + up * h], (0, 0, 1)) for w, h in ((.13, .5),)]; bar(m, p + up * .25, q + up * .25, .34); bar(r_, p, q, .52)
    # ворота: левая створка распахнута наружу, правая сорвана с верхней петли; над ними глухая зашивка
    HG = 21
    box(r_, (0, -.2, HG + .8), (27.6, 1.4, 1.4)); [box(k("Metal"), (-12.3 + i * 2.05, .1, HG + 4.6), (1.96, .3, 6.4 - rng.random() * (2 if i in (7, 8) else .2)), (0, rng.uniform(-.02, .02), 0)) for i in range(13) if i != 8]
    def leaf2(hinge, R, broken=0):
        g = lambda x, y, z: V(*hinge) + R @ V(x, y, z); w = 11.6; e = R.to_euler("XYZ"); rot = (e.x, e.y, e.z)
        for i in range(6): box(m, g(w * (i + .5) / 6, 0, HG / 2), (w / 6 - .05, .3, HG - .4), rot)
        for x in (.3, w / 2, w - .3): box(r_, g(x, -.25, HG / 2), (.6, .5, HG - .2), rot)
        for z in (.4, HG * .33, HG * .66, HG - .5): box(r_, g(w / 2, -.25, z), (w, .5, .6), rot)
        for i in range(12): box(k("Plastic" if i % 2 else "Slate"), g(.5 + i * (w - 1) / 11, -.34, 2), (.95, .12, 1.2), rot)
    RZ = lambda t: Matrix.Rotation(t, 3, "Z"); leaf2((-13, -1, .1), RZ(-1.95)); q = V(-13, -1, .1) + RZ(-1.95) @ V(5.8, 0, HG / 2); sol(q, (11.6, .7, HG), -1.95)
    leaf2((13, -1.2, .4), RZ(math.pi + 1.62) @ Matrix.Rotation(-.09, 3, "Y")); sol((13.2, -6.8, HG / 2), (1.6, 11.6, HG))
    # кран-балка с крюком над спуском
    box(r_, (0, 15, 23.6), (25, 1.2, 1.5)); box(m, (-3, 15, 23.9), (2.6, 2.4, 1.8)); bar(k("Rubber"), (-3, 14.7, 23), (-3, 14.7, 12.5), .12); bar(k("Rubber"), (-3, 15.3, 23), (-3, 15.3, 12.5), .12); box(k("Plastic"), (-3, 15, 12), (1.1, .9, 1.4)); P = [V(-3 + math.sin(t) * .6, 15, 10.6 + math.cos(t) * .7) for t in [i * .5 for i in range(-1, 10)]]; [bar(m, p, q, .26) for p, q in zip(P, P[1:])]
    # трубы и кабельные лотки
    pipe(r_, [(12.2, .5, 11), (12.2, 25.6, 11)], .7); pipe(m, [(12.3, .5, 13), (12.3, 25.6, 13)], .42); pipe(r_, [(9.4, 27.4, 1.6), (9.4, 53.8, 1.6)], .55); pipe(m, [(9.5, 27.4, 2.7), (9.5, 53.8, 2.7)], .3)
    for x, z, ya, yb in ((-12.6, 12, .5, 25.8), (-9.4, 1.4, 27.4, 54)): box(m, (x, (ya + yb) / 2, z), (.9, yb - ya, .1)); [bar(k("Rubber"), (x - .3 + .2 * i, ya, z + .16), (x - .3 + .2 * i, yb, z + .16), .16) for i in range(4)]
    # надписи
    letters(k, "Plaster", "ЭНЕРГОБЛОК № 4", (0, 25.92, 12.4), 2.2, .16, 20); letters(k, "Plaster", "ТРАНСПОРТНЫЙ КОРИДОР", (0, 25.92, 10), 1.1, .12, 18)
    TS = V(0, 25.9, 18.6); prism(k("Plastic"), [(0 + 3 * math.sin(i * math.tau / 3), 18.4 + 3 * math.cos(i * math.tau / 3)) for i in range(3)], 25.8, 25.98); trefoil(sl, (0, 18.2), 1.4, 25.78)
    hazard(-9.2, 9.2, 4.1, 25.3, .8)
    # завалы у стен и в углах, арматура
    for x, y, R_ in ((-11, 22, 2.6), (11.6, 5, 2.2), (-12, -2, 2.4)): rubble((c_, c_, r_), x, y, R_, 16, .3, 1.8)
    rubble((c_, r_), -7.6, 50, 2.6, 18, D_, 1.8); rubble((c_, c_), 8, 33, 2, 12, D_, 1.2)
    for _ in range(14): x = rng.uniform(-12, 12); bar(r_, (x, rng.uniform(0, 1), 28), (x + rng.uniform(-1, 1), rng.uniform(-1, 1), 28 - rng.uniform(1, 4)), .14)
    # вагонетка с контейнером у стены внизу
    bx(r_, (6.9, 44, D_ + 1.9), (4.2, 8, .6)); [wheel(m, (6.9 + s * 1.9, 44 + t * 2.8, D_ + .85), (1, 0, 0), .85, .4, r_) for s in (-1, 1) for t in (-1, 1)]; lathe(k("Plastic"), (6.9, 41, D_ + 4), (6.9, 47, D_ + 4), ((0, 1.5), (.04, 1.8), (.96, 1.8), (1, 1.5)), 18); [lathe(m, (6.9, y, D_ + 4), (6.9, y + .3, D_ + 4), ((0, 1.9), (1, 1.9)), 18) for y in (42, 45.7)]; sol((6.9, 44, D_ + 3.6), (3.6, 6.4, 3.6))
    [bx(k("WoodPlanks"), (x, y, .3 + h / 2), (w, w, h), (0, 0, t)) for x, y, w, h, t in ((11.4, 15, 2.4, 2.2, .2), (11.2, 18.4, 2, 1.8, -.3))]
    k.done()

if PART == "hotel":   # гостиница «Полісся»: проём в плите под лестницу на второй этаж, лестница, вещи номера 26. Оси дома: начало в центре, перед в -Y
    _src = open(os.path.abspath(__file__), encoding="utf-8").read()
    _h = _src.split("    # гостиница «Полісся»\n")[1].split("    letters(k")[0]
    _h = _h.replace("12 + (q + .5) * H, 4.7, 5.4)", '12 + (q + .5) * H, 4.7, 5.4, "gone" if wl is f and i == 6 and q == 0 else "window")')   # окно номера 26 над козырьком
    _h = _h.replace("for z in (11.6, T - 10.2, T - .6):", "for z in (T - 10.2, T - .6):")
    exec("if True:\n" + _h[:_h.index("    for x in range(-24, 13, 6)")])
    X0, X1, Y0, Y1 = -34.7, -29.3, -3.5, 6.2; hw, hd = (W + 2.4) / 2, (D + 2.4) / 2
    for a0, a1, b0, b1 in ((-hw, X0, -hd, hd), (X1, hw, -hd, hd), (X0, X1, -hd, Y0), (X0, X1, Y1, hd)):
        box(k("Concrete"), ((a0 + a1) / 2, (b0 + b1) / 2, 11.6), (a1 - a0, b1 - b0, 1.1))
    k.done()

    k = K("HotelStair")
    flight((-32, -7.2, 1.7), (-32, 6.2, 12.15), 4.6, k("Concrete"), rails=(1, 0))
    fence((X1 - .1, Y0), (X1 - .1, 6.2), 12.15); fence((X0 + .3, Y0), (X1 - .1, Y0), 12.15); k.done()

    k = K("TapeDeck"); b_ = k("Metal")   # бобинный магнитофон, стоит на столе
    box(k("WoodPlanks"), (0, 0, .28), (2.1, 1.7, .56)); box(b_, (0, 0, .59), (1.96, 1.56, .08))
    for x in (-.5, .5): lathe(k("Slate"), (x, .24, .62), (x, .24, .76), ((0, .42), (1, .42)), 18); lathe(k("Plastic"), (x, .24, .76), (x, .24, .79), ((0, .46), (1, .46)), 18, True); lathe(b_, (x, .24, .79), (x, .24, .88), ((0, .1), (1, .08)), 8)
    bar(k("Slate"), (-.5, -.16, .7), (.5, -.16, .7), .05); box(k("Rubber"), (0, -.2, .7), (.5, .2, .18))
    for i in range(5): box(k("Rubber"), (-.7 + i * .28, -.58, .67), (.2, .2, .1))
    lathe(b_, (.72, -.56, .62), (.72, -.56, .74), ((0, .13), (1, .11)), 10); box(k("Glass"), (.0, -.87, .3), (.7, .04, .26))
    k.done()

    k = K("VentNiche")   # отдушина у пола: начало на стене, фасад в -Y. Решётка висит на одном винте
    fr = k("CorrodedMetal")
    for x in (-1.3, 1.3): box(fr, (x, -.06, 1.1), (.22, .16, 2.2))
    for z in (.1, 2.1): box(fr, (0, -.06, z), (2.8, .16, .22))
    box(k("Slate"), (0, .02, 1.1), (2.4, .04, 1.8))
    a = .62; ca, sa = math.cos(a), math.sin(a); o = V(-1.2, -.2, 2.0)
    def p_(u, w): return o + V(u * ca + w * sa, 0, u * sa * -1 + w * ca)
    for i in range(10): bar(k("Metal"), p_(.1 + i * .25, -1.75), p_(.1 + i * .25, -.05), .1)
    for w_ in (-1.8, 0): bar(k("Metal"), p_(0, w_), p_(2.45, w_), .14)
    for u_ in (0, 2.45): bar(k("Metal"), p_(u_, -1.8), p_(u_, 0), .14)
    k.done()

    k = K("DecoderCase")   # прибор Стрелка: корпус от полевого телефона, катушки, клавиши, антенна
    c_ = k("Metal"); box(c_, (0, 0, .42), (1.5, 1, .84)); box(k("Rubber"), (0, 0, .06), (1.6, 1.1, .12)); box(k("CorrodedMetal"), (0, -.51, .62), (1.3, .05, .3))
    for i in range(3):
        for j in range(3): box(k("Plastic"), (-.46 + i * .24, -.52, .16 + j * .16), (.17, .08, .11))
    for x in (.2, .52): lathe(k("Copper" if "Copper" in globals() else "CorrodedMetal"), (x, .1, .84), (x, .1, 1.2), ((0, .16), (.1, .2), (.9, .2), (1, .16)), 10)
    bar(c_, (-.6, .36, .8), (-.75, .5, 2.5), .06); bar(k("Rubber"), (.2, .1, 1.18), (.52, .1, 1.18), .06); box(k("Glass"), (.36, -.53, .3), (.42, .05, .3))
    k.done()

if PART in ("hamlet", "arena", "scrap", "farm", "lake", "works", "pool", "hub", "tavern", "stele", "ship", "base", "plant", "gates", "hotel"):
    with open(os.path.join(OUT, "town_%s_solid.txt" % PART), "w") as fh:
        for n, L_ in SOL.items(): fh.write("\t%s = {\n" % n + "".join("\t\t{ " + ", ".join("%g" % round(v, 2) for v in (s if s[6] else s[:6])) + " },\n" for s in L_) + "\t},\n")

for L in items.values(): L[:] = [o for o in L if o.data.vertices]   # материал взят, но не пригодился
objs = [o for L in items.values() for o in L]; big = 0
if PART in ("ship", "base", "plant", "gates", "hotel"):   # центры сеток для CEN в world_kit.luau
    with open(os.path.join(OUT, "town_%s_centers.txt" % PART), "w") as fh:
        for o in sorted(objs, key=lambda o: o.name):
            v = [p.co for p in o.data.vertices]; q = [(min(p[a] for p in v) + max(p[a] for p in v)) / 2 for a in range(3)]; fh.write('\t["%s"]=Vector3.new(%.4f,%.4f,%.4f),\n' % (o.name, q[0], q[2], -q[1]))
for o in objs:
    n = tris(o); big = max(big, n)
    if n > 4000: print("TRIS", o.name, n)
print("TOTAL", sum(tris(o) for o in objs), "MAX", big, "MESHES", len(objs)); export("town_" + PART, objs)
# просмотр
C_ = {"Concrete": (.42, .42, .39), "Plaster": (.62, .58, .48), "Glass": (.03, .05, .06), "Slate": (.01, .01, .01), "Wood": (.35, .3, .22), "WoodPlanks": (.3, .22, .15), "CorrodedMetal": (.25, .13, .08), "Metal": (.4, .42, .42), "Rubber": (.05, .05, .05), "Plastic": (.6, .4, .05), "Fabric": (.3, .32, .22), "DiamondPlate": (.2, .2, .2), "Ground": (.2, .15, .1), "Brick": (.4, .2, .14), "Limestone": (.45, .3, .24), "Cardboard": (.4, .3, .2)}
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
if PART == "tavern":   # изнутри: все детали вместе
    shift = {"BarWeb": (-22.4, -12.7, 2.6), "BarBoard": (-22.4, -4.6, 1), "BarTube": (-14, 4, 6.4), "BarBulb": (6, 8, 6.4)}
    for o in objs:
        o.hide_render = False
        for n, q in shift.items():
            if o.name.startswith(n + "__"): o.location = q; o.rotation_euler = (0, 0, math.pi / 2) if n in ("BarWeb", "BarBoard") else (0, 0, 0)
    cam.data.lens = 18; cam.data.clip_start = .05; sc.render.resolution_x, sc.render.resolution_y = 1400, 800
    for i, (p, q) in enumerate((((-3, -6, 0), (14, 8, -2)), ((-20, -8.4, 1), (4, 6, -2)), ((0, -15, 5), (4, -12.5, 3)), ((-5, -13, 5), (-22, -12.5, -.5)), ((14, -7, 0), (-12, 8, -2)), ((-10, 2, 0), (-23, 3, -1)), ((3, -1, -.3), (12, 12, -1)), ((0, -30, 6), (0, -17, 4)))):
        cam.location = p; cam.rotation_euler = (Vector(q) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); sc.render.filepath = os.path.join(OUT, "town", "tavern_in%d.jpg" % i); bpy.ops.render.render(write_still=True)
VIEWS = {"Ship": (((-50, -90, 30), (0, 0, 14)), ((110, 60, 40), (30, 0, 16)), ((8, -11, 21), (24, 1, 20)), ((52, -8, 30.5), (36, 2, 28)), ((47, 8, 40.5), (33, -2, 38)), ((60, -40, 60), (35, 0, 20)))}
if os.environ.get("VIEWS"):   # ещё ракурсы: VIEWS="Ship"
    for name in os.environ["VIEWS"].split():
        for o in objs: o.hide_render = o not in items[name]
        cam.data.clip_start = .1; sc.render.resolution_x, sc.render.resolution_y = 1100, 700
        for i, (a, b) in enumerate(VIEWS[name]):
            cam.data.lens = 22; cam.location = a; cam.rotation_euler = (Vector(b) - Vector(a)).to_track_quat("-Z", "Y").to_euler(); sc.render.filepath = os.path.join(OUT, "town", "%s_%d.jpg" % (name, i)); bpy.ops.render.render(write_still=True)
