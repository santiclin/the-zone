"""Свои выстрелы, перезарядки, осечки, глушители, свист пуль, взрывы и звуки ранений игрока. Один файл.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/arsenal.py -> art/audio/arsenal.ogg
Звуки оружия: папка weapons/ (файлы владельца места, см. ASSETS.md; в репозиторий не входит).
Удары по телу, ожог и разряд синтезированы, стоны говорит Piper (voices.py).
Границы кусков пишутся в Client/ArsenalSounds.luau. Незанятые файлы weapons/ оставлены для новых стволов.
"""
import os
import subprocess
import tempfile

import numpy as np
import soundfile as sf

from handling import R, ROOT, cloth, mix, noise, rng, scrape, t
from voices import say

SRC = os.path.join(ROOT, "weapons")


def cut(name, a=0.0, b=None, peak=0.9, tail=0.03):
    """Кусок файла weapons/<name>.ogg от a до b секунд."""
    x, rate = sf.read(os.path.join(SRC, name + ".ogg"))
    x = x if x.ndim == 1 else x.mean(1)
    assert rate == R, name
    x = x[int(a * R) : int(b * R) if b else None].copy()
    n, k = int(0.002 * R) if a else 1, min(len(x), int(tail * R))
    x[:n] *= np.linspace(0, 1, n)
    x[-k:] *= np.linspace(1, 0, k) ** 2
    return x / np.abs(x).max() * peak


# Какой ствол игры чем звучит: выстрел, глушитель, затвор, осечка.
SHOTS = {
    "pistol_vektor": [cut("pm_shoot", 0, 1.1, tail=0.4)],
    "smg_kestrel": [cut("hpsa_shoot", tail=0.3)],
    "rifle_kvr": [cut(f"ak74_shot_{i}", 0, 1.4, tail=0.7) for i in range(4)],
    "dmr_lance": [cut("svd_shoot", 0, 2.6, tail=1.0)],
    "shotgun_hound": [cut("toz34_shoot", 0, 2.0, tail=0.9)],
    "rifle_val": [cut("val_shoot", 0, 0.66, 0.55, 0.3), cut("val_shoot2", 0, 0.66, 0.55, 0.3)],
    "shotgun_chaser": [cut("tm_spas12_shot", 0, 1.7, tail=0.8)],
    "rifle_vintar": [cut("t_vintorez_shot", peak=0.5, tail=0.2), cut("vintorez_shoot", peak=0.5), cut("vintorez_shoot2", peak=0.5)],
    "rifle_tr301": [cut("lr300_shoot", tail=0.4), cut("lr300_shoot2", tail=0.4)],
    "rifle_aks74u": [cut(f"ak74u_shot_{i}", 0, 1.1, tail=0.5) for i in range(4)],
    "rifle_gauss": [cut("gauss_shoot", 0, 2.7, tail=1.2)],
    "mg_pkm": [cut("pkm_shot", tail=0.5)],
    "launcher_rg6": [cut("gen_grenshoot", tail=0.2)],
    "launcher_rpg7": [cut("rpg7_shoot", 0, 2.3, tail=1.0)],
    "pistol_hawk": [cut("t_desert_eagle_shot", tail=0.4)],
}
SOFT = {
    "pistol": [cut("pb_shoot", peak=0.7)],
    "smg": [cut("silencer4", peak=0.7), cut("silencer4a", peak=0.7)],
    "rifle": [cut(f"tm_val_shot_{i}", 0, 0.65, 0.7, 0.3) for i in range(4)],
}
READY = lambda peak: cut("ak74_draw", 0.44, 0.85, peak)
HANDS = {
    "common": {
        "draw": cut("generic_draw", peak=0.42),
        "holster": cut("generic_holster", peak=0.42),
        "dry": cut("generic_empty", peak=0.7),
        "click": cut("groza_switch", peak=0.5),
        "slash": cut("knife_1", peak=0.8),
        "swing": mix(0.32, (0, scrape(0.3, 350, 1900, 0.8)), (0.02, cloth(0.25, 0.25))) * 0.6,
    },
    "pistol_vektor": {
        "magOut": cut("walther_reload", 0, 0.3), "magIn": cut("walther_reload", 1.3, 1.66), "slide": cut("walther_reload", 1.955, 2.3),
        "ready": cut("pm_draw", 0.68, 1.0, 0.6), "dry": cut("pistol_empty", 0, 0.16, 0.7),
    },
    "smg_kestrel": {"magOut": cut("mp5_reload", 0.05, 0.33), "magIn": cut("mp5_reload", 0.42, 0.69), "rack": cut("mp5_reload", 0.79), "ready": READY(0.45)},
    "rifle_kvr": {"magOut": cut("ak74_reload", 0.05, 0.4), "magIn": cut("ak74_reload", 0.57, 0.86), "rack": cut("ak74_reload", 0.9), "ready": READY(0.6)},
    "dmr_lance": {"magOut": cut("svd_reload", 0.3, 0.64), "magIn": cut("svd_reload", 1.02, 1.42), "rack": cut("svd_reload", 1.74), "ready": READY(0.65)},
    "shotgun_hound": {
        "open": cut("bm16_reload", 0, 0.3), "shellsOut": cut("bm16_reload", 0.58, 0.77), "shell1": cut("bm16_reload", 1.2, 1.4, 0.7),
        "shell2": cut("bm16_reload", 1.72, 1.92, 0.7), "close": cut("bm16_reload", 2.26, 2.72), "ready": cut("w1300_close", peak=0.5),
    },
    "rifle_val": {"magOut": cut("val_reload", 0, 0.3), "magIn": cut("val_reload", 1.36, 1.64), "rack": cut("val_reload", 1.96), "ready": READY(0.55)},
    "shotgun_chaser": {
        "shell1": cut("w1300_load", peak=0.7), "pumpBack": cut("w1300_open", peak=0.75), "pumpFront": cut("w1300_close", peak=0.75), "ready": cut("w1300_close", peak=0.5),
    },
    "rifle_vintar": {"magOut": cut("vintorez_reload", 0, 0.22), "magIn": cut("vintorez_reload", 0.96, 1.16), "rack": cut("vintorez_reload", 1.36), "ready": READY(0.55)},
    "rifle_tr301": {"magOut": cut("lr300_reload", 0, 0.24, 0.75), "magIn": cut("lr300_reload", 1.24, 1.46), "rack": cut("lr300_reload", 2.18), "ready": READY(0.55)},
    "rifle_aks74u": {"magOut": cut("ak74u_reload", 0.06, 0.3), "magIn": cut("ak74u_reload", 0.66, 0.87), "rack": cut("ak74u_reload", 0.92), "ready": READY(0.55)},
    "rifle_gauss": {"magOut": cut("gauss_reload", 0, 0.24), "magIn": cut("gauss_reload", 0.76, 1.02), "rack": cut("svu_reload", 2.12), "ready": READY(0.6)},
    "mg_pkm": {
        "open": cut("svu_reload", 0.5, 0.72, 0.8), "magOut": cut("g36_reload", 0.08, 0.32), "magIn": cut("g36_reload", 0.88, 1.08), "belt": cut("bm16_reload", 1.2, 1.4, 0.6),
        "close": cut("svu_reload", 1.42, 1.68), "rack": cut("g36_reload", 1.92), "ready": READY(0.65),
    },
    "launcher_rg6": {"open": cut("w1300_open", peak=0.6), "shell1": cut("gen_grenload", peak=0.8), "close": cut("w1300_close", peak=0.75), "ready": READY(0.55)},
    "launcher_rpg7": {"slide": cut("rpg7_reload", 0, 0.75, 0.6, 0.1), "lock": cut("rpg7_reload", 1.7), "ready": READY(0.6)},
    "pistol_hawk": {
        "magOut": cut("walther_reload", 0, 0.3), "magIn": cut("walther_reload", 1.3, 1.66), "slide": cut("usp_draw", 0.68, 0.998),
        "ready": cut("usp_draw", 0.68, 0.998, 0.6), "dry": cut("pistol_empty", 0, 0.16, 0.7),
    },
}
WHIZ = [cut(f"whine_{i}", 0, 0.6, 0.8, 0.25) for i in range(1, 5)]
BOOM = [cut("t_rgd5_explosion", 0, 2.6, tail=1.2), cut("f1_explode2", tail=0.6)]


# ---------------------------------------------------------------- ранения
def thud(f, decay, hiss, top):
    """Удар по телу: низкий толчок, шлепок и шорох одежды."""
    q = t(0.32)
    f *= rng.uniform(0.93, 1.07)
    low = np.sin(2 * np.pi * (f * q + f * 0.018 * (1 - np.exp(-q / 0.018)))) * np.exp(-q / decay)
    slap = noise(0.32, 240, top) * np.exp(-q / 0.014) * hiss * 4
    return mix(0.36, (0, (low + slap) * np.minimum(q / 0.0008, 1)), (0.03, cloth(0.25, 0.22)))


def tear():
    """Когти: три быстрых рывка по ткани и удар."""
    at = [0, 0.032 + rng.uniform(0, 0.01), 0.07 + rng.uniform(0, 0.015)]
    return mix(0.42, (0, thud(95, 0.05, 0.4, 1500) * 0.7), *[(a, scrape(0.13, 900, rng.uniform(4200, 6400), 0.7) * (1 - i * 0.2)) for i, a in enumerate(at)])


def sizzle():
    q = t(0.7)
    pops = np.zeros(len(q))
    for i in rng.integers(0, int(0.5 * R), 26):
        pops[i : i + 90] += rng.uniform(0.3, 1) * np.exp(-np.arange(90) / 14) * rng.choice([-1, 1])
    return (noise(0.7, 1800, 9000) * 1.2 + pops) * np.minimum(q / 0.02, 1) * np.exp(-q / 0.24)


def zap():
    q = t(0.5)
    gate = np.interp(q, np.linspace(0, 0.5, 60), rng.random(60) ** 2)
    buzz = np.sign(np.sin(2 * np.pi * 100 * q)) * 0.35 + np.sin(2 * np.pi * 2300 * q + 6 * np.sin(2 * np.pi * 100 * q)) * 0.4
    return (buzz + noise(0.5, 1500, 9000) * 2) * gate * np.exp(-q / 0.2)


def groan(text, seconds, who=("dmitri", 0.95, 0.7, 0.5, 0.0)):
    x = say(who, text, 1)[: int(seconds * R)]
    k = int(min(0.12, seconds / 3) * R)
    x[-k:] *= np.linspace(1, 0, k) ** 1.5
    return x


def pulse():
    q = t(0.8)
    beat = lambda at, f, a: np.where(q >= at, np.sin(2 * np.pi * f * (q - at)) * np.exp(-np.maximum(q - at, 0) / 0.05) * np.minimum(np.maximum(q - at, 0) / 0.006, 1), 0) * a
    return beat(0.01, 52, 1) + beat(0.24, 64, 0.7)


HURT = {
    "bullet": [thud(110, 0.045, 0.9, 3200) for _ in range(3)],
    "blow": [thud(80, 0.07, 0.35, 1300) for _ in range(2)],
    "claw": [tear() for _ in range(3)],
    "fall": [mix(0.6, (0, thud(58, 0.09, 0.5, 900)), (0.07, thud(90, 0.05, 0.3, 1600) * 0.5), (0.1, cloth(0.4, 0.4)))],
    "burn": [sizzle(), sizzle()],
    "shock": [zap(), zap()],
    "voice": [groan("Ах!", 0.5), groan("Ух!", 0.45), groan("Ай!", 0.45), groan("Ых!", 0.45), groan("Эх!", 0.45)],
    "death": [groan("А-а-ах.", 1.3)],
    "pulse": [pulse()],
}

if __name__ == "__main__":
    parts, clock, pad = [], 0.0, np.zeros(int(0.15 * R))

    def put(x, peak=None):
        global clock
        if peak:
            x = x / np.abs(x).max() * peak
        a, clock = clock, clock + (len(x) + len(pad)) / R
        parts.extend([x, pad])
        return f"NumberRange.new({a:.3f}, {a + len(x) / R:.3f})"

    many = lambda group, peak=None: "".join(f"\t\t{k} = {{ {', '.join(put(x, peak) for x in v)} }},\n" for k, v in group.items())
    out = "--!strict\n-- Создано scripts/audio/arsenal.py, руками не править: куски файла arsenal.ogg в секундах.\n"
    out += "type Set = { [string]: { NumberRange } }\nlocal clips: { shots: Set, soft: Set, hurt: Set, whiz: { NumberRange }, boom: { NumberRange }, hands: { [string]: { [string]: NumberRange } } } = {\n"
    out += "\tshots = {\n" + many(SHOTS) + "\t},\n\tsoft = {\n" + many(SOFT) + "\t},\n\thurt = {\n" + many(HURT, 0.85) + "\t},\n"
    out += f"\twhiz = {{ {', '.join(map(put, WHIZ))} }},\n\tboom = {{ {', '.join(map(put, BOOM))} }},\n\thands = {{\n"
    for gun, group in HANDS.items():
        out += f"\t\t{gun} = {{\n" + "".join(f"\t\t\t{k} = {put(x)},\n" for k, x in group.items()) + "\t\t},\n"
    out += "\t},\n}\nreturn clips\n"
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        sf.write(wav, np.concatenate(parts), R)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", os.path.join(ROOT, "art", "audio", "arsenal.ogg")], check=True)
    with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/ArsenalSounds.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write(out)
    for x in HURT["voice"] + HURT["death"]:  # высота голоса: мужской стон 90–260 Гц
        s = x[int(0.05 * R) : int(0.3 * R)]
        c = np.correlate(s, s, "full")[len(s) - 1 :]
        lo, hi = int(R / 400), int(R / 70)
        print("голос", f"{len(x) / R:.2f} с", round(R / (lo + np.argmax(c[lo:hi]))), "Гц")
    print(f"{clock:.1f} с")
