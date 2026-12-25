"""Чужая стрельба: дальние раскаты, свист пуль, дальний взрыв, радиоперехват. Один файл, куски по именам.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/battle.py -> art/audio/battle.ogg
Всё синтезировано; голоса в эфире — обрывки своих же озвученных реплик (voices.py) через «рацию».
Границы кусков пишутся в Client/BattleSounds.luau.
"""
import os
import re
import subprocess
import tempfile

import numpy as np
import soundfile as sf

from handling import R, ROOT, mix, noise, rng, t


def fade(x, a=0.002, b=0.08):
    q = np.arange(len(x)) / R
    return x * np.minimum(q / a, 1) * np.minimum((len(x) / R - q) / b, 1)


def far(kind):
    """Выстрел издалека: верха съедены воздухом, раскат возвращается от леса несколькими отражениями."""
    low, body, tail, crack = {"pistol": (105, 620, 0.35, 0.30), "rifle": (70, 520, 0.6, 0.38), "shotgun": (52, 380, 0.7, 0.12)}[kind]
    q = t(0.3)
    hit = np.sin(2 * np.pi * (low * q + low * 0.02 * (1 - np.exp(-q / 0.02)))) * np.exp(-q / 0.05) * np.minimum(q / 0.003, 1)
    layers = [(0, hit * 0.8), (0, noise(0.3, 60, body) * np.exp(-q / 0.04) * np.minimum(q / 0.002, 1) * 3.2), (0, noise(0.06, 700, 2400) * np.exp(-t(0.06) / 0.01) * crack * 3)]
    at = 0.0
    for i in range(7):  # отражения реже, глуше и длиннее
        at += rng.uniform(0.05, 0.15)
        d = 0.09 + 0.05 * i
        n = min(1.7 - at, d * 5)
        if n > 0.1:
            y = noise(n, 50, body * 0.8 ** (i + 1) + 90)
            z = t(n)[: len(y)]
            layers.append((at, y * np.exp(-z / d) * np.minimum(z / 0.02, 1) * tail * 1.5 * 0.72**i))
    return fade(mix(1.7, *layers), b=0.4)


def whiz():
    """Пуля мимо уха: щелчок ударной волны и короткий воющий след."""
    n = 0.34
    q = t(n)
    crack = noise(0.03, 1800, 12000) * np.exp(-t(0.03) / 0.003) * 4
    pitch = rng.uniform(2600, 3600) * np.exp(-q / rng.uniform(0.18, 0.3))
    wail = np.sin(2 * np.pi * np.cumsum(pitch) / R + 1.6 * np.sin(2 * np.pi * 95 * q)) * 0.16
    hiss = noise(n, 1200, 6500) * 1.1
    return fade(mix(n, (0, crack * rng.uniform(0.6, 1)), (0.002, (wail + hiss) * np.exp(-q / 0.07))), 0.0005)


def far_boom():
    q = t(2.2)
    low = np.sin(2 * np.pi * (34 * q + 1.1 * (1 - np.exp(-q / 0.06)))) * np.exp(-q / 0.28)
    roll = noise(2.2, 30, 260) * (np.exp(-q / 0.12) + 0.35 * np.exp(-q / 0.6)) * 3
    return fade((low + roll) * np.minimum(q / 0.004, 1), b=0.6)


def radio(clips):
    """Эфир: щелчок тангенты, узкая полоса, хрип, помехи поверх чужих голосов."""
    parts = []
    for x in clips:
        spec = np.fft.rfft(x)
        f = np.fft.rfftfreq(len(x), 1 / R)
        y = np.fft.irfft(spec / (1 + (520 / np.maximum(f, 1)) ** 6) / (1 + (f / 2300) ** 8), len(x))
        parts += [np.tanh(y / (np.abs(y).max() + 1e-9) * 5) * 0.4, np.zeros(int(0.12 * R))]
    talk = np.concatenate(parts)
    sec = len(talk) / R + 0.5
    q = t(sec)
    gate = np.interp(q, np.linspace(0, sec, int(sec * 14)), (rng.random(int(sec * 14)) > 0.16).astype(float))
    static = noise(sec, 500, 2600) * (0.14 + 0.3 * (1 - gate))
    voice = np.zeros(len(q))
    i = int(0.18 * R)
    voice[i : i + len(talk)] = talk[: len(q) - i]
    x = static + voice * (0.25 + 0.75 * gate)
    for at in (0.0, sec - 0.16):  # тангента
        i = int(at * R)
        s = noise(0.14, 700, 3200) * np.exp(-t(0.14) / 0.045) * 1.7
        x[i : i + len(s)] += s[: len(x) - i]
    return fade(x, 0.002, 0.03)


def barks():
    text = open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/VoiceLines.luau"), encoding="utf-8").read()
    text = text[text.index("local barks") :]
    out = {}
    for kind in ("alert", "fight"):
        block = text[text.index(f"\t{kind} = {{") :]
        block = block[: block.index("\n\t},")]
        out[kind] = [(m[0], float(m[1]), float(m[2])) for m in re.findall(r'file = "(\w+)", from = ([\d.]+), to = ([\d.]+)', block)]
    return out


def load(clip):
    x, rate = sf.read(os.path.join(ROOT, "art", "audio", clip[0] + ".ogg"))
    x = x if x.ndim == 1 else x.mean(1)
    x = x[int(clip[1] * rate) : int(clip[2] * rate)]
    return np.interp(np.arange(0, len(x) / rate, 1 / R), np.arange(len(x)) / rate, x)


if __name__ == "__main__":
    lines = barks()
    pick = lambda kind, i: load(lines[kind][i % len(lines[kind])])
    clips = {
        "pistol": [far("pistol") for _ in range(2)],
        "rifle": [far("rifle") for _ in range(3)],
        "shotgun": [far("shotgun") for _ in range(2)],
        "whiz": [whiz() for _ in range(5)],
        "boom": [far_boom()],
        "radio": [radio([pick("alert", i), pick("fight", i * 3 + 1)]) for i in range(3)],
    }
    parts, at, rows, pad = [], 0.0, [], np.zeros(int(0.15 * R))
    for name, items in clips.items():
        row = []
        for x in items:
            x = x / np.abs(x).max() * 0.9
            row.append(f"NumberRange.new({at:.3f}, {at + len(x) / R:.3f})")
            parts += [x, pad]
            at += (len(x) + len(pad)) / R
        rows.append(f"\t{name} = {{ {', '.join(row)} }},")
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        sf.write(wav, np.concatenate(parts), R)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", os.path.join(ROOT, "art", "audio", "battle.ogg")], check=True)
    head = ["--!strict", "-- Создано scripts/audio/battle.py: куски файла battle.ogg в секундах.", "local clips: { [string]: { NumberRange } } = {"]
    with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/BattleSounds.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(head + rows + ["}", "return clips", ""]))
