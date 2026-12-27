"""Лаборатории и подземелья: мебель, приборы, установки, своды, герб. Каждая сетка: <Предмет>__<Материал>[_<вариант цвета>].
Перед предмета смотрит в -Y, низ на z = 0, единица = 1 stud. Ставит scripts/studio/lab_kit.luau.
blender -b --factory-startup --python scripts/blender/lab.py -- furniture|machines|shells|signs"""
import sys, os
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "town.py"), encoding="utf-8").read()
exec(_src.split('if PART == "city":')[0])   # K, box, lathe, cyl, bar, Wall, letters
rng = random.Random(1987)
S = lambda t: math.sin(t)
O_ = lambda t: math.cos(t)
PI = math.pi


def tube(m, pts, r, n=6):
    for a, b in zip(pts, pts[1:]): cyl(m, a, b, r, n)


def ring(m, c, R, r, axis=2, n=20, a0=0, a1=2 * PI, k=5):
    pts = []
    for i in range(n + 1):
        t = a0 + (a1 - a0) * i / n; v = [O_(t) * R, S(t) * R]; v.insert(axis, 0); pts.append(Vector(c) + Vector(v))
    tube(m, pts, r, k)


def blob(m, c, s, seed, rough=.25, sub=2, freq=1.2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1); o = bpy.context.object; c = Vector(c); V = []
    for v in o.data.vertices:
        p = v.co.copy(); q = p * (1 + mnoise.noise(p * freq + Vector((seed * 3.7, seed, 0))) * rough + mnoise.noise(p * freq * 3 + Vector((seed, 0, 5))) * rough * .35)
        V.append(c + Vector((q.x * s[0] / 2, q.y * s[1] / 2, q.z * s[2] / 2)))
    for f in o.data.polygons: m.face([V[i] for i in f.vertices], [(0, 0)] * 3)
    bpy.data.objects.remove(o)


def wheel(m, c, R, axis):
    """Маховик вентиля."""
    ring(m, c, R, R * .1, axis, 16); c = Vector(c)
    for i in range(3):
        t = i * PI / 3; v = [O_(t) * R, S(t) * R]; v.insert(axis, 0); v = Vector(v); cyl(m, c - v, c + v, R * .07, 5)


def gauge(k, c, r=.26, d=.12):
    c = Vector(c); lathe(k("Metal"), c, c + Vector((0, -d, 0)), ((0, r), (1, r)), 14); f = c + Vector((0, -d - .01, 0)); lathe(k("Plaster"), f, f + Vector((0, -.01, 0)), ((0, r * .84), (1, r * .84)), 14)
    t = rng.uniform(.3, 2.8); bar(k("Rubber"), f + Vector((0, -.02, 0)), f + Vector((O_(t) * r * .7, -.02, S(t) * r * .7)), .03)


def flask(k, c, h, r, liq, seed=0):
    """Колба: стекло и жидкость."""
    c = Vector(c); up = Vector((0, 0, h)); g = "Glass"
    lathe(k(g), c, c + up, ((0, r * .75), (.08, r), (.3, r * .98), (.55, r * .5), (.62, r * .28), (.95, r * .28), (1, r * .36)), 12, False)
    if liq: lathe(k(liq), c + Vector((0, 0, .02)), c + up * .42, ((0, r * .68), (.2, r * .9), (.7, r * .86), (1, r * .7)), 10)


def beaker(k, c, h, r, liq):
    c = Vector(c); lathe(k("Glass"), c, c + Vector((0, 0, h)), ((0, r), (1, r), (1.02, r * 1.08)), 12, False)
    if liq: cyl(k(liq), c + Vector((0, 0, .02)), c + Vector((0, 0, h * rng.uniform(.3, .75))), r * .92, 10)


def paper(k, c, s=1, r=0, mat="Plaster"): box(k(mat), c, (.72 * s, 1.0 * s, .02), (0, 0, r))


def stack(k, c, n, r=0):
    c = Vector(c)
    for i in range(n): box(k(rng.choice(("Cardboard", "Cardboard_b", "Plaster", "Cardboard_c"))), c + Vector((rng.uniform(-.06, .06), rng.uniform(-.06, .06), .07 + i * .14)), (.8, 1.08, .13), (0, 0, r + rng.uniform(-.2, .2)))


if PART == "furniture":
    # ---- лабораторный стол с полкой 8 x 3 x 3.1 (полка до 6.2)
    k = K("LabBench"); f, t, d = k("Metal"), k("CeramicTiles"), k("Plastic")
    box(t, (0, 0, 3), (8, 3, .2)); box(f, (0, 0, 2.86), (8.06, 3.06, .1)); box(f, (0, .1, .14), (7.8, 2.6, .28))
    for x in (-2.7, 2.7):
        box(d, (x, .12, 1.55), (2.5, 2.6, 2.6))
        for s in (-1, 1): box(d, (x + s * .61, -1.22, 1.2), (1.16, .08, 1.8)); box(f, (x + s * .14, -1.3, 1.6), (.06, .08, .5))
        box(d, (x, -1.22, 2.45), (2.38, .08, .55)); box(f, (x, -1.3, 2.45), (.6, .08, .06))
    for x in (-3.9, 0, 3.9): box(f, (x, 1.3, 4.6), (.12, .12, 3.1))
    for z in (4.4, 5.7): box(k("Glass"), (0, 1.05, z), (7.8, 1, .06)); bar(f, (-3.9, .58, z + .05), (3.9, .58, z + .05), .07); bar(f, (-3.9, 1.5, z), (3.9, 1.5, z), .1)
    tube(f, [(1.2, 1.1, 3.1), (1.2, 1.1, 4), (1.2, .9, 4.15), (1.2, .55, 4.1), (1.2, .5, 3.9)], .05); wheel(f, (1.2, 1.1, 3.55), .16, 1)
    box(k("Slate"), (1.2, .3, 3.09), (1.5, 1.1, .04))
    for i in range(9):   # склянки на полках
        z = 4.43 if i % 2 else 5.73; x = -3.4 + i * .85
        if rng.random() < .4: beaker(k, (x, 1.05, z), .5, .17, rng.choice(("Glass_a", "Glass_b", None)))
        else: lathe(k("Glass_c" if i % 3 else "Glass"), (x, 1.05, z), (x, 1.05, z + .75), ((0, .2), (.6, .2), (.75, .1), (1, .1)), 10); cyl(k("Rubber"), (x, 1.05, z + .74), (x, 1.05, z + .86), .1, 8)
    k.done()
    # ---- посуда на стол: колбы, штатив, горелка 3.4 x 1.6
    k = K("Glassware"); f = k("Metal")
    flask(k, (-1.4, .1, 0), 1.0, .36, "Glass_a"); flask(k, (-.75, -.35, 0), .7, .25, "Glass_b"); beaker(k, (-.2, .3, 0), .62, .22, "Glass_a"); beaker(k, (.1, -.4, 0), .4, .2, None)
    box(f, (.95, .2, .05), (.9, .6, .1)); cyl(f, (.6, .35, 0), (.6, .35, 2.1), .03, 6); cyl(f, (.6, .35, 1.7), (1.15, .2, 1.7), .025, 5); lathe(k("Glass"), (1.15, .2, .9), (1.15, .2, 2.0), ((0, .04), (.15, .05), (.3, .24), (.6, .24), (.75, .07), (1, .07)), 12, False)
    lathe(k("Glass_b"), (1.15, .2, 1.22), (1.15, .2, 1.5), ((0, .2), (1, .22)), 10); lathe(f, (1.15, .2, .1), (1.15, .2, .7), ((0, .2), (.12, .18), (.15, .06), (1, .07)), 10)
    box(k("Wood"), (-1.0, .62, .32), (1.3, .34, .08)); box(k("Wood"), (-1.0, .62, .06), (1.3, .34, .1))
    for i in range(6): x = -1.5 + i * .2; lathe(k("Glass"), (x, .62, .1), (x, .62, .82), ((0, .03), (.08, .065), (1, .065)), 8, False); cyl(k(("Glass_a", "Glass_b", "Glass_c")[i % 3]), (x, .62, .12), (x, .62, .3 + .06 * (i % 4)), .055, 6)
    tube(k("Rubber"), [(1.15, .2, .15), (1.5, .3, .05), (1.75, .7, .05)], .035); paper(k, (.45, -.55, .02), .8, .3); k.done()
    # ---- микроскоп
    k = K("Microscope"); m, f = k("Metal_d"), k("Metal")
    box(m, (0, 0, .07), (.55, .75, .14)); tube(m, [(0, .28, .14), (0, .38, .5), (0, .3, .9), (0, .1, 1.05)], .09, 8); box(m, (0, -.05, .42), (.5, .5, .05)); cyl(f, (0, -.12, .58), (0, .08, 1.3), .08, 10); cyl(m, (0, .06, 1.2), (0, .12, 1.42), .1, 10); cyl(f, (0, -.14, .48), (0, -.1, .62), .045, 8); cyl(f, (-.2, .33, .7), (.2, .33, .7), .09, 10); k.done()
    # ---- осциллограф и самописец
    k = K("Scope"); m = k("Metal_g"); box(m, (0, 0, .55), (1.5, 1.7, 1.0)); lathe(k("Metal"), (-.3, -.85, .62), (-.3, -.95, .62), ((0, .36), (1, .34)), 16); cyl(k("Neon_g"), (-.3, -.94, .62), (-.3, -.96, .62), .28, 14)
    for z in (.85, .55, .25): cyl(k("Plastic_k"), (.45, -.85, z), (.45, -.97, z), .1, 10)
    for x in (-.6, .6): cyl(k("Rubber"), (x, -.5, 0), (x, -.5, .06), .08, 8); cyl(k("Rubber"), (x, .5, 0), (x, .5, .06), .08, 8)
    tube(m, [(-.5, -.3, 1.05), (-.5, -.3, 1.2), (.5, -.3, 1.2), (.5, -.3, 1.05)], .04); tube(k("Rubber"), [(.65, .8, .3), (1.0, 1, .05), (1.3, .6, .03)], .03); k.done()
    # ---- терминал с клавиатурой
    k = K("Terminal"); m = k("Plastic_g"); box(m, (0, .25, 1.0), (1.8, 1.7, 1.5)); box(m, (0, .2, .13), (1.3, 1.2, .26)); box(k("Rubber"), (-.12, -.62, 1.08), (1.34, .08, 1.1)); box(k("Neon_g"), (-.12, -.665, 1.08), (1.16, .02, .92))
    for z in (1.4, 1.15): cyl(k("Plastic_k"), (.74, -.6, z), (.74, -.7, z), .07, 8)
    box(m, (0, -1.15, .1), (1.7, .7, .16), (.09, 0, 0))
    for r in range(4):
        for i in range(12): box(k("Plastic_k" if (i + r) % 7 else "Plastic_r"), (-.71 + i * .13, -1.38 + r * .15, .19 + r * .013), (.1, .11, .05))
    for i in range(6): box(k("Rubber"), (.0, .45 + i * .1, 1.76), (1.3, .04, .02))
    k.done()
    # ---- стул
    k = K("Chair"); f = k("Metal"); w = k("Leather")
    for x in (-.8, .8): tube(f, [(x, -.75, 0), (x, -.75, 1.75), (x, .75, 1.75), (x, .95, 0)], .055); tube(f, [(x, .75, 1.75), (x, 1.0, 3.6)], .055)
    box(w, (0, 0, 1.86), (1.8, 1.7, .22), j=.02); box(w, (0, .96, 3.1), (1.7, .16, .95), (-.12, 0, 0), j=.02); k.done()
    # ---- письменный стол с бумагами, лампой, телефоном 6 x 2.8 x 3
    k = K("Office"); w, d = k("Wood"), k("WoodPlanks"); box(w, (0, 0, 2.92), (6, 2.8, .16)); box(d, (1.95, .05, 1.42), (1.8, 2.5, 2.84)); box(d, (-2.8, .05, 1.42), (.14, 2.5, 2.84)); box(d, (-.4, 1.2, 1.9), (5, .1, 1.9))
    for i in range(3): box(w, (1.95, -1.23, .6 + i * .86), (1.6, .08, .76)); box(k("Metal"), (1.95, -1.3, .6 + i * .86), (.4, .07, .06))
    stack(k, (-2.2, .6, 3), 6); stack(k, (2.3, .7, 3), 4, .4)
    for i in range(7): paper(k, (rng.uniform(-1.4, 1.4), rng.uniform(-1, .7), 3.012 + i * .004), .95, rng.uniform(-.7, .7), "Plaster" if i % 3 else "Cardboard")
    lathe(k("Metal_d"), (-1.4, .85, 3), (-1.4, .85, 3.12), ((0, .34), (1, .28)), 14); tube(k("Metal_d"), [(-1.4, .85, 3.1), (-1.45, 1, 4.1), (-1.25, .5, 4.75)], .04); lathe(k("Metal_d"), (-1.2, .42, 4.85), (-1.05, .12, 4.4), ((0, .08), (.3, .14), (1, .4)), 14, False); cyl(k("Neon_w"), (-1.12, .26, 4.62), (-1.08, .18, 4.5), .13, 8)
    box(k("Plastic_k"), (.95, .8, 3.12), (.8, .7, .22)); cyl(k("Metal"), (.95, .75, 3.23), (.95, .72, 3.27), .24, 12); tube(k("Plastic_k"), [(.5, .95, 3.34), (.6, .95, 3.4), (1.3, .95, 3.4), (1.4, .95, 3.34)], .08); lathe(k("Metal"), (.2, .9, 3), (.2, .9, 3.4), ((0, .14), (1, .15)), 10); k.done()
    # ---- книжный шкаф, полный книг и папок 5 x 1.5 x 8
    k = K("Bookcase"); w = k("WoodPlanks")
    for x in (-2.43, 2.43): box(w, (x, 0, 4), (.14, 1.5, 8))
    box(w, (0, .7, 4), (4.8, .1, 8)); box(w, (0, 0, 7.95), (5.1, 1.6, .14)); box(w, (0, 0, .12), (4.9, 1.5, .24))
    for q in range(5):
        z = .3 + q * 1.52
        if q: box(w, (0, 0, z - .07), (4.74, 1.4, .1))
        x = -2.28
        while x < 2.15:
            if rng.random() < .1: x += rng.uniform(.2, .7); continue
            th, h = rng.uniform(.12, .32), rng.uniform(.95, 1.32); lean = rng.uniform(.08, .25) if rng.random() < .12 else 0
            box(k(rng.choice(("Fabric", "Fabric_b", "Fabric_c", "Leather", "Cardboard", "Cardboard_b", "Fabric_d"))), (x + th / 2, .05 + rng.uniform(-.08, .08), z + h / 2), (th, 1.05, h), (0, lean, 0)); x += th + .02 + lean * .8
    stack(k, (-1.4, 0, 8.02), 3); k.done(.3)
    # ---- картотека, один ящик выдвинут 1.9 x 2.3 x 5.2
    k = K("Files"); m = k("Metal_g"); box(m, (0, .1, 2.6), (1.9, 2.1, 5.2)); 
    for i in range(4):
        z = .68 + i * 1.27; out = 1.3 if i == 2 else 0; box(m, (0, -.98 - out, z), (1.72, .1, 1.14)); box(k("Metal"), (0, -1.06 - out, z + .15), (.5, .08, .08)); box(k("Plaster"), (0, -1.04 - out, z + .38), (.5, .02, .2))
        if out:
            for s in (-1, 1): box(m, (s * .8, -.98 - out / 2, z - .1), (.06, out, .8))
            box(m, (0, -.98 - out / 2, z - .5), (1.6, out, .06))
            for j in range(9): box(k(("Cardboard", "Cardboard_b", "Plaster")[j % 3]), (0, -2.1 + j * .13, z + .02), (1.4, .05, .95), (rng.uniform(-.2, .2), 0, 0))
    k.done()
    # ---- стеллаж с коробками, банками, приборами 6 x 2 x 7.6
    k = K("Shelving"); m = k("CorrodedMetal")
    for x in (-2.95, 2.95):
        for y in (-.9, .9): box(m, (x, y, 3.8), (.12, .12, 7.6))
        bar(m, (x, -.9, .6), (x, .9, 3.4), .07); bar(m, (x, .9, 3.6), (x, -.9, 6.6), .07)
    for q in range(4):
        z = .5 + q * 2.1; box(m, (0, 0, z), (6, 2, .08)); x = -2.7
        while x < 2.3:
            t = rng.random()
            if t < .4: w_, h = rng.uniform(.9, 1.5), rng.uniform(.7, 1.3); box(k("Cardboard" if rng.random() < .6 else "Cardboard_b"), (x + w_ / 2, rng.uniform(-.1, .1), z + .04 + h / 2), (w_, 1.3, h), (0, 0, rng.uniform(-.08, .08))); x += w_ + .12
            elif t < .7:
                for y in (-.4, .3): lathe(k("Glass_c" if rng.random() < .5 else "Glass"), (x + .28, y, z + .04), (x + .28, y, z + .95), ((0, .26), (.75, .26), (.85, .18), (1, .2)), 10); cyl(k("Glass_a"), (x + .28, y, z + .06), (x + .28, y, z + .55), .23, 8); cyl(k("Rubber"), (x + .28, y, z + .94), (x + .28, y, z + 1.0), .22, 10)
                x += .7
            elif t < .85: box(k("Metal_g"), (x + .55, 0, z + .45), (1.0, 1.2, .8)); cyl(k("Plastic_k"), (x + .75, -.6, z + .5), (x + .75, -.68, z + .5), .1, 8); box(k("Plaster"), (x + .35, -.61, z + .55), (.4, .02, .3)); x += 1.25
            else: x += rng.uniform(.4, 1)
    k.done(.35)
    # ---- шкаф со стеклом для препаратов 4 x 1.6 x 7
    k = K("MedCabinet"); m = k("Plastic_w"); box(m, (0, .7, 3.5), (4, .1, 7)); box(m, (0, 0, .4), (4, 1.6, .8)); box(m, (0, 0, 6.95), (4, 1.6, .1))
    for x in (-1.95, 0, 1.95): box(m, (x, 0, 3.9), (.1, 1.5, 6.1))
    for q in range(4):
        z = .82 + q * 1.5; box(k("Glass"), (0, .05, z), (3.8, 1.3, .05)); 
        for i in range(9):
            if rng.random() < .75: x = -1.7 + i * .42 + (.08 if i > 4 else 0); h = rng.uniform(.35, .85); lathe(k(rng.choice(("Glass", "Glass_c", "Plaster", "Glass_a"))), (x, rng.uniform(-.3, .3), z + .03), (x, 0, z + .03 + h), ((0, .15), (.7, .15), (.8, .08), (1, .09)), 8)
    box(k("Glass_p"), (.97, -.76, 3.85), (1.8, .05, 5.9)); box(k("Glass_p"), (-1.75, -1.5, 3.85), (.05, 1.6, 5.9), (0, 0, -.25)); k.done()
    # ---- каталка
    k = K("Gurney"); f = k("Metal"); box(k("Leather"), (0, 0, 2.85), (2.3, 6.4, .3), j=.02); box(f, (0, 0, 2.66), (2.5, 6.6, .1)); blob(k("Fabric_w"), (0, 2.5, 3.12), (1.6, 1, .4), 2, .1)
    for x in (-1.05, 1.05):
        for y in (-2.6, 2.6): cyl(f, (x, y, .4), (x, y * .8, 2.6), .06, 6); cyl(k("Rubber"), (x - .07, y, .25), (x + .07, y, .25), .25, 10)
        tube(f, [(x * 1.2, -1.8, 2.7), (x * 1.2, -1.7, 3.5), (x * 1.2, 1.4, 3.5), (x * 1.2, 1.5, 2.7)], .04); bar(f, (x, -2.6, 1), (x, 2.6, 1), .07)
    for y in (-1, 0, 1): box(k("Leather_s"), (0, y * 1.5, 3.03), (2.42, .26, .05))
    k.done()
    # ---- операционный стол
    k = K("OpTable"); f = k("Metal"); lathe(f, (0, 0, 0), (0, 0, 2.7), ((0, 1), (.06, 1), (.1, .5), (.5, .42), (.52, .55), (1, .5)), 16); box(k("Metal_d"), (0, 0, 2.8), (2.2, 5.6, .16)); box(k("Leather"), (0, .4, 2.97), (2.1, 4.4, .22), j=.02); box(k("Leather"), (0, 2.95, 3.18), (1.5, 1.2, .2), (.35, 0, 0)); box(k("Leather"), (0, -2.6, 2.72), (2, 1.7, .2), (.4, 0, 0))
    for x in (-1, 1): bar(f, (x * 1.15, -2.2, 2.9), (x * 1.15, 2.6, 2.9), .08); box(k("Leather_s"), (x * 1.1, .6, 3.1), (.2, .4, .5))
    k.done()
    # ---- лампа над столом: начало в точке света, штанга вверх на 5
    k = K("OpLamp"); f = k("Metal"); lathe(k("Plastic_w"), (0, 0, .5), (0, 0, 0), ((0, .5), (.25, 1.5), (.9, 1.75), (1, 1.7)), 22); lathe(f, (0, 0, .02), (0, 0, -.03), ((0, 1.6), (1, 1.6)), 22)
    for i in range(6): t = i * PI / 3; cyl(k("Neon_w"), (O_(t) * 1.05, S(t) * 1.05, -.02), (O_(t) * 1.05, S(t) * 1.05, -.06), .32, 10)
    cyl(k("Neon_w"), (0, 0, -.02), (0, 0, -.06), .34, 10); tube(f, [(0, 0, .5), (0, .3, 1.4), (0, 1.8, 1.9), (0, 1.8, 5)], .09, 8); k.done()
    # ---- доска с формулами 7 x .3 x 4.4 (низ рамы на 0)
    k = K("Blackboard"); w = k("Wood"); box(k("Slate_b"), (0, 0, 2.2), (6.8, .1, 4.2)); box(w, (0, 0, .06), (7.1, .3, .14)); box(w, (0, 0, 4.36), (7.1, .2, .14)); box(w, (0, -.2, .02), (6.6, .3, .06))
    for x in (-3.5, 3.5): box(w, (x, 0, 2.2), (.14, .2, 4.4))
    for i, (tx, x, z, h, w_) in enumerate((("Ψ(t) = A·e", -1.9, 3.5, .42, 2.6), ("∂B/∂t = −rot E", 1.7, 3.55, .34, 2.8), ("f = 7,83 Гц", -2.0, 2.75, .36, 2.3), ("Σ n·σ·φ = 0", 1.5, 2.8, .34, 2.4), ("поле растёт!", -1.7, 1.95, .4, 2.8), ("КТО ОТВЕЧАЕТ?", 1.4, 1.1, .4, 3.2), ("48 ч", -2.4, 1.1, .5, 1.2))): letters(k, "Plaster", tx, (x, -.06, z), h, .02, w_)
    ring(k("Plaster"), (1.5, -.065, 2.1), .42, .018, 1, 18); bar(k("Plaster"), (.8, -.065, 2.1), (2.4, -.065, 2.1), .03); bar(k("Plaster"), (1.5, -.065, 1.6), (1.5, -.065, 2.65), .03); k.done()
    # ---- пьедестал с артефактом под колпаком: артефакт ставит Studio на высоте 3.9
    k = K("Pedestal"); m, f = k("Metal_g"), k("Metal"); lathe(m, (0, 0, 0), (0, 0, 3.1), ((0, 1.5), (.08, 1.5), (.12, 1.15), (.8, 1.0), (.86, 1.35), (1, 1.35)), 8); lathe(k("Glass_p"), (0, 0, 3.12), (0, 0, 5.6), ((0, 1.1), (.7, 1.1), (.88, .85), (.97, .4), (1, .05)), 18, False); ring(f, (0, 0, 3.16), 1.14, .08, 2, 20); ring(k("Neon_c"), (0, 0, 3.12), .8, .05, 2, 18)
    cyl(f, (0, 0, 3.1), (0, 0, 3.4), .35, 10)
    for i in range(4): t = i * PI / 2 + .4; tube(f, [(O_(t) * .3, S(t) * .3, 3.35), (O_(t) * .5, S(t) * .5, 3.6)], .05); tube(k("Rubber"), [(O_(t) * 1.1, S(t) * 1.1, 1), (O_(t) * 1.6, S(t) * 1.6, .3), (O_(t) * 2.3, S(t) * 2.3, .08)], .09)
    box(m, (0, -1.15, 2.2), (1, .3, .7), (.4, 0, 0)); box(k("Neon_g"), (-.15, -1.33, 2.26), (.4, .03, .3), (.4, 0, 0)); cyl(k("Neon_r"), (.3, -1.3, 2.26), (.3, -1.37, 2.23), .07, 8); k.done()
    # ---- вытяжной шкаф 5.6 x 2.8 x 8
    k = K("FumeHood"); m = k("Plastic_w"); box(m, (0, 0, 1.5), (5.6, 2.8, 3)); box(k("CeramicTiles"), (0, 0, 3.06), (5.4, 2.7, .14)); box(m, (0, 1.32, 5.2), (5.6, .12, 4.4)); box(m, (0, 0, 7.6), (5.6, 2.8, .9))
    for x in (-2.72, 2.72): box(m, (x, 0, 5.2), (.14, 2.7, 4.3))
    box(k("Glass_p"), (0, -1.3, 6.2), (5.3, .06, 2)); box(k("Metal"), (0, -1.33, 5.18), (5.3, .12, .12)); cyl(k("CorrodedMetal"), (0, .3, 8), (0, .3, 11), .6, 12)
    for s in (-1, 1): box(m, (s * 1.35, -1.44, 1.5), (2.5, .08, 2.6)); box(k("Metal"), (s * .3, -1.52, 1.7), (.07, .08, .6))
    flask(k, (-1.4, .1, 3.14), 1.1, .4, "Glass_b"); flask(k, (.2, .3, 3.14), .9, .32, "Glass_a"); beaker(k, (1.4, -.1, 3.14), .6, .24, "Glass_c"); tube(k("Rubber"), [(-1.4, .1, 4.2), (-.8, .2, 4.7), (.2, .3, 4.0)], .035); k.done()
    # ---- сейф
    k = K("Safe"); m = k("Metal_d"); box(m, (0, .1, 1.7), (2.8, 2.4, 3.4)); box(m, (0, -1.14, 1.7), (2.5, .16, 3.1)); lathe(k("Metal"), (.1, -1.2, 1.9), (.1, -1.42, 1.9), ((0, .3), (.5, .26), (1, .22)), 16); wheel(k("Metal"), (.1, -1.45, 1.2), .36, 1); 
    for z in (.7, 2.7): cyl(k("Metal"), (-1.28, -1.16, z - .25), (-1.28, -1.16, z + .25), .09, 8)
    k.done()
    # ---- кипа бумаг и папок на полу
    k = K("PaperSpill")
    for i in range(26): t, r = rng.uniform(0, 6.28), rng.uniform(0, 2.6); paper(k, (O_(t) * r, S(t) * r, .02 + i * .003), 1, rng.uniform(0, 6), "Plaster" if i % 4 else "Cardboard")
    stack(k, (-.6, .3, .03), 7, .3); stack(k, (.7, -.2, .03), 4, 1.1); box(k("Cardboard_b"), (1.6, .9, .1), (.8, 1.08, .14), (.1, 0, 2)); k.done()

if PART == "machines":
    # ---- ЭВМ: стойка с бобинами 4 x 2.6 x 7.6
    k = K("Mainframe"); m, f = k("Metal_g"), k("Metal"); box(m, (0, .1, 3.8), (4, 2.4, 7.6)); box(k("Metal_d"), (0, 0, .15), (4.1, 2.7, .3)); box(k("Plastic_k"), (0, -1.12, 5.3), (3.5, .08, 3.0))
    for x in (-.82, .82):
        lathe(f, (x, -1.16, 5.6), (x, -1.32, 5.6), ((0, .74), (1, .74)), 20); cyl(k("Rubber"), (x, -1.32, 5.6), (x, -1.36, 5.6), .56, 18); cyl(f, (x, -1.36, 5.6), (x, -1.44, 5.6), .2, 10)
    tube(k("Rubber"), [(-1.2, -1.2, 5.0), (-.5, -1.2, 4.3), (.5, -1.2, 4.3), (1.2, -1.2, 5.0)], .03, 4); box(f, (0, -1.2, 4.25), (.9, .16, .3))
    for r in range(4):
        for i in range(14): box(k("Neon_r" if rng.random() < .12 else "Neon_g" if rng.random() < .3 else "Plastic_w"), (-1.5 + i * .23, -1.13, 3.4 - r * .24), (.12, .05, .12))
    box(m, (0, -1.13, 1.45), (3.5, .08, 1.9))
    for i in range(7): box(k("Rubber"), (0, -1.18, .8 + i * .2), (2.8, .02, .07))
    for x in (-1.4, 1.4): cyl(f, (x, -1.17, 2.2), (x, -1.24, 2.2), .1, 8)
    k.done()
    # ---- пульт управления 9 x 4 x 4.4
    k = K("Console"); m, f = k("Metal_g"), k("Metal"); box(m, (0, .3, 1.35), (9, 2.6, 2.7)); box(k("Metal_d"), (0, .3, .12), (9.1, 2.8, .24)); box(m, (0, -.55, 2.82), (9, 2.4, .16), (.18, 0, 0)); box(m, (0, 1.2, 3.75), (9, .9, 1.8), (-.2, 0, 0))
    for s in (-1, 1): box(m, (s * 4.45, .3, 2.6), (.16, 2.9, 1.2))
    for i in range(30):
        for r in range(4):
            if rng.random() < .55:
                x, y = -4.1 + i * .283, -1.45 + r * .34; z = 2.92 + (y + .55) * .18; c = rng.choice(("Plastic_r", "Plastic_k", "Plastic_w", "Neon_g", "Plastic_w", "Plastic_k", "Neon_r" if rng.random() < .4 else "Plastic_y")); box(k(c), (x, y, z), (.17, .17, .12), (.18, 0, 0))
    for i in range(3): x = -3 + i * 3; tube(f, [(x, -.1, 3.0), (x, -.25, 3.35)], .05); cyl(k("Plastic_k"), (x - .12, -.25, 3.38), (x + .12, -.25, 3.38), .1, 8)
    for i in range(12): gauge(k, (-4 + i * .73, .82 + (.1 if i % 2 else 0), 3.35 + (.62 if i % 2 else 0)), .28)
    for i in range(3): x = -2.9 + i * 2.9; box(k("Plastic_g"), (x, 1.0, 5.25), (1.9, 1.5, 1.4)); box(k("Neon_g" if i != 1 else "Neon_b"), (x - .1, .23, 5.28), (1.3, .03, 1.0)); box(k("Rubber"), (x - .1, .25, 5.28), (1.46, .04, 1.16))
    k.done(.4)
    # ---- дизель-генератор 10 x 4.2 x 6
    k = K("Generator"); m, f, c = k("Metal_g"), k("Metal"), k("CorrodedMetal"); 
    for y in (-1.5, 1.5): box(c, (0, y, .3), (10, .5, .6))
    for x in (-4, 0, 4): box(c, (x, 0, .3), (.5, 3.4, .5))
    box(m, (-1.4, 0, 2.2), (4.6, 2.2, 3)); box(m, (-1.4, 0, 3.95), (4.4, 1.3, .6))
    for i in range(6): x = -3.2 + i * .72; lathe(m, (x, 0, 4.2), (x, 0, 4.65), ((0, .3), (1, .26)), 10); tube(f, [(x, -.4, 4.35), (x, -1.0, 4.2), (x, -1.25, 3.2)], .05); cyl(f, (x, -1.1, 1.6), (x, -1.2, 1.6), .22, 10)
    cyl(c, (-3.4, 1.25, 3.5), (.6, 1.25, 3.5), .28, 10); tube(c, [(-1.4, 1.25, 3.5), (-1.4, 1.25, 5.2), (-1.4, 1.9, 6), (-1.4, 1.9, 9)], .3, 10)
    lathe(m, (1.1, 0, 2.2), (4.4, 0, 2.2), ((0, 1.1), (.05, 1.45), (.9, 1.45), (1, 1.0)), 20); ring(f, (1.5, 0, 2.2), 1.48, .08, 0, 20); ring(f, (3.9, 0, 2.2), 1.48, .08, 0, 20)
    for i in range(12): t = i * PI / 6; bar(f, (1.8, O_(t) * 1.47, 2.2 + S(t) * 1.47), (3.7, O_(t) * 1.47, 2.2 + S(t) * 1.47), .1)
    box(m, (2.8, -.2, 4.3), (2.2, 1.6, 1.4)); 
    for i in range(3): gauge(k, (2.1 + i * .65, -1.02, 4.5), .24)
    for i in range(4): cyl(k("Plastic_r" if i == 0 else "Plastic_k"), (2.1 + i * .45, -1.0, 3.95), (2.1 + i * .45, -1.12, 3.95), .09, 8)
    box(m, (-4.4, 0, 2.6), (.7, 3.2, 3.8)); 
    for i in range(12): box(k("Rubber"), (-4.78, -1.4 + i * .255, 2.6), (.06, .1, 3.4))
    lathe(k("CorrodedMetal_r"), (-1, 2.9, 1.4), (2.4, 2.9, 1.4), ((0, .7), (.04, .95), (.96, .95), (1, .7)), 16); tube(f, [(.5, 2.4, .9), (.2, 1.6, .7), (0, 1.1, 1.2)], .06); k.done()
    # ---- щит на стену 3.2 x .8 x 4.6 (начало: низ щита, задняя стенка y=0)
    k = K("Fusebox"); m = k("Metal_g"); box(m, (0, -.35, 2.3), (3.2, .7, 4.6)); box(m, (-2.1, -1.25, 2.3), (.08, 1.5, 4.4), (0, 0, .5)); box(k("Slate"), (0, -.71, 2.3), (2.9, .03, 4.3))
    for r in range(3):
        for i in range(5): box(k("Plastic_w"), (-1.1 + i * .55, -.8, 3.9 - r * .75), (.34, .18, .5)); box(k("Plastic_r" if rng.random() < .3 else "Plastic_k"), (-1.1 + i * .55, -.92, 3.9 - r * .75 + rng.choice((-.1, .1))), (.12, .14, .18))
    for x in (-.8, 0, .8): tube(k("Metal"), [(x, -.75, 1.6), (x, -1.0, 1.4), (x, -1.0, .8), (x, -.75, .6)], .06); 
    cyl(k("Plastic_k"), (-1, -1.02, 1.1), (1, -1.02, 1.1), .08, 8); tube(k("Rubber"), [(-.9, -.3, 4.6), (-.9, -.3, 6.5)], .12); tube(k("Rubber"), [(.4, -.3, 4.6), (.5, -.3, 6.5)], .09); tube(k("Rubber"), [(.9, -.3, 0), (1.1, -.5, -.6), (1.6, -.8, -1.5)], .07)
    box(k("Plastic_y"), (0, -.74, 4.35), (.5, .02, .32)); k.done()
    # ---- насос с мотором и трубами 7 x 3.4 x 5
    k = K("Pump"); m, c, f = k("Metal_g"), k("CorrodedMetal"), k("Metal"); box(k("Concrete"), (0, 0, .35), (7, 3.2, .7)); lathe(m, (.4, 0, 1.9), (3.1, 0, 1.9), ((0, .7), (.05, 1.05), (.9, 1.05), (1, .6)), 16)
    for i in range(10): t = i * PI / 5; box(m, (1.75, O_(t) * 1.08, 1.9 + S(t) * 1.08), (2.2, .09, .16), (t, 0, 0))
    cyl(f, (-.6, 0, 1.9), (.5, 0, 1.9), .2, 10); lathe(c, (-2.0, 0, 1.9), (-.6, 0, 1.9), ((0, 1.0), (.1, 1.25), (.9, 1.25), (1, .5)), 18); tube(c, [(-1.3, 0, 3.0), (-1.3, 0, 6.5)], .45, 12); tube(c, [(-1.9, 0, 1.9), (-3.0, 0, 1.9), (-3.4, 0, 1.6), (-3.4, 0, -.2)], .5, 12)
    for z in (3.4, 5.4): lathe(c, (-1.3, 0, z), (-1.3, 0, z + .3), ((0, .7), (1, .7)), 12)
    lathe(c, (-1.3, 0, 4.1), (-1.3, 0, 4.9), ((0, .5), (.5, .75), (1, .5)), 12); cyl(f, (-1.3, 0, 4.5), (-1.3, -1.4, 4.5), .08, 8); wheel(k("CorrodedMetal_r"), (-1.3, -1.4, 4.5), .65, 1); box(m, (1.75, 0, 3.05), (1, .8, .4)); gauge(k, (-1.3, -.62, 3.2), .3); k.done()
    # ---- трубы по стене с вентилем, 8 вдоль X, y=0 стена, центр z
    k = K("PipeRun"); c, f = k("CorrodedMetal"), k("Metal")
    for z, r, y in ((0, .5, -.75), (1.25, .3, -.55), (-1.0, .22, -.45)): cyl(c if r != .3 else k("Metal_g"), (-4, y, z), (4, y, z), r, 10)
    for x in (-3.3, 3.3): box(f, (x, -.3, .1), (.18, .5, 3.1)); ring(f, (x, -.75, 0), .54, .06, 0, 12)
    lathe(c, (-.45, -.75, 0), (.45, -.75, 0), ((0, .72), (.15, .72), (.16, .62), (.84, .62), (.85, .72), (1, .72)), 12); cyl(f, (0, -.75, 0), (0, -1.75, 0), .08, 6); wheel(k("CorrodedMetal_r"), (0, -1.75, 0), .52, 1); k.done()
    # ---- «колба» лаборатории Х-18: основание, стекло, крышка со шлангами. r 2.3, h 11
    for name, broken in (("Vat", 0), ("VatBroken", 1)):
        k = K(name); m, f, c = k("Metal_g"), k("Metal"), k("CorrodedMetal"); lathe(m, (0, 0, 0), (0, 0, 2), ((0, 3.0), (.12, 3.0), (.16, 2.7), (.7, 2.7), (.78, 2.95), (1, 2.95)), 20); lathe(m, (0, 0, 8.6), (0, 0, 10.6), ((0, 2.95), (.2, 2.95), (.28, 2.7), (.6, 2.5), (.8, 1.4), (1, 1.1)), 20)
        for z in (2.1, 8.5): ring(f, (0, 0, z), 2.75, .14, 2, 24)
        for i in range(6):
            t = i * PI / 3 + .26; p = Vector((O_(t) * 2.72, S(t) * 2.72, 0)); cyl(c, p + Vector((0, 0, 2)), p + Vector((0, 0, 8.6)), .14, 6)
        if not broken:
            lathe(k("Glass_p"), (0, 0, 2), (0, 0, 8.6), ((0, 2.4), (1, 2.4)), 24, False); lathe(k("Glass_v"), (0, 0, 2.05), (0, 0, 7.7), ((0, 2.25), (1, 2.25)), 20)
        else:
            n = 24; H = [2 + 1.2 + 2.2 * abs(mnoise.noise(Vector((i * .7, 3, 1)))) * 2 + (2.6 if 14 < i < 20 else 0) for i in range(n)]
            for i in range(n):
                a, b = i * 2 * PI / n, (i + 1) * 2 * PI / n; k("Glass_p").face([(O_(a) * 2.4, S(a) * 2.4, 2), (O_(b) * 2.4, S(b) * 2.4, 2), (O_(b) * 2.4, S(b) * 2.4, H[(i + 1) % n]), (O_(a) * 2.4, S(a) * 2.4, H[i])], Q)
            for i in range(22): t, r = rng.uniform(-2.6, -.4), rng.uniform(2.9, 5.6); s = rng.uniform(.2, .7); a = rng.uniform(0, 6); p = Vector((O_(t) * r, S(t) * r, .04)); k("Glass_p").face([p, p + Vector((O_(a) * s, S(a) * s, .02)), p + Vector((O_(a + .9) * s * .8, S(a + .9) * s * .8, .03))], [(0, 0)] * 3)
        for i in range(5):
            t = i * 1.25 + .4; r = Vector((O_(t), S(t), 0)); tube(k("Rubber"), [r * 1.6 + Vector((0, 0, 10)), r * 2.4 + Vector((0, 0, 11)), r * 3 + Vector((0, 0, 10.2)), r * 3.15 + Vector((0, 0, 8)), r * 3.2 + Vector((0, 0, 1)), r * 4 + Vector((0, 0, .1))], .13)
        tube(c, [(0, 0, 10.5), (0, 0, 14)], .7, 12); box(m, (0, -2.85, 1.3), (1.8, .6, 1.2), (.3, 0, 0)); gauge(k, (-.45, -3.12, 1.4), .27); gauge(k, (.25, -3.12, 1.4), .27); cyl(k("Neon_r" if broken else "Neon_g"), (.7, -3.1, 1.4), (.7, -3.2, 1.4), .09, 8); k.done()
    # ---- пси-установка лаборатории Х-16: колба с мозгом, обручи, катушки. r 7, h 26
    k = K("BrainRig"); m, f, c = k("Metal_g"), k("Metal"), k("CorrodedMetal"); lathe(k("Concrete"), (0, 0, 0), (0, 0, 2.4), ((0, 7.4), (.3, 7.4), (.35, 6.6), (1, 6.4)), 24); lathe(m, (0, 0, 2.4), (0, 0, 6), ((0, 5.8), (.2, 5.8), (.25, 5.0), (.7, 4.8), (.8, 5.4), (1, 5.4)), 24); lathe(m, (0, 0, 17.4), (0, 0, 22), ((0, 5.4), (.2, 5.4), (.3, 4.8), (.7, 3.6), (1, 2.2)), 24)
    lathe(k("Glass_p"), (0, 0, 6), (0, 0, 17.4), ((0, 4.7), (.5, 4.95), (1, 4.7)), 28, False); lathe(k("Glass_v"), (0, 0, 6.1), (0, 0, 16.4), ((0, 4.5), (.5, 4.7), (1, 4.5)), 22)
    for z in (8.6, 11.7, 14.8): ring(f, (0, 0, z), 5.25, .2, 2, 28)
    for i in range(8):
        t = i * PI / 4; r = Vector((O_(t), S(t), 0)); cyl(c, r * 5.3 + Vector((0, 0, 5.6)), r * 5.3 + Vector((0, 0, 18)), .22, 7); lathe(k("CorrodedMetal_r"), r * 6.7 + Vector((0, 0, 2.4)), r * 6.7 + Vector((0, 0, 6.6)), [(q / 12, .62 if q % 2 else .44) for q in range(13)], 12); tube(k("Rubber"), [r * 6.7 + Vector((0, 0, 6.6)), r * 7 + Vector((0, 0, 10)), r * 6 + Vector((0, 0, 17)), r * 4.4 + Vector((0, 0, 20))], .18)
    # мозг: два полушария с извилинами
    for s in (-1, 1):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=1); o = bpy.context.object; V = []
        for v in o.data.vertices:
            p = v.co.copy(); w = abs(mnoise.noise(p * 2.6 + Vector((s * 3, 0, 0)) + Vector((mnoise.noise(p * 2), mnoise.noise(p * 2.1 + Vector((9, 0, 0))), 0)) * .8)); q = p * (1 - .2 * math.exp(-w * 13)); V.append(Vector((s * 1.52 + q.x * 1.62, q.y * 2.9, 11.6 + q.z * 2.3)))
        for fc in o.data.polygons: k("Mud").face([V[i] for i in fc.vertices], [(0, 0)] * 3)
        bpy.data.objects.remove(o)
    lathe(k("Mud"), (0, .8, 10.2), (0, .4, 6.4), ((0, 1.1), (.3, .7), (.7, .5), (1, .6)), 12)
    for i in range(14): t = i * .45; tube(k("Rubber"), [(O_(t) * 2, S(t) * 2.4, 12.6 + S(i) * .8), (O_(t) * 3, S(t) * 3, 14.6), (O_(t) * 2.6, S(t) * 2.6, 17.4)], .06, 5)
    tube(c, [(0, 0, 22), (0, 0, 30)], 1.6, 14); k.done(.8)
    # ---- башня «Выжигателя» Х-10: бетонный ствол, гермодверь, трубы, прожектор. r 6, h 24
    k = K("Scorcher"); m, f, c = k("Metal_g"), k("Metal"), k("CorrodedMetal"); lathe(k("Concrete"), (0, 0, 0), (0, 0, 24), ((0, 6.3), (.04, 6.3), (.045, 5.6), (.46, 5.6), (.465, 6), (.5, 6), (.505, 5.6), (1, 5.6)), 28, False)
    for z in (5, 8, 14, 17, 20): ring(c, (0, 0, z), 5.66, .16, 2, 28)
    for i in range(10):
        t = i * PI / 5 + .3
        if abs(t - 1.5 * PI) < .5: continue
        r = Vector((O_(t), S(t), 0)); cyl(c, r * 6.0, r * 6.0 + Vector((0, 0, 24)), .28 if i % 2 else .16, 8); lathe(k("CorrodedMetal_r"), r * 6.0 + Vector((0, 0, 12.6)), r * 6.0 + Vector((0, 0, 14)), ((0, .5), (1, .5)), 10)
    box(m, (0, -5.7, 4.6), (5, .7, 8.6)); box(m, (0, -6.05, 4.6), (4.2, .3, 7.8)); wheel(f, (0, -6.5, 4.8), .9, 1); cyl(f, (0, -6.1, 4.8), (0, -6.5, 4.8), .14, 8)
    for z in (1.6, 7.6):
        for s in (-1, 1): cyl(f, (s * 1.2, -6.2, z), (s * 2.2, -6.2, z), .16, 8)
    lathe(k("Neon_o"), (0, -5.9, 11), (0, -6.4, 11), ((0, .7), (1, .6)), 14); lathe(m, (0, -5.7, 11), (0, -6.5, 11), ((0, 1.0), (1, 1.0)), 14, False); letters(k, "Plaster", "Х-10", (0, -6.4, 9.0), .9, .04, 3); k.done()
    # ---- кристалл Монолита с основанием, h 26
    k = K("Monolith"); r2 = random.Random(5)
    def shard(m, foot, h, r, tilt, spin, seed):
        r_ = random.Random(seed); n = 6; R = Matrix.Rotation(spin, 3, "Z") @ Matrix.Rotation(tilt, 3, "X"); lv = [(0, .8), (.25, 1), (.68, .86), (.88, .5), (1, .04)]; T = []
        w = [r_.uniform(.75, 1.15) for _ in range(n)]
        for z, q in lv: T.append([Vector(foot) + R @ Vector((O_(i * 2 * PI / n + .2 * z) * r * q * w[i], S(i * 2 * PI / n + .2 * z) * r * q * w[i] * .8, z * h)) for i in range(n)])
        for A, B in zip(T, T[1:]):
            for i in range(n): m.face([A[i], A[(i + 1) % n], B[(i + 1) % n], B[i]], Q)
        m.face(T[-1], [(0, 0)] * n)
    shard(k("Neon_m"), (0, 0, 0), 24, 3.3, 0, 0, 1); shard(k("Glass_m"), (0, 0, -.2), 25, 3.9, 0, 0, 1)
    for i in range(9): t = i * .7 + .2; rr = r2.uniform(2.6, 4.6); shard(k("Glass_m" if i % 3 else "Slate"), (O_(t) * rr, S(t) * rr, -.4), r2.uniform(4, 13), r2.uniform(.8, 1.7), r2.uniform(.12, .5), t + PI / 2, i + 10)
    for i in range(30): t, rr = r2.uniform(0, 6.28), r2.uniform(3.5, 9.5); s = r2.uniform(1, 3.2); blob(k("Slate" if i % 3 else "Concrete"), (O_(t) * rr, S(t) * rr, s * .2), (s * 1.3, s, s * .8), i, .35, 1)
    k.done(.2)
    # ---- крышка реактора «Елена»: r 14, начало в центре диска, ось Z; трубки каналов вниз и вверх
    k = K("ReactorLid"); lathe(k("Concrete"), (0, 0, -1.6), (0, 0, 1.6), ((0, 13.4), (.1, 14), (.9, 14), (1, 13.4)), 40); ring(k("CorrodedMetal"), (0, 0, 0), 14.1, .4, 2, 40)
    g = 0
    for x in range(-12, 13, 2):
        for y in range(-12, 13, 2):
            if x * x + y * y > 150 or r2.random() < .35: continue
            g += 1; h = r2.uniform(2, 9); q = (r2.uniform(-1.2, 1.2), r2.uniform(-1.2, 1.2)); tube(k("CorrodedMetal" if g % 3 else "Metal"), [(x, y, 1.5), (x + q[0] * .3, y + q[1] * .3, 1.5 + h * .5), (x + q[0], y + q[1], 1.5 + h)], .2, 5)
            if g % 2: h = r2.uniform(3, 10); tube(k("CorrodedMetal"), [(x, y, -1.5), (x + q[1] * .4, y + q[0] * .4, -1.5 - h * .6), (x + q[1] * 1.6, y + q[0], -1.5 - h)], .17, 5)
    k.done()
    # ---- топливные сборки россыпью и графит
    k = K("FuelRods")
    for i in range(11): t = r2.uniform(0, PI); c0 = Vector((r2.uniform(-3, 3), r2.uniform(-3, 3), .4 + i * .12)); d = Vector((O_(t), S(t), r2.uniform(-.05, .22))) * r2.uniform(3, 5.5); cyl(k("Metal"), c0 - d, c0 + d, .16, 6); [ring(k("CorrodedMetal"), c0 - d + d * 2 * q, .24, .05, 2, 8) for q in (.2, .5, .8)]
    for i in range(26): t, rr = r2.uniform(0, 6.28), r2.uniform(0, 6); s = r2.uniform(.6, 1.3); box(k("Slate"), (O_(t) * rr, S(t) * rr, s * .4), (s, s, s * r2.uniform(.6, 1.6)), (r2.uniform(-.6, .6), r2.uniform(-.6, .6), t))
    k.done()

if PART == "shells":
    # ---- кирпичный свод: 8 вдоль Y, ширина 10, стены до 5, свод до 10; пол z = 0. Лицом внутрь.
    k = K("Vault"); m = k("Brick"); N = 14; prof = [(-5, 0), (-5, 5)] + [(-O_(i * PI / N) * 5, 5 + S(i * PI / N) * 4.4) for i in range(1, N)] + [(5, 5), (5, 0)]
    for (x0, z0), (x1, z1) in zip(prof, prof[1:]): m.face([(x0, -4, z0), (x0, 4, z0), (x1, 4, z1), (x1, -4, z1)], Q)
    for y in (-3.4,):   # подпружная арка
        q = [(-4.55, 0), (-4.55, 5)] + [(-O_(i * PI / N) * 4.55, 5 + S(i * PI / N) * 3.95) for i in range(1, N)] + [(4.55, 5), (4.55, 0)]
        for (x0, z0), (x1, z1), (X0, Z0), (X1, Z1) in zip(q, q[1:], prof, prof[1:]):
            m.face([(x0, y - .6, z0), (x0, y + .6, z0), (x1, y + .6, z1), (x1, y - .6, z1)], Q); m.face([(x0, y - .6, z0), (x1, y - .6, z1), (X1, y - .6, Z1), (X0, y - .6, Z0)], Q); m.face([(x0, y + .6, z0), (X0, y + .6, Z0), (X1, y + .6, Z1), (x1, y + .6, z1)], Q)
    k.done(.5)
    # ---- бетонный тюбинг: труба 8 вдоль Y, радиус 6, пол z = 0 на высоте 1.4 от низа трубы
    k = K("Tubing"); m = k("Concrete"); N = 24
    for i in range(N):
        a, b = i * 2 * PI / N, (i + 1) * 2 * PI / N; P = lambda t, r, y: (O_(t) * r, y, 4.6 + S(t) * r); m.face([P(a, 6, -4), P(b, 6, -4), P(b, 6, 4), P(a, 6, 4)], Q)
        for y in (-3.7, .3): m.face([P(a, 5.6, y - .35), P(b, 5.6, y - .35), P(b, 5.6, y + .35), P(a, 5.6, y + .35)], Q); m.face([P(a, 5.6, y - .35), P(a, 6, y - .35), P(b, 6, y - .35), P(b, 5.6, y - .35)], Q); m.face([P(a, 5.6, y + .35), P(b, 5.6, y + .35), P(b, 6, y + .35), P(a, 6, y + .35)], Q)
    k.done(.6)
    # ---- пролом в стене: рваный край вокруг проёма 7 x 7.5, толщина 1.6, глыбы у пола
    k = K("Breach"); r2 = random.Random(3); n = 26
    for y0, y1, R0 in ((-.9, .9, 0),):
        A = []
        for i in range(n):
            t = i * 2 * PI / n; r = 1 + mnoise.noise(Vector((O_(t) * 2, S(t) * 2, 4))) * .22; A.append((O_(t) * 3.7 * r, max(-3.75, S(t) * 3.9 * r)))
        out = [(O_(i * 2 * PI / n), S(i * 2 * PI / n)) for i in range(n)]
        for i in range(n):
            j = (i + 1) % n; a, b = A[i], A[j]; e = 1.28; B = lambda p: (max(-5.4, min(5.4, p[0] * e * 1.1)), max(-3.76, min(5.6, p[1] * e * 1.12)))
            c_, d_ = B(a), B(b)
            for y, flip in ((y0 - .12, 0), (y1 + .12, 1)):
                f_ = [(a[0], y, a[1] + 3.75), (b[0], y, b[1] + 3.75), (d_[0], y * .85, d_[1] + 3.75), (c_[0], y * .85, c_[1] + 3.75)]; k("Concrete").face(f_ if flip else f_[::-1], Q)
            k("Concrete").face([(a[0], y0 - .12, a[1] + 3.75), (a[0], y1 + .12, a[1] + 3.75), (b[0], y1 + .12, b[1] + 3.75), (b[0], y0 - .12, b[1] + 3.75)], Q)
    for i in range(16): t = r2.uniform(.1, 3.04); r = 1.0; p = Vector((O_(t) * 3.9, r2.uniform(-.6, .6), 3.75 + S(t) * 4)); cyl(k("CorrodedMetal"), p, p + Vector((-O_(t) * r2.uniform(.5, 1.4), r2.uniform(-.4, .4), -S(t) * r2.uniform(.4, 1.2))), .06, 5)
    for i in range(18): s = r2.uniform(.6, 1.9); blob(k("Concrete"), (r2.choice((-1, 1)) * r2.uniform(1.8, 4.4), r2.uniform(-3.4, 3.4), s * .2), (s * 1.3, s, s * .8), i, .3, 1)
    k.done(.35)
    # ---- стальная дверь в раме, приоткрыта: проём 4.4 x 8 (низ 0), толщина стены 1.2
    k = K("SteelDoor"); m, f = k("Metal_g"), k("CorrodedMetal")
    for s in (-1, 1): box(f, (s * 2.3, 0, 4.1), (.3, 1.5, 8.2))
    box(f, (0, 0, 8.15), (4.9, 1.5, .3)); R = -1.9; h = Vector((-2.1, -.6, 0)); d = Vector((O_(R), S(R), 0))
    box(m, h + d * 2.05 + Vector((0, 0, 4)), (4.1, .2, 7.8), (0, 0, R)); 
    for z in (1.4, 6.6): box(m, h + d * 2.05 + Vector((0, 0, z)), (3.9, .34, .3), (0, 0, R))
    q = Vector((-S(R), O_(R), 0)); wheel(f, h + d * 2.9 + q * -.3 + Vector((0, 0, 4)), .38, 0); box(k("Plastic_y"), h + d * 2 + q * -.13 + Vector((0, 0, 5.6)), (1.1, .02, .6), (0, 0, R)); k.done()
    # ---- гермоворота 9 x 9: створка отъехала вбок
    k = K("BlastGate"); m, f = k("Metal_g"), k("CorrodedMetal")
    for s in (-1, 1): box(f, (s * 4.8, 0, 4.8), (.6, 2, 9.6))
    box(f, (0, 0, 9.5), (10.2, 2, .6)); box(f, (0, -1.1, 9.9), (18, .5, .5)); box(m, (-6.4, -1.3, 4.6), (6.4, .6, 9)); 
    for z in (1.5, 4.6, 7.7): box(m, (-6.4, -1.65, z), (6.2, .24, .5))
    for i in range(6): box(k("Plastic_y" if i % 2 else "Rubber"), (-3.32, -1.63, .9 + i * 1.5), (.3, .1, 1.5))
    for x in (-8.6, -4.2): cyl(f, (x, -1.35, 9.75), (x, -1.0, 9.75), .4, 12)
    k.done()
    # ---- перила 8, решётчатый настил 8 x 4, лестница-трап 4 x 8 x 8
    k = K("Rail"); m = k("CorrodedMetal")
    for x in (-3.9, -1.3, 1.3, 3.9): bar(m, (x, 0, 0), (x, 0, 3.4), .14)
    for z in (3.4, 1.8): bar(m, (-4, 0, z), (4, 0, z), .13)
    box(m, (0, 0, .15), (8, .08, .3)); k.done()
    k = K("Grating"); m = k("CorrodedMetal")
    for y in (-1.95, 0, 1.95): box(m, (0, y, -.12), (8, .12, .3))
    for i in range(33): box(m, (-4 + i * .25, 0, 0), (.05, 3.9, .1))
    for y in (-1.3, -.65, .65, 1.3): bar(m, (-4, y, .02), (4, y, .02), .05)
    k.done()
    k = K("Stair"); m = k("CorrodedMetal")   # поднимается в +Y: от (y -4, z 0) до (y 4, z 8)
    for s in (-1, 1): box(m, (s * 1.95, 0, 4), (.14, 11.3, .7), (PI / 4, 0, 0)); bar(m, (s * 1.95, -4, 3.2), (s * 1.95, 4, 11.2), .13); [bar(m, (s * 1.95, y, y + 4), (s * 1.95, y, y + 7.2), .1) for y in (-3.6, 0, 3.6)]
    for i in range(10): box(m, (0, -3.6 + i * .8, .5 + i * .8), (3.8, .8, .09))
    k.done()
    # ---- лампа-клетка на стену (y=0 стена), подвесной плафон на трубе (0 = лампа, труба вверх 2)
    k = K("CageLamp"); m = k("CorrodedMetal"); lathe(m, (0, 0, 0), (0, -.25, 0), ((0, .42), (1, .36)), 12); lathe(k("Neon_w"), (0, -.25, 0), (0, -.85, 0), ((0, .24), (.6, .24), (1, .08)), 10)
    for i in range(4): t = i * PI / 4; ring(m, (0, -.25, 0), .62, .025, 2 if i == 0 else 0, 10, PI, 2 * PI, 4) if i in (0, 2) else None
    ring(m, (0, -.5, 0), .55, .025, 1, 12); k.done()
    k = K("PipeLamp"); m = k("Metal_g"); lathe(m, (0, 0, .55), (0, 0, 0), ((0, .12), (.35, .3), (1, 1.05)), 18, False); lathe(m, (0, 0, .52), (0, 0, -.03), ((0, .1), (.35, .27), (1, 1.02))[::1], 18, False); cyl(m, (0, 0, .5), (0, 0, 2), .06, 6); lathe(k("Neon_w"), (0, 0, .3), (0, 0, -.05), ((0, .1), (.5, .22), (1, .06)), 10); k.done()
    # ---- решётка-перегородка 8 x 9 с дверью, сдвоенная труба вентиляции 8
    k = K("Duct"); m = k("Metal_g"); box(m, (0, 0, 0), (8, 2, 1.6)); [box(m, (x, 0, 0), (.16, 2.2, 1.8)) for x in (-3.9, 0, 3.9)]; box(k("Rubber"), (2, 0, -.81), (1.6, 1.2, .04)); [box(m, (2, -.5 + i * .25, -.84), (1.6, .05, .05), (.5, 0, 0)) for i in range(5)]; k.done()
    k = K("Bars"); m = k("CorrodedMetal")
    for i in range(17): x = -4 + i * .5; bar(m, (x, 0, 0), (x, 0, 9), .12)
    for z in (.4, 4.5, 8.6): box(m, (0, 0, z), (8, .1, .24))
    k.done()

if PART == "signs":
    CITY = _src.split('if PART == "city":')[1].split("# Дворец культуры")[0]
    CITY = CITY[CITY.index("    # шестнадцатиэтажка"):]
    CITY = CITY[:CITY.index("    # герб на решётке")]
    exec("if True:\n" + CITY + "\n    k.done()")   # та же башня без герба
    # ---- герб: каркас, колосья с лентой, солнце, земной шар, серп и молот, звезда. Начало в центре, перед в -Y
    k = K("Emblem"); m = k("CorrodedMetal")
    for x in (-10, -5, 0, 5, 10): bar(m, (x, .8, -12), (x, .8, 10.5), .3); bar(m, (x, .8, 5), (x, 7, -12), .24)
    for z in (-7, -1, 5, 10): bar(m, (-10.4, .8, z), (10.4, .8, z), .24)
    def flat(mat, pts, y=-.0, d=.45):
        """Плоская фигура (x, z) толщиной d: треугольники из многоугольника."""
        from mathutils.geometry import tessellate_polygon
        P = [Vector((x, z, 0)) for x, z in pts]; me = k(mat)
        area = sum(a.x * b.y - b.x * a.y for a, b in zip(P, P[1:] + P[:1]))
        if area < 0: P.reverse()
        for tri in tessellate_polygon([P]):
            a, b, c = (P[i] for i in tri)
            if (b - a).cross(c - a).z < 0: b, c = c, b
            me.face([(p.x, y - d, p.y) for p in (a, b, c)], [(0, 0)] * 3); me.face([(p.x, y, p.y) for p in (a, c, b)], [(0, 0)] * 3)
        for a, b in zip(P, P[1:] + P[:1]): me.face([(a.x, y, a.y), (b.x, y, b.y), (b.x, y - d, b.y), (a.x, y - d, a.y)], Q)
    def turn(pts, a, dx=0, dz=0): return [(x * O_(a) - z * S(a) + dx, x * S(a) + z * O_(a) + dz) for x, z in pts]
    # серп: внешняя дуга и внутренняя со сдвигом, к острию сходятся
    def sickle(R=4.3, n=30):
        out, inn = [], []
        for i in range(n + 1):
            t = i / n; a = -.62 * PI + t * 1.27 * PI; w = 1.12 * math.sin(PI * min(1, .16 + t * .84)) ** .75 * (1 - t ** 5) + .02
            out.append((O_(a) * R, S(a) * R)); inn.append((O_(a) * (R - w), S(a) * (R - w)))
        return out + inn[::-1]
    sk = sickle(); flat("Metal", sk, -.5, .5)
    e = Vector((sk[0][0] * .93, sk[0][1] * .93)); flat("Metal", turn([(-.42, .5), (.42, .5), (.3, -.1), (.52, -2.7), (.2, -3.2), (-.2, -3.2), (-.52, -2.7), (-.3, -.1)], -.62, e.x - .1, e.y + .1), -.45, .6)   # рукоять
    # молот накрест: рукоять под 45°, боёк с клиновым задком
    flat("Metal", turn([(-.4, -5.1), (.4, -5.1), (.36, 3.0), (-.36, 3.0)], PI / 4, .3, .0), -1.0, .45); flat("Metal", turn([(-2.0, 2.35), (1.35, 2.35), (2.1, 2.9), (2.1, 3.45), (1.35, 4.05), (-2.0, 4.05)], PI / 4, .3, .0), -.95, .75)
    # колосья: стебель и зёрна в два ряда, снизу перевиты лентой
    for s in (-1, 1):
        for i in range(17):
            t = -PI / 2 + s * (.3 + i * .148); c = Vector((O_(t) * 8.3, S(t) * 8.3)); tan = Vector((-S(t), O_(t))) * s; nor = Vector((O_(t), S(t)))
            for q in (-1, 1):
                d = (tan * .8 + nor * q * .6).normalized(); b = c + nor * q * .42; pts = [b - d * .15, b + d * .55 + Vector((-d.y, d.x)) * .42, b + d * 1.75, b + d * .55 - Vector((-d.y, d.x)) * .42]; flat("Metal_y", [(p.x, p.y) for p in pts], -.3 - (.05 if q > 0 else 0), .32)
        for i in range(5):
            t = -PI / 2 + s * (.36 + i * .34); a0, a1 = t - .1, t + .1; flat("Metal_r", [(O_(a0) * 7.2, S(a0) * 7.2), (O_(a0 + s * .05) * 9.5, S(a0 + s * .05) * 9.5), (O_(a1 + s * .05) * 9.5, S(a1 + s * .05) * 9.5), (O_(a1) * 7.2, S(a1) * 7.2)], -.45, .4)
    flat("Metal_r", [(-3.6, -9.6), (3.6, -9.6), (4.3, -8.6), (3.0, -7.6), (-3.0, -7.6), (-4.3, -8.6)], -.55, .45); letters(k, "Metal_y", "УРСР", (0, -1.08, -9.1), 1.0, .12, 4.6)
    # солнце с лучами под серпом
    flat("Metal_y", [(O_(i * PI / 14) * 2.3, -6.9 + S(i * PI / 14) * 1.9) for i in range(15)], -.2, .3)
    for i in range(9): t = PI * (.12 + i * .095); flat("Metal_y", [(O_(t - .035) * 2.8, -6.9 + S(t - .035) * 2.3), (O_(t) * 4.6, -6.9 + S(t) * 3.4), (O_(t + .035) * 2.8, -6.9 + S(t + .035) * 2.3)], -.2, .2)
    # звезда с гранями
    y, cz = -.4, 9.6
    A = [Vector((S(i * PI / 5) * (2.1 if i % 2 == 0 else .82), y, cz + O_(i * PI / 5) * (2.1 if i % 2 == 0 else .82))) for i in range(10)]
    for i in range(10): k("Metal_r").face([Vector((0, y - .7, cz)), A[(i + 1) % 10], A[i]], [(0, 0)] * 3); k("Metal_r").face([A[i], A[(i + 1) % 10], Vector((0, y + .1, cz))], [(0, 0)] * 3)
    k.done(.3)
    # ---- гостиница: старая модель без букв, вывеска отдельно
    HOTEL = _src.split("# гостиница «Полесье»")[1].split("    letters(k")[0] if "# гостиница «Полесье»" in _src else _src.split("# гостиница «Полісся»")[1].split("    letters(k")[0]
    HOTEL = HOTEL[:HOTEL.index("    for x in range(-24, 13, 6)")]; exec("if True:\n" + HOTEL + "\n    k.done()")
    k = K("HotelSign"); m = k("CorrodedMetal")   # буквы 7 высотой на решётке, начало: крыша под серединой вывески
    for x in range(-24, 25, 6): bar(m, (x, .5, 0), (x, .5, 11), .3); bar(m, (x, .5, 9), (x, 6, 0), .24)
    for z in (2.6, 6, 9.6): bar(m, (-26, .5, z), (26, .5, z), .26)
    letters(k, "Metal_l", "ПОЛІССЯ", (0, 0, 2.8), 6.6, .8, 46); letters(k, "Metal_l", "ГОТЕЛЬ", (-15, 0, 10.6), 2.0, .5, 12); k.done()
    # ---- табличка НИИ
    k = K("NiiSign"); m = k("CorrodedMetal")
    for x in range(-18, 19, 6): bar(m, (x, .4, 0), (x, .4, 5.4), .24); bar(m, (x, .4, 4.6), (x, 3, 0), .2)
    for z in (1, 4.6): bar(m, (-20, .4, z), (20, .4, z), .2)
    letters(k, "Metal_l", "НИИ «КОЛОС»", (0, 0, 1.0), 3.8, .5, 38); k.done()

objs = [o for L in items.values() for o in L]; big = 0
with open(os.path.join(OUT, "lab_%s_centers.txt" % PART), "w") as fh:
    for o in objs:
        V = [v.co for v in o.data.vertices]; lo = [min(v[a] for v in V) for a in range(3)]; hi = [max(v[a] for v in V) for a in range(3)]; c = [(a + b) / 2 for a, b in zip(lo, hi)]
        n = tris(o); big = max(big, n); fh.write('\t["%s"] = Vector3.new(%.4f, %.4f, %.4f),\n' % (o.name, c[0], c[2], -c[1]))
        if n > 9000: print("TRIS", o.name, n)
print("TOTAL", sum(tris(o) for o in objs), "MAX", big, "MESHES", len(objs)); export("lab_" + PART, objs)
# ---- просмотр
C_ = {"Concrete": (.42, .42, .39), "Plaster": (.72, .7, .62), "Glass": (.5, .62, .64), "Slate": (.03, .03, .03), "Wood": (.35, .24, .14), "WoodPlanks": (.3, .2, .12), "CorrodedMetal": (.25, .13, .08), "Metal": (.4, .42, .42), "Rubber": (.03, .03, .03), "Plastic": (.5, .5, .42), "CeramicTiles": (.55, .6, .55), "Leather": (.12, .07, .05), "Fabric": (.3, .06, .05), "Cardboard": (.4, .28, .15), "Brick": (.35, .14, .08), "Mud": (.45, .25, .22), "Neon": (.8, .8, .6)}
V_ = {"_a": (.5, .3, .05), "_b": (.1, .3, .12), "_c": (.25, .1, .03), "_d": (.08, .1, .09), "_g": (.22, .3, .25), "_k": (.03, .03, .03), "_r": (.45, .06, .04), "_w": (.75, .74, .66), "_y": (.6, .42, .08), "_s": (.05, .04, .03), "_l": (.6, .56, .44), "_v": (.15, .3, .1), "_p": (.5, .62, .64), "_m": (.3, .6, .75), "_o": (1, .5, .15)}
mats = {}
for o in objs:
    m = o.name.split("__")[1]
    if m not in mats:
        a, _, b = m.partition("_"); mats[m] = bpy.data.materials.new(m); mats[m].diffuse_color = (*(V_.get("_" + b) or C_.get(a, (.5, .5, .5))), .25 if b in ("p", "v") or m == "Glass" else 1)
    o.data.materials.clear(); o.data.materials.append(mats[m])
sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "MATERIAL"; sc.display.shading.show_cavity = True; sc.display.shading.show_shadows = True; sc.display.shading.show_backface_culling = PART != "furniture"; sc.render.resolution_x, sc.render.resolution_y = 520, 440
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 3000; cam.data.lens = 45
os.makedirs(os.path.join(OUT, "lab"), exist_ok=True)
for name, L in items.items():
    for o in objs: o.hide_render = o not in L
    V = [v.co for o in L for v in o.data.vertices]; lo = Vector([min(v[a] for v in V) for a in range(3)]); hi = Vector([max(v[a] for v in V) for a in range(3)]); ctr = (lo + hi) / 2; d = Vector((-.5, -1, .32)).normalized() * (hi - lo).length * 1.35
    cam.location = ctr + d; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); sc.render.filepath = os.path.join(OUT, "lab", PART + "_" + name + ".jpg"); sc.render.image_settings.file_format = "JPEG"; bpy.ops.render.render(write_still=True)
