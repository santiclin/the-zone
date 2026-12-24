"""Руки от первого лица и мелкие предметы. Текстур нет: материал и цвет назначает Studio.
blender -b --factory-startup --python scripts/blender/props.py
Оси: +Y вперёд по стволу, +Z вверх; начало координат в точке хвата."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector, Matrix, noise as mnoise

reset()


def ball(bm_list, p, r, s=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, location=p, scale=(r * s[0], r * s[1], r * s[2]))
    bm_list.append(bpy.context.object)


def chain(parts, pts, radii):
    """Капсулы вдоль ломаной: частые шары, которые потом сольёт ремеш."""
    for (a, ra), (b, rb) in zip(zip(pts, radii), zip(pts[1:], radii[1:])):
        a, b = Vector(a), Vector(b); n = max(2, int((b - a).length / .008))
        for i in range(n + 1):
            t = i / n; ball(parts, a.lerp(b, t), ra + (rb - ra) * t)


def fuse(name, parts, voxel, tris, smooth_n=6):
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join(); o = bpy.context.object; o.name = name; o.data.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = voxel; bpy.ops.object.modifier_apply(modifier="r")
    m = o.modifiers.new("s", "SMOOTH"); m.factor = .5; m.iterations = smooth_n; bpy.ops.object.modifier_apply(modifier="s")
    if tris:
        m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1, tris / (len(o.data.polygons) * 2)); bpy.ops.object.modifier_apply(modifier="d")
    bpy.ops.object.shade_smooth()
    return o


def fist(name, trigger):
    parts = []; H = (.088, .03, -.028, -.083); R = (.035, .036, .035, .032)
    for i, (z, r) in enumerate(zip(H, R)):
        if i == 0 and trigger:
            pts = [(.095, -.03, z), (.108, .06, z + .012), (.085, .15, z + .02), (.03, .185, z + .02)]
        else:
            k = 1 - .05 * i
            pts = [(.095, -.03, z), (.108 * k, .05, z), (.075 * k, .118, z), (-.015, .13 * k, z), (-.085, .085, z), (-.082, .02, z)]
        chain(parts, pts, [r * 1.12, r * 1.12, r * 1.05, r, r * .97, r * .85])
        ball(parts, (pts[1][0] + .006, pts[1][1], z), r * 1.25)
    chain(parts, [(.07, -.15, .035), (.02, -.125, .1), (-.055, -.075, .118), (-.095, .01, .112)], [.05, .048, .041, .033])
    for z in (-.07, -.03, .01, .05, .075): chain(parts, [(.09, -.02, z), (.07, -.16, z * .75)], [.036, .04])
    chain(parts, [(.065, -.15, 0), (.085, -.26, -.05)], [.062, .058])
    return fuse(name, parts, .0085, 2600, 5)


def sleeve(name, start, end, r0, r1, seed):
    """Рукав со складками и подвёрнутой манжетой."""
    a, b = Vector(start), Vector(end); d = (b - a).normalized(); u = d.orthogonal().normalized(); w = d.cross(u); L = (b - a).length
    m = Mesh(); rows, cols = 46, 28; g = []
    for i in range(rows + 1):
        t = i / rows; row = []
        for j in range(cols):
            an = j / cols * 2 * math.pi
            r = r0 + (r1 - r0) * t ** .7
            fold = mnoise.noise(Vector((math.cos(an) * 1.1, math.sin(an) * 1.1, t * 9 + seed))) * .026 + math.sin(t * 44 + math.cos(an + seed) * 2.6) * .009
            r += fold * min(1, max(0, (t - .1) * 9))
            if t < .1: r += .014 - .008 * abs(t - .05) / .05
            row.append(a + d * L * t + (u * math.cos(an) + w * math.sin(an)) * r)
        g.append(row)
    inner = [a + d * .05 + (p - a - d * 0) * .72 for p in g[0]]
    for j in range(cols):
        k = (j + 1) % cols
        m.face([inner[j], inner[k], g[0][k], g[0][j]], [(0, 0)] * 4)
        for i in range(rows): m.face([g[i][j], g[i][k], g[i + 1][k], g[i + 1][j]], [(0, 0)] * 4)
    return m.build(name, None)


def rocks(name, n, R):
    import random
    rng = random.Random(4); obs = []
    for i in range(n):
        a = i / n * 2 * math.pi + rng.uniform(-.1, .1); s = rng.uniform(.42, .66)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=s, location=(0, 0, 0)); o = bpy.context.object
        off = Vector((rng.random() * 50, rng.random() * 50, 0)); sq = Vector((rng.uniform(.8, 1.25), rng.uniform(.75, 1.1), rng.uniform(.55, .8)))
        for v in o.data.vertices:
            v.co = Vector(x * y for x, y in zip(v.co * (1 + mnoise.noise(v.co * 1.6 + off) * .55 + mnoise.noise(v.co * 5 + off) * .1), sq))
        o.location = (math.cos(a) * R, math.sin(a) * R, s * .22); o.rotation_euler = (rng.uniform(-.3, .3), rng.uniform(-.3, .3), rng.random() * 6)
        obs.append(o)
    return join(name, obs)


def logs(name):
    import random
    rng = random.Random(8); obs = []
    for i in range(7):
        a = i * .9 + rng.uniform(-.2, .2); L = rng.uniform(1.7, 2.4); r = rng.uniform(.13, .2)
        bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=r, depth=L, end_fill_type="TRIFAN"); o = bpy.context.object
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.subdivide(number_cuts=2); bpy.ops.object.mode_set(mode="OBJECT")
        off = Vector((i * 7, 0, 0))
        for v in o.data.vertices:
            k = 1 + mnoise.noise(Vector((v.co.x * 9, v.co.y * 9, v.co.z * 1.6)) + off) * .32; v.co.x *= k; v.co.y *= k
        lean = .95 if i < 5 else 1.5
        o.rotation_euler = (0, lean, a); o.location = (math.cos(a) * -.52, math.sin(a) * -.52, .52 if i < 5 else .2)
        obs.append(o)
    return join(name, obs)


def join(name, obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); o = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); o.name = o.data.name = name
    bpy.ops.object.shade_smooth_by_angle(angle=.7)
    return o


def ash(name):
    m = Mesh(); n = 24; rings = [(0, .2), (.5, .17), (1.0, .1), (1.6, .02), (1.9, -.06)]; g = []
    for r, z in rings:
        g.append([Vector((math.cos(k * 2 * math.pi / n) * r, math.sin(k * 2 * math.pi / n) * r, z + mnoise.noise(Vector((math.cos(k * 2 * math.pi / n) * r * 2, math.sin(k * 2 * math.pi / n) * r * 2, 3))) * .07)) for k in range(n)])
    for A, B in zip(g, g[1:]):
        for k in range(n): m.face([A[k], B[k], B[(k + 1) % n], A[(k + 1) % n]], [(0, 0)] * 4)
    return m.build(name, None)


R = fist("HandR", True)
L = fist("HandL", False)
L.data.transform(Matrix(((0, 1, 0, 0), (0, 0, 1, 0), (-1, 0, 0, 0), (0, 0, 0, 1)))); L.data.flip_normals()
def aim(p, d, n): return tuple(Vector(p) + Vector(d).normalized() * n)
wr = (.085, -.25, -.05); wl = (-.25, -.05, -.085)
SR = sleeve("SleeveR", aim(wr, (-.42, 1, .55), .03), aim(wr, (.42, -1, -.55), 1.25), .082, .15, 3)
SL = sleeve("SleeveL", aim(wl, (.6, .9, .75), .03), aim(wl, (-.6, -.9, -.75), 1.25), .082, .15, 8)
export("props_hands", [R, L, SR, SL])
S, G, A = rocks("FireStones", 11, 2.0), logs("FireLogs"), ash("FireAsh")
export("props_fire", [S, G, A])
for o, x in ((R, 0), (SR, 0), (L, 1.6), (SL, 1.6)): o.location.x += x
for o in (S, G, A): o.location = (.6, 7, -.8)
preview("props", [R, L, SR, SL], (1300, 800), target=(.6, -.2, -.1), dist=3.4, yaw=-25, pitch=25)
