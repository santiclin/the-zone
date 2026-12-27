"""Деревья, кусты и трава. blender -b --factory-startup --python scripts/blender/vegetation.py -- [textures] [preview]"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Vector, Quaternion

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


# ================================================================ кора
def bark():
    H, W = 1024, 512
    # сосна: крупные вертикальные пластины, книзу серо-бурые
    f1, f2 = worley(H // 2, W, 70, 3)
    f1, f2 = np.repeat(f1, 2, 0), np.repeat(f2, 2, 0)
    warp = noise(H, W, 6, 4, 4, stretch=(3, 1))
    crack = smooth(f2 - f1 + (warp - .5) * .35, 0.0, 0.32)
    fine = noise(H, W, 40, 5, 4, .6, stretch=(5, 1))
    h = crack * .75 + fine * .25
    col = ramp(h, (0, rgb(26, 21, 18)), (.35, rgb(62, 50, 42)), (.7, rgb(104, 86, 72)), (1, rgb(134, 116, 100)))
    moss = smooth(noise(H, W, 5, 6), .62, .85) * .45
    col = mix(col, rgb(70, 76, 46) * (.5 + fine[..., None] * .7), moss)
    save("bark_pine", col); save("bark_pine_n", normal_map(h, 5), False); save("bark_pine_r", .8 + .18 * (1 - h), False)

    # берёза: белёсая береста, тёмные чечевички и чёрные разрывы
    base = noise(H, W, 5, 11, 5, .55, stretch=(1, 2.5))
    fine = noise(H, W, 60, 12, 3, .6, stretch=(.35, 4))
    col = ramp(base * .7 + fine * .3, (0, rgb(128, 122, 112)), (.5, rgb(176, 171, 160)), (1, rgb(205, 201, 190)))
    dash = smooth(noise(H, W, 24, 13, 2, .5, stretch=(.32, 3.2)), .72, .8)
    f1, f2 = worley(H, W, 16, 15)
    edge = noise(H, W, 14, 16, 4, .6)
    patch = smooth(-f1 + edge * .5, -.12, .06)
    dark = np.maximum(dash * .8, patch)
    col = mix(col, rgb(34, 30, 27) * (.7 + fine[..., None] * .7), dark)
    stain = smooth(noise(H, W, 4, 17), .55, .9) * .35
    col = mix(col, rgb(96, 98, 74), stain)
    h = (1 - dark) * .7 + fine * .3
    save("bark_birch", col); save("bark_birch_n", normal_map(h, 3), False); save("bark_birch_r", .62 + .3 * dark, False)

    # сухостой: серебристая голая древесина с продольными трещинами
    grain = noise(H, W, 46, 21, 5, .65, stretch=(14, 1))
    split = smooth(noise(H, W, 20, 22, 3, .5, stretch=(12, 1)), .68, .78)
    h = grain * .7 * (1 - split) + .3 * (1 - split)
    col = ramp(h, (0, rgb(24, 21, 19)), (.4, rgb(74, 68, 61)), (.75, rgb(118, 111, 102)), (1, rgb(148, 142, 132)))
    left = smooth(noise(H, W, 4, 23), .6, .75)
    col = mix(col, rgb(52, 42, 35) * (.6 + grain[..., None] * .8), left * .8)
    save("bark_dead", col); save("bark_dead_n", normal_map(h, 5), False); save("bark_dead_r", .85 + .1 * (1 - h), False)


# ================================================================ ветки: рендер настоящей геометрии с альфой
def flat(name, c, rough=.8, trans=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*[((x / 255) ** 2.2) for x in c], 1)
    b.inputs["Roughness"].default_value = rough
    return m


def render_card(name, size=1024):
    """Ортокамера сверху на квадрат 1x1 с центром в (0, .5)."""
    sc = bpy.context.scene
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 1
    cam.location = (0, .5, 5)
    sc.collection.objects.link(cam); sc.camera = cam
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (1, 1, 1, 1); bg.inputs[1].default_value = .95
    s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = .9
    s.rotation_euler = (.5, .3, 0); sc.collection.objects.link(s)
    sc.render.engine = "CYCLES"; gpu(); sc.cycles.samples = 40; sc.cycles.use_denoising = False
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = size
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    raw = os.path.join(TEX, name + "_raw.png")
    sc.render.filepath = raw
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(raw)
    a = np.empty(size * size * 4, np.float32); im.pixels.foreach_get(a)
    a = a.reshape(size, size, 4)[::-1].copy()
    # цвет растекается под прозрачные места: иначе вокруг листьев светлая кайма
    c, al = a[..., :3] , a[..., 3:]
    acc, wt = c * al, al.copy()
    mean = acc.sum((0, 1)) / wt.sum()
    for r in (1, 2, 4, 8, 16, 32):
        for ax in (0, 1):
            acc = acc + np.roll(acc, r, ax) * .5 + np.roll(acc, -r, ax) * .5
            wt = wt + np.roll(wt, r, ax) * .5 + np.roll(wt, -r, ax) * .5
    fill = np.where(wt > 1e-3, acc / np.maximum(wt, 1e-3), mean)
    out = np.dstack([np.where(al > .6, c, fill), al[..., 0]])
    save(name, out)
    os.remove(raw)


def stick(m, a, b, r0, r1, n=5):
    a, b = Vector(a), Vector(b)
    d = (b - a)
    if d.length < 1e-6: return
    q = d.to_track_quat("Z", "Y")
    ring = lambda c, r: [c + q @ Vector((math.cos(i * 2 * math.pi / n) * r, math.sin(i * 2 * math.pi / n) * r, 0)) for i in range(n)]
    A, B = ring(a, r0), ring(b, r1)
    for i in range(n):
        j = (i + 1) % n
        m.face([A[i], A[j], B[j], B[i]], [(0, 0)] * 4)


def curve(rng, start, ang, length, seg, bend, droop=0):
    p = Vector(start); pts = [p.copy()]
    for _ in range(seg):
        ang += rng.uniform(-bend, bend) + droop
        p = p + Vector((math.sin(ang), math.cos(ang), 0)) * (length / seg)
        pts.append(p.copy())
    return pts


def twig_pine():
    reset(); rng = random.Random(5)
    wood = Mesh(); needles = [Mesh(), Mesh(), Mesh(), Mesh()]
    def branch(pts, r, dens):
        for a, b in zip(pts, pts[1:]):
            stick(wood, a, b, r, r * .85)
            n = max(1, int((b - a).length * dens * (1.5 if rng.random() < .55 else .25)))
            base = math.atan2((b - a).x, (b - a).y)
            for k in range(n):
                p = a.lerp(b, rng.random())
                side = rng.choice((-1, 1))
                an = base + side * rng.uniform(.25, 1.15)
                L = rng.uniform(.04, .09)
                d = Vector((math.sin(an), math.cos(an), rng.uniform(-.35, .5))) * L
                stick(needles[rng.choices(range(4), (5, 4, 2, .7))[0]], p + Vector((0, 0, rng.uniform(-.01, .03))), p + d, .0017, .0006, 3)
    main = curve(rng, (0, 0, 0), 0, .86, 9, .06)
    branch(main, .008, 420)
    for i, p in enumerate(main[1:-1]):
        for s in (-1, 1):
            if rng.random() < .8:
                L = (.46 - i * .035) * rng.uniform(.75, 1.05)
                sub = curve(rng, p, s * rng.uniform(.7, 1.0), L, 5, .08, -s * .05)
                branch(sub, .0045, 480)
                for q in sub[1:4]:
                    if rng.random() < .75:
                        branch(curve(rng, q, s * rng.uniform(.1, .5), L * .42, 3, .1), .003, 640)
    wood.build("w", flat("w", (70, 52, 40)), merge=False)
    for m, c in zip(needles, ((78, 94, 62), (96, 110, 70), (116, 122, 76), (150, 118, 74))):
        m.build("n", flat("n", c, .6), merge=False)
    render_card("twig_pine")


def leaf(m, p, an, L, rng, wide=.62, tip=1.0):
    q = Quaternion((0, 0, 1), -an) @ Quaternion((0, 1, 0), rng.uniform(-.9, .9)) @ Quaternion((1, 0, 0), rng.uniform(-.7, .4))
    w = L * wide / 2
    prof = [(0, 0), (.18, .75), (.38, 1), (.62, .72), (.85, .28), (1 * tip, 0)]
    L_ = [q @ Vector((-w * x, L * y, L * .06 * x)) + p for y, x in prof]
    R_ = [q @ Vector((w * x, L * y, L * .06 * x)) + p for y, x in prof]
    C_ = [q @ Vector((0, L * y, 0)) + p for y, x in prof]
    for S in (L_, R_):
        for i in range(len(prof) - 1):
            m.face([C_[i], S[i], S[i + 1], C_[i + 1]], [(0, 0)] * 4)


def twig_leaves(name, seed, colors, weights, count, size, spread, wood_c, wide=.62):
    reset(); rng = random.Random(seed)
    wood = Mesh(); leaves = [Mesh() for _ in colors]
    pts = []
    main = curve(rng, (0, 0, 0), 0, .84, 9, .11)
    runs = [(main, .0065)]
    for i, p in enumerate(main[1:-1]):
        for s in (-1, 1):
            if rng.random() < .85:
                L = (.45 - i * .036) * rng.uniform(.65, 1.1)
                sub = curve(rng, p, s * rng.uniform(*spread), L, 5, .16, s * .03)
                runs.append((sub, .0035))
                for q in sub[1:5]:
                    if rng.random() < .7:
                        runs.append((curve(rng, q, s * rng.uniform(-.2, .9), L * .4, 3, .2), .002))
    for run, r in runs:
        for a, b in zip(run, run[1:]):
            stick(wood, a, b, r, r * .8)
            if r < .006: pts.append((a, b))
    for _ in range(count):
        a, b = rng.choice(pts)
        p = a.lerp(b, rng.random()) + Vector((0, 0, rng.uniform(-.02, .05)))
        an = math.atan2((b - a).x, (b - a).y) + rng.uniform(-1.7, 1.7)
        leaf(leaves[rng.choices(range(len(colors)), weights)[0]], p, an, size * rng.uniform(.6, 1.15), rng, wide)
    wood.build("w", flat("w", wood_c), merge=False)
    for m, c in zip(leaves, colors):
        if m.f: m.build("l", flat("l", c, .7), merge=False)
    render_card(name)


def grass_card():
    reset(); rng = random.Random(9)
    cols = ((112, 100, 66), (134, 118, 78), (92, 90, 54), (76, 80, 46), (98, 78, 52))
    ms = [Mesh() for _ in cols]
    for _ in range(330):
        m = rng.choices(ms, (4, 3, 3, 3, 2))[0]
        x = rng.gauss(0, .15); L = rng.uniform(.3, .93) * (1 - abs(x) * .8)
        pts = curve(rng, (x, -.01, rng.uniform(0, .2)), x * 1.4 + rng.uniform(-.28, .28), L, 7, .05, rng.uniform(-.09, .09))
        w = rng.uniform(.0028, .0062)
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            n = Vector(((b - a).y, -(b - a).x, 0)).normalized()
            w0, w1 = w * (1 - i / 7.5), w * (1 - (i + 1) / 7.5)
            m.face([a - n * w0, a + n * w0, b + n * w1, b - n * w1], [(0, 0)] * 4)
        if rng.random() < .16:  # метёлка
            for _k in range(26):
                e = pts[-1].lerp(pts[-3], rng.random())
                stick(ms[1], e, e + Vector((rng.uniform(-.018, .018), rng.uniform(0, .035), .01)), .0018, .0008, 3)
    for m, c in zip(ms, cols):
        m.build("g", flat("g", c, .85), merge=False)
    render_card("grass_dry")


# ================================================================ деревья
def tube(m, pts, radii, sides, vscale, twist=0.0):
    """Сглаженная труба: общий кадр вдоль кривой, бесшовная развёртка."""
    rings = []; u = None; v = 0
    circ = max(1, round(2 * math.pi * radii[0] / vscale * 2))
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if u is None:
            u = t.orthogonal().normalized()
        u = (u - t * u.dot(t)).normalized(); w = t.cross(u)
        if i: v += (p - pts[i - 1]).length / (vscale * 2)
        rings.append(([p + (u * math.cos(a) + w * math.sin(a)) * radii[i] for a in [k * 2 * math.pi / sides for k in range(sides)]], v))
    for (A, va), (B, vb) in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            m.face([A[k], A[j], B[j], B[k]], [(k / sides * circ, va), ((k + 1) / sides * circ, va), ((k + 1) / sides * circ, vb), (k / sides * circ, vb)])


def grow(rng, start, d, length, seg, wander, up):
    p = Vector(start); d = Vector(d).normalized(); pts = [p.copy()]
    for _ in range(seg):
        d = (d + Vector((rng.gauss(0, wander), rng.gauss(0, wander), rng.gauss(0, wander) + up))).normalized()
        p = p + d * (length / seg); pts.append(p.copy())
    return pts


def card(m, p, d, normal, L, W, bend=0.0):
    """Ветка-карточка из двух звеньев, растёт вдоль d."""
    d = d.normalized(); s = d.cross(normal)
    if s.length < 1e-3: s = d.orthogonal()
    s = s.normalized() * W / 2
    mid = p + d * L * .5; n = s.cross(d).normalized()
    end = p + d * L + n * bend * L
    m.face([p - s, p + s, mid + s, mid - s], [(0, 0), (1, 0), (1, .5), (0, .5)])
    m.face([mid - s, mid + s, end + s, end - s], [(0, .5), (1, .5), (1, 1), (0, 1)])


def at(pts, t):
    x = t * (len(pts) - 1); i = min(int(x), len(pts) - 2)
    return pts[i].lerp(pts[i + 1], x - i), (pts[i + 1] - pts[i]).normalized()


def thicken(m, more, p, d, S, n, spread):
    """Добавочная листва у той же ветки. Свой генератор: ствол и сучья остаются прежними."""
    for _ in range(n):
        o = d.normalized() + Vector((more.gauss(0, spread), more.gauss(0, spread), more.gauss(.05, spread * .6)))
        q = p + Vector((more.gauss(0, .3), more.gauss(0, .3), more.gauss(0, .25)))
        L = S * more.uniform(.95, 1.3)
        card(m, q, o, Vector((more.uniform(-.8, .8), more.uniform(-.8, .8), 1)), L, L * .95, more.uniform(-.16, .06))


def pine(seed, H, crown):
    rng = random.Random(seed); more = random.Random(seed * 97); wood, leaves = Mesh(), Mesh()
    seg = 12
    trunk = [Vector((0, 0, -1.5))] + grow(rng, (0, 0, 0), (0, 0, 1), H, seg, .035, .05)
    r0 = H * .024
    rad = [r0 * 1.35] + [max(.07, r0 * (1.18 if i == 0 else 1) * (1 - i / seg) ** .75) for i in range(seg + 1)]
    tube(wood, trunk, rad, 9, 1.6)
    trunk = trunk[1:]
    for _ in range(9):  # сухие сучья под кроной
        t = rng.uniform(.18, crown); p, _d = at(trunk, t); a = rng.uniform(0, 6.28)
        b = grow(rng, p, (math.cos(a), math.sin(a), rng.uniform(-.35, .15)), rng.uniform(.8, 3.2), 3, .12, -.02)
        tube(wood, b, [.11, .08, .05, .012], 4, 1.6)
    n = 34
    for i in range(n):
        t = crown + (1 - crown) * (i / (n - 1)) ** .9 * .985
        p, _d = at(trunk, t); a = i * 2.399 + rng.uniform(-.4, .4)
        k = (1 - t) / (1 - crown)
        L = (1.5 + 6.6 * k ** .7 * (1 - .45 * max(0, k - .75) / .25)) * rng.uniform(.6, 1.12)
        b = grow(rng, p, (math.cos(a), math.sin(a), .55 - .75 * k), L, 4, .13, .06)
        r = .05 + .026 * L
        tube(wood, b, [r, r * .8, r * .58, r * .36, .02], 4, 1.6)
        m = max(4, int(L * 2.3))
        for j in range(m):
            tt = .28 + .72 * j / max(1, m - 1); q, bd = at(b, min(tt, .999))
            side = bd.cross(Vector((0, 0, 1))).normalized() * (1 if j % 2 else -1)
            out = bd * .9 + side * (0 if j == m - 1 else rng.uniform(.5, 1.1)) + Vector((0, 0, rng.uniform(-.05, .3)))
            nrm = Vector((rng.uniform(-.5, .5), rng.uniform(-.5, .5), 1))
            S = rng.uniform(1.7, 2.6) * (.75 + .3 * k)
            card(leaves, q, out, nrm, S, S * .95, rng.uniform(-.16, .05))
            if j % 2 == 0:
                card(leaves, q, out, nrm.cross(out), S * .9, S * .8, rng.uniform(-.1, .1))
            thicken(leaves, more, q, out, S, 2, .55)
    return wood, leaves


def birch(seed, H, dens):
    rng = random.Random(seed); more = random.Random(seed * 97); wood, leaves = Mesh(), Mesh()
    seg = 11
    trunk = [Vector((0, 0, -1.5))] + grow(rng, (0, 0, 0), (rng.uniform(-.08, .08), rng.uniform(-.08, .08), 1), H, seg, .06, .05)
    r0 = H * .02
    rad = [r0 * 1.4] + [max(.05, r0 * (1.15 if i == 0 else 1) * (1 - i / seg) ** .8) for i in range(seg + 1)]
    tube(wood, trunk, rad, 9, 1.8)
    trunk = trunk[1:]; n = 26
    for i in range(n):
        t = .3 + .68 * i / (n - 1); p, _d = at(trunk, t); a = i * 2.399 + rng.uniform(-.5, .5)
        L = (1.6 + 6.2 * math.sin(math.pi * min(1, (1.06 - t) / .95)) ** .8) * rng.uniform(.65, 1.1)
        b = grow(rng, p, (math.cos(a), math.sin(a), 1.0), L, 5, .16, -.03)
        r = .035 + .02 * L
        tube(wood, b, [r, r * .8, r * .6, r * .42, r * .25, .012], 4, 1.8)
        for q0 in (2, 3, 4):
            q = b[q0]; aa = rng.uniform(0, 6.28)
            s = grow(rng, q, (math.cos(aa), math.sin(aa), .2), L * .42, 3, .2, -.14)
            tube(wood, s, [r * .4, r * .28, r * .18, .01], 3, 1.8)
            for j in range(6):
                if rng.random() < dens:
                    c, bd = at(s, .15 + .165 * j)
                    out = bd + Vector((rng.uniform(-.6, .6), rng.uniform(-.6, .6), rng.uniform(-.75, .1)))
                    S = rng.uniform(1.25, 2.2)
                    card(leaves, c, out, Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(.1, 1))), S, S * .9, rng.uniform(-.2, .1))
                    thicken(leaves, more, c, out, S, 1, .8)
                elif more.random() < .3:
                    thicken(leaves, more, at(s, .15 + .165 * j)[0], at(s, .15 + .165 * j)[1], 1.8, 1, .8)
    return wood, leaves


def dead(seed, H, broken):
    rng = random.Random(seed); wood = Mesh(); seg = 10
    trunk = [Vector((0, 0, -1.5))] + grow(rng, (0, 0, 0), (rng.uniform(-.12, .12), rng.uniform(-.12, .12), 1), H, seg, .09, .04)
    r0 = H * .03; tip = .32 if broken else .04
    rad = [r0 * 1.6] + [max(tip * r0 * 2, r0 * (1.3 if i == 0 else 1) * (1 - i / seg * (.62 if broken else .96)) ** .85) for i in range(seg + 1)]
    tube(wood, trunk, rad, 9, 1.8)
    trunk = trunk[1:]
    if broken:  # щепа на сломе
        top = trunk[-1]
        for k in range(7):
            a = k * .9; o = Vector((math.cos(a), math.sin(a), 0)) * rad[-1] * .75
            tube(wood, [top + o - Vector((0, 0, .4)), top + o * .8 + Vector((0, 0, rng.uniform(.4, 1.9)))], [.17, .015], 3, 1.8)
    def limb(p, d, L, r, depth):
        b = grow(rng, p, d, L, 5, .2, .02)
        tube(wood, b, [r, r * .82, r * .62, r * .45, r * .27, .012], 5 if depth == 0 else 3, 1.8)
        if depth < 2:
            for _ in range(4 if depth == 0 else 3):
                q, bd = at(b, rng.uniform(.3, .95)); o = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(.2, .7)))
                limb(q, bd * .7 + o.normalized() * .9, L * rng.uniform(.32, .55), r * .42, depth + 1)
    for i in range(9 if not broken else 5):
        t = rng.uniform(.32, .96); p, _d = at(trunk, t); a = i * 2.399 + rng.uniform(-.5, .5)
        limb(p, (math.cos(a), math.sin(a), rng.uniform(.1, .9)), H * rng.uniform(.18, .36) * (1.25 - t * .6), r0 * .42 * (1.15 - t * .6), 0)
    return wood


def bush(seed, R, cards):
    rng = random.Random(seed); wood, leaves = Mesh(), Mesh()
    for i in range(11):
        a = i * 2.399; b = grow(rng, (0, 0, -.2), (math.cos(a) * .7, math.sin(a) * .7, 1), R * rng.uniform(.8, 1.25), 4, .16, .02)
        tube(wood, b, [.07, .055, .04, .025, .008], 3, 1.8)
        for j in range(cards):
            q, bd = at(b, rng.uniform(.3, 1)); S = R * rng.uniform(.42, .62)
            card(leaves, q, bd + Vector((rng.uniform(-.9, .9), rng.uniform(-.9, .9), rng.uniform(-.3, .5))), Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), .6)), S, S * .9, -.1)
    return wood, leaves


def tuft(seed, n, S):
    rng = random.Random(seed); m = Mesh()
    for i in range(n):
        a = i * math.pi / n + rng.uniform(-.2, .2); s = Vector((math.cos(a), math.sin(a), 0)) * S * rng.uniform(.42, .6)
        o = Vector((rng.uniform(-.25, .25), rng.uniform(-.25, .25), -.12)) * S; up = Vector((rng.uniform(-.18, .18), rng.uniform(-.18, .18), 1)) * S * rng.uniform(.8, 1.1)
        m.face([o - s, o + s, o + s + up, o - s + up], [(0, 0), (1, 0), (1, 1), (0, 1)])
    return m


def twig_bare():
    """Голая ветка тополя: частые прутья вверх и редкие бурые листья."""
    reset(); rng = random.Random(61); wood, leaves = Mesh(), [Mesh(), Mesh()]
    def run(pts, r):
        for a, b in zip(pts, pts[1:]): stick(wood, a, b, r, r * .82); r *= .86
    main = curve(rng, (0, 0, 0), 0, .95, 10, .07); run(main, .0085)
    for i, p in enumerate(main[1:-1]):
        for s in (-1, 1):
            sub = curve(rng, p, s * rng.uniform(.35, .7), (.5 - i * .035) * rng.uniform(.7, 1.1), 6, .12, -s * .04); run(sub, .0046)
            for q in sub[1:6]:
                for _ in range(2):
                    tw = curve(rng, q, s * rng.uniform(-.5, .95), rng.uniform(.07, .19), 3, .2); run(tw, .0024)
                    if rng.random() < .22: leaf(rng.choice(leaves), tw[-1], rng.uniform(-3, 3), rng.uniform(.02, .036), rng, .8)
    wood.build("w", flat("w", (66, 58, 52)), merge=False)
    for m, c in zip(leaves, ((112, 74, 38), (134, 94, 46))): m.build("l", flat("l", c, .8), merge=False)
    render_card("twig_bare")


def weed_card():
    """Рыжий бурьян: сухие зонтики и метёлки на ломаных стеблях."""
    reset(); rng = random.Random(62); cols = ((120, 74, 38), (150, 98, 50), (92, 60, 38), (168, 122, 72)); ms = [Mesh() for _ in cols]
    for _ in range(46):
        m = rng.choice(ms); x = rng.gauss(0, .17); pts = curve(rng, (x, 0, rng.uniform(0, .2)), x * 1.1 + rng.uniform(-.2, .2), rng.uniform(.4, .93) * (1 - abs(x) * .7), 7, .1)
        for a, b in zip(pts, pts[1:]): stick(m, a, b, .0036, .003, 4)
        for p in pts[2:]:
            for _k in range(5):
                q = curve(rng, p, rng.uniform(-1.1, 1.1), rng.uniform(.04, .15), 3, .25)
                for a, b in zip(q, q[1:]): stick(m, a, b, .0019, .0015, 3)
                for _j in range(5): e = q[-1] + Vector((rng.uniform(-.02, .02), rng.uniform(-.012, .022), .01)); leaf(rng.choice(ms), e, rng.uniform(-3, 3), rng.uniform(.012, .028), rng, .7)
    for m, c in zip(ms, cols): m.build("g", flat("g", c, .9), merge=False)
    render_card("weed_rust")


def poplar(seed, H):
    """Старый голый тополь: толстый ствол, от него почти вертикальные сучья, на концах прутья."""
    rng = random.Random(seed); more = random.Random(seed * 97); wood, twigs = Mesh(), Mesh(); seg = 11
    trunk = [Vector((0, 0, -1.5))] + grow(rng, (0, 0, 0), (rng.uniform(-.06, .06), rng.uniform(-.06, .06), 1), H, seg, .05, .05); r0 = H * .024
    tube(wood, trunk, [r0 * 1.7] + [max(.05, r0 * (1.25 if i == 0 else 1) * (1 - i / seg * .95) ** .8) for i in range(seg + 1)], 10, 1.8); trunk = trunk[1:]
    def ends(b, n, S):
        for _ in range(n):
            q, d = at(b, rng.uniform(.35, 1)); thicken(twigs, more, q, d + Vector((0, 0, .45)), S * .8, 1, .45); card(twigs, q, d + Vector((rng.gauss(0, .4), rng.gauss(0, .4), .45)), Vector((rng.gauss(0, 1), rng.gauss(0, 1), .1)), S * rng.uniform(.8, 1.15), S * .8, .06)
    for i in range(19):
        t = .2 + i / 19 * .76; p, _d = at(trunk, t); a = i * 2.399 + rng.uniform(-.4, .4); L = H * rng.uniform(.24, .36) * (1.2 - t * .75); r = r0 * .46 * (1.15 - t * .75)
        b = grow(rng, p, (math.cos(a), math.sin(a), rng.uniform(.9, 1.5)), L, 5, .1, .16); tube(wood, b, [r, r * .8, r * .6, r * .42, r * .25, .03], 5, 1.8); ends(b, 6, H * .16)
        for _ in range(2):
            q, d = at(b, rng.uniform(.3, .75)); c = grow(rng, q, d + Vector((rng.gauss(0, .5), rng.gauss(0, .5), .3)), L * .5, 4, .12, .14); tube(wood, c, [r * .4, r * .3, r * .22, r * .14, .02], 3, 1.8); ends(c, 3, H * .14)
    ends(trunk[-4:], 6, H * .15)
    return wood, twigs


if "rust" in ARGS:
    twig_bare(); weed_card()
if "pine" in ARGS:
    twig_pine()
if "textures" in ARGS:
    bark()
    twig_pine()
    twig_leaves("twig_birch", 7, ((138, 104, 38), (116, 84, 34), (152, 122, 52), (98, 92, 44), (92, 60, 34)), (5, 4, 3, 3, 3), 300, .066, (.45, .85), (52, 40, 34))
    twig_leaves("twig_bush", 8, ((88, 66, 40), (72, 74, 42), (104, 78, 44), (62, 48, 34)), (4, 4, 3, 3), 250, .075, (.5, .95), (58, 48, 40), .5)
    grass_card()

reset()
B = {k: material("M_Bark" + k.title(), load("bark_" + k), load(f"bark_{k}_n", False), load(f"bark_{k}_r", False)) for k in ("pine", "birch", "dead")}
def soften(ob, c, up=.45):
    """Нормали карточек смотрят наружу от центра кроны: свет ложится как на объём, без чёрных плоскостей."""
    c = Vector(c); me = ob.data
    ns = [((v.co - c).normalized() + Vector((0, 0, up))).normalized() for v in me.vertices]
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.normals_split_custom_set_from_vertices([tuple(n) for n in ns])


F = {k: material("M_" + k, load(k), alpha=True) for k in ("twig_pine", "twig_birch", "twig_bush", "grass_dry", "twig_bare", "weed_rust") if os.path.exists(os.path.join(TEX, k + ".png"))}
sets = {"pine": [], "birch": [], "dead": [], "brush": [], "rust": []}
def put(kind, name, wood, leaves, bm, fm):
    if wood: sets[kind].append(wood.build(name + "_Wood", B[bm]))
    if leaves:
        ob = leaves.build(name + "_Leaf", F[fm], merge=False)
        top = max(v.co.z for v in ob.data.vertices); low = min(v.co.z for v in ob.data.vertices)
        soften(ob, (0, 0, low + (top - low) * (.35 if kind != "brush" else -.6)))
        sets[kind].append(ob)
for i, (s, h, c) in enumerate(((11, 30, .42), (12, 25, .33), (13, 34, .52)), 1): put("pine", f"Pine{i}", *pine(s, h, c), "pine", "twig_pine")
for i, (s, h, d) in enumerate(((21, 25, .8), (22, 21, .6), (23, 28, .42)), 1): put("birch", f"Birch{i}", *birch(s, h, d), "birch", "twig_birch")
for i, (s, h, b) in enumerate(((31, 20, False), (32, 15, True), (33, 23, False)), 1): put("dead", f"Dead{i}", dead(s, h, b), None, "dead", None)
for i, (s, r, c) in enumerate(((41, 3.6, 4), (42, 2.6, 5)), 1): put("brush", f"Bush{i}", *bush(s, r, c), "dead", "twig_bush")
for i, (s, n, z) in enumerate(((51, 4, 2.6), (52, 5, 3.4)), 1): put("brush", f"Tuft{i}", None, tuft(s, n, z), None, "grass_dry")
if "weed_rust" in F:
    for i, (s, h) in enumerate(((71, 44), (72, 36)), 1): put("rust", f"Poplar{i}", *poplar(s, h), "dead", "twig_bare")
    for i, (s, n, z) in enumerate(((73, 4, 3.3), (74, 5, 4.4)), 1): put("rust", f"Weed{i}", None, tuft(s, n, z), None, "weed_rust")
for k, obs in sets.items():
    if obs and ("rust" not in ARGS or k == "rust"): export("veg_" + k, obs)
# одни кроны без картинок: ими scripts/studio/dense_trees.luau заменяет сетки уже посаженных деревьев
if "rust" not in ARGS: export("veg_crowns", [o for k in ("pine", "birch", "rust") for o in sets[k] if o.name.endswith("_Leaf") and not o.name.startswith("Weed")], "NONE")
if "preview" in ARGS:
    x = -100; allo = []
    for k, step in (("pine", 16), ("birch", 15), ("dead", 14), ("brush", 7)):
        base = None
        for o in sets[k]:
            nm = o.name.split("_")[0]
            if nm != base: x += step; base = nm
            o.location.x = x; allo.append(o)
    g = Mesh(); g.face([(-300, -200, 0), (300, -200, 0), (300, 200, 0), (-300, 200, 0)], [(0, 0)] * 4); g.build("ground", flat("gr", (70, 68, 52)))
    preview("veg", allo, (1800, 700), dist=175, target=(-18, 0, 14), yaw=0, pitch=5)
    preview("veg_close", allo, (1100, 900), target=(-28, 0, 13), dist=42, yaw=20, pitch=-4)
if "rust" in ARGS:
    for o, x in zip(sets["rust"], (-14, -14, 14, 14, -3, 4)): o.location.x = x
    g = Mesh(); g.face([(-300, -200, 0), (300, -200, 0), (300, 200, 0), (-300, 200, 0)], [(0, 0)] * 4); g.build("ground", flat("gr", (90, 70, 50)))
    for o in bpy.data.objects:
        if o.type == "MESH" and o not in sets["rust"] and o.name != "ground": o.hide_render = True
    preview("veg_rust", sets["rust"], (1300, 1000), dist=78, target=(0, 0, 21), yaw=0, pitch=3)
