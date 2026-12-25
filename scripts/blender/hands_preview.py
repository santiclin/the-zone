"""Снимки рук из art/out/hands.blend. Аргументы после --: имя вида (back, palm, arm, fist)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *
from mathutils import Quaternion, Vector
bpy.ops.wm.open_mainfile(filepath=os.path.join(OUT, "hands.blend"))
bpy.data.objects["ArmL"].hide_render = True
ob = bpy.data.objects["ArmR"]
VIEWS = {"back": ((.2, .1, .0), 1.5, 75, 35), "palm": ((.1, .1, .0), 1.5, -80, 15), "arm": (None, 3.0, 60, 40), "fist": ((.1, .1, .0), 1.3, -120, 25)}
for name in sys.argv[sys.argv.index("--") + 1:]:
    if name == "fist":
        for b in bpy.data.objects["RigR"].pose.bones:
            if b.name in ("Hand", "Arm"): continue
            b.rotation_mode = "QUATERNION"; t = b.name.startswith("Thumb"); b.rotation_quaternion = Quaternion((1, 0, 0), -math.radians(22 if t else 62))
    t, d, y, p = VIEWS[name]
    preview("hand_" + name, [ob], (800, 620), target=t, dist=d, yaw=y, pitch=p)
