# ================================================================ двигатели: пылезащита, выхлоп, открытый капот
for sd in (-1, 1):
    S.part("Engine", "paint", lathe([(0, -.15), (.30, -.15), (.36, -.06), (.368, .06), (.368, .20), (.352, .235), (.25, .24), (.22, .28), (.22, .33), (.265, .36), (.295, .42), (.30, .49), (.28, .575), (.215, .65), (.12, .695), (.05, .71), (0, .712)], (sd * .43, -4.12, 2.22), (0, 1, 0), 28))
    for a in range(6): t = math.tau * a / 6; S.part("Engine", "steel", tube([(sd * .43 + .31 * math.cos(t), -3.90, 2.22 + .31 * math.sin(t)), (sd * .43 + .275 * math.cos(t), -3.70, 2.22 + .275 * math.sin(t))], .012))
    S.part("Engine", "dark", tube([(sd * .78, -4.02, 2.10), (sd * .86, -4.25, 1.98), (sd * .84, -4.6, 1.86)], .045))                                                              # сброс пыли
    p0, p1 = np.array((sd * .55, -7.22, 2.22)), np.array((sd * 1.16, -7.45, 2.235)); S.part("Engine", "burnt", place("pipe(.232,.215,%s)" % num(np.linalg.norm(p1 - p0)), (p0 + p1) / 2, frame(p1 - p0))); S.part("Engine", "burnt", place("torus(.226,.014,segs=24,rings=8)", p1, frame(p1 - p0)))
    # ТВ3-117 под капотом
    S.part("Motor", "burnt", lathe([(0, 1.35), (.13, 1.35), (.20, 1.25), (.215, 1.0), (.25, .98), (.25, .93), (.20, .90), (.19, .55), (.24, .50), (.245, .30), (.27, .28), (.27, .22), (.245, .20), (.24, -.30), (.27, -.32), (.27, -.38), (.22, -.40), (.21, -.9), (0, -.95)], (sd * .43, -5.75, 2.21), (0, 1, 0), 24))
for k in range(9): a = math.radians(-70 + k * 20); S.part("Motor", "steel", tube([(.43 + .262 * math.cos(a), -5.28, 2.21 + .262 * math.sin(a)), (.43 + .275 * math.cos(a), -5.6, 2.21 + .275 * math.sin(a)), (.43 + .262 * math.cos(a + .15), -6.08, 2.21 + .262 * math.sin(a + .15))], .010))
for k in range(11): a = math.radians(-80 + k * 16); p = np.array((.43 + .262 * math.cos(a), -5.47, 2.21 + .262 * math.sin(a))); S.part("Motor", "steel", cyl(p, p + np.array((.045 * math.cos(a), 0, .045 * math.sin(a))), .016, 6))
S.part("Motor", "dark", box((.66, -5.95, 2.06), (.12, .26, .14), rotm("z", 4), .02)); S.part("Motor", "steel", lathe([(0, -.1), (.055, -.1), (.055, .08), (.03, .1), (0, .1)], (.68, -5.15, 2.08), (0, 1, 0), 12)); S.part("Motor", "dark", box((0, -5.9, 2.0), (1.5, 2.9, .05)))
cable((.68, -5.1, 2.12), (.72, -6.3, 2.32), .10, .016, 8, "Motor"); cable((.66, -5.3, 2.36), (.64, -6.35, 2.12), .05, .012, 7, "Motor"); cable((.72, -5.05, 2.05), (1.02, -5.35, 1.48), .05, .014, 7, "Motor")
# откинутый капот: висит на нижней петле
def flap(): return S.let("flap", "%s | cut(%s) | intersect(%s)" % (nacelle(1, 0), nacelle(1, -.02, 4.06, 8.7), S.let("fl", prism_x(soft([(-4.96, 1.995), (-6.44, 1.995), (-6.44, 2.505), (-4.96, 2.505)], .07), .5, 1.3))))
S.part("Engine", "paint", hinge(flap(), (.84, -5.70, 2.0), rotm("x", 4) @ rotm("y", 148), (.87, -5.72, 1.985)))
for s in (5.25, 6.15): S.part("Engine", "steel", tube([(.80, -s, 2.06), (.98, -s, 1.80)], .010))
# решётка маслорадиатора, крышки, заборники, «Липа», ВСУ
for k in range(7): S.part("Engine", "dark", box((-.21 + .07 * k, -5.42, 2.64), (.012, .05, .15)))
S.part("Engine", "dark", box((0, -5.45, 2.64), (.50, .012, .012)))
S.part("Engine", "gray", lathe([(0, 0), (.15, 0), (.15, .05), (.11, .08), (.11, .14), (.135, .17), (.145, .30), (.135, .42), (.09, .48), (0, .50)], (0, -8.35, 2.38), UP, 20))
for k in range(8): a = math.tau * k / 8; S.part("Engine", "dark", box((.142 * math.cos(a), -8.35 + .142 * math.sin(a), 2.67), (.012, .035, .22), rotm("z", math.degrees(a))))
S.part("Engine", "burnt", lathe([(.085, 0), (.10, 0), (.105, .22), (.092, .22)], (-.42, -8.1, 2.34), (-.8, -.3, .35), 16))
for sd in (-1, 1):
    for s, z, w, h in ((6.95, 2.55, .30, .16), (4.62, 2.50, .18, .12)):
        for k in range(4): S.part("Engine", "dark", box((sd * (.70 if s > 5 else .66), -s, z - .05 + .032 * k), (.09, w, .008), rotm("y", sd * 30)))
# ================================================================ нос: установка ЯкБ-12,7, прицел, штанга ДУАС
S.part("Nose", "dark", lathe([(0, -.05), (.27, -.05), (.30, 0), (.30, .07), (.27, .12), (0, .14)], (0, -.82, .07), (0, 0, -1), 26)); S.part("Nose", "dark", "sphere(.19,segs=22,rings=12) | move(0,-.80,-.03)")
A = np.array((.02, -.62, .0)); D = rotm("z", -13) @ rotm("x", 7) @ np.array((0, 1.0, 0)); RR = frame(D); S.part("Nose", "dark", place("box(.15,.17,.30) | bevel(all,.025)", A, RR)); S.part("Nose", "steel", cyl(A, A + D * .34, .062, 16))
for k in range(4): o = RR @ np.array((.027 * math.cos(k * math.pi / 2 + .5), .027 * math.sin(k * math.pi / 2 + .5), 0)); S.part("Nose", "dark", place("pipe(.0135,.007,.82)", A + o + D * .68, RR))
for q in (.42, .70, 1.02): S.part("Nose", "steel", place("cyl(.046,.018,segs=16)", A + D * q, RR))
S.part("Nose", "paint", lathe([(0, -.26), (.10, -.24), (.15, -.12), (.16, .10), (.15, .22), (.135, .24), (.125, .20), (0, .20)], (.36, -.72, .30), (.1, 1, -.05), 22)); S.part("Nose", "lens", lathe([(0, .215), (.11, .205), (.12, .19), (0, .18)], (.36, -.72, .30), (.1, 1, -.05), 18))      # «Радуга»
S.part("Nose", "paint", lathe([(0, -.20), (.08, -.18), (.115, -.05), (.12, .08), (.09, .17), (.04, .21), (0, .215)], (-.37, -.75, .34), (-.05, 1, -.05), 20))                                    # антенна слева
B0 = np.array((.44, -1.55, 1.30)); B1 = np.array((.56, -.10, 1.33)); S.part("Nose", "yellow", tube([tuple(B0), tuple(B0 + (B1 - B0) * .6), tuple(B1)], .017)); S.part("Nose", "steel", tube([tuple(B1), tuple(B1 + np.array((.01, .16, 0)))], .008))
for q in (.72, .88):
    c = B0 + (B1 - B0) * q; S.part("Nose", "steel", box(c, (.16, .035, .005), rotm("y", 20))); S.part("Nose", "steel", box(c - np.array((0, .05, 0)), (.005, .035, .16), rotm("y", 20)))
S.part("Nose", "steel", tube([(.43, -1.52, 1.24), (.44, -1.50, 1.30), (.47, -1.10, 1.30)], .012))
for sd in (-1, 1): S.part("Nose", "steel", tube([(sd * .24, -.34, .96), (sd * .29, -.02, 1.03), (sd * .30, .20, 1.035)], .010)); S.part("Nose", "lens", lathe([(0, -.05), (.07, -.05), (.07, .01), (.05, .03), (0, .035)], (sd * .2, -.045, .50), (sd * .3, 1, -.2), 14))
# ================================================================ обшивка: антенны, АСО, заплаты, подножки, гаргрот
for s, h, c in ((10.3, .34, .22), (13.6, .26, .16)): S.part("Hull", "gray", loft_z([(1.88, foil(s, s + c, .03, 5)), (1.92 + h, foil(s + .10, s + .10 + c * .55, .018, 5))]))
S.part("Hull", "gray", loft_z([(.38, foil(9.5, 9.72, .03, 5)), (.16, foil(9.62, 9.74, .018, 5))])); S.part("Hull", "dark", tube([(.0, -10.4, 2.24), (.02, -12.4, 2.06), (.0, -14.9, 2.20)], .006)); S.part("Hull", "dark", tube([(.30, -11.1, 1.86), (.36, -11.2, 2.02), (.30, -13.4, 1.98), (.22, -15.1, 1.95)], .009))
for sd in (-1, 1):
    for k in range(3):                                                                       # кассеты АСО-2В
        s, z = 11.15 + .20 * k, 1.42; x = sd * (skin_x(s, z) + .035); S.part("Hull", "dark", "%s | cut(%s)" % (box((x, -s, z), (.10, .17, .30), rotm("y", -sd * 6), .008), "union([%s])" % ",".join(cyl((x - .2 * 0, -s - .05 + .05 * i, z - .11 + .055 * j), (x + sd * .2, -s - .05 + .05 * i, z - .11 + .055 * j), .018, 8) for i in range(3) for j in range(5))))
    for s, z in ((1.15, .45), (2.05, .62), (2.75, .55), (3.5, .78), (4.35, 1.30)): x = sd * skin_x(s, z); S.part("Hull", "steel", tube([(x - sd * .02, -s + .09, z), (x + sd * .05, -s + .08, z), (x + sd * .05, -s - .08, z), (x - sd * .02, -s - .09, z)], .011))
    S.part("Hull", "gray", lathe([(0, -.02), (.05, -.02), (.05, .03), (.03, .05), (0, .055)], (sd * skin_x(9.9, 1.35), -9.9, 1.35), (sd, 0, 0), 12))
    for s in (5.55 if sd < 0 else 6.18, 6.80): x = sd * (skin_x(s, 1.17) - .012); S.part("Hull", "rubber", "%s | cut(%s)" % (prism_x(rrect(-s, 1.17, .44, .47, .11), x - .01, x + .022), prism_x(rrect(-s, 1.17, .355, .385, .08), x - .5, x + .5)))
    S.part("Hull", "lamp" if sd > 0 else "lens", lathe([(0, 0), (.045, 0), (.04, .05), (.02, .075), (0, .08)], (sd * (TIP + .03), -7.0, 1.36), (sd * .6, .8, 0), 12))
S.part("Hull", "paint", loft_s([(s, superell(w, 1.80, h, 1.84, 2, 2.2, 20)) for s, w, h in ((10.3, .03, 1.95), (10.8, .09, 1.995), (11.55, .088, 1.994))])); S.part("Hull", "paint", loft_s([(s, superell(w, 1.80, h, 1.84, 2, 2.2, 20)) for s, w, h in ((12.95, .085, 1.99), (14.6, .07, 1.98), (14.95, .03, 1.95))]))                # кожух вала
for s in (11.2, 11.5, 13.0, 13.7, 14.3): S.part("Hull", "steel", tube([(.092 * math.cos(a), -s, 1.845 + .155 * math.sin(a)) for a in steps(0, math.pi, 7)], .009))
# --- осколки стёкол в окнах салона
for sd, s in ((-1, 4.98), (-1, 6.18), (1, 6.18), (-1, 6.80), (1, 6.80)):
    x = sd * (skin_x(s, 1.17) - .03); S.part("Glass", "glass", "%s | cut(%s)" % (prism_x(win(s), x - .004, x + .004), prism_x(jag(-s + rng.uniform(-.03, .03), 1.19, .17, .19, rng, 13, .5), x - 1, x + 1)))
# ================================================================ рваный металл вокруг пробоин
def petals(poly, to3, mat="torn"):
    c = np.mean(np.array(poly), axis=0); n = len(poly)
    for i in range(0, n, 2):
        if rng.random() < .22: continue
        a, b = np.array(poly[i - 1]), np.array(poly[(i + 1) % n]); k = rng.uniform(.25, .6); o = rng.uniform(.04, .12); inw = -1 if rng.random() < .3 else 1; m = (a + b) / 2; out = (m - c) / (np.linalg.norm(m - c) + 1e-6); w = []
        for t, h in ((0, -.008), (.5, .55 * o), (1, o)): q = m - out * (t * k * .05) + (c - m) * (.10 * t); w.append([to3(q + (a - m) * (1 - .78 * t) * .9, h * inw), to3(q + (b - m) * (1 - .78 * t) * .9, h * inw + .01 * t)])
        S.part("Hull", mat, "sheet([%s],t=.007)" % ",".join(L(r) for r in w))
for (ax, sd, *_), poly in zip(TEARS, TEARPTS):
    if ax == "x": petals(poly, lambda q, h: (sd * (skin_x(-q[0], q[1]) + h), q[0], q[1]))
    else: petals(poly, lambda q, h: (q[0], q[1], HULL[1](-q[1]) + h))
for s, sd in ((12.2, -1), (12.55, 1), (9.55, 1)):                                            # силовой набор виден в пробоинах
    S.let("rb", "_boomin | cut(%s)" % loft_s([(q, hull(q, -.085)) for q in (s - .2, s, s + .2)])); S.part("Hull", "dark", "_rb | intersect(%s)" % box((0, -s, 1.4), (2, .03, 2)))
S.part("Hull", "steel", tube([(0, -s, 1.945) for s in steps(11.3, 13.1, 12)], .026)); S.part("Hull", "dark", cyl((0, -11.72, 1.945), (0, -11.82, 1.945), .048, 12)); S.part("Hull", "dark", cyl((0, -12.72, 1.945), (0, -12.80, 1.945), .048, 12))                      # вал рулевого винта
# --- сорванные листы: шпангоуты и стрингеры под ними
for poly, (sd, a, b, z0, z1) in zip(SKELPTS, SKEL):
    petals(poly, lambda q, h: (sd * (skin_x(-q[0], q[1]) + h), q[0], q[1])); n = max(2, round((b - a) / .27))
    for k in range(n):
        s = a + (b - a) * (k + .5) / n + rng.uniform(-.02, .02); t = S.let("fr%d" % len(S.names), loft_s([(q, hull(q, -.05)) for q in (s - .1, s, s + .1)])); u = S.let("fi%d" % len(S.names), loft_s([(q, hull(q, -.115)) for q in (s - .2, s, s + .2)]))
        S.part("Hull", "primer", "%s | cut(%s) | intersect(%s) | intersect(%s)" % (t, u, box((0, -s, 1), (3, .022, 3)), box((sd * .6, -s, (z0 + z1) / 2), (1.2, 1, z1 - z0 + .25)))); S.part("Hull", "primer", "_fi%d | cut(%s) | intersect(%s) | intersect(%s)" % (len(S.names) - 1, loft_s([(q, hull(q, -.122)) for q in (s - .3, s, s + .3)]), box((0, -s + .016, 1), (3, .035, 3)), box((sd * .6, -s, (z0 + z1) / 2), (1.2, 1, z1 - z0 + .25))))
    for k in range(3): z = z0 + (z1 - z0) * (k + .5) / 3; S.part("Hull", "primer", tube([(sd * (skin_x(q, z) - .062), -q, z + (rng.uniform(-.03, .03) if k == 1 else 0)) for q in steps(a - .12, b + .12, 6)], .011))
    for k in range(3): z = rng.uniform(z0 + .1, z1 - .05); cable((sd * (skin_x(a, z) - .17), -a + .1, z), (sd * (skin_x(b, z) - .17), -b - .1, z - .05), rng.uniform(.03, .14), rng.choice((.008, .012)), 8, "Hull", "rubber")
# ================================================================ обломки на земле: стоят отдельно, в координатах земли
def crumple(w, h, nx, ny, amp, bend):
    g = [[(w * (i / nx - .5) + rng.uniform(-.03, .03), h * (j / ny - .5) + rng.uniform(-.03, .03), bend * ((i / nx - .5) * 2) ** 2 + rng.uniform(-amp, amp)) for i in range(nx + 1)] for j in range(ny + 1)]
    return "sheet([%s],t=.010)" % ",".join(L(r) for r in g)
bl = blade_solid(0, 3.6, lambda r: .10 * math.sin(r * 1.3) + .05, lambda r: .02 * r * r, lambda r: 4 * r, 12, .56, .56)
S.part("DebrisBlade", "blade", place(bl + " | cut(%s)" % prism_y(soft([(-.5, -.2), (.9, -.2), (.9, .5), (.4, .32), (.3, .6), (.2, .26), (.1, .36), (.0, .12), (-.5, .2)], .01, 1), -2, 2), (-4.3, 1.2, .10), np.column_stack([np.cross(UP, (.5, .866, 0)), UP, (.5, .866, 0)])))
wheel((-2.9, -10.2, .135), rotm("z", 40) @ rotm("y", 84), .36, .24, "DebrisWheel"); S.part("DebrisWheel", "steel", cyl((-2.9, -10.2, .16), (-2.55, -10.0, .34), .045, 12)); S.part("DebrisWheel", "rust", cyl((-2.55, -10.0, .34), (-2.42, -9.93, .40), .03, 10))
pod((-2.3, -5.6, .235), rotm("z", 32) @ rotm("x", -2), True, "DebrisPod")
for x, y, a in ((-1.75, -4.45, 70), (-2.2, -4.2, 20), (-1.5, -4.0, 110)):                     # С-5
    d = np.array((math.cos(math.radians(a)), math.sin(math.radians(a)), .01)); S.part("DebrisPod", "olive", lathe([(0, -.42), (.02, -.42), (.027, -.38), (.027, .25), (.022, .34), (.008, .44), (0, .45)], (x, y, .04), d, 10))
S.part("DebrisPanelA", "paint", place(crumple(1.1, .75, 7, 5, .035, .16), (2.9, -3.2, .07), rotm("z", 25) @ rotm("x", 4))); S.part("DebrisPanelB", "paint", place(crumple(.8, .5, 5, 4, .04, .10), (-2.4, -12.7, .07), rotm("z", -50) @ rotm("y", 6)))
S.part("DebrisDoor", "paint", hinge("_dll", (-.86, -5.27, .5), rotm("z", 25) @ rotm("y", 84), (-2.15, -7.4, .08)) if S.let("dll", "_outer | cut(_inner) | intersect(%s)" % prism_x(soft([(-4.675, .18), (-5.865, .18), (-5.865, .83), (-4.675, .83)], .08), -.45, -1.3)) else "")
S.part("DebrisCowl", "paint", hinge("_cw2", (-.86, -5.7, 2.25), rotm("z", -35) @ rotm("y", 82), (-2.6, -2.6, .10)) if S.let("cw2", "%s | cut(%s) | intersect(%s)" % (nacelle(-1, 0), nacelle(-1, -.02, 4.06, 8.7), prism_x(rrect(-5.7, 2.25, 1.3, .5, .07), -.5, -1.3))) else "")
