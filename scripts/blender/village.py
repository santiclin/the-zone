"""Деревенский набор: крыльцо, наличники, ставни, мебель, двор, мостик, настил, придорожная будка.
blender -b --factory-startup --python scripts/blender/village.py -- village [имя предмета для просмотра]
Формы и дерево берутся из camp.py. Сетки Camp_<Предмет>__<Материал>, начало координат у каждого описано рядом."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
import camp
from camp import *
from camp import mat as camp_mat, noise as pic_noise
from zonelib import noise as fbm
ONLY = sys.argv[sys.argv.index("--") + 2:]
V = Vector


# ---------------------------------------------------------------- текстуры
def paint():
    """Голубая масляная краска в пять слоёв: облезла до серого дерева, волосяные трещины вдоль волокон."""
    H, W = 1024, 512; grain = fbm(H, W, 40, 132, 5, .66, stretch=(16, 1)); wear = fbm(H, W, 7, 133, 6, .6, stretch=(4, 1)); fine = fbm(H, W, 120, 134, 3, .6, stretch=(9, 1))
    gone = smooth(wear * .72 + grain * .28, .5, .54); edge = smooth(wear * .72 + grain * .28, .45, .5) * (1 - gone)
    wood = ramp(grain * .6 + fine * .4, (0, rgb(70, 62, 52)), (1, rgb(150, 138, 118))); col = ramp(fbm(H, W, 5, 135, 5), (0, rgb(62, 96, 112)), (1, rgb(104, 142, 150)))
    col = mix(col, rgb(170, 178, 168), edge * .6); col = mix(col, wood, gone); col = mix(col, col * .55, smooth(fbm(H, W, 4, 136, 5), .62, .9) * .7)
    return material("paint", save("camp_paint", col), save("camp_paint_n", normal_map((1 - gone) * .35 + grain * .3, 5), False), save("camp_paint_r", .62 + .3 * gone, False))


def rug():
    """Настенный ковёр: тёмно-красное поле, медальоны, кайма, ворс и выцветшая полоса."""
    H, W = 640, 1024; y, x = np.mgrid[0:H, 0:W]; u, v = x / W * 2 - 1, y / H * 2 - 1; au, av = np.abs(u) * 1.6, np.abs(v)
    step = lambda a, n: np.floor(a * n) / n
    U, Vv = step(au, 48), step(av, 48); col = np.ones((H, W, 3)) * rgb(108, 26, 24)
    lace = (np.sin(U * 26) * np.sin(Vv * 26) > .45); col = mix(col, rgb(48, 30, 40), lace * .8)
    for cx, r in ((0, .52), (.98, .3)):
        d = np.abs(U - cx) + Vv * .92; ring = np.floor(d / r * 7).astype(int)
        for i, c in enumerate(((196, 160, 104), (30, 38, 58), (150, 44, 32), (204, 178, 128), (58, 72, 60), (120, 28, 26), (200, 170, 112))): col = mix(col, rgb(*c), ((ring == i) & (d < r)) * 1.0)
    edge = np.maximum(U / 1.6, Vv)
    for a, b, c in ((.8, .83, (198, 164, 108)), (.83, .93, (34, 34, 52)), (.93, .96, (198, 164, 108)), (.96, 1.1, (92, 22, 22))): col = mix(col, rgb(*c), ((edge >= a) & (edge < b)) * 1.0)
    zig = (np.abs(((U + Vv) * 9) % 1 - .5) < .16) & (edge > .84) & (edge < .92); col = mix(col, rgb(172, 62, 44), zig * 1.0)
    pile = fbm(H, W, 200, 141, 2); age = fbm(H, W, 3, 142, 5); col = col * (.72 + .5 * pile[..., None]); g = col.mean(2, keepdims=True); col = mix(col, g * rgb(255, 240, 215), .18 + age * .25)
    return material("rug", save("camp_rug", col), save("camp_rug_n", normal_map(pile, 3), False), None, roughness=.98)


def cloth():
    n = 512; y, x = np.mgrid[0:n, 0:n]; weave = (np.sin(x * np.pi / 2) * np.sin(y * np.pi / 2) + 1) / 2; f = fbm(n, n, 5, 151, 6); col = ramp(f, (0, rgb(104, 98, 82)), (.5, rgb(148, 142, 124)), (1, rgb(178, 172, 154))); col = mix(col, rgb(82, 70, 52), smooth(fbm(n, n, 4, 152, 5), .66, .9) * .6)
    return material("cloth", save("camp_cloth", col * (.85 + .2 * weave[..., None])), save("camp_cloth_n", normal_map(fbm(n, n, 9, 153, 5), 3), False), None, roughness=.97)


def lath():
    """Место, где штукатурка отвалилась: дранка крест-накрест, глина, рваный край."""
    n = 1024; y, x = np.mgrid[0:n, 0:n] / n; w = fbm(n, n, 6, 161, 4) * .02; a, b = ((x + y) * 9 + w * 20) % 1, ((x - y) * 9 + w * 20) % 1; s1, s2 = smooth(np.abs(a - .5), .2, .26), smooth(np.abs(b - .5), .2, .26); g = fbm(n, n, 60, 162, 4)
    clay = ramp(fbm(n, n, 12, 163, 6), (0, rgb(92, 72, 52)), (1, rgb(150, 124, 92))); wood = ramp(g, (0, rgb(84, 70, 54)), (1, rgb(160, 142, 114))); col = mix(clay * .7, wood * .82, 1 - s2); col = mix(col, wood, 1 - s1); clog = smooth(fbm(n, n, 7, 164, 5), .55, .62); col = mix(col, clay, clog); h = np.maximum((1 - s2) * .4, (1 - s1) * .75) * (1 - clog) + clog * (.6 + g * .1)
    return material("lath", save("camp_lath", col), save("camp_lath_n", normal_map(h, 9), False), None, roughness=.96)


EXTRA = {"Paint": paint, "Rug": rug, "Cloth": cloth, "Lath": lath, "Plaster": lambda: stock("Plaster", "vplaster", .95), "Brick": lambda: stock("Brick", "vbrick", .95),
         "Glass": lambda: material("jar", save("camp_jar", np.ones((8, 8, 3)) * rgb(92, 112, 92)), None, None, roughness=.12)}
def mat(n):
    if n in EXTRA and n not in camp.M: camp.M[n] = EXTRA[n]()
    return camp_mat(n)
camp.mat = mat


# ---------------------------------------------------------------- формы
def sheet(k, c, w, l, rot=(0, 0, 0), amp=.07, pitch=.46, m="Iron", bend=0.0, seed=0):
    """Гнутый лист профиля: w поперёк волны (X), l вдоль (Y). Виден с двух сторон."""
    R = Matrix.Rotation(rot[2], 3, "Z") @ Matrix.Rotation(rot[1], 3, "Y") @ Matrix.Rotation(rot[0], 3, "X"); n = max(6, int(w / pitch * 6)); c = V(c); me = k(m)
    P = lambda i, j: c + R @ V(((i / n - .5) * w, (j / 3 - .5) * l, math.sin(i / n * w / pitch * TAU) * amp + bend * (j / 3 - .5) ** 2 + mnoise.noise(V((i / n * w * .7 + seed, j, seed))) * .05))
    for i in range(n):
        for j in range(3):
            q = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)]; uv = [(a / n * w / 5 + seed * .3, b / 3 * l / 5) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            me.face(q, uv); d = R @ V((0, 0, -.03)); me.face([p + d for p in q[::-1]], uv[::-1])


def curve(k, m, outline, y0, y1, scale=(1.3, 3.2)):
    """Фигурная доска: контур (x, z) против часовой, толщина от y0 (перед) до y1."""
    me = k(m); uv = lambda p: (p[1] / scale[0], p[0] / scale[1]); f = [V((x, y0, z)) for x, z in outline]; b = [V((x, y1, z)) for x, z in outline]
    me.face(f, [uv(p) for p in outline]); me.face(b[::-1], [uv(p) for p in outline[::-1]])
    for i in range(len(outline)):
        j = (i + 1) % len(outline); L = (V(outline[j]) - V(outline[i])).length; me.face([f[j], f[i], b[i], b[j]], [(0, L / 3), (0, 0), (.08, 0), (.08, L / 3)])


def turned(k, m, c, prof, n=12, axis="z"):
    """Точёная деталь: профиль (радиус, высота)."""
    me = k(m); c = V(c); P = lambda r, h, a: c + V((math.cos(a) * r, math.sin(a) * r, h))
    for (r0, h0), (r1, h1) in zip(prof, prof[1:]):
        for i in range(n):
            a, b = i / n * TAU, (i + 1) / n * TAU; me.face([P(r0, h0, a), P(r0, h0, b), P(r1, h1, b), P(r1, h1, a)], [(i / n, h0 / 2), ((i + 1) / n, h0 / 2), ((i + 1) / n, h1 / 2), (i / n, h1 / 2)])


def drape(k, m, w, h, at, fold=.12, folds=3, uv=(3, 3), taper=0.0, seed=0, nx=14, nz=8, turn=0.0, two=True):
    """Ткань, висящая вниз от верхнего края: складки книзу глубже."""
    me = k(m); at = V(at); R = Matrix.Rotation(turn, 3, "Z")
    def P(i, j): x, z = i / nx - .5, j / nz; return at + R @ V((x * w * (1 + taper * z), math.sin(x * folds * TAU + seed) * fold * (.3 + z) + mnoise.noise(V((x * 3, z * 2, seed))) * fold, -z * h + math.sin(x * TAU * 1.5 + seed) * .05 * z))
    for i in range(nx):
        for j in range(nz):
            q = [P(i, j + 1), P(i + 1, j + 1), P(i + 1, j), P(i, j)]; t = [(a / nx * uv[0], 1 - b / nz * uv[1]) for a, b in ((i, j + 1), (i + 1, j + 1), (i + 1, j), (i, j))]; me.face(q, t)
            if two: me.face([p + V((0, .03, 0)) for p in q[::-1]], t[::-1])


def boards(k, x0, x1, z0, z1, y, t=.12, w=(.5, .8), m="Wood", skip=(), axis="x", lean=.012, ragged=.0):
    """Стена из вертикальных досок в плоскости XZ (axis x) или YZ (axis y)."""
    x, i = x0, 0
    while x < x1 - .05:
        q = min(rng.uniform(*w), x1 - x); q = x1 - x if x1 - x - q < .25 else q
        if i not in skip:
            h = z1 - z0 - rng.uniform(0, ragged); s = (q - .03, t, h) if axis == "x" else (t, q - .03, h); c = (x + q / 2, y + rng.uniform(-.015, .015), z0 + h / 2) if axis == "x" else (y + rng.uniform(-.015, .015), x + q / 2, z0 + h / 2)
            plank(k, c, s, (0, rng.uniform(-lean, lean), 0) if axis == "x" else (rng.uniform(-lean, lean), 0, 0), m=m, cuts=3)
        x += q; i += 1


ITEMS = {}
def item(f): ITEMS[f.__name__] = f; return f


@item
def Porch(k):   # 0 на уровне пола дома, у наружной стены по середине двери; вперёд = -Y
    D, W = 4.6, 7.4
    for y in (-.4, -2.4, -4.4): plank(k, (0, y, -.32), (W, .3, .34), cuts=5)
    y = -.02
    while y > -D: w = rng.uniform(.5, .66); plank(k, (rng.uniform(-.05, .05), y - w / 2, -.08), (W + rng.uniform(.05, .3), w - .035, .14), (0, 0, rng.uniform(-.006, .006)), cuts=5, warp=.015); y -= w
    for x in (-3.4, 0, 3.4):
        for yy in (-.6, -4.3): trunk(k, (x, yy, -1.3), (x, yy, -.45), .22, .2, "Wood", n=9, parts=3, seed=x + yy, lap=1)
    plank(k, (0, -D - .55, -.36), (4.4, .95, .15), (0, 0, .01), cuts=4); plank(k, (0, -D - .16, -.62), (4.2, .1, .5), cuts=3)   # ступень: земля на 0.65 ниже пола
    for s in (-1, 1): plank(k, (s * 1.9, -D - .55, -.62), (.3, .85, .5), cuts=1)
    for s in (-1, 1):   # столбы с фаской, перила, балясины
        turned(k, "Paint", (s * 3.4, -4.25, 0), [(.2, 0), (.24, .02), (.24, 1.0), (.15, 1.12), (.24, 1.25), (.15, 1.4), (.2, 1.6), (.17, 4.2), (.24, 4.4), (.15, 4.55), (.24, 4.7), (.24, 8.2)], 8)
        plank(k, (s * 3.4, -2.2, 2.75), (.3, 4.1, .16), m="Paint", cuts=3); plank(k, (s * 3.4, -2.2, .45), (.16, 4.1, .2), m="Paint", cuts=3)
        for i in range(6):
            if (s, i) != (1, 3): y = -.5 - i * .66; turned(k, "Paint", (s * 3.4, y, .5), [(.07, 0), (.12, .2), (.07, .4), (.13, 1.0), (.07, 1.6), (.12, 1.9), (.07, 2.2)], 7)
        plank(k, (s * 2.72, -4.25, 2.75), (1.15, .3, .16), m="Paint", cuts=1); plank(k, (s * 2.72, -4.25, .45), (1.15, .16, .2), m="Paint", cuts=1)
        for x in (2.45, 2.95): turned(k, "Paint", (s * x, -4.25, .5), [(.07, 0), (.12, .2), (.07, .4), (.13, 1.0), (.07, 1.6), (.12, 1.9), (.07, 2.2)], 7)
        plank(k, (s * 3.4, -2.2, 8.32), (.26, 4.9, .3), (-.17, 0, 0), cuts=3)
    plank(k, (0, -4.25, 8.05), (7.6, .28, .32), cuts=4)
    lace = [(-3.9, 7.95)] + [(-3.9 + i * .195, 7.62 - (.2 if i % 4 == 2 else .1 if i % 2 else 0)) for i in range(41)] + [(3.9, 7.95)]   # подзор
    for i in range(0, 40, 4): a = lace[1 + i:6 + i]; curve(k, "Paint", [(a[0][0], 7.95)] + a + [(a[-1][0], 7.95)], -4.47, -4.4)
    for i in range(4): sheet(k, (-3.0 + i * 2.0, -2.35, 8.72 + (i % 2) * .03), 2.12, 5.5, (.17, 0, rng.uniform(-.02, .02)), seed=i)
    for y in (-.9, -3.0): plank(k, (0, y, 8.72 + (y + 2.2) * .17), (7.6, .2, .16), cuts=3)
    plank(k, (2.35, -1.7, 1.45), (1.2, 2.6, .12), cuts=3)   # лавочка вдоль перил
    for y in (-.75, -2.65): plank(k, (2.35, y, .7), (1.0, .14, 1.4), cuts=1)
    for i, (x, z) in enumerate(((-2.6, .3), (-2.15, .28))): turned(k, "Iron", (x, -.62 - i * .1, 0), [(.0, .02), (.16, .02), (.2, .5), (.17, .5), (.15, .08), (0, .08)], 9)


@item
def Trim(k):   # окно в боковой стене: проём 5.4 x 4.5, 0 в середине проёма на лице стены, наружу = -Y
    P = "Paint"
    for s in (-1, 1): plank(k, (s * 3.02, -.09, -.1), (.62, .16, 5.1), m=P, cuts=3); plank(k, (s * 3.02, -.2, 0), (.22, .1, 4.6), m=P, cuts=3)
    plank(k, (0, -.26, -2.62), (7.3, .56, .16), m=P, cuts=3); curve(k, P, [(-3.4, -2.7), (-2.7, -3.15), (-1.2, -2.98), (0, -3.3), (1.2, -2.98), (2.7, -3.15), (3.4, -2.7)], -.2, 0)
    plank(k, (0, -.28, 2.52), (7.5, .6, .16), m=P, cuts=3)
    crown = [(-3.45, 2.6)] + [(3.45, 2.6), (3.4, 3.0), (2.7, 3.12), (2.35, 3.5), (1.75, 3.42), (1.35, 3.8), (.8, 3.85), (.45, 4.35), (0, 4.55), (-.45, 4.35), (-.8, 3.85), (-1.35, 3.8), (-1.75, 3.42), (-2.35, 3.5), (-2.7, 3.12), (-3.4, 3.0)]
    curve(k, P, crown, -.18, 0)
    for r, y in ((.42, -.23), (.26, -.29)): curve(k, "Wood", [(math.cos(i / 10 * TAU) * r, 3.4 + math.sin(i / 10 * TAU) * r) for i in range(10)], y, -.17)
    for s in (-1, 1): curve(k, "Wood", [(s * 1.9 + math.cos(i / 8 * TAU) * .2, 3.0 + math.sin(i / 8 * TAU) * .2) for i in range(8)], -.25, -.17)


@item
def BackWindow(k):   # рама в проём 4.55 x 4.7, 0 в середине на лице стены, наружу = -Y; одна створка забита досками
    P = "Paint"
    for s in (-1, 1): plank(k, (s * 2.12, .3, 0), (.3, .85, 4.7), m=P, cuts=2); plank(k, (0, .3, s * 2.2), (4.0, .85, .3), m=P, cuts=2)
    plank(k, (0, .3, 0), (.2, .3, 4.2), m=P, cuts=2); plank(k, (0, .3, .75), (4.0, .26, .16), m=P, cuts=2)
    plank(k, (0, -.22, -2.42), (4.9, .5, .14), m=P, cuts=2); plank(k, (0, -.1, 2.45), (4.9, .22, .4), m=P, cuts=2)
    for z, a in ((1.35, .05), (.35, -.09), (-.7, .04), (-1.6, -.03)): plank(k, (1.05, -.02, z), (2.5, .1, .62), (0, a, 0), cuts=2); [turned(k, "Iron", (x, -.1, z), [(.05, 0), (.05, .05), (0, .06)], 6) for x in (.1, 2.0)]


@item
def Shutter(k):   # створка 2.4 x 4.9, 0 на петле снизу-середине высоты, раскрыта вправо (+X), наружу = -Y
    x = .04
    for i in range(4): plank(k, (x + .29, -.08, rng.uniform(-.04, .04)), (.55, .12, 4.9), m="Paint", cuts=3); x += .585
    for z in (-1.7, 1.7): plank(k, (1.18, -.19, z), (2.2, .1, .42), m="Paint", cuts=2); plank(k, (.55, -.26, z), (1.15, .03, .16), m="Iron", j=0, cuts=1, scale=(3, 3))
    plank(k, (1.18, -.18, 0), (.36, .09, 3.75), (0, math.atan2(1.7, 3.0), 0), m="Paint", cuts=2)


@item
def Patch(k):   # отвалившаяся штукатурка: 0 в середине пятна, наружу = -Y
    n = 26; ring = []
    for i in range(n): a = i / n * TAU; r = 1 + mnoise.noise(V((math.cos(a) * 1.7, math.sin(a) * 1.7, 4))) * .55 + rng.uniform(-.07, .07); ring.append((math.cos(a) * 2.3 * r, math.sin(a) * 1.55 * r))
    k("Lath").face([V((x, -.02, z)) for x, z in ring], [(x / 5 + .5, z / 5 + .5) for x, z in ring]); me = k("Plaster")
    for i in range(n):
        j = (i + 1) % n; a, b = ring[i], ring[j]; o = lambda p, f: (p[0] * f, p[1] * f)
        A, B, C, D_ = V((a[0], -.02, a[1])), V((b[0], -.02, b[1])), V((o(b, 1.05)[0], -.13, o(b, 1.05)[1])), V((o(a, 1.05)[0], -.13, o(a, 1.05)[1])); E_, F_ = V((o(b, 1.22)[0], -.004, o(b, 1.22)[1])), V((o(a, 1.22)[0], -.004, o(a, 1.22)[1])); uv = lambda p: (p.x / 6, p.z / 6)
        me.face([A, B, C, D_], [uv(p) for p in (A, B, C, D_)]); me.face([D_, C, E_, F_], [uv(p) for p in (D_, C, E_, F_)])


@item
def WallRug(k):   # ковёр на стене 6 x 3.7, верхний край на z=0, лицо = -Y
    drape(k, "Rug", 6, 3.7, (0, -.06, 0), fold=.03, folds=2, uv=(1, 1), nx=16, nz=8, two=False); pipe(k, "Wood", [(-3.1, -.05, .03), (3.1, -.05, .03)], .06, 6)
    for i in range(30): x = -2.95 + i * .203; pipe(k, "Cloth", [(x, -.06, -3.68), (x + rng.uniform(-.03, .03), -.06, -3.9)], .018, 4)


def jar(k, x, y, z, r, h, m="Glass"): turned(k, m, (x, y, z), [(0, .01), (r, .01), (r, h * .72), (r * .62, h * .86), (r * .62, h), (0, h)], 10); turned(k, "Iron", (x, y, z), [(r * .7, h * .9), (r * .7, h * 1.05), (0, h * 1.05)], 10)
def tin(k, x, y, z, r, h): turned(k, "Iron", (x, y, z), [(0, 0), (r, 0), (r, h), (r * .92, h), (r * .92, h - .03), (0, h - .03)], 12)


@item
def Shelf(k):   # полка на стене: 0 у стены под нижней доской, наружу = -Y
    for z in (.1, 1.7): plank(k, (0, -.5, z), (4.4, .95, .12), cuts=3)
    for x in (-1.9, 1.9): plank(k, (x, -.5, 1.0), (.12, .85, 2.3), cuts=2)
    x = -1.6
    for r, h, g in ((.2, .75, 1), (.24, .9, 1), (.2, .5, 0), (.17, .42, 0), (.24, .85, 1), (.2, .55, 0)): (jar if g else tin)(k, x, -.5 + rng.uniform(-.1, .1), .16, r, h); x += .58
    x = -1.7
    for i in range(7): h, w = rng.uniform(.75, 1.0), rng.uniform(.12, .22); plank(k, (x + w / 2, -.42, 1.76 + h / 2), (w, .66, h), (0, .16 if i == 6 else 0, 0), m=("Rug", "Paint", "Cloth")[i % 3], cuts=1, j=.005); x += w + .015
    jar(k, .5, -.5, 1.76, .27, 1.0); tin(k, 1.1, -.45, 1.76, .24, .5); tin(k, 1.1, -.45, 2.26, .2, .4)


@item
def Stool(k):   # 0 на полу
    plank(k, (0, 0, 1.75), (1.35, 1.35, .14), cuts=2)
    for x in (-1, 1):
        for y in (-1, 1): plank(k, (x * .5, y * .5, .84), (.17, .17, 1.72), (y * .06, -x * .06, 0), cuts=2)
        plank(k, (x * .54, 0, .7), (.1, .95, .14), cuts=1); plank(k, (0, x * .54, .95), (.95, .1, .14), cuts=1)


@item
def Buffet(k):   # буфет 3.8 x 1.4 x 6.4, спина у стены y=0, лицо = -Y
    P = "Paint"
    for x in (-1.85, 1.85): plank(k, (x, -.72, 1.6), (.12, 1.4, 3.2), m=P, cuts=2); plank(k, (x, -.42, 4.9), (.12, .82, 2.7), m=P, cuts=2)
    plank(k, (0, -.76, 3.2), (4.0, 1.55, .14), cuts=3); plank(k, (0, -.72, .22), (3.6, 1.3, .12), cuts=2); plank(k, (0, -.04, 3.2), (3.7, .06, 6.2), m="Wood", cuts=2); plank(k, (0, -.42, 6.25), (4.1, 1.0, .16), m=P, cuts=2); plank(k, (0, -.42, 4.85), (3.6, .75, .09), cuts=2); plank(k, (0, -.42, 3.55), (3.6, .75, .09), cuts=2)
    for s in (-1, 1): plank(k, (s * .92, -1.42, 1.65), (1.72, .1, 2.7), m=P, cuts=2); plank(k, (s * .92, -1.49, 1.65), (1.2, .06, 2.1), m="Wood", cuts=1); turned(k, "Iron", (s * .2, -1.52, 1.7), [(.0, 0), (.08, .03), (.08, .1), (0, .13)], 8)
    a = Matrix.Rotation(1.0, 3, "Z"); plank(k, V((-1.8, -.86, 4.9)) + a @ V((.02, -.85, 0)), (.1, 1.7, 2.55), (0, 0, -.5), m=P, cuts=2)
    for i, x in enumerate((-1.3, -.7, -.1, .6, 1.3)): (jar if i % 2 else tin)(k, x, -.4, 3.62, .22, rng.uniform(.5, .85))
    for i, x in enumerate((-1.2, -.3, .5, 1.2)): turned(k, "Cloth", (x, -.42, 4.9), [(0, .02), (.14, .02), (.3, .34), (.27, .34), (.1, .06), (0, .06)], 10)
    for i in range(3): turned(k, "Cloth", (1.1, -.9, 3.27 + i * .05), [(0, .01), (.2, .01), (.42, .09), (.4, .11), (.18, .04), (0, .04)], 12)


@item
def Hooks(k):   # вешалка: доска на стене, z=0 середина доски, наружу = -Y
    plank(k, (0, -.06, 0), (3.6, .12, .5), m="Paint", cuts=2)
    for x in (-1.4, -.5, .4, 1.3): pipe(k, "Iron", [(x, -.1, .05), (x, -.32, 0), (x, -.38, .16)], .035, 5)
    drape(k, "Cloth", 1.5, 3.4, (-1.35, -.4, .02), fold=.16, folds=2.4, taper=.25, seed=2, uv=(1, 2)); drape(k, "Cloth", .42, 2.3, (-2.15, -.42, -.25), fold=.08, folds=1, seed=3, uv=(.4, 1.4), nx=6); drape(k, "Cloth", .42, 2.3, (-.55, -.42, -.25), fold=.08, folds=1, seed=4, uv=(.4, 1.4), nx=6)
    turned(k, "Cloth", (.4, -.42, -.42), [(.0, .5), (.3, .44), (.42, .2), (.42, 0), (.6, -.06), (.58, -.1), (.38, -.04)], 12); pipe(k, "Rope", [(1.3, -.36, .1), (1.02, -.3, -1.0), (1.3, -.34, -1.5), (1.58, -.3, -1.0), (1.3, -.36, .1)], .05, 5)


@item
def Woodpile(k):   # поленница 6.4 x 2.2 под навесом, спина y=0, 0 на земле
    for s in (-1, 1): plank(k, (s * 3.2, -1.9, 1.9), (.22, .22, 3.9), cuts=2); plank(k, (s * 3.2, -.15, 2.3), (.22, .22, 4.6), cuts=2)
    for y in (-.5, -1.6): plank(k, (0, y, .15), (6.4, .3, .24), cuts=3)
    r, row, z = .27, 0, .54
    while z < 3.3:
        x = -2.95 + (row % 2) * r
        while x < 2.95:
            if not (z > 2.6 and x > 1.2): q = r * rng.uniform(.82, 1.06); trunk(k, (x, -.1 + rng.uniform(-.1, .05), z), (x, -2.0 + rng.uniform(-.14, .1), z + rng.uniform(-.02, .02)), q, q * .95, n=8, parts=1, seed=x * 7 + z, wob=.09, lap=1, flat=rng.choice((None, .1, .3)))
            x += r * 2.03
        z += r * 1.76; row += 1
    for i in range(3): sheet(k, (-2.3 + i * 2.3, -1.05, 4.3), 2.45, 3.3, (.36, 0, rng.uniform(-.03, .03)), seed=20 + i)
    plank(k, (0, -.15, 4.5), (6.9, .2, .22), cuts=3); plank(k, (0, -1.9, 3.85), (6.9, .2, .22), cuts=3)


@item
def Outhouse(k):   # уборная 3.8 x 3.8 x 8, 0 на земле, дверь = -Y приоткрыта
    for x in (-1.8, 1.8):
        for y in (-1.8, 1.8): plank(k, (x, y, 3.8 + (.35 if y < 0 else 0)), (.24, .24, 7.6 + (.7 if y < 0 else 0)), cuts=2)
    boards(k, -1.95, 1.95, .1, 7.3, 1.95); boards(k, -1.95, 1.95, .1, 7.6, -1.95, axis="y", skip=(3,)); boards(k, -1.95, 1.95, .1, 7.6, 1.95, axis="y")
    plank(k, (0, -1.95, 7.75), (3.9, .14, .7), cuts=2); plank(k, (0, 1.0, 1.5), (3.6, 1.7, .14), cuts=2); plank(k, (0, .1, .8), (3.6, .12, 1.4), cuts=2); plank(k, (0, 0, .1), (3.7, 3.7, .16), cuts=2)
    R = Matrix.Rotation(-.85, 3, "Z"); hin = V((-1.62, -2.0, 0))   # дверь с окошком
    for i in range(5):
        x = .32 + i * .64; h = 7.0
        parts = [(.35 + h / 2, h)] if i != 2 else [(.35 + 2.55, 5.1), (6.75, 1.0)]
        for c, l in parts: plank(k, hin + R @ V((x, 0, c)), (.61, .11, l), (0, 0, -.85), cuts=3)
    for z in (1.4, 6.0): plank(k, hin + R @ V((1.6, .12, z)), (3.0, .1, .34), (0, 0, -.85), cuts=2); plank(k, hin + R @ V((.5, -.08, z)), (1.0, .03, .16), (0, 0, -.85), m="Iron", j=0, cuts=1, scale=(3, 3))
    for i in range(2): sheet(k, (-1.15 + i * 2.3, 0, 8.0), 2.4, 5.2, (-.11, 0, 0), seed=30 + i)
    for i in range(3): stone(k, (rng.uniform(-1.4, 1.4), -2.7 - i * .1, .02), (1.2, .9, .3), 50 + i)


def picket(k, broken):
    for s in ((-1, 1) if not broken else (-1,)): trunk(k, (s * 3.9, .12, -.8), (s * 3.9 + rng.uniform(-.08, .08), .12, 3.7), .2, .17, "Wood", n=9, parts=4, seed=s + broken * 5, lap=1)
    for z in (1.0, 2.8): plank(k, (0 if not broken else -.6, 0, z), (7.9 if not broken else 6.4, .12, .24), (0, .05 if broken else 0, 0), cuts=5)
    for i in range(13):
        x = -3.6 + i * .6
        if broken and i in (4, 5, 9, 11, 12) or not broken and i == 8: continue
        h = 3.75 + rng.uniform(-.12, .1); w = .19; tilt = rng.uniform(-.03, .03) + (.22 if broken and i == 8 else 0); c, s_ = math.cos(tilt), math.sin(tilt); t = [(-w, .1), (w, .1), (w, h - .3), (0, h), (-w, h - .3)]; curve(k, "Paint", [(x + a * c + b * s_, b * c - a * s_) for a, b in t], -.16, -.07)


@item
def Picket(k): picket(k, 0)     # секция штакетника 7.8, 0 на земле, лицо = -Y


@item
def PicketOld(k): picket(k, 1)


def board_fence(k, old):
    """Глухой забор 8 x 4.8: доски вразнобой внахлёст, две лаги сзади, столб слева. Лицо = -Y."""
    trunk(k, (-3.95, .22, -.9), (-3.95 + rng.uniform(-.08, .08), .22, 5.0), .2, .17, "Wood", n=9, parts=4, seed=60 + old, lap=1)
    for z in (1.1, 3.7): plank(k, (0, .16, z), (8.1, .13, .3), (0, rng.uniform(-.015, .015), 0), cuts=5)
    x, i = -4.0, 0
    while x < 3.9:
        w = min(rng.uniform(.5, .78), 4.02 - x); h = 4.75 - rng.uniform(0, .5) ** 1.2 - (rng.uniform(.6, 1.7) if old and i % 5 == 1 else 0); gone = old and i in (4, 5, 9)
        if not gone: plank(k, (x + w / 2, rng.choice((-.02, .05)), h / 2 + .06), (w + .02, .1, h), (rng.uniform(-.015, .015), rng.uniform(-.018, .018) + (.13 if old and i == 6 else 0), 0), cuts=4)
        x += w; i += 1
    if old: plank(k, (1.2, -.7, .16), (3.6, .1, .6), (.05, 0, .35), cuts=3)


@item
def BoardFence(k): board_fence(k, 0)     # секция глухого забора 8, 0 на земле, лицо = -Y


@item
def BoardFenceOld(k): board_fence(k, 1)


@item
def Washing(k):   # бельё на верёвке 9 длиной
    for s in (-1, 1): trunk(k, (s * 4.5, 0, -.5), (s * 4.62, 0, 6.2), .16, .13, "Wood", n=8, parts=5, seed=s * 3, lap=1); plank(k, (s * 4.6, 0, 5.9), (.16, 1.5, .16), cuts=2)
    for y in (-.55, .55): pipe(k, "Rope", [(-4.6 + 9.2 * i / 14, y, 5.95 - .45 * math.sin(i / 14 * math.pi)) for i in range(15)], .03, 5)
    drape(k, "Cloth", 3.4, 3.6, (-2.0, -.55, 5.62), fold=.1, folds=3, seed=1, uv=(2, 2)); drape(k, "Cloth", 1.7, 2.0, (1.0, -.55, 5.56), fold=.09, folds=2, seed=5, taper=.1, uv=(1, 1)); drape(k, "Cloth", .5, 1.2, (-.1, -.55, 5.5), fold=.05, folds=1, seed=6, uv=(.3, .6), nx=5, turn=.3); drape(k, "Cloth", .5, 1.2, (2.1, -.55, 5.6), fold=.05, folds=1, seed=7, uv=(.3, .6), nx=5, turn=-.3)
    for i, x in enumerate((-1.6, -.9, .8, 1.5)): drape(k, "Cloth", .62, 2.7 if i > 1 else 1.0, (x, .55, 5.58), fold=.07, folds=1, seed=8 + i, uv=(.4, 1.6), nx=6)


@item
def Footbridge(k):   # мостик 16 x 4.4 вдоль Y, настил на z=0, перила справа
    for x in (-1.6, 1.6): trunk(k, (x, -8.2, -.62), (x + .1, 8.2, -.6), .46, .38, seed=x, n=12, parts=10, lap=2)
    y = -8
    while y < 7.9:
        w = rng.uniform(.5, .74)
        if not (2.0 < y < 2.5): plank(k, (rng.uniform(-.1, .1), y + w / 2, -.08), (4.4 + rng.uniform(-.25, .3), w - .05, .16), (0, rng.uniform(-.012, .012), rng.uniform(-.02, .02)), cuts=4, warp=rng.uniform(0, .04))
        y += w
    for y in (-7.4, -2.5, 2.6, 7.4):
        trunk(k, (2.3, y, -2.2), (2.35, y, 3.5), .17, .14, "Wood", n=8, parts=5, seed=y, lap=1)
        if abs(y) < 5: trunk(k, (-1.9, y, -4.2), (-1.7, y, -.9), .26, .24, n=9, parts=3, seed=y + 9, lap=1); trunk(k, (1.9, y, -4.2), (1.7, y, -.9), .26, .24, n=9, parts=3, seed=y + 19, lap=1); trunk(k, (-2.4, y + .3, -1.2), (2.4, y + .3, -1.2), .2, .18, n=9, parts=5, seed=y + 29, lap=1)
    trunk(k, (2.34, -7.8, 3.3), (2.36, 7.8, 3.24), .13, .1, "Bark", n=8, parts=10, seed=61, wob=.05, lap=1); trunk(k, (2.3, -7.6, 1.7), (2.32, 2.7, 1.8), .1, .08, "Bark", n=7, parts=8, seed=62, wob=.05, lap=1); pipe(k, "Rope", [(2.5 + math.cos(i / 6 * TAU) * .2, -2.5 + math.sin(i / 6 * TAU) * .2, 3.1 + i * .012) for i in range(26)], .04, 5)


@item
def Boardwalk(k):   # секция болотного настила 8 x 3.6 вдоль Y, верх на z=0
    y = -4
    while y < 3.95: w = min(rng.uniform(.5, .72), 4 - y); w = 4 - y if 4 - y - w < .3 else w; plank(k, (rng.uniform(-.12, .12), y + w / 2, -.08), (3.6 + rng.uniform(-.2, .35), w - .05, .16), (rng.uniform(-.01, .01), rng.uniform(-.015, .015), rng.uniform(-.025, .025)), cuts=4, warp=rng.uniform(-.02, .04)); y += w
    for x in (-1.25, 1.25): plank(k, (x, 0, -.32), (.26, 8.1, .32), cuts=5)
    for y in (-3.2, 3.2):
        for s in (-1, 1): trunk(k, (s * 1.75, y, -5), (s * 1.68, y, .55 if s * y > 0 else .2), .2, .17, n=9, parts=5, seed=s * y, lap=1)
        plank(k, (0, y + .22, -.55), (3.9, .18, .3), cuts=2)


@item
def Booth(k):   # придорожная будка сталкеров 9 x 6, открыта вперёд (-Y), 0 на земле
    for x in (-4.3, 4.3): trunk(k, (x, -2.8, -.6), (x, -2.8, 7.9), .26, .22, "Wood", n=10, parts=5, seed=x, lap=1); trunk(k, (x, 2.8, -.6), (x, 2.8, 6.7), .26, .22, "Wood", n=10, parts=5, seed=x + 1, lap=1)
    boards(k, -4.4, 4.4, .1, 6.4, 2.9, skip=(5,), ragged=.2); boards(k, -2.8, 2.8, .1, 6.6, -4.4, axis="y"); boards(k, -2.8, 2.8, .1, 2.9, 4.4, axis="y"); boards(k, .6, 2.8, 2.9, 6.6, 4.4, axis="y")
    for x in (-4.3, 4.3): plank(k, (x, 0, 7.25), (.26, 7.4, .3), (-math.atan2(1.2, 5.6), 0, 0), cuts=4)
    for y, z in ((-2.8, 7.75), (0, 7.4), (2.8, 6.8)): plank(k, (0, y, z), (9.6, .22, .24), cuts=5)
    for i in range(5): sheet(k, (-4.1 + i * 2.05, -.1, 7.62 + (i % 2) * .03), 2.2, 7.6, (-math.atan2(1.2, 5.6), 0, rng.uniform(-.02, .02)), seed=40 + i)
    plank(k, (-.6, 2.2, 1.45), (7.0, 1.2, .15), cuts=4)   # лавка, стол из ящика, нары
    for x in (-3.6, -.6, 2.4): plank(k, (x, 2.2, .7), (.2, 1.0, 1.4), cuts=1)
    plank(k, (0, 0, .08), (8.6, 5.4, .1), m="Wood", cuts=5, scale=(1.3, 3.2)); drape(k, "Cloth", 4.0, 2.4, (-2.3, -2.95, 7.6), fold=.12, folds=3, seed=11, uv=(2, 1)); drape(k, "Cloth", 1.5, .9, (-2.2, 1.58, 1.56), fold=.05, folds=1, seed=12, uv=(1, .5), nx=8, nz=4)
    plank(k, (3.2, -1.2, 1.95), (1.7, 1.5, .12), cuts=2)
    for x in (2.55, 3.85):
        for y in (-1.8, -.6): plank(k, (x, y, .95), (.14, .14, 1.9), cuts=1)
    tin(k, 3.0, -1.1, 2.02, .16, .4); tin(k, 3.5, -1.4, 2.02, .15, .3); plank(k, (-4.55, .2, 5.0), (.06, 2.4, 1.5), m="Paint", cuts=1); jar(k, 3.5, -.8, 2.02, .13, .75)


for name, make in ITEMS.items():
    if ONLY and name not in ONLY: continue
    k = K(name); make(k); k.done(.6)
if not ONLY: export("village", objs, "JPEG")
elif len(ONLY) > 1: export("village_more", objs, "JPEG")
groups = {}
for o in objs: groups.setdefault(o.name.split("__")[0], []).append(o)
print("TRIS", {n: sum(tris(o) for o in g) for n, g in groups.items()})
with open(os.path.join(OUT, "village_centers.txt"), "w") as f:   # середина рамки в осях Roblox: x, z, -y
    for o in objs:
        lo, hi = [V([fn(c[i] for c in o.bound_box) for i in range(3)]) for fn in (min, max)]; c, s = (lo + hi) / 2, hi - lo; f.write(f"{o.name} {c.x:.4f} {c.z:.4f} {-c.y:.4f} {s.x:.4f} {s.z:.4f} {s.y:.4f}\n")
if ONLY: preview("village_" + ONLY[0], objs, (1000, 760), yaw=-32, pitch=16)
