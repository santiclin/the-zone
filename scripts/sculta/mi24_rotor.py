# ================================================================ втулка и лопасти
HX, HY, HZ = 0.0, -6.3, 3.34; UP = np.array([0, 0, 1.0])
S.part("Rotor", "steel", lathe([(0, 2.55), (.17, 2.55), (.17, 2.86), (.13, 2.90), (.13, 3.05), (.20, 3.10), (.24, 3.20), (.24, 3.46), (.19, 3.52), (.19, 3.60), (.14, 3.66), (0, 3.68)], (HX, HY, 0), UP, 28))
S.part("Rotor", "dark", lathe([(.135, 2.90), (.36, 2.92), (.40, 2.95), (.40, 3.00), (.33, 3.03), (.135, 3.04)], (HX, HY, 0), UP, 28)); S.part("Rotor", "rubber", lathe([(.20, 2.76), (.29, 2.76), (.27, 2.80), (.30, 2.83), (.25, 2.87), (.18, 2.88)], (HX, HY, 0), UP, 24))
for k in range(3): a = math.tau * k / 3 + .4; S.part("Rotor", "steel", tube([(HX + .30 * math.cos(a), HY + .30 * math.sin(a), 2.62), (HX + .36 * math.cos(a), HY + .36 * math.sin(a), 2.95)], .022))
def droopy(amp, p, kink=None, lift=0.0):
    def f(r):
        d = amp * max(0, (r - .9) / 7.5) ** p
        if kink: d += max(0, r - kink[0]) * kink[1]
        return -d + lift * r
    return f
def blade_solid(r0, r1, drop, sweep=lambda r: 0, twist=lambda r: 0, n=20, chord=.56, root=.20, grow=0.0):
    st = []
    for r in steps(r0, r1, n):
        c = root + (chord - root) * min(1, max(0, (r - r0 + (.9 if r0 > 2 else 0)) / .55)); t = .105 if c > .5 else .16; a = math.radians(twist(r)); pts = []
        for x, y in foil(0, c, t * c, 7): u, v = -y - c * .25, x; pts.append((u * math.cos(a) - v * math.sin(a) + sweep(r), u * math.sin(a) + v * math.cos(a) + drop(r)))
        st.append((r, pts))
    return _loft(st, "")
from sc import _loft
def blade(az, r1, drop, sweep=lambda r: 0, twist=lambda r: 0, torn=False):
    a = math.radians(az); rad = np.array([math.cos(a), math.sin(a), 0]); R = np.column_stack([np.cross(UP, rad), UP, rad]); O = np.array([HX, HY, HZ])
    def W(u, v, r): return tuple(O + R @ np.array([u, v, r]))
    # рукав: вертикальный и горизонтальный шарниры, осевой шарнир, демпфер, тяга шага
    S.part("Rotor", "steel", box(W(0, 0, .30), (.17, .20, .26), R, .02)); S.part("Rotor", "dark", cyl(W(-.13, 0, .42), W(.13, 0, .42), .062, 16)); S.part("Rotor", "steel", box(W(0, 0, .52), (.12, .15, .20), R, .018)); S.part("Rotor", "dark", cyl(W(0, -.13, .63), W(0, .13, .63), .062, 16))
    S.part("Rotor", "steel", place("revolve(%s,segs=18)" % L([(0, .66), (.075, .66), (.085, .70), (.085, .98), (.098, 1.0), (.098, 1.06), (.075, 1.09), (.07, 1.18), (0, 1.18)]), O, R))
    S.part("Rotor", "steel", box(W(.13, -.02, .95), (.22, .06, .07), R, .012)); S.part("Rotor", "steel", tube([W(.22, -.04, .93), W(.20, -.36, .40)], .014)); S.part("Rotor", "dark", cyl(W(-.10, .05, .28), W(-.15, .03, .80), .034, 12)); S.part("Rotor", "steel", cyl(W(-.15, .03, .78), W(-.14, .02, .98), .016, 8))
    for q in (-1, 1): S.part("Rotor", "steel", box(W(0, q * .035 + drop(1.28), 1.28), (.17, .016, .34), R, .004))
    for q in (-.045, .045): S.part("Rotor", "dark", cyl(W(q, -.07 + drop(1.33), 1.33), W(q, .07 + drop(1.33), 1.33), .017, 8))
    e = blade_solid(1.22, r1, drop, sweep, twist, 24 if r1 > 6 else 14)
    if torn:
        z = prism_y(soft([(-.5, r1 + .2), (.9, r1 + .2), (.9, r1 - .52), (.34, r1 - .42), (.28, r1 - .72), (.18, r1 - .30), (.10, r1 - .36), (.06, r1 - .08), (-.02, r1 - .16), (-.10, r1 - .02), (-.5, r1 - .05)], .01, 1), -4, 4); e += " | cut(%s)" % z
        S.part("Blades", "steel", place(tube([(0, drop(r1 - .5), r1 - .5), (.0, drop(r1) - .01, r1 - .1), (.03, drop(r1) - .06, r1 + .16)], .024), O, R))
        for k in range(4): u = .10 + .07 * k; S.part("Blades", "blade", place("sheet(%s,t=.005)" % ("[" + ",".join(L([(u - .016 + w, drop(r) + .01 + b, r), (u + .016 + w, drop(r) + .012 + b, r)]) for r, b, w in ((r1 - .75, 0, 0), (r1 - .5, .0, 0), (r1 - .30, -.03 - .03 * k, .02), (r1 - .14, -.12 - .03 * k, .05))) + "]"), O, R))
    S.part("Blades", "blade", place(e, O, R))
    if not torn:                                                                            # триммеры у конца
        st = []
        for r in steps(r1 - 2.0, r1 - 1.45, 3): q = math.radians(twist(r)); st.append((r, [(u * math.cos(q) - v * math.sin(q) + sweep(r), u * math.sin(q) + v * math.cos(q) + drop(r)) for u, v in ((.385, -.004), (.50, -.010), (.50, -.004), (.385, .004))]))
        S.part("Blades", "steel", place(_loft(st, ""), O, R))
blade(-8, 8.15, droopy(1.95, 2.0, (6.3, .47)), lambda r: .05 * max(0, r - 6.3), lambda r: 1.5 * max(0, r - 5.5))
blade(64, 8.55, droopy(1.25, 2.1), lambda r: 0, lambda r: -.6 * max(0, r - 3))
blade(136, 4.35, droopy(.75, 1.4), lambda r: 0, lambda r: 2.5 * max(0, r - 2.5), True)
blade(208, 8.50, droopy(1.75, 1.9, (5.2, .11)), lambda r: .03 * max(0, r - 5.2) ** 1.5, lambda r: 3.0 * max(0, r - 5.2))
blade(282, 8.55, droopy(.80, 2.0), lambda r: 0, lambda r: 0)
# ================================================================ рулевой винт
TX, TY, TZ = -.16, -16.93, 3.62; AX = np.array([-1.0, 0, 0])
S.part("Tail", "paint", lathe([(0, -.24), (.10, -.22), (.17, -.10), (.19, .02), (.17, .16), (.12, .22), (0, .23)], (0, TY, TZ), AX, 20)); S.part("Rotor", "steel", cyl((TX, TY, TZ), (TX - .30, TY, TZ), .05, 14)); S.part("Rotor", "steel", lathe([(0, -.05), (.12, -.05), (.13, 0), (.12, .05), (.07, .08), (0, .10)], (TX - .22, TY, TZ), AX, 18)); S.part("Rotor", "dark", lathe([(.05, 0), (.15, .005), (.15, .02), (.05, .03)], (TX - .06, TY, TZ), AX, 18))
for k, (az, r1, bend) in enumerate(((52, 1.92, .0), (172, .98, .25), (292, 1.88, .30))):
    a = math.radians(az); rad = np.array([0, math.cos(a), math.sin(a)]); R = np.column_stack([np.cross(AX, rad), AX, rad]); O = np.array([TX - .22, TY, TZ])
    S.part("Rotor", "steel", place("revolve(%s,segs=12)" % L([(0, .05), (.05, .05), (.055, .24), (.04, .27), (.04, .42), (0, .42)]), O, R)); S.part("Rotor", "steel", tube([tuple(O + R @ np.array(p)) for p in ((.09, .0, .26), (.10, -.12, .10))], .010))
    e = blade_solid(.36, r1, lambda r: -bend * max(0, r - .7) ** 1.5, lambda r: 0, lambda r: 10 - 4 * r, 9, .27, .10)
    if k == 1: e += " | cut(%s)" % prism_y(soft([(-.3, 1.3), (.4, 1.3), (.4, .74), (.12, .86), (.06, .78), (0, .92), (-.3, .95)], .01, 1), -1, 1)
    S.part("Blades", "blade", place(e, O, R))
