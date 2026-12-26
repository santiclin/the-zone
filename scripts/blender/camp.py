"""Лагерь бродяг: брёвна у костра и колодец. Своя развёртка: волокна идут вдоль ствола и доски, на торцах годовые кольца.
blender -b --factory-startup --python scripts/blender/camp.py -- logs|well
Каждая сетка: Camp_<Предмет>__<Материал>, текстуры внутри файла."""
import sys, os, random
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector, Matrix, noise as mnoise
PART = sys.argv[sys.argv.index("--") + 1]
reset()
rng = random.Random(23)
TAU = math.tau


# ---------------------------------------------------------------- текстуры
def oldwood():
    """Старая доска и ошкуренное бревно: волокна вдоль v, трещины, сучки, серый налёт."""
    H, W = 1024, 512
    y, x = np.mgrid[0:H, 0:W]; knots = np.zeros((H, W)); bend = np.zeros((H, W)); r = np.random.default_rng(31)
    for _ in range(9):
        cy, cx, s = r.random() * H, r.random() * W, r.uniform(9, 20); dy, dx = (y - cy + H / 2) % H - H / 2, (x - cx + W / 2) % W - W / 2; d = np.hypot(dy / 1.9, dx)
        bend += np.sign(dx) * np.exp(-(d / (s * 2.6)) ** 2) * s * .9; knots = np.maximum(knots, 1 - smooth(d, s * .45, s * .8))
    grain = noise(H, W, 40, 32, 5, .66, stretch=(16, 1)); fine = noise(H, W, 130, 33, 3, .6, stretch=(12, 1)); ix = (x + bend).astype(int) % W; grain, fine = grain[y, ix], fine[y, ix]
    split = smooth(noise(H, W, 26, 34, 3, .5, stretch=(16, 1))[y, ix], .7, .77); wet = noise(H, W, 4, 35, 5); grey = smooth(noise(H, W, 5, 36, 5, stretch=(3, 1)), .35, .75)
    col = ramp(grain * .65 + fine * .35, (0, rgb(62, 47, 35)), (.5, rgb(112, 90, 68)), (1, rgb(150, 126, 98))); silver = ramp(grain * .6 + fine * .4, (0, rgb(66, 62, 56)), (1, rgb(158, 150, 136)))
    col = mix(col, silver, grey * .7); col = mix(col, rgb(38, 27, 20), knots * .75); col = mix(col, rgb(24, 19, 15), split * .85); col = mix(col, col * .62, smooth(wet, .6, .85) * .7); col = mix(col, rgb(76, 84, 48) * (.6 + .7 * fine[..., None]), smooth(noise(H, W, 6, 37, 6), .7, .86) * .5)
    h = grain * .55 + fine * .2 - split * .6 - knots * .12
    return material("oldwood", save("camp_wood", col), save("camp_wood_n", normal_map(h, 5), False), save("camp_wood_r", .84 + .12 * (1 - grain), False))


def bark():
    """Кора старой сосны: продольные борозды, чешуя, мох с теневой стороны, места, где кора отпала."""
    H, W = 1024, 512; y, x = np.mgrid[0:H, 0:W]; w1 = noise(H, W, 5, 71, 4, .55, stretch=(3, 1)); w2 = noise(H, W, 14, 72, 3, .5, stretch=(4, 1)); p = x / W * 15 + (w1 - .5) * 5 + (w2 - .5) * 1.5
    ridge = np.abs((p % 1) - .5) * 2; ridge = 1 - smooth(ridge, .5, .98); lace = noise(H, W, 11, 73, 3, .5, stretch=(2.4, 1)); ridge = np.maximum(ridge, smooth(lace, .5, .66) * .85)
    scale_ = noise(H, W, 26, 74, 4, .6, stretch=(.7, 1.5)); fine = noise(H, W, 90, 75, 3, .65, stretch=(3, 1)); step = np.floor(scale_ * 7) / 7
    h = ridge * (.55 + .35 * step) + fine * .12; tone = noise(H, W, 7, 76, 4, stretch=(2, 1))
    col = ramp(h * .7 + tone * .3, (0, rgb(24, 19, 16)), (.3, rgb(56, 44, 36)), (.65, rgb(96, 80, 66)), (1, rgb(138, 124, 108))); col = mix(col, rgb(112, 70, 44) * (.75 + .5 * fine[..., None]), smooth(scale_, .6, .75) * ridge * .4)
    col = mix(col, rgb(84, 92, 58) * (.55 + .8 * fine[..., None]), smooth(noise(H, W, 4, 77, 6), .58, .8) * .6)
    bare = smooth(noise(H, W, 3, 78, 6, stretch=(1.6, 1)), .74, .76); grain = noise(H, W, 40, 79, 4, .6, stretch=(14, 1)); col = mix(col, ramp(grain, (0, rgb(92, 72, 52)), (1, rgb(158, 136, 106))), bare); h = h * (1 - bare) + bare * (.12 + grain * .1)
    return material("campbark", save("camp_bark", col), save("camp_bark_n", normal_map(h, 7), False), save("camp_bark_r", .88 + .1 * (1 - h), False))


def endgrain():
    """Торец: кольца, лучевые трещины, след пилы, тёмный край у коры."""
    n = 512; y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; r = np.hypot(x, y); a = np.arctan2(y, x); w = noise(n, n, 3, 41, 4); rr = r * (1 + (w - .5) * .16)
    ring = .5 + .5 * np.sin(rr * 74 + np.interp(rr, np.linspace(0, 1.5, 40), np.random.default_rng(42).random(40) * 5)); fine = noise(n, n, 90, 43, 3); saw = noise(n, n, 60, 44, 3, .6, stretch=(1, 20)); crack = np.zeros((n, n)); g = np.random.default_rng(45)
    for _ in range(9):
        t, l = g.uniform(-3.14, 3.14), g.uniform(.45, 1); da = np.abs((a - t - (w - .5) * .35 + np.pi) % TAU - np.pi) * r; crack = np.maximum(crack, (1 - smooth(da, .004, .012 + .012 * r)) * smooth(r, .1, .2) * (1 - smooth(r, l - .1, l)))
    col = ramp(ring * .45 + fine * .3 + saw * .25, (0, rgb(104, 78, 52)), (1, rgb(172, 142, 104))); col = mix(col, rgb(112, 108, 98) * (.75 + .4 * fine[..., None]), smooth(w, .4, .8) * .55); col = mix(col, rgb(56, 42, 31), smooth(rr, .84, .98) * .85); col = mix(col, rgb(26, 20, 15), crack * .9); col = mix(col, rgb(88, 62, 40), (1 - smooth(r, .02, .1)) * .7)
    return material("endgrain", save("camp_end", col), save("camp_end_n", normal_map(ring * .12 + saw * .2 - crack * .8, 4), False), save("camp_end_r", .86 + .1 * fine, False))


def rope():
    n = 256; y, x = np.mgrid[0:n, 0:n] / n; s = np.abs(np.sin((x * 2 + y * 3) * np.pi)); f = noise(n, n, 60, 51, 3)
    col = ramp(s * .7 + f * .3, (0, rgb(48, 38, 27)), (1, rgb(156, 132, 94))); return material("rope", save("camp_rope", col), save("camp_rope_n", normal_map(s, 6), False), None, roughness=.95)


def pitch():
    """Вода в глубине сруба: почти чёрная, с хвоей и листом."""
    n = 512; f = noise(n, n, 6, 61, 5); col = ramp(f, (0, rgb(9, 12, 11)), (1, rgb(26, 32, 27))); g = np.random.default_rng(62); yy, xx = np.mgrid[0:n, 0:n]
    for _ in range(46):
        cx, cy, t, l, w = g.random() * n, g.random() * n, g.uniform(0, 3.1), g.uniform(5, 15), g.uniform(1, 4.4); dx, dy = xx - cx, yy - cy; p, q = dx * np.cos(t) + dy * np.sin(t), dy * np.cos(t) - dx * np.sin(t)
        col = mix(col, [rgb(122, 88, 42), rgb(96, 60, 34), rgb(110, 104, 66)][int(g.integers(3))], (1 - smooth(np.hypot(p / l, q / w), .7, 1)) * .9)
    return material("pitch", save("camp_water", col), save("camp_water_n", normal_map(noise(n, n, 9, 63, 3), 1), False), None, roughness=.1)


def stock(name, mat, rough=.9, dim=None):
    """Карты, уже нарисованные для мира."""
    if dim is None: return material(mat, load(name + "_c"), load(name + "_n", False), None, roughness=rough)
    img = load(name + "_c"); w, h = img.size; px = np.array(img.pixels[:], np.float32).reshape(h, w, 4)[::-1, :, :3]; return material(mat, save("camp_" + mat, px * np.array(dim)), load(name + "_n", False), None, roughness=rough)


M = {}
def mat(n):
    if n not in M:
        M[n] = {"Wood": oldwood, "End": endgrain, "Rope": rope, "Water": pitch, "Bark": bark,
                "Iron": lambda: stock("CorrodedMetal", "iron", .8, (.58, .46, .4)), "Stone": lambda: stock("Rock", "stone", .92, (.86, .84, .78))}[n]()
    return M[n]


# ---------------------------------------------------------------- формы
objs = []


class K:
    def __init__(s, name): s.name = name; s.m = {}
    def __call__(s, m): return s.m.setdefault(m, Mesh())
    def done(s, angle=.7):
        for m, me in s.m.items():
            o = me.build("Camp_" + s.name + "__" + m, mat(m)); bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.shade_smooth_by_angle(angle=angle); objs.append(o)


def trunk(k, a, b, r0, r1, skin="Bark", n=16, parts=10, seed=0, wob=.06, bend=.0, flat=None, lap=2, grain=3.2, caps=True, core=None):
    """Бревно от a до b. Кора вдоль ствола; flat: высота стёса (от оси, доля радиуса), сверху открытая древесина."""
    a, b = Vector(a), Vector(b); d = b - a; L = d.length; e = d.normalized(); up = Vector((0, 0, 1)) if abs(e.z) < .9 else Vector((1, 0, 0)); side = up.cross(e).normalized(); up = e.cross(side).normalized(); R = []; F = []   # тройка правая: грани смотрят наружу
    for i in range(parts + 1):
        t = i / parts; c = a + d * t + up * math.sin(t * math.pi) * bend + side * mnoise.noise(Vector((t * 2, seed, 3))) * wob * .8; r = r0 + (r1 - r0) * t; row = []; fl = []
        for j in range(n):
            q = j / n * TAU; k_ = 1 + mnoise.noise(Vector((math.cos(q) * 1.4 + seed, math.sin(q) * 1.4, t * L * .55))) * wob * 2.2 + mnoise.noise(Vector((math.cos(q) * 4, math.sin(q) * 4 + seed, t * L * 1.8))) * wob
            x, z = math.cos(q) * r * k_, math.sin(q) * r * k_; cut = flat is not None and z > flat * r
            if cut: z = flat * r + mnoise.noise(Vector((t * L * 2.2, x * 3, seed))) * .03
            row.append(c + side * x + up * z); fl.append(cut)
        R.append(row); F.append(fl)
    wood = k("Wood"); m = k(skin)
    for i in range(parts):
        for j in range(n):
            j2 = (j + 1) % n; p = [R[i][j], R[i][j2], R[i + 1][j2], R[i + 1][j]]
            if F[i][j] and F[i][j2] and F[i + 1][j] and F[i + 1][j2]: u = lambda v: ((v - a).dot(side) / 1.3 + seed * .37, (v - a).dot(e) / grain); wood.face(p, [u(v) for v in p])
            else: m.face(p, [(j / n * lap, i / parts * L / grain + seed * .31), ((j + 1) / n * lap, i / parts * L / grain + seed * .31), ((j + 1) / n * lap, (i + 1) / parts * L / grain + seed * .31), (j / n * lap, (i + 1) / parts * L / grain + seed * .31)])
    if caps:
        en = k("End")
        for row, r, s, f in ((R[0], r0, -1, 0), (R[-1], r1, 1, 1)):
            c = sum(row, Vector()) / n; mid = (a if f == 0 else b); lip = [c + (v - c) * .93 - e * s * .015 for v in row]; uv = lambda v: (.5 + (v - mid).dot(side) / r * .46, .5 + (v - mid).dot(up) / r * .46)
            for j in range(n):
                j2 = (j + 1) % n; q = [row[j], row[j2], lip[j2], lip[j]]; g_ = [lip[j], lip[j2], c - e * s * .03]; t = j / n * lap; qu = [(t, 0), (t + lap / n, 0), (t + lap / n, .03), (t, .03)]
                if s < 0: q, qu, g_ = q[::-1], qu[::-1], g_[::-1]
                m.face(q, qu); en.face(g_, [uv(v) for v in g_])
    return R


def plank(k, c, s, rot=(0, 0, 0), m="Wood", j=.012, warp=0.0, cuts=4, scale=(1.3, 3.2), seed=None):
    """Доска: длинная сторона вдоль волокон, торцы с кольцами, края чуть сбиты."""
    seed = rng.random() * 9 if seed is None else seed; c = Vector(c); Rm = Matrix.Rotation(rot[2], 3, "Z") @ Matrix.Rotation(rot[1], 3, "Y") @ Matrix.Rotation(rot[0], 3, "X"); ax = max(range(3), key=lambda i: s[i]); o = [i for i in range(3) if i != ax]; rows = []
    for i in range(cuts + 1):
        t = i / cuts * 2 - 1; row = []
        for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            v = [0, 0, 0]; v[ax] = t * s[ax] / 2; v[o[0]] = p * s[o[0]] / 2 + rng.uniform(-j, j); v[o[1]] = q * s[o[1]] / 2 + rng.uniform(-j, j) + warp * t * t; row.append(c + Rm @ Vector(v))
        rows.append(row)
    if (rows[0][1] - rows[0][0]).cross(rows[0][3] - rows[0][0]).dot(rows[1][0] - rows[0][0]) < 0: rows = [r[::-1] for r in rows]
    me = k(m); W = [s[o[0]], s[o[1]]] * 2
    for i in range(cuts):
        for q in range(4):
            q2 = (q + 1) % 4; w = (rows[i][q2] - rows[i][q]).length / scale[0]; u0 = seed + q * .27; v0, v1 = seed * .7 + i / cuts * s[ax] / scale[1], seed * .7 + (i + 1) / cuts * s[ax] / scale[1]
            me.face([rows[i][q], rows[i][q2], rows[i + 1][q2], rows[i + 1][q]], [(u0, v0), (u0 + w, v0), (u0 + w, v1), (u0, v1)])
    en = k("End" if m == "Wood" else m); f = [(.3, .3), (.7, .3), (.7, .42), (.3, .42)]; en.face(rows[0][::-1], f); en.face(rows[-1], f)


def pipe(k, m, pts, r, n=8, scale=1.0):
    pts = [Vector(p) for p in pts]; R = []; l = [0]; prev = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); u = (prev - d * prev.dot(d)).normalized() if prev else d.orthogonal().normalized(); prev = u; w = d.cross(u); R.append([p + (u * math.cos(j / n * TAU) + w * math.sin(j / n * TAU)) * r for j in range(n)])
        if i: l.append(l[-1] + (p - pts[i - 1]).length)
    me = k(m)
    for i in range(len(R) - 1):
        for j in range(n): me.face([R[i][j], R[i][(j + 1) % n], R[i + 1][(j + 1) % n], R[i + 1][j]], [(j / n, l[i] / scale), ((j + 1) / n, l[i] / scale), ((j + 1) / n, l[i + 1] / scale), (j / n, l[i + 1] / scale)])
    me.face(R[0][::-1], [(.5, .5)] * n); me.face(R[-1], [(.5, .5)] * n)


def stone(k, c, s, seed):
    import bmesh
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=.5); me = k("Stone")
    for v in bm.verts:
        q = v.co.normalized(); f = 1 + mnoise.noise(q * 1.3 + Vector((seed, 0, 0))) * .5 + mnoise.noise(q * 3.1 + Vector((0, seed, 0))) * .16; v.co = Vector((max(-.42, min(.42, q.x * .55 * f)) * s[0], max(-.42, min(.42, q.y * .55 * f)) * s[1], max(-.4, min(.4, q.z * .55 * f)) * s[2])) + Vector(c)
    for f in bm.faces:
        nr = f.normal if f.normal.length else (f.verts[1].co - f.verts[0].co).cross(f.verts[2].co - f.verts[0].co); nr = (f.verts[1].co - f.verts[0].co).cross(f.verts[2].co - f.verts[0].co); ax = max(range(3), key=lambda i: abs(nr[i])); o = [i for i in range(3) if i != ax]; me.face([v.co for v in f.verts], [(v.co[o[0]] / 5 + seed, v.co[o[1]] / 5) for v in f.verts])
    bm.free()


def chock(k, x, y, seed, w=1.7):
    """Полешко, на котором лежит бревно: не катится и не гниёт."""
    trunk(k, (x, y - w / 2, .12), (x, y + w / 2, .1), .2, .17, n=9, parts=4, seed=seed, wob=.05, lap=1)


if PART == "logs":   # низ на z=0, длина вдоль X, сидеть лицом к -Y
    k = K("SeatHewn")   # стёсанное сверху бревно
    trunk(k, (-3.25, 0, .78), (3.2, .06, .74), .72, .62, seed=2, bend=.05, flat=.52, n=20, parts=14)
    for x, s in ((-1.9, 5), (2.0, 6)): chock(k, x, 0, s, 1.9)
    trunk(k, (1.1, .45, .8), (1.45, 1.05, 1.12), .15, .1, seed=8, n=9, parts=3, lap=1); trunk(k, (-2.2, -.5, .75), (-2.35, -.86, .86), .13, .1, seed=9, n=9, parts=2, lap=1)
    k.done()
    k = K("LogRough")   # целое бревно с сучьями и содранной корой
    trunk(k, (-3.0, 0, .74), (3.1, -.05, .66), .69, .57, seed=12, bend=-.04, n=20, parts=14, wob=.075)
    for x, s in ((-1.7, 15), (1.8, 16)): chock(k, x, 0, s)
    trunk(k, (.7, .3, 1.0), (.95, .72, 1.6), .13, .085, seed=18, n=9, parts=3, lap=1); trunk(k, (-1.4, -.35, .95), (-1.65, -.85, 1.3), .11, .08, seed=19, n=9, parts=3, lap=1); trunk(k, (2.1, .1, 1.1), (2.3, .12, 1.45), .1, .08, seed=20, n=9, parts=2, lap=1)
    k.done()
    k = K("Bench")   # лавка: половина бревна на двух чурбаках
    trunk(k, (-2.95, 0, 1.36), (2.95, .03, 1.34), .64, .58, seed=22, flat=.06, n=20, parts=12, wob=.05)
    for x, s in ((-1.95, 25), (1.95, 26)): trunk(k, (x, 0, 0), (x + .03, .02, 1.02), .5, .47, seed=s, n=14, parts=4, lap=2)
    k.done()
    k = K("Stump")   # чурбак с топорными зарубками
    trunk(k, (0, 0, 0), (.02, .03, 1.3), .72, .64, seed=31, n=18, parts=5, wob=.07)
    for i, (x, y, r_) in enumerate(((1.0, .5, 1.2), (.85, .9, 1.9), (-.9, .75, .4))): trunk(k, (x - math.cos(r_) * .75, y - math.sin(r_) * .75, .2 + i * .01), (x + math.cos(r_) * .75, y + math.sin(r_) * .75, .2), .2, .18, seed=40 + i, n=10, parts=4, lap=1, flat=.2)
    k.done()

if PART == "well":   # 0 на земле, отверстие 3.2 x 3.2
    k = K("Well")
    for i in range(22):
        t = i / 22 * 4; s_ = int(t); u = (t - s_) * 2 - 1; q = 2.45 + rng.uniform(-.06, .1); x, y = [(u * q, -q), (q, u * q), (-u * q, q), (-q, -u * q)][s_]; stone(k, (x, y, .1), (rng.uniform(.85, 1.25), rng.uniform(.85, 1.2), rng.uniform(.55, .85)), i * 1.7)
    N, r = 6, .285
    for i in range(N):   # сруб «в чашу»: венцы сдвинуты на полбревна
        z = .34 + i * .5
        for s in (-1, 1):
            j = lambda: rng.uniform(.28, .5)
            trunk(k, (-1.85 - r - j(), s * 1.85, z), (1.85 + r + j(), s * 1.85, z), r * rng.uniform(.96, 1.06), r * rng.uniform(.92, 1.02), "Wood", n=12, parts=8, seed=i * 3 + s, wob=.035, lap=1, grain=3.4)
            trunk(k, (s * 1.85, -1.85 - r - j(), z + .25), (s * 1.85, 1.85 + r + j(), z + .25), r * rng.uniform(.96, 1.06), r * rng.uniform(.92, 1.02), "Wood", n=12, parts=8, seed=i * 5 + s + 40, wob=.035, lap=1, grain=3.4)
    top = .34 + (N - 1) * .5 + .25 + r
    for s in (-1, 1):   # внутренняя обшивка и доски венца
        for q in range(5):
            o = -1.32 + q * .66; plank(k, (o, s * 1.56, 1.62), (.64, .1, 3.3), j=.01); plank(k, (s * 1.56, o, 1.62), (.1, .64, 3.3), j=.01)
        plank(k, (0, s * 1.86, top + .05), (4.75, .78, .15), (0, 0, rng.uniform(-.01, .01)), warp=.02); plank(k, (s * 1.86, 0, top + .06), (.78, 2.98, .15), warp=.015)
    k("Water").face([(-1.6, -1.6, .55), (1.6, -1.6, .55), (1.6, 1.6, .55), (-1.6, 1.6, .55)], [(0, 0), (1, 0), (1, 1), (0, 1)])
    H = 7.5
    for s in (-1, 1):   # столбы стоят снаружи сруба, стянуты железом и подкосами
        x = s * 2.42; plank(k, (x, 0, H / 2 - .1), (.46, .5, H + .2), (0, s * -.012, 0), j=.02, cuts=6)
        for z in (1.1, 2.5): plank(k, (x - s * .02, 0, z), (.54, .6, .13), m="Iron", j=0, cuts=1, scale=(3, 3))
        for q in (-1, 1): a, b = Vector((x, q * .2, H - 1.75)), Vector((x, q * 1.35, H - .35)); c = (a + b) / 2; plank(k, c, (.2, .22, (b - a).length), (-q * math.atan2(1.15, 1.4), 0, 0), j=.01, cuts=2)
        plank(k, (x, 0, H - .12), (.26, 3.9, .3), j=.015)   # поперечина под кровлю
        for z, y in ((5.0, .3), (5.0, -.3)): pipe(k, "Iron", [(x - s * .3, y, z + .25), (x + s * .3, y, z + .25)], .05, 6)
    trunk(k, (-2.15, 0, 5.0), (2.15, 0, 5.0), .34, .33, "Wood", n=14, parts=8, seed=77, wob=.03, lap=1); pipe(k, "Iron", [(-2.85, 0, 5.0), (3.05, 0, 5.0)], .09, 8)
    pipe(k, "Iron", [(3.05, 0, 5.0), (3.1, .1, 4.95), (3.1, .72, 4.32), (3.1, .8, 4.28), (3.2, .82, 4.27)], .085, 8); trunk(k, (3.12, .82, 4.27), (4.0, .82, 4.27), .13, .12, "Wood", n=10, parts=3, seed=81, wob=.02, lap=1)   # ворот и ручка
    for x in (-1.95, 1.95): pipe(k, "Iron", [(x + .05 * math.cos(0), math.cos(i / 14 * TAU) * .37, 5.0 + math.sin(i / 14 * TAU) * .37) for i in range(15)], .04, 5)
    coil = [(-.62 + i / 16 * .105, math.cos(i / 16 * TAU) * .4, 5.0 + math.sin(i / 16 * TAU) * .4) for i in range(16 * 9 + 1)]; end = coil[-1]; pipe(k, "Rope", coil + [(end[0], .41, 4.8), (end[0] - .02, .4, 4.55)], .06, 6, .35)
    bx, by, bz = end[0], .38, 3.42; pipe(k, "Iron", [(bx + math.cos(t) * .44, by, bz + .62 + math.sin(t) * .5) for t in [i / 12 * math.pi for i in range(13)]], .03, 6)   # ведро висит над водой
    for i in range(14):
        a = i / 14 * TAU; wv = TAU * .46 / 14 * 1.02; me = k("Wood"); p = lambda q, z, rr: Vector((bx + math.cos(q) * rr, by + math.sin(q) * rr, bz + z)); q0, q1 = a, a + TAU / 14 * .97; u0 = i * .31
        for ri, ro in ((.36, .47),):
            me.face([p(q0, -.45, ri - .03), p(q1, -.45, ri - .03), p(q1, .6, ro), p(q0, .6, ro)], [(u0, 0), (u0 + .16, 0), (u0 + .16, .33), (u0, .33)]); me.face([p(q1, -.45, ri - .1), p(q0, -.45, ri - .1), p(q0, .6, ro - .07), p(q1, .6, ro - .07)], [(u0, 0), (u0 + .16, 0), (u0 + .16, .33), (u0, .33)]); me.face([p(q0, .6, ro), p(q1, .6, ro), p(q1, .6, ro - .07), p(q0, .6, ro - .07)], [(u0, 0), (u0 + .16, 0), (u0 + .16, .03), (u0, .03)])
    k("Wood").face([Vector((bx + math.cos(-i / 14 * TAU) * .33, by + math.sin(-i / 14 * TAU) * .33, bz - .44)) for i in range(14)], [(.5 + math.cos(i) * .1, .5) for i in range(14)]); k("Water").face([Vector((bx + math.cos(i / 14 * TAU) * .37, by + math.sin(i / 14 * TAU) * .37, bz + .3)) for i in range(14)], [(.5 + math.cos(i / 14 * TAU) * .12, .5 + math.sin(i / 14 * TAU) * .12) for i in range(14)])
    for z, rr in ((-.28, .365), (.36, .455)): pipe(k, "Iron", [(bx + math.cos(i / 18 * TAU) * rr, by + math.sin(i / 18 * TAU) * rr, bz + z) for i in range(19)], .028, 5)
    pitch_ = math.radians(38); ridge = H + 1.42   # кровля: стропила, обрешётка, доски внахлёст
    trunk(k, (-3.0, 0, ridge - .2), (3.0, 0, ridge - .22), .15, .14, "Wood", n=9, parts=6, seed=90, wob=.03, lap=1)
    for x in (-2.42, 0, 2.42):
        for s in (-1, 1): L = 2.75; plank(k, (x, s * math.cos(pitch_) * L / 2, ridge - .12 - math.sin(pitch_) * L / 2), (.2, L, .24), (-s * pitch_, 0, 0), j=.012, cuts=3)
    for s in (-1, 1):
        for row in range(5):
            d = 2.62 - row * .56; x = -3.05
            while x < 2.95:
                w = rng.uniform(.5, .78); w = min(w, 3.08 - x); gone = (s, row) == (1, 1) and .5 < x < 1.1 or (s, row) == (-1, 3) and -2 < x < -1.5
                if w > .22 and not gone: q = d + rng.uniform(-.05, .05); lift = .1 + .035; plank(k, (x + w / 2, s * (math.cos(pitch_) * (q - .36) + math.sin(pitch_) * lift), ridge - math.sin(pitch_) * (q - .36) + math.cos(pitch_) * lift), (w - .035, .8, .07), (-s * (pitch_ - .075) + rng.uniform(-.02, .02), rng.uniform(-.012, .012), rng.uniform(-.015, .015)), j=.01, cuts=1, warp=0)
                x += w
        plank(k, (0, s * .17, ridge + .13), (6.25, .42, .08), (-s * pitch_, 0, 0), warp=-.03, cuts=5)
    plank(k, (.3, -3.2, .06), (2.2, 1.2, .16), (0, 0, .06), "Stone", j=.05, scale=(5, 5))   # плита под ногами
    k.done(.6)

if PART in ("logs", "well"):
    export("camp_" + PART, objs)
    lay = 0
    if PART == "logs":
        names = {}
        for o in objs: names.setdefault(o.name.split("__")[0], []).append(o)
        for i, g_ in enumerate(names.values()):
            for o in g_: o.location = (0 if i < 3 else 5.5, i * 3.2 if i < 3 else 2, 0)
        bpy.context.view_layer.update()
    preview("camp_" + PART, objs, (1150, 760), yaw=32, pitch=24 if PART == "logs" else 14, dist=15 if PART == "logs" else 19)
    if PART == "well": preview("camp_well2", objs, (900, 760), yaw=-50, pitch=48, dist=13, target=(0, 0, 3))
