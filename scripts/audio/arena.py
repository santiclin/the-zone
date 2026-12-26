"""Арена: гонг и крики публики. Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/arena.py
-> art/audio/arena_gong.ogg, art/audio/arena_cheer.ogg. Публика говорит голосами бойцов из voices.py."""
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

from handling import R, mix, noise, rng, t
from voices import encode, say

SHOUTS = ["Да-а-а!", "Давай!", "Готов!", "Вот это да!", "Есть!", "Ого!", "Молодец, бродяга!", "Плати, проиграл!"]


def gong():
    """Обрубок рельса на цепи: удар и долгий негармоничный звон."""
    q = t(5)
    x = noise(5, 500, 6000) * np.exp(-q / 0.008) * 2
    for f, amp, d in ((196, 0.9, 2.1), (311, 0.6, 1.7), (523, 0.55, 1.3), (842, 0.4, 0.9), (1290, 0.28, 0.6), (1985, 0.2, 0.35), (3120, 0.12, 0.2)):
        for shift in (0, 0.7):  # близкие тона дают биение
            x += 0.5 * amp * np.sin(2 * np.pi * (f + shift) * q + rng.random() * 6) * np.exp(-q / d)
    return x


def hall(x, wet):
    n = int(R * 1.1)
    ir = sosfilt(butter(1, 2400, "low", fs=R, output="sos"), rng.standard_normal(n) * np.exp(-np.arange(n) / (R * 0.22)))
    ir /= np.sqrt((ir**2).sum())
    x = np.concatenate([x, np.zeros(n)])
    return x + wet * fftconvolve(x, ir)[: len(x)]


def finish(name, x):
    x = np.tanh(x / np.abs(x).max() * 1.4) * 0.8
    x[-3000:] *= np.linspace(1, 0, 3000)
    encode(name, x)


if __name__ == "__main__":
    finish("arena_gong", hall(gong(), 0.35))
    jobs = [(("denis", "dmitri")[i % 2], 0.86 + 0.05 * (i * 5 % 7), 0.9 + 0.04 * (i % 3), 0.7, 0.0) for i in range(24)]
    with ProcessPoolExecutor(4) as pool:
        cries = list(pool.map(say, jobs, [SHOUTS[i % len(SHOUTS)] for i in range(24)], range(24)))
    layers = [(float(rng.uniform(0, 1.9) if i < 16 else rng.uniform(1.6, 3.6)), y * rng.uniform(0.35, 1)) for i, y in enumerate(cries)]
    q = t(5.5)
    for _ in range(90):  # хлопки и топот по доскам
        at = rng.beta(1.6, 2.4) * 4.6
        layers.append((float(at), noise(0.09, 500, 3800) * np.exp(-t(0.09) / 0.012) * rng.uniform(0.3, 0.9)))
    roar = noise(5.5, 220, 1500) * np.minimum(q / 0.5, 1) * np.exp(-np.maximum(q - 1.8, 0) / 1.1) * 0.7
    finish("arena_cheer", hall(mix(5.5, (0, roar), *layers), 0.6))
