"""Руки от первого лица: кисть со скелетом, перчатка без пальцев, рукав куртки.
Основа кисти: @webxr-input-profiles/assets 1.0.19, generic-hand/right.glb (MIT), лежит в art/hands_src.
Рабочие оси как в Roblox: пальцы -Z, большой палец +Y, ладонь правой руки -X. Перед выгрузкой оси меняются на Blender."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
import bmesh
from mathutils import Vector, Matrix

# цвета считаются по вершинам, а не по картинке
def rgb(*c): return tuple((v / 255 / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4) for v in c)
def mix(a, b, t): return a * (1 - t) + b * t

FAST = "--fast" in sys.argv
SCALE = 4.0      # studs на метр: оружие в игре чуть крупнее настоящего
TEXSIZE = 1024 if FAST else 2048
FINGERS = ("index", "middle", "ring", "pinky")
CUFF = 0.112     # где начинается рукав, м от начала координат кисти

reset()
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "hands_src", "right.glb"))
arm0 = next(o for o in bpy.data.objects if o.type == "ARMATURE")
hand = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
for o in list(bpy.data.objects):
    if o.type == "MESH" and o is not hand: bpy.data.objects.remove(o)
head, dorsal = {}, {}
for b in arm0.data.bones:
    head[b.name] = arm0.matrix_world @ b.head_local
    dorsal[b.name] = ((arm0.matrix_world.to_3x3() @ b.matrix_local.to_3x3()).col[1]).normalized()

# ---- суставы: имя -> (начало, конец, тыльная сторона)
J = {}
for i, f in enumerate(FINGERS):
    n = f + "-finger-"
    a, b, c, d = (head[n + k] for k in ("phalanx-proximal", "phalanx-intermediate", "phalanx-distal", "tip"))
    for k, (p, q, s) in enumerate(((a, b, "phalanx-proximal"), (b, c, "phalanx-intermediate"), (c, d, "phalanx-distal"))):
        J[f.capitalize() + str(k + 1)] = (p, q, dorsal[n + s])
for k, (p, q) in enumerate((("metacarpal", "phalanx-proximal"), ("phalanx-proximal", "phalanx-distal"), ("phalanx-distal", "tip"))):
    J["Thumb" + str(k + 1)] = (head["thumb-" + p], head["thumb-" + q], dorsal["thumb-" + p])
WRIST = head["wrist"]

# ---- сетка кисти: сварить швы, сгладить
me = hand.data
hand.parent = None
for m in list(hand.modifiers): hand.modifiers.remove(m)
bpy.context.view_layer.objects.active = hand
for g in list(hand.vertex_groups):
    n = g.name
    if n.startswith("thumb"): g.name = "Thumb" + {"metacarpal": "1", "phalanx-proximal": "2", "phalanx-distal": "3", "tip": "t"}[n[6:]]
    elif "-finger-" in n:
        f, s = n.split("-finger-"); f = f.capitalize()
        g.name = f + {"metacarpal": "m", "phalanx-proximal": "1", "phalanx-intermediate": "2", "phalanx-distal": "3", "tip": "t"}[s]
    else: g.name = "Hand"
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-5)
bmesh.ops.join_triangles(bm, faces=bm.faces, angle_face_threshold=.7, angle_shape_threshold=.7)
bm.to_mesh(me); bm.free()
ss = hand.modifiers.new("s", "SUBSURF"); ss.levels = 1; ss.uv_smooth = "PRESERVE_BOUNDARIES"
bpy.ops.object.select_all(action="DESELECT"); hand.select_set(True)
bpy.ops.object.modifier_apply(modifier="s")

NAMES = ["Hand", "Arm"] + list(J)
COL = {n: i for i, n in enumerate(NAMES)}
def bone_of(n):
    if n in COL: return n
    return n[:-1] + "3" if n.endswith("t") else "Hand"

def weights(ob):
    W = np.zeros((len(ob.data.vertices), len(NAMES)))
    idx = [COL[bone_of(g.name)] for g in ob.vertex_groups]
    for v in ob.data.vertices:
        for g in v.groups: W[v.index, idx[g.group]] += g.weight
    return W / np.maximum(W.sum(1, keepdims=True), 1e-6)

def coords(me):
    a = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", a); return a.reshape(-1, 3)
def normals(me):
    a = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("normal", a); return a.reshape(-1, 3)
V = lambda p: np.array(p)

def along(P, W):
    """Для каждой точки: палец и путь от основания в фалангах (0..3); на ладони -1."""
    fam = np.stack([W[:, COL["Thumb2"]] + W[:, COL["Thumb3"]] + W[:, COL["Thumb1"]] * .5] + [W[:, [COL[f.capitalize() + str(k)] for k in (1, 2, 3)]].sum(1) for f in FINGERS], 1)
    best = fam.argmax(1); t = np.full(len(P), -1.0)
    for i, f in enumerate(["Thumb"] + [f.capitalize() for f in FINGERS]):
        pick = (best == i) & (fam[:, i] > .3)
        s = np.full(pick.sum(), -1.0); near = np.full(pick.sum(), 9.0)
        for k in range(3):
            a, b, _ = J[f + str(k + 1)]; a, b = V(a), V(b); d = b - a
            u = ((P[pick] - a) @ d) / (d @ d)
            c = np.clip(u, 0, 1.6 if k == 2 else 1)
            dist = np.linalg.norm(P[pick] - a - c[:, None] * d, axis=1)
            hit = dist < near - 1e-6; near = np.where(hit, dist, near)
            s = np.where(hit, k + (u if k == 0 else np.maximum(u, 0)), s)
        t[pick] = s
    return best, t

P = coords(hand.data); W = weights(hand)
wz = np.clip((P[:, 2] - .048) / .034, 0, 1); wz = wz * wz * (3 - 2 * wz)
W *= (1 - wz)[:, None]; W[:, COL["Arm"]] += wz
F, T = along(P, W)
# край перчатки: у пальцев 0.6 первой фаланги, у большого середина второй, у запястья z = 0.055
edge = np.where(F == 0, 1.32, .6)
g_in = np.where(T >= 0, (edge - T) * .04, .05)
g_in = np.minimum(g_in, .0655 - P[:, 2])      # > 0 внутри перчатки, метры

def sub(name, keep_vert, push=0.0):
    ob = hand.copy(); ob.data = hand.data.copy(); ob.name = name; bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
    lay = bm.verts.layers.int.new("src")
    for v in bm.verts: v[lay] = v.index
    if push:
        n0 = [v.normal.copy() for v in bm.verts]
        for v, n in zip(bm.verts, n0): v.co += n * push
    return ob, bm, lay

def cut(bm, value, level):
    """Ровный край: режет сетку по уровню поля value и убирает всё, что ниже."""
    bm.verts.ensure_lookup_table()
    f = {v: value[v.index] - level for v in bm.verts}
    edges = [e for e in bm.edges if (f[e.verts[0]] > 0) != (f[e.verts[1]] > 0)]
    new = {}
    dl = bm.verts.layers.deform.active
    for e in edges:
        a, b = e.verts; k = f[a] / (f[a] - f[b])
        new[e] = (a, k)
    for e, (a, k) in new.items():
        ne, nv = bmesh.utils.edge_split(e, a, min(max(k, .02), .98)); f[nv] = 0.0
    for face in list(bm.faces):
        zero = [v for v in face.verts if f[v] == 0.0]
        if len(zero) == 2 and any(f[v] > 0 for v in face.verts) and any(f[v] < 0 for v in face.verts):
            try: bmesh.utils.face_split(face, zero[0], zero[1])
            except ValueError: pass
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if f[v] < 0], context="VERTS")

def set_groups(ob, W):
    ob.vertex_groups.clear()
    gs = [ob.vertex_groups.new(name=n) for n in NAMES]
    order = np.argsort(-W, 1)[:, :4]
    for i in range(len(W)):
        s = sum(W[i, j] for j in order[i])
        for j in order[i]:
            if W[i, j] > .003: gs[j].add([i], float(W[i, j] / s), "REPLACE")

def nearest_weights(ob):
    from mathutils.kdtree import KDTree
    kd = KDTree(len(P))
    for i, p in enumerate(P): kd.insert(p, i)
    kd.balance()
    Q = coords(ob.data); out = np.zeros((len(Q), len(NAMES)))
    for i, q in enumerate(Q):
        s = 0
        for _, j, d in kd.find_n(q, 4):
            w = 1 / (d + 1e-5); out[i] += W[j] * w; s += w
        out[i] /= s
    return out

def move_uv(ob, x0, y0, x1, y1):
    uv = ob.data.uv_layers.active.data; a = np.empty(len(uv) * 2); uv.foreach_get("uv", a); a = a.reshape(-1, 2)
    lo, hi = a.min(0), a.max(0); a = (a - lo) / (hi - lo).max()
    a = a * (min(x1 - x0, y1 - y0) - .01) + (x0 + .005, y0 + .005)
    uv.foreach_set("uv", a.ravel().astype(np.float32))

CUT = .059
# кожа: без спрятанного под перчаткой
skin, bm, _ = sub("Skin", None); cut(bm, np.minimum(-g_in + .008, CUT - P[:, 2]), 0.0); bm.to_mesh(skin.data); bm.free()
move_uv(skin, 0, 0, .5, .5)
# перчатка: оболочка, край подвёрнут к коже
glove, bm, _ = sub("Glove", None, .0022); cut(bm, g_in, 0.0)
bm.normal_update()
rim = [e for e in bm.edges if e.is_boundary]
r = bmesh.ops.extrude_edge_only(bm, edges=rim)
vs = [v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)]
for v in vs:
    n = sum((f.normal for f in v.link_faces for _ in [0] if len(f.verts)), Vector())
    src = [e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs]
    n = src[0].normal if src else n.normalized()
    v.co -= n * .0034
bm.to_mesh(glove.data); bm.free(); move_uv(glove, .5, 0, 1, .5)

# запястье до рукава: продолжение открытого края кисти
ring = P[np.abs(P[:, 2] - CUT) < .004]; ctr = (ring.max(0) + ring.min(0)) / 2
def tube_part(name, prof, n, uvbox, fn=None):
    """prof: (z, полуось X, полуось Y). fn(z, угол) -> прибавка к радиусу."""
    mb = Mesh(); L = [0]
    for a, b in zip(prof, prof[1:]): L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    pts = []
    for z, a, b in prof:
        row = []
        for k in range(n + 1):
            t = k / n * 2 * math.pi; d = fn(z, t) if fn else 0
            row.append((ctr[0] + math.cos(t) * (a + d), ctr[1] + math.sin(t) * (b + d), z))
        pts.append(row)
    x0, y0, x1, y1 = uvbox
    U = lambda i, k: (x0 + .005 + (x1 - x0 - .01) * k / n, y0 + .005 + (y1 - y0 - .01) * L[i] / L[-1])
    for i in range(len(prof) - 1):
        for k in range(n): mb.face([pts[i][k], pts[i][k + 1], pts[i + 1][k + 1], pts[i + 1][k]], [U(i, k), U(i, k + 1), U(i + 1, k + 1), U(i + 1, k)])
    return mb.build(name, None)

rx, ry = np.ptp(ring[:, 0]) / 2, np.ptp(ring[:, 1]) / 2
wrist = tube_part("Wrist", [(CUT - .009 + i * .008, rx * (.95 + .014 * i), ry * (.95 + .014 * i)) for i in range(11)], 28, (0, .5, 1, .6))
rng = np.random.default_rng(5)
crease = [(rng.uniform(.14, .5), rng.uniform(0, 6.28), rng.uniform(.6, 1.5), rng.uniform(-.035, .035), rng.uniform(.006, .013), rng.uniform(.003, .0072)) for _ in range(46)]
def folds(z, t):
    h = 0.0
    for z0, t0, w, sl, th, am in crease:
        d = (t - t0 + math.pi) % (2 * math.pi) - math.pi
        q = (z - z0 - sl * d) / th
        h += am * math.exp(-(d / w) ** 2) * (math.exp(-q * q) - .55 * math.exp(-(q - 1.6) ** 2))
    k = min(1, max(0, (z - .135) / .04))
    return h * k + .0022 * math.sin(3 * t + z * 30) * k
prof = [(CUFF + .03, .032, .030), (CUFF + .004, .0355, .0335), (CUFF, .0385, .0365), (CUFF + .002, .0405, .0385)]
n1 = 54
for i in range(1, n1 + 1):
    z = CUFF + .002 + .40 * i / n1; k = (z - CUFF) / .40
    hem = .0016 if z < CUFF + .022 else 0
    prof.append((z, .0402 + .024 * k ** .8 + hem, .0385 + .023 * k ** .8 + hem))
sleeve = tube_part("Sleeve", prof, 44, (0, .6, 1, 1), folds)
for o in (wrist, sleeve):
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    # наружу: проверить по средней грани
    f = max(o.data.polygons, key=lambda q: q.center.z if o is wrist else q.center.z)
    if (V(f.center) - ctr) @ V(f.normal) * 1 < 0: o.data.flip_normals()

for o in (skin, glove): set_groups(o, nearest_weights(o))
for o in (wrist, sleeve):
    Wt = np.zeros((len(o.data.vertices), len(NAMES))); Wt[:, COL["Arm"]] = 1
    if o is wrist:
        z = coords(o.data)[:, 2]; k = np.clip((z - .048) / .034, 0, 1); k = k * k * (3 - 2 * k); Wt[:, COL["Arm"]] = k; Wt[:, COL["Hand"]] = 1 - k
    set_groups(o, Wt)

# ---- раскраска: плотная копия с цветом и высотой в вершинах
def fbm(P, f, seed, o=4):
    from mathutils import noise as N
    off = Vector((seed * 7.3, seed * 1.7, seed * 3.1))
    return np.array([N.fractal(Vector(p) * f + off, 1.0, 2.1, o) for p in P]) * .5 + .5

def gauss(x, w): return np.exp(-(x / w) ** 2)

def paint(ob, levels):
    d = ob.copy(); d.data = ob.data.copy(); d.name = ob.name + "_hi"; bpy.context.scene.collection.objects.link(d)
    m = d.modifiers.new("s", "SUBSURF"); m.subdivision_type = "SIMPLE" if ob in (sleeve, wrist) else "CATMULL_CLARK"; m.levels = levels; m.uv_smooth = "PRESERVE_BOUNDARIES"
    bpy.context.view_layer.objects.active = d; bpy.ops.object.select_all(action="DESELECT"); d.select_set(True); bpy.ops.object.modifier_apply(modifier="s")
    p, n = coords(d.data), normals(d.data); w = weights(d); f, t = along(p, w)
    H = np.zeros(len(p)); R = np.full(len(p), .6)
    big, mid, fine = fbm(p, 28, 1), fbm(p, 95, 2), fbm(p, 330, 3)
    dirt = smooth(big * .55 + mid * .45, .5, .72)
    if ob in (skin, wrist):
        C = mix(np.array(rgb(196, 138, 108)), np.array(rgb(180, 118, 92)), smooth(mid, .35, .7)[:, None])
        flush = np.zeros(len(p))
        for name, (a, b, up) in J.items():
            a, b, up = V(a), V(b), V(up); ax = (b - a) / np.linalg.norm(b - a); up = up - ax * (up @ ax); up /= np.linalg.norm(up); side = np.cross(ax, up)
            q = p - a; x, y, z = q @ ax, q @ up, q @ side
            on = (np.abs(x) < .013) & (np.hypot(y, z) < .016) & (w[:, COL["Hand"]] < .9)
            face = (n @ up)
            back = on * np.clip(face, 0, 1); pal = on * np.clip(-face, 0, 1)
            # складки на суставах: сверху частые, снизу одна-две глубокие
            H += back * (-.00055 * gauss(x, .0011) - .00045 * gauss(x - .0034, .0009) - .00045 * gauss(x + .0033, .0009) - .0003 * gauss(x - .0062, .0009) + .0008 * gauss(x, .006))
            H += pal * (-.0010 * gauss(x, .0010) - .0006 * gauss(x - .0028, .0009))
            flush = np.maximum(flush, back * gauss(x, .007))
            if name.endswith("3"):
                L = np.linalg.norm(b - a); q = p - b; big_n = 1.25 if name[0] == "T" else (.82 if name[0] == "P" else 1)
                x, z = (q @ ax + .0005) / (.0066 * big_n), (q @ side) / (.0054 * big_n)
                e = np.maximum(np.abs(x) ** 2.6 + np.abs(z) ** 2.6, 0) ** (1 / 2.6)
                nail = smooth(1.06 - e, 0, .12) * (face > .12) * (np.abs(q @ up) < .02)
                fold = gauss(e - 1.1, .12) * (face > .05) * (np.abs(q @ up) < .02)
                H += nail * .0004 - fold * .0007
                free = nail * smooth(x, .72, .84)
                C = mix(C, np.array(rgb(206, 158, 136)), (nail * .8)[:, None]); C = mix(C, np.array(rgb(120, 104, 84)), (free * .85)[:, None])
                C = mix(C, np.array(rgb(70, 44, 32)), (fold * .65)[:, None]); R = np.where(nail > .5, .36, R)
        C = mix(C, np.array(rgb(178, 88, 68)), (flush * .55)[:, None])
        C = mix(C, np.array(rgb(92, 66, 48)), (dirt * .3)[:, None])
        C = mix(C, np.array(rgb(64, 46, 34)), (np.clip(-H / .001, 0, 1) * .7)[:, None])
        # грязь у края перчатки
        g = np.where(t >= 0, (t - np.where(f == 0, 1.32, .6)) * .04, 1); C = mix(C, np.array(rgb(58, 42, 32)), (gauss(np.clip(g, 0, 1), .0035) * .6)[:, None])
        H += (fine - .5) * .00035 + (mid - .5) * .0004; R += dirt * .15; kind = 0
    elif ob is glove:
        C = mix(np.array(rgb(46, 43, 41)), np.array(rgb(30, 28, 27)), smooth(mid, .35, .65)[:, None])
        g = np.where(t >= 0, (np.where(f == 0, 1.32, .6) - t) * .04, .05); g = np.minimum(g, .0655 - p[:, 2])
        H += .0009 * smooth(.006 - g, 0, .0012) - .0011 * gauss(g - .0062, .0005)      # кант и прострочка
        st = gauss(g - .0044, .00045) * (np.sin((p[:, 0] + p[:, 1] * 1.3 + p[:, 2] * .9) * 2400) > -.2); H += st * .0004
        C = mix(C, np.array(rgb(96, 90, 80)), (st * .55)[:, None])
        band = smooth(p[:, 2], .036, .0375) * smooth(.0605 - p[:, 2], 0, .0015); H += band * .0014                # ремешок
        C = mix(C, np.array(rgb(38, 37, 36)), (band * .6)[:, None])
        back = np.clip(n[:, 0], 0, 1); pal = np.clip(-n[:, 0], 0, 1)
        for k, fn in enumerate(FINGERS):                     # костяшки и швы на тыльной стороне
            a = V(J[fn.capitalize() + "1"][0]); q = p - a
            H += back * .0011 * np.exp(-(q[:, 1] ** 2 + q[:, 2] ** 2) / .0075 ** 2)
            if k < 3:
                b = V(J[FINGERS[k + 1].capitalize() + "1"][0]); y = (a[1] + b[1]) / 2 + (p[:, 2] - a[2]) * -.12
                seam = gauss(p[:, 1] - y, .0006) * (p[:, 2] < .026) * (p[:, 2] > a[2] - .005) * (back > .3); H -= seam * .001; C = mix(C, np.array(rgb(20, 19, 18)), (seam * .7)[:, None])
        wr = np.sin(p[:, 2] * 620 + big * 9 + p[:, 1] * 160); H += np.clip(wr, 0, 1) ** 3 * .0005 * (1 - band) * (g > .008)
        worn = smooth(back * .5 + mid * .6 + H * 260, .72, 1.05); C = mix(C, np.array(rgb(104, 88, 70)), (worn * .25)[:, None])
        C = mix(C, np.array(rgb(86, 72, 54)), (dirt * pal * .25)[:, None]); H += (fine - .5) * .0004; R = .52 + dirt * .25 + worn * .12; kind = 1
    else:
        C = mix(np.array(rgb(92, 78, 52)), np.array(rgb(70, 60, 42)), smooth(big, .3, .7)[:, None])
        z = p[:, 2]; rad = np.hypot(p[:, 0] - ctr[0], p[:, 1] - ctr[1]); base = .0402 + .024 * np.clip((z - CUFF) / .4, 0, 1) ** .8
        up = np.clip((rad - base) / .006, -1, 1)
        C = mix(C, np.array(rgb(128, 110, 78)), (np.clip(up, 0, 1) * .45)[:, None]); C = mix(C, np.array(rgb(40, 34, 24)), (np.clip(-up, 0, 1) * .55)[:, None])
        for s in (CUFF + .019, CUFF + .0235):
            q = gauss(z - s, .0007); H -= q * .0007; C = mix(C, np.array(rgb(44, 37, 26)), (q * .6)[:, None])
        C = mix(C, np.array(rgb(46, 38, 27)), (gauss(z - CUFF, .008) * (.35 + .5 * mid))[:, None])
        C = mix(C, np.array(rgb(52, 44, 32)), (dirt * .28)[:, None]); R = np.full(len(p), .9); kind = 2
    ca = d.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); ca.data.foreach_set("color", np.c_[np.clip(C, 0, 1), np.ones(len(p))].astype(np.float32).ravel())
    ha = d.data.attributes.new("H", "FLOAT", "POINT"); ha.data.foreach_set("value", (H * 1000).astype(np.float32))
    ra = d.data.attributes.new("R", "FLOAT", "POINT"); ra.data.foreach_set("value", np.clip(R, .05, 1).astype(np.float32))
    d.data.materials.clear(); d.data.materials.append(shader(kind)); return d

IMG = {}
def image(n, srgb):
    if n not in IMG:
        i = bpy.data.images.new("hands_" + n, TEXSIZE, TEXSIZE, alpha=False); i.colorspace_settings.name = "sRGB" if srgb else "Non-Color"; IMG[n] = i
    return IMG[n]

def shader(kind):
    m = bpy.data.materials.new("hi%d" % kind); m.use_nodes = True; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); L = nt.links.new
    def attr(n): a = nt.nodes.new("ShaderNodeAttribute"); a.attribute_name = n; return a
    b1 = nt.nodes.new("ShaderNodeBump"); b1.inputs["Distance"].default_value = .001; L(attr("H").outputs["Fac"], b1.inputs["Height"])
    if kind == 2:
        uv = nt.nodes.new("ShaderNodeUVMap"); uv.uv_map = "UVMap"; hs = []
        for ax in ("X", "Y"):
            wv = nt.nodes.new("ShaderNodeTexWave"); wv.bands_direction = ax; wv.inputs["Scale"].default_value = 62 if ax == "X" else 150; wv.inputs["Distortion"].default_value = .4; L(uv.outputs[0], wv.inputs["Vector"]); hs.append(wv)
        add = nt.nodes.new("ShaderNodeMath"); L(hs[0].outputs["Fac"], add.inputs[0]); L(hs[1].outputs["Fac"], add.inputs[1]); src = add.outputs[0]; amt = .00022
    else:
        vo = nt.nodes.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 900 if kind == 0 else 620; tc = nt.nodes.new("ShaderNodeTexCoord"); L(tc.outputs["Object"], vo.inputs["Vector"]); src = vo.outputs["Distance"]; amt = .00012 if kind == 0 else .00024
    b2 = nt.nodes.new("ShaderNodeBump"); b2.inputs["Distance"].default_value = amt; L(src, b2.inputs["Height"]); L(b1.outputs["Normal"], b2.inputs["Normal"])
    L(b2.outputs["Normal"], b.inputs["Normal"]); L(attr("R").outputs["Fac"], b.inputs["Roughness"])
    em = nt.nodes.new("ShaderNodeEmission"); L(attr("Col").outputs["Color"], em.inputs[0]); em.name = "Emit"
    t = nt.nodes.new("ShaderNodeTexImage"); t.name = "Bake"; m["bsdf"] = b.name; return m

his = [paint(o, l) for o, l in ((skin, 1 if FAST else 2), (glove, 1 if FAST else 2), (wrist, 2), (sleeve, 2))]
sc = bpy.context.scene; sc.render.engine = "CYCLES"; gpu(); sc.cycles.samples = 12; sc.render.bake.margin = 12; sc.render.bake.use_clear = False
def bake(kind, name, srgb):
    img = image(name, srgb); sc.cycles.samples = {"EMIT": 4, "NORMAL": 4, "ROUGHNESS": 1}[kind]
    for o in his:
        nt = o.data.materials[0].node_tree; out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"); nt.nodes["Bake"].image = img; nt.nodes.active = nt.nodes["Bake"]
        nt.links.new((nt.nodes["Emit"] if kind == "EMIT" else nt.nodes[o.data.materials[0]["bsdf"]]).outputs[0], out.inputs[0])
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.object.bake(type=kind)
    img.filepath_raw = os.path.join(TEX, "hands_" + name + ".png"); img.file_format = "PNG"; img.save(); return img
c, n, r = bake("EMIT", "color", True), bake("NORMAL", "normal", False), bake("ROUGHNESS", "rough", False)
for o in his: bpy.data.objects.remove(o)
bpy.data.objects.remove(hand); bpy.data.objects.remove(arm0)
mat = material("ZoneArm", c, n, r)

# ---- сборка: одна сетка, скелет, вторая рука зеркалом
for o in (skin, glove, wrist, sleeve): o.data.materials.clear(); o.data.materials.append(mat); o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
bpy.ops.object.select_all(action="DESELECT")
for o in (skin, glove, wrist, sleeve): o.select_set(True)
bpy.context.view_layer.objects.active = skin; bpy.ops.object.join(); right = skin; right.name = right.data.name = "ArmR"
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))      # Roblox (x, y, z) -> Blender (x, -z, y)

def finish(ob, side):
    M = Matrix.Diagonal((-1, 1, 1)) if side == "L" else Matrix.Identity(3); X = C @ M
    ob.data.transform((X * SCALE).to_4x4())
    if side == "L": ob.data.flip_normals()
    ad = bpy.data.armatures.new("Rig" + side); a = bpy.data.objects.new("Rig" + side, ad); bpy.context.scene.collection.objects.link(a)
    bpy.context.view_layer.objects.active = a; bpy.ops.object.mode_set(mode="EDIT")
    def bone(n, p, q, up, parent):
        b = ad.edit_bones.new(n); b.head, b.tail = X @ (Vector(p) * SCALE), X @ (Vector(q) * SCALE); b.align_roll(X @ Vector(up)); b.parent = ad.edit_bones[parent] if parent else None
    bone("Hand", WRIST, J["Middle1"][0], (1, 0, 0), None); bone("Arm", WRIST, WRIST + Vector((0, 0, .3)), (1, 0, 0), "Hand")
    for nme, (p, q, up) in J.items(): bone(nme, p, q, up, "Hand" if nme.endswith("1") else nme[:-1] + str(int(nme[-1]) - 1))
    bpy.ops.object.mode_set(mode="OBJECT"); ob.parent = a; md = ob.modifiers.new("rig", "ARMATURE"); md.object = a; return a

left = right.copy(); left.data = right.data.copy(); left.name = left.data.name = "ArmL"; bpy.context.scene.collection.objects.link(left)
rigs = [finish(right, "R"), finish(left, "L")]
print("TRIS", tris(right), "VERTS", len(right.data.vertices))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "hands.blend"))
for ob, rig in ((right, rigs[0]), (left, rigs[1])):
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); rig.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, ob.name.lower() + ".glb"), export_format="GLB", use_selection=True, export_yup=True, export_skins=True, export_animations=False, export_apply=False, export_image_format="AUTO", export_influence_nb=4)
