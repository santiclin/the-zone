"""Иконки предметов, для которых в игре нет своей модели. Рендер 256x256 с прозрачным фоном.
blender -b --factory-startup --python scripts/blender/icons.py [-- имя ...]  ->  art/ui/items/*.png"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector, Matrix, noise as mnoise
import bmesh

DST = os.path.join(ROOT, "art", "ui", "items")
os.makedirs(DST, exist_ok=True)
reset()
sc = bpy.context.scene
RNG = random.Random(7)


# ---------------------------------------------------------------- материалы: карта с кубической проекцией + цвет + грязь
def mat(tex=None, tint=(1, 1, 1), rough=.6, metal=0.0, scale=1.0, dirt=.35, bump=.4, trans=0.0, emit=None):
    m = bpy.data.materials.new("m"); m.use_nodes = True; nt = m.node_tree; L = nt.links
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    co = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (scale,) * 3
    L.new(co.outputs["Object"], mp.inputs[0])
    def mul(a, c, f=1.0):
        n = nt.nodes.new("ShaderNodeMix"); n.data_type = "RGBA"; n.blend_type = "MULTIPLY"; n.inputs[0].default_value = f
        L.new(a, n.inputs[6])
        if isinstance(c, tuple): n.inputs[7].default_value = (*c, 1)
        else: L.new(c, n.inputs[7])
        return n.outputs[2]
    if tex:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = load(tex + "_c"); t.projection = "BOX"; t.projection_blend = .25
        L.new(mp.outputs[0], t.inputs[0]); col = mul(t.outputs[0], tuple(tint))
    else:
        r = nt.nodes.new("ShaderNodeRGB"); r.outputs[0].default_value = (*tint, 1); col = r.outputs[0]
    ns = nt.nodes.new("ShaderNodeTexNoise"); ns.inputs["Scale"].default_value = 3.2; ns.inputs["Detail"].default_value = 9
    L.new(co.outputs["Object"], ns.inputs[0])
    rp = nt.nodes.new("ShaderNodeValToRGB"); rp.color_ramp.elements[0].position = .38; rp.color_ramp.elements[1].position = .66
    rp.color_ramp.elements[0].color = (.30, .23, .16, 1); L.new(ns.outputs[0], rp.inputs[0])
    col = mul(col, rp.outputs[0], dirt); L.new(col, b.inputs["Base Color"])
    bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump; bp.inputs["Distance"].default_value = .02
    n2 = nt.nodes.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 26; n2.inputs["Detail"].default_value = 6
    L.new(co.outputs["Object"], n2.inputs[0]); L.new(n2.outputs[0], bp.inputs["Height"]); L.new(bp.outputs[0], b.inputs["Normal"])
    if trans: b.inputs["Transmission Weight"].default_value = trans; b.inputs["IOR"].default_value = 1.35
    if emit: b.inputs["Emission Color"].default_value = (*emit, 1); b.inputs["Emission Strength"].default_value = 1.6
    return m


BRASS = lambda: mat(None, (.62, .40, .13), .28, 1, dirt=.45, bump=.15)
COPPER = lambda: mat(None, (.55, .24, .12), .3, 1, dirt=.35, bump=.12)
STEEL = lambda: mat(None, (.20, .205, .21), .38, .9, dirt=.35, bump=.2)
WORN = lambda: mat("Metal", (.85, .85, .82), .42, .85, 1.2)
RUST = lambda: mat("CorrodedMetal", (1, 1, 1), .75, .4, 1.3, .2)
CARD = lambda: mat("Leather", (1.05, .92, .72), .92, 0, 1.2, .3)
OLIVE = lambda: mat(None, (.13, .15, .075), .6, 0, dirt=.5)
BLACK = lambda: mat(None, (.035, .036, .036), .5, .1, dirt=.2)
WORN_FLAT = lambda: mat(None, (.42, .42, .40), .4, .9, dirt=.5)
PAPER = lambda: mat(None, (.62, .56, .43), .95, 0, dirt=.5)


# ---------------------------------------------------------------- формы
def put(o, m, smooth_a=.7):
    o.data.materials.clear(); o.data.materials.append(m)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.shade_smooth_by_angle(angle=smooth_a)
    return o


def box(c, s, m, bevel=.03, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c, rotation=rot); o = bpy.context.object; o.scale = s
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        k = o.modifiers.new("b", "BEVEL"); k.width = bevel; k.segments = 3; bpy.ops.object.modifier_apply(modifier="b")
    return put(o, m)


def lathe(prof, m, loc=(0, 0, 0), rot=(0, 0, 0), n=48):
    """prof: (радиус, высота) вдоль Z."""
    me = Mesh(); R = [[Vector((r * math.cos(k * 2 * math.pi / n), r * math.sin(k * 2 * math.pi / n), z)) for k in range(n)] for r, z in prof]
    for A, B in zip(R, R[1:]):
        for k in range(n): me.face([A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]], [(0, 0)] * 4)
    o = me.build("l", m); o.location = loc; o.rotation_euler = rot
    bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
    return put(o, m)


def tube(pts, r, m, cyclic=False, res=6):
    c = bpy.data.curves.new("c", "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = res; c.use_fill_caps = True
    s = c.splines.new("NURBS"); s.points.add(len(pts) - 1); s.use_endpoint_u = True; s.order_u = 3; s.use_cyclic_u = cyclic
    for p, q in zip(s.points, pts): p.co = (*q, 1)
    o = bpy.data.objects.new("c", c); sc.collection.objects.link(o); c.materials.append(m)
    return o


def ball(c, s, m, amp=0.0, freq=2.0, seg=5):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=seg, radius=1, location=c); o = bpy.context.object
    for v in o.data.vertices:
        d = mnoise.fractal(v.co * freq + Vector(c) * 3, .8, 2, 4) * amp
        v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2])) * (1 + d)
    return put(o, m, 3)


def displace(o, amp, freq, sub=0):
    if sub:
        k = o.modifiers.new("s", "SUBSURF"); k.subdivision_type = "SIMPLE"; k.levels = sub; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="s")
    for v in o.data.vertices:
        p = o.matrix_world @ v.co
        v.co += Vector((mnoise.noise(p * freq), mnoise.noise(p * freq + Vector((9, 3, 1))), mnoise.noise(p * freq + Vector((2, 7, 5))))) * amp
    return o


def cartridge(loc, rot, L, r, neck, bullet, case, tip):
    """Гильза + пуля вдоль Z; neck = радиус дульца (или None у прямой гильзы)."""
    q = neck or r
    prof = [(0, 0), (r * 1.0, 0), (r * 1.02, .03), (r * .86, .05), (r * .86, .08), (r, .1)]
    prof += [(r * .97, L * .7), (q, L * .8), (q, L), (q * .8, L)] if neck else [(r * .98, L), (q * .8, L)]
    lathe(prof, case, loc, rot)
    b = [(q * .94, L * .95), (q * .94, L + bullet * .25), (q * .8, L + bullet * .55), (q * .45, L + bullet * .85), (q * .15, L + bullet), (0, L + bullet)]
    lathe(b, tip, loc, rot)


def text(s, loc, rot, size, m, ex=.002):
    c = bpy.data.curves.new("t", "FONT"); c.body = s; c.size = size; c.extrude = ex; c.align_x = "CENTER"; c.align_y = "CENTER"
    f = "C:/Windows/Fonts/bahnschrift.ttf"
    if os.path.exists(f): c.font = bpy.data.fonts.load(f, check_existing=True)
    o = bpy.data.objects.new("t", c); o.location = loc; o.rotation_euler = rot; sc.collection.objects.link(o); c.materials.append(m)
    return o


H = math.pi / 2


def ammo_box(label, caps, tint):
    c = mat("Leather", tint, .92, 0, 1.2, .3); dark = mat(None, (.05, .045, .035), .95)
    box((0, 0, .3), (1.25, .8, .6), c, .012); box((0, 0, .595), (1.17, .72, .02), dark, 0)
    box((0, .43, .77), (1.25, .02, .36), c, .005, (.28, 0, 0)); box((0, -.41, .60), (1.25, .02, .06), c, .005)
    text(label, (0, -.402, .33), (H, 0, 0), .25, mat(None, (.05, .045, .035), .9)); box((0, -.4005, .13), (1.0, .004, .03), mat(None, (.05, .045, .035), .9), 0)
    caps()


def ammo_9x18():
    def caps():
        b, t = BRASS(), COPPER()
        for i in range(8):
            for j in range(4):
                if (i, j) not in ((6, 0), (7, 0), (7, 1)): cartridge((-.5 + i * .143, -.26 + j * .172, .38), (0, 0, 0), .27, .066, None, .16, b, t)
    ammo_box("9×18", caps, (1.05, .92, .72)); b, t = BRASS(), COPPER()
    cartridge((.25, -.72, .07), (0, H, .5), .3, .07, None, .17, b, t); cartridge((-.35, -.68, .07), (0, H, 2.7), .3, .07, None, .17, b, t)


def ammo_545():
    def caps():
        b, t = mat(None, (.17, .20, .11), .35, .75, dirt=.3, bump=.1), COPPER()
        for i in range(9):
            for j in range(4): cartridge((-.52 + i * .13, -.27 + j * .175, .22), (0, 0, 0), .44, .057, .036, .3, b, t)
    ammo_box("5,45×39", caps, (.80, .86, .66)); b, t = mat(None, (.17, .20, .11), .35, .75, dirt=.3, bump=.1), COPPER()
    cartridge((.02, -.66, .06), (0, H, .25), .5, .06, .038, .3, b, t); cartridge((-.05, -.80, .06), (0, H, -.12), .5, .06, .038, .3, b, t)


def ammo_939():
    def caps():
        b, t = mat(None, (.17, .20, .11), .35, .75, dirt=.3, bump=.1), mat(None, (.05, .05, .055), .4, .6, dirt=.25, bump=.1)
        for i in range(7):
            for j in range(3): cartridge((-.48 + i * .16, -.22 + j * .21, .22), (0, 0, 0), .36, .066, .058, .4, b, t)
    ammo_box("9×39", caps, (.62, .64, .60)); b, t = mat(None, (.17, .20, .11), .35, .75, dirt=.3, bump=.1), mat(None, (.05, .05, .055), .4, .6, dirt=.25, bump=.1)
    cartridge((.02, -.66, .07), (0, H, .25), .42, .07, .061, .42, b, t); cartridge((-.05, -.82, .07), (0, H, -.12), .42, .07, .061, .42, b, t)


def ammo_12g():
    red, b = mat(None, (.42, .045, .03), .45, 0, dirt=.45, bump=.12), BRASS()
    def shell(loc, rot):
        lathe([(0, 0), (.19, 0), (.19, .03), (.165, .04), (.168, .3), (.16, .31)], b, loc, rot)
        lathe([(.16, .28), (.16, .93), (.14, .97), (.09, .955), (.03, .93), (0, .93)], red, loc, rot)
    for i in range(3): shell((-.42 + i * .42, .12, 0), (0, 0, 0))
    shell((-.75, -.42, .19), (0, H, .22)); shell((.12, -.62, .19), (0, H, -.3))


def ammo_762():
    b, t = BRASS(), COPPER(); s = WORN()
    for i in range(5): cartridge((-.44 + i * .22, 0, 0), (0, 0, 0), .95, .105, .062, .5, b, t)
    box((0, .09, .07), (1.12, .03, .12), s, .01); box((0, -.02, .012), (1.12, .24, .02), s, .005); box((0, -.13, .06), (1.12, .02, .06), s, .005)


def ammo_556():
    def caps():
        b, t = BRASS(), COPPER()
        for i in range(9):
            for j in range(4): cartridge((-.5 + i * .125, -.26 + j * .172, .26), (0, 0, 0), .34, .052, .034, .15, b, t)
    ammo_box("5,56×45", caps, (.70, .78, .52)); b, t = BRASS(), mat(None, (.08, .22, .07), .4, .5, dirt=.2, bump=.1)
    cartridge((.02, -.66, .06), (0, H, .25), .44, .056, .036, .17, b, t); cartridge((-.05, -.82, .06), (0, H, -.12), .44, .056, .036, .17, b, t)


def ammo_45():
    def caps():
        b, t = BRASS(), COPPER()
        for i in range(7):
            for j in range(3): cartridge((-.48 + i * .16, -.22 + j * .21, .34), (0, 0, 0), .30, .077, None, .17, b, t)
    ammo_box(".45", caps, (.95, .50, .36)); b, t = BRASS(), COPPER()
    cartridge((.25, -.72, .08), (0, H, .5), .33, .082, None, .18, b, t); cartridge((-.35, -.68, .08), (0, H, 2.7), .33, .082, None, .18, b, t)


def ammo_vog():
    ol, st, dk = OLIVE(), STEEL(), BLACK()
    def grenade(loc, rot):
        lathe([(0, 0), (.27, 0), (.30, .03), (.30, .36), (.335, .40), (.335, .44), (.30, .47)], st, loc, rot)
        lathe([(.335, .47), (.335, .55), (.31, .56), (.31, .60), (.335, .61), (.335, .68)], mat(None, (.52, .27, .10), .35, 1, dirt=.3, bump=.12), loc, rot)
        lathe([(.33, .68), (.33, 1.0), (.30, 1.10), (.23, 1.22), (.15, 1.30)], ol, loc, rot); lathe([(.15, 1.29), (.15, 1.36), (.10, 1.42), (0, 1.43)], dk, loc, rot)
    grenade((-.42, .1, 0), (0, 0, 0)); grenade((.42, .16, 0), (0, 0, .6)); grenade((-.62, -.62, .335), (0, H, -.12))


def ammo_og7():
    ol, st, dk = OLIVE(), STEEL(), BLACK(); rot = (0, H, .42); at = (-1.7, -.5, 0)
    lathe([(0, 0), (.12, 0), (.12, .10), (.10, .12), (.10, 1.05), (.16, 1.10), (.16, 1.42), (.20, 1.52), (.34, 1.78), (.36, 1.86), (.36, 2.22), (.34, 2.32), (.24, 2.82), (.13, 3.22), (.10, 3.30)], ol, at, rot)
    lathe([(.365, 1.88), (.372, 1.90), (.372, 2.18), (.365, 2.20)], dk, at, rot); lathe([(.105, 3.29), (.105, 3.36), (.075, 3.46), (.06, 3.52), (0, 3.54)], st, at, rot)
    d = Vector((math.cos(.42), math.sin(.42), 0)); q = Vector((-d.y, d.x, 0))
    for y in (.16, .30): lathe([(.104, y), (.125, y + .01), (.125, y + .05), (.104, y + .06)], st, at, rot)
    for k in range(4):
        a = k * H + .5; n = q * math.cos(a) + Vector((0, 0, 1)) * math.sin(a); c = Vector(at) + d * .62 + n * .20
        o = box((0, 0, 0), (.42, .012, .22), st, .004); o.matrix_world = Matrix.Translation(c) @ Matrix((d, n.cross(d), n)).transposed().to_4x4()


def ammo_gauss():
    dk, cu, st = BLACK(), mat(None, (.55, .24, .10), .3, 1, dirt=.25, bump=.1), WORN()
    box((0, 0, .52), (.92, .52, 1.0), dk, .06); box((0, 0, 1.06), (.80, .42, .12), dk, .03); box((0, 0, .05), (1.0, .60, .12), dk, .03)
    for x in (-.22, .22): box((x, 0, 1.14), (.18, .24, .06), cu, .015)
    box((0, -.262, .55), (.66, .02, .66), mat(None, (.62, .42, .08), .6, .1, dirt=.45), .01); box((0, -.276, .66), (.50, .01, .12), mat(None, (.05, .05, .05), .8), 0)
    text("Гаусс", (0, -.274, .40), (H, 0, 0), .17, mat(None, (.05, .045, .035), .9))
    for x in (-.40, .40): box((x, -.262, .55), (.05, .03, .84), st, .01)
    box((0, -.285, .665), (.44, .008, .07), mat(None, (.05, .35, .8), .4, 0, dirt=0, bump=0, emit=(.10, .55, 1)), 0)


def helmet_combat():
    g = mat("Metal", (.42, .50, .30), .55, .3, .9, .55); prof = []
    for i in range(15):
        a = i / 14 * H; prof.append((1.0 * math.sin(a), .98 * math.cos(a)))
    o = lathe(prof + [(1.03, -.14), (1.12, -.24), (1.13, -.27), (1.10, -.26), (.98, -.13), (.95, 0), (.7, .62), (0, .9)], g)
    o.scale = (.86, 1.02, .92)
    for v in o.data.vertices:
        if v.co.z < .02 and abs(v.co.x) > .55: v.co.z -= .13 * (abs(v.co.x) - .55)
    le = mat("Leather", (.8, .55, .36), .8, 0, 1.5)
    tube([(-.86, -.1, -.3), (-.84, -.32, -.75), (-.4, -.55, -1.02), (.0, -.6, -1.08), (.4, -.55, -1.02), (.84, -.32, -.75), (.86, -.1, -.3)], .035, le)
    for x in (-.88, .88): lathe([(0, 0), (.05, 0), (.04, .03), (0, .04)], STEEL(), (x, -.12, -.06), (0, H if x > 0 else -H, 0), 16)
    box((.2, -.6, -1.06), (.18, .05, .13), WORN(), .01)


def helmet_psi():
    """Самодельный шлем: стальная каска, медная сетка, катушки на ушах и на гребне, усилитель на лбу."""
    shell = mat(None, (.115, .125, .10), .5, .35, dirt=.75, bump=.5); cu = mat(None, (.62, .27, .12), .27, 1, dirt=.3, bump=.1)
    st, bk = STEEL(), BLACK(); rb = mat(None, (.05, .045, .04), .8, 0, dirt=.3); red = mat(None, (.42, .03, .02), .45, 0, dirt=.2, bump=.05)
    prof = [(math.sin(i / 14 * H), .98 * math.cos(i / 14 * H)) for i in range(15)]
    o = lathe(prof + [(1.01, -.2), (1.03, -.3), (1.0, -.31), (.95, -.2), (.95, 0), (.7, .62), (0, .9)], shell)
    S = Vector((.86, 1.02, .92)); o.scale = S
    def on(yaw, up, k=1.0):  # точка на куполе: yaw от лба по часовой, up от края к макушке
        return Vector((math.sin(yaw) * math.cos(up) * S.x, -math.cos(yaw) * math.cos(up) * S.y, math.sin(up) * .98 * S.z)) * k
    # сетка: меридианы и пояса медной проволоки, чуть неровные
    R = random.Random(4)
    for i in range(18):
        a = i / 18 * 2 * math.pi
        tube([on(a + R.uniform(-.02, .02), u / 7 * 1.5 - .04, 1.028) for u in range(8)], .0135, cu, res=2)
    for j in range(7):
        u = .02 + j * .2
        tube([on(k / 20 * 2 * math.pi, u + R.uniform(-.012, .012), 1.034) for k in range(20)], .0135, cu, True, 2)
    # обруч с заклёпками
    for z, r in ((-.13, .045), (-.24, .03)): tube([(math.sin(k / 24 * 2 * math.pi) * .885, -math.cos(k / 24 * 2 * math.pi) * 1.05, z) for k in range(24)], r, rb, True, 3)
    for k in range(20):
        a = k / 20 * 2 * math.pi; ball((math.sin(a) * .925, -math.cos(a) * 1.095, -.13), (.026,) * 3, st, seg=2)
    # катушки на ушах
    for sx in (-1, 1):
        c = Vector((sx * .93, .02, -.2)); q = (0, sx * H, 0)
        lathe([(0, -.08), (.44, -.08), (.45, 0), (.42, .05), (0, .05)], bk, c, q, 40)
        for n in range(6):
            bpy.ops.mesh.primitive_torus_add(location=c + Vector((sx * (.075 + n % 2 * .012), 0, 0)), rotation=q, major_radius=.15 + n * .045, minor_radius=.026, major_segments=48, minor_segments=8); put(bpy.context.object, cu, 3)
        lathe([(0, 0), (.115, 0), (.10, .12), (.05, .13), (.05, .17), (0, .17)], st, c, q, 6)
        for t in (.8, 2.4, 3.9, 5.5): box(c + Vector((sx * .07, math.cos(t) * .27, math.sin(t) * .27)), (.09, .05, .3), rb, .01, (-t + H, 0, 0))
    # гребень: кольца с обмоткой
    for n, u in enumerate((.95, 1.28, 1.62, 1.96)):
        p = Vector((0, -math.cos(u) * S.y, math.sin(u) * .98 * S.z)); d = p.normalized()
        rot = d.to_track_quat("Z", "Y").to_euler()
        lathe([(0, -.05), (.15, -.05), (.15, .03), (.10, .03), (.10, .23), (.15, .23), (.15, .27), (0, .27)], bk, p, rot, 28)
        for k in range(6):
            bpy.ops.mesh.primitive_torus_add(location=p + d * (.05 + k * .032), rotation=rot, major_radius=.115, minor_radius=.02, major_segments=32, minor_segments=8); put(bpy.context.object, cu, 3)
        lathe([(0, .27), (.05, .27), (.04, .31), (0, .31)], st, p, rot, 6)
    # усилитель на лбу: лампа под решёткой, тумблер, огонёк
    M = Matrix.Translation((0, -1.07, .02)) @ Matrix.Rotation(-.16, 4, "X")
    for o in (box((0, 0, 0), (.62, .2, .3), mat(None, (.17, .175, .16), .45, .6, dirt=.7), .03), box((-.12, -.105, .0), (.27, .03, .17), bk, .01)): o.matrix_world = M @ Matrix.Translation(o.location)
    for i in range(4): o = box((-.22 + i * .067, -.125, 0), (.016, .02, .17), st, 0); o.matrix_world = M @ Matrix.Translation(o.location)
    o = ball((.12, -.11, .055), (.035,) * 3, mat(None, (.2, .9, .35), .3, 0, dirt=0, bump=0, emit=(.15, 1, .35)), seg=3); o.matrix_world = M @ Matrix.Translation(o.location)
    o = lathe([(0, 0), (.035, 0), (.03, .04), (.014, .04), (.012, .1), (0, .1)], st, (.21, -.1, .03), (H + .4, 0, 0), 14); o.matrix_world = M @ o.matrix_basis
    # провода: от усилителя к катушкам и вдоль гребня
    for sx, m in ((1, red), (-1, bk)):
        tube([(sx * .3, -1.06, .08), (sx * .5, -1.05, .2), (sx * .74, -.8, .12), (sx * .92, -.46, .06), (sx * 1.02, -.2, -.02), (sx * .99, -.04, -.1)], .03, m)
        tube([(sx * .16, -1.1, .15), (sx * .2, -1.02, .42), (sx * .19, -.72, .72), (sx * .17, -.3, .96), (sx * .18, .1, .98), (sx * .14, .42, .88)], .024, m)
    # подбородочный ремень
    le = mat(None, (.14, .075, .035), .75, 0, dirt=.5)
    tube([(-.84, .1, -.5), (-.8, -.18, -.86), (-.4, -.42, -1.1), (0, -.47, -1.16), (.4, -.42, -1.1), (.8, -.18, -.86), (.84, .1, -.5)], .04, le)
    box((.22, -.47, -1.13), (.18, .06, .13), WORN_FLAT(), .01)


def food_bread():
    cr = mat(None, (.20, .085, .032), .62, 0, dirt=.35, bump=.55); inn = mat("Sand", (.70, .50, .33), .95, 0, 2.2, .12, 1.0)
    o = box((.2, 0, .42), (1.6, .86, .84), cr, .2); displace(o, .035, 2.4, 3)
    for i in range(3): ball((-.15 + i * .38, 0, .815), (.05, .3, .03), mat(None, (.42, .23, .10), .9), .15, 4, 4)
    box((-.6, 0, .42), (.03, .72, .68), inn, .012)
    for x, t in ((-.98, .5), (-1.2, .85)):
        M = Matrix.Translation((x, -.12, .02)) @ Matrix.Rotation(-t, 4, "Y") @ Matrix.Translation((0, 0, .4))
        for o in (box((0, 0, 0), (.13, .86, .82), cr, .055), box((-.058, 0, 0), (.03, .74, .70), inn, .012)): o.matrix_world = M @ Matrix.Translation(o.location)


def drink_water():
    pl = mat(None, (.62, .78, .82), .12, 0, dirt=.15, bump=.1, trans=.75); w = mat(None, (.30, .48, .55), .1, 0, dirt=.1, bump=0, trans=.5)
    p = [(0, 0), (.34, 0), (.38, .05)]
    for i in range(6): p += [(.38, .12 + i * .13), (.355, .17 + i * .13), (.38, .22 + i * .13)]
    lathe(p + [(.38, 1.35), (.34, 1.55), (.16, 1.78), (.135, 1.82), (.135, 1.9), (0, 1.9)], pl)
    lathe([(0, .02), (.33, .04), (.34, 1.2), (0, 1.2)], w); lathe([(.165, 1.88), (.17, 2.03), (.15, 2.05), (0, 2.05)], mat(None, (.05, .16, .30), .5))
    lathe([(.386, .92), (.388, 1.30)], mat(None, (.42, .55, .56), .8, dirt=.5)); text("ВОДА", (0, -.395, 1.11), (H, 0, 0), .2, mat(None, (.05, .12, .2), .8))


def drink_energy():
    c = mat(None, (.035, .06, .12), .3, .6, dirt=.4, bump=.12); s = WORN(); y = mat(None, (.72, .47, .05), .45, .2, dirt=.4)
    o = lathe([(.27, .04), (.33, .12), (.335, 1.32), (.28, 1.44)], c, n=64); lathe([(0, .06), (.22, .05), (.27, 0), (.28, .05)], s)
    lathe([(.28, 1.43), (.295, 1.46), (.28, 1.49), (.25, 1.44), (0, 1.44)], s); lathe([(.0, 1.445), (.07, 1.45), (.07, 1.47), (0, 1.47)], s, (.06, -.08, 0))
    P = [(.06, .55), (-.16, .02), (-.01, .06), (-.09, -.5), (.18, .14), (.02, .1)]; me = Mesh()
    pts = [Vector((math.sin(x / .34) * .345, -math.cos(x / .34) * .345, .72 + z)) for x, z in P]; me.face(pts, [(0, 0)] * 6); put(me.build("z", y), y)
    lathe([(.337, .16), (.338, .2)], y); lathe([(.337, 1.24), (.338, 1.28)], y)


def drink_spirit():
    g = mat(None, (.12, .26, .11), .12, 0, dirt=.5, bump=.1, trans=.45)
    lathe([(0, 0), (.36, 0), (.4, .05), (.4, 1.15), (.33, 1.38), (.15, 1.58), (.125, 1.7), (.125, 1.98), (.15, 2.0), (.15, 2.06), (0, 2.06)], g)
    lathe([(.11, 2.0), (.115, 2.2), (.1, 2.22), (0, 2.22)], mat("Sand", (.75, .5, .3), .9, 0, 2)); lathe([(.405, .35), (.407, .95)], PAPER())
    text("ГОРЬКАЯ", (0, -.415, .70), (H, 0, 0), .155, mat(None, (.28, .05, .035), .8)); text("40 %", (0, -.415, .5), (H, 0, 0), .1, mat(None, (.08, .06, .05), .8))


def med_kit():
    o = mat("Plastic", (1.5, .56, .20), .55, 0, 1, .45); w = mat(None, (.72, .70, .62), .6, dirt=.4); k = BLACK()
    box((0, 0, .5), (1.5, .55, 1.0), o, .1); box((0, 0, .5), (1.53, .03, 1.03), k, .02)
    box((0, -.282, .5), (.62, .02, .62), w, .06); g = mat(None, (.05, .25, .10), .6)
    box((0, -.297, .5), (.14, .015, .44), g, .01); box((0, -.297, .5), (.44, .015, .14), g, .01)
    tube([(-.3, 0, 1.0), (-.28, 0, 1.2), (.28, 0, 1.2), (.3, 0, 1.0)], .045, k)
    for x in (-.52, .52): box((x, -.05, 1.0), (.14, .5, .06), WORN(), .015)


def fitting(*names):
    """Обвесы берутся из игровой модели: scripts/blender/attachments.py -> art/out/attachments.glb."""
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "out", "attachments.glb"))
    for o in list(sc.objects):
        if o.name.split(".")[0] not in names: bpy.data.objects.remove(o)


def mod_damper(): fitting("DamperRifle")
def mod_choke(): fitting("Choke")
def mod_sight(): fitting("Sight", "SightLens")
def mod_drum(): fitting("Drum")


def loot_hide():
    m = mat("Fabric", (.34, .22, .13), 1, 0, 1, .6, 1)
    for i, (z, sx, sy) in enumerate(((.12, 1.0, .72), (.34, .95, .68), (.54, .86, .6))):
        o = ball((RNG.uniform(-.05, .05), 0, z), (sx, sy, .17), m, .14, 1.6, 5)
        sk = o.modifiers.new("p", "PARTICLE_SYSTEM"); ps = sk.particle_system.settings; ps.type = "HAIR"; ps.count = 9000; ps.hair_length = .16; ps.hair_step = 3
        ps.brownian_factor = .05; ps.root_radius = .5; ps.tip_radius = .05; ps.radius_scale = .012; ps.tangent_factor = .05; ps.effector_weights.gravity = 1
    rp = mat("Sand", (.7, .52, .33), .95, 0, 2)
    for x in (-.3, .35): tube([(x, -.80, .1), (x, -.76, .5), (x, -.3, .82), (x, .3, .82), (x, .7, .5)], .045, rp)


def loot_tusk():
    iv = mat("Plaster", (1.0, .86, .60), .42, 0, .9, .75, .5); root = mat("Mud", (.42, .26, .16), .9, 0, 1.4, .5, 1)
    me = Mesh(); n = 28; R = []
    for i in range(41):
        t = i / 40; a = .15 + t * 2.0; c = Vector((-math.cos(a) * 1.05, 0, math.sin(a) * .95)); rr = .27 * (1 - t) ** .62 + .004
        d = Vector((math.sin(a), 0, math.cos(a))).normalized(); u = Vector((0, 1, 0)); w = d.cross(u)
        R.append([c + (u * math.cos(k * 2 * math.pi / n) * .8 + w * math.sin(k * 2 * math.pi / n)) * rr * (1 + .035 * mnoise.noise(Vector((k * .8, t * 2, 0)))) for k in range(n)])
    for A, B in zip(R, R[1:]):
        for k in range(n): me.face([A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]], [(0, 0)] * 4)
    put(me.build("t", iv), iv, 3); o = ball((-1.03, 0, .08), (.3, .25, .2), root, .25, 3); tube([(-1.1, -.05, .3), (-.8, -.27, .36), (-.72, .1, .42)], .02, mat("Leather", (.6, .4, .28), .9))


def loot_scrap():
    m = [RUST(), WORN(), STEEL(), COPPER()]
    def gear(loc, rot, r, t, k, n=12):
        lathe([(r * .35, 0), (r, 0), (r, t), (r * .35, t), (r * .35, 0)], k, loc, rot, 48); M = Matrix.Translation(loc) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
        for i in range(n):
            a = i * 2 * math.pi / n; o = box((0, 0, 0), (r * .24, r * .2, t), k, .01); o.matrix_world = M @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((r * 1.06, 0, t / 2))
    gear((-.45, .1, .12), (.35, .1, 0), .5, .16, m[0]); gear((.5, -.4, .08), (.1, -.12, .4), .33, .14, m[1], 10)
    lathe([(.1, 0), (.14, 0), (.14, 1.5), (.1, 1.5), (.1, 0)], m[0], (-.75, .35, .42), (.1, 1.25, .1)); lathe([(0, 0), (.2, 0), (.2, .22), (0, .22)], m[2], (.05, -.45, .05), (.1, .2, 0), 6)
    lathe([(0, 0), (.09, 0), (.09, .7), (0, .7)], m[1], (.0, -.5, .2), (.2, -1.1, .6), 24)
    tube([(.55 + .17 * math.cos(i * .8), .25 + .17 * math.sin(i * .8), .1 + i * .013) for i in range(60)], .024, m[2]); tube([(-.9, -.4, .06), (-.6, -.75, .1), (-.1, -.8, .3), (.2, -.7, .06), (.6, -.85, .06), (1.0, -.5, .1), (.95, -.1, .3)], .03, m[3])
    box((-.1, .3, .25), (.9, .5, .04), m[0], .01, (.3, .25, .5))


def quest_datapad():
    k = mat("Plastic", (.28, .30, .25), .6, 0, 1, .5); s = mat(None, (.015, .05, .035), .15, 0, dirt=.2, bump=0); g = mat(None, (.1, .5, .28), .5, emit=(.12, .75, .38)); r = BLACK()
    t = .45; M = Matrix.Rotation(-t, 4, "X"); obs = []
    obs.append(box((0, 0, .72), (1.15, .16, 1.45), k, .07))
    for x in (-.55, .55):
        for z in (.06, 1.38): obs.append(box((x, 0, z), (.2, .22, .2), r, .05))
    obs.append(box((0, -.083, .86), (.9, .02, .95), s, .01))
    for i, w in enumerate((.6, .42, .7, .5, .3)): obs.append(box((-.38 + w / 2, -.096, 1.24 - i * .085), (w, .004, .03), g, 0))
    pts = [(-.38 + i * .076, -.097, .56 + .12 * mnoise.noise(Vector((i * .7, 3, 1))) + .05 * (i % 3)) for i in range(11)]; obs.append(tube(pts, .009, g, res=1))
    for i in range(4): obs.append(box((-.33 + i * .22, -.09, .2), (.14, .04, .1), r, .015))
    obs.append(lathe([(0, 0), (.035, 0), (.03, .5), (0, .5)], r, (.42, 0, 1.4), (0, 0, 0), 16))
    for o in obs: o.matrix_world = M @ (Matrix.Translation(o.location) @ o.rotation_euler.to_matrix().to_4x4())


def quest_radio_part():
    s = mat("Metal", (.55, .62, .52), .5, .6, 1, .4); k = BLACK(); g = mat(None, (.03, .13, .05), .5, dirt=.3); b = BRASS()
    box((0, .1, .4), (1.5, .75, .8), s, .03)
    for i in range(9): box((-.6 + i * .15, .52, .4), (.05, .16, .74), k, .008)
    box((-.28, -.285, .43), (.78, .02, .56), g, .01)
    for i in range(3):
        for j in range(2): box((-.52 + i * .23, -.31, .30 + j * .26), (.14, .04, .12), k, .008)
    for i in range(4): lathe([(0, 0), (.035, 0), (.035, .1), (0, .1)], mat(None, (.45, .22, .06), .5), (.0 + i * .001, -.29, .22 + i * .13), (H, 0, 0), 16)
    for z in (.2, .43, .66): lathe([(0, 0), (.1, 0), (.1, .03), (.065, .04), (.065, .16), (.03, .16), (.03, .04), (0, .04)], b, (.45, -.28, z), (H, 0, 0), 24)
    tube([(.45, -.42, .66), (.45, -.62, .6), (.75, -.66, .2), (.95, -.4, .05), (1.05, .0, .04)], .03, mat(None, (.35, .05, .03), .6)); box((0, .1, .83), (.5, .1, .05), k, .02)
    for x in (-.8, .8): box((x, .1, .1), (.14, .5, .04), s, .01)


# ---------------------------------------------------------------- ключи
def ring(loc, r, w, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=w, major_segments=48, minor_segments=14, location=loc, rotation=rot)
    return put(bpy.context.object, m, 3)


def tag(loc, s, m, label, ink, rot=0.0):
    """Бирка с дыркой у верхнего края; лежит в плоскости XZ, лицом к -Y."""
    M = Matrix.Translation(loc) @ Matrix.Rotation(rot, 4, "Y")
    for o in (box((0, 0, 0), (s[0], .05, s[1]), m, .02), text(label, (0, -.03, -.04), (H, 0, 0), s[1] * .42, ink), lathe([(.03, 0), (.055, 0), (.055, .062), (.03, .062), (.03, 0)], STEEL(), (0, .031, s[1] * .36), (H, 0, 0), 20)):
        o.matrix_world = M @ (Matrix.Translation(o.location) @ o.rotation_euler.to_matrix().to_4x4())


def key_mil_armory():
    s = WORN(); lathe([(0, 0), (.075, 0), (.075, 1.5), (.05, 1.54), (0, 1.54)], s, (0, 0, -1.0), n=32)
    lathe([(.075, 0), (.12, .02), (.12, .1), (.075, .12)], s, (0, 0, .34), n=32); ring((0, 0, .82), .27, .07, s, (H, 0, 0))
    for z, w in ((-.92, .30), (-.74, .20), (-.58, .27)): box((.07 + w / 2, 0, z), (w, .07, .12), s, .012)
    ring((.1, -.02, 1.14), .15, .02, STEEL(), (H, .5, 0)); tag((.62, -.1, .66), (.52, .72), mat("Metal", (.62, .72, .45), .5, .5, 1), "14", mat(None, (.03, .03, .03), .7), -.35)


def key_lab_safe():
    b = BRASS(); lathe([(0, 0), (.06, 0), (.06, 1.45), (0, 1.47)], b, (0, 0, -1.0), n=32)
    for sx in (-1, 1):
        for i, w in enumerate((.26, .16, .22, .12, .24)): box((sx * (.05 + w / 2), 0, -.95 + i * .115), (w, .055, .085), b, .008)
    lathe([(.06, 0), (.11, .02), (.11, .08), (.06, .1)], b, (0, 0, .3), n=32)
    o = lathe([(0, 0), (.34, 0), (.36, .02), (.36, .08), (.34, .1), (0, .1)], b, (0, .05, .75), (H, 0, 0), 8)
    text("04", (0, -.056, .73), (H, 0, 0), .3, mat(None, (.05, .035, .015), .8), .004)


def key_prip_store():
    s = STEEL(); r = mat(None, (.42, .06, .04), .9, dirt=.3)
    box((0, 0, -.32), (.17, .06, 1.0), WORN(), .015)
    for i, d in enumerate((.10, .05, .12, .07, .11)): box((.085 + d / 2, 0, -.72 + i * .13), (d, .06, .075), WORN(), .006)
    lathe([(0, 0), (.32, 0), (.34, .02), (.34, .07), (.32, .09), (0, .09)], s, (0, .045, .42), (H, 0, 0), 40)
    tube([(0, -.06, .6), (-.2, -.1, .95), (-.75, -.1, .9), (-.85, -.1, .3), (-.55, -.1, -.35), (-.62, -.1, -.8)], .035, r); tube([(0, -.06, .6), (.12, -.1, 1.0), (.55, -.12, 1.02), (.72, -.1, .7)], .035, r)
    tag((.74, -.1, .28), (.46, .74), CARD(), "СКЛ.", mat(None, (.06, .07, .16), .9), .22)


def key_prip_stadium():
    s = WORN(); box((0, 0, -.3), (.15, .06, 1.1), s, .015)
    for i, d in enumerate((.14, .08, .15, .06)): box((.07 + d / 2, 0, -.78 + i * .15), (d, .06, .09), s, .006)
    ring((0, 0, .46), .24, .07, s, (H, 0, 0)); ring((.2, -.03, .72), .2, .022, STEEL(), (H, .3, 0))
    lathe([(0, 0), (.4, 0), (.42, .02), (.42, .05), (.4, .07), (0, .07)], BRASS(), (.6, -.02, .3), (H, 0, 0), 48)
    text("12", (.6, -.095, .27), (H, 0, 0), .4, mat(None, (.05, .035, .015), .8), .004)


def key_zaton_chest():
    r = RUST(); lathe([(0, 0), (.08, 0), (.085, 1.3), (0, 1.32)], r, (0, 0, -.95), n=28)
    for x in (-.17, .17): ring((x, 0, .62), .19, .055, r, (H, 0, 0))
    ring((0, 0, .9), .17, .055, r, (H, 0, 0)); box((.22, 0, -.8), (.32, .08, .3), r, .02); box((.27, 0, -.8), (.1, .1, .07), mat(None, (.02, .02, .02), .9), 0)
    rp = mat("Sand", (.7, .52, .33), .95, 0, 2); tube([(0, -.05, .98), (.2, -.1, 1.25), (.62, -.12, 1.05), (.72, -.1, .4), (.5, -.12, -.1), (.66, -.1, -.6)], .05, rp); ball((.6, -.11, .1), (.1, .1, .12), rp, .2, 3, 4)


def key_lab_access():
    w = mat(None, (.60, .60, .54), .45, 0, dirt=.45, bump=.08); g = mat(None, (.05, .24, .20), .5, dirt=.3); k = BLACK(); a = .3; M = Matrix.Rotation(-a, 4, "Y")
    obs = [box((0, 0, 0), (1.6, .05, 1.0), w, .02), box((0, -.027, .32), (1.6, .004, .2), g, 0), box((0, -.027, -.38), (1.6, .004, .12), k, 0), box((-.5, -.03, -.03), (.36, .012, .4), mat(None, (.16, .18, .17), .6), .01), box((.62, -.03, -.08), (.2, .012, .16), BRASS(), .01), text("ГЛУБИНА", (0, -.031, .32), (H, 0, 0), .16, mat(None, (.72, .72, .66), .6)), text("ДОПУСК 3", (.12, -.031, .08), (H, 0, 0), .12, k), text("№ 0417", (.06, -.031, -.12), (H, 0, 0), .1, k)]
    for o in obs: o.matrix_world = M @ (Matrix.Translation(o.location) @ o.rotation_euler.to_matrix().to_4x4())
    tube([(-.3, -.04, .62), (-.5, -.06, .95), (.1, -.06, 1.15), (.8, -.05, 1.0)], .03, mat(None, (.05, .10, .22), .8)); box((-.31, -.03, .56), (.14, .05, .16), STEEL(), .01)


def key_decoder():
    c = mat("Metal", (.40, .45, .36), .55, .5, 1, .45); k = BLACK(); e = mat(None, (.35, .12, .02), .4, emit=(.95, .34, .05)); s = WORN()
    box((0, 0, .5), (1.3, .5, 1.0), c, .05); box((0, -.255, .74), (.98, .03, .3), k, .015); text("7 4 1 9", (0, -.274, .74), (H, 0, 0), .24, e, .004)
    for i in range(4):
        lathe([(0, 0), (.095, 0), (.09, .1), (0, .1)], k, (-.42 + i * .2, -.25, .36), (H, 0, 0), 20); box((-.42 + i * .2, -.355, .40), (.02, .01, .07), s, 0)
    for i, q in enumerate(((.6, .04, .03), (.05, .35, .08))): ball((.45, -.27, .44 - i * .16), (.045, .045, .045), mat(None, q, .3, emit=q), 0, 2, 3)
    for x in (-.58, .58):
        for z in (.08, .92): lathe([(0, 0), (.035, 0), (.03, .02), (0, .02)], s, (x, -.25, z), (H, 0, 0), 12)
    tube([(.62, 0, .3), (1.0, -.1, .35), (1.05, -.35, .05), (.7, -.6, .02), (.2, -.62, .03)], .035, k); box((.08, -.62, .04), (.26, .12, .08), s, .015)
    for i in range(4): box((-.09, -.665 + i * .03, .04), (.1, .012, .03), BRASS(), 0)
    lathe([(0, 0), (.03, 0), (.02, .75), (0, .75)], s, (-.5, .1, .98), (0, -.15, 0), 14)


# ---------------------------------------------------------------- свет и камера
VIEW = {"key_mil_armory": (18, 10), "key_lab_safe": (20, 10), "key_prip_store": (14, 10), "key_prip_stadium": (14, 10), "key_zaton_chest": (16, 10), "key_lab_access": (16, 8), "loot_tusk": (12, 14), "ammo_762": (24, 12), "ammo_vog": (18, 14), "ammo_og7": (8, 24), "ammo_gauss": (30, 16), "mod_sight": (222, 22), "mod_drum": (150, 14), "helmet_combat": (28, 8), "helmet_psi": (34, 14), "food_bread": (-42, 24), "drink_water": (6, 10), "drink_spirit": (6, 10), "drink_energy": (10, 14), "quest_datapad": (22, 8), "mod_damper": (118, 18), "mod_choke": (130, 22)}


def shoot(name):
    pts = []
    dg = bpy.context.evaluated_depsgraph_get()
    for o in sc.objects:
        if o.type in ("MESH", "CURVE", "FONT"):
            e = o.evaluated_get(dg); me = e.to_mesh(); pts += [o.matrix_world @ v.co for v in me.vertices]; e.to_mesh_clear()
    yaw, pitch = VIEW.get(name, (28, 20)); a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p)))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); cam.data.type = "ORTHO"; sc.collection.objects.link(cam); sc.camera = cam
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); R = cam.rotation_euler.to_matrix(); r, u = R.col[0], R.col[1]
    xs, ys = [q.dot(r) for q in pts], [q.dot(u) for q in pts]
    c = r * (min(xs) + max(xs)) / 2 + u * (min(ys) + max(ys)) / 2
    cam.location = c + d * 12; cam.data.ortho_scale = max(max(xs) - min(xs), max(ys) - min(ys)) * 1.1
    size = cam.data.ortho_scale
    for off, e, s, col in ((r * -1.3 + u * 1.5 + d * 1.6, 240, 1.0, (1, .95, .86)), (r * 1.6 + u * .2 + d * 1.0, 60, 1.6, (.74, .86, 1)), (r * .8 + u * 1.4 - d * 1.6, 190, 1.0, (.80, .9, 1))):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA")); l.data.energy = e * size * size / 4; l.data.size = s * size; l.data.color = col
        l.location = c + off * size; l.rotation_euler = (c - l.location).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(l)
    sc.render.filepath = os.path.join(DST, name + ".png"); bpy.ops.render.render(write_still=True)


sc.world = bpy.data.worlds.new("w"); sc.world.use_nodes = True
bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.42, .46, .48, 1); bg.inputs[1].default_value = .45
sc.render.engine = "CYCLES"; gpu(); sc.cycles.samples = 64; sc.cycles.use_denoising = True; sc.render.film_transparent = True
sc.render.resolution_x = sc.render.resolution_y = 256; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"
ALL = [ammo_9x18, ammo_12g, ammo_545, ammo_939, ammo_762, ammo_556, ammo_45, ammo_vog, ammo_og7, ammo_gauss, helmet_combat, helmet_psi, food_bread, drink_water, drink_energy, drink_spirit, med_kit, mod_damper, mod_choke, mod_sight, mod_drum, loot_hide, loot_tusk, loot_scrap, quest_datapad, quest_radio_part, key_mil_armory, key_lab_safe, key_prip_store, key_prip_stadium, key_zaton_chest, key_lab_access, key_decoder]
want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for f in ALL:
    if want and f.__name__ not in want: continue
    for o in list(sc.objects): bpy.data.objects.remove(o)
    f(); shoot(f.__name__); print("ICON", f.__name__)
