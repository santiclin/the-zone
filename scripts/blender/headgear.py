"""Капюшоны, повязки, балаклавы, противогазы и очки сталкеров по форме каждой головы.
blender -b --factory-startup --python scripts/blender/headgear.py -- <heads.txt> <имя выгрузки> Голова:hood,mask[,balaclava,gasmask,glasses] ...
heads.txt: снимок scripts/studio/head_scan.luau: 48 уровней по 64 луча, радиус в тысячных stud от оси головы.
Оси: x = -X головы в Roblox, y = Z (лицо в -Y), z = Y. Начало координат в середине детали Head."""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector as V
src, out_name, *jobs = sys.argv[sys.argv.index("--") + 1:]
reset()
NY, NA = 48, 64


def read(path):
    heads, cur = {}, None
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if line.startswith("@"):
            p = line[1:].split(); cur = p[0]; heads[cur] = {"size": [float(x) for x in p[1:4]], "rows": []}
        elif cur and line[:1].isdigit() and line.count(",") == NA - 1: heads[cur]["rows"].append([int(x) / 1000 for x in line.split(",")])
    return heads


# ---------------------------------------------------------------- ткани
def canvas():
    n = 512; y, x = np.mgrid[0:n, 0:n]; weave = (np.sin(x * np.pi / 2) * .5 + np.sin(y * np.pi / 2) * .5 + 1) / 2
    f, g = noise(n, n, 4, 201, 6), noise(n, n, 11, 202, 5); col = ramp(f, (0, rgb(118, 114, 104)), (.5, rgb(168, 163, 150)), (1, rgb(202, 197, 184)))
    col = mix(col, rgb(70, 58, 44), smooth(g, .6, .85) * .55) * (.86 + .16 * weave[..., None]); fold = noise(n, n, 5, 203, 4, .5, stretch=(1, 3))
    col = col * (.78 + .36 * fold[..., None])
    return material("canvas", save("gear_canvas", col), save("gear_canvas_n", normal_map(fold * 1.4 + weave * .05 + g * .2, 5), False), None, roughness=.96)


def knit():
    n = 512; y, x = np.mgrid[0:n, 0:n] / n; u = (x * 40) % 1; v = (y * 44 + np.abs(u - .5) * 1.1) % 1; loop = np.sin(u * np.pi) * (.45 + .55 * np.sin(v * np.pi)); f = noise(n, n, 6, 211, 5)
    col = ramp(loop, (0, rgb(14, 14, 15)), (1, rgb(58, 57, 56))) * (.75 + .5 * f[..., None])
    return material("knit", save("gear_knit", col), save("gear_knit_n", normal_map(loop, 2.4), False), None, roughness=.98)


def rubber():
    n = 512; f, g = noise(n, n, 5, 221, 6), noise(n, n, 60, 222, 3); col = ramp(f, (0, rgb(62, 64, 60)), (.6, rgb(104, 106, 100)), (1, rgb(134, 134, 124))); col = mix(col, rgb(70, 58, 42), smooth(noise(n, n, 7, 223, 5), .6, .85) * .6)
    return material("rubber", save("gear_rubber", col), save("gear_rubber_n", normal_map(f * .5 + g * .12, 4), False), None, roughness=.62)


def flat(name, c, r, metal=0.0): return material(name, save("gear_" + name, np.ones((8, 8, 3)) * rgb(*c)), None, None, roughness=r, metallic=metal)


MATS = {}
def M(k):
    if k not in MATS: MATS[k] = {"canvas": canvas, "knit": knit, "rubber": rubber, "steel": lambda: flat("steel", (52, 54, 52), .5, .4), "lens": lambda: flat("lens", (16, 20, 20), .08), "strap": lambda: flat("strap", (34, 31, 28), .9)}[k]()
    return MATS[k]


# ---------------------------------------------------------------- голова
class Head:
    def __init__(self, d):
        self.s = d["size"]; r = np.array(d["rows"]); assert r.shape == (NY, NA), r.shape
        front = r[:, 0].copy(); self.y = -self.s[1] / 2 + (np.arange(NY) + .5) / NY * self.s[1]
        half = NY // 4; nose = half + int(np.argmax(np.maximum(r[half:NY * 7 // 10, 0], np.maximum(r[half:NY * 7 // 10, 1], r[half:NY * 7 // 10, -1]))))
        chin = next(j for j in range(nose, 0, -1) if front[j - 1] < front[nose] * .62 or front[j - 1] == 0)
        self.nose, self.chin, self.r = nose, chin, r; self.ny, self.cy = self.y[nose], self.y[chin]; self.unit = self.ny - self.cy   # от подбородка до кончика носа
        # полушаг сглаживания по кругу, провалы под подбородком закрыты сверху
        k = r.copy(); k[k == 0] = np.nan; self.k = k
        # только лицо: от середины в стороны, скачок наружу значит край капюшона или ворота, дальше ткань идёт под него
        f = k.copy()
        for j in range(NY):
            for s in (1, -1):
                last = f[j, 0] if not np.isnan(f[j, 0]) else .12
                for i in range(0, 24):
                    q = f[j, s * i]
                    if np.isnan(q) or q > last + .035: q = last * .985
                    f[j, s * i] = last = q
        self.f = f

    def rad(self, a, y, face=False):
        """Радиус лица под углом a (0 спереди, + вправо по X) на высоте y; у подбородка ткань висит, а не втягивается."""
        j = np.clip((y + self.s[1] / 2) / self.s[1] * NY - .5, 0, NY - 1.001); i = (a / (2 * math.pi) * NA) % NA; j0, i0 = int(j), int(i); fj, fi = j - j0, i - i0
        src = self.f if face else self.k; g = lambda jj, ii: np.nan_to_num(src[min(jj, NY - 1), ii % NA], nan=.12)
        return (g(j0, i0) * (1 - fi) + g(j0, i0 + 1) * fi) * (1 - fj) + (g(j0 + 1, i0) * (1 - fi) + g(j0 + 1, i0 + 1) * fi) * fj


def P(a, r, y): return V((-math.sin(a) * r, -math.cos(a) * r, y))


def grid(m, pts, us, vs, closed=False, skip=None):
    for i in range(len(pts) - 1):
        for j in range(len(pts[0]) - 1):
            if skip and skip(i, j): continue
            m.face([pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]], [(us[i], vs[j]), (us[i + 1], vs[j]), (us[i + 1], vs[j + 1]), (us[i], vs[j + 1])])


def blur(a, n=1, wrap=False):
    for _ in range(n):
        p = np.pad(a, ((1, 1), (0, 0)), mode="edge"); a = (p[:-2] + p[1:-1] * 2 + p[2:]) / 4
        p = np.pad(a, ((0, 0), (1, 1)), mode="wrap" if wrap else "edge"); a = (p[:, :-2] + p[:, 1:-1] * 2 + p[:, 2:]) / 4
    return a


def mask(h, low=False):
    """Повязка: от переносицы до ворота, по бокам уходит под капюшон."""
    m = Mesh(); A = math.radians(62); n, k = 25, 17; top = h.ny + h.unit * (.34 if not low else -.38); bot = h.cy - h.unit * .62; an = np.linspace(-A, A, n); tt = np.linspace(0, 1, k)
    lim = np.array([h.rad(0, h.ny - h.unit * .2, True)] * n); R = np.zeros((n, k)); Y = np.zeros((n, k))
    for i, a in enumerate(an):
        e = abs(a) / A; t_ = top - h.unit * .12 * e ** 2 + (h.unit * .16 * (1 - e * 3) if e < .33 and not low else 0)
        for j, t in enumerate(tt):
            y = t_ + (bot - t_) * t; r = h.rad(a, y, True); hang = h.rad(a, h.cy + h.unit * .18, True) * (1 - max(0, (h.cy - y)) / h.unit * .28)
            R[i, j] = max(r, hang) if y < h.cy + h.unit * .18 else r; Y[i, j] = y
    limit = np.median(R[n // 2 - 3:n // 2 + 4], axis=0) * 1.12; R = np.minimum(R, limit[None, :]); R = np.maximum(blur(R, 2), R) + .02
    R += .034 * np.exp(-(an[:, None] / .2) ** 2 - ((Y - h.ny) / (h.unit * .3)) ** 2)   # запас над кончиком носа
    pts = [[P(a, R[i, j] + .006 * math.sin(a * 9 + tt[j] * 13) * tt[j] - (.02 if j == 0 else 0), Y[i, j]) for j in range(k)] for i, a in enumerate(an)]
    grid(m, pts, np.linspace(0, 1.4, n), tt); return m


def balaclava(h):
    """Вязаная шапка-маска: прорези для глаз."""
    m = Mesh(); n, k = 65, 34; bot, top = h.cy - h.unit * .7, h.s[1] / 2 + .012; an = np.linspace(-math.pi, math.pi, n); Y = np.array([bot + (top - bot) * math.sin(t * math.pi / 2) ** .9 for t in np.linspace(0, 1, k)]); R = np.zeros((n, k))
    for i, a in enumerate(an):
        for j, y in enumerate(Y):
            r = h.rad(a, min(y, h.s[1] / 2 - .02)); R[i, j] = min(max(r, h.rad(a, h.cy + h.unit * .3) * .86), h.rad(a, h.cy + h.unit * .3)) if y < h.cy + h.unit * .3 else r
    R[-1] = R[0]; face = np.array([[h.rad(a, y, True) if abs(a) < 1 and y > h.cy - h.unit * .1 else 0 for y in Y] for a in an]); R = np.maximum(np.maximum(blur(R, 2), R * .99), face) + .02; R[:, -1] *= .25; ey = h.ny + h.unit * .42
    holes = [(q * .115 / .36, ey, .085 / .36, h.unit * .24) for q in (-1, 1)]
    val = lambda a, y, o: math.hypot((a - o[0]) / o[2], (y - o[1]) / o[3])
    G = [[(a, y) for y in Y] for a in an]
    for i in range(n):   # вершины у края прорези ложатся точно на овал
        for j in range(k):
            for o in holes:
                a, y = G[i][j]; q = val(a, y, o)
                if .68 < q < 1.34: G[i][j] = (o[0] + (a - o[0]) / q, o[1] + (y - o[1]) / q)
    def hole(i, j):
        c = [G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1]]; a, y = sum(q[0] for q in c) / 4, sum(q[1] for q in c) / 4
        return any(val(a, y, o) < .93 for o in holes)
    grid(m, [[P(G[i][j][0], R[i, j], G[i][j][1]) for j in range(k)] for i in range(n)], np.linspace(0, 3, n), np.linspace(0, 1.4, k), skip=hole); return m


def hood(h, seed=1, open_=1.0):
    """Поднятый капюшон с острым затылком, складкой по краю и пелериной на плечах."""
    m = Mesh(); rng = random.Random(seed); side = max(np.nanmedian(h.k[h.nose - 2:h.nose + 12, 14:19]), np.nanmedian(h.k[h.nose - 2:h.nose + 12, 46:51])) + .075
    top, low = h.s[1] / 2 + .075, h.cy - h.unit * .5; yc, B = (top + low) / 2 + .03, (top - low) / 2; back = np.nanmax(h.k[h.nose:, 28:37]) + .12; face = h.rad(0, h.ny + h.unit * .9)
    nu, nv = 33, 17; AL = math.radians(158); al = np.linspace(-AL, AL, nu); pts = []
    for i, a in enumerate(al):
        row = []; c, s = math.cos(a), math.sin(a); s = math.copysign(abs(s) ** (.55 if c < 0 else 1), s); wid = side * (1.02 + .06 * (1 - c) * .5) * open_
        for j in range(nv + 2):
            if j < 2:   # подгиб внутрь: край капюшона с толщиной
                f = (.86, .93)[j]; row.append(V((-s * wid * f, -face + (.16, .02)[j] + .05 * (1 - c), yc + c * B * f))); continue
            v = (j - 2) / (nv - 1); w = math.sqrt(max(0, 1 - v ** 2.4)); peak = max(0, c) ** 2 * .13 * math.sin(v * math.pi * .85) + max(0, c) * .05 * v
            y0 = yc + c * B * (1 + .02 * v); seam = yc + (top - yc) * (.52 + .3 * c) if c > -.2 else yc + c * B
            z = y0 * w ** .55 + seam * (1 - w ** .55) + peak; q = V((-s * wid * (w * .98 + .02) * (1 + .06 * math.sin(v * 3)), -face - .02 + .07 * (1 - c) + (face + back) * v, z))
            fade = 1 - v ** 6; q += (V((0, 0, 1)) * .012 * math.sin(v * 17 + a * 3 + seed) + V((s, 0, 0)) * -.014 * math.sin(a * 7 + v * 9 + seed)) * fade
            if j == nv + 1: q.x = 0   # половины сходятся в шов на затылке
            row.append(q)
        pts.append(row)
    grid(m, pts, np.linspace(0, 2.6, nu), np.linspace(0, 1.8, nv + 2))
    for e in (0, -1):   # пелерина: нижний край уходит на плечи
        base = pts[e][1:]; s = -1 if e == 0 else 1; tt = np.linspace(0, 1, len(base)); r1 = [p + V((-s * (.03 + .05 * t) * (1 - t ** 5), .03 * t ** 3, -.1 - .05 * t)) for p, t in zip(base, tt)]; r2 = [p + V((-s * (.12 + .1 * t) * (1 - t ** 5), .01 + .07 * t ** 3, -.24 - .03 * t)) for p, t in zip(base, tt)]
        rows = [base, r1, r2] if s < 0 else [r2, r1, base]; grid(m, rows, (0, .2, .45), np.linspace(0, 1.8, len(base)))
    return m


def ring(m, c, d, R, r, n=20, k=6, uv=4):
    d = V(d).normalized(); u = d.orthogonal().normalized(); w = d.cross(u); f = lambda i, j: V(c) + (u * math.cos(i / n * 2 * math.pi) + w * math.sin(i / n * 2 * math.pi)) * (R + r * math.cos(j / k * 2 * math.pi)) + d * r * math.sin(j / k * 2 * math.pi)
    for i in range(n):
        for j in range(k): m.face([f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1)], [(i / n * uv, j / k), ((i + 1) / n * uv, j / k), ((i + 1) / n * uv, (j + 1) / k), (i / n * uv, (j + 1) / k)])


def lathe(m, c, d, prof, n=20):
    d = V(d).normalized(); u = d.orthogonal().normalized(); w = d.cross(u); f = lambda i, p: V(c) + (u * math.cos(i / n * 2 * math.pi) + w * math.sin(i / n * 2 * math.pi)) * p[0] + d * p[1]
    for a, b in zip(prof, prof[1:]):
        for i in range(n): m.face([f(i, a), f(i + 1, a), f(i + 1, b), f(i, b)], [(i / n * 2, a[1] * 3), ((i + 1) / n * 2, a[1] * 3), ((i + 1) / n * 2, b[1] * 3 + b[0]), (i / n * 2, b[1] * 3 + b[0])])


def gasmask(h):
    """Резиновая маска: круглые стёкла, клапан спереди, два фильтра по бокам."""
    body, steel, lens = Mesh(), Mesh(), Mesh(); A = math.radians(78); n, k = 31, 26; top, bot = h.ny + h.unit * 1.15, h.cy - h.unit * .22; an = np.linspace(-A, A, n); Y = np.linspace(top, bot, k); R = np.zeros((n, k)); side = np.nanmedian(h.k[h.nose, 12:16])
    for i, a in enumerate(an):
        for j, y in enumerate(Y): R[i, j] = h.rad(a, max(y, h.cy + .02), True)
    cap = np.median(R[n // 2 - 2:n // 2 + 3], axis=0) * 1.05; R = np.minimum(R, cap[None, :]); f0 = R[n // 2].copy()
    for i, a in enumerate(an): R[i] = np.maximum(R[i], (f0.max() - .035) * (1 - .16 * (abs(a) / A) ** 2) * (1 - .1 * np.abs(np.linspace(-1, 1, k)) ** 3) * (.93 if abs(a) < 1.1 else .86))
    raw = np.array([[h.rad(a, max(y, h.cy + .02), True) for y in Y] for a in an]); R = np.maximum(blur(R, 3) + .02, raw + .014); R[0] -= .05; R[-1] -= .05; R[:, 0] -= .04; R[:, -1] -= .05
    grid(body, [[P(a, R[i, j], Y[j]) for j in range(k)] for i, a in enumerate(an)], np.linspace(0, 1.4, n), np.linspace(0, 1.2, k)); rr = lambda a, y: R[int(np.argmin(np.abs(an - a))), int(np.argmin(np.abs(Y - y)))]
    ey, vy = h.ny + h.unit * .48, h.ny - h.unit * .3
    for s in (-1, 1):
        a = s * .42; d = V((-math.sin(a * .7), -math.cos(a * .7), .04)); c = P(a, rr(a, ey) - .015, ey); lathe(steel, c, d, [(.112, -.03), (.118, .03), (.1, .045), (.088, .03)]); lathe(lens, c, d, [(.092, .028), (.05, .038), (0, .04)])
        a = s * .72; d = V((-math.sin(a * 1.1), -math.cos(a * 1.1), -.22)); c = P(a, rr(a, vy) - .03, vy - .02); lathe(body, c, d, [(.075, -.02), (.075, .05)]); lathe(steel, c + d.normalized() * .05, d, [(.075, 0), (.105, .008), (.108, .1), (.095, .112), (.095, .102), (.03, .104), (0, .104)])
    c = P(0, rr(0, vy) - .03, vy); d = V((0, -1, -.16)); lathe(body, c, d, [(.115, -.02), (.108, .06), (.09, .085)]); lathe(steel, c + d.normalized() * .075, d, [(.092, 0), (.092, .02), (.07, .028), (.062, .018), (.045, .03), (.03, .02), (0, .026)])
    for q in (.03, .06): ring(body, c + d.normalized() * q, d, .112 - q * .2, .012, 20, 5)
    return {"rubber": body, "steel": steel, "lens": lens}


def tube(m, pts, r, closed=False, k=6):
    n = len(pts); rows = []; at = (lambda i: pts[i % n]) if closed else (lambda i: pts[max(0, min(n - 1, i))])
    for i in range(n):
        d = (at(i + 1) - at(i - 1)).normalized(); u = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((0, 1, 0))).normalized() if not closed else d.cross(V((0, 1, 0))).normalized(); w = d.cross(u)
        rows.append([pts[i] + (u * math.cos(j / k * 2 * math.pi) + w * math.sin(j / k * 2 * math.pi)) * r for j in range(k)])
    for i in range(n if closed else n - 1):
        for j in range(k): b = rows[(i + 1) % n]; m.face([rows[i][j], rows[i][(j + 1) % k], b[(j + 1) % k], b[j]], [(i / n, j / k), (i / n, (j + 1) / k), ((i + 1) / n, (j + 1) / k), ((i + 1) / n, j / k)])


def glasses(h):
    """Тёмные очки: два выпуклых стекла в тонкой оправе, перемычка и дужки до ушей."""
    steel, lens = Mesh(), Mesh(); ey = h.ny + h.unit * .44; bend = 1.5; hw, hh = .094, h.unit * .25; cx = .113; D = 0
    for a in np.linspace(-.62, .62, 25):
        for y in np.linspace(ey - hh * .7, ey + hh, 9):
            if abs(a) < .1 and y < ey: continue
            r = h.rad(a, y, True); D = max(D, r * math.cos(a) + bend * (r * math.sin(a)) ** 2)
    D += .014; at = lambda x, z, o=0.0: V((x, -(D + o - bend * x * x), z)); sq = lambda q: math.copysign(abs(q) ** .72, q); n = 28
    for s in (-1, 1):
        rim = []
        for i in range(n):
            t = i / n * 2 * math.pi; x, z = sq(math.cos(t)) * hw, sq(math.sin(t)) * hh
            if z < 0: x = x * (1 - .16 * (z / hh) ** 2) - s * 0.0 + s * .012 * (z / hh) ** 2
            rim.append((s * cx + x, ey + z))
        for q0, q1 in ((0, .5), (.5, 1)):
            for i in range(n):
                f = lambda k, q: at(s * cx + (rim[k % n][0] - s * cx) * q, ey + (rim[k % n][1] - ey) * q, .012 * (1 - q * q)); c = [f(i, q0), f(i, q1), f(i + 1, q1)] + ([f(i + 1, q0)] if q0 else [])
                lens.face(c, [(.5 + p.x, .5 + p.z) for p in c])
        tube(steel, [at(x, z) for x, z in rim], .0085, True)
        a0 = s * math.atan2(cx + hw, D - bend * (cx + hw) ** 2); path = [at(s * (cx + hw), ey + hh * .45)]
        side = [max(h.rad(-s * abs(a), ey + hh * .3), .2) for a in np.linspace(abs(a0) + .12, 1.75, 9)]; side = [max(side[max(0, i - 1):i + 2]) + .012 for i in range(9)]
        path += [P(-s * a, r, ey + hh * (.42 - .1 * i / 8)) for i, (a, r) in enumerate(zip(np.linspace(abs(a0) + .12, 1.75, 9), side))]; path.append(path[-1] + V((0, .03, -.05))); tube(steel, path, .0095)
    tube(steel, [at(x, ey + hh * .42 + .012 * math.cos(x * 60)) for x in np.linspace(-.026, .026, 5)], .008)
    return {"steel": steel, "lens": lens}


heads = read(src); objs = []; info = []
for job in jobs:
    name, items = job.split(":"); h = Head(heads[name]); print("HEAD", name, "nose", round(h.ny, 3), "chin", round(h.cy, 3), "size", h.s)
    for it in items.split(","):
        opt = it.split("*"); it = opt[0]; op = float(opt[1]) if len(opt) > 1 else 1
        parts = {"mask": lambda: {"canvas": mask(h)}, "scarf": lambda: {"canvas": mask(h, True)}, "balaclava": lambda: {"knit": balaclava(h)}, "hood": lambda: {"canvas": hood(h, len(name), op)}, "gasmask": lambda: gasmask(h), "glasses": lambda: glasses(h)}[it]()
        for k, me in parts.items():
            o = me.build(f"Gear_{name}_{it}_{k}", M(k)); objs.append(o); bb = [V(c) for c in o.bound_box]; lo = [min(q[i] for q in bb) for i in range(3)]; hi = [max(q[i] for q in bb) for i in range(3)]; c = [(a + b) / 2 for a, b in zip(lo, hi)]
            info.append(f'["{o.name}"] = V3({-c[0]:.4f}, {c[2]:.4f}, {c[1]:.4f}),')
export(out_name, objs, "JPEG"); open(os.path.join(OUT, out_name + "_centers.txt"), "w").write("\n".join(info)); print("\n".join(info))
# просмотр: голова из снимка в снаряжении
x = 0; allo = []
for job in jobs:
    name = job.split(":")[0]; h = Head(heads[name]); m = Mesh(); an = np.linspace(-math.pi, math.pi, 65)
    grid(m, [[P(a, h.rad(a, y), y) for y in h.y] for a in an], np.linspace(0, 1, 65), np.linspace(0, 1, NY)); b = m.build("head_" + name, flat("skin", (170, 128, 104), .6))
    for o in objs + [b]:
        if o.name.startswith(f"Gear_{name}_") or o is b: o.location.x = x; allo.append(o)
    x += 1.7
for tag, yaw in (("a", 12), ("b", 62)): preview(out_name + "_" + tag, allo, (480 * len(jobs) + 260, 560), yaw=yaw if len(jobs) < 2 else 12 if tag == "a" else -28, pitch=4, dist=2.2 + 1.55 * len(jobs))
