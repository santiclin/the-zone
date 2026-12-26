"""Общие кирпичики синтеза для arsenal.py и battle.py: шум, удар металла, скольжение, ткань, сведение слоёв."""
import os

import numpy as np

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
