"""Общие функции для моделей The Zone: текстуры, материалы, экспорт.
Запуск: blender -b --factory-startup --python scripts/blender/<файл>.py
Единица длины = 1 stud. Ось Z вверх, перед модели смотрит в -Y."""
import bpy, os, math, random
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "out")
TEX = os.path.join(ROOT, "art", "tex")
os.makedirs(OUT, exist_ok=True)
os.makedirs(TEX, exist_ok=True)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------------------------------------------------------------- шум и карты
def noise(h, w, scale, seed, octaves=5, gain=0.5, stretch=(1, 1)):
    """Бесшовный шум 0..1. scale: число крупных пятен на ширину, stretch растягивает по (y, x)."""
    rng = np.random.default_rng(seed)
    total = np.zeros((h, w))
    amp = 1.0
    for o in range(octaves):
        ny = max(1, int(round(scale * 2**o * h / w / stretch[0])))
        nx = max(1, int(round(scale * 2**o / stretch[1])))
        ny, nx = min(ny, h), min(nx, w)
        grid = rng.random((ny, nx))
        y = np.arange(h) / h * ny
        x = np.arange(w) / w * nx
        y0, x0 = y.astype(int), x.astype(int)
        fy, fx = y - y0, x - x0
        fy, fx = (fy * fy * (3 - 2 * fy))[:, None], (fx * fx * (3 - 2 * fx))[None, :]
        y1, x1 = (y0 + 1) % ny, (x0 + 1) % nx
        a, b = grid[np.ix_(y0, x0)], grid[np.ix_(y0, x1)]
        c, d = grid[np.ix_(y1, x0)], grid[np.ix_(y1, x1)]
        total += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        amp *= gain
    total -= total.min()
    return total / total.max()


def worley(h, w, n, seed, warp=0.0):
    """Бесшовные ячейки: расстояния до ближайшей и второй точки в долях шага.
    Точки лежат по одной в клетке сетки, поэтому время не зависит от n. warp ломает прямые границы."""
    rng = np.random.default_rng(seed)
    ny = max(3, int(round(math.sqrt(n * h / w)))); nx = max(3, int(round(n / ny)))
    jy, jx = rng.random((ny, nx)), rng.random((ny, nx))
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    y, x = yy / h * ny, xx / w * nx
    if warp:
        y = y + (noise(h, w, max(4, nx * 1.5), seed + 71, 5) - .5) * warp
        x = x + (noise(h, w, max(4, nx * 1.5), seed + 72, 5) - .5) * warp
    cy, cx = np.floor(y).astype(int), np.floor(x).astype(int)
    f1 = np.full((h, w), 9.0, np.float32); f2 = f1.copy()
    for oy in range(-2, 3):
        for ox in range(-2, 3):
            gy, gx = cy + oy, cx + ox
            d = np.hypot(gy + jy[gy % ny, gx % nx] - y, gx + jx[gy % ny, gx % nx] - x)
            f2 = np.where(d < f1, f1, np.minimum(f2, d)); f1 = np.minimum(f1, d)
    return f1, f2


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    if t.ndim == 2:
        t = t[..., None]
    return a * (1 - t) + b * t


def rgb(*c):
    return np.array(c, float) / 255


def ramp(t, *stops):
    """stops: (позиция, цвет)."""
    out = np.zeros(t.shape + (3,))
    xs = [s[0] for s in stops]
    for i in range(3):
        out[..., i] = np.interp(t, xs, [s[1][i] for s in stops])
    return out


def normal_map(height, strength):
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-gx, gy, np.ones_like(gx)])  # строка 0 сверху, G вверх
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def save(name, arr, srgb=True, jpg=None):
    """arr: (h, w) или (h, w, 3|4), строка 0 сверху."""
    arr = np.clip(arr, 0, 1)
    if arr.ndim == 2:
        arr = np.dstack([arr] * 3)
    h, w = arr.shape[:2]
    rgba = np.ones((h, w, 4), np.float32)
    rgba[..., : arr.shape[2]] = arr
    has_alpha = arr.shape[2] == 4
    img = bpy.data.images.new(name, w, h, alpha=has_alpha)
    img.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
    img.pixels.foreach_set(rgba[::-1].ravel())
    path = os.path.join(TEX, name + ".png")
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img


def load(name, srgb=True):
    img = bpy.data.images.load(os.path.join(TEX, name + ".png"), check_existing=True)
    img.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
    return img


# ---------------------------------------------------------------- материалы
def material(name, color, normal=None, rough=None, metal=None, alpha=False, roughness=0.9, metallic=0.0):
    """color, normal: изображения; rough и metal: изображения, упакуются в ORM экспортёром."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = roughness
    b.inputs["Metallic"].default_value = metallic

    def tex(img):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = img
        return n

    c = tex(color)
    nt.links.new(c.outputs["Color"], b.inputs["Base Color"])
    if alpha:
        cut = nt.nodes.new("ShaderNodeMath")
        cut.operation = "GREATER_THAN"
        cut.inputs[1].default_value = 0.5
        nt.links.new(c.outputs["Alpha"], cut.inputs[0])
        nt.links.new(cut.outputs[0], b.inputs["Alpha"])
    if normal:
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(tex(normal).outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    if rough:
        nt.links.new(tex(rough).outputs["Color"], b.inputs["Roughness"])
    if metal:
        nt.links.new(tex(metal).outputs["Color"], b.inputs["Metallic"])
    return m


# ---------------------------------------------------------------- сетка
class Mesh:
    """Накопитель граней с UV."""

    def __init__(self):
        self.v, self.f, self.uv = [], [], []

    def face(self, pts, uvs):
        i = len(self.v)
        self.v += [tuple(p) for p in pts]
        self.f.append(tuple(range(i, i + len(pts))))
        self.uv += [tuple(u) for u in uvs]

    def build(self, name, mat, merge=True, smooth_shade=True):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.v, [], self.f)
        layer = me.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", np.array(self.uv, np.float32).ravel())
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        if merge:
            import bmesh
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
            bm.to_mesh(me)
            bm.free()
        me.polygons.foreach_set("use_smooth", [smooth_shade] * len(me.polygons))
        me.update()
        return ob


def tris(ob):
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)


def export(name, objects, images="AUTO"):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_image_format=images, export_image_quality=88, export_yup=True,
                              export_animations=False, export_cameras=False, export_lights=False)
    print("EXPORT", name, round(os.path.getsize(path) / 1e6, 2), "MB", {o.name: tris(o) for o in objects})


def preview(name, objects, size=(900, 700), target=None, dist=None, yaw=35, pitch=12, sun=3.0):
    """Быстрый рендер для проверки глазами."""
    import mathutils
    sc = bpy.context.scene
    pts = [o.matrix_world @ mathutils.Vector(c) for o in objects for c in o.bound_box]
    lo = mathutils.Vector([min(p[i] for p in pts) for i in range(3)])
    hi = mathutils.Vector([max(p[i] for p in pts) for i in range(3)])
    ctr = mathutils.Vector(target) if target else (lo + hi) / 2
    d = dist or (hi - lo).length * 1.25
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.clip_end = 5000
    sc.collection.objects.link(cam)
    a, p = math.radians(yaw), math.radians(pitch)
    cam.location = ctr + mathutils.Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p))) * d
    cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sun_o = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun_o.data.energy = sun
    sun_o.data.angle = 0.15
    sun_o.rotation_euler = (math.radians(50), 0, math.radians(yaw + 50))
    sc.collection.objects.link(sun_o)
    if not sc.world:
        sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.42, 0.46, 0.48, 1)
    bg.inputs[1].default_value = 0.7
    sc.render.engine = "CYCLES"
    gpu()
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.film_transparent = False
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.image_settings.file_format = "JPEG"
    sc.render.filepath = os.path.join(OUT, "preview_" + name + ".jpg")
    bpy.ops.render.render(write_still=True)
    for o in (cam, sun_o):
        bpy.data.objects.remove(o)


def gpu():
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA", "METAL"):
        try:
            prefs.compute_device_type = kind
            prefs.get_devices()
            on = [d for d in prefs.devices if d.type == kind]
            if on:
                for d in prefs.devices:
                    d.use = d.type == kind
                bpy.context.scene.cycles.device = "GPU"
                return
        except Exception:
            pass
