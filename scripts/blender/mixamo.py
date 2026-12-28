"""Движения Mixamo (папка mixamo/, в git не входит) -> ReplicatedStorage/Zone/Client/MixamoData.luau.

Запуск: blender -b --factory-startup --python scripts/blender/mixamo.py
Формат тот же, что у bake_motion.luau: 59 чисел на кадр в длинах ноги, повороты от позы «руки вниз».
Клипы Mixamo замкнуты сами, поэтому половины шага не усредняются: у стойки с автоматом левая и правая разные."""
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "mixamo")
# имя: (файл, кадров, вид, доп.) вид: step — цикл шага, still — стойка, once — от начала до конца
CLIPS = {
    "mxIdle": ("Rifle Idle", 48, "still", {}),
    "mxWalk": ("Walking", 28, "step", {}),
    "mxCreep": ("Firing Rifle", 28, "step", {}),
    "mxRun": ("Rifle Run", 24, "step", {}),
    "mxCombatRun": ("Rifle Run Forward", 20, "step", {}),
    "mxRunLeft": ("Rifle Run Left", 20, "step", {}),
    "mxRunRight": ("Rifle Run Right", 20, "step", {}),
    "mxCalmRun": ("Run", 24, "step", {"straight": True}),
    "mxLower": ("Rifle Aim To Down", 24, "once", {}),
}
# Blender: лицом в -Y, вверх Z. Roblox: лицом в -Z, вверх Y, вправо X
C = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
FLIP = Matrix(((-1, 0, 0), (0, 1, 0), (0, 0, 1)))
SIDES = ("Left", "Right")
DOWN = {"Left": Matrix.Rotation(math.radians(-90), 3, "Z"), "Right": Matrix.Rotation(math.radians(90), 3, "Z")}  # руки вниз -> поза T


def pack(v):
    q = min(4095, max(0, round((v + 2) / 4 * 4095)))
    return f"{q:03x}"


class Frame:
    pass


def load(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(SRC, name + ".fbx"))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    scene = bpy.context.scene
    first, last = (int(v) for v in bpy.data.actions[0].frame_range)
    bones = {b.name.split(":")[-1]: b.name for b in arm.data.bones}
    world = arm.matrix_world
    rest = {k: world @ arm.data.bones[n].matrix_local for k, n in bones.items()}
    turn0 = {k: m.to_quaternion().normalized() for k, m in rest.items()}
    at0 = lambda k: C @ rest[k].translation
    leg = sum((at0(s + "UpLeg") - at0(s + "Leg")).length + (at0(s + "Leg") - at0(s + "Foot")).length for s in SIDES) / 2
    ankle = (at0("LeftFoot").y + at0("RightFoot").y) / 2
    # точки подошвы от голеностопа в исходной позе: пятка и носок
    sole = {}
    for s in SIDES:
        ball = at0(s + "ToeBase") - at0(s + "Foot")
        sole[s] = [Vector((0, -at0(s + "Foot").y, 0.05)), Vector((ball.x, -at0(s + "Foot").y, ball.z))]
    frames = []
    for i in range(first, last + 1):
        scene.frame_set(i)
        pose = {k: world @ arm.pose.bones[n].matrix for k, n in bones.items()}
        at = lambda k: C @ pose[k].translation
        turn = lambda k: C @ (pose[k].to_quaternion().normalized() @ turn0[k].inverted()).to_matrix() @ C.transposed()
        f = Frame()
        f.hip = (at("LeftUpLeg") + at("RightUpLeg")) / 2
        f.pelvis, chest, head = turn("Hips"), turn("Spine2"), turn("Head")
        f.waist, f.neck = f.pelvis.transposed() @ chest, chest.transposed() @ head
        f.arm, f.ankle, f.foot, f.knee, f.low = [], [], [], [], 9.0
        for s in SIDES:
            u, l, h = (turn(s + b) @ DOWN[s] for b in ("Arm", "ForeArm", "Hand"))
            f.arm.append([chest.transposed() @ u, u.transposed() @ l, l.transposed() @ h])
            hip, knee, foot = at(s + "UpLeg"), at(s + "Leg"), at(s + "Foot")
            axis = (foot - hip).normalized()
            out = (knee - hip) - axis * (knee - hip).dot(axis)
            f.ankle.append(foot)
            f.foot.append(turn(s + "Foot"))
            f.knee.append(out.normalized() if out.length > 0.02 else f.pelvis @ Vector((0, 0, -1)))
            f.low = min([f.low] + [(foot + f.foot[-1] @ p).y for p in sole[s]])
        frames.append(f)
    return frames, bpy.context.scene.render.fps, leg, ankle


def slerp(a, b, t):
    return a.to_quaternion().slerp(b.to_quaternion(), t).to_matrix()


def mix(a, b, t):
    f = Frame()
    f.hip, f.low = a.hip.lerp(b.hip, t), a.low + (b.low - a.low) * t
    f.pelvis, f.waist, f.neck = slerp(a.pelvis, b.pelvis, t), slerp(a.waist, b.waist, t), slerp(a.neck, b.neck, t)
    f.arm = [[slerp(a.arm[i][k], b.arm[i][k], t) for k in range(3)] for i in range(2)]
    f.ankle = [a.ankle[i].lerp(b.ankle[i], t) for i in range(2)]
    f.foot = [slerp(a.foot[i], b.foot[i], t) for i in range(2)]
    f.knee = [a.knee[i].lerp(b.knee[i], t) for i in range(2)]
    return f


def mirrored(a):
    r, v = lambda m: FLIP @ m @ FLIP, lambda p: FLIP @ p
    f = Frame()
    f.hip, f.low = v(a.hip), a.low
    f.pelvis, f.waist, f.neck = r(a.pelvis), r(a.waist), r(a.neck)
    f.arm = [[r(m) for m in a.arm[1 - i]] for i in range(2)]
    f.ankle, f.foot, f.knee = [v(a.ankle[1 - i]) for i in range(2)], [r(a.foot[1 - i]) for i in range(2)], [v(a.knee[1 - i]) for i in range(2)]
    return f


def apart(a, b):
    ang = lambda p, q: p.to_quaternion().rotation_difference(q.to_quaternion()).angle
    s = ang(a.pelvis, b.pelvis) ** 2 + ang(a.waist, b.waist) ** 2 + (a.hip.y - b.hip.y) ** 2 * 6
    for i in range(2):
        s += ((a.ankle[i] - a.hip) - (b.ankle[i] - b.hip)).length ** 2 * 6 + ang(a.foot[i], b.foot[i]) ** 2 * 0.5
    return math.sqrt(s)


def average(ms):
    first = ms[0].to_quaternion()
    s = [0.0] * 4
    for m in ms:
        q = m.to_quaternion()
        k = 1 if q.dot(first) >= 0 else -1
        s = [a + b * k for a, b in zip(s, q)]
    return Quaternion(s).normalized().to_matrix()


def heading(m):  # поворот вокруг вертикали: куда смотрит -Z
    d = m @ Vector((0, 0, -1))
    return math.atan2(-d.x, -d.z)


def level(frames, straight):
    """Голова смотрит по ходу, живым остаётся только её покачивание. straight: человек снят вполоборота, корпус тоже ставим прямо."""
    chests = [f.pelvis @ f.waist for f in frames]
    heads = [c @ f.neck for c, f in zip(chests, frames)]
    upright = lambda m: Matrix.Rotation(-heading(m), 3, "Y")
    if straight:
        hips, trunk = upright(average([f.pelvis for f in frames])), upright(average(chests))
        feet = [upright(average([f.foot[i] for f in frames])) for i in range(2)]
        for f in frames:
            f.pelvis = hips @ f.pelvis
            f.knee = [hips @ k for k in f.knee]
            f.foot = [feet[i] @ f.foot[i] for i in range(2)]
        chests = [trunk @ c for c in chests]
    fix = Matrix.Rotation(math.radians(-5), 3, "X") @ average(heads).transposed()
    for f, c, h in zip(frames, chests, heads):
        f.waist, f.neck = f.pelvis.transposed() @ c, c.transposed() @ fix @ h


def bake(name, file, n, kind, extra):
    frames, fps, leg, ankle = load(file)
    if extra.get("flip"):
        frames = [mirrored(f) for f in frames]

    def sample(x):
        i = min(int(x), len(frames) - 2)
        return mix(frames[i], frames[i + 1], x - i)

    start, span, err = 0, len(frames) - 1, 0
    if "cut" in extra:  # клип не замкнут: самый ровный кусок
        lo, hi = (round(v * fps) for v in extra["cut"])
        err, start, span = min((apart(frames[a], frames[a + p]) + apart(frames[min(a + 1, len(frames) - 1)], frames[min(a + p + 1, len(frames) - 1)]) * 0.5, a, p) for p in range(lo, hi + 1) for a in range(len(frames) - p))
    elif kind != "once":
        err = apart(frames[0], frames[-1])
    length = span / fps
    list_ = [sample(start + span * k / ((n - 1) if kind == "once" else n)) for k in range(n if kind == "once" else n + 1)]
    travel = list_[-1].hip - list_[0].hip
    travel.y = 0
    if kind != "once":
        a, b = list_[0], list_[-1]
        fix = lambda p, q, x, t: x @ slerp(Matrix.Identity(3), q.transposed() @ p, t)
        first, final = mix(a, a, 0), mix(b, b, 0)
        for k, f in enumerate(list_):
            t = k / n
            f.hip = f.hip - travel * t
            f.hip.y += (first.hip.y - final.hip.y) * t
            f.pelvis, f.waist, f.neck = fix(first.pelvis, final.pelvis, f.pelvis, t), fix(first.waist, final.waist, f.waist, t), fix(first.neck, final.neck, f.neck, t)
            for i in range(2):
                f.arm[i] = [fix(first.arm[i][j], final.arm[i][j], f.arm[i][j], t) for j in range(3)]
                f.ankle[i] = f.ankle[i] - travel * t + (first.ankle[i] - (final.ankle[i] - travel)) * t
                f.foot[i] = fix(first.foot[i], final.foot[i], f.foot[i], t)
                f.knee[i] = f.knee[i] + (first.knee[i] - final.knee[i]) * t
        list_.pop()
    mid = sum((f.hip for f in list_), Vector()) / len(list_)
    if kind == "once":
        mid = list_[-1].hip.copy()  # кончается ровно в стойке
    low = min(f.low for f in list_)
    move = Vector((-mid.x, -low, -mid.z))
    for f in list_:
        f.hip = f.hip + move
        f.ankle = [p + move for p in f.ankle]
    speed, way = 0, Vector((0, 0, -1))
    if kind == "step":
        speed, way = travel.length / length / leg, travel.normalized()
        lead = max(range(len(list_)), key=lambda k: (list_[k].ankle[0] - list_[k].hip).dot(way))  # фаза 0: левая дальше всего по ходу
        list_ = list_[lead:] + list_[:lead]
        level(list_, extra.get("straight"))
    out = []
    vec = lambda p: out.extend(pack(q) for q in (p.x / leg, (p.y - ankle) / leg, p.z / leg))

    def rot(m):
        q = m.to_quaternion().normalized()
        q = -q if q.w < 0 else q
        out.extend(pack(v) for v in (q.x, q.y, q.z, q.w))

    for f in list_:
        vec(f.hip)
        for m in (f.pelvis, f.waist, f.neck, *f.arm[0], *f.arm[1]):
            rot(m)
        for i in range(2):
            vec(f.ankle[i])
            rot(f.foot[i])
            out.extend(pack(v) for v in f.knee[i])
    assert len(out) == len(list_) * 59
    slide = 0.0
    print(f"## {name}: {len(list_)} кадров, {length:.3f} с, шов {err:.3f}, скорость {speed:.2f} ног/с, путь ({way.x:.2f} {way.z:.2f}), таз {list_[0].hip.y / leg:.2f}, пол {low:.3f}, нога {leg:.3f}")
    return f'\t{name} = {{ n = {len(list_)}, length = {length:.4f}, speed = {speed:.4f}, way = Vector3.new({way.x:.3f}, 0, {way.z:.3f}), data = "{"".join(out)}" }},'


rows = [bake(k, *v) for k, v in CLIPS.items()]
head = ["--!strict", "-- Движения Mixamo. Создано scripts/blender/mixamo.py, руками не править. Формат как в MotionData.",
        "-- way — куда идёт человек в осях корня: у бега боком это влево или вправо.",
        "export type Raw = { n: number, length: number, speed: number, way: Vector3, data: string }", "return {"]
with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/MixamoData.luau"), "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(head + rows + ["} :: { [string]: Raw }", ""]))
