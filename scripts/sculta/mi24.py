"""Разбитый Ми-24: геометрия. Все тела строит Sculta (sc.py), помятости, текстуры и сборку делает scripts/blender/mi24.py.
Запуск: python scripts/sculta/mi24.py -> art/out/mi24/mi24_raw.glb"""
import os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sc import *

OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "out", "mi24"))
S = Scene(); rng = random.Random(2424)


def pchip(xs, ys):
    """Плавная кривая через точки без выбросов."""
    x, y = np.asarray(xs, float), np.asarray(ys, float); h = np.diff(x); d = np.diff(y) / h; m = np.zeros_like(y)
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(x) - 1):
        if d[i - 1] * d[i] > 0: a, b = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]; m[i] = (a + b) / (a / d[i - 1] + b / d[i])
    def f(t):
        i = min(max(int(np.searchsorted(x, t) - 1), 0), len(h) - 1); u = (t - x[i]) / h[i]
        return float((1 + 2 * u) * (1 - u) ** 2 * y[i] + u * (1 - u) ** 2 * h[i] * m[i] + u * u * (3 - 2 * u) * y[i + 1] + u * u * (u - 1) * h[i] * m[i + 1])
    return f
def table(rows):
    c = list(zip(*rows)); return [pchip(c[0], k) for k in c[1:]]
def steps(a, b, n): return [a + (b - a) * i / n for i in range(n + 1)]


# ================================================================ корпус
#            s     низ   верх  полушир  z шир  nb   nt
HULL = table([(0, .655, .705, .02, .68, 2.0, 2.0), (.012, .585, .775, .08, .68, 2.0, 2.0), (.035, .505, .855, .15, .68, 2.0, 2.0), (.08, .40, .95, .25, .67, 2.0, 2.0), (.18, .28, 1.04, .355, .66, 2.1, 2.1), (.4, .15, 1.13, .455, .66, 2.3, 2.3),
              (.8, .09, 1.19, .53, .67, 2.5, 2.5), (1.6, .05, 1.27, .58, .68, 2.7, 2.8), (2.4, .01, 1.38, .64, .70, 2.9, 3.0), (3.2, 0, 1.55, .72, .74, 3.2, 3.2), (4.0, 0, 1.73, .82, .80, 3.5, 3.3),
              (4.6, 0, 1.82, .86, .85, 3.8, 3.3), (7.4, 0, 1.90, .87, .90, 3.8, 3.2), (8.4, .07, 1.92, .85, .95, 3.4, 3.0), (9.4, .30, 1.93, .74, 1.10, 2.8, 2.7), (10.4, .62, 1.92, .59, 1.25, 2.4, 2.4),
              (11.6, .90, 1.91, .46, 1.40, 2.2, 2.2), (13.2, 1.10, 1.91, .36, 1.50, 2.1, 2.1), (14.8, 1.25, 1.92, .28, 1.58, 2, 2), (16.0, 1.36, 1.93, .20, 1.65, 2, 2), (16.55, 1.50, 1.92, .10, 1.72, 2, 2)])
NP = 56
def hull(s, grow=0.0): w, zb, zt, k = [HULL[i](s) for i in (2, 0, 1, 3)]; return superell(w, zb, zt, k, HULL[4](s), HULL[5](s), NP, 0, grow)
def skin_x(s, z):
    """Полуширина корпуса на высоте z: чтобы детали садились на обшивку."""
    zb, zt, w, k, nb, nt = [f(s) for f in HULL]
    h, n = (k - zb, nb) if z < k else (zt - k, nt); return w * max(0, 1 - min(1, abs(z - k) / h) ** n) ** (1 / n)
st = [0, .005, .012, .022, .035, .055, .11, .18, .28, .4, .55, .75] + steps(1.0, 4.4, 17) + steps(4.6, 8.4, 13) + steps(8.7, 11.7, 10) + steps(11.9, 12.95, 21) + steps(13.4, 16.3, 9) + [16.45, 16.55]
S.let("outer", loft_s([(s, hull(s)) for s in st]))
S.let("inner", loft_s([(s, hull(s, -.045)) for s in [.6, 1.0, 1.4] + steps(1.8, 8.4, 11)]))
S.let("boomin", loft_s([(s, hull(s, -.035)) for s in steps(8.47, 11.7, 6) + steps(11.9, 12.95, 21) + steps(13.4, 15.2, 4)]))

# --- палуба двигателей: капоты, редуктор, обтекатель за втулкой
NAC = table([(4.05, 2.22, .30, .30), (4.25, 2.22, .37, .36), (4.7, 2.22, .41, .40), (5.6, 2.23, .43, .43), (6.8, 2.23, .43, .43), (7.5, 2.20, .40, .41), (8.1, 2.12, .30, .33), (8.8, 1.98, .16, .20), (9.3, 1.86, .07, .09)])
def nac(s, grow=0): z, rx, rz = [f(s) for f in NAC]; return [(rx, rz, z)]
def nacelle(sd, grow=0.0, a=4.05, b=9.3, n=17):
    out = []
    for s in steps(a, b, n):
        z, rx, rz = [f(s) for f in NAC]; out.append((s, superell(rx + grow, z - rz - grow, z + rz + grow, z, 2.5, 2.35, 32, sd * .43)))
    return loft_s(out)
DECK = table([(4.5, 2.34, .46), (5.1, 2.55, .58), (5.6, 2.72, .62), (6.3, 2.80, .62), (7.0, 2.76, .60), (7.8, 2.58, .54), (8.8, 2.33, .44), (9.8, 2.08, .30), (10.7, 1.94, .14)])
S.let("deck", loft_s([(s, superell(DECK[1](s), 1.45, DECK[0](s), 1.75, 4, 2.6, 36)) for s in steps(4.5, 10.7, 20)]))
S.let("nl", nacelle(-1)); S.let("nr", nacelle(1))

# --- киль: стреловидный, скруглён сверху
def foil(c0, c1, t, n=9):
    """Симметричный профиль (x, y): от передней кромки c0 до задней c1."""
    c = c1 - c0; us = [(1 - math.cos(math.pi * i / n)) / 2 for i in range(n + 1)]
    th = [5 * t * (.2969 * u ** .5 - .126 * u - .3516 * u * u + .2843 * u ** 3 - .1 * u ** 4) for u in us]
    return [(h, -(c0 + u * c)) for u, h in zip(us, th)] + [(-h, -(c0 + u * c)) for u, h in list(zip(us, th))[::-1]][0:-1]
FIN = table([(1.55, 13.9, 16.45, .30), (2.0, 14.65, 16.62, .27), (2.8, 15.42, 16.95, .23), (3.6, 16.16, 17.28, .20), (3.86, 16.42, 17.39, .17), (3.97, 16.60, 17.38, .11), (4.0, 16.75, 17.30, .05)])
S.let("fin", loft_z([(z, foil(*[f(z) for f in FIN])) for z in [1.55, 1.8, 2.0, 2.3, 2.6, 2.9, 3.2, 3.5, 3.7, 3.86, 3.93, 3.97, 4.0]]))

# --- вырезы: окна, двери, шасси, фонари кабин, пробоины
cuts = []
def win(s, z=1.17, w=.37, h=.40): return rrect(-s, z, w, h, .085, 4)
WIN = [4.98, 5.55, 6.18, 6.80]
for sd in (-1, 1):
    for i, s in enumerate(WIN):
        if sd > 0 and i < 2: continue                                # справа это проём двери
        cuts.append(S.let("w%d%s" % (i, "lr"[sd > 0]), prism_x(win(s), sd * .5, sd * 1.2)))
DOOR = soft([(-4.66, .17), (-5.88, .17), (-5.88, 1.56), (-4.66, 1.56)], .09)
cuts.append(S.let("door", prism_x(DOOR, .45, 1.3)))
cuts.append(S.let("doorl", prism_x(soft([(-4.66, .17), (-5.88, .17), (-5.88, .84), (-4.66, .84)], .09), -.45, -1.3)))   # слева нижняя створка выбита
cuts.append(S.let("cp1", prism_z(soft([(-.36, -.98), (.36, -.98), (.42, -2.38), (-.42, -2.38)], .1), .85, 1.9)))
cuts.append(S.let("cp2", prism_z(soft([(-.45, -2.72), (.45, -2.72), (.46, -4.18), (-.46, -4.18)], .1), 1.1, 2.6)))
cuts.append(S.let("nwell", prism_z(rrect(0, -2.55, .46, 1.15, .06), -.2, .22)))                                     # ниша носовой стойки
for sd in (-1, 1): cuts.append(S.let("mw%d" % (sd > 0), prism_x(rrect(-8.95, .78, 1.05, .62, .14), sd * .45, sd * 1.2)))    # ниши основных стоек
TEARS = [("x", 1, 7.55, .62, .34, .25, .3), ("x", -1, 7.1, .55, .46, .30, -.2), ("x", -1, 3.35, .62, .30, .24, .5), ("x", 1, 1.62, .55, .22, .15, .2), ("x", 1, 9.55, 1.42, .30, .17, -.3),
         ("x", -1, 12.35, 1.52, .28, .22, .4), ("x", 1, 12.42, 1.66, .36, .15, .9), ("z", 0, 9.45, .1, .17, .30, .2), ("z", 0, 12.32, .0, .24, .13, 0)]
TEARPTS = []
for i, (ax, sd, s, c, rx, ry, t) in enumerate(TEARS):
    j = jag(-s, c, rx, ry, rng, 21, .5, t) if ax == "x" else jag(c, -s, rx, ry, rng, 21, .5, t)
    TEARPTS.append(j); cuts.append(S.let("t%d" % i, prism_x(j, sd * .12, sd * 1.3) if ax == "x" else prism_z(j, 1.5, 3)))
def ragged(s0, s1, z0, z1):
    """Сорванный лист обшивки: прямоугольник с рваными краями."""
    c = [(-s0, z0), (-s1, z0), (-s1, z1), (-s0, z1)]; out = []
    for i in range(4):
        a, b = np.array(c[i]), np.array(c[(i + 1) % 4]); n = max(2, int(np.linalg.norm(b - a) / .085)); d = (b - a) / np.linalg.norm(b - a); nn = np.array([d[1], -d[0]])
        for k in range(n): out.append(tuple(a + (b - a) * (k + rng.uniform(-.2, .2)) / n + nn * (rng.uniform(-.02, .03) - (.07 if rng.random() < .22 else 0))))
    return out
SKEL = [(-1, 9.02, 10.16, .88, 1.52), (1, 2.62, 3.44, .30, .80), (1, 13.2, 13.72, 1.34, 1.66)]; SKELPTS = []
for i, (sd, a, b, z0, z1) in enumerate(SKEL): SKELPTS.append(ragged(a, b, z0, z1)); cuts.append(S.let("sk%d" % i, prism_x(SKELPTS[-1], sd * .12, sd * 1.3)))
bul = []
for sd, s0, z0, n, sp in ((1, 6.5, .72, 9, .34), (1, 2.9, .9, 7, .3), (-1, 5.2, 1.52, 6, .2), (-1, 9.9, 1.3, 8, .4), (1, 13.6, 1.55, 5, .16), (-1, 2.2, .7, 6, .26)):
    for k in range(n):
        s, z = s0 + rng.gauss(0, sp), z0 + rng.gauss(0, sp * .45); r = rng.uniform(.014, .024)
        bul.append(S.let("b%d" % len(bul), prism_x([(-s + r * math.cos(a), z + r * math.sin(a)) for a in [math.tau * q / 6 + .3 for q in range(6)]], sd * .15, sd * 1.3)))
S.let("shell", "_outer | cut(_inner) | cut(_boomin)")
S.part("Hull", "paint", "_shell | " + " | ".join("cut(%s)" % c for c in cuts + bul))
# ================================================================ капоты
S.let("ncore", "union([%s,%s])" % (nacelle(-1, -.035, 4.0, 7.9), nacelle(1, -.035, 4.0, 7.9)))
S.let("cowl", "_deck | add(_nl) | add(_nr) | cut(_ncore)")
COWL = soft([(-4.95, 1.98), (-6.45, 1.98), (-6.45, 2.52), (-4.95, 2.52)], .07)
ec = [S.let("co", prism_x(COWL, .5, 1.3))]
ec.append(S.let("cj", prism_x(jag(-6.75, 2.3, .30, .2, rng, 13, .5), -.5, -1.3)))
ec.append(S.let("cz", prism_z(jag(-.45, -5.35, .2, .33, rng, 13, .5), 2.3, 3.2)))
for sd in (-1, 1): ec.append(S.let("ex%d" % (sd > 0), cyl((sd * .55, -7.22, 2.22), (sd * 1.4, -7.5, 2.24), .235, 20)))
ec.append(S.let("oil", prism_y(rrect(0, 2.66, .50, .17, .07), -5.0, -5.9)))
ec.append(S.let("mast", "cyl(0.3,1.2,segs=24) | move(0,-6.3,3.0)"))
S.part("Engine", "paint", "_cowl | " + " | ".join("cut(%s)" % c for c in ec))
# --- киль с пробоиной
S.part("Tail", "paint", "_fin | cut(%s)" % prism_x(jag(-16.15, 2.95, .20, .14, rng, 13, .5, .6), -1, 1))

if __name__ == "__main__":
    for m in ("mi24_cockpit", "mi24_wings", "mi24_rotor", "mi24_detail"):
        p = os.path.join(os.path.dirname(os.path.abspath(__file__)), m + ".py")
        if os.path.exists(p): exec(compile(open(p, encoding="utf-8").read(), p, "exec"))
    S.raw("")
    code, log = S.run(os.path.join(OUT, "mi24_raw.glb"))
    bad = [l for l in log.splitlines() if ("WT=" in l and ("WT=ok" not in l or "NM=0" not in l)) or "ERR" in l or "rror" in l or "APPROX" in l]
    faces = sum(int(l.split("F=")[1].split()[0]) for l in log.splitlines() if " F=" in l)
    print("код", code, "деталей", len(S.names), "граней", faces); print("\n".join(bad[:20]) if bad else "все тела замкнуты"); open(os.path.join(OUT, "log.txt"), "w", encoding="utf-8").write(log)
