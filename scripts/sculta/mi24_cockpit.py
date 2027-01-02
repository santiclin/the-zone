# ================================================================ фонари кабин
G = table([(.70, 1.16, .20), (.80, 1.30, .31), (1.0, 1.50, .41), (1.35, 1.69, .475), (1.8, 1.77, .49), (2.2, 1.72, .47), (2.48, 1.58, .43), (2.62, 1.47, .38)])
K = table([(2.42, 1.52, .34), (2.55, 1.78, .44), (2.8, 2.07, .52), (3.15, 2.28, .555), (3.6, 2.36, .56), (3.95, 2.32, .54), (4.25, 2.19, .50), (4.52, 2.02, .46)])
def dome(T, a, b, n, base, mid, grow=0.0, low=0.0):
    return loft_s([(s, superell(T[1](s), base - low, T[0](s), min(mid, T[0](s) - .04), 3.2, 2.35, 36, 0, grow)) for s in [a + (b - a) * (k / (n + 4)) ** 1.5 for k in range(n + 5)]])
def fat(poly, d):
    """Контур, раздутый на d наружу."""
    q = np.array(ccw(poly)); n = np.roll(q, -1, 0) - np.roll(q, 1, 0); n = np.column_stack([n[:, 1], -n[:, 0]]); return [tuple(p) for p in q + n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9) * d]
def canopy(tag, T, a, b, n, base, mid, polys, holes):
    panes = [prism_y(p, y0, y1) if ax == "y" else prism_x(p, y0, y1) for ax, p, y0, y1 in polys]; rims = [prism_y(fat(p, .024), y0, y1) if ax == "y" else prism_x(fat(p, .024), y0, y1) for ax, p, y0, y1 in polys]
    o, i = S.let(tag + "o", dome(T, a, b, n, base, mid)), S.let(tag + "i", dome(T, a + .06, b - .03, n, base, mid, -.036, .12))
    ps = [S.let("%sp%d" % (tag, k), p) for k, p in enumerate(panes)]
    S.part("Canopy", "paint", "%s | cut(%s) | " % (o, i) + " | ".join("cut(%s)" % p for p in ps))
    f = S.let(tag + "f", "%s | cut(%s)" % (dome(T, a, b, n, base, mid, .008), dome(T, a + .004, b - .004, n, base, mid, -.006, .12)))                                         # накладные рамы
    for r, p in zip(rims, ps): S.part("Canopy", "frame", "%s | intersect(%s) | cut(%s)" % (f, r, p))
    g0, g1 = S.let(tag + "g0", dome(T, a, b, n, base, mid, -.009)), S.let(tag + "g1", dome(T, a + .012, b - .012, n, base, mid, -.019, .12))
    gs = S.let(tag + "gs", "%s | cut(%s)" % (g0, g1)); hs = [S.let("%sh%d" % (tag, k), h) for k, h in enumerate(holes)]
    for k, p in enumerate(ps): S.part("Glass", "glass", "%s | intersect(%s)%s" % (gs, p, "".join(" | cut(%s)" % h for h in hs)))
# стёкла: лобовое плоским проёмом спереди, боковые насквозь
canopy("gu", G, .70, 2.62, 13, 1.0, 1.28,
       [("y", soft([(-.25, 1.27), (.25, 1.27), (.20, 1.60), (-.20, 1.60)], .05), -.5, -1.14), ("x", soft([(-1.20, 1.21), (-1.98, 1.24), (-2.02, 1.64), (-1.44, 1.64), (-1.22, 1.50)], .06), -1, 1),
        ("x", soft([(-2.08, 1.28), (-2.44, 1.34), (-2.42, 1.53), (-2.09, 1.62)], .04), -1, 1), ("x", soft([(-.90, 1.18), (-1.14, 1.20), (-1.14, 1.44), (-.93, 1.31)], .03), -1, 1)],
       [prism_x(jag(-1.62, 1.44, .28, .17, rng, 15, .6), 0, 1), prism_x(jag(-2.28, 1.45, .10, .08, rng, 9, .6), -1, 0), prism_y(jag(.07, 1.45, .07, .06, rng, 11, .6), -.5, -1.2)])
canopy("pi", K, 2.42, 4.52, 13, 1.3, 1.72,
       [("y", soft([(-.31, 1.76), (.31, 1.76), (.25, 2.13), (-.25, 2.13)], .05), -2.3, -2.93), ("x", soft([(-3.02, 1.72), (-3.70, 1.72), (-3.70, 2.22), (-3.28, 2.22), (-3.04, 2.07)], .06), -1, 1),
        ("x", soft([(-3.80, 1.74), (-4.26, 1.80), (-4.22, 2.08), (-3.80, 2.20)], .05), -1, 1), ("x", soft([(-2.66, 1.62), (-2.94, 1.68), (-2.95, 1.98), (-2.72, 1.80)], .03), -1, 1)],
       [prism_x(jag(-3.40, 1.98, .30, .21, rng, 17, .6), -1, 0), prism_x(jag(-3.95, 1.95, .14, .12, rng, 11, .6), 0, 1), prism_y(jag(-.10, 1.97, .11, .09, rng, 11, .6), -2.2, -3)])
for sd in (-1, 1):                                                                         # поручни, петли и замки
    S.part("Canopy", "dark", tube([(sd * (G[1](s) + .012), -s, 1.235) for s in steps(1.15, 2.3, 7)], .013)); S.part("Canopy", "dark", tube([(sd * (K[1](s) + .012), -s, 1.70) for s in steps(2.9, 4.2, 7)], .013))
    for s in (3.12, 3.62): S.part("Canopy", "steel", box((sd * .575, -s, 1.70), (.03, .09, .05), None, .006))
S.part("Canopy", "dark", tube([(-.17, -.83, 1.335), (-.02, -.90, 1.45), (.07, -.965, 1.52)], .008)); S.part("Canopy", "dark", tube([(-.2, -2.56, 1.83), (-.05, -2.64, 1.95), (.08, -2.72, 2.05)], .009))   # щётки стеклоочистителей

# ================================================================ кабины внутри
S.part("Inside", "primer", "_inner | intersect(%s)" % box((0, -1.62, .38), (2, 1.5, .04))); S.part("Inside", "primer", "_inner | intersect(%s)" % box((0, -3.35, .74), (2, 1.9, .04)))
S.part("Inside", "primer", "_inner | intersect(%s) | cut(%s)" % (box((0, -2.50, .9), (2, .035, 1.8)), prism_y(rrect(.3, .35, .25, .3, .05), -2.3, -2.7)))
S.part("Inside", "primer", "_inner | intersect(%s) | cut(%s)" % (box((0, -4.42, .9), (2, .04, 2)), prism_y(rrect(-.25, .85, .5, 1.1, .08), -4.3, -4.5)))
S.part("Inside", "primer", "_inner | intersect(%s)" % box((0, -8.30, .9), (2, .035, 2)))
def seat(x, s, z, tilt=0, mat="cloth"):
    R = rotm("x", -6 + tilt)
    def at(u, v, w): return tuple(np.array([x, -s, z]) + R @ np.array([u, v, w]))
    S.part("Inside", "dark", box(at(0, 0, .04), (.40, .40, .08), R, .02)); S.part("Inside", mat, box(at(0, .02, .12), (.37, .36, .09), R, .035, 2))
    S.part("Inside", "dark", box(at(0, -.215, .40), (.41, .05, .72), R, .02)); S.part("Inside", mat, box(at(0, -.165, .38), (.35, .07, .54), R, .03, 2)); S.part("Inside", mat, box(at(0, -.165, .74), (.24, .08, .14), R, .03, 2))
    for sx in (-1, 1): S.part("Inside", "cloth", tube([at(sx * .09, -.12, .66), at(sx * .10, -.11, .40), at(sx * .07, .0, .18), at(sx * .12, .19, .17)], .014)); S.part("Inside", "steel", tube([at(sx * .21, -.2, .1), at(sx * .22, -.1, .27), at(sx * .22, .14, .27)], .014))
seat(0, 1.95, .46); seat(0, 3.72, .98, -5)
def gauges(s, z, w, h, cols, rows, tilt):
    R = rotm("x", tilt); S.part("Inside", "dark", box((0, -s, z), (w, .07, h), R, .015))
    for i in range(cols):
        for j in range(rows):
            p = np.array([0, -s, z]) + R @ np.array([(i - (cols - 1) / 2) * w / cols * .94, -.038, (j - (rows - 1) / 2) * h / rows * .92]); r = .036 if (i + j) % 3 else .047
            S.part("Inside", "gauge", lathe([(0, 0), (r * .86, 0), (r * .88, .012), (r, .012), (r, -.01), (0, -.01)], p, R @ np.array([0, -1, 0]), 12))
gauges(1.28, 1.02, .72, .24, 5, 2, 12); gauges(2.95, 1.47, .86, .34, 7, 3, 10)
S.part("Inside", "dark", box((.10, -1.33, 1.12), (.17, .22, .22), rotm("z", 8), .03)); S.part("Inside", "steel", cyl((.10, -1.44, 1.12), (.10, -1.56, 1.14), .045, 14))                         # прицел
S.part("Inside", "dark", box((0, -2.86, 1.72), (.22, .16, .10), None, .03)); S.part("Inside", "glass", box((0, -2.84, 1.83), (.12, .008, .13), rotm("x", 35)))                     # коллиматор АСП-17
for s, z in ((1.58, .40), (3.34, .76)):                                                     # ручка и педали
    S.part("Inside", "dark", tube([(0, -s, z), (.005, -s - .02, z + .25), (.03, -s - .05, z + .42), (.03, -s - .03, z + .52)], .016)); S.part("Inside", "rubber", box((.03, -s - .03, z + .55), (.04, .05, .12), None, .012))
    for sx in (-1, 1): S.part("Inside", "steel", box((sx * .13, -s + .26, z + .12), (.09, .03, .12), rotm("x", 25), .006))
for sx in (-1, 1):
    S.part("Inside", "dark", box((sx * .46, -3.45, 1.16), (.17, .9, .26), None, .02))
    for k in range(9): S.part("Inside", "steel", cyl((sx * .46 + rng.uniform(-.05, .05), -3.08 - k * .09, 1.28), (sx * .46 + rng.uniform(-.06, .06), -3.08 - k * .09, 1.325), .009, 6))

# ================================================================ десантный отсек
S.part("Cabin", "floor", "_inner | intersect(%s)" % box((0, -6.38, .135), (2, 3.8, .05)))
S.let("in2", loft_s([(s, hull(s, -.115)) for s in steps(4.3, 8.5, 7)]))
for s in (4.62, 5.94, 6.49, 7.14, 7.72): S.part("Cabin", "primer", "_inner | cut(_in2) | intersect(%s)" % box((0, -s, 1), (3, .045, 3)))      # шпангоуты
for sd in (-1, 1):
    for z in (1.50, 1.68): S.part("Cabin", "primer", tube([(sd * (skin_x(s, z) - .075), -s, z) for s in steps(6.0 if sd > 0 else 4.7, 8.2, 5)], .014))
for side in (-1, 1):                                                                         # лавки спина к спине
    S.part("Cabin", "cloth", box((side * .22, -6.35, .56), (.36, 2.3, .06), rotm("y", side * 4), .022, 2)); S.part("Cabin", "cloth", box((side * .035, -6.35 - side * .05, .86), (.045, 2.2, .44), rotm("y", side * 6), .015))
    for s in (5.35, 6.35, 7.35): S.part("Cabin", "steel", tube([(side * .38, -s, .16), (side * .37, -s, .53), (side * .05, -s, .53), (side * .02, -s, 1.10)], .017))
    S.part("Cabin", "steel", tube([(side * .385, -5.2, .545), (side * .385, -7.5, .545)], .017))
S.part("Cabin", "crate", box((-.50, -7.85, .36), (.42, .62, .36), rotm("z", 14), .012)); S.part("Cabin", "steel", box((-.50, -7.85, .47), (.435, .05, .16), rotm("z", 14), .004)); S.part("Cabin", "crate", box((.50, -7.95, .31), (.36, .44, .26), rotm("z", -22) @ rotm("x", 9), .012))
S.part("Cabin", "lamp", lathe([(0, 0), (.07, 0), (.06, .05), (0, .06)], (0, -5.6, 1.83), (0, 0, -1), 14))
def cable(a, b, sag, r=.011, n=9, g="Cabin", mat="rubber"):
    a, b = np.array(a, float), np.array(b, float); w = [rng.uniform(-.03, .03) for _ in range(n + 1)]
    S.part(g, mat, tube([tuple(a + (b - a) * t + np.array([w[i] * (0 < i < n), 0, -sag * 4 * t * (1 - t)])) for i, t in enumerate(steps(0, 1, n))], r))
cable((-.3, -4.75, 1.72), (.1, -6.9, 1.74), .22); cable((.2, -5.0, 1.74), (.35, -7.7, 1.7), .12); cable((-.1, -4.9, 1.74), (-.25, -5.25, .98), .0, .010); cable((.42, -6.1, 1.65), (.55, -6.5, 1.05), .10, .012)
for x, s in ((-.3, 2.9), (.25, 2.88), (.34, 1.25)): cable((x, -s, 1.25 if s > 2 else .9), (x + rng.uniform(-.1, .1), -s - .12, .82 if s > 2 else .45), .03, .009, 6, "Inside")

# ================================================================ двери салона: справа раскрыты, верхняя перекошена
def door(tag, z0, z1, sd, holes=()):
    e = "_outer | cut(_inner) | intersect(%s)" % prism_x(soft([(-4.675, z0), (-5.865, z0), (-5.865, z1), (-4.675, z1)], .08), .45 * sd, 1.3 * sd)
    return S.let(tag, e + "".join(" | cut(%s)" % h for h in holes))
def hinge(src, at, R, to=None): return "%s | move%s | rot%s | move%s" % (src, P([-c for c in at]), P(euler(R)), P(to or at))
up = door("dup", .875, 1.55, 1, [S.let("dw0", prism_x(win(WIN[0]), .4, 1.3)), S.let("dw1", prism_x(win(WIN[1]), .4, 1.3))]); lo = door("dlo", .18, .855, 1)
U = rotm("x", 7) @ rotm("y", -82); S.part("Hull", "paint", hinge(up, (.80, -5.27, 1.60), U, (.83, -5.29, 1.62)))
for s in (4.80, 5.72): S.part("Hull", "steel", tube([tuple(np.array([.83, -5.29, 1.62]) + U @ np.array([.0, 5.27 - s, -.40])), (.80, -s, 1.33)], .012))                        # упоры двери
W = rotm("z", -2) @ rotm("y", 97); S.part("Hull", "paint", hinge(lo, (.84, -5.27, .17), W, (.86, -5.27, .15)))
for k in (0, 1):                                                                             # подножки на нижней створке
    p = np.array([.86, -5.27, .15]) + W @ np.array([-.10, .18 - .36 * k, .24 + .2 * k]); S.part("Hull", "steel", box(p, (.10, .30, .025), W, .004))
