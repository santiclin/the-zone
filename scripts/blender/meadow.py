"""Луг последней сцены: земля одной сеткой. Вершина холма у начала координат, склон к пруду, дальние холмы.
blender -b --factory-startup --python scripts/blender/meadow.py -> art/out/meadow.glb. Высота land() повторена в Client/MeadowScene.luau."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
reset()


def smooth(x, a, b):
    k = min(1, max(0, (x - a) / (b - a))); return k * k * (3 - 2 * k)


def land(x, z):
    h = 1.5 * math.sin(x * .021 + .6) * math.cos(z * .017) + .35 * math.sin(x * .07 + z * .05)
    h -= 17 * smooth(-z, 22, 165)
    h += 74 * smooth(-z, 270, 760) * (.62 + .38 * math.sin(x * .0062 + 1.1)) + 9 * smooth(z, 50, 170)
    h += 26 * smooth(abs(x), 150, 520) * (.7 + .3 * math.sin(z * .011 + x * .004))
    return h


def steps(lo, hi, near, k):   # шаг растёт от середины
    out = [0.0]
    while out[-1] < hi: out.append(out[-1] + near + out[-1] * k)
    low = [0.0]
    while low[-1] < -lo: low.append(low[-1] + near + low[-1] * k)
    return [-v for v in reversed(low[1:])] + out


xs, zs = steps(-820, 820, 5, .09), steps(-900, 260, 5, .09)
m = Mesh(); uv = 1 / 26; P = lambda x, z: (x, -z, land(x, z)); T = lambda x, z: (x * uv, z * uv)
for z0, z1 in zip(zs, zs[1:]):
    for x0, x1 in zip(xs, xs[1:]): m.face([P(x0, z1), P(x1, z1), P(x1, z0), P(x0, z0)], [T(x0, z1), T(x1, z1), T(x1, z0), T(x0, z0)])
o = m.build("Meadow__Ground", None)
v = [w.co for w in o.data.vertices]; lo = [min(q[i] for q in v) for i in range(3)]; hi = [max(q[i] for q in v) for i in range(3)]
print("CENTER", (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2, -(lo[1] + hi[1]) / 2, "SIZE", hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1], "faces", len(o.data.polygons), "up", o.data.polygons[0].normal)
export("meadow", [o], "NONE")
