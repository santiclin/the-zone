"""Дорога смерти: отрезок лесной дороги длиной L вдоль Y, стыкуется сам с собой. Сетки Road__<Материал>, единица = 1 stud.
blender -b --factory-startup --python scripts/blender/road.py -> art/out/road.glb, road_centers.txt"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector
reset()
rng = random.Random(77)
L, HALF = 160.0, 13.0
WAVES = [(rng.randint(1, 9), rng.uniform(-.09, .09), rng.random() * 6.28, rng.uniform(.4, 1.0)) for _ in range(26)]


def wob(x, y):
    """Неровность, замкнутая по длине отрезка."""
    return sum(math.sin(k * math.tau * y / L + kx * x + p) * a / (k ** .7) for k, kx, p, a in WAVES) / 5


def edge(side, y): return HALF + 1.1 * wob(side * 40, y) + .7 * math.sin(math.tau * 7 * y / L + side) * .5
HOLES = [(rng.uniform(-9, 9), rng.uniform(-70, 70), rng.uniform(2.2, 4.6), rng.uniform(3, 8), rng.uniform(.10, .22)) for _ in range(11)]


def road_z(x, y):
    z = .55 - (x / HALF) ** 2 * .34 + wob(x, y) * .10
    for s in (-1, 1): z -= .16 * math.exp(-((x - s * 5.6) / 1.5) ** 2)                       # колеи
    for hx, hy, rx, ry, d in HOLES:
        q = ((x - hx) / rx) ** 2 + ((y - hy) / ry) ** 2
        if q < 1: z -= d * (1 - q) ** .7
    return z


def land_z(x, y):
    a = abs(x); s = 1 if x > 0 else -1; t = a - 13
    z = .20 if t < 0 else .20 - .25 * min(t / 4, 1)
    z -= 2.6 * math.exp(-((a - 23.5) / 3.6) ** 2)
    z += min(1, max(0, (a - 27) / 40)) * (2.2 + 2.4 * wob(x * .5, y)) + max(0, a - 70) * .07 + wob(x, y) * min(1, max(0, t / 6)) * .9
    return z


def grid(name, xs, ys, fz, keep=lambda x, y: True, uv=.05):
    m = Mesh(); P = lambda x, y: (x, y, fz(x, y))
    for y0, y1 in zip(ys, ys[1:]):
        X0, X1 = xs(y0), xs(y1)
        for a0, b0, a1, b1 in zip(X0, X0[1:], X1, X1[1:]):
            if keep((a0 + b0) / 2, (y0 + y1) / 2): m.face([P(a0, y0), P(b0, y0), P(b1, y1), P(a1, y1)], [(a0 * uv, y0 * uv), (b0 * uv, y0 * uv), (b1 * uv, y1 * uv), (a1 * uv, y1 * uv)])
    o = m.build(name, None); return o


ys = [-L / 2 + L * i / 80 for i in range(81)]
def across(y): e0, e1 = -edge(-1, y), edge(1, y); return [e0 + (e1 - e0) * i / 26 for i in range(27)]
objs = [grid("Road__Asphalt", across, ys, road_z)]
gy = [-L / 2 + L * i / 40 for i in range(41)]
AX = [12, 14, 16, 18.5, 21, 23.5, 26, 29, 33, 38, 44, 52, 62, 75, 92, 115, 145, 180]
objs.append(grid("Road__Mud", lambda y: [s for s in [-v for v in reversed(AX[:6])]] + AX[:6], gy, lambda x, y: land_z(x, y) + .02, lambda x, y: abs(x) > 12))
objs.append(grid("Road__LeafyGrass", lambda y: [-v for v in reversed(AX[4:])] + AX[4:], gy, land_z, lambda x, y: abs(x) > 20))
# лужи: плоские зеркала в ямах и колеях, край рваный
m = Mesh()
def puddle(cx, cy, rx, ry, z):
    n = 26; P = [(cx + math.cos(a) * rx * (1 + .22 * math.sin(3 * a + cx) + .12 * math.sin(7 * a + cy)), cy + math.sin(a) * ry * (1 + .18 * math.sin(2 * a + cy) + .10 * math.sin(5 * a)), z) for a in (math.tau * i / n for i in range(n))]
    m.face(P, [(0, 0)] * n)
for hx, hy, rx, ry, d in HOLES: puddle(hx, hy, rx * .80, ry * .80, road_z(hx + rx * .8, hy) - .02)
for i in range(16):
    s = rng.choice((-1, 1)); x, y = s * 5.6 + rng.uniform(-.4, .4), rng.uniform(-72, 72); puddle(x, y, rng.uniform(.8, 1.3), rng.uniform(3, 7), road_z(x, y) + .05)
for i in range(7):
    s = rng.choice((-1, 1)); y = rng.uniform(-66, 66); puddle(s * 23.5, y, rng.uniform(1.6, 2.6), rng.uniform(6, 12), land_z(23.5, y) + .45)
objs.append(m.build("Road__Water", None))
# прерывистая разметка, стёртая
m = Mesh(); y = -L / 2 + 3
while y < L / 2 - 8:
    for i in range(6):
        if rng.random() < .68:
            a, b = y + i * 1.2, y + i * 1.2 + 1.2; w0, w1 = .28 - rng.random() * .12, .28 - rng.random() * .12; m.face([(-w0, a, road_z(0, a) + .03), (w1, a, road_z(0, a) + .03), (w0, b, road_z(0, b) + .03), (-w1, b, road_z(0, b) + .03)], [(0, 0)] * 4)
    y += 20
objs.append(m.build("Road__Plaster", None))
with open(os.path.join(OUT, "road_centers.txt"), "w") as f:
    for o in objs:
        P = [v.co for v in o.data.vertices]; lo = [min(p[i] for p in P) for i in range(3)]; hi = [max(p[i] for p in P) for i in range(3)]; c = [(a + b) / 2 for a, b in zip(lo, hi)]
        f.write("%s = Vector3.new(%.4f, %.4f, %.4f),\n" % (o.name, c[0], c[2], -c[1]))
export("road", objs)
