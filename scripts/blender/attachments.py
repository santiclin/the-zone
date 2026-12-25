"""Обвесы от первого лица: два глушителя, насадка на двустволку, коллиматор, барабан.
Начало координат каждой модели: точка крепления (Models.specs: muzzle, rail, mag). +Y вперёд, +Z вверх, единица = 1 stud.
Все модели лежат на одном атласе 2048: цвет, нормаль, шероховатость, металличность.

Запуск: blender -b --factory-startup --python scripts/blender/attachments.py  ->  art/out/attachments.glb, attachments_centers.txt"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
import bmesh
from mathutils import Vector, Matrix
reset()
sc = bpy.context.scene
SIZE = int(os.environ.get("ATT_SIZE", 2048))


# ---------------------------------------------------------------- материалы: воронение с потёртыми кромками
def shader(name, base, rough, metal, wear=1.0, bare=(.46, .45, .43), grain=1.0, glow=0.0):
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
    worn = math_("MULTIPLY", math_("ADD", math_("MULTIPLY", edge, patch), math_("MULTIPLY", scratch, .35)), wear)
    dirt = math_("MULTIPLY", math_("SUBTRACT", 1.0, ao(False, .05)), 1.3)
    tone = math_("ADD", math_("MULTIPLY", noise_(9), .7), .65, False)
    col = node("ShaderNodeVectorMath", operation="SCALE"); col.inputs[0].default_value = base; L.new(tone, col.inputs["Scale"])
    c = lerp(worn, col.outputs[0], bare)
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


def cut(o, tools):
    for t in tools:
        t.hide_render = True; CUR.remove(t)
        b = o.modifiers.new("c", "BOOLEAN"); b.operation = "DIFFERENCE"; b.object = t; b.solver = "EXACT"
    # вырезы раньше фаски
    bpy.context.view_layer.objects.active = o
    for i in range(len(tools)): bpy.ops.object.modifier_move_to_index(modifier=o.modifiers[-1].name, index=0)


# ---------------------------------------------------------------- глушитель автомата
begin("DamperRifle")
lathe([(-.075, .05), (-.075, .064), (-.068, .068), (.02, .068), (.028, .064), (.028, .05)], GREY, n=48, teeth=.0035)
lathe([(.02, .05), (.03, .060), (.05, .060), (.085, .086), (.10, .088), (.355, .088), (.36, .084), (.372, .084), (.377, .088), (.585, .088), (.60, .085)], BLACK, n=48)
for y in (.60, .632, .664): lathe([(y - .003, .076), (y + .004, .085), (y + .020, .085), (y + .027, .076)], BLACK, n=48)
body = lathe([(.68, .076), (.692, .087), (.735, .087), (.75, .078), (.75, .034), (.742, .030), (.70, .028)], GREY, n=48)
for k in range(8):
    a = k * math.pi / 4; box((math.cos(a) * .0815, .716, math.sin(a) * .0815), (.014, .034, .014), HOLE, .002, ("Y", -a))
lathe([(.69, .0285), (.70, .0285)], HOLE, n=24)
box((0, .20, .0878), (.05, .006, .003), PAINT, 0); box((0, .222, .0878), (.03, .006, .003), PAINT, 0)
for k in range(3):
    a = math.radians(90 + 120 * k); box((math.cos(a) * .087, .37, math.sin(a) * .087), (.012, .05, .03), GREY, .003, ("Y", -a))

# ---------------------------------------------------------------- глушитель пистолета и ПП: шестигранный кожух
begin("DamperShort")
lathe([(-.05, .036), (-.05, .050), (-.044, .054), (.02, .054), (.026, .05), (.026, .036)], STEEL, n=44, teeth=.003)
R6 = .079
hexa = [(math.cos(math.radians(a)) * q, math.sin(math.radians(a)) * q) for a0 in range(0, 360, 60) for a, q in ((a0 - 24, R6), (a0 - 12, R6 * .985), (a0 + 12, R6 * .985), (a0 + 24, R6))]
lathe([(.018, .04), (.03, .052), (.058, .074), (.07, .074)], BLACK, n=40)
tube_ = extrude(hexa, .062, .50, BLACK, bevel=.004)
tools = []
for k in range(6):
    a = math.radians(60 * k + 30)
    for y in (.13, .2, .27, .34, .41): tools.append(box((math.cos(a) * .086, y, math.sin(a) * .086), (.026, .03, .05), BLACK, 0, ("Y", -a)))
cut(tube_, tools)
lathe([(.49, .05), (.495, .07), (.535, .070), (.55, .062), (.55, .028), (.543, .025), (.51, .024)], GREY, n=40)
lathe([(.50, .0245), (.51, .0245)], HOLE, n=24)
for k in range(6):
    a = math.radians(60 * k); box((math.cos(a) * .068, .525, math.sin(a) * .068), (.012, .02, .012), HOLE, .002, ("Y", -a))

# ---------------------------------------------------------------- насадка на двустволку
begin("Choke")
for x in (-.078, .078):
    lathe([(-.09, .066), (-.09, .074), (-.085, .0775), (-.02, .0775), (-.012, .074), (.0, .074), (.008, .0775), (.20, .0775), (.215, .073), (.215, .055), (.10, .052), (-.09, .066)], BLACK, (x, 0, 0), n=40)
    lathe([(-.075, .0785), (-.03, .0785)], GREY, (x, 0, 0), n=44, teeth=.004)
    lathe([(.09, .0522), (.10, .0522)], HOLE, (x, 0, 0), n=24)
    for y in (.045, .085, .125, .165):
        for a in (35, 145, 215, 325):
            r = math.radians(a); box((x + math.cos(r) * .0745, y, math.sin(r) * .0745), (.012, .022, .04), HOLE, .002, ("Y", -r))
box((0, -.052, 0), (.06, .05, .10), GREY, .006)
lathe([(-.052, .010), (.052, .010)], STEEL, (0, -.052, 0), "Z", 16)
box((0, .10, 0), (.03, .19, .07), BLACK, .004)

# ---------------------------------------------------------------- коллиматор: открытый, с высоким окном
begin("Sight")
box((0, 0, .008), (.10, .50, .034), BLACK, .003)
for i in range(9): box((0, -.224 + i * .056, .032), (.135, .031, .020), BLACK, .003)
box((0, .0, .058), (.165, .30, .040), GREY, .008)
for x in (-.081, .081): box((x, 0, .034), (.018, .28, .046), GREY, .005)
for y in (-.085, .085):
    lathe([(-.142, .020), (-.140, .027), (-.112, .027), (-.108, .02), (-.088, .02)], BLACK, (0, y, .034), "X", 32, .0025)
    box((-.1425, y, .034), (.004, .036, .006), HOLE, 0)
# корпус: нижняя часть с электроникой
def hull(sections, mat, bevel):
    bm = bmesh.new(); rings = [[bm.verts.new((x, y, z)) for x, z in ((-w / 2, z0), (w / 2, z0), (w / 2 * k, z1), (-w / 2 * k, z1))] for y, w, z0, z1, k in sections]
    for A, B in zip(rings, rings[1:]):
        for i in range(4): bm.faces.new((A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1]); return put(bm, mat, bevel, 3)
hull([(-.27, .150, .078, .112, .9), (-.24, .178, .074, .128, .92), (-.10, .188, .072, .128, .94), (.05, .196, .072, .108, 1), (.20, .196, .072, .108, 1), (.235, .16, .076, .100, 1)], BLACK, .007)
# рамка окна
C = .20
outer, inner = outline(.232, .206, .040), outline(.196, .170, .026)
extrude(outer, .085, .195, BLACK, (0, C), inner, -.22, .004)
extrude(outline(.244, .218, .044), .100, .125, GREY, (0, C), outer, -.22, .003)
extrude(outline(.2, .174, .028), .132, .140, HOLE, (0, C), outline(.186, .160, .022), -.22, 0)
for s in (-1, 1):  # щёки от рамки к корпусу
    bm = bmesh.new(); P = [(.12, .262), (-.02, .150), (-.13, .112), (-.13, .085), (.14, .085)]
    A, B = ([bm.verts.new((s * x, y, z)) for y, z in P] for x in (.099, .114))
    for i in range(5): bm.faces.new((A[i], A[(i + 1) % 5], B[(i + 1) % 5], B[i]))
    bm.faces.new(A); bm.faces.new(B); w = put(bm, BLACK, .004)
    lathe([(s * .112, .009), (s * .118, .009)], STEEL, (0, .05, .150), "X", 18)
# излучатель, батарея, барабанчики поправок, кнопки
box((0, -.13, .133), (.07, .085, .022), BLACK, .005); box((0, -.0875, .134), (.035, .004, .012), RED, .001)
lathe([(.075, .034), (.118, .034), (.124, .030)], GREY, (0, -.165, .098), "X", 36, .002); box((.1245, -.165, .098), (.003, .042, .007), HOLE, 0)
lathe([(.090, .021), (.112, .021), (.116, .018)], GREY, (0, -.02, .096), "X", 28, .002); box((.1165, -.02, .096), (.003, .026, .005), HOLE, 0)
lathe([(-.090, .021), (-.112, .021), (-.116, .018)], GREY, (0, -.06, .096), "X", 28, .002); box((-.1165, -.06, .096), (.003, .026, .005), HOLE, 0)
for x in (-.035, .035): lathe([(-.268, .016), (-.279, .016), (-.282, .012)], RUB, (x, 0, .097), "Y", 20)
box((-.0945, -.17, .102), (.003, .05, .004), PAINT, 0); box((-.0945, -.17, .094), (.003, .032, .004), PAINT, 0)
begin("SightLens")
lens = extrude(outline(.192, .166, .024), .133, .139, HOLE, (0, C), None, -.22, 0)

# ---------------------------------------------------------------- барабан. Начало: spec.mag, верх горловины
begin("Drum")
RD, ZC = .262, -.30
hull2 = bmesh.new()
rings = [[hull2.verts.new((x, y, z)) for x, y in ((-w, y0), (w, y0), (w, y1), (-w, y1))] for z, w, y0, y1 in ((.17, .058, -.115, .115), (.0, .060, -.118, .118), (-.14, .075, -.128, .122))]
for A, B in zip(rings, rings[1:]):
    for i in range(4): hull2.faces.new((A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i]))
hull2.faces.new(rings[0]); hull2.faces.new(rings[-1]); put(hull2, BLACK, .012, 3)
for x in (-1, 1):
    for y in (-.05, .04): box((x * .064, y, -.01), (.012, .022, .24), BLACK, .005)
at = (0, 0, ZC)
lathe([(-.135, .02), (-.135, RD - .03), (-.125, RD - .008), (-.10, RD), (.10, RD), (.125, RD - .008), (.135, RD - .03), (.135, .02)], BLACK, at, n=64)
lathe([(-.012, RD - .004), (-.010, RD + .009), (.010, RD + .009), (.012, RD - .004)], GREY, at, n=64)
for s in (-1, 1):
    lathe([(s * .132, .205), (s * .141, .200), (s * .141, .186), (s * .132, .181)], BLACK, at, n=56)
    lathe([(s * .132, .075), (s * .147, .070), (s * .147, .02)], GREY, at, n=40)
    for k in range(8):
        a = k * math.pi / 4 + .39; box((math.cos(a) * .13, s * .136, ZC + math.sin(a) * .13), (.095, .012, .018), BLACK, .004, ("Y", -a))
    for k in range(6):
        a = k * math.pi / 3; lathe([(s * .130, .010), (s * .1385, .009)], STEEL, (math.cos(a) * .222, 0, ZC + math.sin(a) * .222), n=12)
lathe([(-.145, .03), (-.166, .028)], STEEL, at, n=24)                                       # заводной ключ сзади
box((0, -.164, ZC), (.13, .012, .030), STEEL, .005, ("Y", .5))
box((0, -.13, -.055), (.05, .03, .05), GREY, .006)

# ---------------------------------------------------------------- сборка, развёртка, запекание
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
joined, order = [], list(PARTS)
for i, name in enumerate(order):
    objs = []
    for o in PARTS[name]:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); q = bpy.data.objects.new(name, me); sc.collection.objects.link(q); objs.append(q)
    bpy.ops.object.select_all(action="DESELECT")
    for q in objs: q.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    j = bpy.context.view_layer.objects.active; j.name = name; bpy.ops.object.shade_smooth_by_angle(angle=math.radians(34)); joined.append(j)
for objs in PARTS.values():
    for o in objs: bpy.data.objects.remove(o)
for o in [o for o in sc.objects if o not in joined]: bpy.data.objects.remove(o)
for i, o in enumerate(joined): o.location = (i * 4, 0, 0)
baked = [o for o in joined if o.name != "SightLens"]
bpy.ops.object.select_all(action="DESELECT")
for o in baked: o.select_set(True)
bpy.context.view_layer.objects.active = baked[0]
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.0015, scale_to_bounds=False)
bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.0015, rotate=True)
bpy.ops.object.mode_set(mode="OBJECT")

sc.render.engine = "CYCLES"; gpu(); sc.render.bake.margin = 6; sc.render.bake.use_clear = True
IMG = {}
for kind in ("color", "rough", "metal", "normal"):
    img = bpy.data.images.new("att_" + kind, SIZE, SIZE, alpha=False); img.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"; IMG[kind] = img
    for m in bpy.data.materials:
        s = SOCK.get(m.name)
        if not s: continue
        nt = m.node_tree; s["target"].image = img; nt.nodes.active = s["target"]
        if kind == "normal": nt.links.new(s["bsdf"], s["out"].inputs[0])
        else: nt.links.new(s[kind], s["emit"].inputs[0]); nt.links.new(s["emit"].outputs[0], s["out"].inputs[0])
    sc.cycles.samples = 24 if kind != "normal" else 16
    bpy.ops.object.bake(type="NORMAL" if kind == "normal" else "EMIT")
    img.filepath_raw = os.path.join(TEX, "att_" + kind + ".png"); img.file_format = "PNG"; img.save(); print("BAKED", kind)
final = material("Attachment", IMG["color"], IMG["normal"], IMG["rough"], IMG["metal"])
glass = bpy.data.materials.new("Glass"); glass.use_nodes = True
for o in joined:
    o.data.materials.clear(); o.data.materials.append(glass if o.name == "SightLens" else final); o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons)); o.location = (0, 0, 0)
with open(os.path.join(OUT, "attachments_centers.txt"), "w") as f:
    for o in joined:
        P = [v.co for v in o.data.vertices]; lo = [min(p[i] for p in P) for i in range(3)]; hi = [max(p[i] for p in P) for i in range(3)]; c = [(a + b) / 2 for a, b in zip(lo, hi)]
        f.write("%s={Vector3.new(%.4f,%.4f,%.4f),Vector3.new(%.4f,%.4f,%.4f)},\n" % (o.name, c[0], c[2], -c[1], hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]))
export("attachments", joined)
g = next(n for n in glass.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); g.inputs["Alpha"].default_value = .25; g.inputs["Roughness"].default_value = .05
for i, o in enumerate(o for o in joined if o.name != "SightLens"): o.location = ((i % 3) * .55, 0, -(i // 3) * .75); o.rotation_euler = (0, 0, 0)
L_ = bpy.data.objects["SightLens"]; L_.location = bpy.data.objects["Sight"].location
preview("attachments", joined, (1500, 1100), yaw=215, pitch=22, dist=3.0)
preview("attachments_back", joined, (1500, 1100), yaw=35, pitch=18, dist=3.0)
