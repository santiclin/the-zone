"""Грузовик смерти: ЗИЛ-130 с бортовым кузовом и дугами без тента. Метры, перед смотрит в +Y, передняя ось в начале координат.
При экспорте умножается на S (студы). Одна карта краски, ржавчины и грязи на все детали.

Запуск: blender -b --factory-startup --python scripts/blender/truck.py [-- draft]
-> art/out/truck.glb, truck_centers.txt"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
import gunlib
from gunlib import *
DRAFT = "draft" in sys.argv
S = 3.4
rng = random.Random(9941)


# ---------------------------------------------------------------- старая краска: сколы по кромкам, ржавые пятна и потёки, грязь снизу
def old(name, base, rust=.5, mud=1.0, rough=.42, metal=0.0, fade=.25):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N, L = nt.nodes, nt.links; N.clear()
    def node(t, **k):
        n = N.new(t)
        for a, b in k.items(): setattr(n, a, b)
        return n
    def M(op, a, b=None, clamp=True):
        n = node("ShaderNodeMath", operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b)):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L.new(v, n.inputs[i])
        return n.outputs[0]
    co = node("ShaderNodeTexCoord").outputs["Object"]
    def noise_(scale, detail=6, stretch=None):
        n = node("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail; v = co
        if stretch: mp = node("ShaderNodeMapping"); mp.inputs["Scale"].default_value = stretch; L.new(v, mp.inputs[0]); v = mp.outputs[0]
        L.new(v, n.inputs["Vector"]); return n.outputs[0]
    def step(v, lo, hi): return M("DIVIDE", M("SUBTRACT", v, lo, False), hi - lo)
    def ao(inside, dist): n = node("ShaderNodeAmbientOcclusion", inside=inside, samples=16); n.inputs["Distance"].default_value = dist; return n.outputs["AO"]
    def lerp(t, a, b):
        n = node("ShaderNodeMix", data_type="RGBA"); L.new(t, n.inputs[0])
        for i, v in ((6, a), (7, b)):
            if isinstance(v, tuple): n.inputs[i].default_value = (*v, 1)
            else: L.new(v, n.inputs[i])
        return n.outputs[2]
    sep = node("ShaderNodeSeparateXYZ"); L.new(co, sep.inputs[0]); z = sep.outputs[2]
    soft = node("ShaderNodeBevel", samples=12); soft.inputs["Radius"].default_value = .018
    geo = node("ShaderNodeNewGeometry"); dot = node("ShaderNodeVectorMath", operation="DOT_PRODUCT"); L.new(soft.outputs[0], dot.inputs[0]); L.new(geo.outputs["Normal"], dot.inputs[1])
    edge = M("MULTIPLY", M("SUBTRACT", 1.0, dot.outputs["Value"]), 7)
    seam = M("MULTIPLY", M("SUBTRACT", 1.0, ao(False, .06)), 1.4)
    big, mid, fine = noise_(2.2, 9), noise_(9, 8), noise_(38, 5)
    blot = step(M("ADD", M("MULTIPLY", big, .55), M("MULTIPLY", mid, .45), False), .66 - .22 * rust, .72 - .2 * rust)
    chips = M("MULTIPLY", edge, step(mid, .56 - .2 * rust, .62 - .1 * rust))
    crust = M("MULTIPLY", seam, step(mid, .42, .6))
    streak = M("MULTIPLY", step(noise_(7, 6, (3.2, 3.2, .22)), .60 - .10 * rust, .74), .55)                 # потёки вниз
    r = M("MULTIPLY", M("ADD", M("ADD", M("MULTIPLY", blot, step(fine, .3, .5)), chips), M("MULTIPLY", crust, .7)), min(1, rust * 2.2))
    tint = M("MULTIPLY", streak, min(1, rust * 1.6))
    pale = node("ShaderNodeVectorMath", operation="SCALE"); pale.inputs[0].default_value = base; L.new(M("ADD", M("MULTIPLY", big, .55), .70, False), pale.inputs["Scale"])
    c = lerp(M("MULTIPLY", step(noise_(4, 7), .45, .7), fade), pale.outputs[0], tuple(b * .55 + .16 for b in base))                        # выгорело пятнами
    c = lerp(M("MULTIPLY", step(fine, .52, .8), .35), c, tuple(b * .45 for b in base))
    c = lerp(tint, c, (.15, .065, .028))
    rusty = lerp(step(fine, .3, .7), (.055, .022, .012), (.23, .095, .036)); c = lerp(r, c, rusty)
    dirt = M("MULTIPLY", M("ADD", M("MULTIPLY", step(M("ADD", z, M("MULTIPLY", mid, .5), False), 1.45, .72), .95), M("MULTIPLY", seam, .55)), mud)
    c = lerp(M("MULTIPLY", dirt, step(mid, .25, .55)), c, (.040, .031, .022))
    ro = M("ADD", M("ADD", rough, M("MULTIPLY", r, .32)), M("ADD", M("MULTIPLY", dirt, .18), M("MULTIPLY", M("SUBTRACT", fine, .5, False), .16, False), False), False)
    me = M("MULTIPLY", M("SUBTRACT", 1.0, M("ADD", r, dirt)), metal)
    bump = node("ShaderNodeBump"); bump.inputs["Strength"].default_value = .5; bump.inputs["Distance"].default_value = .006
    L.new(M("ADD", M("MULTIPLY", r, M("ADD", fine, .4), False), M("MULTIPLY", noise_(1.6, 3), .9), False), bump.inputs["Height"])      # лёгкие вмятины и рыхлая ржавчина
    bev = node("ShaderNodeBevel", samples=8); bev.inputs["Radius"].default_value = .008; L.new(bev.outputs[0], bump.inputs["Normal"])
    b = node("ShaderNodeBsdfPrincipled"); L.new(c, b.inputs["Base Color"]); L.new(ro, b.inputs["Roughness"]); L.new(me, b.inputs["Metallic"]); L.new(bump.outputs[0], b.inputs["Normal"])
    e = node("ShaderNodeEmission"); o = node("ShaderNodeOutputMaterial"); L.new(b.outputs[0], o.inputs[0]); t = node("ShaderNodeTexImage"); t.name = "Target"; N.active = t
    m["sockets"] = 1; SOCK[name] = {"color": c, "rough": ro, "metal": me, "bsdf": b.outputs[0], "emit": e, "out": o, "target": t}
    return m


BLUE = old("blue", (.235, .315, .355), .52)
CREAM = old("cream", (.50, .46, .36), .5, .8)
GREEN = old("green", (.135, .175, .115), .55)
FRAME = old("frame", (.030, .030, .031), .75, 1.0, .6)
BUMP = old("bumpr", (.050, .046, .055), .45, .8, .38, .6)
RUST = old("rusty", (.10, .055, .035), 1.0, .7, .6)
CHROME = old("chrome", (.42, .42, .40), .35, .3, .24, 1.0, 0)
TYRE = old("tyre", (.016, .016, .016), 0, 1.0, .62, 0, 0)
INNER = old("inner", (.060, .066, .066), .3, .2, .6)
RIM = old("rim", (.20, .19, .17), .8, .45, .45)
SEAT = old("seat", (.045, .030, .022), 0, .2, .7)
PLATE = old("plate", (.62, .62, .58), .22, .6, .4, 0, 0)
INK = old("ink", (.012, .012, .012), 0, .3, .5, 0, 0)
LETTER = old("letter", (.23, .05, .04), .2, .3, .4, 0, 0)
AMBER = old("amber", (.55, .20, .02), 0, .3, .2, 0, 0)
GLASS = old("glass", (.30, .34, .34), 0, 0, .1, 0, 0)
GLOW = ("Glass", "Lens", "Tail", "Gauge")


def ex_x(pts, x0, x1, mat, bevel=0.0, seg=2):
    """Профиль (y, z), выдавленный вдоль X."""
    bm = bmesh.new(); A = [bm.verts.new((x0, y, z)) for y, z in pts]; B = [bm.verts.new((x1, y, z)) for y, z in pts]; n = len(pts)
    for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    bm.faces.new(A); bm.faces.new(B); return put(bm, mat, bevel, seg)


def ex_z(pts, z0, z1, mat, bevel=0.0, seg=2):
    bm = bmesh.new(); A = [bm.verts.new((x, y, z0)) for x, y in pts]; B = [bm.verts.new((x, y, z1)) for x, y in pts]; n = len(pts)
    for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    bm.faces.new(A); bm.faces.new(B); return put(bm, mat, bevel, seg)


def later(o, tools):
    """Вырез после фаски: кромка выреза остаётся ровной."""
    for t in tools:
        CUR_().remove(t); t.hide_render = True
        b = o.modifiers.new("c", "BOOLEAN"); b.operation = "DIFFERENCE"; b.object = t; b.solver = "EXACT"
    return o


def CUR_(): return gunlib.CUR
def cyl(a, b, r, mat, n=16): return rod([a, b], r, mat, n)
def rect(cx, cz, w, h, r, n=6): return [(x + cx, z + cz) for x, z in outline(w, h, r, n)]
def text(s, h, mat, at, rot=(math.pi / 2, 0, math.pi), depth=.006, wide=1.0):
    cu = bpy.data.curves.new("t", "FONT"); cu.body = s; cu.size = h * 1.4; cu.extrude = depth; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.resolution_u = 2
    cu.font = bpy.data.fonts.load(os.path.join(ROOT, "art", "promo", "title.ttf"), check_existing=True)
    o = bpy.data.objects.new("t", cu); sc.collection.objects.link(o); o.scale = (wide, 1, 1); o.rotation_euler = rot; o.location = at; bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); me.transform(o.matrix_world); bm = bmesh.new(); bm.from_mesh(me); bpy.data.objects.remove(o); return put(bm, mat)


# ================================================================ кабина
begin("Cab")
def plan(w, yf, yb, rf=.20, rb=.10, bow=.05, n=8):
    P = []
    def arc(cx, cy, r, a0, a1):
        for i in range(n + 1): a = math.radians(a0 + (a1 - a0) * i / n); P.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    arc(w - rf, yf - rf, rf, 0, 90)
    for i in range(1, 6): t = 1 - 2 * i / 6; P.append((t * (w - rf), yf + bow * (1 - t * t)))
    arc(-w + rf, yf - rf, rf, 90, 180); arc(-w + rb, yb + rb, rb, 180, 270); arc(w - rb, yb + rb, rb, 270, 360); return P
LEVEL = [(.80, .99, -.50, -1.72), (.84, 1.03, -.49, -1.74), (1.10, 1.065, -.48, -1.75), (1.45, 1.075, -.48, -1.75), (1.64, 1.065, -.48, -1.75), (1.70, 1.045, -.49, -1.74), (1.95, 1.005, -.565, -1.73),
         (2.22, .955, -.65, -1.71), (2.30, .93, -.69, -1.70), (2.36, .88, -.75, -1.67), (2.405, .78, -.86, -1.58), (2.425, .58, -1.02, -1.42)]
def cab(d, mat, lo=0, hi=99):
    return skin([[(x, y, z + (0 if z < 2 else -d * .8) + (d if i == 0 else 0)) for x, y in plan(w - d, yf - d, yb + d)] for i, (z, w, yf, yb) in enumerate(LEVEL)], mat)
shell = cab(0, BLUE)
hollow = cab(.035, INNER)
WS = rect(0, 1.965, 1.70, .47, .11)
front = extrude(WS, -.98, -.30, INNER, bevel=0)
def soft_poly(pts, rad, n=5):
    """Многоугольник со скруглёнными углами и частыми точками вдоль сторон."""
    P = [Vector((*p, 0)) for p in pts]; out = []
    for i, p in enumerate(P):
        a, b = P[i - 1], P[(i + 1) % len(P)]; da, db = (a - p).normalized(), (b - p).normalized(); q = min(rad, (a - p).length * .45, (b - p).length * .45); s_, e_ = p + da * q, p + db * q
        for k in range(n + 1): t = k / n; out.append(s_ * (1 - t) ** 2 + p * 2 * t * (1 - t) + e_ * t * t)
        c, d_ = P[(i + 1) % len(P)], P[(i + 2) % len(P)]; q2 = min(rad, (c - p).length * .45, (d_ - c).length * .45); f_ = c + (p - c).normalized() * q2
        for k in range(1, 5): out.append(e_.lerp(f_, k / 5))
    return [(v.x, v.y) for v in out]
SIDE = soft_poly([(-.70, 1.735), (-1.50, 1.735), (-1.50, 2.20), (-.84, 2.20)], .09)
side = ex_x(SIDE, -1.4, 1.4, INNER)
back = extrude(rect(0, 1.97, 1.0, .34, .07), -1.95, -1.55, INNER, bevel=0)
DOOR = soft_poly([(-.62, .90), (-1.60, .90), (-1.60, 2.285), (-.765, 2.285), (-.62, 1.72)], .10)
def ring_yz(pts, x0, x1, t):
    cy = sum(p[0] for p in pts) / len(pts); cz = sum(p[1] for p in pts) / len(pts)
    inn = [(cy + (y - cy) * (1 - t / .45), cz + (z - cz) * (1 - t / .7)) for y, z in pts]
    bm = bmesh.new(); R = [[bm.verts.new((x, y, z)) for y, z in q] for x in (x0, x1) for q in (pts, inn)]; n = len(pts)
    for k in range(n):
        j = (k + 1) % n; a, b, c, d = R
        for q in ((a[k], a[j], c[j], c[k]), (b[k], b[j], d[j], d[k]), (a[k], a[j], b[j], b[k]), (c[k], c[j], d[j], d[k])): bm.faces.new(q)
    return put(bm, INNER)
later(shell, [hollow, front, side, back, *[ring_yz(DOOR, s * .985 if s > 0 else -1.2, 1.2 if s > 0 else -.985, .011) for s in ()]])
# стёкла: та же оболочка чуть внутри, оставлены только проёмы
begin("Glass")
def pane(tool):
    o = cab(.014, GLASS); h = cab(.024, GLASS); CUR_().remove(tool) if tool in CUR_() else None; later(o, [h]); b = o.modifiers.new("i", "BOOLEAN"); b.operation = "INTERSECT"; b.object = tool; b.solver = "EXACT"; tool.hide_render = True
pane(extrude(rect(0, 1.965, 1.72, .49, .12), -.98, -.30, GLASS, bevel=0)); pane(ex_x([(y * 1.0, z) for y, z in SIDE], -1.4, 1.4, GLASS)); pane(extrude(rect(0, 1.97, 1.02, .36, .07), -1.95, -1.55, GLASS, bevel=0))
begin("Cab")
def on_cab(z):   # полуширина, перед и зад кабины на высоте z
    for a, b in zip(LEVEL, LEVEL[1:]):
        if a[0] <= z <= b[0]: t = (z - a[0]) / (b[0] - a[0]); return [p + (q - p) * t for p, q in zip(a[1:], b[1:])]
def seal(pts2, place, r=.013, mat=TYRE): P = [place(*p) for p in pts2]; rod(P + [P[0]], r, mat, 6)
seal(WS, lambda x, z: (x, on_cab(z)[1] + .05 * (1 - (x / .85) ** 2) + .004 - (.03 if abs(x) > .78 else 0), z), .017)
for s in (-1, 1):
    seal(SIDE, lambda y, z: (s * (on_cab(z)[0] + .002), y, z), .014)
    rod([(s * (on_cab(z)[0] + .0015), y, z) for y, z in DOOR + DOOR[:1]], .0065, INK, 5)
    cyl((s * 1.0, -.99, 1.72), (s * .955, -1.0, 2.22), .014, BLUE, 8)                                                   # форточка
    box((s * 1.092, -1.40, 1.50), (.022, .15, .026), CHROME, .008); cyl((s * 1.07, -1.35, 1.50), (s * 1.095, -1.35, 1.50), .012, CHROME, 8)
    for z in (1.12, 1.98): box((s * (on_cab(z)[0] + .006), -.64, z), (.025, .05, .10), BLUE, .008)                       # петли
    rod([(s * (on_cab(1.58)[0] - .01), y, 1.585 + (.012 if .0 else 0)) for y in (-.52, -1.0, -1.70)], .010, BLUE, 6)     # выштамповка
    # зеркало: дуга и лопух
    rod(curve([(s * .93, -.74, 2.20), (s * 1.18, -.46, 2.17), (s * 1.30, -.36, 2.05), (s * 1.30, -.36, 1.78), (s * 1.20, -.46, 1.66), (s * 1.03, -.70, 1.62)], 4), .011, FRAME, 7)
    o = box((s * 1.33, -.388, 1.93), (.17, .035, .30), CREAM if s > 0 else BLUE, .014); box((s * 1.33, -.408, 1.93), (.145, .006, .27), CHROME, .003)
rod([(x, -1.735, 2.30) for x in (-.8, .8)], .012, BLUE, 6)
for x in (-.36, 0, .36): box((x, -.80, 2.405), (.085, .07, .05), AMBER, .016)                                          # фонари автопоезда
rod(curve([(-.88, -.70, 2.335), (-.4, -.665, 2.352), (.4, -.665, 2.352), (.88, -.70, 2.335)], 4), .017, BLUE, 7)         # козырёк
# салон
box((0, -.74, 1.56), (1.96, .30, .20), INNER, .04); box((-.42, -.86, 1.66), (.42, .10, .11), INK, .02)
box((0, -1.36, 1.10), (1.80, .50, .18), SEAT, .05); box((0, -1.60, 1.48), (1.80, .13, .62), SEAT, .05, ("X", .12)); box((0, -1.10, .83), (1.9, 1.15, .05), FRAME, .01)
cyl((-.42, -.72, 1.36), (-.42, -.985, 1.66), .02, INK, 10)
SW = Matrix.Rotation(math.radians(-42), 3, "X"); hub = Vector((-.42, -.985, 1.66))
rod([hub + SW @ Vector((math.cos(a) * .215, math.sin(a) * .215, 0)) for a in (math.tau * i / 28 for i in range(29))], .014, INK, 8)
for a in (0, math.pi): cyl(hub, hub + SW @ Vector((math.cos(a) * .21, math.sin(a) * .21, 0)), .010, INK, 6)
rod([(0, -.86, .84), (.02, -.98, 1.16), (.03, -1.0, 1.30)], .010, INK, 6); lathe([(-.03, .005), (-.015, .024), (.01, .026), (.03, .008)], INK, (.03, -1.0, 1.32), "Z", 12)
begin("Gauge")
for x, r in ((-.52, .042), (-.42, .034), (-.33, .042)): lathe([(-.003, r), (.003, r)], GLASS, (x, -.912, 1.665), "Y", 20)

# ================================================================ капот, крылья, облицовка
begin("Nose")
def hood(y):
    t = (.92 - y) / 1.47; return .53 + .25 * t ** .85, 1.455 + .235 * t
def hood_pt(y, a, d=0.0, e=3.4):
    w, top = hood(min(y, .92)); f = max(0, (y - .92) / .13); top -= .16 * f ** 2; w -= .03 * f; zb = 1.02
    c, s_ = math.cos(a), math.sin(a); return Vector((math.copysign(abs(c) ** (2 / e), c) * (w + d), y, zb + (top + d - zb) * abs(s_) ** (2 / e)))
ys = [1.05, 1.035, 1.0, .96, .92] + [.92 - 1.47 * i / 14 for i in range(1, 15)]
later(skin([[hood_pt(y, math.pi * i / 36) for i in range(37)] for y in ys], BLUE), [box((0, 1.0, 1.10), (1.5, .74, .56), INK, 0)])
rod([hood_pt(y, math.pi / 2, .004) for y in ys[1:]], .009, BLUE, 6)                                                    # ребро по середине
for s in (0, 1):
    a = .60 if s == 0 else math.pi - .60; rod([hood_pt(y, a, .001) for y in ys[2:]], .008, INK, 5)                       # разъём капота
    for i in range(6):                                                                                                    # жалюзи
        y = -.12 - i * .058; q = [hood_pt(y - .0 + .010 * k, .74 if s == 0 else math.pi - .74, .003) for k in (-1, 1)]; p0, p1 = hood_pt(y, .62 if s == 0 else math.pi - .62, .002), hood_pt(y + .03, .98 if s == 0 else math.pi - .98, .002)
        rod([p0, (p0 + p1) / 2 + Vector((0, 0, .008)), p1], .012, INK, 6); rod([p0 + Vector((0, .02, .004)), (p0 + p1) / 2 + Vector((0, .02, .014)), p1 + Vector((0, .02, .004))], .010, BLUE, 6)
text("ЗИЛ", .085, LETTER, (0, 1.012, 1.445), (math.radians(52), 0, math.pi), .010, 1.35)
FEND = [(.86, .84), (.88, 1.0), (.88, 1.30), (.85, 1.375), (.76, 1.405), (.5, 1.425), (.2, 1.425), (-.05, 1.395), (-.25, 1.32), (-.42, 1.19), (-.55, 1.02), (-.66, .84), (-.70, .70), (-.52, .70)]
FEND = [tuple(p)[:2] for p in curve([(*p, 0) for p in FEND], 3)]
for s in (-1, 1):
    f = ex_x(FEND, s * .50, s * 1.14, BLUE, .085, 5); c1 = ex_x([(math.cos(a) * .635, .53 + math.sin(a) * .635) for a in (math.tau * i / 48 for i in range(48))], s * .46, s * 1.3, INK)
    c2 = ex_x([(-.6, .2), (.62, .2), (.62, .72), (-.6, .72)], s * .46, s * 1.3, INK); later(f, [c1, c2])
    lip = [(s * 1.128, math.cos(a) * .640, .53 + math.sin(a) * .640) for a in (math.radians(29 + 133 * i / 32) for i in range(33))]; rod(lip, .016, BLUE, 7)
    box((s * 1.135, .66, 1.18), (.045, .11, .075), AMBER, .018)
    box((s * 1.10, -1.08, .66), (.26, 1.10, .035), FRAME, .01); box((s * .985, -1.08, .74), (.03, 1.10, .16), FRAME, .008)       # подножка
def nose_y(x): x = abs(x); return 1.055 - .03 * (x / .8) ** 2 if x < .8 else 1.025 - .15 * ((x - .8) / .35) ** 2.4
XS = [-1.15 + 2.30 * i / 48 for i in range(49)]
mask = ex_z([(x, nose_y(x)) for x in XS] + [(1.15, .74), (.9, .74), (-.9, .74), (-1.15, .74)], .83, 1.415, CREAM, .045, 4)
tools = [extrude(rect(0, 1.155, 1.16, .37, .085), .93, 1.3, INK, bevel=0), box((0, .80, 1.155), (1.12, .30, .33), INK, 0)]
for s in (-1, 1):
    for x, z, r in ((.80, 1.00, .118), (.80, 1.255, .072)): tools.append(lathe([(0, r), (.3, r)], INK, (s * x, .955, z), "Y", 32))
later(mask, tools)
box((0, .72, 1.155), (1.2, .03, .42), INK, 0)
rod([(x, nose_y(x) + .006, z) for x, z in rect(0, 1.155, 1.17, .38, .09, 5) + [rect(0, 1.155, 1.17, .38, .09, 5)[0]]], .014, CREAM, 7)
for z in (1.045, 1.115, 1.185, 1.262): ex_z([(x, nose_y(x) - .012) for x in XS if abs(x) < .57] + [(.55, .985), (-.55, .985)], z - .013, z + .013, CREAM, .006)
for i in range(9): x = -.48 + .12 * i; box((x, .985, 1.13), (.016, .02, .28), CREAM, .004)
rod([(x, nose_y(x) + .003, 1.395) for x in XS if abs(x) < 1.02], .012, CREAM, 6)
for s in (-1, 1):
    for x, z, r in ((.80, 1.00, .118), (.80, 1.255, .072)):
        y = nose_y(x); lathe([(y - .01, r - .004), (y + .018, r - .002), (y + .024, r - .014), (y + .016, r - .024), (y - .02, r - .026)], CHROME if z < 1.1 else CREAM, (s * x, 0, z), "Y", 36); lathe([(y - .10, .03), (y - .06, r * .6), (y - .01, r - .02)], CHROME, (s * x, 0, z), "Y", 28)
    rod(curve([(s * .44, .98, .80), (s * .44, 1.14, .82), (s * .44, 1.19, .88), (s * .44, 1.15, .925), (s * .44, 1.10, .90)], 4), .018, FRAME, 8)   # крюки
def by(x): x = abs(x); return 1.20 - .02 * (x / .9) ** 2 if x < .9 else 1.18 - .16 * ((x - .9) / .3) ** 1.8
BX = [-1.2 + 2.4 * i / 32 for i in range(33)]
ex_z([(x, by(x)) for x in BX] + [(1.19, .97), (.9, 1.07), (-.9, 1.07), (-1.19, .97)], .56, .785, BUMP, .022, 3)
box((.05, 1.212, .668), (.52, .012, .125), PLATE, .004); text("9941 КИЛ", .082, INK, (.05, 1.219, .668), depth=.002, wide=1.22)
begin("Lens")
for s in (-1, 1):
    y = nose_y(.8); lathe([(y - .012, .094), (y + .012, .088), (y + .026, .06), (y + .032, .02), (y + .033, .001)], GLASS, (s * .80, 0, 1.00), "Y", 32)

# ================================================================ рама и мосты
begin("Chassis")
for s in (-1, 1):
    box((s * .43, -2.25, .86), (.075, 6.3, .20), FRAME, .008)
    for y, l in ((0, 1.15), (-3.8, 1.35)): rod(curve([(s * .52, y + l / 2, .86), (s * .52, y + l / 4, .74), (s * .52, y, .68), (s * .52, y - l / 4, .74), (s * .52, y - l / 2, .86)], 4), .045, RUST, 6)
    for y in (-3.14, -4.46): box((s * .98, y, .62), (.52, .02, .56), TYRE, .004)                                             # брызговики
for y in (-1.7, -2.6, -3.3, -4.3, -5.3): box((0, y, .86), (.86, .09, .14), FRAME, .008)
cyl((-.86, 0, .51), (.86, 0, .51), .055, RUST, 12); cyl((-1.0, -3.8, .51), (1.0, -3.8, .51), .09, RUST, 14)
lathe([(-.17, .05), (-.12, .15), (0, .20), (.12, .15), (.17, .05)], RUST, (0, -3.8, .51), "Y", 20); cyl((0, -1.6, .72), (0, -3.6, .53), .045, FRAME, 10)
box((0, -.35, .82), (.55, 1.0, .42), FRAME, .05)
tk = box((-.98, -2.42, .74), (.44, .92, .40), RUST, .09); [rod([(-1.205, y, .58), (-1.21, y, .90), (-1.12, y, .955), (-.8, y, .955)], .012, FRAME, 6) for y in (-2.18, -2.66)]
box((.98, -2.30, .78), (.40, .62, .34), FRAME, .02); rod(curve([(.5, -1.2, .62), (.62, -2.0, .58), (.8, -2.9, .58), (1.12, -3.05, .58)], 4), .04, RUST, 10)
begin("Wheel")
R, W = .51, .27
lathe([(-W * .42, .30), (-W * .5, .36), (-W * .52, .44), (-W * .44, .492), (-W * .34, R), (0, R + .004), (W * .34, R), (W * .44, .492), (W * .52, .44), (W * .5, .36), (W * .42, .30)], TYRE, (0, 0, 0), "X", 48, closed=True)
for k in range(24):                                                                                                         # грунтозацепы
    a = math.tau * k / 24
    for s in (-1, 1): box((s * W * .27, math.cos(a + s * .06) * (R + .004), math.sin(a + s * .06) * (R + .004)), (W * .40, .060, .022), TYRE, .004, None if False else ("X", a + s * .06 - math.pi / 2))
lathe([(W * .46, .315), (W * .50, .30), (W * .34, .288), (-W * .02, .275), (-W * .08, .25), (W * .10, .19), (W * .30, .155), (W * .32, .10), (W * .56, .09), (W * .66, .065), (W * .67, .001)], RIM, (0, 0, 0), "X", 36)
lathe([(-W * .44, .30), (-W * .2, .29), (-W * .16, .12), (-W * .16, .001)], RUST, (0, 0, 0), "X", 24)
for k in range(8): a = math.tau * k / 8; lathe([(W * .28, .015), (W * .42, .014), (W * .44, .008)], RUST, (0, math.cos(a) * .126, math.sin(a) * .108), "X", 6)
for k in range(6): a = math.tau * (k + .5) / 6; lathe([(-W * .1, .032), (W * .075, .032)], INK, (0, math.cos(a) * .222, math.sin(a) * .222), "X", 12)

# ================================================================ кузов
begin("Bed")
Y0, Y1, HW, Z0, Z1 = -1.98, -5.62, 1.22, 1.27, 1.88
for i in range(9): x = -HW + (i + .5) * 2 * HW / 9; box((x, (Y0 + Y1) / 2, Z0 - .02), (2 * HW / 9 - .012, Y0 - Y1, .045), RUST if i in (2, 6) else GREEN, .006)
for y in (-2.2, -2.9, -3.45, -4.15, -4.8, -5.4): box((0, y, 1.13), (2.36, .09, .20), FRAME, .008)
for s in (-1, 1): box((s * .43, (Y0 + Y1) / 2, 1.00), (.09, Y0 - Y1, .12), FRAME, .008)
def board(a, b, z0, z1, posts, n=4):
    """Борт: четыре гофрированные доски и стойки."""
    a, b = Vector((*a, 0)), Vector((*b, 0)); d = b - a; L_ = d.length; ang = math.atan2(d.y, d.x); u = d.normalized(); nrm = Vector((u.y, -u.x, 0)); h = (z1 - z0) / n; c = (a + b) / 2
    for i in range(n): box((c.x, c.y, z0 + h * (i + .5)), (L_, .028, h - .012), GREEN, .007, ("Z", ang)); q = c + nrm * .016; box((q.x, q.y, z0 + h * (i + .5)), (L_ - .02, .016, h * .38), GREEN, .006, ("Z", ang))
    for t in posts: p = a + d * t + nrm * .036; box((p.x, p.y, (z0 + z1) / 2 - .03), (.062, .040, z1 - z0 + .10), RUST, .008, ("Z", ang))
    p = c; box((p.x, p.y, z1 + .012), (L_ + .03, .06, .03), RUST, .008, ("Z", ang))
board((HW, Y1), (HW, Y0), Z0, Z1, (.02, .25, .5, .75, .98)); board((-HW, Y0), (-HW, Y1), Z0, Z1, (.02, .25, .5, .75, .98))
board((HW, Y0), (-HW, Y0), Z0, 2.12, (.03, .35, .65, .97), 6); board((-HW, Y1), (HW, Y1), Z0, Z1, (.03, .5, .97))
text("ЛЮДЕЙ НЕ ВОЗИТЬ", .075, PLATE, (-HW - .036, Y0 - .46, 1.70), (math.pi / 2, 0, -math.pi / 2), .002); text("40 КМ", .075, PLATE, (HW + .036, Y0 - .46, 1.70), (math.pi / 2, 0, math.pi / 2), .002)
for i in range(5):                                                                                                          # дуги тента: одна погнута, одной верх оборван
    y = Y0 - .10 - i * (Y0 - Y1 - .2) / 4; k = rng.uniform(-.05, .05); top = 2.86 + rng.uniform(-.02, .02); b_ = (0, .0, .34, .06, 0)[i]
    P = curve([(-1.19, y, 1.80), (-1.19, y + k, 2.45), (-1.12, y + k - b_ * .5, top - .10), (-.85, y + k - b_, top - .02 - b_ * .3), (0, y - b_ * 1.3, top + .03 - b_ * .6), (.85, y - k - b_ * .6, top - .02), (1.12, y - k, top - .10), (1.19, y - k, 2.45), (1.19, y, 1.80)], 4)
    if i == 3: rod(P[:14], .019, RUST, 8); rod(P[21:], .019, RUST, 8)
    else: rod(P, .019, RUST, 8)
for x, z in ((-1.0, 2.72), (1.0, 2.74)): rod([(x * 1.13, Y0 - .1, z - .22), (x * 1.135, Y0 - 1.9, z - .25)], .012, RUST, 6)
begin("Tail")
for s in (-1, 1): box((s * .98, Y1 - .06, 1.02), (.20, .05, .11), LETTER, .012)
begin("Wiper")
rod([(0, .006, 0), (0, .02, .02), (0, .014, .22)], .006, INK, 6); box((0, .008, .24), (.012, .012, .40), INK, .003)

# ================================================================ сборка
if DRAFT:
    bpy.context.view_layer.update(); objs = [o for n, l in PARTS.items() if n not in ("Wiper",) for o in l]
    for n, l in PARTS.items():
        for o in l:
            if n == "Glass": o.hide_render = True
    for x, y in ((-.93, 0), (.93, 0), (-1.02, -3.8), (-.72, -3.8), (1.02, -3.8), (.72, -3.8)):
        for o in PARTS["Wheel"]:
            q = o.copy(); q.location = (x, y, .51); q.rotation_euler = (rng.random() * 6, 0, 0 if x > 0 else math.pi) if abs(x) != .72 else (0, 0, math.pi if x > 0 else 0); sc.collection.objects.link(q); objs.append(q)
    for o in PARTS["Wheel"]: o.hide_render = True
    preview("truck_a", objs, (1500, 900), yaw=150, pitch=8, dist=9.5, target=(0, -1.9, 1.25)); preview("truck_b", objs, (1500, 900), yaw=210, pitch=6, dist=6.6, target=(0, .1, 1.3)); preview("truck_c", objs, (1500, 900), yaw=55, pitch=28, dist=10, target=(0, -2.3, 1.3))
else:
    joined, final = bake_all("truck_", 4096, spread=5, margin=.0008)
    for o in joined:
        o.data.materials.clear(); o.data.materials.append(final); o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons)); o.data.transform(Matrix.Scale(S, 4))
    centers("truck", joined); export("truck", joined, "JPEG")
