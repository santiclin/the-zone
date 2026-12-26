"""Своё небо и частицы: шесть граней пасмурного неба, солнце, луна, искра, пятно света, клуб дыма, вспышка, круг и стрелка сенсорного управления.
Запуск: py -3 scripts/fx/sky.py [sky|particles] -> art/fx/sky_*.png, art/fx/p_*.png. Всё рисует код, внешних источников нет.

Рисунок облаков к краям граней переходит в чистый градиент по высоте, поэтому швов между гранями нет."""
import os
import sys
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "fx")
os.makedirs(OUT, exist_ok=True)
PART = sys.argv[1] if len(sys.argv) > 1 else "all"


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def fbm(x, y, seed, octaves=6, gain=.52):
    """Плавный шум по любым координатам."""
    out = np.zeros(x.shape); amp, total = 1., 0.
    for o in range(octaves):
        g = np.random.default_rng(seed + o).random((256, 256)); k = 2 ** o; u, v = x * k + o * 17.3, y * k + o * 9.1
        i, j = np.floor(u).astype(int), np.floor(v).astype(int); a, b = u - i, v - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
        at = lambda p, q: g[p % 256, q % 256]
        out += amp * ((at(i, j) * (1 - a) + at(i + 1, j) * a) * (1 - b) + (at(i, j + 1) * (1 - a) + at(i + 1, j + 1) * a) * b); total += amp; amp *= gain
    return out / total


def rgba(name, c, a=None):
    c = np.clip(c, 0, 1)
    if a is not None:
        c = np.dstack([c, np.clip(a, 0, 1)])
    Image.fromarray((c * 255 + .5).astype(np.uint8), "RGB" if a is None else "RGBA").save(os.path.join(OUT, name + ".png"))


def color(up):
    """Цвет чистого неба по высоте взгляда: up = -1 вниз, 0 горизонт, 1 зенит."""
    stops = [(-1, (74, 72, 62)), (-.12, (112, 108, 92)), (0, (164, 158, 136)), (.08, (156, 154, 138)), (.3, (124, 130, 128)), (1, (84, 94, 100))]
    return np.dstack([np.interp(up, [s[0] for s in stops], [s[1][i] / 255 for s in stops]) for i in range(3)])


def sky():
    n = 1024; v, u = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1
    edge = smooth(1 - np.maximum(abs(u), abs(v)), .0, .3)
    for i, face in enumerate(("ft", "bk", "lf", "rt")):
        d = np.sqrt(u * u + v * v + 1); up = -v / d; depth = 1 / np.maximum(up + .16, .06)
        x, y = u / d * depth * 1.4 + 40 * i, 1 / d * depth * 1.4
        wx = fbm(x * .8 + 5, y * .8, 50 + i, 4); c = fbm(x * 1.1 + wx * 1.6, y * 1.7 + wx, 11 + i); wisps = fbm(x * 2.2 + wx * 2, y * .55, 31 + i)
        above = smooth(up, -.02, .1) * edge; bank = smooth(c, .42, .68); light = smooth(wisps, .5, .75)
        base = color(up); dark = base * np.array((.7, .72, .74)); pale = np.clip(base * 1.16 + .03, 0, 1)
        im = base + (dark - base) * (bank * above * .75)[..., None]; im = im + (pale - im) * (light * above * .5)[..., None]
        rgba("sky_" + face, im + np.random.default_rng(i).normal(0, .004, im.shape))
    d = np.sqrt(u * u + v * v + 1); up = 1 / d
    c = fbm(u * 1.5 + 9, v * 1.5, 77); w = fbm(u * 3 + c * 2, v * 1.2, 88); base = color(up)
    im = base * (1 - (smooth(c, .42, .7) * edge * .24)[..., None]) + (smooth(w, .5, .75) * edge * .07)[..., None]
    rgba("sky_up", im + np.random.default_rng(9).normal(0, .004, im.shape)); rgba("sky_dn", color(-up))
    m = 512; v, u = (np.mgrid[0:m, 0:m] + .5) / m * 2 - 1; r = np.hypot(u, v)   # солнце за дымкой: диск и мягкий ореол
    disc = 1 - smooth(r, .2, .25); halo = np.exp(-np.maximum(r - .2, 0) * 6.5) * smooth(1 - r, 0, .35)
    rgba("sun", np.dstack([np.ones_like(r), .95 - .16 * (1 - disc) * smooth(r, .2, .8), .84 - .4 * (1 - disc) * smooth(r, .2, .8)]), np.maximum(disc, halo * .6))
    z = np.sqrt(np.clip(1 - (r / .82) ** 2, 0, 1)); body = 1 - smooth(r, .8, .82); sx, sy = u / (z + .55), v / (z + .55)   # луна: моря и кратеры
    seas = smooth(fbm(sx * 1.6 + 3, sy * 1.6 + 8, 201, 5), .46, .62); h = fbm(sx * 7, sy * 7, 215, 5) * .5; rg = np.random.default_rng(5)
    for _ in range(150):
        a, q = rg.uniform(0, 6.283), np.sqrt(rg.random()) * .8; s = .012 + rg.pareto(2.4) * .016; k = np.hypot(u - np.cos(a) * q, v - np.sin(a) * q) / min(s, .1)
        h += np.exp(-((k - 1) / .22) ** 2) * .32 - (1 - smooth(k, .5, 1)) * .22
    gx, gy = np.gradient(h, axis=1), np.gradient(h, axis=0); shade = np.clip(1 - (gx * 4.5 + gy * 3), .7, 1.25) * (.55 + .45 * z ** .5) * (1 - seas * .36) * (.8 + .2 * h)
    rgba("moon", (shade * .86)[..., None] * np.array((.98, .97, .92)), body)


def particles():
    n = 256; v, u = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; r = np.hypot(u, v); a = np.arctan2(v, u); one = np.ones((n, n, 3)); rim = smooth(1 - r, 0, .25)
    rgba("p_glow", one, np.exp(-(r / .42) ** 2) * rim)
    tail = np.exp(-(u / (.05 + .05 * (1 + v))) ** 2) * smooth(-v, -.8, .25) * (1 - smooth(-v, .25, .5))   # уголёк с коротким хвостом
    rgba("p_spark", one, np.maximum(np.exp(-(np.hypot(u, v + .28) / .17) ** 2), tail * .7) * rim)
    x, y = u * 2.2 + 4, v * 2.2 + 7; w = fbm(x, y, 301, 4); c = fbm(x + w * 1.8, y + w * 1.4, 311, 6); body = smooth(1 - r - (c - .5) * .95, .08, .75)
    light = np.clip(.84 + (c - .5) * .55 - v * .12, .5, 1); rgba("p_smoke", one * light[..., None], body * smooth(c, .22, .62) * .92 * rim)
    rays = sum(np.clip(np.cos((a - p) * k), 0, 1) ** s for p, k, s in ((.3, 2, 40), (1.2, 3, 60), (2.2, 5, 90))); tear = fbm(np.cos(a) * 3 + 5, np.sin(a) * 3 + r * 2.5, 331, 5)
    core = np.exp(-(r / .24) ** 1.6); reach = .34 + .3 * tear + .2 * np.clip(rays, 0, 1); body = smooth(reach - r, -.06, .22); heat = np.clip(core * 1.3 + body * .35, 0, 1)
    rgba("p_flash", np.dstack([np.ones_like(r), .5 + .5 * heat, .16 + .84 * heat ** 1.6]), np.maximum(core, body * (.55 + .45 * tear)) * rim)
    q = fbm(u * 5 + 3, v * 5, 351, 4); bits = np.zeros((n, n)); rg = np.random.default_rng(6)
    for _ in range(9):
        cx, cy, s, t = *rg.uniform(-.55, .55, 2), rg.uniform(.08, .2), rg.uniform(0, 3.1); p, k = (u - cx) * np.cos(t) + (v - cy) * np.sin(t), (v - cy) * np.cos(t) - (u - cx) * np.sin(t); bits = np.maximum(bits, 1 - smooth(np.maximum(abs(p), abs(k) * 1.6) / s + (q - .5) * .9, .7, 1))
    rgba("p_clod", one * (.6 + .5 * q)[..., None], bits)
    ring = np.exp(-((r - .86) / .035) ** 2); fill = (1 - smooth(r, .82, .86)) * .2; tick = np.exp(-((abs(np.mod(a / (np.pi / 2) + .5, 1) - .5)) / .035) ** 2) * smooth(r, .68, .72) * (1 - smooth(r, .8, .83))
    rgba("p_stick", np.dstack([.86 * np.ones_like(r), .82 * np.ones_like(r), .68 * np.ones_like(r)]), np.clip(ring * .9 + fill + tick * .8, 0, 1) * (r < .97))
    knob = 1 - smooth(r, .86, .92); sh = np.clip(.62 - v * .2 - .2 * smooth(r, .7, .9) + .12 * np.exp(-((r - .62) / .04) ** 2), 0, 1); rgba("p_knob", sh[..., None] * np.array((.92, .88, .74)), knob * .85)
    arrow = np.minimum(1 - smooth(abs(abs(u) * .9 - v - .3) , .1, .16), 1 - smooth(abs(u), .5, .54)); arrow2 = np.minimum(1 - smooth(abs(abs(u) * .9 - v + .06), .1, .16), 1 - smooth(abs(u), .5, .54))
    rgba("p_jump", np.dstack([.92 * np.ones_like(r), .88 * np.ones_like(r), .74 * np.ones_like(r)]), np.clip(ring * .9 + fill + np.maximum(arrow, arrow2 * .6), 0, 1) * (r < .97))


if PART in ("all", "sky"):
    sky()
if PART in ("all", "particles"):
    particles()
