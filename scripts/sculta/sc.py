"""Обёртка над Sculta: Python считает формы, Sculta строит из них замкнутые тела и делает вырезы.
Метры. X вправо, Y вперёд, Z вверх; s = расстояние от носа к хвосту, то есть y = -s."""
import math, os, subprocess
import numpy as np

COLORS = {}


class Scene:
    def __init__(self):
        self.lines, self.names = [], []

    def raw(self, text):
        self.lines.append(text)

    def let(self, name, expr):
        """Вспомогательное тело: в модель не попадает."""
        self.lines.append("_%s = %s" % (name, expr))
        return "_" + name

    def part(self, group, mat, expr):
        """Готовая деталь. Имя: Группа__материал__номер, по нему Blender раздаёт материалы."""
        n = "%s__%s__%d" % (group, mat, len(self.names))
        self.lines.append("%s = %s" % (n, expr))
        self.names.append(n)
        return n

    def run(self, out, exe="sculta"):
        src = os.path.splitext(out)[0] + ".sculta"
        with open(src, "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(self.lines) + "\n")
        r = subprocess.run([exe, "eval", "--strict", "--scene", "--out", out, src], capture_output=True, text=True, encoding="utf-8")
        return r.returncode, r.stdout + r.stderr


def num(v): return ("%.4f" % v).rstrip("0").rstrip(".") if abs(v) > 5e-5 else "0"
def P(p): return "(" + ",".join(num(c) for c in p) + ")"
def L(ps): return "[" + ",".join(P(p) for p in ps) + "]"


def ccw(pts):
    a = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(pts, list(pts[1:]) + [pts[0]]))
    return list(pts) if a > 0 else list(pts)[::-1]


# ---------------------------------------------------------------- тела
def prism_x(yz, x0, x1): return "(extrude2d(%s,%s,%s) | rot(90,0,90))" % (L(ccw(yz)), num(min(x0, x1)), num(max(x0, x1)))
def prism_y(xz, y0, y1): return "(extrude2d(%s,%s,%s) | rot(90,0,0))" % (L(ccw(xz)), num(-max(y0, y1)), num(-min(y0, y1)))
def prism_z(xy, z0, z1): return "extrude2d(%s,%s,%s)" % (L(ccw(xy)), num(min(z0, z1)), num(max(z0, z1)))


def _loft(st, tail):
    st = sorted(st, key=lambda t: t[0])
    flip = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(st[0][1], list(st[0][1][1:]) + [st[0][1][0]])) < 0
    return "(loft([%s])%s)" % (",".join("(%s,%s)" % (num(z), L(p[::-1] if flip else p)) for z, p in st), tail)


def loft_s(st): return _loft(st, " | rot(90,0,0)")          # сечения (x, z) вдоль s
def loft_x(st): return _loft(st, " | rot(90,0,90)")         # сечения (y, z) вдоль x
def loft_z(st): return _loft(st, "")                        # сечения (x, y) вдоль z


def euler(R):
    """Матрица -> углы rot(rx, ry, rz) Sculta: сначала X, потом Y, потом Z."""
    R = np.asarray(R, float)
    ry = math.asin(max(-1, min(1, -R[2, 0])))
    if abs(R[2, 0]) < .99999: rx, rz = math.atan2(R[2, 1], R[2, 2]), math.atan2(R[1, 0], R[0, 0])
    else: rx, rz = math.atan2(-R[1, 2], R[1, 1]), 0
    return tuple(math.degrees(a) for a in (rx, ry, rz))


def frame(z, x=None):
    """Базис, у которого локальная Z смотрит вдоль z, локальная X близка к x."""
    z = np.asarray(z, float); z = z / np.linalg.norm(z)
    x = np.asarray(x if x is not None else ((0, 0, 1) if abs(z[2]) < .9 else (1, 0, 0)), float)
    x = x - z * (x @ z); x /= np.linalg.norm(x)
    return np.column_stack([x, np.cross(z, x), z])


def place(expr, at, R): return "(%s | rot%s | move%s)" % (expr, P(euler(R)), P(at))
def lathe(prof, at, axis, segs=24): return place("revolve(%s,segs=%d)" % (L(prof), segs), at, frame(axis))
def cyl(a, b, r, segs=16):
    a, b = np.asarray(a, float), np.asarray(b, float)
    return place("cyl(%s,%s,segs=%d)" % (num(r), num(np.linalg.norm(b - a)), segs), (a + b) / 2, frame(b - a))
def cone(a, b, r0, r1, segs=16):
    a, b = np.asarray(a, float), np.asarray(b, float)
    return place("cone(%s,%s,%s,segs=%d)" % (num(r0), num(r1), num(np.linalg.norm(b - a)), segs), (a + b) / 2, frame(b - a))
def box(at, size, R=None, bevel=0.0, segs=1):
    e = "box%s" % P(size)
    if bevel: e += " | bevel(all,%s,segs=%d)" % (num(bevel), segs)
    return place(e, at, R if R is not None else np.eye(3))
def tube(pts, r): return "tube(%s,r=%s)" % (L(pts), num(r))
def rotm(ax, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[ax])


# ---------------------------------------------------------------- профили
def rrect(cx, cy, w, h, r, n=4):
    out = []
    for qx, qy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            out.append((cx + qx * (w / 2 - r) + r * math.cos(a), cy + qy * (h / 2 - r) + r * math.sin(a)))
    return out


def soft(pts, r, n=4):
    """Многоугольник со скруглёнными углами."""
    out = []; m = len(pts)
    for i in range(m):
        p, a, b = (np.asarray(pts[k % m], float) for k in (i, i - 1, i + 1))
        u, v = a - p, b - p; d = min(r, np.linalg.norm(u) * .45, np.linalg.norm(v) * .45)
        A, B = p + u / np.linalg.norm(u) * d, p + v / np.linalg.norm(v) * d
        for k in range(n + 1): t = k / n; out.append(tuple(A * (1 - t) ** 2 + 2 * p * t * (1 - t) + B * t * t))
    return out


def jag(cx, cy, rx, ry, rng, n=13, rough=.42, turn=0.0):
    """Рваная дыра: звезда со случайными зубцами."""
    out = []
    for i in range(n):
        a = math.tau * (i + rng.uniform(-.25, .25)) / n; k = 1 - (rng.random() * rough if i % 2 else rng.random() * rough * .3)
        x, y = rx * k * math.cos(a), ry * k * math.sin(a); c, s = math.cos(turn), math.sin(turn)
        out.append((cx + x * c - y * s, cy + x * s + y * c))
    return out


def superell(w, zb, zt, zw, nb, nt, N=48, cx=0.0, grow=0.0):
    """Сечение корпуса: низ и верх — свои суперэллипсы. N точек через равную длину дуги, начиная с низа."""
    w, zb, zt = w + grow, zb - grow, zt + grow
    a = np.linspace(-math.pi / 2, math.pi * 1.5, 1441)
    c, s = np.cos(a), np.sin(a); n = np.where(s < 0, nb, nt)
    x = w * np.sign(c) * np.abs(c) ** (2 / n); z = zw + np.where(s < 0, zw - zb, zt - zw) * np.sign(s) * np.abs(s) ** (2 / n)
    d = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(z)))]; t = np.linspace(0, d[-1], N + 1)[:-1]
    return [(float(cx + p), float(q)) for p, q in zip(np.interp(t, d, x), np.interp(t, d, z))]
