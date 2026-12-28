"""Общие кирпичики синтеза для finale.py и wishes.py: шум с полосой, огибающие, стекло, жаворонок, струна, протяжный аккорд.
Случайность одна на все: порядок вызовов задаёт результат."""
import numpy as np
R = 44100
rng = np.random.default_rng(2012)
TAU = 2 * np.pi
hz = lambda m: 440 * 2 ** ((m - 69) / 12)


def t(sec): return np.arange(int(sec * R)) / R


def noise(n, lo, hi, tilt=0.0):
    f = np.fft.rfftfreq(n, 1 / R); s = np.exp(2j * np.pi * rng.random(len(f)))
    s *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4) * np.maximum(f, 20) ** tilt
    x = np.fft.irfft(s, n); return x / x.std()


def env(q, a, d): return np.minimum(q / a, 1) * np.exp(-np.maximum(q - a, 0) / d)


def smooth(x, a, b):
    k = np.clip((x - a) / (b - a), 0, 1); return k * k * (3 - 2 * k)


def add(x, at, y, g=1.0):
    i = int(at * R); m = min(len(y), len(x) - i)
    if m > 0: x[i:i + m] += y[:m] * g


def norm(x, peak): return x / np.abs(x).max() * peak


def shard(f, sec):
    """Осколок стекла: несколько неродственных высоких призвуков."""
    q = t(sec); y = np.zeros(len(q))
    for k in (1, 1.51, 2.32, 3.17, 4.6):
        y += rng.uniform(.3, 1) / k * np.sin(TAU * f * k * rng.uniform(.98, 1.02) * q + rng.uniform(0, 6)) * np.exp(-q / (sec * .22 / k ** .6))
    return y * np.minimum(q / .0008, 1)


def lark(sec):   # жаворонок: быстрые трели
    y = np.zeros(int(sec * R)); at = 0
    while at < sec - .25:
        d = rng.uniform(.04, .11); z = t(d); f0, f1 = rng.uniform(2600, 5200, 2); reps = rng.integers(2, 7)
        for _ in range(reps):
            if at > sec - .25: break
            i = int(at * R); w = np.sin(TAU * np.cumsum(f0 + (f1 - f0) * z / d + 160 * np.sin(TAU * 34 * z)) / R) * np.sin(np.pi * z / d) ** 1.5; y[i:i + len(w)] += w; at += d * 1.15
        at += rng.uniform(.02, .12)
    return y * np.sin(np.pi * np.arange(len(y)) / len(y)) ** .5


def pluck(m, sec, bright):   # своя струна: Карплус — Стронг, высота доведена передискретизацией
    f = hz(m); N = int(R / f); total = int(R * sec); s = rng.uniform(-1, 1, N + 1)
    for _ in range(int(6 - 5 * bright)): s = (s + np.roll(s, 1)) / 2
    s = s - np.roll(s, int(N * .2)) * .7; y = np.zeros(total + N + 2); y[:N + 1] = s; i = N + 1
    while i < len(y):
        m_ = min(N, len(y) - i); y[i:i + m_] = .9972 * (.52 * y[i - N:i - N + m_] + .48 * y[i - N - 1:i - N - 1 + m_]); i += m_
    y = np.interp(np.arange(total) * f / (R / (N + .48)), np.arange(total), y[:total], right=0)
    return y * smooth(np.arange(total) / R, 0, .002) * smooth(sec - np.arange(total) / R, 0, .4)


def pad(notes, sec):
    z = t(sec); y = np.zeros(len(z))
    for m in notes:
        for det in (-.12, .0, .13):
            for h, g in ((1, 1), (2, .4), (3, .16), (4, .06)): y += g * np.sin(TAU * hz(m + det * .4) * h * z + rng.uniform(0, 6.28))
    return y * smooth(z, 0, sec * .35) * smooth(sec - z, 0, sec * .4)
