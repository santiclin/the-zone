"""Тема бункера Якова: перебор гитары, гул, помехи приёмника, слабая морзянка. Своя музыка, без чужих записей.
Запуск: <python Blender> scripts/audio/bunker_theme.py art/audio/bunker_theme.wav"""
import sys, wave
import numpy as np

SR = 44100
BPM = 63.0
BEAT = 60 / BPM
BARS = 32
N = int(SR * BEAT * 4 * BARS)
rng = np.random.default_rng(86)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)


def spectrum(x, gain):  # фильтр по кругу: конец петли переходит в начало
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * gain(f), len(x))


def band(lo, hi, k=2):
    return lambda f: 1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * k)) / np.sqrt(1 + (f / hi) ** (2 * k))


def pluck(freq, seconds, bright, decay):
    """Струна Карплуса — Стронга, расчёт периодами."""
    p = SR / freq
    n = int(p)
    total = int(SR * seconds)
    seed = rng.uniform(-1, 1, n + 1)
    for _ in range(int(6 - 5 * bright)):
        seed = (seed + np.roll(seed, 1)) / 2
    pick = int(n * 0.17)  # щипок у подставки
    seed = seed - np.roll(seed, pick) * 0.8
    out = np.zeros(total + n + 2)
    out[: n + 1] = seed
    i = n + 1
    while i < len(out):
        m = min(n, len(out) - i)
        out[i : i + m] = decay * (0.52 * out[i - n : i - n + m] + 0.48 * out[i - n - 1 : i - n - 1 + m])
        i += m
    out = out[:total]
    # целый период даёт фальшь: доводим высоту передискретизацией
    real = SR / (n + 0.48)
    pos = np.arange(total) * freq / real
    out = np.interp(pos, np.arange(total), out, right=0)
    a = int(SR * 0.002)
    out[:a] *= np.linspace(0, 1, a)
    f = int(SR * 0.25)
    out[-f:] *= np.linspace(1, 0, f)
    return out


def put(track, at, sound, gain):
    idx = (int(at * SR) + np.arange(len(sound))) % N
    np.add.at(track, idx, sound * gain)


# Ми минор, спуск баса. Бас, затем голоса аккорда.
CHORDS = {
    "Em": (40, [52, 55, 59, 64]), "D": (38, [54, 57, 62, 66]), "C": (36, [52, 55, 60, 64]), "B": (35, [51, 54, 59, 63]),
    "Am": (33, [52, 57, 60, 64]), "Em9": (40, [55, 59, 66, 67]), "Cmaj": (36, [55, 59, 64, 67]), "Fs": (42, [57, 60, 64, 66]),
}
FORM = ["Em", "Em9", "C", "C", "Am", "Am", "B", "B", "Em", "D", "Cmaj", "C", "Am", "Fs", "B", "B"]
FORM = FORM + ["Em", "Em9", "Cmaj", "C", "Am", "Am", "Em", "D", "Cmaj", "Cmaj", "Am", "Fs", "B", "B", "Em", "Em9"]
PATTERN = [(0, -1), (0.5, 1), (1, 2), (1.5, 3), (2, 0), (2.5, 2), (3, 3), (3.5, 1)]
# Мелодия второй половины: (такт, доля, нота, длина)
TUNE = [(16, 0, 71, 3), (17, 1, 67, 2), (17, 3, 66, 1), (18, 0, 64, 4), (20, 0, 69, 2), (20, 2.5, 72, 1.5), (21, 1, 71, 3), (22, 0, 67, 3),
        (23, 1, 66, 1.5), (23, 3, 62, 1), (24, 0, 64, 5), (26, 0, 60, 2), (26, 2, 64, 2), (27, 0, 66, 3), (28, 0, 63, 4), (29, 1, 66, 1), (29, 2.5, 69, 1.5),
        (30, 0, 67, 3), (31, 0, 64, 4)]

guitar = np.zeros(N)
for bar, name in enumerate(FORM):
    bass, voices = CHORDS[name]
    sparse = bar in (6, 7, 14, 15, 30, 31)
    for k, (beat, v) in enumerate(PATTERN):
        if sparse and k in (3, 5, 7):
            continue
        if v >= 0 and rng.random() < 0.07:
            continue
        note = bass if v < 0 else voices[v]
        t = (bar * 4 + beat) * BEAT + rng.normal(0, 0.009) + (0.02 if k % 2 else 0)
        loud = (0.9 if v < 0 else 0.55) * rng.uniform(0.78, 1.05)
        put(guitar, t, pluck(hz(note) * 2 ** (rng.normal(0, 2.5) / 1200), 4.2 if v < 0 else 3.0, 0.25 if v < 0 else 0.45, 0.9965 if v < 0 else 0.995), loud)
for bar, beat, note, length in TUNE:
    s = pluck(hz(note), length * BEAT + 1.2, 0.7, 0.9975)
    put(guitar, (bar * 4 + beat) * BEAT + rng.normal(0, 0.012), s, 0.62)
guitar = spectrum(guitar, band(75, 3400))

# эхо комнаты: шум с затуханием, правый и левый каналы разные
def room(x, seconds, seed):
    r = np.random.default_rng(seed)
    n = int(SR * seconds)
    ir = np.zeros(N)
    ir[:n] = r.normal(0, 1, n) * np.exp(-np.arange(n) / SR * 6.9 / seconds)
    ir[: int(SR * 0.012)] = 0
    wet = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir), N)
    return spectrum(wet / np.sqrt(np.sum(ir ** 2)), band(160, 2300))

t = np.arange(N) / SR
def cyc(per_loop, phase=0.0):  # медленные колебания с целым числом периодов в петле
    return np.sin(2 * np.pi * per_loop * np.arange(N) / N + phase)

def tone(freq):  # целое число периодов, чтобы шов не щёлкал
    return np.round(freq * N / SR)

drone = np.zeros(N)
for m, g in ((28, 1.0), (40, 0.55), (47, 0.22)):
    for det in (-0.35, 0.0, 0.42):
        c = tone(hz(m) + det)
        for h in range(1, 7):
            drone += g / h ** 1.5 * np.sin(2 * np.pi * c * h * np.arange(N) / N + h * 1.3 + det * 9)
drone = spectrum(drone, band(30, 260)) * (0.75 + 0.25 * cyc(5)) * (0.85 + 0.15 * cyc(13, 2))

wind = spectrum(rng.normal(0, 1, N), band(120, 420, 3)) * (0.5 + 0.5 * cyc(3, 1)) ** 2
hiss = spectrum(rng.normal(0, 1, N), band(1800, 5200, 1)) * (0.7 + 0.3 * cyc(7, 0.5))
crackle = np.zeros(N)
for at in rng.uniform(0, N, 520).astype(int):
    n = rng.integers(20, 160)
    crackle[np.arange(at, at + n) % N] += rng.normal(0, 1, n) * np.exp(-np.arange(n) / 25) * rng.exponential(0.5)
crackle = spectrum(crackle, band(700, 5000, 1))

# «тихий сигнал»: далёкая морзянка, буквы Я-К-О-В
MORSE = ".-.- -.- --- .--"
beeps = np.zeros(N)
for start in (13.5, 29.2):
    at = start * 4 * BEAT
    for ch in MORSE:
        if ch == " ":
            at += 0.24
            continue
        d = 0.075 if ch == "." else 0.225
        n = int(SR * d)
        s = np.sin(2 * np.pi * 642 * np.arange(n) / SR) * np.minimum(1, np.minimum(np.arange(n), n - np.arange(n)) / 220)
        put(beeps, at, s, 1)
        at += d + 0.075

norm = lambda x: x / np.sqrt(np.mean(x ** 2))
guitar, drone, wind, hiss, crackle = map(norm, (guitar, drone, wind, hiss, crackle))
dry = guitar + 0.05 * beeps
left = dry + 0.42 * norm(room(dry, 2.6, 1)) + 0.40 * drone + 0.10 * wind + 0.022 * hiss + 0.05 * crackle
right = dry + 0.42 * norm(room(dry, 2.6, 2)) + 0.40 * drone + 0.10 * np.roll(wind, SR) + 0.022 * np.roll(hiss, 999) + 0.05 * crackle

# плёнка: плавающая скорость и мягкое насыщение
wow = 0.0011 * SR * (cyc(38) + 0.35 * cyc(301, 1))
pos = (np.arange(N) + wow) % N
mix = np.stack([np.interp(pos, np.arange(N + 1), np.append(c, c[0])) for c in (left, right)])
mix = np.tanh(mix / np.sqrt(np.mean(mix ** 2)) * 0.34) / 0.34
mix = np.stack([spectrum(c, band(42, 6500, 2)) for c in mix])
mix *= 10 ** (-19 / 20) / np.sqrt(np.mean(mix ** 2))
peak = np.abs(mix).max()
print("сек", round(N / SR, 1), "пик", round(float(peak), 3), "шов", float(np.abs(mix[:, 0] - mix[:, -1]).max()))
if peak > 0.95:
    mix *= 0.95 / peak
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix.T * 32767).astype("<i2").tobytes())
