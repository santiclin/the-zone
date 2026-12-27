"""ЧАЭС по снимкам владельца: саркофаг уступами, труба ВТ-2, машзал с деаэраторной, третий блок, блок химводоочистки,
баки, эстакады труб, АБК, краны. Каждая сетка: <Предмет>__<Материал>, перед смотрит в -Y, основание на z = 0.
Npp*: свои материалы (materials.py npp), Grime и Soot: полупрозрачные слои потёков и копоти со своей развёрткой.
blender -b --factory-startup --python scripts/blender/npp.py -- main|yard [render]
Рядом с GLB пишется npp_<часть>.luau: центры сеток и столкновения для scripts/studio/npp.luau."""
import sys, os
here = os.path.dirname(os.path.abspath(__file__)); args = sys.argv[sys.argv.index("--") + 1:]
exec(open(os.path.join(here, "town.py"), encoding="utf-8").read().split("def panel_house")[0].replace("__file__", repr(os.path.join(here, "town.py"))))
SOL = {}
def sol(k, c, s, yaw=0.0): SOL.setdefault(k.name, []).append((c[0], c[2], -c[1], s[0], s[2], s[1], yaw))
def P2(k, mat, c, s, r=(0, 0, 0), j=0.0): box(k(mat), c, s, r, j)


def block(k, mat, x0, x1, y0, y1, z0, z1, solid=True, grime=True, sides="FLR"):
    """Объём здания: коробка, потёки сверху вниз, столкновение."""
    box(k(mat), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0))
    if solid: sol(k, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0))
    if grime:
        if "F" in sides: film(k, (x0, y0, z0), (1, 0, 0), (0, -1, 0), x1 - x0, z1 - z0)
        if "B" in sides: film(k, (x1, y1, z0), (-1, 0, 0), (0, 1, 0), x1 - x0, z1 - z0)
        if "L" in sides: film(k, (x0, y1, z0), (0, -1, 0), (-1, 0, 0), y1 - y0, z1 - z0)
        if "R" in sides: film(k, (x1, y0, z0), (0, 1, 0), (1, 0, 0), y1 - y0, z1 - z0)


def film(k, o, u, n, W, H, mat="Grime", d=.14, wide=44.0):
    """Лист потёков у стены. Развёртка: сверху вниз ровно один раз, вдоль стены повтор через wide."""
    o, u, n = Vector(o), Vector(u), Vector(n); a = rng.random(); z = Vector((0, 0, 1)); p = o + n * d
    k(mat).face([p, p + u * W, p + u * W + z * H, p + z * H], [(a, 0), (a + W / wide, 0), (a + W / wide, 1), (a, 1)])


def prism(m, prof, a, b, axis="x"):
    """Вытянуть многоугольник: prof (y, z) вдоль x или (x, z) вдоль y."""
    f = (lambda p, t: Vector((t, p[0], p[1]))) if axis == "x" else (lambda p, t: Vector((p[0], t, p[1])))
    area = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(prof, prof[1:] + prof[:1])); L = list(prof) if (area > 0) == (axis == "x") else list(prof)[::-1]
    A, B = [f(p, a) for p in L], [f(p, b) for p in L]; n = len(L)
    m.face(A[::-1], [(0, 0)] * n); m.face(B, [(0, 0)] * n)
    for i in range(n): m.face([A[i], A[(i + 1) % n], B[(i + 1) % n], B[i]], Q)


def rail(k, pts, h=3.2, step=6):
    """Ограждение кровли."""
    g = k("CorrodedMetal")
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b); n = max(1, round((b - a).length / step))
        for i in range(n + 1): p = a.lerp(b, i / n); bar(g, p, p + Vector((0, 0, h)), .2)
        for z in (h, h * .55): bar(g, a + Vector((0, 0, z)), b + Vector((0, 0, z)), .16)


C4 = ((-1, -1), (1, -1), (1, 1), (-1, 1))
def lattice(g, base, H, w0, w1, n, t=.34, axis=Vector((0, 0, 1))):
    """Квадратная решётчатая мачта от base вдоль axis."""
    base = Vector(base); axis = Vector(axis).normalized(); u = axis.orthogonal().normalized(); v = axis.cross(u)
    f = lambda q, i: base + axis * (H * i / n) + (u * C4[q % 4][0] + v * C4[q % 4][1]) * ((w0 + (w1 - w0) * i / n) / 2)
    for i in range(n):
        for q in range(4):
            bar(g, f(q, i), f(q, i + 1), t); bar(g, f(q, i) if i % 2 else f(q + 1, i), f(q + 1, i + 1) if i % 2 else f(q, i + 1), t * .62); bar(g, f(q, i + 1), f(q + 1, i + 1), t * .62)


def ladder(k, x, y, z0, z1, w=1.8, n=(0, -1, 0)):
    g = k("CorrodedMetal"); n = Vector(n); u = Vector((-n.y, n.x, 0)); p = Vector((x, y, 0)) + n * .9
    for s in (-1, 1): bar(g, p + u * s * w / 2 + Vector((0, 0, z0)), p + u * s * w / 2 + Vector((0, 0, z1 + 3)), .22)
    for i in range(int((z1 - z0) / 1.6) + 2): z = z0 + .8 + i * 1.6; bar(g, p - u * w / 2 + Vector((0, 0, z)), p + u * w / 2 + Vector((0, 0, z)), .16)


def pipe(k, mat, pts, r, n=10):
    """Труба по ломаной, колена муфтами."""
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        cyl(k(mat), a, b, r, n)
        if i: d = (Vector(b) - Vector(a)).normalized(); e = (Vector(a) - Vector(pts[i - 1])).normalized(); cyl(k(mat), Vector(a) - e * r * 1.15, Vector(a) + e * r * .85, r * 1.16, n); cyl(k(mat), Vector(a) - d * r * .85, Vector(a) + d * r * 1.15, r * 1.16, n)


def junk(k, x0, x1, y0, y1, z, n):
    """Обломки и блоки на кровле."""
    for _ in range(n):
        s = rng.uniform(.8, 3.4); P2(k, rng.choice(("Concrete", "Concrete", "CorrodedMetal", "NppShield")), (rng.uniform(x0, x1), rng.uniform(y0, y1), z + s * .2), (s * rng.uniform(.8, 2), s, s * .5), (rng.uniform(-.3, .3), rng.uniform(-.3, .3), rng.uniform(0, 3)), s * .08)


def parapet(k, x0, x1, y0, y1, z, h=2.0, mat="Concrete", t=.8):
    box(k("Slate"), ((x0 + x1) / 2, (y0 + y1) / 2, z + .1), (x1 - x0, y1 - y0, .24))
    for y in (y0 + t / 2 - .2, y1 - t / 2 + .2): box(k(mat), ((x0 + x1) / 2, y, z + h / 2), (x1 - x0 + .8, t, h))
    for x in (x0 + t / 2 - .2, x1 - t / 2 + .2): box(k(mat), (x, (y0 + y1) / 2, z + h / 2), (t, y1 - y0, h))
    for y in (y0 - .3, y1 + .3): box(k("CorrodedMetal"), ((x0 + x1) / 2, y, z + h), (x1 - x0 + 1.6, 1, .3))


def ribbon(k, x0, x1, y, z, h, seed, bay=6.0):
    """Ленточное остекление: рамы, часть заделана щитами, часть выбита."""
    r = random.Random(seed); n = max(1, round((x1 - x0) / bay)); w = (x1 - x0) / n; box(k("Slate"), ((x0 + x1) / 2, y - .02, z), (x1 - x0, .5, h))
    for i in range(n):
        x = x0 + (i + .5) * w; q = r.random()
        if q < .34: box(k("NppSiding"), (x, y - .3, z), (w - .2, .4, h))
        elif q < .86: box(k("Glass"), (x, y - .32, z), (w - .5, .1, h - .4)); box(k("Metal"), (x, y - .42, z), (.18, .16, h)); box(k("Metal"), (x, y - .42, z + h * .16), (w, .16, .18))
        box(k("Metal"), (x - w / 2, y - .42, z), (.34, .2, h))
    for s in (-1, 1): box(k("Concrete"), ((x0 + x1) / 2, y - .5, z + s * (h / 2 + .2)), (x1 - x0 + .6, .9, .4))


PART = args[0]
if PART == "main":
    # ------------------------------------------------ саркофаг: x -110..66, перед y = -40, пролом x -14..14 у передней стены
    rng = random.Random(1986); k = K("Sarc4"); c, g, sh = k("Concrete"), k("CorrodedMetal"), k("NppShield")
    # нижний уступ: наклонная кровля, пролом под порталом
    for x0, x1 in ((-78, -14), (14, 46)):
        prism(k("NppShield"), ((-40, 0), (-16, 0), (-16, 38), (-40, 27)), x0, x1); sol(k, ((x0 + x1) / 2, -28, 14), (x1 - x0, 24, 28)); film(k, (x0, -40, 0), (1, 0, 0), (0, -1, 0), x1 - x0, 27)
        prism(k("Slate"), ((-41, 27.2), (-16, 38.7), (-16, 38.1), (-41, 26.4)), x0 - .6, x1 + .6)
        for i in range(int((x1 - x0) / 8) + 1): x = x0 + min(i * 8, x1 - x0 - .4) + .2; box(c, (x, -40.3, 13), (1, 1.2, 26)); prism(c, ((-41, 27.4), (-16, 38.9), (-16, 38.2), (-41, 26.8)), x - .4, x + .4)
    prism(k("NppShield"), ((-40, 28.2), (-16, 28.2), (-16, 38), (-40, 33)), -14, 14); prism(k("Slate"), ((-41, 33.4), (-16, 38.7), (-16, 38.1), (-41, 32.6)), -14.6, 14.6); box(g, (0, -40.6, 29.4), (31, 1.6, 2.4)); box(g, (0, -40.4, 33.4), (30, 1.2, .8))
    for s in (-1, 1): box(g, (s * 15, -40.7, 14.5), (2.2, 1.8, 29)); bar(g, (s * 14, -40.8, 20), (s * 5, -40.8, 28.4), .9)
    for i in range(9): bar(g, (-12 + i * 3 + rng.uniform(-1, 1), -40.4, 28.4), (-12 + i * 3 + rng.uniform(-2, 2), -41 + rng.uniform(-1, 1), 28.4 - rng.uniform(2, 7)), .22)
    # средний уступ
    block(k, "Concrete", -72, 44, -20, 0, 36, 60); parapet(k, -72, 44, -20, 0, 60, 1.8)
    for i in range(20): box(c, (-71 + i * 6, -20.5, 48), (1, 1.3, 24))
    for x0, x1, z in ((-66, -30, 50), (-8, 36, 50)): ribbon(k, x0, x1, -20.4, z, 4, x0)
    rail(k, ((-71, -19, 61.6), (43, -19, 61.6))); junk(k, -68, 40, -16, -4, 60.4, 26)
    # контрфорсная стена: рёбра с закруглённым верхом
    R = 14; arc = [(-2 + R - R * math.cos(t * math.pi / 2 / 6), 94 + R * math.sin(t * math.pi / 2 / 6)) for t in range(7)]
    prism(sh, [(-2, 56), *arc, (46, 104), (46, 56)], -30, 46); sol(k, (8, 24, 80), (76, 44, 50)); film(k, (-30, -2, 60), (1, 0, 0), (0, -1, 0), 76, 34)
    for i in range(13):
        x = -29 + i * 6.2; arc2 = [(y - .9 * math.cos(t * math.pi / 12), z + 1.0 * math.sin(t * math.pi / 12) + .2) for t, (y, z) in enumerate(arc)]
        prism(k("Metal"), [(-3.4, 62), (-3.4, 94), *arc2[1:], (13, 107), (0, 94), (0, 62)], x - .55, x + .55)
        if i < 12: box(k("NppShield"), (x + 3.1, -2.4, 78 + (i % 3)), (4.4, .5, 26)); prism(k("Metal"), [(-3, 91.4 + (i % 3)), (-1.4, 91.4 + (i % 3)), (-1.4, 92.4 + (i % 3)), (-3, 92.4 + (i % 3))], x + .6, x + 5.6)
    for z in (69, 86): box(g, (8, -3, z), (76, .9, .7))
    for i in range(12):   # латки на кровле
        x, t = rng.uniform(-24, 40), rng.uniform(.15, .95); y, z = 12 + 34 * t, 108 - 4 * t; box(k(rng.choice(("CorrodedMetal", "Slate", "Metal"))), (x, y, z + .3), (rng.uniform(3, 9), rng.uniform(3, 8), .4), (-.117, 0, rng.uniform(-.1, .1)))
    rail(k, ((-29, 13, 108), (45, 13, 108)), 3)
    # западный объём: светлые панели, скошенная кровля и верхняя надстройка
    prism(k("NppSiding"), [(-88, 0), (-30, 0), (-30, 108), (-50, 108), (-88, 84)], -14, 46, "y"); sol(k, (-69, 16, 42), (38, 60, 84)); sol(k, (-40, 16, 54), (20, 60, 108)); film(k, (-88, -14, 36), (1, 0, 0), (0, -1, 0), 38, 48); film(k, (-50, -14, 60), (1, 0, 0), (0, -1, 0), 20, 48); film(k, (-88, 46, 0), (0, -1, 0), (-1, 0, 0), 60, 84)
    prism(k("Slate"), [(-89, 84), (-50, 108.8), (-50, 108.1), (-89, 83.2)], -15, 47, "y"); block(k, "NppSiding", -52, -29, -15, 30, 104, 122); parapet(k, -52, -29, -15, 30, 122, 1.6)
    for i in range(6): prism(g, [(-88, 85.1), (-50, 109.3), (-50, 108.7), (-88, 84.5)], -12 + i * 11, -11.4 + i * 11, "y")
    ribbon(k, -84, -56, -14.2, 72, 4.4, 5, 5); ribbon(k, -49, -32, -15.2, 113, 4, 6, 5)
    for z in (44, 60, 76): box(k("Rubber"), (-69, -14.1, z), (38, .3, .5))
    pipe(k, "CorrodedMetal", [(-29, -5, 62), (-29, -5, 118), (-29, 6, 126)], 1.7); pipe(k, "CorrodedMetal", [(-86, -17, 0), (-86, -17, 80)], 1.3)
    rail(k, ((-51, -14, 123.4), (-30, -14, 123.4))); antennas(k, 18, 30, 122, 0)
    # восточная башня с лестничными маршами
    block(k, "NppShield", 44, 67, -16, 46, 0, 92); parapet(k, 44, 67, -16, 46, 92, 2, "CorrodedMetal"); block(k, "Concrete", 48, 62, 4, 30, 92, 104); parapet(k, 48, 62, 4, 30, 104, 1.2)
    for i in range(5): box(c, (45 + i * 5.4, -16.6, 46), (1.2, 1.4, 92))
    for i in range(9): z = 6 + i * 9.4; s = 1 if i % 2 else -1; box(g, (56, -18.8, z), (20, 3.6, .3)); bar(g, (56 - s * 8, -18.8, z), (56 + s * 8, -18.8, z + 9.4), .8); bar(g, (56 - s * 8, -20.4, z + 3), (56 + s * 8, -20.4, z + 12.4), .16); rail(k, ((46, -20.5, z), (66, -20.5, z)), 3, 5)
    for x in (46, 66): bar(g, (x, -20.5, 0), (x, -20.5, 92), .5)
    # восточный пристрой перед башней и западный низкий корпус
    block(k, "Concrete", 46, 70, -34, -16, 0, 34); parapet(k, 46, 70, -34, -16, 34, 1.6); ribbon(k, 48, 68, -34.2, 24, 4, 8, 5); box(k("Slate"), (58, -34.2, 5), (9, .4, 10)); box(g, (58, -34.6, 10.4), (10.4, 1.2, .8))
    block(k, "NppSiding", -112, -78, -30, 40, 0, 30); parapet(k, -112, -78, -30, 40, 30, 1.8); ribbon(k, -110, -80, -30.2, 21, 5, 9, 5); ribbon(k, -110, -92, -30.2, 8, 5, 10, 5); box(g, (-84, -30.3, 6.5), (9, .5, 13)); junk(k, -108, -82, -26, 34, 30.4, 14)
    for i in range(3): block(k, "Metal", -106 + i * 9, -101 + i * 9, 2, 14, 30, 36, False, False); cyl(k("Slate"), (-103.5 + i * 9, 8, 36), (-103.5 + i * 9, 8, 37.4), 1.9, 12)
    # опора трубы, вентиляционные короба, обломки, мостовые балки «Мамонт» и «Осьминог»
    block(k, "NppShield", -28, 4, 20, 46, 100, 114, False); parapet(k, -28, 4, 20, 46, 114, 1.4, "CorrodedMetal")
    for x0, y0, x1, y1 in ((8, 18, 44, 20), (8, 30, 44, 33), (12, 40, 44, 41)): bar(g, (x0, y0, 109), (x1, y1, 106.6), 1.6)
    junk(k, -70, -52, -10, 40, 100, 0); junk(k, 10, 42, 16, 44, 106.4, 20)
    for i in range(26): P2(k, "Concrete", (rng.choice((-1, 1)) * rng.uniform(17, 60), rng.uniform(-50, -41.5), .5), (rng.uniform(1.6, 5), rng.uniform(1, 3.6), rng.uniform(.6, 2)), (rng.uniform(-.3, .3), rng.uniform(-.3, .3), rng.uniform(0, 3)), .2)
    k.done(.35)

    # ------------------------------------------------ труба: бетон с выцветшими красными поясами, восьмигранная решётка, 112 высотой
    k = K("Stack2"); g = k("CorrodedMetal"); H = 112; rad = lambda z: 6.4 - 1.5 * min(1, z / 60); cage = lambda z: 11.6 - 4.2 * min(1, z / 84); n8 = [(math.cos(i * math.pi / 4 + math.pi / 8), math.sin(i * math.pi / 4 + math.pi / 8)) for i in range(8)]
    for i in range(14):
        z0, z1 = i * 8, i * 8 + 8; lathe(k("Plaster" if i in (5, 8, 10, 13) else "Metal"), (0, 0, z0), (0, 0, z1), ((0, rad(z0)), (.97, rad(z1)), (.975, rad(z1) + .3), (1, rad(z1) + .3)), 24, False)
    lathe(k("Slate"), (0, 0, H - .6), (0, 0, H - .5), ((0, 4.8), (1, 4.8)), 20); rings = [0, 14, 28, 42, 56, 70, 84, 98, 110]; f = lambda i, z: Vector((n8[i % 8][0] * cage(z), n8[i % 8][1] * cage(z), z))
    for a, b in zip(rings, rings[1:]):
        for i in range(8):
            bar(g, f(i, a), f(i, b), .5)
            for A, B in ((f(i, a), f(i + 1, b)), (f(i + 1, a), f(i, b))): bar(g, A, B, .26)
    for z in rings[1:]:
        r = cage(z) + 1.7
        for i in range(8):
            a, b = Vector((n8[i][0], n8[i][1], 0)), Vector((n8[(i + 1) % 8][0], n8[(i + 1) % 8][1], 0)); q = Vector((0, 0, z)); t = Vector((0, 0, .5))
            top = [a * (rad(z) + .2) + q, a * r + q, b * r + q, b * (rad(z) + .2) + q]; g.face(top, Q); g.face([p - t for p in top][::-1], Q); g.face([top[1] - t, top[2] - t, top[2], top[1]], Q)
            for h in (1.6, 3.1): bar(g, a * r + q + Vector((0, 0, h)), b * r + q + Vector((0, 0, h)), .18)
            for u in (0, .5): p = a.lerp(b, u) * r + q; bar(g, p, p + Vector((0, 0, 3.1)), .2)
            bar(g, a * r + q, a * (cage(z) + .1) + q - Vector((0, 0, 3)), .26)
    ladder(k, 0, -6.6, 0, H - 3); sol(k, (0, 0, H / 2), (14, 14, H)); k.done(.6)

    # ------------------------------------------------ секция машзала 60: спереди деаэраторная (y -45..-17, 70), сзади зал (50)
    for name, seed, front in (("HallA", 3, True), ("HallB", 7, True), ("HallBack", 11, False)):
        rng = random.Random(seed); k = K(name); c = k("Concrete")
        if front:
            block(k, "NppSiding", -30, 30, -45, -17, 0, 70, sides="F"); parapet(k, -30, 30, -45, -17, 70, 2.4)
            for z, h in ((60, 4.4), (40, 4.4), (22, 5)): ribbon(k, -30, 30, -45.2, z, h, seed * z, 6)
            for z in (50, 31): box(k("NppDark"), (0, -45.1, z), (60, .4, 3.2))
            for x in (-29.6, 29.6): box(c, (x, -45.4, 35), (.8, 1.2, 70))
            block(k, "Concrete", -30, 30, -57, -45, 0, 15); parapet(k, -30, 30, -57, -45, 15, 1.4)
            for i in range(6):
                x = -25 + i * 10
                if (i + seed) % 3 == 0: box(k("CorrodedMetal"), (x, -57.2, 5.6), (7, .5, 11)); box(k("Slate"), (x, -57.5, 5.6), (.2, .3, 11)); box(c, (x, -58.4, 11.8), (9, 2.4, .5))
                else: ribbon(k, x - 3.4, x + 3.4, -57.2, 9, 4, seed * i + 2, 3.4)
            for i in range(3): x = -20 + i * 20; block(k, "Metal", x - 3, x + 3, -36, -28, 70, 75, False, False); cyl(k("Metal"), (x + 7, -30, 70), (x + 7, -30, 78), 1, 10); cyl(k("CorrodedMetal"), (x + 7, -30, 77.4), (x + 7, -30, 79), 1.7, 10)
            pipe(k, "CorrodedMetal", [(-22, -47, 15), (-22, -47, 68)], 1.1, 8); pipe(k, "Metal", [(-30, -47.6, 18), (30, -47.6, 18)], .8, 8); rail(k, ((-30, -44.4, 72.4), (30, -44.4, 72.4)), 2.6); film(k, (-30, -57, 0), (1, 0, 0), (0, -1, 0), 60, 15)
        block(k, "NppSiding", -30, 30, -17, 45, 0, 48, sides="B")
        for i in range(7): box(c, (min(max(-30 + i * 10, -29.4), 29.4), 45.5, 24), (1.2, 1.4, 48))
        for s, y in ((1, 45.2),):
            for i in range(6): box(k("Slate"), (-25 + i * 10, y, 32), (8, .5, 20)); box(k("Glass"), (-25 + i * 10, y + .3, 32), (7.6, .2, 19)); [box(k("Metal"), (-25 + i * 10 + q * 2.6, y + .4, 32), (.22, .3, 20)) for q in (-1, 0, 1)]; [box(k("Metal"), (-25 + i * 10, y + .4, z), (8, .3, .22)) for z in (27, 32, 37)]
        prism(k("Slate"), [(-17, 48), (46, 48), (46, 49), (14, 54), (-17, 49)], -30, 30); block(k, "Glass", -30, 30, 8, 20, 53, 58, False, False); box(k("CorrodedMetal"), (0, 14, 58.4), (60.2, 14, .8))
        for i in range(13): box(k("Metal"), (-30 + i * 5, 7.8, 55.5), (.3, .3, 5)); box(k("Metal"), (-30 + i * 5, 20.2, 55.5), (.3, .3, 5))
        k.done(.35)

    # торец машзала
    rng = random.Random(21); k = K("HallEnd"); block(k, "NppSiding", 0, 3, -45, -17, 0, 71, sides="R"); block(k, "NppSiding", 0, 2, -17, 45, 0, 52, sides="R"); block(k, "Concrete", 0, 1.6, -57, -45, 0, 16)
    for i in range(6): box(k("Concrete"), (3.2, -45 + i * 5.6, 35), (.8, 1, 70))
    box(k("CorrodedMetal"), (2.3, 14, 11), (.5, 18, 22)); box(k("Slate"), (2.6, 14, 11), (.3, .3, 22)); ladder(k, 3.6, -30, 0, 70, n=(1, 0, 0)); k.done(.35)

    # ------------------------------------------------ третий блок: поднимается из-за машзала, 64 x 60, верх 112
    rng = random.Random(5); k = K("Unit3b"); block(k, "NppSiding", -32, 32, -30, 30, 0, 92, sides="FLRB"); parapet(k, -32, 32, -30, 30, 92, 2.4); block(k, "NppShield", -20, 26, -20, 24, 92, 112, sides="FLRB"); parapet(k, -20, 26, -20, 24, 112, 1.8)
    for z in (84, 74): ribbon(k, -30, 30, -30.2, z, 4, z, 6)
    for i in range(9): box(k("Concrete"), (-32 + i * 8, -30.4, 46), (1, 1, 92))
    for i in range(4): lathe(k("Metal"), (-27, -20 + i * 11, 92), (-27, -20 + i * 11, 104), ((0, 1.6), (.84, 1.6), (.86, 2.5), (1, 2.5)), 12)
    rail(k, ((-31, -29.4, 94.4), (31, -29.4, 94.4), (31, 29.4, 94.4)), 2.8); junk(k, -30, -22, -26, 26, 92.3, 0); k.done(.35)

    # ------------------------------------------------ химводоочистка: тёмная башня с белыми поясами
    rng = random.Random(8); k = K("DarkBlock"); block(k, "NppDark", -24, 24, -29, 29, 0, 106, sides="FLRB"); parapet(k, -24, 24, -29, 29, 106, 2.4, "NppDark")
    for z, h in ((92, 4), (82, 2.6), (66, 2.6)): box(k("Plaster"), (0, 0, z), (48.5, 58.5, h))
    for z in (92, 82): ribbon(k, -20, 20, -29.2, z - 5, 3, z, 5)
    for i in range(5): box(k("NppDark"), (-24 + i * 12, -29.4, 53), (1.2, 1, 106))
    box(k("CorrodedMetal"), (0, -29.4, 9), (15, .6, 18)); box(k("Slate"), (0, -29.8, 9), (.3, .3, 18)); box(k("Concrete"), (0, -31, 19), (18, 4, .8)); box(k("Concrete"), (0, -2, 111), (18, 24, 8)); junk(k, -20, 20, -24, 24, 106.4, 14)
    block(k, "NppSiding", 24, 46, -20, 24, 0, 66); parapet(k, 24, 46, -20, 24, 66, 2); ribbon(k, 28, 42, -20.2, 60, 3.4, 4, 4.6); block(k, "Concrete", 24, 50, -30, -20, 0, 20, sides="FR"); parapet(k, 24, 50, -30, -20, 20, 1.4); block(k, "Concrete", 46, 56, -20, 24, 0, 34, sides="FR"); parapet(k, 46, 56, -20, 24, 34, 1.4)
    for z in (14, 26): box(k("Slate"), (56.1, 2, z), (.4, 42, 2))
    box(k("Slate"), (37, -30.2, 6), (8, .4, 12)); pipe(k, "CorrodedMetal", [(26, -22, 20), (26, -22, 100), (22, -22, 108)], 1.1, 8); ladder(k, -24.2, 8, 0, 106, n=(-1, 0, 0)); k.done(.35)

if PART == "yard":
    # ------------------------------------------------ АБК: семь этажей, ленточные окна, тарелка на крыше. 60 x 26 x 62
    rng = random.Random(12); k = K("Office"); block(k, "NppSiding", -30, 30, -13, 13, 0, 62, sides="FLRB"); parapet(k, -30, 30, -13, 13, 62, 2)
    for i in range(7): z = 7 + i * 8; ribbon(k, -28, 28, -13.2, z, 4.4, i, 4.7)
    for i in range(7):   # задний фасад: те же ленты, повёрнутые
        z = 7 + i * 8; tmp = K("t"); ribbon(tmp, -28, 28, -13.2, z, 4.4, i + 40, 4.7)
        for m, me in tmp.m.items(): k(m).v += [(-x, -y, zz) for x, y, zz in me.v]; b = len(k(m).v) - len(me.v); k(m).f += [tuple(b + q for q in f_) for f_ in me.f]; k(m).uv += me.uv
    for s in (-1, 1):   # торцы: лестничная клетка во всю высоту и окна по этажам
        box(k("Slate"), (s * 30, 3, 32), (.5, 5, 50)); box(k("Glass"), (s * 30.3, 3, 32), (.1, 4.4, 49)); [box(k("Metal"), (s * 30.4, 3, 9 + q * 4), (.2, 5, .3)) for q in range(13)]; [box(k("Metal"), (s * 30.4, 3 + q * 2.4, 32), (.24, .3, 50)) for q in (-1, 0, 1)]
        for i in range(7):
            q = rng.random(); z = 7 + i * 8; box(k("Slate"), (s * 30, -6, z), (.5, 5, 4.4)); box(k("Concrete"), (s * 30.3, -6, z - 2.4), (.8, 5.8, .4))
            if q < .7: box(k("Glass"), (s * 30.3, -6, z), (.1, 4.6, 4)); [box(k("Metal"), (s * 30.4, -6 + w * 2.4, z), (.2, .28, 4.4)) for w in (-1, 0, 1)]
    box(k("Concrete"), (0, -15, 9.4), (16, 5, .8)); box(k("Slate"), (0, -13.4, 4), (10, .4, 8)); [box(k("Concrete"), (s * 7, -16.6, 4.6), (1, 1, 9)) for s in (-1, 1)]; block(k, "Concrete", -14, 2, -6, 8, 62, 71, False)
    g = k("Metal"); lattice(k("CorrodedMetal"), (16, 0, 62), 7, 4, 2, 3); d = Vector((.35, -.75, .56)).normalized(); o = Vector((16, 0, 70)); prof = [(0, .3), (.25, 2.4), (.8, 4.4), (1.8, 6.4)]; lathe(g, o, o + d, prof, 18, False); dish = Mesh(); lathe(dish, o + d * .1, o + d * 1.1, prof, 18, False); [g.face([dish.v[i] for i in f_][::-1], Q) for f_ in dish.f]
    for i in range(3): a = i * 2.09; u = d.orthogonal().normalized(); v = d.cross(u); bar(k("CorrodedMetal"), o + d * 1.7 + (u * math.cos(a) + v * math.sin(a)) * 6, o + d * 6, .16)
    rail(k, ((-29, -12.4, 64), (29, -12.4, 64)), 2.4); k.done(.35)

    # ------------------------------------------------ цех с рядом вентиляторных градирен на крыше, 90 x 34 x 28
    rng = random.Random(15); k = K("Works"); block(k, "NppSiding", -45, 45, -17, 17, 0, 28, sides="FLRB"); parapet(k, -45, 45, -17, 17, 28, 1.6)
    ribbon(k, -43, 20, -17.2, 20, 5, 1, 6); ribbon(k, -43, -4, -17.2, 8, 4, 2, 6)
    for x in (6, 30): box(k("CorrodedMetal"), (x, -17.4, 7), (12, .5, 14)); box(k("Slate"), (x, -17.7, 7), (.2, .3, 14))
    for i in range(10): box(k("Concrete"), (-45 + i * 10, -17.4, 14), (1, 1, 28))
    for i in range(7):
        x = -36 + i * 12; block(k, "CorrodedMetal", x - 5, x + 5, -7, 7, 32, 42, False, False); [bar(k("CorrodedMetal"), (x + a * 4.6, b * 6.6, 28), (x + a * 4.6, b * 6.6, 32), .5) for a, b in C4]; [box(k("Slate"), (x, -7.1, 33.6 + q * 1.6), (9.4, .3, .5)) for q in range(5)]; cyl(k("CorrodedMetal"), (x, 0, 42), (x, 0, 43.6), 4, 16); cyl(k("Slate"), (x, 0, 43.5), (x, 0, 43.7), 3.6, 16)
    pipe(k, "Metal", [(-40, 10, 30), (40, 10, 30)], 1, 8); k.done(.35)

    # ------------------------------------------------ большой бак R 16 x 22: люки по кругу, лестница, ограждение
    rng = random.Random(17); k = K("Tank"); m = k("NppTank"); lathe(m, (0, 0, 0), (0, 0, 22), ((0, 16), (1, 16)), 40, False); lathe(k("Slate"), (0, 0, 21.6), (0, 0, 23), ((0, 16), (1, .05)), 40, False)
    for z in (.4, 7.3, 14.6, 21.6): lathe(k("CorrodedMetal"), (0, 0, z), (0, 0, z + .6), ((0, 16), (0, 16.45), (1, 16.45), (1, 16)), 40, False)
    for i in range(7):
        a = i * 6.2832 / 7; p = Vector((math.cos(a) * 11.4, math.sin(a) * 11.4, 21.9)); lathe(k("CorrodedMetal"), p, p + Vector((0, 0, .9)), ((0, 1.7), (.5, 1.7), (.5, 2.2), (1, 2.2), (1, 1.3)), 14, False); cyl(k("NppTank"), p, p + Vector((0, 0, 1.2)), 1.25, 12)
        for q in range(8): b = q * .785; c = p + Vector((math.cos(b) * 1.9, math.sin(b) * 1.9, 1)); box(k("Metal"), c, (.4, .4, .4))
    ladder(k, 0, -16, 0, 22); 
    for i in range(5): a0, a1 = -1.9 + i * .1 + (0 if i < 2 else .42), -1.8 + i * .1 + (0 if i < 2 else .42); A, B = Vector((math.cos(a0) * 15.8, math.sin(a0) * 15.8, 22)), Vector((math.cos(a1) * 15.8, math.sin(a1) * 15.8, 22)); rail(k, (A, B), 3, 9)
    pipe(k, "CorrodedMetal", [(15.6, 0, 3), (19.6, 0, 3), (19.6, 0, 0)], 1); pipe(k, "CorrodedMetal", [(15.6, 4, 18), (18, 4, 18), (18, 4, 0)], .6, 8)
    film_n = 40
    for i in range(film_n):   # потёки по окружности
        a, b = i / film_n * 6.2832, (i + 1) / film_n * 6.2832; A, B = Vector((math.cos(a) * 16.12, math.sin(a) * 16.12, 0)), Vector((math.cos(b) * 16.12, math.sin(b) * 16.12, 0)); z = Vector((0, 0, 21.6)); u0, u1 = i / film_n * 2, (i + 1) / film_n * 2; k("Grime").face([A, B, B + z, A + z], [(u0, 0), (u1, 0), (u1, 1), (u0, 1)])
    for i in range(4): sol(k, (0, 0, 11), (31, 12.8, 22), i * math.pi / 4)
    k.done(.5)
    # узкий бак из гофрированной стали R 6 x 24
    rng = random.Random(18); k = K("Silo2"); m = k("Metal"); n = 48
    for i in range(n): a, b = i / n * 6.2832, (i + 1) / n * 6.2832; ra, rb = 6 + (i % 2) * .22, 6 + ((i + 1) % 2) * .22; m.face([Vector((math.cos(a) * ra, math.sin(a) * ra, 0)), Vector((math.cos(b) * rb, math.sin(b) * rb, 0)), Vector((math.cos(b) * rb, math.sin(b) * rb, 24)), Vector((math.cos(a) * ra, math.sin(a) * ra, 24))], Q)
    lathe(k("Slate"), (0, 0, 24), (0, 0, 26), ((0, 6.3), (1, .1)), 24, False); [lathe(k("CorrodedMetal"), (0, 0, z), (0, 0, z + .4), ((0, 6.1), (0, 6.5), (1, 6.5), (1, 6.1)), 24, False) for z in (0, 12, 23.7)]; cyl(k("CorrodedMetal"), (0, 0, 25), (0, 0, 27.4), .8, 10); sol(k, (0, 0, 12), (11, 9, 24)); sol(k, (0, 0, 12), (9, 11, 24)); k.done(.3)

    # ------------------------------------------------ эстакада: пролёт 24 вдоль X, опора слева, две трубы и лоток
    def rack(name, wreck):
        global rng; rng = random.Random(name); k = K(name); c = k("Concrete")
        for y in (-3.4, 3.4): box(c, (-12, y, 6.6), (1.5, 1.5, 13.2)); box(c, (-12, y, .4), (3, 3, 1))
        box(c, (-12, 0, 13.6), (1.9, 11.6, 1.6)); box(c, (0, 0, 14.7), (24, 3.4, .5)); [box(c, (0, s * 1.6, 15.3), (24, .4, 1.2)) for s in (-1, 1)]
        for i in range(6): box(k("Rubber"), (-11.8 + i * 4, 0, 14.96), (.16, 3, .04))
        for s in (-1, 1):
            if wreck and s > 0: cyl(k("CorrodedMetal"), (-12, 3.9, 16), (-4, 3.9, 16), 1.5, 12); cyl(k("CorrodedMetal"), (-3, 4.6, 15), (9, 6, 1.6), 1.5, 12)
            else: cyl(k("NppTank"), (-12, s * 3.9, 16), (12, s * 3.9, 16), 1.5, 12); [cyl(k("CorrodedMetal"), (x - .3, s * 3.9, 16), (x + .3, s * 3.9, 16), 1.8, 12) for x in (-6, 6)]
        sol(k, (-12, 3.4, 6.6), (1.5, 1.5, 13.2)); sol(k, (-12, -3.4, 6.6), (1.5, 1.5, 13.2)); sol(k, (0, 0, 15), (24, 10, 2.6)); k.done(.5)
    rack("Rack", False); rack("RackBroken", True)
    k = K("RackBend"); rng = random.Random(2); c = k("Concrete")   # поворот: вход с -X, выход в +Y
    for x, y in ((-3.4, -3.4), (3.4, -3.4), (3.4, 3.4), (-3.4, 3.4)): box(c, (x, y, 6.6), (1.4, 1.4, 13.2))
    box(c, (0, 0, 13.8), (11.6, 11.6, 1.2)); sol(k, (0, 0, 7), (9, 9, 14)); sol(k, (0, 0, 15), (11.6, 11.6, 3.4))
    pipe(k, "NppTank", [(-6, 3.9, 16), (-3.9, 3.9, 16), (-3.9, 6, 16)], 1.5, 12); pipe(k, "NppTank", [(-6, -3.9, 16), (3.9, -3.9, 16), (3.9, 6, 16)], 1.5, 12); k.done(.5)
    k = K("RackDown"); pipe(k, "NppTank", [(0, -3.9, 16), (4, -3.9, 16), (4, -3.9, 0)], 1.5, 12); pipe(k, "NppTank", [(0, 3.9, 16), (7, 3.9, 16), (7, 3.9, 0)], 1.5, 12); [box(k("Concrete"), p, (5, 5, 1.4)) for p in ((4, -3.9, .4), (7, 3.9, .4))]; [cyl(k("CorrodedMetal"), p, (p[0], p[1], p[2] + .6), 2.1, 12) for p in ((4, -3.9, 4), (7, 3.9, 4), (4, -3.9, 10), (7, 3.9, 10))]; sol(k, (4, -3.9, 8), (3, 3, 16)); sol(k, (7, 3.9, 8), (3, 3, 16)); k.done(.5)

    # ------------------------------------------------ пути: 16 вдоль X; кран на кровле; мачта на растяжках; прожекторная мачта
    rng = random.Random(4); k = K("RailTrack")
    prism(k("Pebble"), [(-5, -.4), (5, -.4), (3.6, .5), (-3.6, .5)], -8.1, 8.1); [box(k("Wood"), (-7 + i * 2, rng.uniform(-.1, .1), .62), (.95, 7.6, .4), (0, 0, rng.uniform(-.04, .04))) for i in range(8)]
    for s in (-1, 1): box(k("CorrodedMetal"), (0, s * 2.4, 1.02), (16.1, .5, .12)); box(k("CorrodedMetal"), (0, s * 2.4, 1.2), (16.1, .16, .4)); box(k("Metal"), (0, s * 2.4, 1.42), (16.1, .34, .16))
    k.done(.4)
    k = K("RoofCrane"); g = k("CorrodedMetal"); lattice(g, (0, 0, 0), 26, 3.4, 3, 8); box(g, (0, 0, 27), (4.4, 4.4, 2)); box(k("Metal"), (2.6, -2.8, 29.6), (3, 3, 3.6)); box(k("Glass"), (2.6, -4.35, 30), (2.4, .1, 2)); lattice(g, (1, 0, 29), 38, 2.4, 1.4, 12, .28, (1, 0, .03)); lattice(g, (-1, 0, 29), 13, 2.4, 2, 4, .28, (-1, 0, 0)); box(k("Concrete"), (-12, 0, 27.6), (4, 3, 4)); lattice(g, (0, 0, 28), 10, 2.4, .6, 3, .28)
    for x in (36, 20, -13): bar(g, (0, 0, 38), (x, 0, 30.6), .16)
    bar(g, (30, 0, 29), (30, 0, 12), .12); box(g, (30, 0, 11), (1.2, 1.2, 2)); k.done(.4)
    k = K("GuyMast"); g = k("CorrodedMetal"); lattice(g, (0, 0, 0), 116, 4, 2.4, 26, .3); box(k("Concrete"), (0, 0, .6), (8, 8, 1.4))
    for z in (62, 100, 112): R = 4.4; box(g, (0, 0, z), (R * 1.6, R * 1.6, .4)); rail(k, [(a * R * .8, b * R * .8, z) for a, b in (*C4, C4[0])], 2.8, 4); [box(k("Metal"), (a * 3.4, b * 3.4, z + 2), (1.4, 1.4, 1.8)) for a, b in C4[::2]]
    for z in (60, 98):
        for a, b in C4: bar(g, (a, b, z), (a * z * .42, b * z * .42, .6), .14)
    for z in (60, 98):
        for a, b in C4: box(k("Concrete"), (a * z * .42, b * z * .42, .5), (3, 3, 1.6))
    sol(k, (0, 0, 58), (4, 4, 116)); k.done(.4)
    k = K("FloodPole"); g = k("CorrodedMetal"); lattice(g, (0, 0, 0), 40, 3.4, 1.8, 10, .24); box(k("Concrete"), (0, 0, .4), (6, 6, 1)); box(g, (0, -.6, 41), (8, 1, .5)); [box(k("Metal"), (-3 + i * 2, -1.6, 41.6), (1.5, 1.2, 1.5), (.4, 0, 0)) for i in range(4)]; [box(k("Glass"), (-3 + i * 2, -2.2, 41.3), (1.2, .1, 1.2), (.4, 0, 0)) for i in range(4)]; sol(k, (0, 0, 20), (3, 3, 40)); k.done(.4)

    # ------------------------------------------------ железные сараи с двускатной крышей, подпорная стенка, бордюр
    rng = random.Random(6); k = K("Shed"); m = k("NppShield"); prism(m, [(-6, 0), (6, 0), (6, 11), (0, 14.4), (-6, 11)], -7, 7, "y"); prism(k("CorrodedMetal"), [(-6.8, 10.8), (0, 14.7), (6.8, 10.8), (6.8, 11.2), (0, 15.2), (-6.8, 11.2)], -7.8, 7.8, "y"); box(k("CorrodedMetal"), (0, -7.2, 4.4), (6, .4, 8.8)); box(k("Slate"), (0, -7.45, 4.4), (.2, .2, 8.8)); sol(k, (0, 0, 6), (12, 14, 12)); film(k, (-6, -7, 0), (1, 0, 0), (0, -1, 0), 12, 11); film(k, (6, -7, 0), (0, 1, 0), (1, 0, 0), 14, 11); film(k, (-6, 7, 0), (0, -1, 0), (-1, 0, 0), 14, 11); k.done(.35)
    k = K("LowWall"); c = k("Concrete"); [box(c, (-8 + i * 4 + 2 - 2 + 0, 0, 2.6), (3.9, 1, 5.6), (0, rng.uniform(-.01, .01), 0)) for i in range(5)]; box(c, (0, 0, 5.6), (20, 1.5, .6)); film(k, (-10, -.5, 0), (1, 0, 0), (0, -1, 0), 20, 5.4, d=.1); film(k, (10, .5, 0), (-1, 0, 0), (0, 1, 0), 20, 5.4, d=.1); sol(k, (0, 0, 2.8), (20, 1.2, 6)); k.done(.35)
    k = K("Curb"); [box(k("Concrete"), (-6 + i * 4, rng.uniform(-.05, .05), .2), (3.86, .7, 1), (0, 0, rng.uniform(-.02, .02))) for i in range(4)]; k.done(.3)

# ---------------------------------------------------------------- потёки: сверху плотные, книзу тают
W_, H_ = 1024, 1024; y = np.mgrid[0:H_, 0:W_][0] / H_
def soft(a, r):   # размыть вдоль стены: у подтёка нет резкого края
    return sum(np.roll(a, i, 1) for i in range(-r, r + 1)) / (2 * r + 1)
thin = noise(H_, W_, 34, 601, 4, .6, stretch=(30, 1)); wide_ = noise(H_, W_, 9, 602, 4, .6, stretch=(24, 1)); fine = noise(H_, W_, 80, 603, 3, .6); length = noise(4, W_, 40, 604, 3)[1][None, :]
length = soft(np.repeat(length, 4, 0), 14)[:1]; a = np.clip(soft(smooth(thin, .42, .95), 2) * .5 + soft(smooth(wide_, .4, .95), 16) * .42, 0, 1) * (1 - smooth(y, .02 + .25 * length, .5 + .7 * length)); a = np.maximum(a, (1 - smooth(y, 0, .05)) * .4); a = np.maximum(a, smooth(y + (soft(wide_, 20) - .5) * .2, .8, 1.05) * .5); a *= .72 + .28 * fine
col = ramp(thin * .5 + fine * .5, (0, rgb(34, 33, 30)), (1, rgb(66, 60, 52))); save("npp_grime", np.dstack([col, a * .8]))
grime = material("Grime", load("npp_grime"), roughness=.95); nt = grime.node_tree; t = next(n for n in nt.nodes if n.type == "TEX_IMAGE"); nt.links.new(t.outputs["Alpha"], next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs["Alpha"])
objs = [o for L in items.values() for o in L]
for o in objs:
    if o.name.endswith("__Grime"): o.data.materials.clear(); o.data.materials.append(grime)
    if tris(o) > 9000: print("TRIS", o.name, tris(o))
print("TOTAL", sum(tris(o) for o in objs), "MAX", max(tris(o) for o in objs), "MESHES", len(objs)); export("npp_" + PART, objs, "AUTO")
with open(os.path.join(OUT, "npp_%s.luau" % PART), "w", encoding="utf-8", newline="\n") as fh:
    for o in objs:
        V = np.array([v.co for v in o.data.vertices]); lo, hi = V.min(0), V.max(0); c = (lo + hi) / 2; s = hi - lo; fh.write('\t%s = { V3(%.3f, %.3f, %.3f), V3(%.3f, %.3f, %.3f) },\n' % (o.name, c[0], c[2], -c[1], s[0], s[2], s[1]))
    fh.write("-- SOLID\n")
    for n, L in SOL.items(): fh.write("\t%s = {\n" % n + "".join("\t\t{ " + ", ".join("%g" % round(v, 2) for v in (s if s[6] else s[:6])) + " },\n" for s in L) + "\t},\n")

if "render" in args:   # снимки для проверки глазами
    C_ = {"Concrete": (.36, .36, .34), "Plaster": (.55, .2, .16), "Glass": (.03, .05, .06), "Slate": (.03, .03, .03), "Wood": (.2, .16, .12), "Pebble": (.25, .24, .22), "CorrodedMetal": (.24, .14, .09), "Metal": (.42, .43, .42), "Rubber": (.05, .05, .05), "NppSiding": (.55, .55, .52), "NppShield": (.33, .34, .34), "NppDark": (.08, .08, .085), "NppTank": (.3, .18, .11)}
    mats = {}
    for o in objs:
        m = o.name.split("__")[1]
        if m == "Grime": continue
        if m not in mats: mats[m] = bpy.data.materials.new(m); mats[m].diffuse_color = (*C_[m], 1)
        o.data.materials.clear(); o.data.materials.append(mats[m])
    sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sh_ = sc.display.shading; sh_.light = "STUDIO"; sh_.color_type = "MATERIAL"; sh_.show_cavity = True; sh_.show_backface_culling = True; sh_.show_shadows = True
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 3000; cam.data.lens = 40; sc.render.resolution_x, sc.render.resolution_y = 760, 560; sc.render.image_settings.file_format = "JPEG"; os.makedirs(os.path.join(OUT, "npp"), exist_ok=True)
    for name, L in items.items():
        for o in objs: o.hide_render = o not in L or o.name.endswith("Grime")
        V = [v.co for o in L for v in o.data.vertices]; lo = Vector([min(v[a] for v in V) for a in range(3)]); hi = Vector([max(v[a] for v in V) for a in range(3)]); ctr = (lo + hi) / 2; d = Vector((-.5, -1, .32)).normalized() * (hi - lo).length * 1.15
        cam.location = ctr + d; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); sc.render.filepath = os.path.join(OUT, "npp", name + ".jpg"); bpy.ops.render.render(write_still=True)
