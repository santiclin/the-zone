# ================================================================ крыло, пилоны, подвеска
def section(s0, z0, chord, t, inc, n=9, camber=.02):
    """Профиль крыла в (y, z): носок в (s0, z0), угол установки inc."""
    us = [(1 - math.cos(math.pi * i / n)) / 2 for i in range(n + 1)]; a = math.radians(inc); up, dn = [], []
    for u in us:
        h = 5 * t * (.2969 * u ** .5 - .126 * u - .3516 * u * u + .2843 * u ** 3 - .1 * u ** 4); m = camber * 4 * u * (1 - u)
        for lst, v in ((up, m + h), (dn, m - h)): x, y = u * chord, v * chord; lst.append((-(s0 + x * math.cos(a) + y * math.sin(a)), z0 - x * math.sin(a) + y * math.cos(a)))
    return up + dn[::-1][1:-1]
WING = table([(.55, 6.50, 1.84, 1.52), (3.06, 6.98, 1.34, 1.02)]); TIP = 3.06
def wing(sd, grow=0): return loft_x([(sd * x, section(WING[0](x), WING[1](x), WING[2](x), .13, 13)) for x in steps(.55, TIP, 8)])
def under(x, u=.5): s0, z0, c = [f(x) for f in WING]; return -(s0 + u * c), z0 - u * c * .225 - .055 * c          # низ крыла
S.part("Wing", "paint", wing(1)); S.part("Wing", "paint", wing(-1) + " | cut(%s) | cut(%s)" % (prism_z(jag(-2.35, -7.72, .30, .34, rng, 15, .55), 0, 3), prism_z(jag(-1.35, -7.0, .10, .15, rng, 11, .5), 0, 3)))
for s in steps(7.15, 7.75, 2): S.part("Wing", "dark", tube([(-1.95, -s, 1.44 - .2 * (s - 7)), (-2.75, -s - .05, 1.26 - .2 * (s - 7))], .022))                                    # лонжерон в пробоине
def pod(at, R, dent=False, g="Wing"):
    """УБ-32: бочка с 32 трубами."""
    at = np.array(at); holes = [(r * math.cos(math.tau * k / n + r * 9), r * math.sin(math.tau * k / n + r * 9)) for r, n in ((.065, 4), (.130, 11), (.196, 17)) for k in range(n)]
    e = S.let("pod%d" % len(S.names), "revolve(%s,segs=28) | cut(cyl(.0268,.9,segs=7),at=%s)" % (L([(0, -1.0), (.07, -.98), (.17, -.80), (.235, -.50), (.240, .55), (.228, .66), (.222, .70), (0, .70)]), L([(x, y, .6) for x, y in holes])))
    S.part(g, "gray", place(e, at, R @ frame((0, 1, 0))))
    for v in (-.35, .30): S.part(g, "dark", place("pipe(.247,.236,.035)", at + R @ np.array([0, v, 0]), R @ frame((0, 1, 0))))
def pylon(sd, x, tilt=0):
    y, z = under(x, .42); S.part("Wing", "paint", loft_z([(z + .09, [(sd * x + p, q) for p, q in foil(-y - .50, -y + .55, .11)]), (z - .22, [(sd * x + p, q) for p, q in foil(-y - .42, -y + .42, .10)])]))
    S.part("Wing", "dark", box((sd * x, y - .0, z - .25), (.09, .74, .08), None, .012))
    for v in (-.26, .26): S.part("Wing", "steel", box((sd * x, y + v, z - .30), (.16, .045, .05), None, .008))
    return y, z - .32
y, z = pylon(1, 1.52); pod((1.52, y + .02, z - .24), rotm("x", -2)); y, z = pylon(1, 2.28); S.part("Wing", "rust", box((2.30, y - .05, z - .02), (.05, .5, .05), rotm("z", 9), .006))
y, z = pylon(-1, 2.28); pod((-2.28, y + .02, z - .245), rotm("x", 5) @ rotm("z", 3)); pylon(-1, 1.52)
for sd in (-1, 1):                                                                           # законцовки с направляющими «Штурма»
    S.part("Wing", "paint", prism_x(soft([(-6.90, 1.42), (-7.95, 1.20), (-8.02, 1.02), (-7.86, .66), (-7.12, .66), (-6.96, 1.0)], .07), sd * (TIP - .02), sd * (TIP + .05)))
    S.part("Wing", "dark", box((sd * (TIP + .015), -7.48, .66), (.34, .70, .06), None, .012))
    for k in (-1, 1):
        for v in (-.24, .24): S.part("Wing", "steel", box((sd * (TIP + .015) + k * .115, -7.48 + v, .60), (.15, .04, .09), None, .008))
        if (sd, k) in ((1, 1), (1, -1), (-1, -1)):
            c = np.array([sd * (TIP + .015) + k * .115, -7.42, .495]); R = rotm("x", 3 if sd > 0 else -6)
            S.part("Wing", "olive", place("revolve(%s,segs=18)" % L([(0, -.88), (.062, -.88), (.070, -.84), (.070, -.70), (.064, -.68), (.064, .70), (.072, .72), (.072, .88), (.060, .885), (.056, .80), (0, .80)]), c, R @ frame((0, 1, 0))))
# ================================================================ стабилизатор
def stab(sd): return loft_x([(sd * x, section(14.35 + .16 * (x - .1), 1.66, .98 - .18 * (x - .1), .11, -3, 8, 0)) for x in steps(.1, 1.63, 5)])
S.part("Tail", "paint", stab(1)); S.part("Tail", "paint", stab(-1) + " | cut(%s)" % prism_z(soft([(-1.05, -14.0), (-1.18, -14.45), (-.98, -14.7), (-1.12, -14.95), (-.90, -15.2), (-1.0, -15.6), (-2.2, -15.6), (-2.2, -14.0)], .02, 1), 1, 2.3))
S.part("Tail", "dark", tube([(-.85, -14.72, 1.64), (-1.25, -14.75, 1.60)], .025))
S.part("Tail", "steel", tube([(0, -15.55, 1.35), (0, -16.35, .78), (0, -16.62, .74)], .032)); S.part("Tail", "steel", cyl((0, -15.0, 1.3), (0, -16.05, 1.0), .022, 10)); S.part("Tail", "steel", lathe([(0, -.03), (.10, -.02), (.11, .01), (0, .03)], (0, -16.62, .72), (0, 0, 1), 14))    # хвостовая опора
# ================================================================ шасси
def wheel(at, R, r=.36, w=.24, g="Wing", flat=0.0):
    at = np.array(at); q = R @ frame((1, 0, 0))
    S.part(g, "rubber", place("revolve(%s,segs=28)" % L([(r * .60, -w * .42), (r * .72, -w * .5), (r * .90, -w * .46), (r * .97, -w * .30), (r, -w * .12), (r * .985, -w * .10), (r * .985, -w * .06), (r, -w * .04), (r, w * .04), (r * .985, w * .06), (r * .985, w * .10), (r, w * .12), (r * .97, w * .30), (r * .90, w * .46), (r * .72, w * .5), (r * .60, w * .42)]), at, q))
    S.part(g, "gray", place("revolve(%s,segs=24)" % L([(0, -w * .30), (r * .40, -w * .30), (r * .52, -w * .44), (r * .63, -w * .44), (r * .63, w * .44), (r * .52, w * .44), (r * .44, w * .12), (r * .24, w * .10), (r * .20, w * .46), (r * .13, w * .52), (0, w * .52)]), at, q))
    for k in range(6): a = math.tau * k / 6; p = at + R @ np.array([w * .12, r * .34 * math.cos(a), r * .31 * math.sin(a)]); S.part(g, "steel", cyl(p - R @ np.array([.02, 0, 0]), p + R @ np.array([.022, 0, 0]), .016, 6))
for sd in (-1, 1): S.part("Wing", "dark", "_boxw%d" % (sd > 0)) if False else None
S.part("Wing", "steel", cyl((.45, -8.75, .95), (1.02, -9.05, .42), .05, 14)); S.part("Wing", "steel", cyl((.50, -9.25, .95), (.98, -9.08, .48), .032, 12)); S.part("Wing", "steel", cyl((.90, -9.0, .52), (1.05, -9.06, .36), .068, 14))
wheel((1.16, -9.08, .38), rotm("y", -24) @ rotm("z", 12)); S.part("Wing", "paint", place(prism_x(rrect(0, 0, .95, .50, .12), -.012, .012), (1.02, -8.95, 1.15), rotm("y", -62)))                 # правая стойка подломилась
S.part("Wing", "steel", cyl((-.45, -8.85, .9), (-.95, -8.98, .55), .05, 14)); S.part("Wing", "rust", cyl((-.95, -8.98, .55), (-1.03, -9.0, .47), .035, 10)); cable((-.5, -8.7, 1.0), (-1.0, -9.05, .35), .05, .013, 7, "Wing")
