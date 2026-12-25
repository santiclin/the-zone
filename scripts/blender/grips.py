"""Подбор хватов от первого лица: рука со скелетом ставится на оружие, пальцы ложатся на поверхность и не режут её.
Общая часть: кости и углы считаются как в ViewHands.luau, поэтому числа переносятся в ViewModels.luau без правок.
Рука: art/out/hands.blend. Сетки оружия (в осях оружия): JSON {"имя/деталь": {"v": [...], "f": [...]}}."""
import bpy, json, math, os
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FINGERS = ("Index", "Middle", "Ring", "Pinky", "Thumb")

def rx(a): c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = math.cos(a), math.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def mat(r=None, p=(0, 0, 0)):
    m = np.eye(4); m[:3, 3] = p
    if r is not None: m[:3, :3] = r
    return m
def orient(pitch, yaw, roll): return ry(math.radians(yaw)) @ rx(math.radians(pitch)) @ rz(math.radians(roll))  # CFrame.fromOrientation
def unit(v): v = np.asarray(v, float); return v / np.linalg.norm(v)

class Arm:
    """Правая рука. Оси сетки как у MeshPart в Roblox."""
    def __init__(self):
        with bpy.data.libraries.load(os.path.join(ROOT, "art", "out", "hands.blend")) as (src, dst):
            dst.objects = ["ArmR", "RigR"]
        ob, rig = dst.objects
        me = ob.data; me.calc_loop_triangles()
        n = len(me.vertices)
        V = np.empty(n * 3); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3)
        N = np.empty(n * 3); me.vertices.foreach_get("normal", N); N = N.reshape(-1, 3)
        c = (V.min(0) + V.max(0)) / 2
        M = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]], float)
        self.v = (V - c) @ M.T; self.n = N @ M.T
        F = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("vertices", F); self.f = F.reshape(-1, 3)
        self.bones = [b.name for b in rig.data.bones]
        self.parent = {b.name: b.parent.name if b.parent else None for b in rig.data.bones}
        X = mat(M) @ mat(p=-c)
        self.world = {b.name: X @ np.array(b.matrix_local) for b in rig.data.bones}
        self.rest = {k: np.linalg.inv(self.world[p]) @ self.world[k] if p else self.world[k] for k, p in self.parent.items()}
        self.inv = {k: np.linalg.inv(m) for k, m in self.world.items()}
        idx = {b: i for i, b in enumerate(self.bones)}
        self.w = np.zeros((n, len(self.bones)))
        for v in me.vertices:
            for g in v.groups:
                k = ob.vertex_groups[g.group].name
                if k in idx: self.w[v.index, idx[k]] = g.weight
        self.w /= self.w.sum(1, keepdims=True)
        self.main = np.array(self.bones)[self.w.argmax(1)]
        self.palm = mat(np.diag([-1., 1., -1.]), (0.091955103, -0.0511162952, 0.803906322))
    def pose(self, palm, curl, elbow=None):
        """palm: 4x4 ладони, curl: 17 углов, elbow: точка локтя. Возвращает матрицы скиннинга по костям."""
        root = palm @ np.linalg.inv(self.palm); W = {}
        for b in self.bones:
            p = self.parent[b]; W[b] = (W[p] if p else root) @ self.rest[b]
            if b[:-1] in FINGERS:
                f, j = FINGERS.index(b[:-1]), int(b[-1])
                r = rx(-math.radians(curl[f * 3 + j - 1]))
                if f == 4 and j == 1: r = rz(math.radians(curl[15])) @ ry(math.radians(curl[16])) @ r
                W[b] = W[b] @ mat(r)
            elif b == "Arm" and elbow is not None:
                a, want = W[b][:3, 1], unit(np.asarray(elbow) - W[b][:3, 3]); ax = np.cross(a, want); s = np.linalg.norm(ax)
                if s > 1e-4:
                    ax /= s; t = math.acos(max(-1, min(1, a @ want))); K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
                    W[b][:3, :3] = (np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K) @ W[b][:3, :3]
        self.at = W
        return np.stack([W[b] @ self.inv[b] for b in self.bones])
    def skin(self, S, ids=None):
        """Вершины в позе. ids: только эти вершины (для подбора)."""
        if ids is None: G = self.blend(slice(None))
        else:
            if getattr(self, "ids", None) is not ids: self.ids, self.G = ids, self.blend(ids)
            G = self.G
        return G @ S[:, :3].transpose(0, 2, 1).reshape(-1, 3)
    def blend(self, ids):
        h = np.c_[self.v[ids], np.ones(len(self.v[ids]))]
        return (self.w[ids][:, :, None] * h[:, None]).reshape(len(h), -1)

def palm_of(p, f, n):
    f = unit(f); n = np.asarray(n, float); n = unit(n - f * (n @ f)); x = -n
    return mat(np.c_[x, np.cross(-f, x), -f], p)

def load_weapon(path, name):
    d = json.load(open(path)); V, F, k = [], [], 0
    for key, m in d.items():
        if key.split("/")[0] == name: V.append(np.array(m["v"])); F.append(np.array(m["f"]) + k); k += len(m["v"])
    return np.concatenate(V), np.concatenate(F)

class Field:
    """Расстояние до поверхности со знаком на сетке: внутри меньше нуля."""
    def __init__(self, V, F, lo, hi, step):
        self.lo, self.step = np.array(lo, float), step
        ax = [np.arange(l, h + step, step) for l, h in zip(lo, hi)]; self.n = [len(a) for a in ax]
        P = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3)
        tree = BVHTree.FromPolygons([Vector(v) for v in V], [tuple(map(int, f)) for f in F])
        D = np.array([tree.find_nearest(Vector(p))[3] for p in P])
        T = V[F].astype(np.float32); wind = np.zeros(len(P), np.float32)
        near = np.where(D < .13)[0]     # дальше от поверхности внутри ничего не бывает
        for i in range(0, len(near), 1000):
            R = T[None] - P[near[i:i + 1000], None, None].astype(np.float32); L = np.linalg.norm(R, axis=3)
            a, b, c = R[:, :, 0], R[:, :, 1], R[:, :, 2]
            num = (a * np.cross(b, c)).sum(2); den = L.prod(2) + (a * b).sum(2) * L[:, :, 2] + (b * c).sum(2) * L[:, :, 0] + (c * a).sum(2) * L[:, :, 1]
            wind[near[i:i + 1000]] = 2 * np.arctan2(num, den).sum(1) / (4 * np.pi)
        self.d = np.where(np.abs(wind) > .5, -D, D).reshape(self.n)
    def __call__(self, P):
        q = (P - self.lo) / self.step; q = np.clip(q, 0, np.array(self.n) - 1.001); i = q.astype(int); t = q - i; out = 0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    out = out + self.d[i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz] * (t[:, 0] if dx else 1 - t[:, 0]) * (t[:, 1] if dy else 1 - t[:, 1]) * (t[:, 2] if dz else 1 - t[:, 2])
        return out

def cma(cost, x0, sigma, iters=400, pop=28, seed=1):
    """Подбор без производных: небольшая CMA-ES."""
    rng = np.random.default_rng(seed); n = len(x0); s = np.array(sigma, float); m = np.zeros(n); C = np.eye(n); g = 1.0
    mu = pop // 2; w = np.log(mu + .5) - np.log(np.arange(1, mu + 1)); w /= w.sum(); me = 1 / (w ** 2).sum()
    cc = (4 + me / n) / (n + 4 + 2 * me / n); cs = (me + 2) / (n + me + 5); c1 = 2 / ((n + 1.3) ** 2 + me)
    cm = min(1 - c1, 2 * (me - 2 + 1 / me) / ((n + 2) ** 2 + me)); ds = 1 + cs + 2 * max(0, math.sqrt((me - 1) / (n + 1)) - 1)
    pc = np.zeros(n); ps = np.zeros(n); chi = math.sqrt(n) * (1 - 1 / (4 * n) + 1 / (21 * n * n)); best = (1e18, None)
    for it in range(iters):
        D, B = np.linalg.eigh(C); D = np.sqrt(np.maximum(D, 1e-12)); Y = (rng.standard_normal((pop, n)) * D) @ B.T
        X = m + g * Y; f = np.array([cost(x0 + s * x) for x in X]); o = np.argsort(f)
        if f[o[0]] < best[0]: best = (f[o[0]], x0 + s * X[o[0]])
        Y = Y[o[:mu]]; y = w @ Y; m = m + g * y
        ps = (1 - cs) * ps + math.sqrt(cs * (2 - cs) * me) * (B @ ((B.T @ y) / D)); h = np.linalg.norm(ps) / math.sqrt(1 - (1 - cs) ** (2 * it + 2)) < (1.4 + 2 / (n + 1)) * chi
        pc = (1 - cc) * pc + h * math.sqrt(cc * (2 - cc) * me) * y
        C = (1 - c1 - cm) * C + c1 * np.outer(pc, pc) + cm * (Y.T * w) @ Y; g *= math.exp(cs / ds * (np.linalg.norm(ps) / chi - 1)); g = min(g, 3)
    return best

# ---- быстрые снимки
def show(name, V, F, color):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V], [], [tuple(map(int, f)) for f in F]); me.update()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    old = bpy.data.objects.get(name)
    if old: bpy.data.objects.remove(old)
    ob = bpy.data.objects.new(name, me); ob.color = (*color, 1); bpy.context.scene.collection.objects.link(ob); return ob

def snap(path, eye, look, up=(0, 1, 0), fov=40, size=(700, 560)):
    sc = bpy.context.scene; cam = bpy.data.objects.get("cam")
    if not cam: cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam)
    z = unit(np.array(eye, float) - look); x = unit(np.cross(up, z)); M = mat(np.c_[x, np.cross(z, x), z], eye)
    from mathutils import Matrix
    cam.matrix_world = Matrix(M.tolist()); cam.data.sensor_fit = "VERTICAL"; cam.data.angle = math.radians(fov); cam.data.clip_start = .01; sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading; sh.light = "STUDIO"; sh.color_type = "OBJECT"; sh.show_cavity = True; sh.show_shadows = False
    sc.render.resolution_x, sc.render.resolution_y = size; sc.render.image_settings.file_format = "PNG"; sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
