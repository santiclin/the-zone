"""Шаги, прыжок, приземление и лестница по видам поверхности. Один файл, куски по поверхностям.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/steps.py -> art/audio/steps.ogg
Живые записи: Footsteps - Essentials, NOX SOUND, лицензия CC0
(https://nox-sound-design.itch.io/essentials-series-sfx-nox-sound). Исходники лежат в art/audio/src/nox_footsteps,
в git их нет: из архива нужна только папка Footsteps_Essentials_NOX_SOUND.
Здесь записи только обрезаются, чистятся от гула и выравниваются по громкости. Границы кусков идут в Client/StepSounds.luau.
"""
import glob
import os
import subprocess
import tempfile

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfiltfilt

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "art", "audio", "src", "nox_footsteps")
R = 48000
GAP = 0.08
QUIET = 0.5  # запас, чтобы удары не упирались в потолок; в игре его возвращает GAIN в StepController
ear = butter(2, [170, 7000], "band", fs=R, output="sos")  # громкость сравнивается так, как её слышит ухо
rumble = butter(2, 55, "high", fs=R, output="sos")

# поверхность: папка, какие файлы, громкость
KINDS = {
    "Ground": ("DirtyGround", "", 0.1),
    "Sand": ("Sand", "", 0.085),
    "Grass": ("Grass", "", 0.085),
    "Leaves": ("Leaves", "", 0.09),
    "Gravel": ("Gravel", "", 0.1),
    "Stone": ("Rock", "", 0.095),
    "Tile": ("Tile", "", 0.09),
    "Wood": ("Wood", "", 0.1),
    "Metal": ("Metal", "MetalV1", 0.095),
    "Mud": ("Mud", "", 0.095),
    "Water": ("Water", "", 0.1),
}
# вид движения: папки, файлы, не больше штук, предельная длина
MOVES = {"": (("Walk",), "", 12, 0.62), "Run": (("Run",), "", 10, 0.46), "Jump": (("Jump", "Land"), "Start", 5, 0.4), "Land": (("Jump", "Land"), "Land", 6, 0.62)}


def loudness(x):
    y = sosfiltfilt(ear, x)
    return np.sqrt(np.mean(y[: int(0.24 * R)] ** 2))


def cut(path, longest):
    """Один шаг: от касания до тишины."""
    x, rate = sf.read(path, always_2d=True)
    assert rate == R, path
    x = sosfiltfilt(rumble, x.mean(1))
    e = np.sqrt(np.convolve(x**2, np.ones(240) / 240, "same"))
    a = max(0, np.where(e > e.max() * 0.07)[0][0] - int(0.004 * R))
    b = min(len(x), np.where(e > e.max() * 0.025)[0][-1] + int(0.1 * R), a + int(longest * R))
    x = x[a:b].copy()
    n = int(0.0015 * R)
    x[:n] *= np.linspace(0, 1, n)
    n = min(int(0.1 * R), len(x) // 3)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    return x


def limit(x):
    """Пики мягко прижимаются, остальное не меняется."""
    a = np.abs(x)
    return np.where(a > 0.7, np.sign(x) * (0.7 + 0.27 * np.tanh((a - 0.7) / 0.27)), x)


def collect(folder, only, move):
    folders, word, most, longest = MOVES[move]
    files = [f for m in folders for f in glob.glob(os.path.join(SRC, "Footsteps_" + folder, f"Footsteps_{folder}_{m}", "*.wav"))]
    if folder == "Water" and move == "Land":
        word, longest = "Light", 0.9
    elif folder == "Water":
        longest *= 1.35
    files = sorted(f for f in files if word in os.path.basename(f) and only in os.path.basename(f))
    clips = [cut(f, longest) for f in files]
    # слишком тихие и слишком громкие дубли выбиваются из ряда: берём ближайшие к середине
    level = np.array([20 * np.log10(loudness(c)) for c in clips])
    order = np.argsort(np.abs(level - np.median(level)))[:most] if clips else []
    return [(clips[i], level[i] - np.median(level)) for i in sorted(order)]


if __name__ == "__main__":
    track, table, at = [np.zeros(int(0.15 * R))], {}, int(0.15 * R)

    def add(name, clips, level):
        global at
        marks = []
        for x, off in clips:
            # живой разброс громкости остаётся, но вчетверо меньше записанного
            x = limit(x / loudness(x) * level * QUIET * 10 ** (off * 0.25 / 20))
            marks.append((at / R, (at + len(x)) / R))
            track.extend([x, np.zeros(int(GAP * R))])
            at += len(x) + int(GAP * R)
        if marks:
            table[name] = marks
        peaks = [np.abs(t).max() for t in track[len(track) - 2 * len(marks) :: 2]]
        print(name.ljust(12), len(marks), "пик до %.2f, прижато %d" % (max(peaks or [0]), sum(p > 0.72 for p in peaks)))

    for name, (folder, only, level) in KINDS.items():
        for move in MOVES:
            add(name + move, collect(folder, only, move), level * (1.1 if move in ("Run", "Land") else 1))
    add("Ladder", collect("Metal", "MetalV2", ""), 0.09)

    x = np.concatenate(track)
    print("длина", round(len(x) / R, 1))
    wav = os.path.join(tempfile.gettempdir(), "zone_steps.wav")
    sf.write(wav, x, R)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "7", os.path.join(ROOT, "art", "audio", "steps.ogg")], check=True)
    with open(os.path.join(ROOT, "ReplicatedStorage", "Zone", "Client", "StepSounds.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- Границы шагов в файле Clips.STEPS, секунды: ходьба, бег (…Run), толчок (…Jump) и приземление (…Land).\n-- Пишет scripts/audio/steps.py, руками не править.\nreturn {\n")
        for name, marks in table.items():
            f.write("\t%s = {\n%s\t},\n" % (name, "".join("\t\tNumberRange.new(%.3f, %.3f),\n" % m for m in marks)))
        f.write("} :: { [string]: { NumberRange } }\n")
