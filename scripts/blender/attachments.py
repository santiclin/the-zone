"""Обвесы от первого лица: два глушителя, насадка на двустволку, коллиматор, барабан.
Начало координат каждой модели: точка крепления (Models.specs: muzzle, rail, mag). +Y вперёд, +Z вверх, единица = 1 stud.
Все модели лежат на одном атласе 2048: цвет, нормаль, шероховатость, металличность.

Запуск: blender -b --factory-startup --python scripts/blender/attachments.py  ->  art/out/attachments.glb, attachments_centers.txt"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from gunlib import *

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
joined, final = bake_all("att_", int(os.environ.get("ATT_SIZE", 2048)), ("SightLens",))
glass = bpy.data.materials.new("Glass"); glass.use_nodes = True
for o in joined:
    o.data.materials.clear(); o.data.materials.append(glass if o.name == "SightLens" else final); o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons)); o.location = (0, 0, 0)
centers("attachments", joined)
export("attachments", joined)
g = next(n for n in glass.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); g.inputs["Alpha"].default_value = .25; g.inputs["Roughness"].default_value = .05
for i, o in enumerate(o for o in joined if o.name != "SightLens"): o.location = ((i % 3) * .55, 0, -(i // 3) * .75); o.rotation_euler = (0, 0, 0)
L_ = bpy.data.objects["SightLens"]; L_.location = bpy.data.objects["Sight"].location
preview("attachments", joined, (1500, 1100), yaw=215, pitch=22, dist=3.0)
preview("attachments_back", joined, (1500, 1100), yaw=35, pitch=18, dist=3.0)
