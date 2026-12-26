"""Сжимает пальцы вокруг оружия при заданной ладони: грубый хват для ViewModels.luau. Точный правый хват пистолета делает solve_grips.py.
blender -b --factory-startup --python scripts/blender/fit_left.py -- val|chaser   (сетки из arsenal2.py)
Печатает строки hands и кладёт снимки в art/out/fit_*.png. Левая рука считается зеркалом правой."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grips import *
OUT = os.path.join(ROOT, "art", "out"); GUN = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
UNDER = dict(f=(.75, -.35, -.55), n=(.45, .88, 0)); SIDE = dict(f=(.38, .05, -.92), n=(.92, 0, .38)); OVER = dict(f=(.93, -.12, -.3), n=(.12, -1, 0))
RIGHT = dict(p=(.075, -.40, .17), f=(-.38, -.28, -.88), n=(-.92, 0, -.4), keep=[30, 48, 25])
G = dict(
    val=dict(right=RIGHT, grip=dict(p=(-.06, -.245, -1.0), **UNDER), mag=dict(p=(-.085, -.62, -.46), only="mag", **SIDE), bolt=dict(p=(-.02, .235, -.25), **OVER)),
    chaser=dict(right=RIGHT, grip=dict(p=(-.05, -.24, -1.2), **UNDER), mag=dict(p=(-.075, -.115, -.05), only="mag", f=(.6, .1, -.8), n=(.62, .75, .2))),
)[GUN]
A = Arm(); D = json.load(open(os.path.join(OUT, GUN + "_mesh.json")))
MAX = (95, 105, 70)
idx = {b: np.where(A.main == b)[0] for b in A.bones}
for name, g in G.items():
    m = 1 if name == "right" else -1
    V, F, k = [], [], 0
    for key, q in D.items():
        if g.get("only") and not key.endswith(g["only"]): continue
        v = np.array(q["v"]) * (m, 1, 1); f = np.array(q["f"]); V.append(v); F.append(f + k if m > 0 else f[:, ::-1] + k); k += len(v)
    V, F = np.concatenate(V), np.concatenate(F)
    p = np.array(g["p"], float) * (m, 1, 1); fd = np.array(g["f"], float) * (m, 1, 1); n = np.array(g["n"], float) * (m, 1, 1)
    near = (np.abs(V[F].mean(1) - p) < .62).all(1); fld = Field(V, F[near], p - .42, p + .42, .02)
    M = palm_of(p, fd, n); c = np.zeros(17); c[12:15] = 4, 10, 14
    def depth(bones):
        X = A.skin(A.pose(M, c)); return min(float(np.percentile(fld(X[idx[b]]), 4)) for b in bones)
    palm = depth(["Hand"])
    for fi, fn in enumerate(FINGERS):
        if fn == "Index" and "keep" in g: c[:3] = g["keep"]; continue
        lim = MAX if fn != "Thumb" else (30, 45, 50); stop = 0; a = [0, 0, 0]
        c[fi * 3:fi * 3 + 3] = 0
        for step in range(30):
            for j in range(stop, 3): a[j] = min(lim[j], a[j] + lim[j] / 30); c[fi * 3 + j] = a[j]
            for j in (3, 2, 1):
                if j > stop and depth([fn + str(j)]) < .004: stop = j; break
            if stop == 3: break
    X = A.skin(A.pose(M, c)); d = fld(X[np.concatenate([idx[b] for b in A.bones if b[:-1] in FINGERS])])
    v3 = lambda q: "v(%s)" % ", ".join("%g" % round(float(x), 3) for x in q)
    print(f"FIT {name} = {{ p = {v3(g['p'])}, f = {v3(g['f'])}, n = {v3(g['n'])}, c = {{ {', '.join(str(round(x)) for x in c)} }} }},  -- ладонь {palm:.3f}, глубже всего {d.min():.3f}")
    show("gun", V, F, (.25, .3, .38)); show("hand", X, A.f, (.85, .6, .48))
    for tag, e in (("a", (-1, .2, -.4)), ("b", (1, -.3, -.3))): snap(os.path.join(OUT, f"fit_{GUN}_{name}_{tag}.png"), p + unit(e) * 1.7, p, size=(420, 360))
