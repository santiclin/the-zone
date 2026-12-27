"""Общее для моделей от первого лица: воронёный металл с потёртостями, тела вращения, выдавливание, вырезы, запекание в один атлас.
Оси: +Y вперёд, +Z вверх, единица = 1 stud. begin(имя) открывает деталь, всё после него попадает в неё."""
from zonelib import *
import bmesh
from mathutils import Vector, Matrix
reset()
sc = bpy.context.scene




# ---------------------------------------------------------------- материалы: воронение с потёртыми кромками
def shader(name, base, rough, metal, wear=1.0, bare=(.46, .45, .43), grain=1.0, glow=0.0, scr=.35, rub=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N, L = nt.nodes, nt.links
    N.clear()
    def node(t, **k):
        n = N.new(t)
        for a, b in k.items(): setattr(n, a, b)
        return n
    def math_(op, a, b=None, clamp=True):
        n = node("ShaderNodeMath", operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L.new(v, n.inputs[i])
        return n.outputs[0]
    def noise_(scale, detail=6, stretch=None):
        n = node("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail
        c = node("ShaderNodeTexCoord"); v = c.outputs["Object"]
        if stretch:
            mp = node("ShaderNodeMapping"); mp.inputs["Scale"].default_value = stretch; L.new(v, mp.inputs[0]); v = mp.outputs[0]
        L.new(v, n.inputs["Vector"]); return n.outputs[0]
    def ao(inside, dist):
        n = node("ShaderNodeAmbientOcclusion", inside=inside, samples=16); n.inputs["Distance"].default_value = dist; return n.outputs["AO"]
    def lerp(t, a, b):
        n = node("ShaderNodeMix", data_type="RGBA"); L.new(t, n.inputs[0])
        for i, v in ((6, a), (7, b)):
            if isinstance(v, tuple): n.inputs[i].default_value = (*v, 1)
            else: L.new(v, n.inputs[i])
        return n.outputs[2]
    # кромка: нормаль со скруглением расходится с настоящей; на тонких пластинах одного затенения изнутри мало
    soft = node("ShaderNodeBevel", samples=12); soft.inputs["Radius"].default_value = .007
    geo = node("ShaderNodeNewGeometry"); dot = node("ShaderNodeVectorMath", operation="DOT_PRODUCT"); L.new(soft.outputs[0], dot.inputs[0]); L.new(geo.outputs["Normal"], dot.inputs[1])
    turn = math_("MULTIPLY", math_("SUBTRACT", 1.0, dot.outputs["Value"]), 9)
    edge = math_("MULTIPLY", math_("MULTIPLY", math_("SUBTRACT", 1.0, ao(True, .012)), 1.9), turn)
    patch = math_("MULTIPLY", math_("SUBTRACT", noise_(26), .36), 3.6)
    scratch = math_("MULTIPLY", math_("SUBTRACT", noise_(30, 3, (5, .35, 5)), .665), 9)
    worn = math_("MULTIPLY", math_("ADD", math_("MULTIPLY", edge, patch), math_("MULTIPLY", scratch, scr)), wear)
    dirt = math_("MULTIPLY", math_("SUBTRACT", 1.0, ao(False, .05)), 1.3)
    tone = math_("ADD", math_("MULTIPLY", noise_(9), .7), .65, False)
    col = node("ShaderNodeVectorMath", operation="SCALE"); col.inputs[0].default_value = base; L.new(tone, col.inputs["Scale"])
    c = col.outputs[0]
    if rub:                                                                  # натёртые вдоль ствола полосы и пятна, между ними почти чёрное
        streak = math_("MULTIPLY", math_("SUBTRACT", noise_(22, 5, (6, .22, 6)), .38), 3.4); blot = math_("ADD", math_("MULTIPLY", math_("SUBTRACT", noise_(3, 5, (1, .5, 1)), .40), 1.3), .28)
        fine = math_("MULTIPLY", math_("SUBTRACT", noise_(70, 4), .30), 2.2)
        c = lerp(math_("MULTIPLY", math_("MULTIPLY", math_("ADD", math_("MULTIPLY", streak, .55), .18), math_("ADD", blot, .15)), math_("MULTIPLY", fine, rub)), c, tuple(a * .55 for a in bare))
        halo = math_("MULTIPLY", math_("SUBTRACT", 1.0, ao(True, .05)), math_("MULTIPLY", patch, .55)); c = lerp(halo, c, tuple(a * .6 for a in bare))
    c = lerp(worn, c, bare)
    c = lerp(math_("MULTIPLY", dirt, .75), c, (.030, .024, .018))
    if glow: c = node("ShaderNodeRGB"); c.outputs[0].default_value = (*base, 1); c = c.outputs[0]
    r = math_("ADD", math_("MULTIPLY", math_("SUBTRACT", noise_(60), .5, False), .22, False), rough)
    r = math_("ADD", math_("MULTIPLY", worn, .34 - rough, False), r); r = math_("ADD", r, math_("MULTIPLY", dirt, .25))
    me = math_("MULTIPLY", math_("ADD", metal, math_("MULTIPLY", worn, 1 - metal)), math_("SUBTRACT", 1.0, math_("MULTIPLY", dirt, .6)))
    bump = node("ShaderNodeBump"); bump.inputs["Strength"].default_value = .16 * grain; bump.inputs["Distance"].default_value = .004
    L.new(noise_(240, 3), bump.inputs["Height"])
    bev = node("ShaderNodeBevel", samples=8); bev.inputs["Radius"].default_value = .004; L.new(bev.outputs[0], bump.inputs["Normal"])
    b = node("ShaderNodeBsdfPrincipled"); L.new(c, b.inputs["Base Color"]); L.new(r, b.inputs["Roughness"]); L.new(me, b.inputs["Metallic"]); L.new(bump.outputs[0], b.inputs["Normal"])
    e = node("ShaderNodeEmission"); e.name = "Bake_Emit"; o = node("ShaderNodeOutputMaterial"); o.name = "Out"; L.new(b.outputs[0], o.inputs[0])
    t = node("ShaderNodeTexImage"); t.name = "Target"; N.active = t
    m["sockets"] = 1; SOCK[name] = {"color": c, "rough": r, "metal": me, "bsdf": b.outputs[0], "emit": e, "out": o, "target": t}
    return m


SOCK = {}
BLACK = shader("black", (.030, .031, .033), .46, .85, 1.0)
GREY = shader("grey", (.060, .064, .066), .42, .9, .9)
POLY = shader("poly", (.022, .023, .022), .68, 0, .35, (.10, .10, .095), 2.4)
RUB = shader("rubber", (.014, .014, .014), .85, 0, .1, (.05, .05, .05), 2)
STEEL = shader("steel", (.30, .295, .28), .36, 1, .5)
PAINT = shader("paint", (.62, .60, .52), .6, 0, .25, (.05, .05, .05))
RED = shader("red", (.42, .035, .02), .5, 0, .3, (.05, .05, .05))
HOLE = shader("hole", (.006, .006, .006), .95, 0, 0)

PARTS = {}
CUR = None


def begin(name):
    global CUR
    CUR = PARTS.setdefault(name, [])


def put(bm, mat, bevel=0.0, seg=2, smooth_=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("p"); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    o = bpy.data.objects.new("p", me); sc.collection.objects.link(o); CUR.append(o)
    if bevel:
        b = o.modifiers.new("b", "BEVEL"); b.width = bevel; b.segments = seg; b.limit_method = "ANGLE"; b.angle_limit = math.radians(40)
    return o


def box(c, s, mat, bevel=.006, rot=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=s, verts=bm.verts)
    if rot: bmesh.ops.rotate(bm, matrix=Matrix.Rotation(rot[1], 3, rot[0]), verts=bm.verts)
    bmesh.ops.translate(bm, vec=c, verts=bm.verts); return put(bm, mat, bevel)


def lathe(prof, mat, at=(0, 0, 0), axis="Y", n=40, teeth=0.0, closed=False):
    """prof: (вдоль оси, радиус). teeth: насечка через одну грань."""
    bm = bmesh.new(); rings = []
    for y, r in prof:
        ring = []
        for k in range(n):
            a = 2 * math.pi * k / n; q = r - (teeth if k % 2 else 0); u, w = math.cos(a) * q, math.sin(a) * q
            p = {"Y": (u, y, w), "X": (y, u, w), "Z": (u, w, y)}[axis]; ring.append(bm.verts.new(Vector(p) + Vector(at)))
        rings.append(ring)
    pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
    for A, B in pairs:
        for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    if not closed:
        for r in (rings[0], rings[-1]): bm.faces.new(r)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return put(bm, mat)


def outline(w, h, r, n=6):
    pts = []
    for cx, cz, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n); pts.append((cx + math.cos(a) * r, cz + math.sin(a) * r))
    return pts


def extrude(pts, y0, y1, mat, at=(0, 0), inner=None, shear=0.0, bevel=.004):
    bm = bmesh.new(); X, Z = at
    def ring(P, y): return [bm.verts.new((x + X, y + z * shear, z + Z)) for x, z in P]
    A, B = ring(pts, y0), ring(pts, y1); n = len(pts)
    for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    if inner:
        C, D = ring(inner, y0), ring(inner, y1)
        for k in range(n):
            j = (k + 1) % n
            bm.faces.new((C[k], C[j], D[j], D[k])); bm.faces.new((A[k], A[j], C[j], C[k])); bm.faces.new((B[k], B[j], D[j], D[k]))
    else: bm.faces.new(A); bm.faces.new(B)
    return put(bm, mat, bevel)


def skin(rings, mat, caps=True):
    bm = bmesh.new(); rows = [[bm.verts.new(p) for p in r] for r in rings]; n = len(rows[0])
    for A, B in zip(rows, rows[1:]):
        for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    if caps: bm.faces.new(rows[0]); bm.faces.new(rows[-1])
    return put(bm, mat)


def curve(pts, k=5):
    """Плавная линия через точки."""
    P = [Vector(p) for p in pts]; out = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for j in range(k):
            t = j / k; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [P[-1]]


def rod(pts, r, mat, n=10):
    P = [Vector(p) for p in pts]; rings = []; side = None
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        side = t.orthogonal().normalized() if side is None else (side - t * side.dot(t)).normalized(); up = t.cross(side)
        rings.append([p + side * math.cos(2 * math.pi * k / n) * r + up * math.sin(2 * math.pi * k / n) * r for k in range(n)])
    return skin(rings, mat)


def cut(o, tools):
    for t in tools:
        t.hide_render = True; CUR.remove(t)
        b = o.modifiers.new("c", "BOOLEAN"); b.operation = "DIFFERENCE"; b.object = t; b.solver = "EXACT"
    # вырезы раньше фаски
    bpy.context.view_layer.objects.active = o
    for i in range(len(tools)): bpy.ops.object.modifier_move_to_index(modifier=o.modifiers[-1].name, index=0)


def bake_all(prefix, size, skip=(), spread=4, margin=.0015, rotate=True):
    """Склеивает детали, разворачивает на один атлас и запекает. Возвращает (детали, материал)."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    joined, order = [], list(PARTS)
    for i, name in enumerate(order):
        objs = []
        for o in PARTS[name]:
            me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.transform(o.matrix_world); q = bpy.data.objects.new(name, me); sc.collection.objects.link(q); objs.append(q)
        bpy.ops.object.select_all(action="DESELECT")
        for q in objs: q.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1: bpy.ops.object.join()
        j = bpy.context.view_layer.objects.active; j.name = name; bpy.ops.object.shade_smooth_by_angle(angle=math.radians(34)); joined.append(j)
    for objs in PARTS.values():
        for o in objs: bpy.data.objects.remove(o)
    for o in [o for o in sc.objects if o not in joined]: bpy.data.objects.remove(o)
    for i, o in enumerate(joined): o.location = (i * spread, 0, 0)
    baked = [o for o in joined if o.name not in skip]
    bpy.ops.object.select_all(action="DESELECT")
    for o in baked: o.select_set(True)
    bpy.context.view_layer.objects.active = baked[0]
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=margin, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=margin, rotate=rotate)
    bpy.ops.object.mode_set(mode="OBJECT")

    sc.render.engine = "CYCLES"; gpu(); sc.render.bake.margin = 6; sc.render.bake.use_clear = True
    IMG = {}
    for kind in ("color", "rough", "metal", "normal"):
        img = bpy.data.images.new(prefix + kind, size, size, alpha=False); img.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"; IMG[kind] = img
        for m in bpy.data.materials:
            s = SOCK.get(m.name)
            if not s: continue
            nt = m.node_tree; s["target"].image = img; nt.nodes.active = s["target"]
            if kind == "normal": nt.links.new(s["bsdf"], s["out"].inputs[0])
            else: nt.links.new(s[kind], s["emit"].inputs[0]); nt.links.new(s["emit"].outputs[0], s["out"].inputs[0])
        sc.cycles.samples = 24 if kind != "normal" else 16
        bpy.ops.object.bake(type="NORMAL" if kind == "normal" else "EMIT")
        img.filepath_raw = os.path.join(TEX, prefix + kind + ".png"); img.file_format = "PNG"; img.save(); print("BAKED", kind)
    final = material(prefix + "mat", IMG["color"], IMG["normal"], IMG["rough"], IMG["metal"])
    for o in joined: o.location = (0, 0, 0)
    return joined, final


def centers(name, joined):
    """Центры и размеры в осях Roblox (вперёд -Z, вверх +Y) для сборки в Studio."""
    with open(os.path.join(OUT, name + "_centers.txt"), "w") as f:
        for o in joined:
            P = [v.co for v in o.data.vertices]; lo = [min(p[i] for p in P) for i in range(3)]; hi = [max(p[i] for p in P) for i in range(3)]; c = [(a + b) / 2 for a, b in zip(lo, hi)]
            f.write("%s={Vector3.new(%.4f,%.4f,%.4f),Vector3.new(%.4f,%.4f,%.4f)},\n" % (o.name, c[0], c[2], -c[1], hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]))
