"""Собирает строки MOTION из журнала Studio (их печатает bake_motion.luau) в Client/MotionData.luau."""
import glob, os, re, sys

logs = sorted(glob.glob(os.path.join(os.environ["LOCALAPPDATA"], "Roblox", "logs", "*Studio*.log")), key=os.path.getmtime)
clips = {}
for path in logs[-4:]:
    for line in open(path, encoding="utf-8", errors="ignore"):
        m = re.search(r"MOTION (\w+)\|(\d+)\|([\d.]+)\|([-\d.]+)\|(\d+)\|([0-9a-f]+)\|END", line)
        if m:
            name, n, length, speed, part, data = m.groups()
            part = int(part)
            if part == 1:
                clips[name] = [int(n), float(length), float(speed), {}]
            clips[name][3][part] = data
out = ["--!strict", "-- Снятые движения людей. Создано scripts/studio/bake_motion.luau и collect_motion.py, руками не править.",
       "-- n кадров, length секунд, speed: скорость шага в длинах ноги за секунду, data: по 59 чисел на кадр, см. Motion.luau.",
       "export type Raw = { n: number, length: number, speed: number, data: string }", "return {"]
for name in sorted(clips):
    n, length, speed, parts = clips[name]
    data = "".join(parts[i] for i in range(1, len(parts) + 1))
    if len(data) != n * 59 * 3:
        sys.exit(f"{name}: {len(data)} вместо {n * 59 * 3}")
    out.append(f'\t{name} = {{ n = {n}, length = {length:g}, speed = {speed:g}, data = "{data}" }},')
out += ["} :: { [string]: Raw }", ""]
dest = os.path.join(os.path.dirname(__file__), "..", "..", "ReplicatedStorage", "Zone", "Client", "MotionData.luau")
open(dest, "w", encoding="utf-8", newline="\n").write("\n".join(out))
print(len(clips), "движений,", os.path.getsize(dest) // 1024, "КБ")
