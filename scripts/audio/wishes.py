"""Звук шести концовок (стерео): пять желаний Монолита и «Восьмой». Всё синтезировано, чужих записей нет.
Запуск: .tools/voice/env/Scripts/python.exe -X utf8 scripts/audio/wishes.py [имя ...] -> art/audio/wish_<имя>.ogg
Время событий то же, что в Client/WishScene.luau и Client/CapsuleScene.luau, слова в Client/EndingLines.luau.
Голосов здесь нет: пока владелец не разрешил озвучку, слова идут текстом, под словами камня слышен только шёпот."""
import os, re, subprocess, sys, tempfile, zlib
import numpy as np
import soundfile as sf
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.dirname(__file__))
import synth
from synth import R, TAU, env, hz, noise, norm, shard, smooth, t

with open(os.path.join(ROOT, "ReplicatedStorage", "Zone", "Client", "EndingLines.luau"), encoding="utf-8") as f: SCRIPT = f.read()


def info(name):   # когда говорит камень или Хор и сколько длится сцена
    a = SCRIPT.index(f"\t{name} = {{"); b = SCRIPT.index("sound =", a); part = SCRIPT[a:b]
    said = [(float(x), float(y)) for x, y in re.findall(r'from = ([\d.]+), to = ([\d.]+), text = ".*?", who = (?:STONE|CHOIR)', part)]
    return said, float(re.search(r"finish = ([\d.]+)", part).group(1)) + 1.4


class Mix:
    def __init__(self, sec):
        self.sec, self.n = sec, int(sec * R); self.q = np.arange(self.n) / R
        self.dry, self.wet = np.zeros((self.n, 2)), np.zeros((self.n, 2))   # wet уходит в большой зал

    def put(self, at, y, g=1.0, p=0.0, room=.5):
        i = int(at * R); y = y[max(0, -i):]; i = max(i, 0); m = min(len(y), self.n - i)
        if m <= 0: return
        s = np.stack([y[:m] * np.cos((p + 1) * np.pi / 4), y[:m] * np.sin((p + 1) * np.pi / 4)], 1) * g
        self.dry[i:i + m] += s * (1 - room); self.wet[i:i + m] += s * room

    def bed(self, y, g, a, b, rise=1.5, fall=1.5, p=0.0, room=.2):   # фон между a и b
        self.put(0, y[:self.n] * smooth(self.q, a, a + rise) * (1 - smooth(self.q, b - fall, b)), g, p, room)

    def done(self, size, decay, bright, level):
        m = int(size * R); L = 2 ** int(np.ceil(np.log2(self.n + m))); f = np.fft.rfftfreq(L, 1 / R); out = self.dry.copy()
        for c in (0, 1):
            ir = synth.rng.normal(0, 1, m) * np.exp(-np.arange(m) / R * decay); ir[:int(.018 * R)] = 0; ir /= np.sqrt((ir ** 2).sum())
            w = np.fft.rfft(self.wet[:, c], L) * np.fft.rfft(ir, L) * (f / (f + 90)) / (1 + (f / bright) ** 2)
            out[:, c] += np.fft.irfft(w, L)[:self.n] * level + self.wet[:, c] * .5
        return out


def low(y, cut):   # глуше: всё выше cut уходит
    f = np.fft.rfftfreq(len(y), 1 / R); return np.fft.irfft(np.fft.rfft(y) / (1 + (f / cut) ** 4), len(y))


def drift(q, step, lo, hi):
    k = int(q[-1] / step) + 3; return np.interp(q, np.arange(k) * step, synth.rng.uniform(lo, hi, k))


def choir(notes, sec, vowel=((420, 90, 1), (760, 110, .5), (2500, 260, .1)), rise=.35):   # протяжные голоса на «о»
    z = t(sec); y = np.zeros(len(z))
    for m in notes:
        for _ in range(3):
            f = hz(m) * synth.rng.uniform(.994, 1.006); ph = TAU * f * (z + .0009 / 5 * np.sin(TAU * synth.rng.uniform(4.4, 5.4) * z + synth.rng.uniform(0, 6)))
            for h in range(1, int(3200 / f) + 1):
                g = sum(a * np.exp(-((f * h - c) / w) ** 2 / 2) for c, w, a in vowel) + .02 / h
                if g > .008: y += g * np.sin(ph * h + synth.rng.uniform(0, 6.28))
    return norm(y * smooth(z, 0, sec * rise) * smooth(sec - z, 0, sec * .35), 1)


def step(g=1.0):   # подошва по бетону
    q = t(.4); return g * (np.sin(TAU * np.cumsum(95 * np.exp(-q * 18) + 48) / R) * env(q, .003, .045) + .35 * noise(len(q), 250, 2600) * env(q, .004, .035) + .12 * noise(len(q), 1800, 7000) * env(np.maximum(q - .05, 0), .02, .05))


def boom(sec, f0, f1):
    q = t(sec); return norm(np.sin(TAU * np.cumsum(f1 + (f0 - f1) * np.exp(-q * 5)) / R) * env(q, .006, sec * .28) + .5 * noise(len(q), 30, 240) * env(q, .004, sec * .16), 1)


def metal(f, sec):   # гайка о бетон
    q = t(sec); y = np.zeros(len(q))
    for k in (1, 2.76, 5.4, 8.93): y += synth.rng.uniform(.4, 1) / k ** .7 * np.sin(TAU * f * k * synth.rng.uniform(.98, 1.02) * q) * np.exp(-q / (sec * .2 / k ** .5))
    return y * np.minimum(q / .0006, 1) + .4 * noise(len(q), 900, 5000) * np.exp(-q / .006)


def whisper(sec):   # много губ сразу, слов не разобрать
    n = int(sec * R); q = np.arange(n) / R; y = np.zeros(n)
    for _ in range(5):
        beat = np.clip(np.sin(TAU * synth.rng.uniform(2.6, 4.4) * q + synth.rng.uniform(0, 6)) + .4 * np.sin(TAU * 1.3 * q + synth.rng.uniform(0, 6)), 0, None) ** 1.5
        y += noise(n, synth.rng.uniform(700, 1500), synth.rng.uniform(2600, 5200)) * beat
    y += 1.4 * np.sin(TAU * 52 * q + 2 * np.sin(TAU * 26 * q)) * (1 + np.sin(TAU * 3.1 * q))
    return norm(y * smooth(q, 0, sec * .3) * smooth(sec - q, 0, sec * .35), 1)


def hall(m, name, until):   # зал Саркофага: гул камня, капли, шаги, рука на камне, шёпот
    q = m.q; stone = sum(g * np.sin(TAU * f * q + 1.1 * np.sin(TAU * .11 * q + f)) for f, g in ((41, 1), (61.7, .7), (82.4, .45), (123.6, .25), (164.9, .14)))
    m.bed(stone * drift(q, 2.3, .6, 1), .021, -1, until, 1, 2.5)
    m.bed(noise(m.n, 80, 700, -.3) * drift(q, 1.9, .4, 1), .013, -1, until, 1, 2.5, .3)
    for at in np.arange(.9, until, 3.7): z = t(.25); m.put(at + synth.rng.uniform(0, 2), np.sin(TAU * np.cumsum(900 + 1500 * np.exp(-z * 60)) / R) * env(z, .001, .03), .028, synth.rng.uniform(-.9, .9), .85)
    for i in range(7): m.put(.32 + i * .7, step(), .15 * (1 if i < 6 else .6), .1 * (-1) ** i, .4)
    q2 = t(4.8); m.put(6.0, sum(np.sin(TAU * f * q2) * smooth(q2, i * .5, 2.4 + i * .3) for i, f in enumerate((164.8, 247.2, 329.6, 494.4))) * smooth(4.8 - q2, 0, 1.4), .02, 0, .7)
    for a, b in info(name)[0]: m.put(a - .5, whisper(b - a + 1.2), .06, synth.rng.uniform(-.4, .4), .7)


def wealth(m):
    hall(m, "wealth", 45); q = m.q
    m.put(10.2, choir((60, 64, 67, 71, 74), 14), .075, 0, .7)
    for i in range(46):   # звон золота, к концу ноты сползают
        at = 10.9 + i * .28; bad = max(0, at - 21.5) * .35
        m.put(at, synth.pluck((72, 76, 79, 83, 86, 83, 79, 76)[i % 8] - 12 * (i % 3 == 0) - bad, 2.2, .85), .1, .6 * np.sin(i * 1.7), .55)
    for _ in range(420):
        at = 10.9 + 12.6 * synth.rng.random() ** .85 + 1.2; dull = smooth(np.array(at), 22, 25)
        m.put(at, metal(synth.rng.uniform(1500, 3400) * (1 - .62 * dull), .5), .05 * synth.rng.uniform(.3, 1.2), synth.rng.uniform(-1, 1), .35)
    for at in np.sort(25.2 + 4.3 * synth.rng.random(16) ** .7): m.put(at, metal(synth.rng.uniform(520, 980), .5), .05 * synth.rng.uniform(.4, 1), synth.rng.uniform(-.9, .9), .45)
    z = t(2.4); bend = 62 + 40 * np.sin(TAU * .9 * z) + 24 * np.sin(TAU * 2.3 * z); m.put(29.5, np.tanh(3 * np.sin(TAU * np.cumsum(bend) / R) + noise(len(z), 200, 1400) * .8) * smooth(z, 0, .9) * smooth(2.4 - z, 0, .2), .1, .2, .6)
    for i, at in enumerate((31.75, 31.9, 32.0, 32.15, 32.4)): m.put(at, boom(2.6, 110 - i * 8, 30), .42 if i != 2 else .6, (-1) ** i * .35, .45); m.put(at, metal(190 + i * 37, 1.6), .16, (-1) ** i * .5, .5)
    z = t(5); m.put(32.0, noise(len(z), 60, 1500, -.4) * env(z, .02, 1.3), .1, 0, .5)
    for i in range(9): m.put(34.4 + 1.9 * (1 - .8 ** i), metal(2350 + i * 14, .4), .06 * .82 ** i, .3 + .05 * i, .4)   # последняя гайка


def power(m):
    hall(m, "power", 44); q = m.q
    m.put(11.6, choir((50, 57, 62, 65), 11), .07, 0, .75); m.put(16.5, choir((58, 65, 70, 74), 6.5, rise=.6), .06, 0, .8)
    z = t(2.2); m.put(12.0, noise(len(z), 500, 3600) * smooth(z, 0, .5) * smooth(2.2 - z, 0, 1.4), .035, 0, .6)   # выдох
    for i in range(12): m.put(13.6 + i * .97, shard(700 * 2 ** ((0, 3, 7, 10)[i % 4] / 12), 1.8), .02, .5 * np.sin(i), .85)
    z = t(1.8); m.put(20.2, noise(len(z), 200, 4200) * smooth(z, 0, 1.75) ** 3, .07, 0, .5); m.put(22.0, boom(4.5, 90, 26), .5, 0, .6); m.put(22.0, choir((38, 45, 50), 6, rise=.05), .07, 0, .7)
    z = t(1.1); m.put(26.4, noise(len(z), 250, 2400) * (env(z, .08, .16) + .8 * env(np.maximum(z - .55, 0), .01, .1) * (z > .55)), .085, 0, .35); m.put(27.0, boom(.8, 90, 45), .16, 0, .4)
    m.put(28.6, choir((38, 45, 50, 53, 57), 13, rise=.25), .1, 0, .7); m.put(30.6, low(whisper(4), 1300), .05, 0, .95)


def clean(m):
    said = 25.0; hall(m, "clean", 10.9); q = m.q
    z = t(3.4); m.put(8.0, noise(len(z), 400, 8000) * smooth(z, 0, 2.9) ** 2.2 * (z < 3.0) * smooth(3.05 - z, 0, .1), .07, 0, .4); m.put(9.4, choir((67, 71, 74, 79), 4.5), .05, 0, .8)
    for p in (-.7, .7): m.bed(noise(m.n, 90, 520, -.2) * drift(q, 3.1, .3, 1) + .5 * noise(m.n, 1600, 7000) * drift(q, 2.2, .1, 1) ** 2, .016, 11, said + .05, .8, .06, p)
    for at, s, g, p in ((12.5, 5, .024, .5), (18.6, 6, .02, -.4)): y = synth.lark(s); y = y[:int((said - at) * R)]; m.put(at, y, g, p, .1)
    music = Mix(m.sec)   # та же мелодия, что на лугу Стрелка
    for b, (bass, v) in enumerate(((43, (55, 59, 62, 67)), (42, (57, 62, 66, 69)), (40, (55, 59, 64, 71)), (36, (55, 60, 64, 67)), (43, (59, 62, 67, 71)), (36, (55, 60, 63, 72)))):
        a = 11.8 + b * 4.6; music.put(a - .6, synth.pad((bass, bass + 12, *v[:3]), 7), .0068, -.2, .6); music.put(a, synth.pluck(bass, 4.5, .3), .11, 0, .4)
        for k, i in enumerate((0, 1, 2, 3, 2, 1)): music.put(a + .4 + k * .68, synth.pluck(v[i], 3.6, .5), .085, .25, .5)
    y = music.dry + music.wet; far = np.stack([low(y[:, c], 420) for c in (0, 1)], 1); k = smooth(q, said - .02, said + .04)[:, None]
    m.dry += y * (1 - k) + far * k * .5 * (1 - smooth(q, 37, 43))[:, None]   # в темноте мелодия звучит только у него в голове
    z = q - said; stone = sum(g * np.sin(TAU * f * q) for f, g in ((41, 1), (61.7, .7), (82.4, .45), (123.6, .25))); m.bed(stone, .024, said - .02, m.sec, .03, 3); m.put(said, boom(2.2, 80, 34), .3, 0, .6)
    m.bed(noise(m.n, 80, 700, -.3), .014, said - .02, m.sec, .03, 3)
    for i in range(6): m.put(33.2 + i * 1.27, step(.7), .13, .1 * (-1) ** i, .5); z = t(.35); m.put(32.9 + i * 1.27, noise(len(z), 500, 3000) * np.sin(np.pi * z / .35), .014, .1, .4)
    m.put(35, choir((43, 50, 55), 11), .05, 0, .8)


def mankind(m):
    hall(m, "mankind", 10.9); q = m.q; z = t(1.6)
    m.put(9.3, noise(len(z), 150, 3000) * smooth(z, 0, 1.55) ** 3, .1, 0, .5); m.put(10.8, boom(3, 100, 30), .35, 0, .6)
    town = noise(m.n, 60, 420, -.3) + .3 * noise(m.n, 700, 1600) * drift(q, .7, .3, 1); m.bed(town * (1 - .85 * smooth(q, 11.9, 15)), .045, 10.8, 16.1, .3, .2)
    for i in range(34):   # щелчки рубильников, волна уходит вдаль
        at = 11.9 + 2.9 * (i / 34) ** .9; z = t(.22); m.put(at, (noise(len(z), 300, 2600) * env(z, .001, .012) + .7 * np.sin(TAU * 74 * z) * env(z, .002, .05)) * (1 - .6 * i / 34), .1, synth.rng.uniform(-1, 1), .5)
    z = t(2.4); m.put(14.0, np.sin(TAU * np.cumsum(100 * np.exp(-z * .9)) / R) * smooth(2.4 - z, 0, 2) * smooth(z, 0, .1), .08, 0, .5)
    talk = np.zeros(m.n)   # говор толпы, голосов всё меньше
    for i in range(14):
        end = 17.2 + 2.4 * i / 14; f = synth.rng.uniform(170, 520); beat = np.clip(np.sin(TAU * synth.rng.uniform(2.4, 4.6) * q + i), 0, None)
        talk += noise(m.n, f, f * 3.4) * beat * (q < end) * smooth(q, 15.9, 16.4)
    m.bed(talk, .012, 15.9, 20.2, .2, .2, 0, .3)
    for i in range(15): z = t(.5); m.put(17.2 + 2 * i / 15, noise(len(z), 500, 5200) * env(z, .05, .1), .03, synth.rng.uniform(-.8, .8), .6)
    for p in (-.6, .6): m.bed(noise(m.n, 200, 1100, -.2) * drift(q, 1.3, .2, 1), .02, 19, 24.7, .8, .15, p)
    for i in range(4):   # качели скрипят на концах хода
        for k, f in ((0, 930), (.18, 1240)): z = t(.42); m.put(20.75 + i * 1.366 + k, np.sin(TAU * np.cumsum(f + 170 * np.sin(np.pi * z / .42) + 30 * np.sin(TAU * 37 * z)) / R) * np.sin(np.pi * z / .42) ** 2, .035 * .85 ** i, .3, .5)
    stone = sum(g * np.sin(TAU * f * np.cumsum(1 - .75 * smooth(q, 31.8, 34)) / R) for f, g in ((41, 1), (61.7, .7), (82.4, .5), (123.6, .3), (247.2, .1))); m.bed(stone, .034, 24.5, 34.1, .15, .5)
    for at in (25.9, 26.8, 27.5, 28.9, 29.8, 30.6, 31.4): z = t(1.1); m.put(at, noise(len(z), 200, 2400) * env(z, .001, .03) + np.sin(TAU * np.cumsum(118 * np.exp(-z * 1.6)) / R) * env(z, .004, .3), .09, synth.rng.uniform(-.8, .8), .6)
    for i in range(3): m.put(26.8 + i * .55, step(), .13, 0, .5)
    m.put(33.9, boom(4, 55, 22), .3, 0, .8); z = t(3.6); m.put(35.2, np.sin(TAU * 6100 * z) * smooth(z, 0, 1) * smooth(3.6 - z, 0, 2), .004, 0, 0)


def immortality(m):
    hall(m, "immortality", 47); q = m.q; synth_rng = synth.rng
    for i in range(150):   # металл ползёт вверх мелким треском
        k = i / 150; m.put(12.2 + 11 * k ** .8, shard(synth_rng.uniform(1300, 2400) * (1 + .9 * k), .35 + .5 * k), .008 + .012 * k, synth_rng.uniform(-.7, .7), .55)
    z = t(11.4); rise = np.zeros(len(z))
    for i, f in enumerate((220, 330, 440, 554.4, 659.3, 880)): rise += np.sin(TAU * f * z + .8 * np.sin(TAU * (.2 + i * .07) * z)) * smooth(z, i * 1.5, i * 1.5 + 3) / (1 + i * .4)
    m.put(12.0, rise * smooth(11.4 - z, 0, .15), .028, 0, .65)
    for i in range(11): beat = 14.2 + i * .82 * (1 + .012 * i * i); m.put(beat, boom(.4, 70, 42), .2 * (1 - i / 14), 0, .3); m.put(beat + .24, boom(.35, 60, 40), .13 * (1 - i / 14), 0, .3)
    m.put(23.3, metal(98, 7) + .6 * metal(147, 7), .22, 0, .7); m.put(23.3, boom(3, 70, 30), .3, 0, .6)
    phase = np.cumsum((2 + 2.2 * np.clip(q - 25, 0, 9.6)) / TAU) / R; day = .5 + .5 * np.sin(TAU * phase)
    for p in (-.6, .6): m.bed(noise(m.n, 150, 1400, -.2) * (.25 + day), .022, 24.8, 34.7, .4, .2, p)   # годы проходят
    m.bed(low(noise(m.n, 180, 900), 900) * (np.sin(TAU * 5.3 * q) > .2) * day, .012, 25.4, 34, .6, .6)
    m.put(24.8, choir((45, 52, 57, 60), 10.5), .06, 0, .8); m.put(34.6, boom(2.4, 60, 30), .2, 0, .7)
    m.put(35.2, sum(np.sin(TAU * f * t(9)) * g for f, g in ((440, 1), (441.3, .8), (880.7, .3), (1320, .12))) * smooth(t(9), 0, 2) * smooth(9 - t(9), 0, 5), .02, 0, .7)
    for at in (36.4, 39.6): m.put(at, low(boom(.6, 60, 40), 160), .14, 0, .1)   # сердце внутри всё ещё бьётся


def joined(m):
    q = m.q; end = 23.5
    tank = sum(g * np.sin(TAU * f * q + np.sin(TAU * .13 * q + f)) for f, g in ((55, 1), (82.4, .5), (110, .5), (164.8, .2), (220, .1))); m.bed(tank * drift(q, 1.7, .7, 1), .02, -1, end, 1, .4)
    m.bed(noise(m.n, 200, 1100, -.2), .012, -1, end, 1, .4, -.3)
    for i in range(9): m.put(.3 + i * .7, step(), .13 * (1 if i < 8 else .6), .1 * (-1) ** i, .35)
    for a, b in info("joined")[0]: m.put(a - .4, whisper(b - a + 1), .045, .2, .7)
    z = t(1.6); m.put(12.6, noise(len(z), 200, 2600) * (smooth(z, 0, .35) * np.exp(-np.maximum(z - .4, 0) / .35)), .06, 0, .45)
    for _ in range(90): f = synth.rng.uniform(350, 900); z = t(.16); m.put(13 + 10 * synth.rng.random(), np.sin(TAU * np.cumsum(f * (1 + 3.5 * z)) / R) * env(z, .008, .035), .022 * synth.rng.uniform(.3, 1), synth.rng.uniform(-.6, .6), .45)
    m.put(12.8, choir((45, 52, 57, 60, 64), 11, rise=.45), .1, 0, .7)
    for i in range(7): m.put(15.4 + i * .55, shard(hz((69, 72, 76, 81, 84, 88, 93)[i]), 2.6), .022, -.7 + i * .23, .8)   # капсулы отзываются по кругу
    # вечер у дома на сваях
    for p in (-.7, .7): m.bed(noise(m.n, 90, 600, -.2) * drift(q, 2.7, .25, 1), .014, end, m.sec, .6, 3, p)
    m.bed(low(noise(m.n, 250, 1300), 1200) * np.clip(np.sin(TAU * .31 * q) + .4 * np.sin(TAU * .53 * q), 0, None) ** 2, .016, end, m.sec, .6, 3, -.7)   # вода у свай
    for c, f in ((0, 4100), (1, 4550), (2, 3850)):
        beat = np.convolve((np.sin(TAU * (6.8 + c) * q + c) > .15) * (np.sin(TAU * q / (4.3 + 1.6 * c) + 2 * c) > -.3), np.ones(300) / 300, "same"); m.bed(np.sin(TAU * f * q + 3 * np.sin(TAU * 60 * q)) * beat, .0055, end, m.sec, .8, 3, (c - 1) * .8, .05)
    m.bed(low(noise(m.n, 60, 380, -.2), 400) * drift(q, .3, .4, 1), .03, end, 46, .3, 4, .15, .05)
    for _ in range(170): z = t(.05); m.put(end + (47 - end) * synth.rng.random(), noise(len(z), 700, 6500) * env(z, .0004, .004), .06 * synth.rng.random() ** 2, .15 + synth.rng.uniform(-.2, .2), .1)   # костёр
    z = t(1.5); whine = np.sin(TAU * np.cumsum(620 + 190 * np.sin(np.pi * z / 1.5) + 14 * np.sin(TAU * 7 * z)) / R) + .3 * np.sin(TAU * np.cumsum(1240 + 380 * np.sin(np.pi * z / 1.5)) / R)
    for at, g in ((25.4, 1), (27.0, .7)): m.put(at, whine * np.sin(np.pi * z / 1.5) ** 1.4, .028 * g, .1, .15)   # пёс скулит
    for at in (30.9, 44.4): z = t(1.4); m.put(at, np.sin(TAU * np.cumsum(395 + 10 * np.sin(TAU * 5 * z)) / R) * ((z < .35) * np.sin(np.pi * z / .35) + (z > .6) * np.sin(np.pi * np.clip((z - .6) / .8, 0, 1))), .014, -.8, .7)   # сова
    for b, (bass, v) in enumerate(((40, (55, 59, 64, 67)), (36, (55, 60, 64, 67)), (43, (55, 59, 62, 67)), (38, (57, 62, 66, 69)), (40, (55, 59, 64, 71)), (36, (55, 60, 64, 72)), (43, (55, 59, 62, 74)))):
        a = 24.6 + b * 4.7; m.put(a, synth.pluck(bass, 5, .3), .1, 0, .3); m.put(a - .5, synth.pad((bass + 12, *v[:3]), 7), .0035 + .0008 * b, -.2, .6)
        for k, i in enumerate((0, 2, 1, 3, 2) if b < 6 else (0, 2, 3)): m.put(a + .5 + k * .8, synth.pluck(v[i], 4, .45), .08, .25, .4)
    m.put(41, choir((52, 59, 64, 67), 17), .06, 0, .85)   # станция за озером дышит ровно


SCENES = {"power": power, "wealth": wealth, "clean": clean, "mankind": mankind, "immortality": immortality, "joined": joined}


def render(name):
    synth.rng = np.random.default_rng(zlib.crc32(name.encode()))   # каждая сцена не зависит от остальных
    m = Mix(info(name)[1]); SCENES[name](m)
    out = m.done(4.2, 1.5, 3600, .9) * (smooth(m.q, 0, .6) * smooth(m.sec - m.q, 0, 3.5))[:, None]
    out = np.tanh(out / np.quantile(np.abs(out), .999) * 1.25) * .86   # удары мягко упираются в потолок, тихое остаётся слышным
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "a.wav"); sf.write(w, out, R); o = os.path.join(ROOT, "art", "audio", f"wish_{name}.ogg")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", "5", o], check=True)
    print(name, round(m.sec, 1), "с, rms по 4 с:", *(f"{np.std(out[i:i + 4 * R]):.3f}" for i in range(0, m.n - R, 4 * R)))


for name in sys.argv[1:] or SCENES: render(name)
