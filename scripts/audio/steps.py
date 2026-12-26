"""Шаги, прыжок, приземление и лестница по видам поверхности. Один файл, куски по поверхностям.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/steps.py -> art/audio/steps.ogg
Всё синтезировано, внешних записей нет. Границы кусков пишутся в Client/StepSounds.luau.
Шаг собран из удара пятки, переката на носок и того, что под подошвой: песок, трава, доска, железо, вода.
"""
import os
import subprocess
import tempfile

import numpy as np
import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
R = 44100
rng = np.random.default_rng(29)
LONG = 0.5
VARIANTS = 7


def t(sec):
    return np.arange(int(sec * R)) / R


def noise(sec, lo, hi, order=4):
    n = int(sec * R)
    f = np.fft.rfftfreq(n, 1 / R)
    spec = np.exp(2j * np.pi * rng.random(len(f))) / (1 + (lo / np.maximum(f, 1)) ** order) / (1 + (f / hi) ** order)
    x = np.fft.irfft(spec, n)
    return x / np.std(x) * 0.25


def put(x, at, y):
    i = int(max(at, 0) * R)
    y = y[: max(0, len(x) - i)]
    x[i : i + len(y)] += y


def thump(freq, decay, power):
    """Вес тела: короткий низкий удар с падающим тоном."""
    q = t(0.16)
    tone = np.sin(2 * np.pi * (freq * q + freq * 0.012 * (1 - np.exp(-q / 0.012))))
    return (tone * np.exp(-q / decay) + noise(0.16, 40, 260) * np.exp(-q / (decay * 0.7)) * 1.2) * np.minimum(q / 0.002, 1) * power


def press(sec, lo, hi, attack, power):
    """Подошва прижимает поверхность: шум с быстрым началом и мягким концом."""
    q = t(sec)
    shape = np.minimum(q / attack, 1) * np.exp(-np.maximum(q - attack, 0) / (sec * 0.24))
    rough = 0.6 + 0.4 * np.interp(q, np.linspace(0, sec, 40), rng.random(40))
    return noise(sec, lo, hi) * shape * rough * power


def grains(x, count, start, spread, lo, hi, short, power):
    """Песчинки и сухие стебли: россыпь крошечных щелчков, крупных мало, мелких много."""
    for _ in range(count):
        at = start + abs(rng.normal(0, spread))
        size = rng.pareto(2.2) + 0.25
        d = short * rng.uniform(0.5, 1.8)
        q = t(d * 7)
        f = lo * (hi / lo) ** rng.random()
        y = (np.sin(2 * np.pi * f * q + rng.random() * 6.28) * 0.6 + noise(d * 7, f * 0.6, f * 1.6) * 1.6) * np.exp(-q / d)
        put(x, at, y * min(size, 3) * power)


def modes(freqs, ring, power):
    """Гул доски или листа железа."""
    q = t(0.45)
    y = np.zeros(len(q))
    for i, f in enumerate(freqs):
        y += np.sin(2 * np.pi * f * rng.uniform(0.96, 1.04) * q + rng.random() * 6.28) * np.exp(-q / (ring / (1 + i * 0.45))) / (1 + i * 0.55)
    return y * np.minimum(q / 0.0015, 1) * power


def rustle(x, power):
    """Одежда и ремни, едва слышно."""
    for _ in range(3):
        put(x, rng.uniform(0.02, 0.26), press(0.09, 700, 4200, 0.03, power))


def roll():
    return rng.uniform(0.085, 0.125)  # от пятки до носка


def ground():
    x = np.zeros(int(LONG * R)); d = roll()
    put(x, 0.004, thump(82, 0.03, 0.6)); put(x, 0, press(0.13, 220, 1900, 0.006, 0.9)); put(x, d, press(0.16, 300, 2600, 0.03, 0.62)); put(x, d, thump(70, 0.02, 0.2))
    grains(x, 26, 0.004, 0.02, 900, 4200, 0.0011, 0.09); grains(x, 34, d, 0.045, 1100, 5000, 0.001, 0.075)
    return x


def grass():
    x = np.zeros(int(LONG * R)); d = roll()
    put(x, 0.004, thump(74, 0.028, 0.42)); put(x, 0, press(0.17, 900, 5200, 0.022, 0.55)); put(x, d - 0.02, press(0.22, 1300, 7200, 0.06, 0.6)); put(x, d, press(0.12, 200, 1200, 0.02, 0.3))
    grains(x, 22, 0.01, 0.04, 1800, 6500, 0.0014, 0.055); grains(x, 30, d, 0.06, 2000, 7500, 0.0012, 0.05)
    return x


def leaves():
    x = grass() * 0.6; d = roll()
    grains(x, 60, 0.005, 0.045, 1400, 7000, 0.002, 0.1); grains(x, 60, d, 0.07, 1700, 8000, 0.0018, 0.085)
    return x


def gravel():
    x = np.zeros(int(LONG * R)); d = roll()
    put(x, 0.004, thump(88, 0.024, 0.45)); put(x, 0, press(0.12, 700, 4200, 0.008, 0.4)); put(x, d, press(0.17, 900, 5200, 0.03, 0.4))
    grains(x, 70, 0.003, 0.03, 900, 5200, 0.0022, 0.16); grains(x, 95, d, 0.055, 1100, 6200, 0.0019, 0.14)
    return x


def stone():
    x = np.zeros(int(LONG * R)); d = roll()
    put(x, 0.002, thump(118, 0.016, 0.62)); put(x, 0, press(0.045, 700, 3600, 0.0012, 1.3)); put(x, 0.002, modes((410, 760, 1240), 0.012, 0.22))
    put(x, d, press(0.1, 900, 4600, 0.012, 0.4)); put(x, d, thump(100, 0.012, 0.22)); grains(x, 16, 0.004, 0.03, 2200, 7000, 0.0008, 0.06); grains(x, 26, d, 0.04, 2400, 8000, 0.0008, 0.055)
    return x


def wood():
    x = np.zeros(int(LONG * R)); d = roll(); base = rng.uniform(0.92, 1.1)
    put(x, 0.001, modes([f * base for f in (128, 214, 337, 520, 790)], 0.055, 0.5)); put(x, 0, press(0.05, 350, 2400, 0.0015, 0.9)); put(x, 0.002, thump(96, 0.03, 0.45))
    put(x, d, modes([f * base * 1.06 for f in (150, 262, 410, 640)], 0.035, 0.24)); put(x, d, press(0.08, 500, 3000, 0.01, 0.35))
    if rng.random() < 0.45:  # половица скрипнула
        q = t(0.2); f = rng.uniform(320, 520) * (1 + 0.25 * np.sin(np.pi * q / 0.2)); saw = np.sign(np.sin(2 * np.pi * np.cumsum(f) / R)) * (rng.random(len(q)) * 0.5 + 0.5)
        put(x, d + 0.02, np.convolve(saw, np.ones(14) / 14, "same") * np.sin(np.pi * q / 0.2) ** 2 * 0.07)
    return x


def metal():
    x = np.zeros(int(LONG * R)); d = roll(); base = rng.uniform(0.94, 1.08)
    put(x, 0.001, modes([f * base for f in (176, 402, 655, 1130, 1790, 2630)], 0.13, 0.42)); put(x, 0, press(0.03, 1200, 6500, 0.001, 1.1)); put(x, 0.002, thump(104, 0.022, 0.4))
    put(x, d, modes([f * base * 1.03 for f in (231, 540, 905, 1610)], 0.08, 0.2)); put(x, d, press(0.07, 1500, 6000, 0.006, 0.3))
    return x


def mud():
    x = np.zeros(int(LONG * R)); d = roll()
    put(x, 0.004, thump(66, 0.034, 0.5)); put(x, 0, press(0.16, 160, 1300, 0.014, 0.95))
    for at in (0.03, d + 0.03, d + 0.09):  # чавканье: пузырь растёт, тон идёт вверх
        q = t(rng.uniform(0.035, 0.07)); f0 = rng.uniform(180, 380); y = np.sin(2 * np.pi * (f0 * q + f0 * 4.5 * q**2 / q[-1] / 2)) * np.sin(np.pi * q / q[-1]) ** 1.5; put(x, at + rng.uniform(0, 0.02), y * 0.3)
    put(x, d + 0.02, press(0.15, 500, 2600, 0.05, 0.5)); grains(x, 16, d, 0.05, 600, 2400, 0.002, 0.07)
    return x


def water():
    x = np.zeros(int(LONG * R)); d = roll()
    put(x, 0.004, thump(72, 0.03, 0.4)); put(x, 0, press(0.3, 500, 6500, 0.012, 0.8)); put(x, d, press(0.3, 700, 7500, 0.05, 0.55))
    for _ in range(26):
        q = t(rng.uniform(0.008, 0.03)); f0 = rng.uniform(500, 2400); put(x, abs(rng.normal(0.06, 0.09)), np.sin(2 * np.pi * (f0 * q + f0 * 6 * q**2)) * np.exp(-q / 0.007) * rng.uniform(0.04, 0.2))
    return x


def ladder():
    x = np.zeros(int(LONG * R)); base = rng.uniform(0.92, 1.1)
    put(x, 0.001, modes([f * base for f in (290, 690, 1180, 1960)], 0.07, 0.3)); put(x, 0, press(0.03, 900, 5000, 0.001, 0.8)); put(x, 0.004, thump(92, 0.02, 0.3)); put(x, 0.1, press(0.12, 900, 4200, 0.04, 0.22))
    return x


KINDS = [("Ground", ground, 0.105), ("Grass", grass, 0.078), ("Leaves", leaves, 0.09), ("Gravel", gravel, 0.11), ("Stone", stone, 0.095), ("Wood", wood, 0.11), ("Metal", metal, 0.1), ("Mud", mud, 0.1), ("Water", water, 0.11), ("Ladder", ladder, 0.09)]
track, table, at = [], {}, 0.15
track.append(np.zeros(int(at * R)))
for name, make, level in KINDS:
    marks = []
    for _ in range(VARIANTS):
        y = make(); rustle(y, 0.05); fade = np.minimum(1, np.linspace(LONG / 0.08, 0, len(y))); y = y * fade
        loud = np.sqrt(np.mean(y[: int(0.25 * R)] ** 2)); y = np.tanh(y / loud * level * 1.15) * 0.95
        marks.append((at, at + LONG)); track += [y, np.zeros(int(0.08 * R))]; at = sum(len(k) for k in track) / R
    table[name] = marks
x = np.concatenate(track)
print("пик", round(np.abs(x).max(), 2), "длина", round(len(x) / R, 1))
os.makedirs(os.path.join(ROOT, "art", "audio"), exist_ok=True)
wav = os.path.join(tempfile.gettempdir(), "zone_steps.wav"); sf.write(wav, x, R)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", os.path.join(ROOT, "art", "audio", "steps.ogg")], check=True)
with open(os.path.join(ROOT, "ReplicatedStorage", "Zone", "Client", "StepSounds.luau"), "w", encoding="utf-8", newline="\n") as f:
    f.write("--!strict\n-- Границы шагов в файле Clips.STEPS, секунды. Пишет scripts/audio/steps.py, руками не править.\nreturn {\n")
    for name, marks in table.items():
        f.write("\t%s = { %s },\n" % (name, ", ".join("NumberRange.new(%.3f, %.3f)" % m for m in marks)))
    f.write("} :: { [string]: { NumberRange } }\n")
