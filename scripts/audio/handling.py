"""Звуки обращения с оружием: магазин, затвор, патроны, взмах. Один файл, куски по именам событий из ViewClips.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/handling.py -> art/audio/handling.ogg
Всё синтезировано, внешних записей нет. Границы кусков пишутся в Client/HandlingSounds.luau.
"""
import os
import subprocess
import tempfile

import numpy as np
import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
R = 44100
rng = np.random.default_rng(5)


def t(sec):
    return np.arange(int(sec * R)) / R


def noise(sec, lo, hi):
    n = int(sec * R)
    f = np.fft.rfftfreq(n, 1 / R)
    spec = np.exp(2j * np.pi * rng.random(len(f))) / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    x = np.fft.irfft(spec, n)
    return x / np.std(x) * 0.25


def clack(base, weight=1.0, ring=0.03, sec=0.22):
    """Удар металла о металл: короткий шум и несколько негармоничных затухающих тонов."""
    q = t(sec)
    x = noise(sec, 900, 7000) * np.exp(-q / 0.006) * 1.6
    for ratio, amp in ((1, 0.5), (1.47, 0.42), (2.09, 0.33), (2.76, 0.25), (3.9, 0.16), (5.3, 0.1)):
        x += amp * np.sin(2 * np.pi * base * ratio * rng.uniform(0.98, 1.02) * q + rng.random() * 6.28) * np.exp(-q / (ring / ratio**0.5))
    x += weight * 0.7 * np.sin(2 * np.pi * (150 * q + 1.5 * (1 - np.exp(-q / 0.01)))) * np.exp(-q / 0.022)
    return x * np.minimum(q / 0.0006, 1)


def scrape(sec, lo, hi, power=0.5):
    """Скольжение: шум с мелкой дрожью."""
    q = t(sec)
    shape = np.sin(np.pi * np.clip(q / sec, 0, 1)) ** 0.6
    grain = 0.65 + 0.35 * np.interp(q, np.linspace(0, sec, 60), rng.random(60))
    return noise(sec, lo, hi) * shape * grain * power


def cloth(sec, power=0.35):
    q = t(sec)
    puffs = sum(np.exp(-(((q - rng.uniform(0.15, 0.85) * sec) / rng.uniform(0.02, 0.06)) ** 2)) for _ in range(5))
    return noise(sec, 300, 3200) * puffs * power


def mix(sec, *layers):
    x = np.zeros(int(sec * R))
    for at, y in layers:
        i = int(at * R)
        y = y[: len(x) - i]
        x[i : i + len(y)] += y
    return x


def shell(base):
    return clack(base, 0.0, 0.06, 0.3) * 0.5


SOUNDS = {
    "magOut": mix(0.42, (0, clack(1500, 0.4, 0.018) * 0.7), (0.05, scrape(0.2, 700, 4200, 0.55)), (0.1, cloth(0.3))),
    "magIn": mix(0.42, (0, scrape(0.09, 700, 4000, 0.5)), (0.075, clack(820, 1.3, 0.03)), (0.115, clack(1900, 0.3, 0.015) * 0.6)),
    "rack": mix(0.5, (0, scrape(0.1, 900, 5200, 0.7)), (0.09, clack(980, 0.8, 0.025) * 0.8), (0.16, scrape(0.06, 900, 5200, 0.6)), (0.205, clack(720, 1.4, 0.04) * 1.15)),
    "slide": mix(0.35, (0, scrape(0.045, 1200, 6500, 0.6)), (0.035, clack(1250, 1.0, 0.03))),
    "open": mix(0.45, (0, clack(1350, 0.5, 0.02) * 0.7), (0.06, scrape(0.14, 400, 2600, 0.5)), (0.19, clack(520, 1.2, 0.035) * 0.8)),
    "shellsOut": mix(0.75, (0, scrape(0.07, 900, 4500, 0.4)), (0.05, shell(1700)), (0.33, shell(2100)), (0.41, shell(1850)), (0.52, shell(2300) * 0.5)),
    "shellsIn": mix(0.4, (0, scrape(0.09, 600, 3600, 0.45)), (0.07, clack(900, 0.7, 0.014) * 0.55), (0.14, clack(1050, 0.7, 0.014) * 0.6)),
    "close": mix(0.45, (0, scrape(0.05, 400, 2600, 0.4)), (0.04, clack(430, 1.9, 0.05) * 1.25), (0.065, clack(1500, 0.4, 0.02) * 0.6)),
    "draw": mix(0.55, (0, cloth(0.45, 0.5)), (0.3, clack(1300, 0.4, 0.014) * 0.28), (0.37, clack(900, 0.5, 0.014) * 0.22)),
    "swing": mix(0.32, (0, scrape(0.3, 350, 1900, 0.8)), (0.02, cloth(0.25, 0.25))),
}

if __name__ == "__main__":
    parts, at, rows = [], 0.0, []
    pad = np.zeros(int(0.15 * R))
    for name, x in SOUNDS.items():
        x = x / np.abs(x).max() * (0.5 if name in ("draw", "swing", "shellsOut") else 0.85)
        fade = int(0.03 * R)
        x[-fade:] *= np.linspace(1, 0, fade)
        parts += [x, pad]
        rows.append(f"\t{name} = NumberRange.new({at:.3f}, {at + len(x) / R:.3f}),")
        if name == "open":
            dry = at  # осечка: первый щелчок этого же куска
        at += (len(x) + len(pad)) / R
    rows.append(f"\tdry = NumberRange.new({dry:.3f}, {dry + 0.06:.3f}),")

    os.makedirs(os.path.join(ROOT, "art", "audio"), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        sf.write(wav, np.concatenate(parts), R)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", os.path.join(ROOT, "art", "audio", "handling.ogg")], check=True)
    head = ["--!strict", "-- Создано scripts/audio/handling.py: куски файла handling.ogg в секундах.", "local clips: { [string]: NumberRange } = {"]
    with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/HandlingSounds.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(head + rows + ["}", "return clips", ""]))
    print(f"{at:.1f} с")
