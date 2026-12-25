"""Звуки аномалий: шесть фонов (зациклены без шва) и шесть срабатываний в одном файле.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/anomalies.py -> art/audio/anomalies.ogg
Всё синтезировано, внешних записей нет. Границы кусков печатаются, они же в Client/AnomalySounds.luau.
"""
import os
import subprocess
import tempfile

import numpy as np
import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
R = 44100
LOOP = 9.6
rng = np.random.default_rng(11)


def t(sec):
    return np.arange(int(sec * R)) / R


def noise(n, lo, hi, tilt=0.0):
    """Шум в полосе; спектр круговой, поэтому конец стыкуется с началом."""
    f = np.fft.rfftfreq(n, 1 / R)
    spec = np.exp(2j * np.pi * rng.random(len(f)))
    spec *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4) * np.maximum(f, 20) ** tilt
    x = np.fft.irfft(spec, n)
    return x / np.std(x) * 0.2


def add(x, at, y):
    """Вставить y; что вышло за конец, продолжается с начала."""
    i = (int(at * R) + np.arange(len(y))) % len(x)
    np.add.at(x, i, y)


def env(tt, attack, decay):
    return np.minimum(tt / attack, 1) * np.exp(-np.maximum(tt - attack, 0) / decay)


def slow(n, cycles, depth):
    """Плавные колебания громкости, целое число периодов на круг."""
    k = np.arange(n) / n * 2 * np.pi
    return 1 + depth * sum(np.sin(c * k + rng.random() * 6.28) for c in cycles) / len(cycles)


def zap(sec, power=1.0):
    q = t(sec)
    return power * noise(len(q), 900, 9000) * env(q, 0.001, sec / 4) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * rng.uniform(80, 160) * q)))


def blip(f0, sec, power):
    q = t(sec)
    f = f0 * (1 + 1.4 * q / sec)
    return power * np.sin(2 * np.pi * np.cumsum(f) / R) * env(q, 0.004, sec / 3)


def thump(f0, f1, sec, decay):
    q = t(sec)
    f = f1 + (f0 - f1) * np.exp(-q / 0.05)
    return np.sin(2 * np.pi * np.cumsum(f) / R) * env(q, 0.003, decay)


def hum(n, freqs):
    q = np.arange(n) / R
    # частоты кратны кругу
    return sum(a * np.sin(2 * np.pi * round(f * n / R) * R / n * q + p) for f, a, p in freqs)


N = int(LOOP * R)


def loop_fire():
    x = noise(N, 40, 260, -0.4) * slow(N, (2, 5, 9), 0.5) + 0.25 * noise(N, 400, 2500) * slow(N, (3, 7), 0.6)
    for _ in range(110):
        add(x, rng.uniform(0, LOOP), zap(rng.uniform(0.008, 0.03), rng.uniform(0.3, 1.5)))
    return x


def loop_arc():
    x = hum(N, [(100, 0.10, 0), (200, 0.07, 1), (300, 0.04, 2), (500, 0.025, 3), (700, 0.015, 1)]) * slow(N, (4, 11), 0.5)
    for _ in range(26):
        at = rng.uniform(0, LOOP)
        for k in range(rng.integers(1, 5)):
            add(x, at + k * rng.uniform(0.02, 0.06), zap(rng.uniform(0.03, 0.12), rng.uniform(0.4, 1.4)))
    return x


def loop_gravity():
    return noise(N, 35, 130, -0.3) * slow(N, (4, 8), 0.7) * 1.3 + 0.45 * noise(N, 180, 700) * slow(N, (8, 12), 0.9) + hum(N, [(43, 0.12, 0), (47, 0.10, 1)])


def loop_shock():
    q = np.arange(N) / R
    beat = (q % 2.4) / 2.4
    swell = np.exp(-(((beat - 0.12) / 0.09) ** 2)) + 0.4 * np.exp(-(((beat - 0.35) / 0.08) ** 2))
    return noise(N, 30, 110, -0.3) * swell * 2.2 + 0.25 * noise(N, 300, 1400) * swell * (0.6 + 0.4 * np.sin(2 * np.pi * 25 * q)) + 0.08 * noise(N, 200, 900)


def loop_acid():
    x = 0.16 * noise(N, 2500, 9000) * slow(N, (3, 8), 0.4) + 0.12 * noise(N, 150, 500)
    for _ in range(150):
        add(x, rng.uniform(0, LOOP), blip(rng.uniform(180, 900), rng.uniform(0.03, 0.12), rng.uniform(0.05, 0.4)))
    return x


def loop_psi():
    x = hum(N, [(55, 0.12, 0), (55.6, 0.12, 1), (82.4, 0.07, 2), (83.3, 0.07, 0), (116.5, 0.05, 1), (233.4, 0.02, 0), (234.6, 0.02, 2)])
    breath = noise(N, 500, 1700) * np.maximum(0, slow(N, (4, 7, 13), 1.6) - 0.9) * 0.5
    return x * slow(N, (3, 5), 0.4) + breath


def burst_fire():
    q = t(2.4)
    x = noise(len(q), 50, 900, -0.3) * env(q, 0.06, 0.55) * 3 + noise(len(q), 600, 5000) * env(q, 0.03, 0.3) * 1.2
    x[: int(0.8 * R)] += 0.8 * thump(90, 42, 0.8, 0.22)
    for _ in range(40):
        add(x, rng.uniform(0.1, 1.9), zap(rng.uniform(0.01, 0.03), rng.uniform(0.3, 1.2)))
    return x


def burst_arc():
    q = t(2.0)
    x = np.zeros(len(q))
    at = 0.0
    while at < 0.65:
        add(x, at, zap(rng.uniform(0.05, 0.16), rng.uniform(1.6, 3.2)))
        at += rng.uniform(0.02, 0.07)
    x += noise(len(q), 40, 300, -0.3) * env(q, 0.01, 0.45) * 1.6
    x[: R] += np.sign(np.sin(2 * np.pi * 100 * t(1))) * 0.18 * env(t(1), 0.01, 0.3)
    return x


def burst_gravity():
    q = t(2.4)
    n = int(0.45 * R)
    rise = np.linspace(0, 1, n)
    x = noise(len(q), 45, 500, -0.3) * 0
    x[:n] += np.sin(2 * np.pi * np.cumsum(38 + 130 * rise**2) / R) * rise**1.5 * 0.9 + noise(n, 300, 2600) * rise**2.5 * 1.8
    k = t(1.9)
    hit = thump(110, 34, 1.9, 0.4) * 1.3 + noise(len(k), 40, 700, -0.3) * env(k, 0.004, 0.4) * 3
    x[n : n + len(k)] += hit[: len(x) - n]
    for _ in range(26):
        add(x, rng.uniform(0.7, 1.8), zap(0.02, rng.uniform(0.2, 0.7)))
    return x


def burst_shock():
    q = t(1.8)
    return thump(150, 36, 1.8, 0.3) * 1.5 + noise(len(q), 60, 1500, -0.3) * env(q, 0.002, 0.22) * 3.4 + noise(len(q), 900, 5000) * env(q, 0.002, 0.35) * 0.7


def burst_acid():
    q = t(2.0)
    x = noise(len(q), 700, 5000) * env(q, 0.02, 0.25) * 2 + noise(len(q), 3000, 10000) * env(q, 0.1, 0.8) * 0.7
    for _ in range(60):
        add(x, min(1.8, rng.exponential(0.4)), blip(rng.uniform(200, 1100), rng.uniform(0.03, 0.1), rng.uniform(0.2, 0.7)))
    return x


def burst_psi():
    q = t(3.0)
    x = sum(np.sin(2 * np.pi * np.cumsum(f * (1 - 0.18 * q / 3)) / R) for f in (220, 233, 311, 466)) * 0.16 * env(q, 0.25, 0.8)
    x += noise(len(q), 600, 2400) * env(q, 0.3, 0.6) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * q)) * 1.6
    x[: int(1.5 * R)] += thump(70, 40, 1.5, 0.5) * 0.6
    return x


def level(x, rms):
    x = x - x.mean()
    loud = np.abs(x) > 0.05 * np.abs(x).max()
    return np.tanh(x / np.sqrt(np.mean(x[loud] ** 2)) * rms)


KINDS = ["Thermal", "Arc", "Gravity", "Shockwave", "Acid", "Psi"]
LOOPS = [loop_fire, loop_arc, loop_gravity, loop_shock, loop_acid, loop_psi]
BURSTS = [burst_fire, burst_arc, burst_gravity, burst_shock, burst_acid, burst_psi]

parts, at = [], 0.0
where = {}
pad = np.zeros(int(0.4 * R))
for kind, make in zip(KINDS, LOOPS):
    x = level(make(), 0.12)
    # вокруг круга лежит его же продолжение: сжатие не испортит стык
    lead = int(0.2 * R)
    parts += [x[-lead:], x, x[:lead], pad]
    where[kind] = [(at + 0.2, at + 0.2 + len(x) / R)]
    at += (len(x) + 2 * lead + len(pad)) / R
for kind, make in zip(KINDS, BURSTS):
    x = level(make(), 0.22)
    fade = int(0.15 * R)
    x[-fade:] *= np.linspace(1, 0, fade)
    parts += [x, pad]
    where[kind].append((at, at + len(x) / R))
    at += (len(x) + len(pad)) / R

os.makedirs(os.path.join(ROOT, "art", "audio"), exist_ok=True)
with tempfile.TemporaryDirectory() as tmp:
    wav = os.path.join(tmp, "x.wav")
    sf.write(wav, np.concatenate(parts), R)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", os.path.join(ROOT, "art", "audio", "anomalies.ogg")], check=True)
rows = ["--!strict", "-- Создано scripts/audio/anomalies.py: круг фона и срабатывание, секунды в файле anomalies.ogg.", "local clips: { [string]: { loop: NumberRange, burst: NumberRange } } = {"]
for kind, ((a, b), (c, d)) in where.items():
    rows.append(f"\t{kind} = {{ loop = NumberRange.new({a:.3f}, {b:.3f}), burst = NumberRange.new({c:.3f}, {d:.3f}) }},")
rows += ["}", "return clips", ""]
with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/AnomalySounds.luau"), "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(rows))
print(f"{at:.1f} с")
