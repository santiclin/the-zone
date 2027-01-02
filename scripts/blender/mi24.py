"""Разбитый Ми-24: помятости, материалы, запекание, сборка. Геометрию делает scripts/sculta/mi24.py, чертёж обшивки scripts/sculta/mi24_plan.py.
Запуск: blender -b --factory-startup --python scripts/blender/mi24.py -- draft|bake|show [ракурсы]
draft: рендер с процедурными материалами; bake: атласы и art/out/mi24/mi24.glb; show: рендер готовой модели на земле.
Метры, нос в +Y, земля z = 0. При экспорте умножается на SC (студы)."""
import bpy, bmesh, math, os, random, sys
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zonelib import gpu, tris
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")); DIR = os.path.join(ROOT, "art", "out", "mi24"); SC = 3.1
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["draft"]; MODE = ARGS[0]; VIEWS = ARGS[1].split(",") if len(ARGS) > 1 else None; QUICK = "quick" in ARGS
K, S0, LEN, ZT, ZB, XW = 320, .4, 18.4, 4.4, -.4, 3.4


# ================================================================ помятости
def smooth(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def rot(ax, deg): return np.array(Matrix.Rotation(math.radians(deg), 3, ax))
DENTS = [  # центр (x, s, z), радиус, сдвиг
    ((.45, .55, .55), .34, (-.10, .05, .02)), ((-.5, 1.3, .35), .40, (.11, 0, .03)), ((.62, 2.55, .45), .42, (-.09, 0, .02)), ((-.75, 3.9, .55), .38, (.09, 0, 0)), ((.86, 6.9, .45), .5, (-.10, 0, .03)), ((-.87, 6.4, .6), .45, (.09, 0, 0)),
    ((.1, 9.0, 2.2), .45, (0, 0, -.11)), ((-.62, 10.2, 1.5), .36, (.10, 0, -.02)), ((.35, 13.9, 1.55), .30, (-.07, 0, 0)), ((-.84, 5.2, 2.3), .32, (.10, 0, 0)), ((.84, 7.0, 2.35), .26, (-.07, 0, 0)), ((.0, .05, .7), .30, (.04, -.10, .05)), ((-.4, 4.9, 2.62), .3, (0, 0, -.07)), ((.1, 16.6, 3.2), .5, (.07, 0, 0))]
def deform(P, group):
    """Удар брюхом: низ смят, нос задран, балка надломлена за 12-м метром."""
    if group.startswith("Debris"): return P
    p = P.copy(); s = -P[:, 1]
    if group not in ("Rotor", "Blades") or True:
        near = np.ones(len(p)) if group not in ("Rotor", "Blades") else (s > 14).astype(float)
        for c, r, d in DENTS: w = np.exp(-(((P - np.array((c[0], -c[1], c[2]))) / r) ** 2).sum(1)) * near; p += w[:, None] * np.array((d[0], -d[1], d[2])) * 1.45
        if group not in ("Rotor", "Blades"):
            n = .5 + .5 * np.sin(s * 5.1 + 2 * np.sin(P[:, 0] * 4)) * np.cos(s * 2.3 + P[:, 0] * 3); low = np.clip(.42 - P[:, 2], 0, 1) * (1 - smooth(s, 8.2, 9.4)); p[:, 2] += low * (.16 + .30 * n * (1 - smooth(s, 4, 7)))
            ang = np.arctan2(P[:, 2] - 1.5, P[:, 0]); rad = np.column_stack([np.cos(ang), 0 * s, np.sin(ang)]); rip = .034 * np.sin((s - 12.35) * 24 + 1.3 * np.sin(ang * 3)) * np.exp(-((s - 12.35) / .33) ** 2) * (1 - .7 * smooth(P[:, 2], 1.7, 2.0)); p += rad * rip[:, None]
            k = np.clip(1.3 - s, 0, 2); p[:, 2] += .055 * k ** 2; p[:, 0] -= .03 * k ** 2
    t = smooth(s, 12.05, 12.65); pv = np.array((0, -12.3, 1.9))
    if t.any():
        R = rot("Z", 7) @ rot("X", 10) @ rot("Y", -8); q = (p - pv) @ R.T + pv; p = p * (1 - t[:, None]) + q * t[:, None]
    return p
POSE = Matrix.Translation((0, 0, -.13)) @ Matrix.Rotation(math.radians(-1.2), 4, "X") @ Matrix.Rotation(math.radians(4), 4, "Y")
# Какие группы на каком атласе и насколько крупно лежат на нём
ATLAS = {"Hull": ("A", 1), "HullRear": ("A", 1), "Engine": ("A", 1), "Canopy": ("A", 1), "Wing": ("A", .9), "Tail": ("A", .95), "Nose": ("A", 1.05), "DebrisPanelA": ("A", .8), "DebrisPanelB": ("A", .8), "DebrisDoor": ("A", .8), "DebrisCowl": ("A", .8),
         "Rotor": ("B", 1), "Blades": ("B", .62), "Motor": ("B", 1), "Inside": ("B", 1), "Cabin": ("B", .7), "DebrisBlade": ("B", .62), "DebrisWheel": ("B", .9), "DebrisPod": ("B", .9), "Glass": ("G", 1)}


# ================================================================ материалы
MATS = {}
IMGS = {}
def image(n, data):
    if n not in IMGS: IMGS[n] = bpy.data.images.load(os.path.join(DIR, n + ".png")); IMGS[n].colorspace_settings.name = "Non-Color" if data else "sRGB"
    return IMGS[n]
class Node:
    def __init__(self, name):
        self.m = bpy.data.materials.new(name); self.m.use_nodes = True; self.nt = self.m.node_tree; self.nt.nodes.clear(); a = self.n("ShaderNodeAttribute", attribute_name="rest"); self.co = a.outputs["Vector"]
        x = self.n("ShaderNodeSeparateXYZ"); self.l(self.co, x.inputs[0]); self.x, self.z = x.outputs[0], x.outputs[2]; self.s = self.M("MULTIPLY", x.outputs[1], -1.0, False)
        g = self.n("ShaderNodeNewGeometry"); self.geo = g; q = self.n("ShaderNodeSeparateXYZ"); self.l(g.outputs["Normal"], q.inputs[0]); self.nx, self.ny, self.nz = q.outputs
    def n(self, t, **k):
        o = self.nt.nodes.new(t)
        for a, b in k.items(): setattr(o, a, b)
        return o
    def l(self, a, b): self.nt.links.new(a, b)
    def put(self, v, sock):
        if isinstance(v, (int, float)): sock.default_value = v
        elif isinstance(v, tuple): sock.default_value = (*v, 1) if len(v) == 3 and len(sock.default_value) == 4 else v
        else: self.l(v, sock)
    def M(self, op, a, b=None, clamp=True):
        n = self.n("ShaderNodeMath", operation=op, use_clamp=clamp); self.put(a, n.inputs[0])
        if b is not None: self.put(b, n.inputs[1])
        return n.outputs[0]
    def mul(self, *v):
        r = v[0]
        for q in v[1:]: r = self.M("MULTIPLY", r, q)
        return r
    def add(self, *v):
        r = v[0]
        for q in v[1:]: r = self.M("ADD", r, q)
        return r
    def inv(self, v): return self.M("SUBTRACT", 1.0, v)
    def step(self, v, lo, hi): return self.M("DIVIDE", self.M("SUBTRACT", v, lo, False), hi - lo)
    def noise(self, scale, detail=6, stretch=None, rough=.55, warp=0.0, off=0.0):
        n = self.n("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail; n.inputs["Roughness"].default_value = rough; n.inputs["Distortion"].default_value = warp; v = self.co
        if stretch or off: mp = self.n("ShaderNodeMapping"); mp.inputs["Scale"].default_value = stretch or (1, 1, 1); mp.inputs["Location"].default_value = (off, off * .7, off * 1.3); self.l(v, mp.inputs[0]); v = mp.outputs[0]
        self.l(v, n.inputs["Vector"]); return n.outputs[0]
    def mix(self, t, a, b):
        n = self.n("ShaderNodeMix", data_type="RGBA"); self.put(t, n.inputs[0])
        for i, v in ((6, a), (7, b)): self.put(v, n.inputs[i])
        return n.outputs[2]
    def ball(self, c, r, soft=.35):
        """1 внутри эллипсоида c, r в координатах (x, s, z)."""
        d = None
        for v, q, e in zip((self.x, self.s, self.z), c, r): k = self.M("POWER", self.M("ABSOLUTE", self.M("DIVIDE", self.M("SUBTRACT", v, q, False), e, False), None, False), 2, False); d = k if d is None else self.M("ADD", d, k, False)
        return self.step(d, 1 + soft, 1 - soft)
    def ao(self, inside, dist): n = self.n("ShaderNodeAmbientOcclusion", inside=inside, samples=16); n.inputs["Distance"].default_value = dist; return n.outputs["AO"]
    def edge(self, r=.012, gain=6):
        b = self.n("ShaderNodeBevel", samples=10); b.inputs["Radius"].default_value = r; d = self.n("ShaderNodeVectorMath", operation="DOT_PRODUCT"); self.l(b.outputs[0], d.inputs[0]); self.l(self.geo.outputs["Normal"], d.inputs[1]); return self.M("MULTIPLY", self.M("SUBTRACT", 1.0, d.outputs["Value"]), gain)
    def tex(self, name, side=True, data=True, ch=0):
        u = self.M("DIVIDE", self.M("ADD", self.s, S0, False), LEN, False)
        v = self.M("DIVIDE", self.M("SUBTRACT", self.z, ZB, False), ZT - ZB, False) if side else self.M("DIVIDE", self.M("SUBTRACT", XW, self.x, False), 2 * XW, False)
        c = self.n("ShaderNodeCombineXYZ"); self.l(u, c.inputs[0]); self.l(v, c.inputs[1]); t = self.n("ShaderNodeTexImage", interpolation="Cubic" if data else "Linear", extension="EXTEND" if data else "CLIP"); t.image = image(name, data); self.l(c.outputs[0], t.inputs[0]); return t.outputs
    def done(self, color, rough, metal, height=None, dist=.006, strength=.6, alpha=None, bev=.006):
        b = self.n("ShaderNodeBsdfPrincipled"); self.put(color, b.inputs["Base Color"]); self.put(rough, b.inputs["Roughness"]); self.put(metal, b.inputs["Metallic"])
        e = self.n("ShaderNodeBevel", samples=6); e.inputs["Radius"].default_value = bev; nrm = e.outputs[0]
        if height is not None: u = self.n("ShaderNodeBump"); u.inputs["Strength"].default_value = strength; u.inputs["Distance"].default_value = dist; self.l(height, u.inputs["Height"]); self.l(nrm, u.inputs["Normal"]); nrm = u.outputs[0]
        self.l(nrm, b.inputs["Normal"])
        if alpha is not None: self.put(alpha, b.inputs["Alpha"])
        o = self.n("ShaderNodeOutputMaterial"); self.l(b.outputs[0], o.inputs[0]); em = self.n("ShaderNodeEmission"); t = self.n("ShaderNodeTexImage"); self.nt.nodes.active = t
        def sock(v):
            if not isinstance(v, (int, float, tuple)): return v
            r = self.n("ShaderNodeRGB"); r.outputs[0].default_value = (v, v, v, 1) if isinstance(v, (int, float)) else (*v, 1); return r.outputs[0]
        orm = self.n("ShaderNodeCombineColor"); orm.inputs[0].default_value = 1.0; self.put(rough, orm.inputs[1]); self.put(metal, orm.inputs[2]); MATS[self.m.name] = dict(color=sock(color), orm=orm.outputs[0], alpha=sock(alpha if alpha is not None else 1.0), bsdf=b.outputs[0], out=o, emit=em, target=t, nt=self.nt); return self.m


def soot_mask(N, big, mid):
    """Гарь: очаг в двигателях, языки назад и вниз по бортам, выхлоп, кабина."""
    f = N.add(N.ball((0, 6.0, 2.55), (1.25, 2.4, .95), .75), N.ball((0, 4.2, 2.15), (.9, 1.1, .55), .7), N.mul(N.ball((0, 8.6, 1.95), (.9, 2.3, .55), .8), .9), N.mul(N.ball((1.0, 6.9, 1.9), (.7, 1.2, .7), .7), .8), N.mul(N.ball((.8, 5.3, 1.65), (.5, .9, .35), .8), .8), N.mul(N.ball((0, 12.35, 1.6), (.7, .55, .6), .8), .45))
    tongue = N.step(N.noise(2.2, 8, (1.4, 1.0, .35), .6, .6), .38, .66); return N.step(N.M("ADD", N.M("MULTIPLY", f, 1.0), N.M("SUBTRACT", N.M("ADD", N.M("MULTIPLY", tongue, .55), N.M("MULTIPLY", mid, .5), False), .62, False), False), .14, .60)


def paint(name, skin=True):
    """Камуфляж: охра и тёмная зелень, голубой низ. Поверх швы, заклёпки, надписи, сколы, потёки, гарь, земля."""
    N = Node(name); big, mid, fine = N.noise(1.1, 9), N.noise(7, 8), N.noise(46, 6); edge = N.edge(.011, 7); ao = N.ao(False, .10); cav = N.M("MULTIPLY", N.inv(ao), 1.5)
    isside = N.M("GREATER_THAN", N.M("ABSOLUTE", N.nx, None, False), .55); right = N.M("GREATER_THAN", N.x, 0.0)
    hs, ht = N.tex("side_h")[0], N.tex("top_h", False)[0]; h = N.mix(isside, ht, hs); sm = N.M("SUBTRACT", 1.0, N.step(h, .10, .44)); rv = N.step(h, .58, .74)             # швы и головки
    camo = N.noise(.62, 3, (1.25, .8, 1.5), .45, .9, 3.1); gr = N.step(N.M("ADD", camo, N.M("MULTIPLY", mid, .035, False), False), .515, .535)
    belly = N.M("MULTIPLY", N.step(N.M("ADD", N.z, N.M("MULTIPLY", N.noise(1.3, 3), .5, False), False), .62, .55), N.step(N.s, 12.2, 11.6)); under = N.step(N.nz, -.45, -.60)
    ochre, green, blue = (.205, .178, .078), (.050, .070, .032), (.115, .190, .205)
    fade = N.M("ADD", N.M("MULTIPLY", big, .75, False), N.M("MULTIPLY", N.noise(19, 5), .30, False), False)
    c = N.mix(gr, ochre, green); c = N.mix(N.M("MAXIMUM", belly, under), c, blue)
    sc = N.n("ShaderNodeVectorMath", operation="SCALE"); N.l(c, sc.inputs[0]); N.l(N.M("ADD", fade, .48, False), sc.inputs["Scale"]); c = sc.outputs[0]
    c = N.mix(N.mul(N.step(big, .48, .72), N.step(N.nz, -.1, .8), .42), c, (.27, .26, .20))                                                            # выгорело сверху
    up = N.M("GREATER_THAN", N.M("ADD", N.noise(.9, 2, None, .5, 0, 11), 0.0), .60); c = N.mix(N.mul(up, N.step(mid, .36, .44), .30), c, (.085, .095, .060))                     # подкраска
    if skin:
        dl, dr = N.tex("side_l", True, False), N.tex("side_r", True, False); dc = N.mix(right, dl[0], dr[0]); da = N.n("ShaderNodeMix"); N.put(right, da.inputs[0]); N.put(dl[1], da.inputs[2]); N.put(dr[1], da.inputs[3])
        worn = N.step(N.M("ADD", N.M("MULTIPLY", mid, .6), N.M("MULTIPLY", fine, .4), False), .36, .46); c = N.mix(N.mul(da.outputs[0], isside, worn, N.M("LESS_THAN", N.M("ABSOLUTE", N.x, None, False), .95), .88), c, dc)
    c = N.mix(N.mul(sm, .78), c, (.012, .011, .009)); c = N.mix(N.mul(rv, .22), c, (.24, .23, .19))
    streak = N.mul(N.step(N.noise(5.5, 7, (2.4, 2.4, .13), .6), .50, .70), N.step(N.M("ABSOLUTE", N.nz, None, False), .8, .3)); c = N.mix(N.mul(streak, .74), c, (.040, .032, .020))           # потёки
    oil = N.mul(N.step(N.noise(4.2, 6, (1, 2.6, .08), .6, 0, 5), .47, .60), N.ball((0, 6.6, 1.5), (1.6, 2.6, .95), .6), isside); c = N.mix(N.mul(oil, .72), c, (.014, .011, .008))           # масло из-под капотов
    # сколы до грунта и металла
    chip = N.add(N.mul(N.step(edge, .15, .7), N.step(mid, .40, .54)), N.mul(N.step(N.M("ADD", N.M("MULTIPLY", big, .42), N.M("MULTIPLY", N.noise(13, 9, None, .68), .58), False), .565, .60), .95), N.mul(rv, N.step(mid, .50, .58)))
    scr = N.mul(N.step(N.noise(9, 4, (1.2, .09, 3.0), .5, 0, 2), .655, .70), N.step(big, .40, .60)); bare = N.step(N.add(chip, scr), .35, .75); rim = N.M("SUBTRACT", N.step(N.add(chip, scr), .12, .35), bare)
    soot = soot_mask(N, big, mid); ash = N.mul(soot, N.step(N.noise(3.4, 9, (1, .8, 1.3), .66, .5, 7), .47, .64), N.step(N.z, 1.55, 2.2))
    c = N.mix(N.mul(rim, .8), c, (.13, .145, .060)); metalc = N.mix(N.step(fine, .35, .65), (.24, .24, .23), (.40, .39, .37)); c = N.mix(bare, c, metalc)
    corr = N.mul(bare, N.step(N.noise(5, 8, None, .6, 0, 9), .50, .62)); c = N.mix(N.mul(corr, .85), c, N.mix(fine, (.10, .040, .016), (.21, .088, .034)))
    burn = N.mix(N.step(fine, .3, .7), (.010, .0095, .009), (.032, .029, .027)); c = N.mix(N.M("MULTIPLY", soot, .965), c, burn); c = N.mix(N.mul(ash, .62), c, N.mix(fine, (.13, .125, .12), (.27, .262, .25))); rb = N.mul(soot, N.step(N.noise(4.6, 9, None, .66, .3, 4), .56, .66)); c = N.mix(N.mul(rb, .72), c, N.mix(mid, (.085, .032, .013), (.20, .078, .028)))
    dirt = N.add(N.mul(N.step(N.M("ADD", N.z, N.M("MULTIPLY", mid, .8, False), False), 1.02, .42), N.step(N.s, 12, 9), .9), N.mul(cav, .5), N.mul(N.step(N.nz, .55, .95), N.step(big, .44, .66), .42)); splash = N.mul(N.step(N.noise(15, 6, None, .6, 0, 6), .58, .63), N.step(N.z, 1.35, .3)); dirt = N.add(N.mul(dirt, N.step(N.noise(5, 8), .30, .56)), N.mul(splash, .8))
    c = N.mix(N.mul(dirt, .84), c, N.mix(mid, (.040, .029, .017), (.088, .066, .040))); moss = N.mul(N.step(N.nz, .45, .9), N.step(N.noise(6, 8, None, .62, 0, 15), .56, .66), N.inv(N.mul(soot, .7))); c = N.mix(N.mul(moss, .55), c, (.055, .072, .018))
    ro = N.M("ADD", N.M("ADD", .50, N.M("MULTIPLY", soot, .34), False), N.M("SUBTRACT", N.M("ADD", N.M("MULTIPLY", dirt, .30), N.M("MULTIPLY", N.M("SUBTRACT", fine, .5, False), .18, False), False), N.M("ADD", N.M("MULTIPLY", N.mul(bare, N.inv(corr)), .16), N.M("MULTIPLY", oil, .24), False), False)); me = N.mul(bare, N.inv(N.add(soot, dirt, corr)), .9)
    H = N.M("ADD", N.M("ADD", h, N.M("MULTIPLY", bare, -.10, False), False), N.M("ADD", N.M("MULTIPLY", N.noise(2.6, 4), 1.8, False), N.M("ADD", N.M("MULTIPLY", N.add(corr, rb, N.mul(dirt, .6)), N.M("MULTIPLY", fine, .55)), N.M("MULTIPLY", N.noise(9, 3, (1, 1.6, 1)), .30, False), False), False), False)
    return N.done(c, ro, me, H, .0075, .8)


def metal(name, base, rough=.45, metalness=.8, rust=.35, sooty=.0, grime=.5, oil=.3, grain=.15):
    """Голый или крашеный металл и агрегаты: ржавчина в углах, масло, потёртые кромки."""
    N = Node(name); big, mid, fine = N.noise(2.3, 8), N.noise(12, 8), N.noise(70, 5); edge = N.edge(.006, 8); cav = N.M("MULTIPLY", N.inv(N.ao(False, .05)), 1.5)
    sc = N.n("ShaderNodeVectorMath", operation="SCALE"); sc.inputs[0].default_value = base; N.l(N.M("ADD", N.M("MULTIPLY", big, .7, False), .62, False), sc.inputs["Scale"]); c = sc.outputs[0]
    r = N.mul(N.add(N.step(N.M("ADD", N.M("MULTIPLY", big, .5), N.M("MULTIPLY", mid, .5), False), .64 - .22 * rust, .74 - .2 * rust), N.mul(cav, N.step(mid, .40, .6))), min(1, rust * 2)); w = N.mul(N.step(edge, .2, .8), N.step(mid, .38, .55))
    c = N.mix(N.mul(w, .7), c, (.36, .35, .33)); c = N.mix(r, c, N.mix(N.step(fine, .3, .7), (.060, .024, .011), (.22, .088, .032)))
    so = N.add(soot_mask(N, big, mid), sooty) if sooty < 1 else 1.0; c = N.mix(N.mul(so, .85) if sooty < 1 else .8, c, N.mix(mid, (.010, .009, .008), (.050, .046, .042)))
    o = N.mul(N.step(N.noise(6, 6, None, .6, 0, 4), .48, .6), oil); c = N.mix(N.mul(o, .8), c, (.012, .009, .006)); d = N.mul(N.add(cav, N.mul(N.step(N.nz, .2, .9), N.step(big, .4, .65))), grime); c = N.mix(N.mul(d, .8), c, (.060, .046, .030))
    ro = N.M("ADD", N.M("ADD", rough, N.M("MULTIPLY", r, .35), False), N.M("SUBTRACT", N.M("MULTIPLY", d, .25), N.M("MULTIPLY", o, .2), False)); me = N.mul(metalness, N.inv(N.add(r, d, N.mul(o, .5))))
    return N.done(c, ro, me, N.M("ADD", N.M("MULTIPLY", r, N.M("ADD", fine, .5, False), False), N.M("MULTIPLY", N.M("ADD", mid, fine, False), grain * 2, False), False), .004, .6, None, .002)


def blade():
    """Лопасть: серый сотовый отсек, стальной носок, жёлтый конец, трещины и расслоение."""
    N = Node("blade"); big, mid, fine = N.noise(1.6, 8), N.noise(9, 8), N.noise(55, 6); edge = N.edge(.008, 7)
    rr = N.n("ShaderNodeAttribute", attribute_name="span").outputs["Fac"]; ch = N.n("ShaderNodeAttribute", attribute_name="chord").outputs["Fac"]
    c = N.mix(N.step(big, .3, .7), (.150, .148, .150), (.255, .250, .248)); c = N.mix(N.mul(N.step(N.M("FRACT", N.M("DIVIDE", rr, .405, False), None, False), .965, .985), N.step(ch, .10, .13), .8), c, (.035, .034, .033))        # стыки отсеков
    c = N.mix(N.mul(N.step(ch, .135, .12), .85), c, (.060, .060, .062)); tip = N.step(rr, 8.0, 8.02); c = N.mix(N.mul(tip, N.step(mid, .33, .42)), c, (.46, .30, .035))
    st = N.step(N.noise(8, 7, (1, 1, 1), .66, 1.2, 3), .56, .64); c = N.mix(N.mul(st, .65), c, (.062, .054, .046)); pe = N.mul(N.step(N.M("ADD", N.M("MULTIPLY", big, .5), N.M("MULTIPLY", N.noise(15, 9, None, .7), .5), False), .555, .585)); c = N.mix(N.mul(pe, .85), c, N.mix(fine, (.085, .078, .066), (.20, .185, .155)))
    w = N.add(N.mul(N.step(edge, .15, .6), N.step(mid, .38, .5)), N.mul(N.step(N.noise(7, 5, (4, 4, .5), .6, 0, 1), .66, .70), .8)); c = N.mix(w, c, (.40, .39, .38)); ru = N.mul(N.step(N.noise(4, 9, None, .66, .4, 8), .57, .66), .7); c = N.mix(ru, c, N.mix(fine, (.095, .040, .018), (.19, .085, .036)))
    mo = N.mul(N.step(N.nz, .5, .95), N.step(N.noise(5, 9, None, .66, 0, 20), .55, .66), .6); c = N.mix(mo, c, (.060, .070, .026)); return N.done(c, N.M("ADD", .48, N.M("MULTIPLY", N.add(st, pe, ru, mo), .32), False), N.mul(w, .7), N.M("ADD", N.M("MULTIPLY", pe, -.5, False), N.M("MULTIPLY", N.M("ADD", mid, fine, False), .3, False), False), .005, .6)


def plain(name, base, rough, dark=.45, dirt=.5, blood=0.0, scale=1.0):
    N = Node(name); big, mid, fine = N.noise(3 * scale, 7), N.noise(16 * scale, 7), N.noise(90, 4); cav = N.M("MULTIPLY", N.inv(N.ao(False, .07)), 1.3); edge = N.edge(.007, 7)
    c = N.mix(N.step(big, .3, .72), base, tuple(b * (1 - dark) for b in base)); c = N.mix(N.mul(N.step(edge, .15, .7), N.step(mid, .42, .55), .7), c, tuple(min(1, b * 1.5 + .05) for b in base)); d = N.mul(N.add(cav, N.mul(N.step(N.nz, .2, .9), N.step(mid, .36, .6))), dirt); c = N.mix(N.mul(d, .85), c, (.050, .039, .026))
    so = N.mul(N.ball((0, 5.6, 1.9), (1.1, 2.6, .8), .7), N.step(mid, .3, .6)); c = N.mix(N.mul(so, .85), c, (.014, .013, .012)); ru = N.mul(N.step(N.noise(6, 8, None, .6, 0, 3), .58, .66), .45 if name in ("primer", "floor") else 0.0); c = N.mix(ru, c, (.13, .055, .022))
    if blood: b = N.mul(N.step(N.noise(5, 8, None, .6, .8, 31), .54, .58), blood); c = N.mix(b, c, N.mix(mid, (.030, .003, .002), (.085, .008, .005)))
    return N.done(c, N.M("ADD", rough, N.M("MULTIPLY", d, .2), False), 0.0, N.M("ADD", N.M("MULTIPLY", mid, .5, False), fine, False), .003, .5, None, .004)


def gauge():
    N = Node("gauge"); v = N.n("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE"); v.inputs["Scale"].default_value = 60; N.l(N.co, v.inputs["Vector"]); t = N.mul(N.step(v.outputs[0], .035, .015), .8); t = N.mix(t, (.010, .010, .010), (.42, .44, .40)); return N.done(t, .25, 0.0, N.noise(30), .001, .2)


def glass():
    """Мутное битое стекло: грязь по краям, трещины от пробоин, кровь изнутри."""
    N = Node("glass"); big, mid, fine = N.noise(2.6, 8), N.noise(11, 8), N.noise(60, 5); w = N.noise(5, 3); off = N.n("ShaderNodeVectorMath", operation="ADD"); N.l(N.co, off.inputs[0]); v = N.n("ShaderNodeVectorMath", operation="SCALE"); v.inputs[0].default_value = (1, 1, 1); N.l(N.M("MULTIPLY", w, .14, False), v.inputs["Scale"]); N.l(v.outputs[0], off.inputs[1])
    def web(u, v, cu, cv, R, n, gate):
        """Паутина от пули: лучи разной длины и обрывки колец."""
        j = N.M("SUBTRACT", N.noise(9, 3), .5, False); a, b = N.M("SUBTRACT", u, cu, False), N.M("SUBTRACT", v, cv, False); r = N.M("SQRT", N.M("ADD", N.M("MULTIPLY", a, a, False), N.M("MULTIPLY", b, b, False), False), None, False)
        an = N.M("ADD", N.M("MULTIPLY", N.M("ARCTAN2", b, a, False), n / math.tau, False), N.M("ADD", N.M("MULTIPLY", j, .55, False), 50.0, False), False); f = N.M("ABSOLUTE", N.M("SUBTRACT", N.M("FRACT", an, None, False), .5, False), None, False); wn = N.n("ShaderNodeTexWhiteNoise", noise_dimensions="1D"); N.l(N.M("FLOOR", an, None, False), wn.inputs["W"]); ray = wn.outputs["Value"]
        line = N.step(N.M("MULTIPLY", N.M("MULTIPLY", f, math.tau / n, False), r, False), .0026, .0009); reach = N.step(r, R * 1.05, R * .9); reach = N.mul(N.step(N.M("SUBTRACT", N.M("MULTIPLY", N.M("ADD", ray, .35, False), R, False), r, False), -.01, .02), 1.0)
        rf = N.M("ABSOLUTE", N.M("SUBTRACT", N.M("FRACT", N.M("ADD", N.M("DIVIDE", r, .052, False), N.M("ADD", N.M("MULTIPLY", ray, .8, False), N.M("MULTIPLY", j, 1.2, False), False), False), None, False), .5, False), None, False); ring = N.mul(N.step(rf, .030, .012), N.step(r, R * .55, R * .3), N.step(ray, .35, .4)); halo = N.mul(N.step(r, R * .42, .03), .35)
        return N.mul(N.add(N.mul(line, reach), ring, halo), gate)
    rt, lf = N.M("GREATER_THAN", N.x, .24), N.M("LESS_THAN", N.x, -.24); mid_ = N.M("LESS_THAN", N.M("ABSOLUTE", N.x, None, False), .33); f1, f2 = N.mul(mid_, N.M("LESS_THAN", N.s, 1.15)), N.mul(mid_, N.M("GREATER_THAN", N.s, 2.3), N.M("LESS_THAN", N.s, 3.0))
    k = N.add(web(N.s, N.z, 1.62, 1.44, .42, 19, N.mul(rt, N.M("LESS_THAN", N.s, 2.05))), web(N.s, N.z, 2.28, 1.45, .26, 13, N.mul(lf, N.M("LESS_THAN", N.s, 2.5))), web(N.x, N.z, .07, 1.45, .30, 17, f1), web(N.s, N.z, 3.40, 1.98, .46, 21, N.mul(lf, N.M("GREATER_THAN", N.s, 3.0))), web(N.s, N.z, 3.95, 1.95, .34, 15, N.mul(rt, N.M("GREATER_THAN", N.s, 3.0))), web(N.x, N.z, -.10, 1.97, .36, 19, f2), web(N.s, N.z, 1.35, 1.42, .22, 11, N.mul(lf, N.M("LESS_THAN", N.s, 2.05))))
    c = N.mix(N.step(big, .3, .7), (.050, .066, .066), (.100, .112, .104)); c = N.mix(k, c, (.40, .44, .43)); d = N.add(N.mul(N.step(N.M("ADD", N.M("MULTIPLY", big, .6), N.M("MULTIPLY", mid, .4), False), .44, .66), .75), N.mul(N.step(N.noise(7, 6, (2.2, 2.2, .18), .6), .5, .68), .5)); c = N.mix(N.mul(d, .85), c, N.mix(mid, (.085, .070, .048), (.17, .145, .105)))
    spl = N.step(N.M("ADD", N.M("MULTIPLY", N.noise(4.5, 9, None, .68, 1.0, 40), .75), N.M("MULTIPLY", N.noise(5, 6, (2, 2, .2)), .25), False), .50, .535); b = N.mul(spl, N.add(N.ball((.35, 3.25, 2.0), (.55, .75, .42), .6), N.ball((.30, 2.1, 1.45), (.5, .5, .32), .6), N.ball((-.35, 1.5, 1.5), (.4, .45, .25), .6), N.ball((-.2, 2.7, 1.95), (.3, .4, .25), .6)))
    c = N.mix(N.mul(b, .96), c, N.mix(mid, (.045, .003, .002), (.155, .012, .007))); so = N.mul(soot_mask(N, big, mid), .8); c = N.mix(so, c, (.022, .020, .018)); a = N.add(.34, N.mul(d, .55), N.mul(k, .6), N.mul(b, .62), N.mul(so, .5)); return N.done(c, N.M("ADD", .10, N.add(N.mul(d, .6), N.mul(b, .25), N.mul(so, .5)), False), 0.0, N.M("ADD", N.M("MULTIPLY", k, .8, False), N.M("MULTIPLY", d, .3, False), False), .002, .5, a, .002)


def materials():
    paint("paint"); blade(); glass(); gauge(); metal("dark", (.040, .041, .043), .5, .45, .30); metal("steel", (.22, .215, .205), .46, .9, .42, 0, .5, .45); metal("rust", (.12, .065, .035), .75, .3, .95); metal("burnt", (.085, .070, .058), .55, .7, .55, .25, .3, .3)
    metal("torn", (.20, .195, .185), .45, .85, .45, .12, .4, .2); metal("frame", (.062, .070, .045), .55, .1, .35, 0, .5, .1); metal("gray", (.150, .158, .148), .5, .25, .28); metal("olive", (.060, .072, .038), .5, .1, .25); metal("yellow", (.42, .33, .045), .5, .1, .2, 0, .4, .1); metal("crate", (.052, .060, .032), .7, .0, .12)
    plain("primer", (.060, .135, .128), .6, .4, .55, .25); plain("floor", (.085, .088, .085), .6, .5, .9, .8); plain("cloth", (.125, .108, .062), .92, .5, .5, .9, 2); plain("rubber", (.020, .020, .020), .8, .3, .7); plain("lamp", (.35, .05, .02), .25, .3, .4); plain("lens", (.045, .055, .065), .15, .3, .35)


# ================================================================ сборка
LOST = []
def clean(me, angles=(.5, .1, None)):
    """Сливает осколки плоских граней после вырезов. Если площадь или замкнутость изменились, деталь остаётся как была."""
    if "custom_normal" in me.attributes: me.attributes.remove(me.attributes["custom_normal"])
    def stat(bm): return sum(f.calc_area() for f in bm.faces), sum(1 for e in bm.edges if len(e.link_faces) != 2), abs(bm.calc_volume())
    for ang in angles:
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); a0, o0, v0 = stat(bm)
        if ang: bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(ang), verts=bm.verts, edges=bm.edges, delimit=set())
        bmesh.ops.triangulate(bm, faces=bm.faces); a1, o1, v1 = stat(bm)
        if not ang or (abs(a1 - a0) < .004 * a0 and o1 <= o0 and abs(v1 - v0) < .01 * v0 + 1e-7): break
        bm.free()
    if ang != angles[0]: LOST.append((me.name, ang))
    bm.to_mesh(me); bm.free()


def after(me):
    """Обшивка упрощается уже помятой: иначе длинные треугольники складываются в ложные складки."""
    bm = bmesh.new(); bm.from_mesh(me); a0 = sum(f.calc_area() for f in bm.faces); bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(.6), verts=bm.verts, edges=bm.edges, delimit={"MATERIAL"}); bmesh.ops.triangulate(bm, faces=bm.faces); a1 = sum(f.calc_area() for f in bm.faces)
    if abs(a1 - a0) < .003 * a0: bm.to_mesh(me)
    else: LOST.append((me.name, "после деформации", a0, a1))
    bm.free()


def load():
    """Детали Sculta -> по одному мешу на группу. Исходное место каждой точки остаётся в атрибуте rest: по нему лежит краска."""
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(DIR, "mi24_raw.glb")); materials(); groups = {}
    for o in bpy.data.objects:                                                              # Sculta хранит одинаковые детали одним мешем
        if o.type == "MESH" and o.data.users > 1: o.data = o.data.copy()
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        g, m, _ = o.name.split("__"); me = o.data; me.transform(o.matrix_world); o.matrix_world = Matrix(); o.parent = None; me.materials.clear(); me.materials.append(bpy.data.materials[m]); me.polygons.foreach_set("material_index", [0] * len(me.polygons))
        clean(me, (None,) if g in ("Hull", "Canopy", "Tail") and m == "paint" else (.5, .1, None)); groups.setdefault(g, []).append(o)
    out = {}
    for g, objs in groups.items():
        for o in objs:                                                                       # развёртка лопасти: размах и хорда
            if o.name.split("__")[1] != "blade": continue
            P = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", P); P = P.reshape(-1, 3); C = P.mean(0); w, V = np.linalg.eigh(np.cov((P - C).T)); ax = V[:, 2]
            if g == "DebrisBlade": ax = np.array((.5, .866, 0)); span = (P - np.array((-4.3, 1.2, .1))) @ ax + 4.95
            elif -P[:, 1].mean() > 15: span = np.zeros(len(P)) + 1.0
            else: q = C - np.array((0, -6.3, 3.34)); q[2] = 0; ax = q / np.linalg.norm(q); span = (P - np.array((0, -6.3, 3.34))) @ ax
            ch = (P - (np.array((0, -6.3, 3.34)) if g == "Blades" else np.array((-4.3, 1.2, .1)))) @ np.cross((0, 0, 1), ax) + .14
            for n, v in (("span", span), ("chord", ch)): a = o.data.attributes.new(n, "FLOAT", "POINT"); a.data.foreach_set("value", v.astype(np.float32))
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs: o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1: bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active; o.name = o.data.name = g; me = o.data; n = len(me.vertices); P = np.empty(n * 3, np.float32); me.vertices.foreach_get("co", P); P = P.reshape(-1, 3).astype(float)
        a = me.attributes.new("rest", "FLOAT_VECTOR", "POINT"); a.data.foreach_set("vector", P.astype(np.float32).ravel()); Q = deform(P, g)
        if not g.startswith("Debris"): M = np.array(POSE); Q = Q @ M[:3, :3].T + M[:3, 3]
        me.vertices.foreach_set("co", Q.astype(np.float32).ravel()); me.update(); g in ("Hull", "Canopy", "Tail") and after(me); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.shade_smooth_by_angle(angle=math.radians(32)); out[g] = o
    # внутренняя сторона обшивки: грунт вместо камуфляжа
    for g in ("Hull", "DebrisDoor"):
        me = out[g].data; names = [m.name for m in me.materials]
        if "primer" not in names: me.materials.append(bpy.data.materials["primer"]); names.append("primer")
        k, pi = names.index("primer"), names.index("paint"); r = me.attributes["rest"].data
        for p in me.polygons:
            if p.material_index != pi: continue
            a, b, c = [Vector(r[i].vector) for i in p.vertices]; nn = (b - a).cross(c - a)
            if nn.length < 1e-9: continue
            nn.normalize(); m = (a + b + c) / 3; s = -m.y; mid = Vector((0, m.y, float(np.interp(s, (0, 2.4, 7.4, 8.4, 9.4, 10.4, 11.6, 13.2, 14.8, 16), (.68, .70, .93, 1.0, 1.11, 1.27, 1.4, 1.5, 1.58, 1.65)))))
            if .55 < s < 15.3 and abs(m.x) < .9 and m.z < 1.95 and nn.dot(m - mid) < -.25 * (m - mid).length: p.material_index = k
    o = out["Hull"]; me = o.data; r = me.attributes["rest"].data; bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o                 # хвостовая часть отдельно: предел Roblox 20 000 треугольников на сетку
    bpy.context.tool_settings.mesh_select_mode = (False, False, True); me.vertices.foreach_set("select", [False] * len(me.vertices)); me.edges.foreach_set("select", [False] * len(me.edges))
    for p in me.polygons: p.select = -sum(r[i].vector.y for i in p.vertices) / 3 > 10.3
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT"); q = next(x for x in bpy.context.selected_objects if x is not o); q.name = q.data.name = "HullRear"; out["HullRear"] = q
    return out


def scene(size=(1700, 1000), samples=96):
    sc = bpy.context.scene; w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; nt = w.node_tree; bg = next(n for n in nt.nodes if n.type == "BACKGROUND"); g = nt.nodes.new("ShaderNodeTexGradient"); co = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Rotation"].default_value = (0, math.radians(90), 0); rp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(co.outputs["Generated"], mp.inputs[0]); nt.links.new(mp.outputs[0], g.inputs[0]); nt.links.new(g.outputs[0], rp.inputs[0]); e = rp.color_ramp.elements; e[0].position, e[0].color = 0, (.30, .32, .33, 1); e[1].position, e[1].color = .9, (.62, .68, .74, 1); nt.links.new(rp.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = .85
    s = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); s.data.energy = 3.4; s.data.angle = .05; s.data.color = (1, .90, .76); s.rotation_euler = (math.radians(50), 0, math.radians(62)); sc.collection.objects.link(s)
    sc.render.engine = "CYCLES"; gpu(); sc.cycles.samples = samples; sc.cycles.use_denoising = True; sc.render.resolution_x, sc.render.resolution_y = size; sc.render.image_settings.file_format = "JPEG"; sc.render.image_settings.quality = 93; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; sc.view_settings.exposure = .7
    N = Node("ground"); tc = N.n("ShaderNodeTexCoord"); N.co = tc.outputs["Object"]; big, mid, fine = N.noise(.35, 8), N.noise(3, 9), N.noise(30, 8); c = N.mix(N.step(big, .40, .60), (.060, .058, .024), (.080, .055, .030)); c = N.mix(N.step(mid, .45, .62), c, (.050, .062, .020)); c = N.mix(N.step(fine, .5, .72), c, (.12, .10, .052)); q = N.n("ShaderNodeSeparateXYZ"); N.l(N.co, q.inputs[0]); N.x, N.z = q.outputs[0], q.outputs[2]; N.s = N.M("MULTIPLY", q.outputs[1], -1.0, False)
    c = N.mix(N.mul(N.add(N.ball((.2, 4.5, 0), (2.6, 7.5, 3), .8)), N.step(mid, .32, .55), .85), c, (.022, .017, .012)); gm = N.done(c, .95, 0.0, N.M("ADD", mid, fine, False), .05, .8)
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=260, y_segments=260, size=42); import mathutils
    for v in bm.verts:
        x, y = v.co.x, v.co.y; d = math.hypot(x, (y + 7) * .6); v.co.z = -.05 + .09 * mathutils.noise.noise((x * .7, y * .7, 0)) + .04 * mathutils.noise.noise((x * 2.3, y * 2.3, 4)) + max(0, d - 17) ** 1.3 * .05 * (1 + mathutils.noise.noise((x * .08, y * .08, 9)))
        s = -y; side = abs(x) - (.25 + .75 * min(1, max(0, s + .3) / 3)); v.co.z += .16 * math.exp(-((side - .15) / .28) ** 2) * (1 if 0 < s < 8.5 else math.exp(-(min(abs(s), abs(s - 8.5)) / .5) ** 2)) * (.7 + .6 * mathutils.noise.noise((x * 2, y * 2, 2)))
        if s < .4 and abs(x) < 1.1: v.co.z += .22 * math.exp(-((s + .35) / .35) ** 2) * math.exp(-(x / .8) ** 2)
    me = bpy.data.meshes.new("ground"); bm.to_mesh(me); bm.free(); me.materials.append(gm); o = bpy.data.objects.new("ground", me); sc.collection.objects.link(o); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); QUICK or grass(sc, o); return sc


def grass(sc, ground):
    """Сухая трава только для снимков, в модель не входит."""
    rnd = random.Random(3); tufts = []
    for v in range(5):
        bm = bmesh.new()
        for _ in range(26):
            a = rnd.random() * math.tau; r = rnd.random() * .13; h = rnd.uniform(.07, .26); l = rnd.uniform(.02, .14); b = rnd.random() * math.tau; w = .0035; o = Vector((math.cos(a) * r, math.sin(a) * r, -.02)); d = Vector((math.cos(b), math.sin(b), 0)); n = Vector((-d.y, d.x, 0)) * w; P = [o, o + d * l * .3 + Vector((0, 0, h * .6)), o + d * l + Vector((0, 0, h))]
            q = [bm.verts.new(c) for c in (P[0] - n, P[0] + n, P[1] + n * .8, P[1] - n * .8, P[2])]; bm.faces.new(q[:4]); bm.faces.new((q[3], q[2], q[4]))
        N = Node("grass%d" % v); me = bpy.data.meshes.new("tuft"); bm.to_mesh(me); bm.free(); me.materials.append(N.done(((.16, .125, .055), (.10, .105, .035), (.20, .165, .085), (.075, .088, .028), (.13, .095, .045))[v], .9, 0.0)); tufts.append(me)
    import mathutils; dg = bpy.context.evaluated_depsgraph_get(); dg.update(); inv = ground.evaluated_get(dg)
    for i in range(30000):
        x, y = rnd.gauss(0, 9), -6 + rnd.gauss(0, 10)
        if mathutils.noise.noise((x * .5, y * .5, 3)) < rnd.uniform(-.45, .25) or (abs(x) < 1.0 and -9 < y < .2): continue
        ok, c, *_ = inv.ray_cast(Vector((x, y, 9)), Vector((0, 0, -1)))
        if ok: o = bpy.data.objects.new("g", tufts[rnd.randrange(5)]); o.location = c; o.rotation_euler = (0, 0, rnd.random() * 6.28); k = rnd.uniform(.6, 1.5); o.scale = (k, k, k); sc.collection.objects.link(o)


CAMS = {  # камера, цель, фокус
    "hero": ((9.5, 6.2, 3.6), (1.0, -5.6, 1.3), 30), "left": ((-11, 1.5, 3.2), (-.6, -6.6, 1.4), 28), "rear": ((7.5, -23, 4.6), (.2, -10, 1.4), 30), "top": ((9, 2, 15), (0, -7.5, 0), 28), "nose": ((3.4, 3.1, 1.9), (0, -2.0, 1.2), 32), "cabin": ((4.1, -3.2, 1.75), (.3, -5.6, 1.0), 30),
    "cockpit": ((2.0, .2, 2.7), (0, -2.9, 1.65), 34), "engine": ((4.0, -3.9, 3.3), (.5, -6.0, 2.4), 36), "tail": ((-4.2, -11.0, 3.4), (-.1, -15.3, 1.9), 30), "breach": ((3.6, -10.6, 2.3), (.2, -12.4, 1.5), 34), "side": ((27, -7.6, 2.2), (0, -7.6, 1.7), 50), "wing": ((6.3, -11.2, 1.9), (1.8, -7.8, .9), 32), "pit": ((-1.15, -2.9, 2.35), (.1, -3.6, 1.35), 22), "inside": ((1.5, -4.75, 1.25), (-.35, -7.2, .65), 20), "ref": ((3.2, 9.5, 2.9), (.2, -6.2, 1.2), 34)}
def shoot(tag, names):
    sc = bpy.context.scene
    for n in names:
        at, to, f = CAMS[n]; cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); cam.location = at; cam.data.lens = f; cam.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); sc.camera = cam; sc.render.filepath = os.path.join(DIR, "%s_%s.jpg" % (tag, n)); bpy.ops.render.render(write_still=True); print("СНИМОК", n)


def bake(G, only="ABG"):
    """Три атласа: A обшивка 4096, B агрегаты и салон 4096, G стёкла 1024."""
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; gpu(); sc.render.bake.margin = 8; sc.render.bake.use_clear = True; final = {}
    for a, size in (("A", 4096), ("B", 4096), ("G", 1024)):
        if a not in only: continue
        if QUICK: size //= 4
        objs = [o for g, o in G.items() if ATLAS[g][0] == a]; bpy.ops.object.select_all(action="DESELECT")
        for o in objs: o.select_set(True); [o.data.uv_layers.remove(o.data.uv_layers[0]) for _ in range(len(o.data.uv_layers))]; o.data.uv_layers.new(name="UVMap")
        bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.0008, scale_to_bounds=False); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode="OBJECT")
        for o in objs:
            me = o.data; k = ATLAS[o.name][1]; n = len(me.loops); uv = np.empty(n * 2, np.float32); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2); f = np.full(n, k); names = [m.name for m in me.materials]
            if o.name.startswith("Hull"):
                for p in me.polygons:
                    if names[p.material_index] == "primer": f[p.loop_indices] = .5
            # острова одного размера масштабируются целиком: множитель берётся по среднему острова, здесь он одинаков внутри материала
            me.uv_layers[0].data.foreach_set("uv", (uv * f[:, None]).astype(np.float32).ravel())
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(margin=.0009, rotate=True, margin_method="ADD"); bpy.ops.object.mode_set(mode="OBJECT"); I = {}
        for kind in ("color", "orm", "normal") + (("alpha",) if a == "G" else ()):                                          # шероховатость и металл одним проходом
            im = bpy.data.images.new("mi24_%s_%s" % (a, kind), size, size, alpha=False); im.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"; I[kind] = im
            for s in MATS.values():
                if "nt" not in s: continue
                nt = s["nt"]; s["target"].image = im; nt.nodes.active = s["target"]
                if kind == "normal": nt.links.new(s["bsdf"], s["out"].inputs[0])
                else: nt.links.new(s[kind], s["emit"].inputs[0]); nt.links.new(s["emit"].outputs[0], s["out"].inputs[0])
            sc.cycles.samples = 14; bpy.ops.object.bake(type="NORMAL" if kind == "normal" else "EMIT"); im.filepath_raw = os.path.join(DIR, im.name + ".png"); im.file_format = "PNG"; im.save(); print("ЗАПЕЧЕНО", a, kind, flush=True)
        if a == "G":
            n = size * size * 4; c, al = np.empty(n, np.float32), np.empty(n, np.float32); I["color"].pixels.foreach_get(c); I["alpha"].pixels.foreach_get(al); c[3::4] = al[0::4]; im = bpy.data.images.new("mi24_G_rgba", size, size, alpha=True); im.alpha_mode = "CHANNEL_PACKED"; im.pixels.foreach_set(c); im.filepath_raw = os.path.join(DIR, "mi24_G_rgba.png"); im.file_format = "PNG"; im.save(); I["color"] = im
        final[a] = finish(a, I)
    for g, o in G.items():
        if ATLAS[g][0] not in only: continue
        me = o.data; me.materials.clear(); me.materials.append(final[ATLAS[g][0]]); me.polygons.foreach_set("material_index", [0] * len(me.polygons))
        for n in ("rest", "span", "chord"):
            if n in me.attributes: me.attributes.remove(me.attributes[n])
    return final


def finish(a, I):
    m = bpy.data.materials.new("mi24_" + a); m.use_nodes = True; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    def t(k): n = nt.nodes.new("ShaderNodeTexImage"); n.image = I[k]; return n
    c = t("color"); nt.links.new(c.outputs[0], b.inputs["Base Color"]); sp = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(t("orm").outputs[0], sp.inputs[0]); nt.links.new(sp.outputs[1], b.inputs["Roughness"]); nt.links.new(sp.outputs[2], b.inputs["Metallic"]); nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t("normal").outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
    if a == "G": nt.links.new(c.outputs[1], b.inputs["Alpha"])
    return m


if __name__ == "__main__":
    if MODE in ("draft", "bake"):
        G = load(); print("низ: без полного упрощения", LOST); print("ТРЕУГОЛЬНИКИ", {g: tris(o) for g, o in G.items()}, sum(tris(o) for o in G.values()))
        for g, o in G.items(): lo = min((o.matrix_world @ v.co).z for v in o.data.vertices); print("низ %s %.2f" % (g, lo), end="; ")
        print()
    if MODE == "draft": scene((1200, 706) if QUICK else (1700, 1000), 24 if QUICK else 96); shoot("draft", VIEWS or ["hero", "left"])
    if MODE == "bake":                                                                        # bake A|B|G: атласы не зависят друг от друга, их можно печь разом
        only = ARGS[1]; bake(G, only)
        for o in [o for o in bpy.data.objects if o.name not in ATLAS or ATLAS[o.name][0] not in only]: bpy.data.objects.remove(o)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(DIR, "part_%s.blend" % only))
    if MODE == "join":
        bpy.ops.wm.read_factory_settings(use_empty=True)
        for a in "ABG":
            with bpy.data.libraries.load(os.path.join(DIR, "part_%s.blend" % a)) as (src, dst): dst.objects = [n for n in src.objects if n in ATLAS]
            for o in dst.objects: bpy.context.scene.collection.objects.link(o)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(DIR, "mi24.blend")); bpy.ops.object.select_all(action="DESELECT")
        for o in bpy.data.objects: o.data.transform(Matrix.Scale(SC, 4)); o.select_set(True)
        p = os.path.join(DIR, "mi24.glb"); bpy.ops.export_scene.gltf(filepath=p, export_format="GLB", use_selection=True, export_apply=True, export_image_format="JPEG", export_image_quality=80, export_yup=True, export_animations=False)
        print("GLB", round(os.path.getsize(p) / 1e6, 1), "МБ", "треугольников", sum(tris(o) for o in bpy.data.objects), "самая большая", max((tris(o), o.name) for o in bpy.data.objects))
    if MODE == "show": bpy.ops.wm.open_mainfile(filepath=os.path.join(DIR, "mi24.blend")); scene((1200, 706) if QUICK else (1920, 1130), 24 if QUICK else 96); shoot("show", VIEWS or list(CAMS))
