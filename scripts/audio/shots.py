"""Выстрелы через глушитель: пистолет, пистолет-пулемёт, автомат, по три варианта.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/shots.py -> art/audio/shots.ogg
Всё синтезировано, внешних записей нет. Границы кусков пишутся в Client/ShotSounds.luau.
"""
import os
import subprocess
import tempfile

import numpy as np
import soundfile as sf

from handling import R, ROOT, clack, mix, noise, rng, t


def thump(f0, f1, decay, sec=0.3):
    """Глухой толчок газов в камерах."""
    q = t(sec)
    phase = 2 * np.pi * (f1 * q + (f0 - f1) * 0.02 * (1 - np.exp(-q / 0.02)))
    return np.sin(phase) * np.exp(-q / decay) * np.minimum(q / 0.0008, 1)


def puff(lo, hi, decay, sec=0.4):
    """Шипение газов: резкое начало, мягкий хвост."""
    q = t(sec)
    return noise(sec, lo, hi) * (np.exp(-q / decay) + 0.12 * np.exp(-q / (decay * 4))) * np.minimum(q / 0.0007, 1) * 4


def air(x, wet, decay, lowpass):
    """Слабый отклик открытого места."""
    n = int(0.45 * R)
    q = np.arange(n) / R
    tail = noise(0.45, 120, lowpass) * np.exp(-q / decay)
    tail[: int(0.012 * R)] = 0
    y = np.convolve(x, tail)[: len(x)]
    return x + y / (np.abs(y).max() + 1e-9) * wet * np.abs(x).max()


def shot(weapon):
    j = lambda a: a * rng.uniform(0.95, 1.05)
    if weapon == "pistol":
        x = mix(0.5, (0, thump(j(330), j(120), 0.022) * 0.85), (0, puff(500, j(3600), 0.016) * 0.75),
                (0.018, clack(j(1500), 0.4, 0.016) * 0.3), (0.058, clack(j(1120), 0.8, 0.02) * 0.34))
        return air(x, 0.1, 0.05, 1800)
    if weapon == "smg":
        x = mix(0.42, (0, thump(j(280), j(105), 0.024) * 0.9), (0, puff(400, j(3200), 0.018) * 0.75),
                (0.014, clack(j(980), 0.9, 0.018) * 0.36), (0.045, clack(j(760), 1.1, 0.02) * 0.4))
        return air(x, 0.1, 0.05, 1600)
    # автомат: патрон сверхзвуковой, щелчок пули глушитель не убирает
    x = mix(0.6, (0, thump(j(240), j(82), 0.034) * 1.1), (0, puff(260, j(2900), 0.026) * 0.9), (0.0015, puff(2600, 9000, 0.0045, 0.05) * 0.38),
            (0.02, clack(j(860), 1.0, 0.022) * 0.28), (0.062, clack(j(640), 1.3, 0.028) * 0.32))
    return air(x, 0.2, 0.09, 2200)


if __name__ == "__main__":
    parts, at, rows, pad = [], 0.0, [], np.zeros(int(0.15 * R))
    for weapon in ("pistol", "smg", "rifle"):
        row = []
        for _ in range(3):
            x = shot(weapon)
            x = np.tanh(x / np.abs(x).max() * 1.5) / np.tanh(1.5) * 0.9
            fade = int(0.05 * R)
            x[-fade:] *= np.linspace(1, 0, fade)
            row.append(f"NumberRange.new({at:.3f}, {at + len(x) / R:.3f})")
            parts += [x, pad]
            at += (len(x) + len(pad)) / R
        rows.append(f"\t{weapon} = {{ {', '.join(row)} }},")
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        sf.write(wav, np.concatenate(parts), R)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "7", os.path.join(ROOT, "art", "audio", "shots.ogg")], check=True)
    head = ["--!strict", "-- Создано scripts/audio/shots.py: куски файла shots.ogg в секундах, выстрелы через глушитель.", "local clips: { [string]: { NumberRange } } = {"]
    with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/ShotSounds.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(head + rows + ["}", "return clips", ""]))
    print(f"{at:.1f} с")
