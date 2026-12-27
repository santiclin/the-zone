"""Старый настольный вентилятор: гул мотора, шелест лопастей, редкое биение оси. Петля без шва, моно.
python scripts/audio/fan.py  ->  art/audio/fan.ogg (нужны numpy и ffmpeg)"""
import os, subprocess, wave
import numpy as np
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR, SEC = 44100, 12
N = SR * SEC
t = np.arange(N) / SR
rng = np.random.default_rng(12)
TAU = 2 * np.pi


def band(shape):
    """Шум с заданной огибающей спектра; из-за обратного БПФ концы петли сходятся."""
    f = np.fft.rfftfreq(N, 1 / SR)
    s = np.fft.irfft(shape(np.maximum(f, 1)) * np.exp(1j * rng.uniform(0, TAU, f.size)), N)
    return s / s.std()


def hump(c, w): return lambda f: np.exp(-(np.log2(f / c) / w) ** 2)


# все частоты кратны 1/SEC, поэтому петля замкнута
turn = 17.0                       # оборотов в секунду
wobble = 1 + .10 * np.sin(TAU * t * 2 / SEC) + .06 * np.sin(TAU * t * 5 / SEC + 1)
blade = .5 + .5 * np.sin(TAU * turn * 4 * t + .6 * np.sin(TAU * t / SEC * 3))
air = band(hump(420, 1.25)) * (.72 + .28 * blade) + .35 * band(hump(1700, .9)) * (.6 + .4 * blade)
motor = sum(a * np.sin(TAU * f * t + p) for f, a, p in ((50, .5, 0), (100, 1, .4), (150, .22, 1.1), (200, .42, 2), (300, .2, .3), (400, .1, 1.7)))
whirr = sum(a * np.sin(TAU * turn * k * t + k) for k, a in ((4, .5), (8, .22), (12, .1)))
tick = np.zeros(N)                # ось чуть бьёт: раз в оборот, то громче, то тише
for i in range(int(turn * SEC)):
    p, n = int(i / turn * SR), 700
    k = np.arange(n); g = .5 + .5 * np.sin(TAU * i / (turn * SEC) * 7)
    tick[(p + k) % N] += np.exp(-k / 90) * np.sin(TAU * 1150 * k / SR) * g * rng.uniform(.6, 1)
mix = (.62 * air + .34 * motor + .30 * whirr) * wobble + .16 * tick
f = np.fft.rfftfreq(N, 1 / SR); mix = np.fft.irfft(np.fft.rfft(mix) * (f / (f + 45)) / (1 + (f / 5200) ** 4), N)
mix = mix / np.abs(mix).max() * .7
out = os.path.join(ROOT, "art", "audio", "fan")
with wave.open(out + ".wav", "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix * 32767).astype("<i2").tobytes())
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", out + ".wav", "-c:a", "libvorbis", "-q:a", "5", out + ".ogg"], check=True)
os.remove(out + ".wav")
print("rms", mix.std(), "шов", abs(mix[0] - mix[-1]), "шаг", np.abs(np.diff(mix)).max())
