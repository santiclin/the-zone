"""Левая рука на цевье: кисть продолжает предплечье, ладонь ложится на цевьё, пальцы сжимаются вокруг него.
blender -b --factory-startup --python scripts/blender/support.py -- <сетка> <id предмета> "ex,ey,ez;вбок,разгиб,поворот;z,вдоль;..." ...
ex,ey,ez: локоть относительно камеры. вбок и разгиб: изгиб запястья в градусах. поворот: кисть вокруг предплечья, 0 — ладонь вверх.
z: место на стволе, вдоль: сдвиг ладони к пальцам. Каждый довод — вариант, печатает строку grip и кладёт снимки в art/out/sup_<сетка>_<номер>_*.png."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grips import *
from hud_look import spec_of
OUT = os.path.join(ROOT, "art", "out"); GUN, ITEM, *VARS = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
A = Arm(); D = json.load(open(os.path.join(OUT, GUN + "_mesh.json"))); idx = {b: np.where(A.main == b)[0] for b in A.bones}
FL = np.array([-1., 1, 1]); MAX = (95, 105, 70)
V, F, k = [], [], 0
for q in D.values(): v = np.array(q["v"]); V.append(v); F.append(np.array(q["f"]) + k); k += len(v)
V, F = np.concatenate(V), np.concatenate(F); VM, FM = V * FL, F[:, ::-1]          # левая рука считается зеркалом правой
hp, hr, hands = spec_of(ITEM); H = mat(orient(*hr), hp); Hi = np.linalg.inv(H)
rot = lambda ax, t: (lambda K: np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K)(np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]))
WR = A.world["Hand"][:3, 3] - A.palm[:3, 3]                                       # кисть относительно ладони (в осях сетки)
SK = A.main == "Arm"
def close(M, fld):
    c = np.zeros(17); c[12:15] = 4, 8, 10
    def depth(b): return float(np.percentile(fld(A.skin(A.pose(M, c))[idx[b]]), 4))
    for fi, fn in enumerate(FINGERS):
        lim = MAX if fn != "Thumb" else (22, 30, 35); stop = 0; a = [0, 0, 0]; c[fi * 3:fi * 3 + 3] = 0
        for _ in range(30):
            for j in range(stop, 3): a[j] = min(lim[j], a[j] + lim[j] / 30, *([a[1] * .8 + 12] if j == 2 else [])); c[fi * 3 + j] = a[j]
            for j in (3, 2, 1):
                if j > stop and depth(fn + str(j)) < .004: stop = j; break
            if stop == 3: break
    return c
def thin(v, f, most=5000):
    """Прореживает сетку: поле считается по всем треугольникам, лишние только тянут время."""
    if len(f) <= most: return v, f
    me = bpy.data.meshes.new("t"); me.from_pydata([tuple(q) for q in v], [], [tuple(map(int, q)) for q in f]); ob = bpy.data.objects.new("t", me); bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE"); m.ratio = most / len(f); m.use_collapse_triangulate = True; bpy.context.view_layer.update()
    r = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); r.calc_loop_triangles()
    v, f = np.array([q.co[:] for q in r.vertices]), np.array([t.vertices[:] for t in r.loop_triangles]); bpy.data.objects.remove(ob); return v, f
cache = {}
TAG = os.environ.get("TAG", "")
for num, var in enumerate(VARS):
    if var.startswith("old"): e, w, z = [float(x) for x in var[4:].split(",")] if len(var) > 4 else (-.75, -1.45, .2), None, None
    else: e, w, z = ([float(x) for x in q.split(",")] for q in var.split(";")[:3])
    E = (Hi @ [*e, 1])[:3] * FL                                                    # локоть в осях оружия, зеркально
    if w is None: gp, gf, gn, gc = hands["grip"]; M = palm_of(np.array(gp) * FL, np.array(gf) * FL, np.array(gn) * FL); c = np.array(gc)
    else:
        P = np.array([.05, -.25, z[0]])
        for _ in range(6):
            d = unit(P - E); up0 = np.array([0, 1., 0]); n = unit(up0 - d * (up0 @ d)); n = rot(d, math.radians(w[2])) @ n
            s = np.cross(d, n); f = rot(s, -math.radians(-w[1])) @ d; n2 = rot(s, -math.radians(-w[1])) @ n                      # разгиб: пальцы к тылу ладони
            if f @ n > 0: f = rot(s, math.radians(-w[1])) @ d; n2 = rot(s, math.radians(-w[1])) @ n
            f = rot(n2, math.radians(w[0])) @ f
            lo, hi = np.array([-.62, -.75, z[0] - .62]), np.array([.62, .5, z[0] + .62]); key = tuple(lo)
            if key not in cache: near = ((V[F].mean(1) * FL > lo - .1) & (V[F].mean(1) * FL < hi + .1)).all(1); cache[key] = Field(*thin(VM, FM[near]), lo, hi, .03)
            fld = cache[key]; C = np.array([0, -.05, z[0]]) - f * z[1]; q = C - n2 * .5; c0 = np.zeros(17); c0[12:15] = 4, 8, 10
            for _ in range(60):                                                    # прижать ладонь к цевью
                X = A.skin(A.pose(palm_of(q, f, n2), c0)); dep = min(float(np.percentile(fld(X[idx[b]]), 3)) for b in ("Hand", "Index1", "Pinky1", "Thumb1"))
                if dep < .004: break
                q = q + n2 * max(.004, min(.04, dep * .6))
            P = q - f * .45
        M = palm_of(q, f, n2); c = close(M, fld); gp, gf, gn = q * FL, f * FL, n2 * FL
    S = A.pose(M, c, E); X = A.skin(S); W = A.at; d0 = -M[:3, 2]; wr = W["Hand"][:3, 3]; ee = unit(E - wr); ang = math.degrees(math.acos(np.clip(-d0 @ ee, -1, 1)))
    v3 = lambda q: "v(%s)" % ", ".join("%g" % round(float(x), 3) for x in q)
    print(f"SUP {num} {var} изгиб {ang:.0f}: grip = {{ p = {v3(gp)}, f = {v3(gf)}, n = {v3(gn)}, c = {{ {', '.join(str(round(x)) for x in c)} }} }},")
    cam = lambda P: (np.c_[P, np.ones(len(P))] @ H.T)[:, :3]
    LF = A.f[:, ::-1]; X = X * FL; mf = A.main[A.f[:, 0]]; sl = mf == "Arm"; tip = np.isin(mf, [f + j for f in FINGERS for j in "23"])
    r = np.linalg.norm(A.v[A.f[:, 0]] - A.v[A.f].mean(1), axis=1)
    for nm, sel, col in (("sleeve", sl, (.42, .36, .2)), ("glove", ~sl & ~tip, (.06, .06, .06)), ("tips", tip, (.85, .55, .4))): show(nm, cam(X), LF[sel], col)
    show("gun", cam(V), F, (.25, .3, .4))
    snap(os.path.join(OUT, f"sup_{GUN}{TAG}_{num}_a.png"), (0, 0, 0), (0, 0, -1), fov=75, size=(640, 480))
    g = cam(np.array([gp]))[0]
    snap(os.path.join(OUT, f"sup_{GUN}{TAG}_{num}_b.png"), g + unit((-1, .15, .15)) * 2.6, g, size=(420, 480))
    snap(os.path.join(OUT, f"sup_{GUN}{TAG}_{num}_c.png"), g + unit((.9, -.5, -.4)) * 2.2, g, size=(420, 480))
