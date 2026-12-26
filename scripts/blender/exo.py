"""Экзоскелет поверх солдата: каркас по замерам его тела. Каждая деталь названа частью тела, на которой держится.
Оси: x как в Roblox, вперёд +Y, вверх +Z, начало координат в HumanoidRootPart.
trooper_scan.txt: замеры тела (16 уровней по 32 луча вокруг оси каждой части), их снимает scripts/studio/exo.luau.

Запуск: blender -b --factory-startup --python scripts/blender/exo.py [-- draft]   -> art/out/exo.glb, exo_centers.txt, preview_exo_*.jpg"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
sys.argv, ARG = sys.argv[:1] + ["exo"], sys.argv[-1]
import gunlib as G
from gunlib import *
FRAME = shader("frame", (.085, .088, .080), .50, .75, 1.3); PLATE = shader("plate", (.105, .110, .078), .62, .35, 1.2, (.34, .33, .30)); MARK = shader("mark", (.50, .33, .035), .6, .1, .9, (.12, .12, .11))
WEB = shader("web", (.040, .042, .032), .92, 0, .1, (.07, .07, .06), 2.6); CHROME = shader("chrome", (.42, .42, .40), .22, 1, .3)
V = Vector
def bl(p): return V((p[0], -p[2], p[1]))


BODY = {}
for block in open(os.path.join(os.path.dirname(__file__), "trooper_scan.txt")).read().split("@")[1:]:
    head, *rows = block.strip().split("\n"); n, *f = head.split(); f = list(map(float, f))
    BODY[n] = dict(a=bl(f[0:3]), b=bl(f[3:6]), u=bl(f[6:9]), w=bl(f[9:12]), r=[[int(q) / 1000 for q in l.split(",")] for l in rows])


def surface(part, t, off):
    """Обвод части тела на доле t её длины, отодвинутый на off; дыры замеров закрываются соседями."""
    B = BODY[part]; c = B["a"].lerp(B["b"], t); L = max(0, min(15, int(t * 16))); r = B["r"][L][:]; good = [q for q in r if q]
    for i in range(32):
        if not r[i]: r[i] = next((r[(i + s * k) % 32] for k in range(1, 17) for s in (1, -1) if r[(i + s * k) % 32]), .3)
    med = sorted(good)[len(good) // 2]; r = [min(q, med * 1.35) for q in r]
    r = [max(r[(i + k) % 32] for k in (-1, 0, 1)) for i in range(32)]; r = [sum(r[(i + k) % 32] for k in range(-2, 3)) / 5 for i in range(32)]
    return c, [B["u"] * math.cos(2 * math.pi * i / 32) + B["w"] * math.sin(2 * math.pi * i / 32) for i in range(32)], [q + off for q in r], (B["b"] - B["a"]).normalized()


def cuff(part, t, width, mat, sx, off=.02, thick=.03, span=(0, 32)):
    """Манжета вокруг части тела. span: какие лучи закрыты."""
    c, d, r, ax = surface(part, t, off); m = lambda p: V((p.x * sx, p.y, p.z)); I = [i % 32 for i in range(span[0], span[1] + (span[1] - span[0] < 32))]; full = span[1] - span[0] >= 32
    rings = []
    for i in I:
        p, q = c + d[i] * r[i], c + d[i] * (r[i] + thick); e = thick * .35; h = width / 2
        rings.append([m(p - ax * h), m(p + ax * h), m(q - d[i] * e + ax * h), m(q + ax * (h - e)), m(q - ax * (h - e)), m(q - d[i] * e - ax * h)])
    if full: rings.append(rings[0])
    bm = bmesh.new(); rows = [[bm.verts.new(p) for p in x] for x in rings]
    for A, B in zip(rows, rows[1:]):
        for k in range(6): bm.faces.new((A[k], A[(k + 1) % 6], B[(k + 1) % 6], B[k]))
    if full: bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    else: bm.faces.new(rows[0]); bm.faces.new(rows[-1])
    return put(bm, mat)


def disc(at, r, w, sx, mat=FRAME):
    """Шарнир: ось вдоль X, болт и кольцо снаружи."""
    x, y, z = at; lathe([(sx * -w, r * .9), (sx * -w * .8, r), (sx * w * .6, r), (sx * w * .8, r * .9), (sx * w * .8, r * .70), (sx * w * .55, r * .66), (sx * w * .55, r * .42), (sx * w * 1.05, r * .38), (sx * w * 1.05, r * .1)], mat, (x * sx, y, z), "X", 28)
    for i in range(6): a = i * math.pi / 3 + .3; lathe([(sx * w * .8, .017), (sx * w * 1.0, .015)], CHROME, (x * sx, y + math.cos(a) * r * .84, z + math.sin(a) * r * .84), "X", 6)


def bar(a, b, w, t, mat, sx, bevel=.012, face=(1, 0, 0)):
    """Плоская тяга от a к b: ширина w, толщина t вдоль face."""
    a, b = V((a[0] * sx, *a[1:])), V((b[0] * sx, *b[1:])); d = (b - a).normalized(); f = V((face[0] * sx, *face[1:])); f = (f - d * f.dot(d)).normalized(); s = d.cross(f)
    bm = bmesh.new(); A, B = ([bm.verts.new(p + s * i * w / 2 + f * j * t / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for p in (a, b))
    for k in range(4): bm.faces.new((A[k], A[(k + 1) % 4], B[(k + 1) % 4], B[k]))
    bm.faces.new(A); bm.faces.new(B); return put(bm, mat, bevel)


def piston(a, b, r, sx):
    a, b = V((a[0] * sx, *a[1:])), V((b[0] * sx, *b[1:])); m = a.lerp(b, .55); rod([a, m], r, FRAME, 14); rod([m, a.lerp(b, .60)], r * 1.25, MARK, 14); rod([a.lerp(b, .58), b], r * .52, CHROME, 12)
    for p in (a, b): bpy_ball(p, r * 1.2)


def bpy_ball(p, r):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r); bmesh.ops.translate(bm, vec=p, verts=bm.verts); put(bm, FRAME)


def hose(pts, r, mat=RUB):
    P = curve(pts, 9); rod(P, r, mat, 10)
    for i in range(2, len(P) - 2, 2): d = (P[i + 1] - P[i - 1]).normalized() * r * .28; rod([P[i] - d, P[i] + d], r * 1.16, mat, 10)


def shell(part, t0, t1, i0, i1, off, thick, mat, sx, rows=6, crown=0.0):
    """Изогнутая плита по форме тела: доли длины t0..t1, лучи i0..i1."""
    grid, m = [], (lambda p: V((p.x * sx, p.y, p.z)))
    for j in range(rows + 1):
        t = t0 + (t1 - t0) * j / rows; c, d, r, _ = surface(part, t, off); k = math.sin(math.pi * j / rows) * crown; grid.append([(c + d[i % 32] * (r[i % 32] + k), d[i % 32]) for i in range(i0, i1 + 1)])
    bm = bmesh.new(); O = [[bm.verts.new(m(p + d * thick)) for p, d in g] for g in grid]; I = [[bm.verts.new(m(p)) for p, d in g] for g in grid]; n = i1 - i0
    for j in range(rows):
        for i in range(n): bm.faces.new((O[j][i], O[j][i + 1], O[j + 1][i + 1], O[j + 1][i])); bm.faces.new((I[j][i], I[j + 1][i], I[j + 1][i + 1], I[j][i + 1]))
        for i, s in ((0, 1), (n, -1)): bm.faces.new((O[j][i], O[j + 1][i], I[j + 1][i], I[j][i]))
    for j in (0, rows):
        for i in range(n): bm.faces.new((O[j][i], O[j][i + 1], I[j][i + 1], I[j][i]))
    for _ in range(2): bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=.4, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    return put(bm, mat, .010)


HIP, KNEE, ANKLE = (.80, .0, -1.20), (.70, -.03, -2.34), (.60, -.06, -3.40)
SHOULDER, ELBOW, WRIST = (.92, -.18, .80), (1.50, -.26, .10), (1.98, .24, -.18)
for sx, side in ((1, "Right"), (-1, "Left")):
    begin(side + "UpperLeg"); disc(HIP, .155, .055, sx)
    for dy in (-.055, .055): bar((HIP[0] + .01, dy, -1.30), (KNEE[0] + .01, KNEE[1] + dy * .8, -2.26), .045, .045, FRAME, sx)
    for z in (-1.52, -1.80, -2.08): k = (z + 1.2) / -1.14; bar((HIP[0] + (KNEE[0] - HIP[0]) * k + .012, -.09, z), (HIP[0] + (KNEE[0] - HIP[0]) * k + .012, .09, z), .07, .055, PLATE, sx)
    cuff("RightUpperLeg", .36, .15, FRAME, sx); cuff("RightUpperLeg", .80, .10, WEB, sx, .012, .022); shell("RightUpperLeg", .30, .72, 21, 28, .045, .03, PLATE, sx, crown=.02); bar((.56, 0, -1.70), (.78, 0, -1.70), .10, .05, FRAME, sx, face=(0, 0, 1))
    piston((.80, -.13, -1.34), (.71, -.15, -2.16), .034, sx)
    begin(side + "LowerLeg"); disc(KNEE, .135, .05, sx)
    bar((KNEE[0] + .01, KNEE[1], -2.42), (ANKLE[0] + .01, ANKLE[1], -3.32), .085, .045, FRAME, sx); bar((KNEE[0] + .035, KNEE[1], -2.56), (ANKLE[0] + .035, ANKLE[1], -3.18), .045, .02, MARK, sx, .006)
    cuff("RightLowerLeg", .34, .13, FRAME, sx); cuff("RightLowerLeg", .78, .10, FRAME, sx); shell("RightLowerLeg", .02, .24, 20, 28, .05, .035, PLATE, sx, 5, .035); shell("RightLowerLeg", .36, .82, 20, 28, .035, .026, PLATE, sx, crown=.012)
    bar((.50, -.04, -2.67), (.70, -.04, -2.67), .10, .05, FRAME, sx, face=(0, 0, 1)); bar((.46, -.06, -3.16), (.63, -.06, -3.16), .09, .05, FRAME, sx, face=(0, 0, 1)); piston((.62, -.20, -2.50), (.55, -.22, -3.20), .030, sx)
    begin(side + "Foot"); disc(ANKLE, .10, .045, sx); bar((ANKLE[0], ANKLE[1], -3.46), (.52, ANKLE[1], -3.70), .13, .04, FRAME, sx)
    box((.28 * sx, .10, -3.735), (.46, 1.02, .045), FRAME, .014); [box((.28 * sx, -.34 + i * .17, -3.765), (.44, .07, .03), RUB, .008) for i in range(6)]
    bar((.07, .30, -3.56), (.49, .30, -3.56), .13, .03, WEB, sx, face=(0, .5, 1)); [bar((x, .30, -3.72), (x, .30, -3.55), .12, .03, FRAME, sx) for x in (.06, .50)]
    begin(side + "UpperArm"); disc(SHOULDER, .13, .05, sx)
    shell("RightUpperArm", .16, .60, 5, 27, .055, .035, PLATE, sx, 7, .045)
    bar((SHOULDER[0] + .06, SHOULDER[1] - .02, SHOULDER[2] - .12), (ELBOW[0], ELBOW[1], ELBOW[2] + .04), .075, .04, FRAME, sx, face=(.6, -.8, .2)); cuff("RightUpperArm", .80, .10, FRAME, sx, .015); piston((1.02, -.30, .62), (1.42, -.32, .16), .026, sx)
    begin(side + "LowerArm"); bpy_ball(V((ELBOW[0] * sx, ELBOW[1], ELBOW[2])), .085)
    bar(ELBOW, WRIST, .07, .038, FRAME, sx, face=(.5, -.6, .6)); cuff("RightLowerArm", .34, .11, FRAME, sx, .018); cuff("RightLowerArm", .80, .09, FRAME, sx, .018); shell("RightLowerArm", .30, .84, 10, 22, .04, .026, PLATE, sx, crown=.012)
begin("LowerTorso"); cuff("LowerTorso", .62, .17, WEB, 1, .03, .035); cuff("LowerTorso", .62, .06, FRAME, 1, .062, .02)
for sx in (1, -1): bar((.60, 0, -1.03), (.80, 0, -1.10), .20, .06, FRAME, sx, face=(0, 0, 1)); bar((.74, 0, -.98), (.78, 0, -1.22), .16, .05, FRAME, sx)
box((0, .60, -1.02), (.22, .05, .19), PLATE, .015); box((0, .628, -1.02), (.12, .02, .09), MARK, .006)
begin("UpperTorso")
BACK = -.84
box((0, BACK, .16), (.62, .20, 1.02), FRAME, .035); box((0, BACK - .11, .30), (.40, .10, .56), PLATE, .03); [box((0, BACK - .165, .12 + i * .07), (.30, .02, .028), HOLE, .004) for i in range(6)]
for sx in (1, -1):
    lathe([(-.40, .06), (-.38, .105), (.30, .105), (.36, .08), (.38, .035), (.46, .035)], PLATE, (.40 * sx, BACK - .06, .14), "Z", 24); [lathe([(z - .025, .11), (z - .02, .118), (z + .02, .118), (z + .025, .11)], MARK if z > 0 else FRAME, (.40 * sx, BACK - .06, .14), "Z", 24) for z in (-.24, .18)]
    hose([(.40 * sx, BACK - .06, .60), (.46 * sx, BACK + .02, .78), (.64 * sx, -.60, .82), (.86 * sx, -.30, .83)], .032)
    bar((.28, BACK + .06, .62), (.66, -.62, .84), .11, .06, FRAME, sx, face=(0, -.4, 1)); bar((.66, -.62, .84), (.88, -.20, .82), .11, .06, FRAME, sx, face=(0, -.2, 1))
    rod(curve([(.40 * sx, -.72, .78), (.41 * sx, -.42, 1.03), (.40 * sx, -.02, 1.07), (.36 * sx, .32, .93), (.31 * sx, .52, .62)]), .040, FRAME, 12)
    bar((.24, BACK + .04, -.28), (.42, -.70, -.86), .10, .06, FRAME, sx, face=(0, -1, 0)); bar((.42, -.70, -.86), (.64, -.30, -.98), .10, .06, FRAME, sx, face=(0, -.6, -1))
    box((.31 * sx, .565, .55), (.15, .06, .17), FRAME, .015)
extrude([(-.30, .20), (-.36, .10), (-.33, -.14), (-.20, -.22), (.20, -.22), (.33, -.14), (.36, .10), (.30, .20)], .50, .555, PLATE, (0, .50), bevel=.016); extrude([(-.17, .09), (-.20, .03), (-.17, -.09), (.17, -.09), (.20, .03), (.17, .09)], .55, .585, FRAME, (0, .50), bevel=.010)
box((-.06, .592, .50), (.12, .012, .05), MARK, .003); lathe([(.58, .035), (.60, .033), (.60, .02)], RED, (.11, 0, .50), "Y", 18)

objs = lambda: [o for q in G.PARTS.values() for o in q]


def dummy():
    """Тело по замерам, только для проверки посадки."""
    m = bpy.data.materials.new("skin"); m.diffuse_color = (.2, .22, .16, 1); m.use_nodes = True; next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (.17, .19, .13, 1); out = []
    for n in BODY:
        for sx in ((1,) if "Torso" in n or n == "Head" else (1, -1)):
            G.CUR = []; bm = bmesh.new(); R = []
            for j in range(16):
                B = BODY[n]; c = B["a"].lerp(B["b"], (j + .5) / 16); R.append([bm.verts.new(V(((c + (B["u"] * math.cos(i * math.pi / 16) + B["w"] * math.sin(i * math.pi / 16)) * r).x * sx, *(c + (B["u"] * math.cos(i * math.pi / 16) + B["w"] * math.sin(i * math.pi / 16)) * r)[1:]))) if r else None for i, r in enumerate(B["r"][j])])
            for P, Q in zip(R, R[1:]):
                for i in range(32):
                    q = (P[i], P[(i + 1) % 32], Q[(i + 1) % 32], Q[i])
                    if all(q): bm.faces.new(q)
            out.append(put(bm, m))
    return out


def shots(L):
    for tag, yaw in (("front", 205), ("side", 270), ("back", 25)):
        for o in list(bpy.data.objects):
            if o.type in ("CAMERA", "LIGHT"): bpy.data.objects.remove(o)
        preview("exo_" + tag, L, (640, 1000), yaw=yaw, pitch=6, dist=13)


if ARG == "draft": bpy.context.view_layer.update(); shots(objs() + dummy()); sys.exit()
joined, final = bake_all("exo_", 2048)
for o in joined: o.data.materials.clear(); o.data.materials.append(final); o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons)); o.name = "exo_" + o.name.replace("exo_", "")
centers("exo", joined); print("TRIS", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in joined}); export("exo", joined); shots(joined + dummy())
