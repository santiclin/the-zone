"""Звуки финала. finale.ogg: порталы и капсулы кусками, meadow.ogg: луг с музыкой для последней сцены (стерео).
Запуск: .tools/voice/env/Scripts/python.exe -X utf8 scripts/audio/finale.py -> art/audio/finale.ogg, art/audio/meadow.ogg
Звуки и музыка синтезированы, чужих записей нет. Поверх луга говорит Меченый: голос ElevenLabs (eleven.py, роль marked),
слова и их начало берутся из Client/EndingLines.luau, конец каждой фразы записывается туда же. Границы кусков печатаются, они же в Client/FinaleController.luau."""
import os, re, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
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


def hum():   # круг 6 с: низкий гул, биение, шорох воздуха
    n = int(6 * R); k = np.arange(n) / n; y = np.zeros(n)
    for f, g in ((43, 1), (64.5, .6), (86, .5), (129.5, .3), (172.5, .16), (259, .1)):
        c = round(f * 6); y += g * np.sin(TAU * c * k + 1.2 * np.sin(TAU * 2 * k + f))
    y *= .7 + .3 * np.sin(TAU * 5 * k)
    return norm(y + noise(n, 300, 1500) * .22 * (1 + .6 * np.sin(TAU * 3 * k)) + noise(n, 2500, 7000) * .06 * (1 + np.sin(TAU * 7 * k)), .5)


def pass_through():   # вдох портала, хлопок, хвост
    q = t(1.9); n = len(q); y = noise(n, 200, 5000, -.2) * (smooth(q, 0, .32) ** 3 * (q < .34) + env(q - .34, .002, .3) * (q >= .34))
    y += 1.6 * np.sin(TAU * np.cumsum(120 * np.exp(-np.maximum(q - .34, 0) * 7) + 34) / R) * env(np.maximum(q - .33, 0), .004, .28) * (q > .33)
    y += .5 * np.sin(TAU * np.cumsum(300 + 1500 * smooth(q, 0, .34)) / R) * smooth(q, 0, .3) * (q < .34)
    y += .25 * noise(n, 900, 2400) * np.exp(-np.maximum(q - .4, 0) / .5) * (q > .4) * (1 + np.sin(TAU * 17 * q))
    return norm(y, .85)


def knock(k):   # пуля в толстое стекло
    q = t(.7); y = 1.1 * np.sin(TAU * (210 + 30 * k) * q) * np.exp(-q / .035) + noise(len(q), 1500, 9000) * .5 * np.exp(-q / .012)
    for _ in range(7): add(y, rng.uniform(0, .12), shard(rng.uniform(2200, 5200), rng.uniform(.1, .4)), .22)
    return norm(y, .7)


def smash():   # капсула лопается, вода уходит на пол
    q = t(4.2); n = len(q); y = noise(n, 60, 700) * env(q, .003, .16) * 1.3 + noise(n, 1800, 12000) * env(q, .002, .2)
    for _ in range(150): add(y, .01 + rng.exponential(.38), shard(rng.uniform(1500, 6800), rng.uniform(.12, .7)), rng.uniform(.08, .4))
    pour = noise(n, 250, 3200, -.3) * smooth(q, .05, .35) * np.exp(-np.maximum(q - .5, 0) / .9)
    y += .75 * pour * (1 + .4 * np.interp(q, np.linspace(0, 4.2, 90), rng.uniform(-1, 1, 90)))
    for _ in range(60): f = rng.uniform(300, 1100); z = t(.09); add(y, rng.uniform(.6, 3.9), np.sin(TAU * f * (1 + 2.2 * z / .09 * .3) * z) * env(z, .006, .02), rng.uniform(.03, .13))
    y += .5 * np.sin(TAU * np.cumsum(70 * np.exp(-q * .9) + 26) / R) * env(q, .02, .8)
    return norm(y * smooth(4.2 - q, 0, .4), .9)


def thrown():   # удар пси-поля: гул растёт, рывок, звон в ушах
    q = t(3.4); n = len(q); y = np.sin(TAU * np.cumsum(40 + 130 * smooth(q, 0, .5)) / R) * smooth(q, 0, .45) * (q < .52)
    y += 2 * np.sin(TAU * np.cumsum(90 * np.exp(-np.maximum(q - .5, 0) * 5) + 28) / R) * env(np.maximum(q - .5, 0), .003, .45) * (q >= .5)
    y += noise(n, 80, 2600, -.4) * env(np.maximum(q - .5, 0), .003, .3) * (q >= .5)
    y += .16 * np.sin(TAU * 3150 * q) * smooth(q, .55, .8) * np.exp(-np.maximum(q - .8, 0) / .8)
    return norm(y * smooth(3.4 - q, 0, .3), .9)


gap, out, at = np.zeros(int(.4 * R)), [np.zeros(int(.2 * R))], .2
for name, y in (("hum", hum()), ("pass", pass_through()), ("hit1", knock(0)), ("hit2", knock(1)), ("hit3", knock(2)), ("smash", smash()), ("thrown", thrown())):
    print(f"{name} = NumberRange.new({at:.3f}, {at + len(y) / R:.3f}),"); out += [y, gap]; at += len(y) / R + .4
fx = np.concatenate(out)

# ================================================================ луг, 66 секунд
L = 66.0; n = int(L * R); q = np.arange(n) / R; mix = np.zeros((n, 2))


def pan(y, p): return np.stack([y * np.cos((p + 1) * np.pi / 4), y * np.sin((p + 1) * np.pi / 4)], 1)


def put(at, y, g, p):
    i = int(at * R); m = min(len(y), n - i)
    if m > 0: mix[i:i + m] += pan(y[:m] * g, p)


def drift(step, lo, hi):   # медленные порывы
    k = int(L / step) + 2; return np.interp(q, np.arange(k) * step, rng.uniform(lo, hi, k))


for p in (-.7, .7):
    mix += pan(noise(n, 90, 520, -.2) * drift(3.1, .3, 1) * .011 + noise(n, 1600, 7000) * drift(2.2, .1, 1) ** 2 * .006, p)   # ветер и шелест травы
crick = np.zeros(n)   # кузнечики
for c, f in ((0, 4300), (1, 4750), (2, 5200)):
    beat = (np.sin(TAU * (7.3 + c) * q + c) > .1) * (np.sin(TAU * q / (5.1 + 1.7 * c) + c * 2) > -.2)
    beat = np.convolve(beat, np.ones(300) / 300, "same"); mix += pan(np.sin(TAU * f * q + 3 * np.sin(TAU * 60 * q)) * beat * .0045, (c - 1) * .8)


def lark(sec):   # жаворонок: быстрые трели
    y = np.zeros(int(sec * R)); at = 0
    while at < sec - .25:
        d = rng.uniform(.04, .11); z = t(d); f0, f1 = rng.uniform(2600, 5200, 2); reps = rng.integers(2, 7)
        for _ in range(reps):
            if at > sec - .25: break
            i = int(at * R); w = np.sin(TAU * np.cumsum(f0 + (f1 - f0) * z / d + 160 * np.sin(TAU * 34 * z)) / R) * np.sin(np.pi * z / d) ** 1.5; y[i:i + len(w)] += w; at += d * 1.15
        at += rng.uniform(.02, .12)
    return y * np.sin(np.pi * np.arange(len(y)) / len(y)) ** .5


def cuckoo():
    y = np.zeros(int(1.1 * R))
    for a, f in ((0, 640), (.42, 520)): z = t(.3); add(y, a, (np.sin(TAU * f * z) + .15 * np.sin(TAU * 2 * f * z)) * np.sin(np.pi * z / .3) ** .7)
    return y


def tit():
    y = np.zeros(int(1.3 * R))
    for i in range(4): z = t(.11); add(y, i * .3, np.sin(TAU * 4700 * z) * np.sin(np.pi * z / .11)); add(y, i * .3 + .14, np.sin(TAU * 3700 * z) * np.sin(np.pi * z / .11))
    return y


for at, sec, g, p in ((2.5, 6, .020, .5), (11, 7, .016, -.4), (23, 8, .018, .7), (37, 7, .014, -.6), (50, 8, .013, .2)): put(at, lark(sec), g, p)
for at in (8.2, 9.8, 11.4, 30.0, 31.6, 33.2, 34.8, 54.0, 55.6): put(at, cuckoo(), .016, -.85)
for at in (5, 17.5, 27, 43.5, 58): put(at, tit(), .010, .9)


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


# соль мажор с тоской: G, D/F#, Em, C | G, D, C, G. Музыка входит, когда Меченый остановился.
BAR = 5.6
FORM = (("G", 43, (55, 59, 62, 67)), ("D", 42, (57, 62, 66, 69)), ("Em", 40, (55, 59, 64, 71)), ("C", 36, (55, 60, 64, 67)), ("G", 43, (59, 62, 67, 71)), ("D", 38, (57, 62, 66, 74)), ("C", 36, (55, 60, 64, 72)), ("Cm", 36, (55, 60, 63, 72)), ("G", 43, (55, 59, 62, 67)))
start = 9.0; dry = np.zeros((n, 2)); keep, mix = mix, dry
for b, (_, bass, v) in enumerate(FORM):
    a = start + b * BAR
    put(a - .8, pad((bass, bass + 12, *v[:3]), BAR + 3.2), .0068, -.2 + .4 * (b % 2))
    put(a, pluck(bass, 5, .3), .11, 0)
    for k, i in enumerate((0, 1, 2, 3, 2, 1)):
        if b == len(FORM) - 1 and k > 3: break
        put(a + .45 + k * .78 + rng.normal(0, .012), pluck(v[i], 4, .5), .085 * rng.uniform(.8, 1.05), .25)
for bar, beat, m, g in ((2, 0, 79, 1), (2, 2.6, 78, .8), (3, 0, 76, 1), (4, 0, 74, .9), (4, 2.4, 79, .9), (5, 0, 78, 1), (6, 0, 76, .9), (6, 2.8, 74, .8), (7, 0, 75, .9), (8, .2, 74, 1), (8, 3, 79, .7)):
    put(start + bar * BAR + beat, pluck(m, 4.5, .75), .07 * g, -.3)
wet = np.zeros_like(mix)   # большой светлый зал вокруг музыки
for c in (0, 1):
    m = int(3.2 * R); ir = rng.normal(0, 1, m) * np.exp(-np.arange(m) / R * 2.1); ir[:int(.02 * R)] = 0; size = 2 ** int(np.ceil(np.log2(n + m)))
    w = np.fft.irfft(np.fft.rfft(mix[:, c], size) * np.fft.rfft(ir / np.sqrt((ir ** 2).sum()), size), size)[:n]
    f = np.fft.rfftfreq(n, 1 / R); wet[:, c] = np.fft.irfft(np.fft.rfft(w) * (f / (f + 180)) / (1 + (f / 4200) ** 2), n)
mix = keep + mix + wet * .55
mix *= (smooth(q, 0, 3.5) * smooth(L - q, 0, 6))[:, None]
mix = np.tanh(mix / np.abs(mix).max() * 1.15) * .8
sys.path.insert(0, os.path.dirname(__file__))
import voices
LINES = os.path.join(ROOT, "ReplicatedStorage", "Zone", "Client", "EndingLines.luau")
with open(LINES, encoding="utf-8", newline="") as f: script = f.read()
speech = np.zeros(n); quiet = np.zeros(n)
for whole, a, b, text in re.findall(r'(from = ([\d.]+), to = ([\d.]+), text = "(.*?)")', script):
    y = voices.finish(voices.recorded("marked", text), 0, .04, 1); a = float(a); add(speech, a, y); b = a + len(y) / R
    quiet = np.maximum(quiet, smooth(q, a - .5, a) * smooth(b + .7 - q, 0, .7))
    script = script.replace(whole, f'from = {a:g}, to = {b:.1f}, text = "{text}"'); print(f"{a:.1f}-{b:.1f}", text)
with open(LINES, "w", encoding="utf-8", newline="") as f: f.write(script)
print("голос к музыке, раз", round(float(np.std(speech[quiet > .9]) / np.std((mix * (1 - .45 * quiet)[:, None])[quiet > .9])), 2))
mix = np.tanh(mix * (1 - .45 * quiet)[:, None] + speech[:, None] * 1.15)
for name, y in (("finale", fx), ("meadow", mix)):
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "a.wav"); sf.write(w, y, R); o = os.path.join(ROOT, "art", "audio", name + ".ogg")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", "5", o], check=True)
    print(name, round(len(y) / R, 2), "с, rms", round(float(np.std(y)), 4), os.path.getsize(o))
i, j = int(26 * R), int(8 * R)
print("луг без музыки", np.std(mix[int(4 * R):j]), "с музыкой", np.std(mix[i:i + 6 * R]))
