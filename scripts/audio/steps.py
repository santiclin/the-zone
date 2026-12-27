"""Шаги, прыжок, приземление и лестница по видам поверхности. Один файл, куски по поверхностям.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/steps.py -> art/audio/steps.ogg
Всё синтезировано, внешних записей нет. Границы кусков пишутся в Client/StepSounds.luau.
Шаг считается от нагрузки на стопу: пятка, перекат, носок, отрыв. Под нагрузкой грунт шуршит и хрустит:
это тысячи коротких всплесков шума, а не отдельные тоны. Ходьба и бег — разные наборы: на бегу стопа бьёт почти вся сразу.
"""
import os
import subprocess
import tempfile

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, sosfilt

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
R = 44100
rng = np.random.default_rng(41)
LONG = 0.52
N = int(LONG * R)
T = np.arange(N) / R


def band(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, min(hi, R * 0.45)], "band", fs=R, output="sos"), x)


def low(x, f, order=1):
    return sosfilt(butter(order, f, "low", fs=R, output="sos"), x)


def unit(x):
    return x / (np.std(x) + 1e-9)


def noise(lo, hi, tilt=0.5, n=N):
    """Шум с наклоном спектра: tilt 0.5 розовый, 1 бурый."""
    f = np.fft.rfftfreq(n, 1 / R)
    spec = np.exp(2j * np.pi * rng.random(len(f))) * np.maximum(f, 30) ** -tilt
    spec *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    return unit(np.fft.irfft(spec, n))


def bump(at, rise, fall, power=1.0):
    """Один толчок нагрузки: мягкое начало, долгий спад."""
    q = np.maximum(T - at, 0)
    return power * (1 - np.exp(-q / rise)) ** 2 * np.exp(-q / fall) * (T >= at)


class Step:
    """Нагрузка на стопу. heel и toe — моменты касания."""

    def __init__(self, run):
        self.run = run
        self.heel = 0.012
        self.toe = self.heel + (rng.uniform(0.03, 0.05) if run else rng.uniform(0.105, 0.15))
        self.off = self.toe + (rng.uniform(0.1, 0.13) if run else rng.uniform(0.15, 0.19))
        self.first = rng.uniform(0.85, 1.1)
        self.second = rng.uniform(0.8, 1.05) if run else rng.uniform(0.45, 0.75)

    def load(self, soft=1.0, drag=0.12):
        """Как быстро меняется нагрузка: от этого шумит грунт. soft > 1 — мягкая поверхность, касание растянуто."""
        y = bump(self.heel, 0.0025 * soft, 0.024 * soft, self.first)
        y += bump(self.toe, 0.006 * soft, 0.036 * soft, self.second)
        y += bump(self.toe + 0.02, 0.03, 0.07, drag)
        y += bump(self.off, 0.02, 0.035, drag * rng.uniform(0.5, 1.2))  # носок отрывается и чуть шаркает
        wobble = 1 + 0.35 * unit(low(rng.standard_normal(N), 45))
        return y * np.clip(wobble, 0.25, 2)

    def hits(self, a, b):
        """Моменты двух ударов для твёрдых поверхностей."""
        return [(self.heel, a * self.first), (self.toe, b * self.second)]


def weight(step, freq, power, soft=1.0):
    """Вес тела через подошву: глухой низкий шум без тона."""
    out = np.zeros(N)
    for at, p in step.hits(1.0, 0.55):
        f = freq * rng.uniform(0.88, 1.14)
        out += band(noise(25, f * 4, 0.9), f * 0.6, f * 2.1) * bump(at, 0.003 * soft, 0.026 * soft, p)
    return out * power * 0.72


def boot(step, power, bright=1.0):
    """Сама подошва: короткий кожаный шлепок в середине спектра."""
    out = np.zeros(N)
    for at, p in step.hits(1.0, 0.7):
        f = rng.uniform(230, 330) * bright
        out += (unit(band(rng.standard_normal(N), f * 0.7, f * 1.7)) + 0.5 * unit(band(rng.standard_normal(N), f * 2.4, f * 5))) * bump(at, 0.0012, 0.013, p)
    return out * power


def crumbs(env, rate, lo, hi, short, heavy, power, ring=0.0):
    """Зёрна под нагрузкой. rate — штук в секунду при полной нагрузке, heavy — насколько редки крупные."""
    out = np.zeros(N)
    kinds = 28
    chance = np.clip(env, 0, None) * rate / R / kinds
    for _ in range(kinds):
        spikes = (rng.random(N) < chance) * (rng.pareto(heavy, N) + 0.3).clip(0, 9) * rng.choice([-1, 1], N) * np.sqrt(np.clip(env, 0, None))
        f = lo * (hi / lo) ** rng.random()
        d = short * rng.uniform(0.5, 2.0) * (lo / f) ** 0.3
        n = max(int(d * 7 * R), 24)
        q = np.arange(n) / R
        grain = band(rng.standard_normal(n + 200), f * 0.62, f * 1.55, 1)[200:]
        if ring > 0:  # камешек звенит сам, но коротко
            grain = grain * (1 - ring) + ring * 1.6 * np.sin(2 * np.pi * f * q + rng.random() * 6.28)
        grain *= np.exp(-q / d) * np.minimum(q / 0.00015, 1)
        out += fftconvolve(spikes, grain / (np.sqrt(np.sum(grain**2)) + 1e-9))[:N]
    return out * power * 1.75


def modes(at, freqs, ring, touch, power):
    """Доска или лист железа. Удар подошвы мягкий, поэтому верхние тоны глуше: сила длится touch секунд."""
    q = np.arange(int(0.42 * R)) / R
    y = np.zeros(len(q))
    for f in freqs:
        f = f * rng.uniform(0.97, 1.03)
        y += np.sin(2 * np.pi * f * q + rng.random() * 6.28) * np.exp(-q / (ring * (freqs[0] / f) ** 0.6)) * rng.uniform(0.5, 1) * (freqs[0] / f) ** 0.2
    push = np.hanning(max(int(touch * R), 8))
    push = push + 0.25 * push * rng.standard_normal(len(push))
    y = fftconvolve(y, push / np.sum(np.abs(push)))
    out = np.zeros(N)
    i = int(at * R)
    y = y[: N - i]
    out[i : i + len(y)] = y
    return out * power


def cloth(power):
    """Куртка, ремень, рюкзак: тихий шорох вокруг шага."""
    env = bump(rng.uniform(0.0, 0.04), 0.03, 0.06) + bump(rng.uniform(0.16, 0.26), 0.04, 0.06, 0.7)
    return noise(450, 3200, 0.7) * env * np.clip(1 + 0.6 * unit(low(rng.standard_normal(N), 30)), 0, 2.5) * power


def space(x, room):
    """Отражение от земли под ногами и короткий рассеянный хвост. room 0 — поле, 1 — комната."""
    d = int(rng.uniform(0.0055, 0.0075) * R)
    y = x.copy()
    y[d:] += low(x, 2600)[:-d] * 0.22
    q = np.arange(int((0.07 + 0.16 * room) * R)) / R
    tail = low(rng.standard_normal(len(q)), 2400 + 900 * room) * np.exp(-q / (0.016 + 0.04 * room)) * np.minimum(q / 0.004, 1)
    return y + fftconvolve(x, tail / np.sqrt(np.sum(tail**2)))[:N] * (0.12 + 0.2 * room)


def ground(s):
    e = s.load(1.5, 0.1)
    return weight(s, 68, 1.0, 1.4) + boot(s, 0.22, 0.8) + noise(160, 2100, 0.55) * e * 0.6 + crumbs(e, 5200, 500, 3600, 0.0011, 2.6, 0.2), 0


def grass(s):
    e = s.load(2.6, 0.26)
    swish = noise(900, 5200, 0.45) * e * np.clip(1 + 0.5 * unit(low(rng.standard_normal(N), 90)), 0, 2.4)
    return weight(s, 62, 0.75, 1.8) + noise(160, 1100, 0.7) * s.load(1.8, 0.06) * 0.36 + swish * 0.42 + crumbs(e, 2600, 1100, 5200, 0.0016, 2.4, 0.13), 0


def leaves(s):
    e = s.load(2.2, 0.32)
    return weight(s, 62, 0.62, 1.8) + noise(160, 1200, 0.7) * s.load(1.8, 0.06) * 0.3 + noise(800, 5600, 0.4) * e * 0.24 + crumbs(e, 3000, 900, 6000, 0.0026, 1.75, 0.3), 0


def gravel(s):
    e = s.load(1.9, 0.26)
    return weight(s, 70, 0.7, 1.3) + noise(260, 2400, 0.5) * e * 0.3 + crumbs(e, 2300, 650, 4600, 0.0024, 1.9, 0.36, 0.35) + crumbs(e, 4200, 1500, 6500, 0.0009, 2.6, 0.12), 0


def stone(s):
    e = s.load(0.8, 0.1)
    x = weight(s, 92, 0.8, 0.7) + boot(s, 0.75, 1.15) + noise(450, 4600, 0.4) * e * 0.42 + crumbs(e, 2600, 1800, 7000, 0.0007, 2.4, 0.1)
    for at, p in s.hits(0.3, 0.16):
        x += modes(at, (168, 292, 455, 690), 0.012, 0.003, p)
    return x, 0.55


def wood(s):
    e = s.load(0.9, 0.08)
    base = rng.uniform(0.9, 1.12)
    x = weight(s, 84, 0.7, 0.9) + boot(s, 0.8) + noise(300, 3200, 0.5) * e * 0.42 + crumbs(e, 900, 1200, 4500, 0.0009, 2.4, 0.07)
    for at, p in s.hits(1.0, 0.5):
        x += modes(at, [f * base for f in (94, 137, 188, 251, 330, 428, 560, 735, 980)], 0.042, 0.0032, p * 0.8)
    if rng.random() < 0.3:  # половица скрипнула: трение рывками, а не свист
        q = np.cumsum(np.interp(T, [0, s.toe, s.toe + 0.2, LONG], [90, 90, 150, 150]) * (1 + 0.1 * unit(low(rng.standard_normal(N), 60)))) / R
        ticks = np.diff(np.floor(q), prepend=0) * rng.uniform(0.4, 1, N)
        x += unit(band(ticks, 420, 1500)) * bump(s.toe + 0.02, 0.05, 0.05) * 0.16
    return x, 0.8


def metal(s):
    e = s.load(0.8, 0.08)
    base = rng.uniform(0.93, 1.08)
    x = weight(s, 88, 0.6, 0.8) + boot(s, 0.8, 1.2) + noise(600, 5600, 0.35) * e * 0.45 + crumbs(e, 1500, 2000, 6500, 0.0008, 2.3, 0.08)
    for at, p in s.hits(1.0, 0.45):
        x += modes(at, [f * base for f in (131, 203, 318, 447, 612, 873, 1190, 1640, 2210, 2980)], 0.085, 0.0014, p * 0.62)
    return x, 0.7


def mud(s):
    e = s.load(2.4, 0.2)
    x = weight(s, 58, 0.95, 1.6) + noise(140, 1500, 0.6) * e * 0.62 + noise(700, 3000, 0.6) * s.load(3, 0.3) * 0.13
    suck = bump(s.off - 0.03, 0.035, 0.03)  # грязь отпускает подошву
    for f in (420, 760, 1250):
        x += unit(band(rng.standard_normal(N), f * 0.8, f * 1.3)) * suck * rng.uniform(0.05, 0.16)
    return x + bubbles(s, 16, 160, 620, 0.012, 0.2) + crumbs(e, 1300, 350, 2000, 0.0028, 2.2, 0.16), 0


def bubbles(s, count, lo, hi, length, power):
    out = np.zeros(N)
    for _ in range(count):
        at = rng.choice([s.heel, s.toe, s.off]) + abs(rng.normal(0, 0.05))
        d = length * rng.uniform(0.4, 1.6)
        q = np.arange(int(d * 5 * R)) / R
        f = lo * (hi / lo) ** rng.random()
        y = np.sin(2 * np.pi * (f * q + f * rng.uniform(1.5, 7) * q**2)) * np.exp(-q / d) * np.minimum(q / 0.0015, 1) * rng.uniform(0.2, 1) ** 2
        i = int(at * R)
        y = y[: max(0, N - i)]
        out[i : i + len(y)] += y
    return out * power


def water(s):
    e = s.load(3.0, 0.5) + bump(s.heel + 0.05, 0.03, 0.09, 0.4)
    x = weight(s, 60, 0.6, 1.8) + noise(260, 2400, 0.5) * e * 0.5 + noise(1500, 6500, 0.4) * e * 0.2
    return x + bubbles(s, 60, 380, 2400, 0.007, 0.3) + crumbs(e, 1500, 1200, 6000, 0.0022, 1.9, 0.14), 0


def ladder(s):
    x = noise(700, 5200, 0.4) * s.load(0.8, 0.2) * 0.4 + boot(s, 0.75, 1.25) + weight(s, 90, 0.4, 0.8)
    x += modes(s.heel, [f * rng.uniform(0.94, 1.06) for f in (236, 371, 588, 905, 1320, 1990)], 0.06, 0.0013, 0.55)
    return x + crumbs(s.load(1, 0.2), 700, 1500, 5000, 0.001, 2.2, 0.08), 0.6


KINDS = [("Ground", ground, 0.1), ("Grass", grass, 0.08), ("Leaves", leaves, 0.09), ("Gravel", gravel, 0.1), ("Stone", stone, 0.095), ("Wood", wood, 0.1), ("Metal", metal, 0.095), ("Mud", mud, 0.095), ("Water", water, 0.1), ("Ladder", ladder, 0.09)]
ear = butter(2, [170, 6500], "band", fs=R, output="sos")  # громкость сравнивается так, как её слышит ухо


def make(kind, run, level):
    s = Step(run)
    x, room = kind(s)
    x = space(x + cloth(0.05 if run else 0.032), room)
    x = low(sosfilt(butter(2, 38, "high", fs=R, output="sos"), x), 9800, 2)  # уши далеко от земли: самый верх глохнет
    edge = np.minimum(1, np.arange(N) / 60) * np.minimum(1, (LONG - T) / 0.07)
    x *= edge
    heard = sosfilt(ear, x)
    loud = np.sqrt(np.mean(heard[: int(0.24 * R)] ** 2))
    return np.tanh(x / loud * level * (1.08 if run else 1)) * 0.95


if __name__ == "__main__":
    track, table, at = [np.zeros(int(0.15 * R))], {}, 0.15
    for name, kind, level in KINDS:
        for run, count in ((False, 8), (True, 6)):
            if name == "Ladder" and run:
                continue
            marks = []
            for _ in range(count):
                marks.append((at, at + LONG))
                track += [make(kind, run, level), np.zeros(int(0.08 * R))]
                at = sum(len(k) for k in track) / R
            table[name + ("Run" if run else "")] = marks
    x = np.concatenate(track)
    print("пик", round(np.abs(x).max(), 2), "длина", round(len(x) / R, 1))
    os.makedirs(os.path.join(ROOT, "art", "audio"), exist_ok=True)
    wav = os.path.join(tempfile.gettempdir(), "zone_steps.wav")
    sf.write(wav, x, R)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", os.path.join(ROOT, "art", "audio", "steps.ogg")], check=True)
    with open(os.path.join(ROOT, "ReplicatedStorage", "Zone", "Client", "StepSounds.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("--!strict\n-- Границы шагов в файле Clips.STEPS, секунды: ходьба и бег (…Run) отдельно. Пишет scripts/audio/steps.py, руками не править.\nreturn {\n")
        for name, marks in table.items():
            f.write("\t%s = {\n%s\t},\n" % (name, "".join("\t\tNumberRange.new(%.3f, %.3f),\n" % m for m in marks)))
        f.write("} :: { [string]: { NumberRange } }\n")
