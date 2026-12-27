"""Звук вступления: дорога смерти (гроза, грузовик, удар молнии) и дорога в бункер (голос Пидоровича, шаги по грязи, волок, дверь).

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/intro.py [road|haul|storm|truck]
-> art/audio/intro_road.ogg, intro_haul.ogg, intro_storm.ogg (петля дождя и четыре раската для меню), intro_truck.ogg (проезд мимо)
Время реплик пишется в Client/IntroLines.luau: по нему идут субтитры и смена планов.
Шумы и мотор синтезированы, шаги — записи NOX SOUND (CC0), голос — Piper, как у остальных реплик торговца."""
import glob
import os
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

sys.path.insert(0, os.path.dirname(__file__))
from handling import R, ROOT, clack, cloth, noise, scrape, t  # noqa: E402
import handling  # noqa: E402
import voices  # noqa: E402

rng = np.random.default_rng(1986)
WHO = "trader_yakov"
# (начало, текст). Планы съёмки привязаны к этим же секундам: см. SHOTS в Client/RoadScene.luau
ROAD = [
    (3.2, "Есть в Зоне одна дорога. Старые бродяги зовут её дорогой смерти."),
    (10.4, "По ночам по ней идёт грузовик. Кто за рулём, никто не знает."),
    (17.2, "Знают только одно: живых в его кузове не возят."),
]
STRIKE = 27.0  # удар молнии
ROAD_END = 32.0
HAUL = [
    (1.2, "Мать честная. Вот это шарахнуло."),
    (4.8, "Так. Этот готов. И этот тоже."),
    (8.9, "Стоп. А ты чего? Дышишь?"),
    (12.4, "Живучий. И метка на руке. Меченый, значит."),
    (18.0, "Тяжёлый, чёрт. Давай, Меченый, не вздумай помирать. Зря я тебя, что ли, тащу?"),
    (25.2, "Вот и ступеньки. Голову береги. Хотя чего её теперь беречь."),
    (33.6, "Всё, пришли. Лежи, отсыпайся."),
    (36.8, "А как очухаешься, поговорим. Долг у тебя теперь передо мной, Меченый."),
]
DOOR = 31.6


def band(x, lo, hi, n=2):
    return sosfilt(butter(n, [lo, hi], "band", fs=R, output="sos"), x)


def low(x, f, n=2):
    return sosfilt(butter(n, f, "low", fs=R, output="sos"), x)


def slow(sec, rate, lo, hi):
    """Плавная случайная кривая."""
    n = max(4, int(sec * rate) + 2)
    return np.interp(t(sec), np.linspace(0, sec, n), rng.uniform(lo, hi, n))


def rain(sec, heavy=1.0):
    """Ливень: ровный шум листвы и земли, порывы, отдельные капли ближе."""
    two = []
    for _ in range(2):
        bed = noise(sec, 500, 7500) * 0.55 * slow(sec, 0.7, 0.75, 1.15) + noise(sec, 120, 900) * 0.45 * slow(sec, 0.5, 0.6, 1.2)
        n = int(sec * R)
        drops = np.zeros(n)
        for _ in range(int(sec * 70 * heavy)):
            i, f = rng.integers(0, n - 900), rng.uniform(900, 4200)
            q = np.arange(700) / R
            drops[i : i + 700] += np.sin(2 * np.pi * f * q * (1 + q * 8)) * np.exp(-q / 0.0022) * rng.uniform(0.03, 0.22) ** 1.4
        wind = noise(sec, 90, 420) * slow(sec, 0.35, 0.05, 0.9) * 0.5
        two.append(bed * 0.5 * heavy + drops * 0.8 + wind)
    return np.stack(two, 1)


def thunder(sec, near=0.0):
    """Раскат: near 1 — сухой треск над головой, 0 — глухой гул за лесом."""
    q = t(sec)
    out = []
    peaks = [(rng.uniform(0, sec * 0.45), rng.uniform(0.25, 1)) for _ in range(9)]
    for c in range(2):
        env = np.zeros(len(q))
        for at, amp in peaks:
            d = q - at - c * 0.013
            env += amp * np.exp(-np.maximum(d, 0) / rng.uniform(0.25, 0.8)) * (d > 0) * np.minimum(np.maximum(d, 0) / (0.05 - 0.04 * near), 1)
        roll = noise(sec, 25, 110 + 260 * near) * env * 2.2 + noise(sec, 18, 60) * env * 1.6
        if near:
            crack = np.zeros(len(q))
            for k in range(26):
                at = abs(rng.normal(0, 0.10)) + k * 0.012
                i = int(at * R)
                m = min(len(q) - i, int(0.05 * R))
                crack[i : i + m] += (noise(0.05, 700, 9000) * np.exp(-t(0.05) / 0.006))[:m] * rng.uniform(0.6, 2.2) * np.exp(-at / 0.25)
            roll = roll + crack * near * 2.4
        out.append(np.tanh(roll * 0.8) * np.minimum((sec - q) / (sec * 0.4), 1))
    return np.stack(out, 1)


def engine(sec, rpm):
    """Карбюраторная восьмёрка: вспышки с перекосом по цилиндрам, гул выпуска, вой передачи, дребезг кузова. rpm — кривая."""
    n = int(sec * R)
    turn = np.cumsum(rpm / 60) / R  # обороты
    x = np.zeros(n)
    amp = rng.uniform(0.6, 1.2, 8)
    fire = np.floor(turn * 4).astype(int)
    marks = np.flatnonzero(np.diff(fire)) + 1
    puff = np.arange(int(0.03 * R)) / R
    shape = np.sin(2 * np.pi * 62 * puff) * np.exp(-puff / 0.010) + 0.5 * np.sin(2 * np.pi * 148 * puff) * np.exp(-puff / 0.006)
    for k, i in enumerate(marks):
        m = min(n - i, len(shape))
        x[i : i + m] += shape[:m] * amp[k % 8] * rng.uniform(0.8, 1.2)
    pipe = band(x, 45, 420) * 1.2 + np.tanh(x * 2) * 0.12
    whine = (np.sin(2 * np.pi * turn * 9.3) + 0.6 * np.sin(2 * np.pi * turn * 14.1 + 1)) * 0.035
    fan = noise(sec, 180, 1400) * 0.22 * (0.7 + 0.3 * np.sin(2 * np.pi * turn * 2))
    rattle = np.zeros(n)
    for _ in range(int(sec * 5)):  # борта и дуги на ухабах
        i = rng.integers(0, max(1, n - 9000))
        y = clack(rng.uniform(260, 620), 1.2, 0.05, 0.18) * rng.uniform(0.03, 0.16)
        rattle[i : i + len(y)] += y
    return pipe * 0.75 + whine + fan + rattle * 0.7


def tyres(sec, wet=1.0):
    return noise(sec, 500, 5200) * 0.35 * wet * slow(sec, 3, 0.75, 1.2) + noise(sec, 60, 260) * 0.3


def splash():
    q = t(1.1)
    return (noise(1.1, 350, 5200) * np.exp(-q / 0.22) * np.minimum(q / 0.02, 1) * 1.6 + noise(1.1, 90, 500) * np.exp(-q / 0.12) * 1.3)


def place(track, at, x, gain=1.0, pan=0.0):
    i = int(at * R)
    if x.ndim == 1:
        x = np.stack([x * (1 - max(pan, 0)), x * (1 + min(pan, 0))], 1)
    m = min(len(track) - i, len(x))
    if m > 0:
        track[i : i + m] += x[:m] * gain


def curve(sec, points):
    return np.interp(t(sec), [p[0] for p in points], [p[1] for p in points])


def far(x, amount):
    """Чем дальше, тем глуше: смесь чистого и среза верхов по кривой amount 0..1."""
    return x * (1 - amount) + low(x, 420) * amount


def room(x, sec, tone, amount):
    ir = rng.standard_normal(int(sec * R)) * np.exp(-t(sec) / (sec * 0.22))
    ir = low(ir, tone, 1)
    ir /= np.sqrt((ir**2).sum())
    return x + fftconvolve(x, ir)[: len(x)] * amount


def speech(text, seed, tempo=1.06, rasp=0.5):
    name, pitch, _, _, _ = voices.CAST[WHO]
    return voices.say((name, pitch, tempo, rasp, 0.0), text, seed, WHO)


def step(kind, k):
    files = sorted(glob.glob(os.path.join(ROOT, "art/audio/src/nox_footsteps", f"Footsteps_{kind}", f"Footsteps_{kind}_Walk", "*.wav")))
    x, rate = sf.read(files[k % len(files)])
    if x.ndim > 1:
        x = x.mean(1)
    if rate != R:
        g = np.gcd(rate, R)
        x = resample_poly(x, R // g, rate // g)
    return x / (np.abs(x).max() + 1e-9)


def breath(sec, inward):
    q = t(sec)
    shape = np.sin(np.pi * np.clip(q / sec, 0, 1)) ** (0.8 if inward else 1.4)
    x = noise(sec, 500, 1900) * 0.9 + noise(sec, 2100, 3600) * (0.55 if inward else 0.25)
    return x * shape * (0.55 if inward else 0.8)


def drag(sec):
    return scrape(sec, 180, 2400, 0.9) + cloth(sec, 0.5)


def bus(x, peak=0.9):
    x = np.tanh(x / (np.percentile(np.abs(x), 99.7) + 1e-9) * 0.62)
    return x / np.abs(x).max() * peak


def write(name, x):
    voices.encode(name, x)


def subtitles(script, tempo, clock):
    """Реплики и их границы."""
    out = []
    for i, (at, text) in enumerate(script):
        y = speech(text, i, tempo)
        out.append((at, y))
        clock.append((at, at + len(y) / R, text))
    ends = [c[1] for c in clock]
    for (at, *_), end in zip(clock[1:], ends):
        assert end < at + 0.05, f"реплики наехали: {end:.1f} > {at}"
    return out


def road():
    sec = ROAD_END
    clock = []
    x = rain(sec) * 0.5
    rpm = curve(sec, [(0, 1500), (6, 1650), (12, 1900), (17, 1750), (22, 1950), (26.9, 2150), (sec, 2150)])
    car = engine(sec, rpm) + tyres(sec) * 0.8
    # планы: издали, сбоку, кузов, кабина, колесо, лоб в лоб
    level = curve(sec, [(0, 0), (4, 0.05), (9.4, 0.5), (9.5, 0.8), (16.5, 0.8), (16.6, 0.62), (21, 0.62), (21.1, 0.7), (23.9, 0.7), (24, 0.55), (26.95, 1.15), (27.02, 0), (sec, 0)])
    dull = curve(sec, [(0, 1), (6, 0.9), (9.4, 0.4), (9.5, 0.1), (16.6, 0.35), (21, 0.35), (21.1, 0.8), (23.9, 0.8), (24, 0.6), (26.9, 0.05), (sec, 0)])
    place(x, 0, far(car, dull) * level, 0.75)
    for at, near, gain, pan in ((0.7, 0, 0.55, 0.3), (8.6, 0.1, 0.6, -0.4), (18.6, 0.35, 0.75, 0.3), (23.6, 0.2, 0.55, -0.2)):
        place(x, at, thunder(5.5, near), gain)
    for at in (9.7, 13.2, 25.4):
        place(x, at, splash(), 0.7, 0.2)
    q = t(2.2)  # дворники
    for k in range(3):
        place(x, 21.25 + k * 0.9, scrape(0.36, 700, 2600, 0.45), 0.5)
    ducks = np.ones(len(x))
    for at, y in subtitles(ROAD, 1.08, clock):
        i = int(at * R)
        ducks[max(0, i - 6000) : i + len(y) + 9000] = 0.55
        place(x, at, room(y, 0.5, 2400, 0.12), 0)  # длина проверена
    ducks = low(np.concatenate([np.ones(R), ducks]), 3, 1)[R:]
    x *= ducks[:, None]
    x = bus(x, 0.62)
    for at, y in [(a, speech(s, i, 1.08)) for i, (a, s) in enumerate(ROAD)]:
        place(x, at, room(np.concatenate([y, np.zeros(R // 2)]), 0.6, 2200, 0.10), 1.55)
    # удар: полсекунды нарастающего треска, разряд, обрыв и звон в ушах
    cut = int(STRIKE * R)
    x[cut:] *= 0
    pre = noise(0.7, 1800, 9000) * (t(0.7) / 0.7) ** 3 * rng.choice([0.2, 1], int(0.7 * R), p=[0.4, 0.6])
    place(x, STRIKE - 0.7, pre, 0.35)
    hit = thunder(2.6, 1.0)
    z = t(2.6)
    boom = np.sin(2 * np.pi * (30 * z + 2.4 * (1 - np.exp(-z / 0.05)))) * np.exp(-z / 0.4)
    place(x, STRIKE, np.clip(hit * 1.5 + boom[:, None] * 0.9, -1, 1) * np.exp(-z / 0.55)[:, None], 1.0)
    ring = t(sec - STRIKE)
    tone = (np.sin(2 * np.pi * 3150 * ring) + 0.5 * np.sin(2 * np.pi * 3171 * ring)) * np.exp(-ring / 1.7) * np.minimum(ring / 0.15, 1)
    place(x, STRIKE, tone, 0.10)
    write("intro_road", np.clip(x, -0.98, 0.98))
    return clock


def haul():
    clock = []
    lines = subtitles(HAUL, 1.04, clock)
    sec = clock[-1][1] + 2.2
    outside = curve(sec, [(0, 0), (1.2, 1), (DOOR - 6, 0.95), (DOOR - 0.2, 0.55), (DOOR + 0.25, 0.10), (sec, 0.05)])
    inside = curve(sec, [(0, 0), (DOOR - 5, 0.05), (DOOR + 0.3, 1), (sec, 1)])
    r = rain(sec)
    muffled = np.stack([low(r[:, c], 380) for c in range(2)], 1)
    dull = curve(sec, [(0, 0.55), (3, 0.25), (DOOR - 5, 0.4), (DOOR, 1), (sec, 1)])[:, None]
    x = (r * (1 - dull) + muffled * 1.3 * dull) * outside[:, None] * 0.42
    x += (noise(sec, 45, 170) * 0.18 + np.sin(2 * np.pi * 100 * t(sec)) * 0.012)[:, None] * inside[:, None]  # гул бункера
    for at, gain in ((0.3, 0.5), (11.2, 0.45), (22.0, 0.5)):
        place(x, at, thunder(5.5, 0.05), gain)
    # подходит, стоит у тел, потом тянет
    k = 0
    for at in (0.5, 1.05, 4.0, 4.5, 7.4, 7.95, 8.5, 11.9):
        place(x, at, step("Mud", k), 0.42, rng.uniform(-0.3, 0.3))
        k += 1
    place(x, 16.7, cloth(0.7, 0.9), 0.9)
    place(x, 17.2, breath(0.5, True), 0.35)
    at = 17.6
    while at < DOOR - 8.4:  # рывок, волок, выдох
        place(x, at, step("Mud", k), 0.5, -0.15)
        place(x, at + 0.10, drag(0.95), 0.34, 0.15)
        place(x, at + 0.55, step("Mud", k + 3), 0.42, 0.15)
        if not any(a - 0.4 < at + 0.9 < b for a, b, _ in clock):
            place(x, at + 0.75, breath(0.42, k % 2 == 0), 0.30)
        k += 1
        at += rng.uniform(1.25, 1.5)
    at = DOOR - 7.9
    while at < DOOR - 1.2:  # по бетонным ступеням вниз, пятки стучат следом
        place(x, at, room(step("Rock", k), 0.6, 1800, 0.3), 0.5, -0.1)
        place(x, at + 0.32, room(low(step("Rock", k + 4), 700), 0.6, 1200, 0.4), 0.75, 0.1)
        k += 1
        at += rng.uniform(0.72, 0.9)
    creak = np.sin(2 * np.pi * np.cumsum(170 + 60 * np.sin(np.linspace(0, 5, int(1.0 * R))) + slow(1.0, 30, -25, 25)) / R) * (0.4 + 0.6 * rng.random(int(1.0 * R))) * np.sin(np.pi * t(1.0))
    place(x, DOOR - 0.9, room(band(creak, 150, 2600), 0.8, 2000, 0.5), 0.16)
    slam = clack(92, 2.4, 0.30, 1.6) + clack(203, 1.0, 0.16, 1.6) * 0.5
    place(x, DOOR, room(np.concatenate([slam, np.zeros(R)]), 1.4, 1500, 0.7), 0.85)
    place(x, DOOR + 0.55, room(clack(420, 0.8, 0.05, 0.8), 1.0, 2200, 0.5), 0.45)  # засов
    place(x, DOOR + 1.1, room(cloth(0.9, 0.9), 0.6, 1500, 0.3), 0.8)
    place(x, DOOR + 1.35, room(low(step("Mud", 2), 300), 0.6, 900, 0.4), 0.9)  # уложил
    x = bus(x, 0.55)
    for (at, y), (a, b, _) in zip(lines, clock):
        tail = np.concatenate([y, np.zeros(R)])
        wet = (0.10, 0.4, 2600) if at < DOOR - 8 else ((0.30, 0.9, 1900) if at < DOOR else (0.20, 0.7, 2300))
        place(x, at, room(tail, wet[1], wet[2], wet[0]), 1.5)
    fade = np.minimum(1, (sec - t(sec)) / 1.6)[: len(x)]
    write("intro_haul", np.clip(x * fade[:, None], -0.98, 0.98))
    return clock


def storm():
    """Меню: 24 с дождя без шва, затем четыре раската."""
    n, over = 24, 3
    r = rain(n + over)
    k = int(over * R)
    w = np.sqrt(np.linspace(0, 1, k))[:, None]
    loop = r[: n * R].copy()
    loop[:k] = loop[:k] * w + r[n * R : n * R + k] * w[::-1]
    loop = loop / np.percentile(np.abs(loop), 99.7) * 0.4
    parts = [loop, np.zeros((int(0.5 * R), 2))]
    for near in (0.0, 0.1, 0.35, 0.7):
        y = thunder(6.5, near)
        parts += [y / np.abs(y).max() * 0.85, np.zeros((int(0.5 * R), 2))]
    write("intro_storm", np.concatenate(parts))


def passing():
    """Проезд мимо камеры меню: 14 с, ближе всего на седьмой."""
    sec, mid, v, d = 14.0, 7.0, 15.0, 6.0  # метры в секунду, метры до дороги
    q = t(sec)
    dist = np.sqrt((v * (q - mid)) ** 2 + d**2)
    speed = v**2 * (q - mid) / dist
    doppler = 1 / (1 + speed / 340)
    car = engine(sec, 1850 * doppler) + tyres(sec) * 0.9
    x = far(car, np.clip(dist / 90, 0, 1)) * (d / dist) ** 0.8
    pan = np.clip(v * (q - mid) / dist, -1, 1) * 0.6
    y = np.stack([x * (1 - np.maximum(pan, 0)), x * (1 + np.minimum(pan, 0))], 1)
    place(y, mid - 0.25, splash(), 0.35)
    y *= np.minimum(1, np.minimum(q / 1.5, (sec - q) / 2.5))[:, None]
    write("intro_truck", y / np.abs(y).max() * 0.85)


def main():
    want = [a for a in sys.argv[1:] if not a.startswith("-")] or ["road", "haul", "storm", "truck"]
    timing = {}
    for name, job in (("road", road), ("haul", haul), ("storm", storm), ("truck", passing)):
        if name in want:
            timing[name] = job()
    if "road" in want and "haul" in want:
        rows = ["--!strict", "-- Создано scripts/audio/intro.py, руками не править. Субтитры вступления: начало, конец (секунды звука) и текст.", "export type Line = { from: number, to: number, text: string }"]
        for name in ("road", "haul"):
            rows.append(f"local {name}: {{ Line }} = {{")
            rows += [f'\t{{ from = {a:.2f}, to = {b:.2f}, text = "{s}" }},' for a, b, s in timing[name]]
            rows.append("}")
        haul_end = timing["haul"][-1][1] + 2.2
        rows.append(f"return {{ road = road, haul = haul, strike = {STRIKE}, roadEnd = {ROAD_END}, haulEnd = {haul_end:.2f} }}")
        with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/IntroLines.luau"), "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(rows) + "\n")
        print("\n".join(rows))


if __name__ == "__main__":
    main()
