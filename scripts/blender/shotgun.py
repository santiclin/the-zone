"""Двустволка. Детали разбиты по группам вида от первого лица: Barrel*, Body*.
Начало координат совпадает со spec.shotgun_hound: +Y вперёд, +Z вверх."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector
reset()


def loft(m, secs, n=20, p=2.6, caps=True):
    """Сечения (y, z, полуширина, полувысота): сглаженный прямоугольник."""
    rings = []
    for y, z, w, h in secs:
        r = []
        for k in range(n):
            a = k * 2 * math.pi / n; c, s = math.cos(a), math.sin(a)
            r.append(Vector((math.copysign(abs(c) ** (2 / p), c) * w, y, z + math.copysign(abs(s) ** (2 / p), s) * h)))
        rings.append(r)
    for A, B in zip(rings, rings[1:]):
        for k in range(n): m.face([A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]], [(0, 0)] * 4)
    if caps:
        for r in (rings[0], rings[-1][::-1]): m.face(r[::-1], [(0, 0)] * n)


def pipe(m, x, z, y0, y1, r, ri, n=20):
    ring = lambda y, q: [Vector((x + math.cos(k * 2 * math.pi / n) * q, y, z + math.sin(k * 2 * math.pi / n) * q)) for k in range(n)]
    g = [ring(y0, ri), ring(y0, r), ring(y0 + .06, r * 1.0), ring(y1 - .05, r * .82), ring(y1 - .04, r * .88), ring(y1, r * .88), ring(y1, ri), ring(y1 - .5, ri)]
    for A, B in zip(g, g[1:]):
        for k in range(n): m.face([A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]], [(0, 0)] * 4)


def wire(m, pts, r, n=8):
    prev = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); u = Vector((1, 0, 0)); w = t.cross(u)
        ring = [p + u * math.cos(k * 2 * math.pi / n) * r * 1.6 + w * math.sin(k * 2 * math.pi / n) * r for k in range(n)]
        if prev:
            for k in range(n): m.face([prev[k], prev[(k + 1) % n], ring[(k + 1) % n], ring[k]], [(0, 0)] * 4)
        prev = ring


def fix(o, bevel=0.0):
    bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_smooth_by_angle(angle=.75)
    return o


bs = Mesh()
for x in (-.074, .074): pipe(bs, x, .05, .14, 1.5, .078, .052)
loft(bs, [(.16, .118, .022, .014), (1.46, .102, .018, .012)], 8, 6)                      # прицельная планка
loft(bs, [(1.445, .125, .011, .011), (1.47, .125, .011, .011)], 8)                        # мушка
loft(bs, [(.14, -.02, .05, .05), (.3, -.03, .045, .045), (.36, -.01, .03, .03)], 12)      # подствольный крюк
bw = Mesh()
loft(bw, [(.2, -.045, .095, .055), (.26, -.06, .125, .075), (.5, -.055, .128, .078), (.78, -.035, .115, .068), (.9, -.02, .08, .05), (.93, -.01, .05, .03)], 24, 2.8)
rc = Mesh()
loft(rc, [(-.3, .0, .07, .09), (-.24, .015, .1, .125), (-.12, .015, .132, .135), (.1, .01, .142, .13), (.145, .0, .142, .12)], 24, 4)
loft(rc, [(-.27, .135, .02, .012), (-.12, .152, .022, .014), (-.05, .146, .016, .012)], 10)    # рычаг запирания
for x, y in ((-.035, -.07), (.035, -.02)):
    wire(rc, [Vector((x * .5, y, -.11)), Vector((x * .5, y + .012, -.16)), Vector((x * .5, y - .005, -.2)), Vector((x * .5, y - .03, -.215))], .009)
wire(rc, [Vector((0, .07, -.12)), Vector((0, .085, -.19)), Vector((0, .05, -.245)), Vector((0, -.04, -.262)), Vector((0, -.13, -.25)), Vector((0, -.18, -.2)), Vector((0, -.26, -.16))], .012)
st = Mesh()
loft(st, [(-.26, -.005, .072, .092), (-.34, -.035, .066, .08), (-.44, -.085, .064, .078), (-.54, -.13, .068, .092), (-.68, -.155, .078, .135), (-.9, -.19, .084, .185), (-1.14, -.225, .086, .22), (-1.2, -.232, .085, .222)], 26, 2.4)
bp = Mesh()
loft(bp, [(-1.2, -.232, .084, .22), (-1.235, -.236, .083, .216), (-1.25, -.238, .07, .2)], 26, 2.4)
sh = Mesh()
for x in (-.074, .074): pipe(sh, x, .05, .1, .32, .05, .02, 14)
obs = [fix(m.build(n, None)) for m, n in ((bs, "Barrel_Steel"), (bw, "Barrel_Wood"), (rc, "Body_Steel"), (st, "Body_Wood"), (bp, "Body_Rubber"), (sh, "Mag_Shells"))]
export("shotgun", obs)
preview("shotgun", obs, (1300, 600), target=(0, .15, -.05), dist=2.6, yaw=68, pitch=14)
