"""Взгляд от первого лица без Studio: оружие и обе руки в позе из ViewModels.luau, камера как в игре (угол 75 по вертикали).
Вызывается из arsenal2.py: LOOK=hud HUD=<id предмета> blender -b --factory-startup --python scripts/blender/arsenal2.py -- <имя>"""
import re
from zonelib import *
from grips import Arm, palm_of, orient, mat, unit
from mathutils import Matrix
B = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)      # оси Roblox -> Blender
ELBOW = {}


def spec_of(name):
    s = open(os.path.join(ROOT, "ReplicatedStorage", "Zone", "Client", "ViewModels.luau"), encoding="utf-8").read()
    s = s[s.index("specs." + name + " = {"):]; s = s[:s.index("\n}\n")]
    num = lambda t: [float(x) for x in re.findall(r"-?\d*\.?\d+", t)]
    hold = re.search(r"\thold = \{ p = v\(([^)]*)\), pitch = (\S+), yaw = (\S+), roll = (\S+) \}", s); hands = {}
    for m in re.finditer(r"\t\t(\w+) = \{ p = v\(([^)]*)\), f = v\(([^)]*)\), n = v\(([^)]*)\), c = \{([^}]*)\}", s): hands[m[1]] = [num(m[k]) for k in (2, 3, 4, 5)]
    return num(hold[1]), [float(hold[k]) for k in (2, 3, 4)], hands


def hud(name, objs, path, left="grip", size=(1024, 768)):
    c = open(os.path.join(ROOT, "ReplicatedStorage", "Zone", "Client", "WeaponController.luau"), encoding="utf-8").read()
    for side in "RL": ELBOW[side] = [float(x) for x in re.search(r"ELBOW_%s = Vector3\.new\(([^)]*)\)" % side, c)[1].split(",")]
    p, r, hands = spec_of(name); F = mat(orient(*r), p); sc = bpy.context.scene
    M4 = np.eye(4); M4[:3, :3] = B
    for o in objs: o.matrix_world = Matrix((M4 @ F @ np.linalg.inv(M4)).tolist()) @ o.matrix_world
    arm = Arm(); skin = bpy.data.materials.new("skin"); skin.use_nodes = True; skin.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (.42, .24, .17, 1)
    glove = bpy.data.materials.new("glove"); glove.use_nodes = True; glove.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (.03, .03, .03, 1)
    dark = np.isin(arm.main, ["Hand", "Index1", "Middle1", "Ring1", "Pinky1", "Thumb1"])
    for side, grip in (("R", "right"), ("L", left)):
        if grip not in hands: continue
        gp, gf, gn, gc = hands[grip]; k = 1 if side == "R" else -1; S = np.diag([k, 1, 1, 1]); f3 = np.array([k, 1, 1])
        G = S @ F @ S; e = np.array(ELBOW[side]) * f3                      # левая рука: зеркало правой
        X = arm.skin(arm.pose(G @ palm_of(np.array(gp) * f3, np.array(gf) * f3, np.array(gn) * f3), gc, e)) * f3 @ B.T
        me = bpy.data.meshes.new(side); me.from_pydata([tuple(v) for v in X], [], [tuple(map(int, t)) for t in (arm.f if k > 0 else arm.f[:, ::-1])]); me.materials.append(skin); me.materials.append(glove)
        me.polygons.foreach_set("material_index", [int(dark[arm.f[i]].sum() > 1) for i in range(len(arm.f))]); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        sc.collection.objects.link(bpy.data.objects.new("hand" + side, me))
    for o in [o for o in sc.objects if o.type in ("CAMERA", "LIGHT")]: bpy.data.objects.remove(o)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.sensor_fit = "VERTICAL"; cam.data.angle = math.radians(75); cam.data.clip_start = .05; cam.rotation_euler = (math.pi / 2, 0, 0)
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sun.data.energy = 3.5; sun.data.angle = .2; sun.rotation_euler = (math.radians(38), math.radians(-28), 0); sc.collection.objects.link(sun)
    sc.world = sc.world or bpy.data.worlds.new("w"); sc.world.use_nodes = True; bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.75, .78, .82, 1); bg.inputs[1].default_value = 1.0
    sc.render.engine = "CYCLES"; gpu(); sc.cycles.samples = 24; sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = size; sc.render.image_settings.file_format = "PNG"; sc.render.filepath = path; bpy.ops.render.render(write_still=True)
