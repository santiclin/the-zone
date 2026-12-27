"""Иконка (1024x1024) и обложка (1920x1080) игры: сталкер в капюшоне и противогазе на фоне горящей ЧАЭС.
Капюшон, маска и АК-74 — модели проекта, задник — кадр из игры (art/shots/npp_day.jpg, npp_emission.jpg).
blender -b --factory-startup --python scripts/blender/promo.py -- icon|thumb [выборок] [масштаб %]
Надпись накладывает scripts/ui/promo_title.py."""
import bpy, sys, os, math, random
import numpy as np
from mathutils import Vector, noise, Euler
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import ROOT, gpu
A = sys.argv[sys.argv.index("--") + 1:]
WHAT = A[0]; SAMPLES = int(A[1]) if len(A) > 1 else 160; PCT = int(A[2]) if len(A) > 2 else 100
WIDE = WHAT == "thumb"
OUT = os.path.join(ROOT, "art", "out"); TEX = os.path.join(ROOT, "art", "tex"); SHOTS = os.path.join(ROOT, "art", "shots")
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
V = Vector


def image(path, data=False):
    im = bpy.data.images.load(path)
    if data: im.colorspace_settings.name = "Non-Color"
    return im


def cloth(name, tint, scale, bump=.5):
    """Ткань: карта из игры кубической проекцией, грязь пятнами."""
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; L = nt.links
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = .92
    co = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (scale,) * 3
    L.new(co.outputs["Object"], mp.inputs[0])
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = image(os.path.join(TEX, "Fabric_c.png")); t.projection = "BOX"; t.projection_blend = .3; L.new(mp.outputs[0], t.inputs[0])
    n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 5.5; n.inputs["Detail"].default_value = 9; L.new(co.outputs["Object"], n.inputs[0])
    r = nt.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .4; r.color_ramp.elements[1].position = .64
    r.color_ramp.elements[0].color = (*[c * .55 for c in tint], 1); r.color_ramp.elements[1].color = (*tint, 1); L.new(n.outputs[0], r.inputs[0])
    x = nt.nodes.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; x.inputs[0].default_value = 1
    L.new(t.outputs[0], x.inputs[6]); L.new(r.outputs[0], x.inputs[7])
    g = nt.nodes.new("ShaderNodeVectorMath"); g.operation = "SCALE"; g.inputs[3].default_value = 1.9; L.new(x.outputs[2], g.inputs[0]); L.new(g.outputs[0], b.inputs["Base Color"])
    n2 = nt.nodes.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 60; n2.inputs["Detail"].default_value = 4; L.new(co.outputs["Object"], n2.inputs[0])
    bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump; bp.inputs["Distance"].default_value = .012
    L.new(n2.outputs[0], bp.inputs["Height"]); L.new(bp.outputs[0], b.inputs["Normal"])
    return m


def plain(name, color, rough, metal=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    return m


def mesh(name, vs, fs, mat, smooth=True, sub=0):
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.update()
    ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob); me.materials.append(mat)
    for p in me.polygons: p.use_smooth = smooth
    if sub: md = ob.modifiers.new("s", "SUBSURF"); md.levels = md.render_levels = sub
    return ob


def bring(file):
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, file))
    return [o for o in bpy.data.objects if o not in old]


CANVAS = cloth("canvas_dark", (.27, .25, .17), 2.2)
JACKET = cloth("jacket", (.135, .145, .10), 2.4, .8)
STRAP = cloth("strap", (.12, .10, .07), 3, .4)

# ---------------------------------------------------------------- голова
gear = [o for o in bring("gear_drift_c.glb") if o.type == "MESH"]
lens_pts = None
for o in gear:
    if "hood" in o.name:
        o.data.materials.clear(); o.data.materials.append(CANVAS)
        md = o.modifiers.new("s", "SUBSURF"); md.levels = md.render_levels = 2
    elif "lens" in o.name: lens_pts = [o.matrix_world @ v.co for v in o.data.vertices]; o.hide_render = True
    elif "rubber" in o.name:
        o.data.materials.clear(); o.data.materials.append(plain("rub", (.022, .023, .022), .42))
        md = o.modifiers.new("s", "SUBSURF"); md.levels = md.render_levels = 1
    else: o.data.materials.clear(); o.data.materials.append(plain("steel", (.07, .07, .065), .38, .8))
hood = next(o for o in gear if "hood" in o.name)
hp = [hood.matrix_world @ v.co for v in hood.data.vertices]
lo = V([min(p[i] for p in hp) for i in range(3)]); hi = V([max(p[i] for p in hp) for i in range(3)])
print("HOOD", lo, hi)

# стёкла: выпуклые, тёмные, зеркальные
GLASS = plain("glass", (.012, .010, .008), .035); next(n for n in GLASS.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Specular IOR Level"].default_value = 1.0
GLASS.node_tree.nodes["Principled BSDF"].inputs["Coat Weight"].default_value = 1
GLASS.node_tree.nodes["Principled BSDF"].inputs["Coat IOR"].default_value = 2.6
GLASS.node_tree.nodes["Principled BSDF"].inputs["Coat Roughness"].default_value = .02
for side in (-1, 1):
    ps = [p for p in lens_pts if p.x * side > 0]; c = sum(ps, V()) / len(ps); r = max((p - c).length for p in ps)
    cov = np.cov(np.array([list(p - c) for p in ps]).T); w, vec = np.linalg.eigh(cov); n = V(vec[:, 0]);
    if n.y > 0: n = -n
    print("LENS", side, c, r, n)
    q = n.to_track_quat("Z", "Y"); vs, fs = [], []; K, H = 48, 12
    for i in range(H + 1):
        a = i / H * math.pi / 2
        for k in range(K):
            t = k / K * math.tau
            vs.append(c + q @ V((math.cos(t) * math.sin(a) * r, math.sin(t) * math.sin(a) * r, math.cos(a) * r * .34)) - n * .004)
    for i in range(H):
        for k in range(K): fs.append((i * K + k, i * K + (k + 1) % K, (i + 1) * K + (k + 1) % K, (i + 1) * K + k))
    mesh("lens", vs, fs, GLASS)
# голова внутри капюшона: только чтобы не было дыр
bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1, location=(0, (lo.y + hi.y) / 2 + .02, (lo.z + hi.z) / 2 + .02))
hd = bpy.context.object; hd.scale = (.27, .30, .44); hd.data.materials.append(plain("skin", (.006, .005, .005), 1)); hd.visible_glossy = False

# ---------------------------------------------------------------- куртка: сечения от шеи до пояса
base = lo.z + .16; cy = (lo.y + hi.y) / 2 + .10
rows = [(.12, .30, .29, 2.0), (.04, .34, .33, 2.0), (-.05, .46, .37, 2.1), (-.14, .66, .41, 2.1), (-.26, .84, .45, 2.2), (-.44, .95, .49, 2.3), (-.72, .98, .52, 2.4), (-1.1, .95, .54, 2.5), (-1.6, .92, .54, 2.5), (-2.2, .92, .56, 2.5)]
K, FINE = 160, 12; vs, fs = [], []
def lerp(a, b, t): return a + (b - a) * t
prof = []
for a, b in zip(rows, rows[1:]):
    for i in range(FINE):
        t = i / FINE; prof.append([lerp(p, q, t) for p, q in zip(a, b)])
prof = np.array(prof)
for _ in range(10): prof[1:-1] = (prof[:-2] + 2 * prof[1:-1] + prof[2:]) / 4
for z, rx, ry, e in prof:
    for k in range(K):
        t = k / K * math.tau; c, s = math.cos(t), math.sin(t)
        x = math.copysign(abs(c) ** (2 / e), c) * rx; y = math.copysign(abs(s) ** (2 / e), s) * ry
        p = V((x, y, z)); d = V((x / rx, y / ry, .3)).normalized()
        f = noise.fractal(V((x * 1.6, y * 1.6, z * 3.2)), 1, 2, 4) * .045 + (1 - abs(noise.noise(V((x * 2.4 + z * 1.8, y * 2, z * 5.2))))) ** 5 * .038 + (1 - abs(noise.noise(V((x * 4 - z * 3, y * 3, z * 7 + 9))))) ** 6 * .022
        p += d * f * min(1, max(0, (.12 - z) * 3)); vs.append((p.x, p.y + cy, p.z + base))
R = len(prof)
for i in range(R - 1):
    for k in range(K): fs.append((i * K + k, (i + 1) * K + k, (i + 1) * K + (k + 1) % K, i * K + (k + 1) % K))
jacket = mesh("jacket", vs, fs, JACKET, sub=1)
for s_ in (-1, 1):  # рукава
    vs, fs = [], []; Ka, Na = 64, 60
    for i in range(Na + 1):
        t = i / Na; c = V((s_ * (.70 + .30 * math.sin(min(t * 2.2, 1) * math.pi / 2)), cy + .02, base - .22 - t * 2.0)); rr = .30 * math.sin(min(1, t * 4.5 + .12) * math.pi / 2) * (1 - t * .15)
        for k in range(Ka):
            a = k / Ka * math.tau; d = V((math.cos(a), math.sin(a), 0)); q = c + d * rr
            f = (1 - abs(noise.noise(V((q.x * 2, q.y * 2 + s_ * 5, q.z * 5 + q.x * 2))))) ** 5 * .06
            vs.append(q + d * f)
    for i in range(Na):
        for k in range(Ka): fs.append((i * Ka + k, (i + 1) * Ka + k, (i + 1) * Ka + (k + 1) % Ka, i * Ka + (k + 1) % Ka))
    fs.append(tuple(range(Ka))); mesh("sleeve", vs, fs, JACKET, sub=1)


def band(pts, width, thick, mat):
    """Лента по точкам, прижатая к куртке лучом спереди."""
    dg = bpy.context.evaluated_depsgraph_get(); ev = jacket.evaluated_get(dg); vs, fs = [], []; N = 60
    for i in range(N + 1):
        t = i / N * (len(pts) - 1); j = min(int(t), len(pts) - 2); u = t - j; p = V(pts[j]).lerp(V(pts[j + 1]), u)
        d = (V(pts[j + 1]) - V(pts[j])).normalized(); side = V((-d.y, d.x))
        for s, lift in ((-1, 0), (-.96, thick), (.96, thick), (1, 0)):
            q = p.to_2d() + side * s * width / 2 if len(p) > 2 else p + side * s * width / 2
            hit, loc, nor, _ = ev.ray_cast(V((q.x, -6, q.y)), V((0, 1, 0)))
            loc = loc if hit else V((q.x, cy, q.y)); vs.append(loc + (nor if hit else V((0, -1, 0))) * lift)
    for i in range(N):
        for k in range(3): fs.append((i * 4 + k, i * 4 + k + 1, (i + 1) * 4 + k + 1, (i + 1) * 4 + k))
    return mesh("band", vs, fs, mat)


bpy.context.view_layer.update()
band([(.50, base - .10), (.36, base - .7), (.28, base - 2.0)], .14, .04, STRAP)
band([(-.50, base - .10), (-.36, base - .7), (-.28, base - 2.0)], .14, .04, STRAP)
band([(0, base + .02), (.01, base - .8), (0, base - 2.0)], .10, .018, JACKET)
band([(0, base + .02), (.01, base - .8), (0, base - 2.0)], .022, .026, plain("zip", (.10, .09, .07), .35, .9))
for s_ in (-1, 1):  # подсумки на груди
    band([(s_ * .20, base - .98), (s_ * .60, base - .98)], .42, .10, STRAP)
    band([(s_ * .18, base - .84), (s_ * .62, base - .84)], .16, .125, CANVAS)
vs, fs = [], []; Kc, Hc = 96, 10  # поднятый ворот
for i in range(Hc + 1):
    t = i / Hc; z = -.16 + t * .36
    for k in range(Kc):
        a = k / Kc * math.tau; rr = .47 - t * .11 + .02 * math.sin(a * 5 + t * 3) + noise.noise(V((math.cos(a) * 2, math.sin(a) * 2, t * 2))) * .05
        gap = max(0, 1 - abs(((a - 1.5 * math.pi + math.pi) % math.tau) - math.pi) / .55)
        vs.append((math.cos(a) * rr, math.sin(a) * rr * .86 + cy - gap * .02, base + z - gap * t * .20))
for i in range(Hc):
    for k in range(Kc): fs.append((i * Kc + k, i * Kc + (k + 1) % Kc, (i + 1) * Kc + (k + 1) % Kc, (i + 1) * Kc + k))
col = mesh("collar", vs, fs, JACKET, sub=1); md = col.modifiers.new("t", "SOLIDIFY"); md.thickness = .045; md.offset = 1
for x in (.375, -.375):  # пряжки
    bpy.ops.mesh.primitive_cube_add(size=1); b = bpy.context.object; b.scale = (.18, .045, .10)
    dg = bpy.context.evaluated_depsgraph_get(); hit, loc, nor, _ = jacket.evaluated_get(dg).ray_cast(V((x, -6, base - .52)), V((0, 1, 0)))
    b.location = loc + V((0, -.075, 0)); b.rotation_euler = (0, -.24 if x > 0 else .24, 0); b.data.materials.append(plain("buckle", (.05, .05, .045), .4, .7))
    md = b.modifiers.new("b", "BEVEL"); md.width = .02; md.segments = 3

# ---------------------------------------------------------------- АК-74 за спиной, стволом вверх
gun = bpy.data.objects.new("gun", None); sc.collection.objects.link(gun)
for o in bring("ak74.glb"):
    if o.type == "MESH": o.parent = gun
gun.scale = (1.15,) * 3
gun.rotation_euler = Euler((math.radians(74), math.radians(0), math.radians(200)))
gun.location = (.56, cy + .66, base - (.32 if WIDE else .14))

# ---------------------------------------------------------------- задник и отражение
def screen(path, w, loc, rot, power, blur=0, sat=1.0, tint=(1, 1, 1)):
    im = image(path); W, H = im.size
    if blur:
        a = np.array(im.pixels[:], dtype=np.float32).reshape(H, W, 4)
        for ax in (0, 1):
            k = np.exp(-np.linspace(-2.2, 2.2, 2 * blur + 1) ** 2); k /= k.sum()
            pad = np.pad(a, [(blur, blur) if i == ax else (0, 0) for i in range(3)], mode="edge"); acc = np.zeros_like(a)
            for i, q in enumerate(k): acc += q * (pad[i:i + H] if ax == 0 else pad[:, i:i + W])
            a = acc
        im = bpy.data.images.new("soft", W, H); im.pixels = a.ravel().tolist()
    h = w * H / W; m = bpy.data.materials.new("screen"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = im; hs = nt.nodes.new("ShaderNodeHueSaturation"); hs.inputs["Saturation"].default_value = sat
    mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1; mx.inputs[7].default_value = (*tint, 1)
    e = nt.nodes.new("ShaderNodeEmission"); e.inputs[1].default_value = power; o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(t.outputs[0], hs.inputs["Color"]); nt.links.new(hs.outputs[0], mx.inputs[6]); nt.links.new(mx.outputs[2], e.inputs[0]); nt.links.new(e.outputs[0], o.inputs[0])
    me = bpy.data.meshes.new("screen"); me.from_pydata([(-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new(); [setattr(uv.data[i], "uv", c) for i, c in enumerate(((0, 0), (1, 0), (1, 1), (0, 1)))]
    ob = bpy.data.objects.new("screen", me); me.materials.append(m); sc.collection.objects.link(ob); ob.location = loc; ob.rotation_euler = rot
    return ob


face = V((0, lo.y, (lo.z + hi.z) / 2 + .02))
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
if WIDE:
    look = face + V((-1.08, 0, -.22)); cam.location = look + V((.55, -5.0, -.20)); cam.data.lens = 50
else:
    look = face + V((.04, 0, -.13)); cam.location = look + V((.34, -4.0, -.14)); cam.data.lens = 80
cam.rotation_euler = (look - cam.location).to_track_quat("-Z", "Y").to_euler()
view = (look - cam.location).normalized()
D = 14; dist = (look - cam.location).length + D; half = dist * 18 / cam.data.lens
bw = half * 2 * (1.32 if WIDE else 2.3)
bg = screen(os.path.join(SHOTS, "npp_day.jpg"), bw, look + view * D + V((.5, 0, -.35) if WIDE else (-2.0, 0, .35)), (cam.rotation_euler.x - math.pi / 2, 0, cam.rotation_euler.z), 1.25, 1 if WIDE else 3, 1.35, (1.15, .96, .82))
for a in ("visible_diffuse", "visible_glossy"): setattr(bg, a, False)
fire = screen(os.path.join(SHOTS, "npp_emission.jpg"), 46, (2.0, cam.location.y - 5, face.z + 3.5), (0, 0, math.pi), 6.0, 0, 1.3, (1.3, .8, .55))
fire.visible_camera = False; fire.visible_diffuse = False


# ---------------------------------------------------------------- свет
def area(loc, at, size, power, color):
    l = bpy.data.lights.new("a", "AREA"); l.size = size; l.energy = power; l.color = color
    o = bpy.data.objects.new("a", l); sc.collection.objects.link(o); o.location = loc; o.rotation_euler = (V(at) - V(loc)).to_track_quat("-Z", "Y").to_euler(); o.visible_glossy = size < 1.5
area((-2.6, 2.6, face.z + 1.6), face, 1.4, 900, (1, .42, .13))      # пожар сзади слева
area((2.6, 2.2, face.z + 1.0), face, 1.4, 260, (1, .46, .17))       # пожар сзади справа
area((-2.4, -3.0, face.z + 2.2), face + V((0, 0, .1)), 2.2, 250, (.66, .76, .92))  # пасмурное небо
area((2.2, -3.2, face.z - .4), face, 2.5, 60, (1, .62, .36))
sc.world = bpy.data.worlds.new("w"); sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.05, .06, .07, 1); sc.world.node_tree.nodes["Background"].inputs[1].default_value = .6

# искры
rng = random.Random(11); E = bpy.data.materials.new("ember"); E.use_nodes = True; nt = E.node_tree; nt.nodes.clear()
e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (1, .30, .05, 1); e.inputs[1].default_value = 26; o = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(e.outputs[0], o.inputs[0])
vs, fs = [], []
right = view.cross(V((0, 0, 1))).normalized(); up = right.cross(view)
for i in range(70 if WIDE else 34):
    d = rng.uniform(-2.2, 7); half_d = ((look - cam.location).length + d) * 18 / cam.data.lens
    p = look + view * d + right * rng.uniform(-1, 1) * half_d + up * (rng.uniform(-1, 1) * half_d * (.6 if WIDE else 1))
    q = p - (cam.location + (face - cam.location) * ((p - cam.location).dot(view) / (face - cam.location).dot(view)))
    if d < .5 and q.length < .62: continue  # лицо не закрывать
    r = rng.uniform(.002, .0065) * (1 + max(d, 0) * .18); w = Euler([rng.uniform(0, 6) for _ in range(3)]).to_matrix(); n0 = len(vs)
    vs += [p + w @ (V(c) * r) for c in ((3.2, 0, 0), (0, 1, 0), (-3.2, 0, 0), (0, -1, 0), (0, 0, .7), (0, 0, -.7))]
    fs += [tuple(n0 + j for j in f) for f in ((0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5))]
em = mesh("embers", vs, fs, E, False); em.visible_diffuse = False

cam.data.dof.use_dof = True; cam.data.dof.focus_distance = (V((.0, lo.y + .03, face.z)) - cam.location).length; cam.data.dof.aperture_fstop = .9 if not WIDE else 1.4
sc.render.engine = "CYCLES"; gpu(); sc.cycles.samples = SAMPLES; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = (1920, 1080) if WIDE else (1024, 1024); sc.render.resolution_percentage = PCT
sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; sc.view_settings.exposure = .25
sc.render.image_settings.file_format = "PNG"; sc.render.filepath = os.path.join(ROOT, "art", "promo", WHAT + "_raw.png")
bpy.ops.render.render(write_still=True)
