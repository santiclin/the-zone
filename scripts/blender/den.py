"""Каморка Пидоровича: окно с дощатым прилавком, стол с вещами, шкафы, сетчатая перегородка, подсобка.
blender -b --factory-startup --python scripts/blender/den.py -- wood|metal|props|alpha|shell [размер атласа]
Начало координат: пол под серединой окна. X вправо от покупателя, +Y в глубину комнаты, +Z вверх, единица = 1 stud."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from gunlib import *
from mathutils import Euler
import random
ARGS = sys.argv[sys.argv.index("--") + 1:]
PART, SIZE = ARGS[0], int(ARGS[1]) if len(ARGS) > 1 else 2048
rng = random.Random(7)


# ---------------------------------------------------------------- материалы
def look(name, a, b, rough=.6, metal=0.0, grain=None, fine=1.0, edge=(.30, .27, .22), wear=.6, under=None, chips=0.0, rust=0.0, dirt=.8, bump=.3, size=1.0, knots=False, blot=2.2):
    """a, b: тёмный и светлый тон. grain: ось волокон ("X"/"Y"/"Z"). under: цвет под облупившейся краской, chips: сколько её сошло."""
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N, L = nt.nodes, nt.links; N.clear()
    def node(t, **k):
        n = N.new(t)
        for q, v in k.items(): setattr(n, q, v)
        return n
    def M_(op, *v, clamp=False):
        n = node("ShaderNodeMath", operation=op, use_clamp=clamp)
        for i, x in enumerate(v):
            if isinstance(x, (int, float)): n.inputs[i].default_value = x
            else: L.new(x, n.inputs[i])
        return n.outputs[0]
    co = node("ShaderNodeTexCoord").outputs["Object"]
    def scaled(s):
        q = node("ShaderNodeMapping"); q.inputs["Scale"].default_value = s; L.new(co, q.inputs[0]); return q.outputs[0]
    def noi(scale, detail=6, s=(1, 1, 1), rough_=.55):
        n = node("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail; n.inputs["Roughness"].default_value = rough_
        L.new(scaled(s), n.inputs["Vector"]); return n.outputs[0]
    def ao(inside, dist):
        n = node("ShaderNodeAmbientOcclusion", inside=inside, samples=16); n.inputs["Distance"].default_value = dist; return n.outputs["AO"]
    def lerp(t, p, q):
        n = node("ShaderNodeMix", data_type="RGBA", clamp_factor=True); L.new(t, n.inputs[0])
        for i, v in ((6, p), (7, q)):
            if isinstance(v, tuple): n.inputs[i].default_value = (*v, 1)
            else: L.new(v, n.inputs[i])
        return n.outputs[2]
    def step(v, lo, k): return M_("MULTIPLY", M_("SUBTRACT", v, lo), k, clamp=True)
    # кромки
    soft = node("ShaderNodeBevel", samples=8); soft.inputs["Radius"].default_value = .05 * size
    geo = node("ShaderNodeNewGeometry"); dot = node("ShaderNodeVectorMath", operation="DOT_PRODUCT"); L.new(soft.outputs[0], dot.inputs[0]); L.new(geo.outputs["Normal"], dot.inputs[1])
    turn = M_("MULTIPLY", M_("SUBTRACT", 1.0, dot.outputs["Value"]), 7, clamp=True)
    patch = step(noi(5 / size), .38, 4)
    edges = M_("MULTIPLY", M_("MULTIPLY", turn, patch), wear * 1.4, clamp=True)
    grime = M_("MULTIPLY", M_("SUBTRACT", 1.0, ao(False, .5 * size)), dirt * 1.5, clamp=True)
    height = noi(26 / size, 5)
    if grain:
        ax = "XYZ".index(grain); st = [1.0, 1.0, 1.0]; st[ax] = .045
        broad, thin = noi(3.2 * fine, 5, tuple(st)), noi(26 * fine, 4, tuple(s if i != ax else .03 for i, s in enumerate(st)))
        t = M_("ADD", M_("MULTIPLY", step(broad, .3, 2.4), .55), M_("MULTIPLY", step(thin, .3, 2.3), .45))
        if knots:                                                                # волокна огибают сучки
            vo = node("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 1.0; s2 = [1.25, 1.25, 1.25]; s2[ax] = .42; L.new(scaled(tuple(s2)), vo.inputs["Vector"]); d = vo.outputs["Distance"]
            near = M_("POWER", 2.718, M_("MULTIPLY", M_("MULTIPLY", d, d), -26.0))
            sep = node("ShaderNodeSeparateXYZ"); L.new(co, sep.inputs[0]); w = M_("ADD", M_("ADD", sep.outputs[(ax + 1) % 3], sep.outputs[(ax + 2) % 3]), M_("MULTIPLY", noi(1.1, 3, tuple(st)), 1.1))
            rings = M_("ADD", M_("MULTIPLY", M_("SINE", M_("ADD", M_("MULTIPLY", w, 34.0), M_("MULTIPLY", near, 26.0))), .5), .5)
            t = M_("ADD", M_("MULTIPLY", t, .62), M_("MULTIPLY", rings, .38)); core = step(near, .80, 6)
        height = t
    else: t = step(noi(blot / size, 7), .28, 2.2)
    c = lerp(t, a, b)
    if knots and grain: c = lerp(core, c, tuple(x * .35 for x in a))
    c = lerp(M_("MULTIPLY", step(noi(1.3 / size, 5), .5, 3), .35), c, tuple(x * .55 for x in a))      # пятна
    chipped = None
    if under:
        chipped = M_("ADD", step(noi(3.4 / size, 9, rough_=.68), .66 - chips * .22, 14), edges, clamp=True)
        c = lerp(chipped, c, under); c = lerp(M_("MULTIPLY", step(noi(9 / size, 6), .55, 6), chipped), c, edge)
    else: c = lerp(edges, c, edge)
    if rust:
        rs = M_("MULTIPLY", step(noi(1.7 / size, 9, (1, 1, .35), .66), .52, 5), rust, clamp=True); c = lerp(rs, c, (.105, .043, .018)); c = lerp(M_("MULTIPLY", rs, step(noi(16 / size), .5, 5)), c, (.19, .085, .032))
    c = lerp(M_("MULTIPLY", grime, .8), c, (.016, .013, .010))
    r = M_("ADD", rough, M_("MULTIPLY", M_("SUBTRACT", height, .5), .25)); r = M_("ADD", r, M_("MULTIPLY", grime, .25), clamp=True)
    me = M_("MULTIPLY", metal, M_("SUBTRACT", 1.0, grime), clamp=True)
    if rust: r = M_("ADD", r, M_("MULTIPLY", rs, .3), clamp=True); me = M_("MULTIPLY", me, M_("SUBTRACT", 1.0, rs), clamp=True)
    if chipped: height = M_("SUBTRACT", height, M_("MULTIPLY", chipped, .8))
    bu = node("ShaderNodeBump"); bu.inputs["Strength"].default_value = bump; bu.inputs["Distance"].default_value = .03 * size; L.new(height, bu.inputs["Height"])
    bev = node("ShaderNodeBevel", samples=8); bev.inputs["Radius"].default_value = .02 * size; L.new(bev.outputs[0], bu.inputs["Normal"])
    p = node("ShaderNodeBsdfPrincipled"); L.new(c, p.inputs["Base Color"]); L.new(r, p.inputs["Roughness"]); L.new(me, p.inputs["Metallic"]); L.new(bu.outputs[0], p.inputs["Normal"])
    e = node("ShaderNodeEmission"); o = node("ShaderNodeOutputMaterial"); L.new(p.outputs[0], o.inputs[0]); t_ = node("ShaderNodeTexImage"); N.active = t_
    SOCK[name] = {"color": c, "rough": r, "metal": me, "bsdf": p.outputs[0], "emit": e, "out": o, "target": t_}
    return m


def bx(c, s, mat, r=(0, 0, 0), bevel=.03):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=s, verts=bm.verts)
    bmesh.ops.rotate(bm, matrix=Euler(r).to_matrix(), verts=bm.verts); bmesh.ops.translate(bm, vec=c, verts=bm.verts); return put(bm, mat, min(bevel, min(s) * .3), 1)


def turned(a, b, prof, mat, n=20):
    """Тело вращения вокруг отрезка a-b; prof: (доля пути, радиус)."""
    a, b = Vector(a), Vector(b); d = b - a; e = d.normalized(); u = e.orthogonal().normalized(); w = e.cross(u)
    return skin([[a + d * t + (u * math.cos(k * 2 * math.pi / n) + w * math.sin(k * 2 * math.pi / n)) * max(r, .001) for k in range(n)] for t, r in prof], mat)


def cy(a, b, r, mat, n=12): return turned(a, b, ((0, r), (1, r)), mat, n)


class at:
    """with at(имя, сдвиг, поворот): всё построенное внутри ставится на место."""
    def __init__(s, name, pos=(0, 0, 0), rot=(0, 0, 0)): s.name, s.m = name, Matrix.LocRotScale(Vector(pos), Euler(rot), None)
    def __enter__(s): begin(s.name); s.n = len(PARTS[s.name])
    def __exit__(s, *x):
        for o in PARTS[s.name][s.n:]: o.matrix_world = s.m @ o.matrix_world


def bar(x, y, z0, z1, r, mat):
    """Витая арматура: скрученный шестигранник."""
    n = max(4, int((z1 - z0) / .11)); ph = rng.uniform(0, 6)
    skin([[Vector((x + math.cos(k * math.pi / 3 + i * .55 + ph) * r * (1 if k % 3 else 1.25), y + math.sin(k * math.pi / 3 + i * .55 + ph) * r * (1 if k % 3 else 1.25), z0 + (z1 - z0) * i / n)) for k in range(6)] for i in range(n + 1)], mat)


# ================================================================ дерево
if PART == "wood":
    VEN = look("veneer", (.070, .050, .016), (.205, .150, .052), .46, grain="Z", fine=1.35, edge=(.34, .25, .12), wear=.8, bump=.10)
    VENX = look("veneerx", (.070, .050, .016), (.205, .150, .052), .46, grain="X", fine=1.35, edge=(.34, .25, .12), wear=.8, bump=.10)
    VENY = look("veneery", (.070, .050, .016), (.205, .150, .052), .46, grain="Y", fine=1.35, edge=(.34, .25, .12), wear=.8, bump=.10)
    PALE = look("pale", (.20, .125, .050), (.36, .25, .115), .6, grain="Y", edge=(.4, .3, .17), bump=.15)
    TOP = look("desktop", (.026, .015, .010), (.105, .062, .040), .42, grain="X", fine=1.25, edge=(.17, .12, .08), wear=.7, dirt=.5, bump=.12)
    PLANK = look("plank", (.040, .031, .025), (.215, .180, .150), .82, grain="X", fine=.8, edge=(.30, .26, .21), wear=.5, bump=.75, knots=True)
    CAP = look("cap", (.10, .095, .075), (.24, .23, .19), .8, grain="X", edge=(.32, .30, .25), wear=.8, bump=.4)
    GREEN = look("crate", (.030, .046, .030), (.070, .100, .064), .75, grain="Y", under=(.13, .10, .065), chips=.35, bump=.4)
    IRON = look("iron", (.05, .048, .045), (.13, .125, .115), .5, .7, rust=.7)
    PAGE = look("page", (.36, .31, .20), (.52, .46, .33), .9, bump=.1)
    COV = [look("cover%d" % i, tuple(x * .55 for x in c), c, .6, edge=(.34, .29, .2), wear=1.0, bump=.12) for i, c in enumerate(((.17, .045, .03), (.05, .085, .06), (.21, .15, .06), (.045, .06, .10), (.09, .055, .035), (.33, .30, .23), (.12, .11, .09)))]

    def book(c, s, r, mat):
        """s: толщина (X), глубина (Y), высота (Z); корешок в -Y."""
        R = Euler(r).to_matrix(); f = lambda v: tuple(Vector(c) + R @ Vector(v)); t, d, h = s
        bx(f((0, .03, 0)), (t * .84, d * .95, h * .955), PAGE, r, .004)
        for q in (-1, 1): bx(f((q * t * .46, 0, 0)), (t * .08, d, h), mat, r, .004)
        bx(f((0, -d * .49, 0)), (t, d * .05, h), mat, r, .008)
        for z in (-.32, .32): bx(f((0, -d * .515, z * h)), (t * .9, .008, .03), PAGE, r, .002)

    def row(x0, x1, y, z, hmax, turned_=0):
        x = x0
        while x < x1 - .1:
            t = rng.uniform(.13, .34); h = rng.uniform(.62, .97) * hmax; lean = rng.uniform(.06, .2) if rng.random() < .12 else 0
            if x + t > x1: break
            book((x + t / 2 + lean * h / 2, y + rng.uniform(-.05, .05), z + h / 2), (t, rng.uniform(.65, .85), h), (0, lean, 0), rng.choice(COV)); x += t + .012 + lean * h * .9
            if rng.random() < .07: x += rng.uniform(.2, .5)

    # ближний шкаф: к покупателю и к столу стоит боковиной
    with at("CabinetA", (-5.95, 2.75, 0)):
        bx((0, 0, 2.95), (2.1, 3.7, 5.9), VEN); bx((0, 0, 5.98), (2.25, 3.85, .16), CAP); bx((0, 0, .1), (2.16, 3.76, .2), TOP)
        for y in (-1.8, 1.8): bx((1.07, y, 3), (.06, .12, 5.7), PALE)
        bx((1.06, 0, 5.72), (.05, 3.6, .1), VENY)
        for i, (x, y, r) in enumerate(((-.3, -.9, .2), (.25, .2, -.3), (-.2, 1.1, .1))): bx((x, y, 6.2 + i * .03), (1.1, .9, .28), COV[(i * 3) % 7], (0, 0, r)); bx((x, y, 6.4 + i * .03), (1.0, .85, .14), PAGE, (0, 0, r + .15))
    # картотека с выдвинутыми ящиками, на ней вентилятор
    with at("CabinetB", (-4.15, 6.9, 0)):
        W, D, H = 2.1, 2.5, 5.35
        for y in (-D / 2 + .05, D / 2 - .05): bx((0, y, H / 2), (W, .1, H), VEN)
        bx((-W / 2 + .05, 0, H / 2), (.1, D, H), VEN); bx((0, 0, H + .06), (W + .16, D + .16, .14), CAP); bx((0, 0, .12), (W, D, .24), TOP); bx((0, 0, .3), (W, D, .08), VENY)
        n = 5; h = (H - .5) / n
        for i in range(n):
            z = .38 + h * (i + .5); o = (.0, .72, .0, .95, .32)[i]; x = W / 2 + o
            bx((W / 2 - .06, 0, z - h / 2 + .02), (.1, D - .2, .06), PALE)
            bx((x, 0, z), (.09, D - .24, h - .07), VENY)
            for y in (-D / 2 + .22, D / 2 - .22): bx((x - W * .43, y, z - .05), (W * .84, .06, h - .28), PALE)
            bx((x - W * .43, 0, z - h / 2 + .12), (W * .84, D - .44, .05), PALE)
            if o > .3:
                for k in range(9): bx((x - .16 - k * .1, rng.uniform(-.1, .1), z + rng.uniform(-.04, .08)), (.03, D - .7, h - .3), PAGE if k % 3 else COV[k % 7], (0, rng.uniform(-.12, .12), 0), .003)
            cy((x + .04, -.22, z + .1), (x + .13, -.22, z + .1), .03, IRON, 8); cy((x + .04, .22, z + .1), (x + .13, .22, z + .1), .03, IRON, 8); cy((x + .13, -.26, z + .1), (x + .13, .26, z + .1), .035, IRON, 8)
            bx((x + .05, 0, z + .3), (.02, .5, .2), PAGE, bevel=.004)
    # книжный шкаф вдоль правой стены, стёкла в -X
    with at("Bookcase", (6.15, 4.95, 0), (0, 0, -math.pi / 2)):      # местный -Y смотрит в -X комнаты
        W, D, H = 4.6, 1.5, 6.3
        for x in (-W / 2 + .06, 0, W / 2 - .06): bx((x, .05, H / 2), (.12, D - .1, H), VEN)
        bx((0, D / 2 - .04, H / 2), (W, .08, H), VEN); bx((0, 0, H), (W + .2, D + .18, .16), CAP); bx((0, 0, .2), (W, D, .4), VENY)
        LV = (.42, 1.95, 3.35, 4.75)
        for z in LV: bx((0, .06, z), (W - .1, D - .2, .1), VENY)
        for z in LV[1:]:
            for s in (-1, 1): row(s * W / 4 - W / 4 + .16, s * W / 4 + W / 4 - .16, .18, z + .05, 1.16)
        for s in (-1, 1):                                             # рамы дверок: стёкла вставляет Studio
            for x in (s * W / 4 - W / 4 + .17, s * W / 4 + W / 4 - .17): bx((x, -D / 2, 4.08), (.24, .1, 4.3), VEN)
            for z in (1.98, 6.12): bx((s * W / 4, -D / 2, z), (W / 2 - .1, .1, .24), VENY)
            bx((s * W / 4, -D / 2, 1.1), (W / 2 - .1, .1, 1.35), VEN); cy((s * .2, -D / 2 - .02, 3.9), (s * .2, -D / 2 - .14, 3.9), .05, IRON, 8); cy((s * .2, -D / 2 - .02, 1.4), (s * .2, -D / 2 - .14, 1.4), .05, IRON, 8)
    with at("BookPile", (6.05, 4.9, 6.4)):
        for sx, sy, cnt in ((-.1, -1.55, 5), (.05, -.35, 4), (-.1, .8, 6), (.1, 1.75, 3)):
            z = 0
            for i in range(cnt):
                t = rng.uniform(.17, .32); book((sx + rng.uniform(-.06, .06), sy + rng.uniform(-.05, .05), z + t / 2), (t, rng.uniform(.8, 1.0), rng.uniform(1.0, 1.25)), (0, math.pi / 2, math.pi / 2 * 3 + rng.uniform(-.22, .22)), rng.choice(COV)); z += t + .004
    with at("Desk", (0, 0, 0)):
        bx((0, 3.05, 2.66), (9.5, 4.0, .17), TOP); bx((0, 5.03, 2.63), (9.5, .06, .24), VENX)
        for x in (-4.4, 4.4): bx((x, 3.05, 1.3), (.16, 3.6, 2.56), VEN)
        for x in (-3.4, 3.4):
            for y in (1.4, 4.7): bx((x * .97, y, 1.3), (.16, .16, 2.56), VEN)
        bx((3.5, 3.05, 1.35), (1.5, 3.4, 2.4), VEN)
        for i in range(3): bx((3.5, 4.8, .55 + i * .8), (1.36, .08, .72), VENX); bx((3.5, 4.87, .62 + i * .8), (.42, .05, .07), IRON)
    with at("Ledge"):                                                  # прилавок снаружи и доска изнутри, как на кадре
        bx((0, -.62, 2.80), (10.5, 1.15, .20), PLANK, (rng.uniform(-.01, .01), 0, 0), .05); bx((0, .55, 2.92), (9.35, 1.05, .20), PLANK, (0, 0, .004), .05)
        bx((0, -1.13, 2.62), (10.3, .1, .22), PLANK, bevel=.03)
    with at("Crates"):
        for c, s, r in (((5.75, 1.75, .62), (1.7, 1.5, 1.2), .05), ((5.85, 1.7, 1.75), (1.5, 1.35, .95), -.09), ((2.6, 11.6, .55), (2.2, 1.4, 1.05), .04), ((2.3, 11.75, 1.5), (1.9, 1.2, .8), -.06), ((-1.2, 11.4, .55), (2.0, 1.4, 1.05), -.05)):
            R = Matrix.Rotation(r, 3, "Z"); f = lambda v: tuple(Vector(c) + R @ Vector(v)); e = (0, 0, r); n = 3; h = s[2] / n
            for i in range(n): bx(f((0, 0, -s[2] / 2 + h * (i + .5))), (s[0], s[1], h - .025), GREEN, e, .02)
            for q in (-1, 1):
                for k in (-1, 1): bx(f((q * s[0] * .36, k * s[1] / 2, 0)), (.16, .07, s[2]), GREEN, e, .015); bx(f((q * s[0] / 2, k * s[1] * .36, 0)), (.07, .16, s[2]), GREEN, e, .015)
                bx(f((q * s[0] * .2, -s[1] / 2 - .04, s[2] * .22)), (.14, .05, .24), IRON, e, .01)
            bx(f((0, -s[1] / 2 - .03, 0)), (.5, .08, .08), IRON, e, .01); bx(f((0, 0, s[2] / 2 + .03)), (s[0] + .06, s[1] + .06, .07), GREEN, e, .02)
    with at("Bench"):                                                  # верстак в подсобке
        for i in range(3): bx((1.2, 12.75 + i * .62, 2.72), (6.4, .6, .16), PLANK if i else TOP, (0, 0, rng.uniform(-.004, .004)), .03)
        for x in (-1.8, 4.2):
            for y in (12.7, 14.1): bx((x, y, 1.32), (.24, .24, 2.64), VEN)
            bx((x, 13.4, .7), (.14, 1.4, .2), VEN)
        bx((1.2, 14.1, .7), (6, .12, .3), VENX); bx((1.2, 12.62, 2.45), (6.1, .1, .34), VENX)

# ================================================================ металл
if PART == "metal":
    FRAME = look("frame", (.018, .013, .011), (.060, .044, .037), .55, .35, under=(.10, .038, .026), chips=.55, edge=(.27, .25, .23), wear=1.0, rust=.35, bump=.35, size=1.3)
    RAIL = look("rail", (.045, .055, .054), (.115, .135, .130), .5, .3, under=(.075, .045, .030), chips=.3, edge=(.30, .30, .28), wear=.9, rust=.25, bump=.3)
    REBAR = look("rebar", (.045, .020, .012), (.150, .070, .042), .7, .35, edge=(.30, .19, .13), wear=1.0, rust=.4, bump=.3, size=.5)
    SHEET = look("sheet", (.085, .085, .090), (.22, .22, .225), .45, .7, rust=.55, edge=(.36, .36, .36), bump=.2)
    SHELF = look("shelf", (.035, .060, .052), (.075, .115, .10), .6, .2, under=(.08, .045, .03), chips=.35, rust=.3)
    DUCT = look("duct", (.010, .011, .012), (.030, .032, .034), .7, .3, rust=.25, bump=.2)
    BOLT = look("bolt", (.05, .045, .04), (.16, .14, .12), .5, .6, rust=.6, size=.5)

    def channel(a, b, w, d, face, mat):
        """Швеллер от a к b: полка шириной w и два ребра глубиной d в сторону face."""
        a, b, f = Vector(a), Vector(b), Vector(face); e = (b - a).normalized(); s = e.cross(f).normalized(); q = .11
        for c, sx, sy in ((f * (q / 2), w, q), (s * (w / 2 - q / 2) + f * (d / 2), q, d), (-s * (w / 2 - q / 2) + f * (d / 2), q, d)):
            skin([[p + c + s * (i * sx / 2) + f * (j * sy / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for p in (a, b)], mat).modifiers.new("b", "BEVEL").width = .02

    with at("Window"):
        for x in (-5.05, 5.05):
            channel((x, .5, 0), (x, .5, 8.75), .95, 1.05, (0, -1, 0), FRAME); bx((x, -.18, 4.3), (.28, .5, 8.6), FRAME, bevel=.05)
            bx((x * .905, .5, 4.4), (.2, .75, 8.7), FRAME, bevel=.04)
            for i in range(7): turned((x + (.32 if i % 2 else -.32), -.52, .9 + i * 1.2), (x + (.32 if i % 2 else -.32), -.62, .9 + i * 1.2), ((0, .1), (.6, .1), (1, .06)), BOLT, 8)
        bx((0, .1, 6.72), (10.1, .85, .2), FRAME, bevel=.04); bx((0, .3, 7.02), (10.1, .30, .5), FRAME, bevel=.05); bx((0, .05, 7.3), (10.1, .75, .16), FRAME, bevel=.03)
        cy((-4.9, -.34, 6.72), (4.9, -.34, 6.72), .1, FRAME, 12)
        bx((0, -.02, 2.72), (9.4, .16, .14), FRAME, bevel=.03); bx((0, .02, .18), (9.4, .6, .36), FRAME, bevel=.04); bx((0, .22, 2.52), (9.3, .5, .12), FRAME, bevel=.03)
    with at("Corrugated"):
        n, R = 118, []; X = 9.25
        for k in range(n + 1):
            z = .34 + 2.15 * k / n; y = -.02 + .085 * math.sin(k / n * 2 * math.pi * 13); R.append((y, z))
        bm = bmesh.new(); A = [[bm.verts.new((x, y + (.03 * math.sin(x * 1.3) if 0 < k < n else 0), z)) for k, (y, z) in enumerate(R)] for x in (-X / 2, -X / 4, 0, X / 4, X / 2)]
        for a, b in zip(A, A[1:]):
            for k in range(n): bm.faces.new((a[k], b[k], b[k + 1], a[k + 1]))
        put(bm, SHEET)
        for x in (-4.2, -1.4, 1.4, 4.2): turned((x, -.09, 2.3), (x, -.17, 2.3), ((0, .07), (1, .04)), BOLT, 8)
    with at("BarsFront"):
        for i in range(17): bar(-4.55 + i * .57, .25, 7.34, 8.8, .06, REBAR)
    with at("Partition"):
        Y = 9.2
        for x in (-6.9, .35, 3.55, 6.9): bx((x, Y, 3.2), (.24, .26, 6.4), RAIL, bevel=.03)
        bx((0, Y, 6.5), (14, .34, .28), RAIL, bevel=.03); bx((0, Y - .1, 6.78), (14, .7, .1), RAIL, bevel=.02); bx((-3.3, Y, 5.25), (7.1, .16, .16), RAIL, bevel=.02); bx((-3.3, Y, 2.6), (7.1, .16, .16), RAIL, bevel=.02)
        bx((-3.3, Y, .2), (7.1, .2, .3), RAIL, bevel=.02); bx((-3.1, Y, 3.2), (.14, .16, 6.3), RAIL, bevel=.02); bx((5.25, Y, 3.2), (3.3, .12, 6.3), RAIL, bevel=.03)
        for i in range(22): bar(-6.4 + i * .61, Y - .1, 6.8, 6.95 + 1.75 * math.sqrt(max(0, 1 - ((-6.4 + i * .61) / 7.0) ** 2)), .055, REBAR)
    a, b = Vector((3.42, 9.05, 0)), Vector((4.75, 6.75, 0)); d = (b - a).length; ang = math.atan2(b.y - a.y, b.x - a.x)
    with at("MeshDoor", a, (0, 0, ang)):                                # створка распахнута к столу
        for x in (.08, d / 2, d - .08): bx((x, 0, 3.15), (.15, .13, 6.0), RAIL, bevel=.02)
        for z in (.22, 2.5, 6.08): bx((d / 2, 0, z), (d, .13, .16), RAIL, bevel=.02)
        for z in (1, 5.2): cy((-.02, .06, z - .2), (-.02, .06, z + .2), .07, BOLT, 10)
        bx((d - .3, -.1, 3.0), (.42, .12, .3), RAIL, bevel=.02); cy((d - .3, -.12, 3.0), (d - .3, -.3, 3.0), .05, BOLT, 8); cy((d - .5, -.28, 3.0), (d - .12, -.28, 3.0), .045, BOLT, 8)
    with at("Shelves"):
        for z in (5.0, 5.95):
            bx((2.1, 14.3, z), (3.3, .8, .07), SHELF, bevel=.01); bx((2.1, 13.9, z + .06), (3.3, .05, .16), SHELF, bevel=.01)
            for x in (.7, 2.1, 3.5): bx((x, 14.62, z + .1), (.09, .06, .8), SHELF, bevel=.01); skin([[Vector((x + sx * .03, 14.6, z - .32)), Vector((x + sx * .03, 13.95, z - .04)), Vector((x + sx * .03, 14.6, z - .04))] for sx in (-1, 1)], SHELF)
        for i in range(7): x = .8 + i * .42; turned((x, 14.2, 5.04), (x, 14.2, 5.44), ((0, .13), (.05, .14), (.95, .14), (1, .13)), (SHEET, SHELF)[i % 2], 12)
    with at("Duct"):                                                   # короб вентиляции над ближним шкафом
        bx((-5.6, 3.4, 7.55), (2.5, 5.6, 1.35), DUCT, bevel=.04)
        for y in (1.2, 3.4, 5.6): bx((-5.6, y, 7.55), (2.66, .14, 1.5), DUCT, bevel=.02)
        for i in range(5): bx((-4.32, 2.4, 7.15 + i * .2), (.05, 1.5, .1), DUCT, (0, .5, 0), .01)

# ================================================================ вещи
if PART == "props":
    BLK = look("black", (.008, .008, .009), (.024, .024, .026), .5, edge=(.10, .10, .10), wear=.6, bump=.08, size=.3)
    GRILL = look("grill", (.045, .043, .038), (.11, .105, .095), .55, .3, edge=(.25, .24, .21), wear=.8, bump=.1, size=.3)
    TEAK = look("teak", (.050, .040, .028), (.150, .122, .086), .55, grain="Y", fine=1.6, edge=(.30, .27, .2), wear=.8, bump=.1, size=.4)
    SIL = look("silver", (.20, .20, .20), (.38, .38, .37), .4, .7, edge=(.55, .55, .55), wear=.5, bump=.05, size=.3)
    DARK = look("lid", (.012, .014, .018), (.026, .030, .038), .32, .3, edge=(.13, .13, .14), wear=.4, bump=.03, size=.3)
    KEYS = look("keys", (.006, .006, .007), (.016, .016, .018), .6, size=.2, bump=.05)
    KHAKI = look("khaki", (.135, .110, .050), (.300, .250, .130), .6, .1, under=(.10, .085, .06), chips=.25, edge=(.45, .41, .30), wear=1.0, bump=.15, size=.4)
    PANEL = look("panel", (.10, .115, .125), (.21, .235, .25), .5, .2, edge=(.42, .43, .43), wear=.8, bump=.08, size=.3)
    WHITE = look("white", (.42, .41, .36), (.60, .58, .52), .6, size=.3, bump=.04)
    RED_ = look("red2", (.20, .022, .012), (.34, .045, .025), .5, size=.3, bump=.04)
    YEL = look("yellow", (.40, .28, .03), (.60, .44, .06), .5, size=.3, bump=.04)
    BLUE = look("enamel", (.008, .024, .070), (.022, .058, .150), .34, .1, under=(.05, .05, .055), chips=.12, edge=(.30, .32, .35), wear=.7, bump=.06, size=.5)
    CASTI = look("castiron", (.022, .026, .032), (.062, .070, .082), .5, .4, edge=(.24, .25, .27), wear=.9, bump=.18, size=.4)
    FAN = look("fan", (.060, .105, .085), (.150, .235, .195), .45, .1, under=(.07, .06, .05), chips=.15, edge=(.33, .38, .34), wear=.9, bump=.08, size=.4)
    BLADE = look("blade", (.022, .034, .038), (.060, .082, .090), .4, .3, edge=(.22, .25, .26), wear=.8, bump=.06, size=.4)
    PAPER = look("paper", (.21, .115, .035), (.50, .335, .125), .85, edge=(.60, .46, .24), wear=.9, bump=.12, size=.7, blot=1.6)
    SHEETS = look("sheets", (.34, .30, .21), (.48, .43, .31), .9, bump=.05, size=.4)
    CAN = look("can", (.012, .060, .220), (.024, .105, .330), .3, .5, edge=(.5, .5, .5), wear=.4, bump=.03, size=.2)
    CORD = look("cord", (.012, .010, .009), (.035, .030, .026), .85, bump=.3, size=.2)
    BULB = look("bulb", (.85, .80, .66), (.95, .92, .82), .4, dirt=0, wear=0, bump=0)
    Z = 2.745                                                          # столешница

    # радиоприёмник: длинной стороной вглубь, лицом к середине стола
    with at("Receiver", (-3.75, 2.35, Z), (0, 0, math.radians(68))):    # местный -Y = лицо
        bx((0, .02, .66), (2.0, .5, 1.28), BLK, bevel=.05); bx((0, -.23, .66), (1.96, .06, 1.24), TEAK, bevel=.03); bx((0, 0, 1.31), (1.98, .52, .05), TEAK, bevel=.02)
        bx((-.42, -.265, .62), (1.02, .03, 1.02), GRILL, bevel=.01)
        for i in range(24): bx((-.9 + i * .042, -.285, .62), (.018, .02, .94), BLK, bevel=.002)
        bx((.12, -.27, 1.12), (.03, .03, .2), SIL, bevel=.005); bx((.54, -.265, 1.05), (.78, .03, .32), BLK, bevel=.01)
        for i in range(3): bx((.54, -.283, .96 + i * .085), (.68, .008, .012), WHITE, bevel=.001)
        for i in range(11): bx((.22 + i * .064, -.284, 1.02), (.008, .008, .05), WHITE, bevel=.001)
        bx((.66, -.287, 1.05), (.014, .01, .27), RED_, bevel=.001)
        for r in range(2):
            for i in range(5): bx((.24 + i * .15, -.27, .78 - r * .13), (.1, .06, .08), SIL if (i + r) % 4 else BLK, bevel=.01)
        for x, z, r in ((.3, .38, .1), (.55, .38, .1), (.8, .38, .1), (.42, .17, .05), (.68, .17, .05)): turned((x, -.25, z), (x, -.4, z), ((0, r), (.75, r), (1, r * .82)), SIL, 18); turned((x, -.4, z), (x, -.41, z), ((0, r * .6), (1, r * .6)), BLK, 14)
        for x in (-.9, .9): bx((x, .02, 1.42), (.07, .14, .3), SIL, bevel=.015)
        bx((0, .02, 1.6), (1.9, .15, .1), BLK, bevel=.03)
        for i in range(6): bx((-1.005, .02, .3 + i * .12), (.02, .34, .05), BLK, bevel=.005)
    # ноутбук: крышкой к покупателю
    with at("Laptop", (-1.75, 3.35, Z), (0, 0, math.radians(207))):     # местный -Y = сторона хозяина
        bx((0, 0, .06), (1.75, 1.25, .1), DARK, bevel=.03); bx((0, -.02, .115), (1.66, 1.16, .02), SIL, bevel=.008); bx((0, .16, .128), (1.5, .62, .012), KEYS, bevel=.004)
        for r in range(5):
            for i in range(14): bx((-.7 + i * .1077, .40 - r * .12, .14), (.088, .1, .02), BLK, bevel=.005)
        bx((0, -.38, .128), (.46, .28, .008), GRILL, bevel=.003); bx((0, -.56, .128), (.4, .05, .01), SIL, bevel=.003)
        bx((-.6, .66, .1), (.3, .08, .09), BLK, bevel=.02); bx((.6, .66, .1), (.3, .08, .09), BLK, bevel=.02)
        L = Matrix.Rotation(math.radians(-17), 4, "X"); n0 = len(PARTS["Laptop"])
        bx((0, 0, .62), (1.75, .07, 1.2), DARK, bevel=.03); bx((0, -.037, .62), (1.58, .012, 1.03), KEYS, bevel=.004); bx((0, .038, .72), (.24, .006, .05), SIL, bevel=.002)
        for o in PARTS["Laptop"][n0:]: o.matrix_world = Matrix.Translation((0, .66, .1)) @ L @ o.matrix_world
    with at("LaptopScreen", (-1.75, 3.35, Z), (0, 0, math.radians(207))):
        o = bx((0, -.045, .62), (1.5, .004, .95), WHITE, bevel=0); o.matrix_world = Matrix.Translation((0, .66, .1)) @ Matrix.Rotation(math.radians(-17), 4, "X") @ o.matrix_world
    # папка со старой бумагой
    with at("Folder", (.35, 2.75, Z), (0, 0, math.radians(13))):
        bx((0, 0, .02), (1.75, 2.3, .035), SHEETS, (0, 0, .015), .005); bx((0, 0, .05), (1.72, 2.26, .02), SHEETS, (0, 0, -.01), .004); bx((0, 0, .075), (1.78, 2.34, .022), PAPER, bevel=.006)
    # армейская радиостанция: панель к покупателю и влево
    with at("ArmyRadio", (2.55, 3.75, Z), (0, 0, math.radians(-38))):
        bx((0, .1, .5), (1.45, 1.55, .86), KHAKI, bevel=.05); bx((0, -.69, .5), (1.5, .1, .92), KHAKI, bevel=.03); bx((0, -.745, .5), (1.36, .05, .78), PANEL, bevel=.02)
        for q in (-1, 1):
            for z in (.2, .8): turned((q * .62, -.77, z), (q * .62, -.8, z), ((0, .035), (1, .025)), SIL, 8)
            bx((q * .74, .1, .5), (.03, 1.0, .5), KHAKI, bevel=.015); bx((q * .75, .1, .5), (.05, .1, .7), KHAKI, bevel=.02)
            tq = [(q * .3 - .16, -.8, .5), (q * .3 - .16, -.95, .5), (q * .3 + .16, -.95, .5), (q * .3 + .16, -.8, .5)]
        turned((0, -.77, .52), (0, -.8, .52), ((0, .24), (1, .235)), SIL, 28); turned((0, -.8, .52), (0, -.815, .52), ((0, .2), (1, .2)), WHITE, 26); bx((.03, -.82, .55), (.012, .008, .16), RED_, (0, .5, 0), .001); turned((0, -.815, .52), (0, -.87, .52), ((0, .07), (1, .06)), BLK, 16)
        for x, z, r in ((-.45, .7, .09), (-.45, .4, .09), (.45, .7, .09), (.45, .4, .09), (-.2, .2, .055), (.2, .2, .055)): turned((x, -.77, z), (x, -.79, z), ((0, r * 1.5), (1, r * 1.45)), SIL, 18); turned((x, -.79, z), (x, -.9, z), ((0, r), (.8, r), (1, r * .8)), BLK, 14); bx((x, -.905, z + r * .5), (.012, .01, r), WHITE, bevel=.001)
        for i in range(5): cy((-.5 + i * .09, -.77, .86), (-.5 + i * .09, -.86, .88), .016, SIL, 6)
        for i in range(4): bx((.26 + i * .1, -.778, .86), (.06, .02, .035), WHITE if i % 2 else RED_, bevel=.003)
        for q in (-.62, .62): turned((q, -.77, .3), (q, -.86, .3), ((0, .06), (.5, .06), (.55, .045), (1, .045)), SIL, 12)
        turned((.25, .25, .93), (.25, .25, 1.06), ((0, .32), (.35, .32), (.4, .24), (.8, .24), (1, .16)), KHAKI, 26); turned((.25, .25, 1.05), (.25, .25, 1.12), ((0, .1), (1, .09)), BLK, 14)
        bx((-.35, .2, .945), (.5, .9, .03), KHAKI, bevel=.01)
        cy((.62, .75, .9), (.62, .75, 1.1), .05, SIL, 10); cy((.62, .75, 1.1), (.58, .8, 2.1), .022, SIL, 8); cy((.58, .8, 2.1), (.5, .88, 3.7), .012, SIL, 6)
        for x in (-.6, .6):
            for y in (-.5, .75): cy((x, y, 0), (x, y, .08), .06, BLK, 8)
    # настольная лампа: чугунная лапа, дуга, синий колпак светит на стол
    with at("Lamp", (3.95, 2.1, Z), (0, 0, math.radians(8))):
        skin([[Vector((-.95, -.08, 0)), Vector((-.95, .08, 0)), Vector((-.93, .07, .06)), Vector((-.93, -.07, .06))], [Vector((-.35, -.3, 0)), Vector((-.35, .3, 0)), Vector((-.35, .26, .12)), Vector((-.35, -.26, .12))], [Vector((.35, -.42, 0)), Vector((.35, .42, 0)), Vector((.33, .32, .2)), Vector((.33, -.32, .2))], [Vector((.55, -.3, 0)), Vector((.55, .3, 0)), Vector((.5, .22, .24)), Vector((.5, -.22, .24))]], CASTI).modifiers.new("b", "BEVEL").width = .02
        P = curve([(.28, 0, .1), (.55, 0, .45), (.72, 0, .95), (.70, 0, 1.45), (.48, 0, 1.85), (.2, 0, 2.02)], 5); rows = []
        for i, p in enumerate(P):
            t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); s = Vector((0, 1, 0)); u = t.cross(s); f = i / (len(P) - 1); w, h = .20 - .07 * f, .115 - .045 * f
            rows.append([p + s * (w * math.cos(k * math.pi / 5)) + u * (h * math.sin(k * math.pi / 5)) for k in range(10)])
        skin(rows, CASTI); bx((-.55, 0, .1), (.14, .1, .05), SIL, bevel=.01)
        a, b = Vector((.28, 0, 2.32)), Vector((-.62, -.05, 1.62)); g = lambda t: a + (b - a) * t
        turned(a, b, ((-.02, .14), (0, .21), (.16, .23), (.17, .20), (.21, .20), (.22, .23), (.26, .23), (.27, .2), (.33, .2), (.36, .27)), CASTI, 28)
        for k in range(4): turned(g(-.03 - k * .001), g(-.045), ((0, .17 - k * .045), (1, .15 - k * .045)), BLK if k % 2 else CASTI, 22)
        turned(a, b, ((.34, .25), (.36, .30), (.55, .40), (.97, .50), (1, .51), (1, .48), (.97, .47), (.56, .37), (.4, .25)), BLUE, 32); cy(tuple(g(.3) + Vector((0, -.2, 0))), tuple(g(.3) + Vector((0, .2, 0))), .07, CASTI, 12)
    with at("LampGlow", (3.95, 2.1, Z), (0, 0, math.radians(8))): turned(a + (b - a) * .5, a + (b - a) * .86, ((0, .08), (.3, .16), (.7, .19), (.9, .13), (1, .03)), BULB, 20)
    # вентилятор на картотеке: дует к столу
    FP, FR = (-4.35, 6.55, 5.49), (0, 0, math.radians(38))             # местный -Y = куда дует
    with at("FanBody", FP, FR):
        turned((0, .1, 0), (0, .1, .16), ((0, .52), (.35, .52), (.6, .44), (1, .3)), FAN, 30); skin([[Vector((sx * r, .1 + y0 + sy * r * .8, z)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z, r, y0 in ((.12, .22, 0), (.4, .13, .04), (.8, .09, .06), (1.05, .11, .02))], FAN).modifiers.new("b", "BEVEL").width = .03
        bx((0, -.32, .13), (.16, .1, .08), BLK, (.4, 0, 0)); cy((-.2, .1, 1.08), (.2, .1, 1.08), .09, FAN, 12)
        turned((0, .5, 1.22), (0, -.28, 1.22), ((0, .1), (.05, .2), (.2, .27), (.75, .27), (.9, .2), (1, .12)), FAN, 26)
        for i in range(9): t = i / 9 * 6.283; bx((math.cos(t) * .265, .12, 1.22 + math.sin(t) * .265), (.05, .34, .04), BLK, (0, -t, 0), .005)
        cy((0, -.28, 1.22), (0, -.42, 1.22), .04, SIL, 10); rod(curve([(0, .5, .1), (.3, .8, .05), (.6, .9, -.4), (.55, .95, -1.6)], 6), .025, CORD, 6)
    with at("FanBlades", FP, FR):
        turned((0, -.36, 1.22), (0, -.55, 1.22), ((0, .12), (.6, .13), (1, .06)), BLADE, 18)
        for k in range(4):
            t0 = k / 4 * 6.2832; bm = bmesh.new(); G = []
            for i in range(7):
                r = .1 + .72 * i / 6; w = (.16, .30, .42, .50, .52, .46, .26)[i]; tw = .75 - .35 * i / 6; ring_ = []
                for j in range(5):
                    q = (j / 4 - .5) * w; x, zz, y = r - abs(j / 4 - .5) * .06, q * math.cos(tw), q * math.sin(tw) + .05 * (1 - (j / 2 - 1) ** 2)
                    ring_.append((x * math.cos(t0) - zz * math.sin(t0), -.43 + y, 1.22 + x * math.sin(t0) + zz * math.cos(t0)))
                G.append(ring_)
            for dy in (0, .015):
                V = [[bm.verts.new((p[0], p[1] + dy, p[2])) for p in r] for r in G]
                for A, B in zip(V, V[1:]):
                    for j in range(4): bm.faces.new((A[j], A[j + 1], B[j + 1], B[j]) if dy else (A[j], B[j], B[j + 1], A[j + 1]))
            me = bpy.data.meshes.new("p"); bm.to_mesh(me); bm.free(); me.materials.append(BLADE); o = bpy.data.objects.new("p", me); sc.collection.objects.link(o); PARTS["FanBlades"].append(o)
    with at("Can", (-3.35, 6.1, 5.49), (0, 0, .6)):
        turned((0, 0, 0), (0, 0, .78), ((0, .13), (.05, .17), (.93, .17), (1, .135)), CAN, 24); turned((0, 0, .775), (0, 0, .785), ((0, .135), (1, .13)), SIL, 24); turned((0, 0, .27), (0, 0, .5), ((0, .1725), (1, .1725)), YEL, 24); turned((0, 0, .33), (0, 0, .44), ((0, .175), (1, .175)), RED_, 24); bx((0, .03, .795), (.05, .12, .01), SIL, bevel=.002)
    with at("Cord"):                                                   # провод по боковине ближнего шкафа
        rod(curve([(-5.6, 1.2, 6.25), (-5.3, 1.6, 6.6), (-4.95, 2.2, 6.35), (-4.82, 2.7, 5.3), (-4.83, 2.9, 4.2), (-4.82, 2.6, 3.3), (-4.8, 2.0, 2.95)], 7), .035, CORD, 7)
        rod(curve([(-5.0, .95, 6.1), (-4.86, .98, 5.0), (-4.85, 1.02, 3.8), (-4.86, 1.0, 2.9)], 6), .04, CORD, 7)
    with at("StoreLamp", (3.1, 13.6, 2.8), (0, 0, .5)):
        turned((0, 0, 0), (0, 0, .1), ((0, .3), (.6, .3), (1, .24)), BLK, 20); rod(curve([(0, 0, .08), (.12, 0, .6), (.02, 0, 1.15)], 6), .03, BLK, 8)
        turned((.05, 0, 1.3), (-.45, 0, .95), ((0, .06), (.2, .12), (.5, .2), (1, .34), (.97, .31), (.5, .17)), BLK, 22)
    with at("StoreGlow", (3.1, 13.6, 2.8), (0, 0, .5)): turned((-.18, 0, 1.14), (-.42, 0, .97), ((0, .1), (.6, .2), (1, .1)), BULB, 14)
    MUG = look("mug", (.27, .26, .22), (.18, .17, .14), .45, chips=.25, dirt=.9)
    with at("Mug", (-1.95, 4.5, Z), (0, 0, 2.3)):                       # кружка за ноутбуком, не под рукой
        turned((0, 0, 0), (0, 0, .42), ((0, .16), (.05, .18), (1, .19), (1, .165), (.12, .15)), MUG, 22); rod([Vector((.18 + math.sin(i / 8 * math.pi) * .13, 0, .1 + .24 * i / 8)) for i in range(9)], .025, MUG, 6)
    with at("Ashtray", (1.18, 4.6, Z)):
        turned((0, 0, 0), (0, 0, .1), ((0, .2), (.2, .26), (1, .3), (.8, .25), (.3, .2)), SIL, 22)
        for i in range(4): t = i * 1.7; cy((math.cos(t) * .08, math.sin(t) * .1, .05), (math.cos(t) * .27, math.sin(t) * .27, .13), .022, WHITE, 6)

# ================================================================ сетка-рабица и плёнка на стекле
if PART == "alpha":
    n = 512; yy, xx = np.mgrid[0:n, 0:n] / n; best = np.full((n, n), 9.0)          # шестиугольники: сторона плитки — 2 x 2/√3 ячейки, натяжение поправлено в UV
    cells = [(i + (.5 if j % 2 else 0), j * .8660254) for j in range(-1, 6) for i in range(-1, 5)]; X, Y = xx * 3, yy * 4 * .8660254; D = []
    for cx, cy_ in cells: D.append(np.hypot(X - cx, Y - cy_))
    D = np.sort(np.stack(D), 0); edge_ = (D[1] - D[0]) / 2; line = 1 - smooth(edge_, .040, .062)
    h = np.clip(1 - (edge_ / .05) ** 2, 0, 1); col = mix(np.ones((n, n, 3)) * rgb(96, 98, 94), np.ones((n, n, 3)) * rgb(86, 60, 42), smooth(noise(n, n, 5, 4), .5, .75)) * (.55 + .5 * h)[..., None]
    c = save("den_mesh_c", np.dstack([col, line])); nm = save("den_mesh_n", normal_map(h, 1.5), False)
    st = noise(n, n, 22, 9, 5, .6, stretch=(14, 1)); fog = noise(n, n, 4, 3, 5); alpha = np.clip(.10 + .55 * smooth(st, .55, .95) + .22 * smooth(fog, .45, .8) + .5 * smooth(1 - yy, .82, 1.0) * st, 0, .8)
    f = save("den_film_c", np.dstack([np.ones((n, n, 3)) * rgb(168, 178, 184), alpha]))
    WIRE, FILM = material("wire", c, nm, roughness=.5, metallic=.4), material("film", f, roughness=.25)
    for m_ in (WIRE, FILM): m_.blend_method = "BLEND"
    for m_ in (WIRE, FILM):
        nt = m_.node_tree; im = next(q for q in nt.nodes if q.type == "TEX_IMAGE" and q.image in (c, f)); nt.links.new(im.outputs["Alpha"], next(q for q in nt.nodes if q.type == "BSDF_PRINCIPLED").inputs["Alpha"])
    def sheet(name, mat, quads, cell=None):
        me = Mesh()
        for p, u, v in quads:
            p, u, v = Vector(p), Vector(u), Vector(v); q = [p, p + u, p + u + v, p + v]; k = (u.length / cell / 3, v.length / cell / 4 / .8660254) if cell else (1, 1); uv = [(0, 0), (k[0], 0), (k[0], k[1]), (0, k[1])]
            me.face(q, uv); me.face([w + u.cross(v).normalized() * .004 for w in q[::-1]], uv[::-1])
        return me.build(name, mat, merge=False, smooth_shade=False)
    a, b = Vector((3.42, 9.05, 0)), Vector((4.75, 6.75, 0)); d = b - a
    obs = [sheet("Wire", WIRE, [((-6.8, 9.2, .3), (7.05, 0, 0), (0, 0, 6.1)), (a + Vector((0, 0, .3)), d, (0, 0, 5.75))], .125),
           sheet("Film", FILM, [((5.42, 7.0, 2.1), (0, -1.95, 0), (0, 0, 3.95)), ((5.42, 4.85, 2.1), (0, -1.95, 0), (0, 0, 3.95))])]
    centers("den_alpha", obs); export("den_alpha", obs); sys.exit()

# ================================================================ своды и стены: материалы мира
if PART == "shell":
    VOID = bpy.data.materials.new("void"); obs = []; n = 28
    def vault(m, a, spring, top, y0, y1, seg):
        P = [(-a, 0)] + [(-a * math.cos(i / n * math.pi), spring + (top - spring) * math.sin(i / n * math.pi) ** .92) for i in range(n + 1)] + [(a, 0)]
        for j in range(seg):
            p, q = y0 + (y1 - y0) * j / seg, y0 + (y1 - y0) * (j + 1) / seg
            for (xa, za), (xb, zb) in zip(P, P[1:]): m.face([(xa, p, za), (xa, q, za), (xb, q, zb), (xb, p, zb)], [(0, 0)] * 4)
        return P
    m = Mesh(); A = vault(m, 7.0, 4.9, 8.62, .45, 9.35, 3); B = vault(m, 6.1, 4.6, 8.05, 9.35, 14.75, 2)
    for (p, q), (r, s) in zip(zip(A, A[1:]), zip(B, B[1:])): m.face([(p[0], 9.35, p[1]), (r[0], 9.35, r[1]), (s[0], 9.35, s[1]), (q[0], 9.35, q[1])], [(0, 0)] * 4)
    m.face([(x, 14.75, z) for x, z in B], [(0, 0)] * len(B)); o = m.build("Vault", VOID); obs.append(o)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.shade_smooth_by_angle(angle=.6)
    centers("den_shell", obs); export("den_shell", obs, "NONE"); sys.exit()

if PART in ("wood", "metal", "props"):
    joined, final = bake_all("den_%s_" % PART, SIZE, spread=0, margin=.0012, rotate=False if PART == "wood" else True)
    for o in joined: o.data.materials.clear(); o.data.materials.append(final)
    for o in joined: print("TRIS", o.name, tris(o))
    centers("den_" + PART, joined); export("den_" + PART, joined, "JPEG")
    if len(ARGS) > 2: pass                                             # "x" третьим словом: без рендера
    elif PART == "props": preview("den_props", [o for o in joined if o.name not in ("FanBody", "FanBlades", "Can", "Cord", "StoreLamp", "StoreGlow")], (1500, 850), target=(0, 3, 3.3), dist=9, yaw=0, pitch=28)
    else: preview("den_" + PART, joined, (1500, 850), target=(0, 5, 3.6), dist=15, yaw=0, pitch=12)
