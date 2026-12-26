"""Артефакты: у каждого свой силуэт. Поперечник около 1 stud, начало координат в середине.
Детали: <id> оболочка с запечённой текстурой, <id>_glass прозрачная часть, <id>_glow светящаяся часть (материалы ставит scripts/studio/artifacts.luau).

Запуск: blender -b --factory-startup --python scripts/blender/artifacts.py [-- draft]   -> art/out/artifacts.glb, artifacts_centers.txt, preview_artifacts.jpg"""
import sys, os, random
sys.path.insert(0, os.path.dirname(__file__))
import gunlib as G
from gunlib import *
from mathutils import noise, Quaternion
SEED = random.Random(5)


def organic(name, lo, hi, rough=.7, metal=0.0, scale=4.0, vein=None, bump=.5, gloss=0.0, pits=0.0, bands=0.0):
    """Камень, кость или шлак: два тона по шуму, тёмные впадины, при желании жилы и слои."""
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N, L = nt.nodes, nt.links; N.clear()
    def node(t, **k):
        n = N.new(t)
        for a, b in k.items(): setattr(n, a, b)
        return n
    def mt(op, a, b=0.0, clamp=True):
        n = node("ShaderNodeMath", operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L.new(v, n.inputs[i])
        return n.outputs[0]
    def lerp(t, a, b):
        n = node("ShaderNodeMix", data_type="RGBA"); L.new(t, n.inputs[0])
        for i, v in ((6, a), (7, b)):
            if isinstance(v, tuple): n.inputs[i].default_value = (*v, 1)
            else: L.new(v, n.inputs[i])
        return n.outputs[2]
    co = node("ShaderNodeTexCoord").outputs["Object"]
    def ns(s, d=8, dist=0.0):
        n = node("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = s; n.inputs["Detail"].default_value = d; n.inputs["Distortion"].default_value = dist; L.new(co, n.inputs["Vector"]); return n.outputs[0]
    big, fine = ns(scale, 8, .6), ns(scale * 9, 6)
    t = mt("MULTIPLY", mt("SUBTRACT", mt("ADD", mt("MULTIPLY", big, .75), mt("MULTIPLY", fine, .25)), .36), 3.6)
    if bands:
        w = node("ShaderNodeTexWave", bands_direction="Z"); w.inputs["Scale"].default_value = bands; w.inputs["Distortion"].default_value = 3; w.inputs["Detail"].default_value = 4; L.new(co, w.inputs["Vector"])
        t = mt("MULTIPLY", mt("ADD", t, w.outputs[1]), .55)
    c = lerp(t, lo, hi); h = mt("ADD", mt("MULTIPLY", big, .6), mt("MULTIPLY", fine, .4))
    if pits:
        v = node("ShaderNodeTexVoronoi"); v.inputs["Scale"].default_value = pits; L.new(co, v.inputs["Vector"])
        p = mt("SUBTRACT", 1.0, mt("MULTIPLY", v.outputs["Distance"], 3.2)); c = lerp(mt("MULTIPLY", p, .7), c, tuple(q * .25 for q in lo)); h = mt("SUBTRACT", h, mt("MULTIPLY", p, .5))
    if vein:
        r = mt("ABSOLUTE", mt("SUBTRACT", ns(scale * 1.3, 4, 1.2), .5, False)); k = mt("SUBTRACT", 1.0, mt("MULTIPLY", r, 26)); c = lerp(k, c, vein); h = mt("ADD", h, mt("MULTIPLY", k, .25))
    ao = node("ShaderNodeAmbientOcclusion", samples=16); ao.inputs["Distance"].default_value = .14; d = mt("MULTIPLY", mt("SUBTRACT", 1.0, ao.outputs["AO"]), 1.25)
    c = lerp(d, c, tuple(q * .22 for q in lo))
    ro = mt("ADD", mt("SUBTRACT", rough, mt("MULTIPLY", t, gloss)), mt("MULTIPLY", d, .2)); me = mt("MULTIPLY", metal, mt("SUBTRACT", 1.0, mt("MULTIPLY", d, .5)))
    b = node("ShaderNodeBump"); b.inputs["Strength"].default_value = bump; b.inputs["Distance"].default_value = .02; L.new(h, b.inputs["Height"])
    s = node("ShaderNodeBsdfPrincipled"); L.new(c, s.inputs["Base Color"]); L.new(ro, s.inputs["Roughness"]); L.new(me, s.inputs["Metallic"]); L.new(b.outputs[0], s.inputs["Normal"])
    e = node("ShaderNodeEmission"); e.name = "Bake_Emit"; o = node("ShaderNodeOutputMaterial"); o.name = "Out"; L.new(s.outputs[0], o.inputs[0])
    im = node("ShaderNodeTexImage"); im.name = "Target"; N.active = im
    G.SOCK[name] = {"color": c, "rough": ro, "metal": me, "bsdf": s.outputs[0], "emit": e, "out": o, "target": im}
    return m


def flat(name, color, glow):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = .08
    if glow: b.inputs["Emission Color"].default_value = (*color, 1); b.inputs["Emission Strength"].default_value = 2.2
    else: b.inputs["Transmission Weight"].default_value = .75
    return m


def blob(r, fn, mat, sub=4, scale=(1, 1, 1), at=(0, 0, 0)):
    """Шар, у которого fn(направление) задаёт радиус в долях."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    for v in bm.verts:
        d = v.co.normalized(); q = d * r * fn(d); v.co = Vector((q.x * scale[0] + at[0], q.y * scale[1] + at[1], q.z * scale[2] + at[2]))
    return put(bm, mat)


def tube(P, R, mat, n=12, rough=0.0, seed=0.0, closed=False):
    """Труба вдоль линии с переменным радиусом и неровной кожей."""
    P = [Vector(p) for p in P]; bm = bmesh.new(); rows = []; side = None; m = len(P)
    for i, p in enumerate(P):
        a, b = (P[(i - 1) % m], P[(i + 1) % m]) if closed else (P[max(i - 1, 0)], P[min(i + 1, m - 1)])
        t = (b - a).normalized(); side = t.orthogonal().normalized() if side is None else (side - t * side.dot(t)).normalized(); up = t.cross(side); r = R(i / (m - 1)) if callable(R) else R
        row = []
        for k in range(n):
            d = side * math.cos(2 * math.pi * k / n) + up * math.sin(2 * math.pi * k / n); q = p + d * r
            row.append(bm.verts.new(q + d * r * rough * noise.noise(q * 9 + Vector((seed, 0, 0)))))
        rows.append(row)
    for A, B in list(zip(rows, rows[1:])) + ([(rows[-1], rows[0])] if closed else []):
        for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    if not closed: bm.faces.new(rows[0]); bm.faces.new(rows[-1])
    return put(bm, mat)


def crystal(base, d, L, r, mat, n=6, turn=0.0, shaft=.68):
    """Гранёный столбик с острой вершиной."""
    d = Vector(d).normalized(); q = Vector((0, 0, 1)).rotation_difference(d); bm = bmesh.new(); rows = []
    for h, k in ((0, .8 if shaft > .3 else 1.0), (L * shaft, 1.0), (L * (shaft + .06), .97)):
        rows.append([bm.verts.new(Vector(base) + q @ Vector((math.cos(turn + 2 * math.pi * i / n) * r * k, math.sin(turn + 2 * math.pi * i / n) * r * k, h))) for i in range(n)])
    tip = bm.verts.new(Vector(base) + q @ Vector((r * .2, 0, L)))
    for A, B in zip(rows, rows[1:]):
        for i in range(n): bm.faces.new((A[i], A[(i + 1) % n], B[(i + 1) % n], B[i]))
    for i in range(n): bm.faces.new((rows[-1][i], rows[-1][(i + 1) % n], tip))
    bm.faces.new(rows[0]); return put(bm, mat, .004, 1)


def fibonacci(n):
    return [Vector((math.sqrt(1 - z * z) * math.cos(i * 2.39996), math.sqrt(1 - z * z) * math.sin(i * 2.39996), z)) for i, z in ((i, 1 - 2 * (i + .5) / n) for i in range(n))]


def hills(d, f, a, s=0.0): return a * noise.fractal(d * f + Vector((s, s, s)), 1.0, 2.0, 5)


def cells(d, f, s=0.0): D = noise.voronoi(d * f + Vector((s, 0, s)))[0]; return D[0], D[1] - D[0]


# ---------------------------------------------------------------- формы
def cinder():                                                            # пористый уголь, жар виден в порах
    m = organic("a_cinder", (.018, .015, .014), (.085, .066, .055), .92, scale=6, pits=9, bump=.9)
    def f(d):
        a, _ = cells(d, 2.6, 1.7); return 1 + hills(d, 2, .16) - max(0, .30 - a) * 1.5
    begin("art_cinder"); blob(.44, f, m, 5, (1.05, .95, .86)); begin("art_cinder_glow"); blob(.385, lambda d: 1 + hills(d, 2, .16), flat("g_cinder", (1, .30, .05), 1), 3, (1.05, .95, .86))


def shellstone():                                                        # слоёная раковина: пластины со сдвигом
    m = organic("a_shell", (.20, .155, .095), (.55, .47, .33), .62, scale=5, bands=5, bump=.6, gloss=.2); begin("art_shellstone")
    for i in range(9):
        z = -.27 + i * .068; R = .47 * math.sqrt(max(.12, 1 - (z / .40) ** 2)) * (1 + .07 * math.sin(i * 2.4)); ox, oy = .05 * math.sin(i * 1.7), .05 * math.cos(i * 1.3); bm = bmesh.new(); rows = []
        for h, k in ((-.030, .80), (-.024, .95), (-.004, 1.0), (.018, .95), (.030, .72), (.034, .3)):
            rows.append([bm.verts.new((ox + math.cos(a) * R * k * w, oy + math.sin(a) * R * k * w, z + h + .035 * math.sin(a * 2 + i * .5) * k)) for a, w in ((2 * math.pi * j / 44, 1 + .13 * noise.noise(Vector((math.cos(2 * math.pi * j / 44) * 1.7, math.sin(2 * math.pi * j / 44) * 1.7, i * .35)))) for j in range(44))])
        for A, B in zip(rows, rows[1:]):
            for j in range(44): bm.faces.new((A[j], A[(j + 1) % 44], B[(j + 1) % 44], B[j]))
        bm.faces.new(rows[0]); bm.faces.new(rows[-1]); put(bm, m)


def moonglass():                                                         # друза холодных кристаллов на тёмном камне
    m = organic("a_moon", (.045, .052, .062), (.17, .19, .21), .8, scale=6, bump=.8); g = flat("g_moon", (.62, .80, .95), 0)
    begin("art_moonglass"); blob(.33, lambda d: 1 + hills(d, 2.4, .28, 3), m, 4, (1.15, 1.0, .55), (0, 0, -.26)); begin("art_moonglass_glass")
    for x, y, L, r, tx, ty in ((0, 0, .74, .105, .05, .02), (.15, .05, .56, .08, .42, .12), (-.15, .03, .60, .085, -.36, .1), (.03, .16, .48, .075, .1, .5), (-.05, -.16, .52, .08, -.12, -.46), (.18, -.11, .38, .06, .7, -.42), (-.20, -.10, .34, .055, -.8, -.4), (-.13, .17, .32, .05, -.5, .7)):
        crystal((x, y, -.26), (tx, ty, 1), L, r, g, 6, x * 9)


def veinroot():                                                          # сплетённый корень с живыми прожилками
    m = organic("a_root", (.075, .030, .022), (.27, .13, .085), .66, scale=7, vein=(.38, .05, .035), bump=.8, gloss=.2); g = flat("g_root", (.85, .10, .05), 1); begin("art_veinroot"); lines = []
    for s in range(4):
        P = []
        for i in range(30):
            t = i / 29; a = s * math.pi / 2 + t * 6.2; r = .06 + .15 * math.sin(math.pi * t) ** .8; P.append((math.cos(a) * r + .10 * math.sin(t * 3), math.sin(a) * r, (t - .5) * .98))
        lines.append(P); tube(P, lambda t, s=s: .030 + .078 * math.sin(math.pi * min(1, t * 1.03 + .02)) ** .7, m, 12, .35, s * 3)
    for k, (i, s, d) in enumerate(((3, 0, (-.6, .2, -.5)), (26, 1, (.5, .5, .6)), (25, 3, (-.5, -.4, .55)), (5, 2, (.6, -.4, -.5)), (15, 0, (.5, .8, .2)))):
        a = Vector(lines[s][i]); d = Vector(d); tube([a + d * .26 * q + Vector((0, 0, .05 * math.sin(q * 5 + k))) for q in (0, .2, .4, .6, .8, 1)], lambda t: .042 * (1 - t) + .007, m, 9, .3, k)
    begin("art_veinroot_glow"); 
    for s in (0, 2): tube([Vector(lines[s][i]) * 1.0 + Vector((lines[s][i][0], lines[s][i][1], 0)).normalized() * .088 * math.sin(math.pi * i / 29) ** .7 for i in range(4, 27)], .013, g, 6)


def stormheart():                                                        # треснувшая скорлупа, внутри гроза
    m = organic("a_storm", (.022, .030, .042), (.10, .135, .17), .45, .35, 6, vein=(.10, .22, .33), bump=.5); begin("art_stormheart")
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1); kill = []
    for f in bm.faces:
        d = f.calc_center_median().normalized(); _, e = cells(d + Vector((0, 0, 0)) + Vector([.06 * noise.noise(d * 6 + Vector((k * 7, 0, 0))) for k in range(3)]), 1.55, 4.2)
        if e < .125: kill.append(f)
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    for v in bm.verts: d = v.co.normalized(); v.co = d * .46 * (1 + hills(d, 2.2, .10, 8))
    o = put(bm, m); t = o.modifiers.new("s", "SOLIDIFY"); t.thickness = .055; t.offset = -1
    begin("art_stormheart_glow"); blob(.33, lambda d: 1 + hills(d, 3, .16), flat("g_storm", (.35, .72, 1), 1), 4)


def lodestar():                                                          # расколотое веретено, щель светится
    m = organic("a_lode", (.035, .030, .040), (.17, .145, .15), .40, .55, 5, vein=(.20, .15, .30), bump=.55, bands=3)
    begin("art_lodestar")
    for s in (-1, 1):
        bm = bmesh.new(); rows = []; n = 7
        for h, r in ((-.60, .012), (-.40, .13), (-.16, .245), (.06, .275), (.26, .20), (.46, .10), (.66, .010)):
            rows.append([bm.verts.new((s * (.028 + max(0, math.sin(math.pi * j / (n - 1))) * r * (1 + .16 * noise.noise(Vector((j, h * 5, s))))), math.cos(math.pi * j / (n - 1)) * r * 1.05, h + s * .03 + .03 * noise.noise(Vector((j * 2, h * 9, s + 4))))) for j in range(n)])
        for A, B in zip(rows, rows[1:]):
            for j in range(n): bm.faces.new((A[j], A[(j + 1) % n], B[(j + 1) % n], B[j]))
        bm.faces.new(rows[0]); bm.faces.new(rows[-1]); put(bm, m, .008, 2)
    begin("art_lodestar_glow"); bm = bmesh.new()
    P = [(-.50, .03), (-.38, .11), (-.16, .215), (.06, .24), (.26, .175), (.46, .08), (.56, .02)]
    A, B = ([bm.verts.new((x, y, z)) for z, y in P] + [bm.verts.new((x, -y, z)) for z, y in reversed(P)] for x in (-.026, .026))
    for k in range(len(A)): bm.faces.new((A[k], A[(k + 1) % len(A)], B[(k + 1) % len(A)], B[k]))
    bm.faces.new(A); bm.faces.new(B); put(bm, flat("g_lode", (.62, .42, 1), 1))


def battery():                                                           # короткий столбик из спёкшихся колец, между ними ток
    m = organic("a_batt", (.055, .060, .070), (.30, .32, .34), .42, .7, 7, bump=.6, gloss=.1); begin("art_battery")
    for i in range(5):
        z = -.32 + i * .16; r = .235 + .03 * math.sin(i * 2.1); bm = bmesh.new(); rows = []
        for h, k in ((-.058, .78), (-.05, .95), (-.02, 1.03), (.02, 1.0), (.05, .93), (.058, .76)):
            rows.append([bm.verts.new((math.cos(a) * r * k * w, math.sin(a) * r * k * w, z + h * (1 + .15 * noise.noise(Vector((j * .7, i, 0)))))) for j, a, w in ((j, 2 * math.pi * j / 32, 1 + .10 * noise.noise(Vector((math.cos(2 * math.pi * j / 32) * 3, math.sin(2 * math.pi * j / 32) * 3, i * 2)))) for j in range(32))])
        for A, B in zip(rows, rows[1:]):
            for j in range(32): bm.faces.new((A[j], A[(j + 1) % 32], B[(j + 1) % 32], B[j]))
        bm.faces.new(rows[0]); bm.faces.new(rows[-1]); put(bm, m)
    for s, a in ((1, .4), (1, 2.6), (1, 4.6), (-1, 1.4), (-1, 3.7)): tube([(math.cos(a) * .10, math.sin(a) * .10, s * .36), (math.cos(a) * .12, math.sin(a) * .12, s * .45), (math.cos(a + .3) * .17, math.sin(a + .3) * .17, s * .53)], lambda t: .034 * (1 - t) + .010, m, 8, .3, a)
    begin("art_battery_glow"); lathe([(-.36, .15), (-.35, .185), (.35, .185), (.36, .15)], flat("g_batt", (.30, .62, 1), 1), axis="Z", n=24)


def droplet():                                                           # застывшая капля шлака
    m = organic("a_drop", (.045, .018, .012), (.33, .12, .035), .22, .1, 4, vein=(.75, .32, .08), bump=.12); begin("art_droplet"); bm = bmesh.new(); rows = []
    for i in range(1, 30):
        t = i / 30; z = -.40 + t * 1.0; r = .40 * math.sin(math.pi * t ** .62) ** 1.05 * (1 - .42 * t); lean = .16 * max(0, t - .5) ** 2 * 4
        rows.append([bm.verts.new((math.cos(a) * r * w + lean * .5, math.sin(a) * r * w, z)) for a, w in ((2 * math.pi * j / 36, 1 + .05 * noise.noise(Vector((math.cos(2 * math.pi * j / 36) * 2, math.sin(2 * math.pi * j / 36) * 2, z * 3)))) for j in range(36))])
    for A, B in zip(rows, rows[1:]):
        for j in range(36): bm.faces.new((A[j], A[(j + 1) % 36], B[(j + 1) % 36], B[j]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1]); put(bm, m)
    for x, y, z, r in ((.33, .12, -.22, .085), (-.27, -.24, -.27, .07), (.06, -.36, -.12, .06), (-.33, .14, -.10, .05)): blob(r, lambda d: 1 + hills(d, 2, .08), m, 3, at=(x, y, z))


def twist():                                                             # узел, завязанный гравитацией
    m = organic("a_twist", (.10, .085, .070), (.36, .32, .26), .78, scale=7, pits=6, bump=.8); begin("art_twist"); P = []
    for i in range(96):
        t = 2 * math.pi * i / 96; P.append(((math.sin(t) + 2 * math.sin(2 * t)) * .135, (math.cos(t) - 2 * math.cos(2 * t)) * .135, -math.sin(3 * t) * .16))
    tube(P, lambda t: .092 + .022 * math.sin(t * 2 * math.pi * 5), m, 14, .30, 2, True)
    for i in range(0, 96, 7):
        p = Vector(P[i]); d = Vector((p.x, p.y, p.z * 2)).normalized(); tube([p + d * .06, p + d * .115, p + d * .155], lambda t: .036 * (1 - t) + .008, m, 7, .2, i)


def goldfish():                                                          # тяжёлый золотой слиток с плавниками
    m = organic("a_gold", (.30, .16, .025), (.92, .62, .16), .34, .85, 5, bump=.45, gloss=.1, bands=4); begin("art_goldfish")
    blob(.33, lambda d: 1 + hills(d, 1.7, .34, 5) + .04 * math.sin(d.x * 14 + d.z * 5), m, 5, (1.25, .80, .90))
    for ang, L, w, x in ((90, .30, .30, .02), (62, .24, .2, -.20), (-90, .22, .20, .05), (150, .40, .22, -.32), (208, .38, .22, -.32), (180, .30, .16, -.36)):
        a = math.radians(ang); d = Vector((math.cos(a), 0, math.sin(a))); up = Vector((-math.sin(a), 0, math.cos(a))); bm = bmesh.new(); rows = []
        for i in range(8):
            t = i / 7; c = Vector((x, .05 * math.sin(t * 3 + ang), 0)) + d * (.16 + L * t); W = w * (.55 + .5 * t) * (1 - .55 * t ** 4); T = .055 * (1 - t) + .008
            rows.append([bm.verts.new(c + up * W * u + Vector((0, T * v * (1 + .5 * math.sin(u * 14)), 0))) for u, v in ((-.5, 0), (-.3, 1), (-.1, 1), (.1, 1), (.3, 1), (.5, 0), (.3, -1), (.1, -1), (-.1, -1), (-.3, -1))])
        for A, B in zip(rows, rows[1:]):
            for j in range(10): bm.faces.new((A[j], A[(j + 1) % 10], B[(j + 1) % 10], B[j]))
        bm.faces.new(rows[0]); bm.faces.new(rows[-1]); put(bm, m)


def bubble():                                                            # гроздь пустых пузырей на слизи
    m = organic("a_bubble", (.030, .060, .022), (.16, .25, .075), .30, scale=6, bump=.5, gloss=.12); g = flat("g_bubble", (.62, .92, .45), 0)
    B = [(0, 0, .10, .30), (.26, .08, -.06, .20), (-.25, .10, -.04, .21), (.04, -.25, -.06, .19), (-.02, .27, -.02, .18), (.19, -.16, .24, .13), (-.20, -.13, .27, .12), (.12, .20, .32, .10)]
    begin("art_bubble_glass"); [blob(r, lambda d: 1, g, 4, at=(x, y, z)) for x, y, z, r in B]
    begin("art_bubble"); blob(.34, lambda d: 1 + hills(d, 2.6, .30, 6), m, 4, (1.12, 1.12, .46), (0, 0, -.24))
    for i, d in enumerate(fibonacci(26)):
        if -.35 < d.z < .55: p = Vector((d.x * .30, d.y * .30, -.20)); q = Vector((d.x * .33, d.y * .33, .05 + d.z * .4)); tube([p, p.lerp(q, .5) + Vector((d.x, d.y, 0)) * .06, q], lambda t: .034 * (1 - t) + .009, m, 7, .3, i)
    begin("art_bubble_glow"); blob(.10, lambda d: 1 + hills(d, 3, .3), flat("g_bub2", (.55, 1, .35), 1), 3, at=(0, 0, .08))


def nightstar():                                                         # колючая звезда, острия светлые
    m = organic("a_star", (.020, .018, .040), (.13, .11, .22), .35, .4, 6, bump=.5); g = flat("g_star", (.72, .62, 1), 1); begin("art_nightstar"); blob(.23, lambda d: 1 + hills(d, 2.5, .18, 2), m, 4); D = fibonacci(17)
    for i, d in enumerate(D): crystal(d * .13, d, .36 + .12 * ((i * 7) % 5) / 4, .092, m, 5, i, .10)
    begin("art_nightstar_glow")
    for i, d in enumerate(D): L = .36 + .12 * ((i * 7) % 5) / 4; crystal(d * (.13 + L * .70), d, L * .33, .036, g, 5, i, .02)


def soul():                                                              # тёплый янтарный сгусток из двух долей
    m = organic("a_soul", (.20, .055, .030), (.62, .26, .12), .35, scale=6, vein=(.80, .42, .22), bump=.4); lobes = ((-.06, .02, .31), (.17, .20, .17), (-.20, .24, .13))
    begin("art_soul_glass"); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1)
    for v in bm.verts:
        d = v.co.normalized(); best = 0
        for x, z, r in lobes + ((.05, -.20, .17),):
            b = d.x * x + d.z * z; q = b * b - (x * x + z * z - r * r)
            if q > 0: best = max(best, b + math.sqrt(q))
        v.co = d * best * (1 + hills(d, 2.4, .10))
    for _ in range(5): bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    put(bm, flat("g_soul", (.95, .36, .10), 0)); begin("art_soul_glow"); [blob(r * .46, lambda d: 1 + hills(d, 3, .25, x), flat("g_soul2" + str(x), (1, .46, .18), 1), 3, at=(x * .9, 0, z * .8)) for x, z, r in lobes]
    begin("art_soul")
    for i in range(7):
        a = i * 2 * math.pi / 7; tube([(math.cos(a) * r, math.sin(a) * r * .8, z) for r, z in ((.03, -.44), (.14, -.38), (.235, -.24), (.285 + .03 * math.sin(i * 3), -.06), (.27, .06 + .05 * math.sin(i * 5)))], lambda t: .046 * (1 - t) + .008, m, 9, .35, i)
    blob(.10, lambda d: 1 + hills(d, 3, .3), m, 3, (1, 1, .8), (0, 0, -.40))


def grid(objs):
    order = ["art_" + f.__name__ for f in NAMES]
    for o in objs:
        i = order.index(o.name.split(".")[0].replace("_glow", "").replace("_glass", "")); o.location = ((i % 7) * 1.25 - 3.75, 0, .7 - (i // 7) * 1.35)
    bpy.context.view_layer.update()


NAMES = (cinder, shellstone, moonglass, veinroot, stormheart, lodestar, battery, droplet, twist, goldfish, bubble, nightstar, soul)
for f in NAMES: f()
if sys.argv[-1] == "draft":                                              # только формы, без запекания
    for n, objs in G.PARTS.items():
        for o in objs: o.name = n
    objs = [o for q in G.PARTS.values() for o in q]; grid(objs); preview("artifacts", objs, (1700, 700), yaw=0, pitch=14, dist=11.5); sys.exit()
GLOW = {n: [o.data.materials[0] for o in objs][0] for n, objs in G.PARTS.items() if n.endswith(("_glow", "_glass"))}
joined, final = bake_all("artifacts_", int(os.environ.get("GUN_SIZE", 2048)), skip=tuple(GLOW))
for o in joined:
    if o.name in GLOW: m = GLOW[o.name]
    else: m = final
    o.data.materials.clear(); o.data.materials.append(m); o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons))
centers("artifacts", joined)
print("TRIS", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in joined})
if "GUN_SIZE" not in os.environ: export("artifacts", joined)
grid(joined); preview("artifacts", joined, (1700, 700), yaw=0, pitch=14, dist=11.5)
