"""Сжимает пальцы вокруг оружия при заданной ладони: грубый хват для ViewModels.luau. Точный правый хват пистолета делает solve_grips.py.
blender -b --factory-startup --python scripts/blender/fit_left.py -- val|chaser|vintar|... [grip mag bolt cover]   (сетки из arsenal2.py)
Печатает строки hands и кладёт снимки в art/out/fit_*.png. Левая рука считается зеркалом правой."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grips import *
OUT = os.path.join(ROOT, "art", "out"); GUN, *WANT = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
UNDER = dict(f=(.75, -.35, -.55), n=(.45, .88, 0)); CUP = dict(f=(.48, -.42, -.75), n=(.79, .55, .17)); SIDE = dict(f=(.38, .05, -.92), n=(.92, 0, .38)); OVER = dict(f=(.93, -.12, -.3), n=(.12, -1, 0))
RIGHT = dict(p=(.075, -.40, .17), f=(-.38, -.28, -.88), n=(-.92, 0, -.4), keep=[30, 48, 25])
G = dict(
    val=dict(right=RIGHT, grip=dict(p=(-.06, -.245, -1.0), **UNDER), mag=dict(p=(-.085, -.62, -.46), only="mag", **SIDE), bolt=dict(p=(-.02, .235, -.25), **OVER)),
    chaser=dict(right=RIGHT, grip=dict(p=(-.05, -.24, -1.2), **UNDER), mag=dict(p=(-.075, -.115, -.05), only="mag", f=(.6, .1, -.8), n=(.62, .75, .2))),
    vintar=dict(right=RIGHT, grip=dict(p=(-.06, -.245, -1.0), **UNDER), mag=dict(p=(-.085, -.45, -.46), only="mag", **SIDE), bolt=dict(p=(-.02, .235, -.25), **OVER)),
    tr301=dict(right=RIGHT, grip=dict(p=(-.06, -.185, -.98), **UNDER), mag=dict(p=(-.08, -.62, -.46), only="mag", **SIDE), bolt=dict(p=(-.02, .26, -.24), **OVER)),
    aks74u=dict(right=RIGHT, grip=dict(p=(-.06, -.245, -.88), **UNDER), mag=dict(p=(-.09, -.60, -.50), only="mag", **SIDE), bolt=dict(p=(-.02, .235, -.32), **OVER)),
    gauss=dict(right=RIGHT, grip=dict(p=(-.06, -.31, -1.04), **UNDER), mag=dict(p=(-.105, -.45, -.45), only="mag", **SIDE), bolt=dict(p=(-.02, .26, .0), **OVER)),
    pkm=dict(right=RIGHT, grip=dict(p=(-.06, -.265, -1.12), **UNDER), mag=dict(p=(-.175, -.46, -.56), only="mag", **SIDE), bolt=dict(p=(-.02, .26, .02), **OVER), cover=dict(p=(-.02, .26, .24), **OVER)),
    rg6=dict(right=RIGHT, grip=dict(p=(-.085, -.34, -1.13), f=(.38, -.2, -.9), n=(.92, 0, .4)), mag=dict(p=(-.10, -.32, -.66), only="mag", f=(.6, .1, -.8), n=(.9, .35, .3))),
    rpg7=dict(right=RIGHT, grip=dict(p=(-.05, -.13, -.68), **UNDER), mag=dict(p=(-.05, -.12, -1.25), only="mag", **UNDER)),
    hawk=dict(right=dict(p=(.076, -.296, .399), f=(.087, .114, -.99), n=(-.994, -.063, -.094), keep=[9, 43, 25]), mag=dict(p=(0, -.62, .33), only="mag", f=(.35, 0, -.94), n=(0, 1, 0)), bolt=dict(p=(-.03, .245, .25), **OVER)),
    ak74=dict(right=RIGHT, grip=dict(p=(-.095, -.150, -.96), **CUP), mag=dict(p=(-.09, -.60, -.50), only="mag", **SIDE), bolt=dict(p=(-.20, .16, -.36), f=(.55, -.30, -.78), n=(.35, -.90, .1))),
    mp5=dict(right=RIGHT, grip=dict(p=(-.120, -.130, -.92), **CUP), mag=dict(p=(-.075, -.60, -.44), only="mag", **SIDE), bolt=dict(p=(-.23, .205, -1.08), f=(.55, -.30, -.78), n=(.35, -.90, .1))),
    pistol=dict(grip=dict(p=(-.055, -.545, .235), f=(.86, .10, -.50), n=(.16, .95, .27), over=True), right=dict(p=(.070, -.245, .345), f=(.05, .06, -.99), n=(-.99, -.03, -.06), keep=[14, 46, 28], curl=[14, 46, 28, 25, 77, 51, 19, 74, 49, 3, 66, 44, 20, 20, 14, 38, -39]), mag=dict(p=(0, -.62, .33), only="mag", f=(.35, 0, -.94), n=(0, 1, 0)), bolt=dict(p=(-.03, .245, .25), **OVER)),
)[GUN]
A = Arm(); D = json.load(open(os.path.join(OUT, GUN + "_mesh.json")))
MAX = (95, 105, 70)
idx = {b: np.where(A.main == b)[0] for b in A.bones}
for name, g in G.items():
    if WANT and name not in WANT: continue
    m = 1 if name == "right" else -1
    V, F, k = [], [], 0
    for key, q in D.items():
        if g.get("only") and not key.endswith(g["only"]): continue
        v = np.array(q["v"]) * (m, 1, 1); f = np.array(q["f"]); V.append(v); F.append(f + k if m > 0 else f[:, ::-1] + k); k += len(v)
    if g.get("over"):
        h = G["right"]; X = A.skin(A.pose(palm_of(h["p"], h["f"], h["n"]), h["curl"])) * (m, 1, 1); V.append(X); F.append(A.f[:, ::-1] + k)
    V, F = np.concatenate(V), np.concatenate(F)
    p = np.array(g["p"], float) * (m, 1, 1); fd = np.array(g["f"], float) * (m, 1, 1); n = np.array(g["n"], float) * (m, 1, 1)
    near = (np.abs(V[F].mean(1) - p) < .62).all(1); fld = Field(V, F[near], p - .42, p + .42, float(os.environ.get("STEP", .02)))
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
    for tag, e in (("a", (-1, .2, -.4)), ("b", (1, -.3, -.3)), ("c", (-.25, .75, .9))): snap(os.path.join(OUT, f"fit_{GUN}_{name}_{tag}.png"), p + unit(e) * 1.7, p, size=(420, 360))
