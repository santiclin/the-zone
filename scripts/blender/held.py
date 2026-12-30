"""Вещи, которые игрок держит в руке, когда ест, пьёт и лечится: хлеб, бутылки, банка, шприц, аптечка.
Сетка на материал: <Вещь>__<Деталь>. Единица = 1 stud (около 25 см), ось вещи вверх, начало координат в середине.
Армейская аптечка, бинт, таблетки и консервы берутся из готовых моделей: scripts/studio/held_items.luau.
blender -b --factory-startup --python scripts/blender/held.py  ->  art/out/held.glb, held_centers.txt, preview_held.jpg"""
import sys, os, random, math
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector, noise as mnoise
reset()
objs, LOOK = [], {}


def look(name, color, rough=.6, metal=0.0, trans=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    b.inputs["Transmission Weight"].default_value = trans
    return m


def add(o, name, m, angle=.7):
    o.name = name; o.data.name = name; o.data.materials.clear(); o.data.materials.append(m)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=1e-5)
    bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_smooth_by_angle(angle=angle); objs.append(o); return o


def lathe(name, prof, m, n=28):
    """prof: (радиус, высота)."""
    V = [(max(r, .0004) * math.cos(k * 2 * math.pi / n), max(r, .0004) * math.sin(k * 2 * math.pi / n), z) for r, z in prof for k in range(n)]
    F = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(prof) - 1) for k in range(n)]
    me = bpy.data.meshes.new(name); me.from_pydata(V, [], F); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    return add(o, name, m)


def loaf(name, m, c, s, seed, cut=None):
    """Кусок хлеба: скруглённый брус с неровной коркой, cut (+1/-1): с этой стороны по X рваный мякиш."""
    bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; bpy.ops.object.modifier_add(type="SUBSURF")
    k = o.modifiers[-1]; k.subdivision_type = "SIMPLE"; k.levels = 4; bpy.ops.object.modifier_apply(modifier=k.name)
    for v in o.data.vertices:
        p = v.co * 2; e = 5.0; L = (abs(p.x) ** e + abs(p.y) ** e + abs(p.z) ** e) ** (1 / e); q = p / L                     # брус со скруглёнными рёбрами
        torn = cut is not None and q.x * cut > .82
        a = .10 if torn else .035
        q = q * (1 + mnoise.noise(q * (5 if torn else 1.7) + Vector((seed, 0, 0))) * a)
        if q.z > .3: q.z += .10 * (1 - q.y * q.y)                                                                             # горбушка сверху
        v.co = Vector((c[0] + q.x * s[0] / 2, c[1] + q.y * s[1] / 2, c[2] + q.z * s[2] / 2))
    return add(o, name, m, 1.2)


CRUST, CRUMB = look("crust", (.20, .085, .032)), look("crumb", (.62, .44, .27), .95)
# буханка в левой руке и отломанный кусок в правой; мякиш стоит на разломе чуть глубже корки
loaf("Loaf__Crust", CRUST, (-.02, 0, 0), (.44, .30, .34), 1.0); loaf("Loaf__Crumb", CRUMB, (.145, 0, .005), (.13, .262, .30), 4.0, 1)
loaf("Crust__Crust", CRUST, (.03, 0, 0), (.20, .27, .31), 7.0); loaf("Crust__Crumb", CRUMB, (-.045, 0, .004), (.10, .235, .27), 9.0, -1)

# бутылка воды: рёбра, плечи, крышка, этикетка
p = [(0, -.42), (.115, -.42), (.13, -.40)]
for i in range(4): p += [(.13, -.37 + i * .055), (.120, -.35 + i * .055), (.13, -.325 + i * .055)]
lathe("Water__Shell", p + [(.13, .13), (.122, .20), (.09, .27), (.055, .325), (.046, .345), (.046, .385), (0, .385)], look("pet", (.62, .78, .82), .12, 0, .7))
lathe("Water__Drink", [(0, -.405), (.112, -.405), (.115, .10), (0, .10)], look("water", (.30, .48, .55), .1, 0, .5))
lathe("Water__Label", [(.1335, -.10), (.1345, -.095), (.1345, .085), (.1335, .09)], look("blue", (.10, .24, .40), .8))
lathe("Water__Cap", [(.052, .375), (.057, .38), (.057, .425), (.05, .432), (0, .432)], look("cap", (.05, .16, .30), .5), 20)

# самогон: зелёное стекло, бумажная этикетка, пробка
lathe("Spirit__Shell", [(0, -.50), (.125, -.50), (.14, -.48), (.14, .10), (.128, .18), (.07, .275), (.05, .32), (.047, .44), (.056, .445), (.056, .47), (0, .47)], look("glass", (.12, .26, .11), .12, 0, .45))
lathe("Spirit__Label", [(.1435, -.34), (.1445, -.335), (.1445, -.025), (.1435, -.02)], look("paper", (.62, .56, .43), .95))
lathe("Spirit__Cap", [(.041, .45), (.043, .53), (.037, .54), (0, .54)], look("cork", (.45, .28, .15), .9), 18)

# банка энергетика: тёмный бок, светлые донце и крышка, жёлтые кольца, ключ
lathe("Energy__Shell", [(.088, -.262), (.105, -.232), (.1065, .222), (.090, .258)], look("navy", (.035, .06, .12), .3, .6), 32)
lathe("Energy__Lid", [(0, -.255), (.070, -.258), (.084, -.272), (.089, -.258), (.089, .256), (.094, .264), (.089, .272), (.079, .256), (0, .256)], look("alu", (.62, .62, .60), .3, .9), 32)
lathe("Energy__Band", [(.1072, -.21), (.1078, -.205), (.1078, -.185), (.1072, -.18), (.100, -.18), (.100, .16), (.1072, .16), (.1078, .165), (.1078, .205), (.1072, .21)], look("yellow", (.72, .47, .05), .45), 32)
lathe("Energy__Cap", [(0, .258), (.030, .258), (.030, .268), (0, .268)], look("tab", (.5, .5, .48), .3, .9), 16)

# шприц-тюбик: корпус, носик, игла вниз, поршень
lathe("Syringe__Body", [(0, -.10), (.030, -.10), (.034, -.09), (.034, .09), (.046, .095), (.046, .110), (0, .110)], look("plastic", (.70, .66, .52), .5), 18)
lathe("Syringe__Mark", [(.0355, -.03), (.0360, -.025), (.0360, .035), (.0355, .04)], look("red", (.42, .05, .04), .6), 18)
lathe("Syringe__Needle", [(0, -.235), (.0045, -.225), (.0050, -.13), (.014, -.125), (.018, -.10), (0, -.10)], look("needle", (.62, .62, .62), .25, .9), 10)
lathe("Syringe__Rod", [(.012, .10), (.012, .175), (.034, .178), (.034, .192), (0, .192)], look("rod", (.55, .52, .42), .6), 14)

def slab(name, m, c, s, bevel=.0, seg=3):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0)); o = bpy.context.object
    for v in o.data.vertices: v.co = Vector((c[0] + v.co.x * s[0], c[1] + v.co.y * s[1], c[2] + v.co.z * s[2]))
    if bevel:
        k = o.modifiers.new("b", "BEVEL"); k.width = bevel; k.segments = seg; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="b")
    return add(o, name, m)


# гражданская аптечка, как на значке: оранжевая коробка, чёрный шов, белое поле с зелёным крестом (лицом на -Y)
slab("Medkit__Box", look("orange", (.62, .20, .05), .55), (0, 0, 0), (.60, .20, .42), .035)
slab("Medkit__Seam", look("black", (.03, .03, .03)), (0, 0, .06), (.606, .206, .016), .006, 1)
slab("Medkit__Pad", look("white", (.72, .70, .62)), (0, -.101, -.055), (.21, .006, .20), .002, 1)
slab("Medkit__CrossH", look("green", (.05, .25, .10)), (0, -.105, -.055), (.16, .005, .045)); slab("Medkit__CrossV", look("green2", (.05, .25, .10)), (0, -.1055, -.055), (.045, .005, .16))

os.makedirs(os.path.join(ROOT, "art", "out"), exist_ok=True)
total = 0
with open(os.path.join(ROOT, "art", "out", "held_centers.txt"), "w") as f:
    for o in objs:
        lo = [min(v.co[i] for v in o.data.vertices) for i in range(3)]; hi = [max(v.co[i] for v in o.data.vertices) for i in range(3)]
        c = [(a + b) / 2 for a, b in zip(lo, hi)]; total += tris(o)
        f.write('["%s"] = Vector3.new(%.4f, %.4f, %.4f),\n' % (o.name, c[0], c[2], -c[1]))                                      # оси Roblox: Y вверх
print("TRIS", total)
export("held", objs)
where = {"Loaf": 0, "Crust": .55, "Water": 1.0, "Spirit": 1.45, "Energy": 1.9, "Syringe": 2.25, "Medkit": 2.7}
for o in objs: o.location.x = where[o.name.split("__")[0]]
bpy.context.view_layer.update()
preview("held", objs, (1100, 600), yaw=18, pitch=14, dist=5.4)
