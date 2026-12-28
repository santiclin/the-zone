"""Картинки финала: летняя зелень (перекраска своих карт из art/tex), цветы, земля луга, ясное небо, воронка портала.
Запуск: .tools/voice/env/Scripts/python.exe -X utf8 scripts/fx/meadow.py -> art/fx/m_*.png, art/fx/portal*.png. Внешних источников нет."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
TEX, OUT = os.path.join(ROOT, "art", "tex"), os.path.join(ROOT, "art", "fx")


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def ramp(k, stops):
    return np.dstack([np.interp(k, [s[0] for s in stops], [s[1][i] / 255 for s in stops]) for i in range(3)])


def write(name, a):
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype("uint8")).save(os.path.join(OUT, name + ".png"))


def fbm(n, cells, seed, octaves=6, gain=.55):
    """Шум, который стыкуется сам с собой по краям."""
    out = np.zeros((n, n)); amp = total = 0; amp = 1.
    for o in range(octaves):
        c = cells * 2 ** o; g = np.random.default_rng(seed + o).random((c, c)); u = np.arange(n) / n * c; i = np.floor(u).astype(int); f = u - i; f = f * f * (3 - 2 * f); j = (i + 1) % c
        a = g[np.ix_(i, i)] * (1 - f) + g[np.ix_(i, j)] * f; b = g[np.ix_(j, i)] * (1 - f) + g[np.ix_(j, j)] * f
        out += amp * (a * (1 - f[:, None]) + b * f[:, None]); total += amp; amp *= gain
    return out / total


def green(src, dst, stops, keep):
    im = np.asarray(Image.open(os.path.join(TEX, src + ".png")).convert("RGBA")).astype(float) / 255
    c, a = im[..., :3], im[..., 3]
    l = (c * (.3, .59, .11)).sum(-1); lo, hi = np.percentile(l[a > .5], (2, 98))
    write(dst, np.dstack([ramp(np.clip((l - lo) / (hi - lo), 0, 1), stops) * (1 - keep) + c * keep, a]))


green("twig_birch", "m_leaf", [(0, (28, 58, 16)), (.35, (62, 112, 28)), (.7, (118, 168, 48)), (1, (186, 214, 92))], .12)
green("twig_pine", "m_pine", [(0, (16, 36, 20)), (.5, (44, 86, 40)), (1, (110, 150, 72))], .12)
green("twig_bush", "m_bush", [(0, (24, 54, 18)), (.5, (70, 124, 34)), (1, (160, 198, 76))], .1)
green("grass_dry", "m_grass", [(0, (30, 66, 16)), (.4, (76, 134, 30)), (.75, (134, 184, 54)), (1, (206, 224, 118))], .08)


def flowers():
    """Карточка луговых цветов: ромашки, васильки, лютики, мак. Рисуется вчетверо крупнее и сжимается."""
    n = 2048; rng = np.random.default_rng(4); im = Image.new("RGBA", (n, n), (70, 120, 36, 0)); d = ImageDraw.Draw(im)
    heads = []
    for k in range(64):
        x0 = n / 2 + rng.normal(0, n * .16); top = n * rng.uniform(.16, .7); lean = (x0 - n / 2) * .5 + rng.normal(0, 90)
        p = [(x0 + lean * t * t, n - (n - top) * t) for t in np.linspace(0, 1, 14)]
        g = int(rng.uniform(80, 140)); d.line(p, (g // 2 + 6, g, 30, 255), int(rng.uniform(7, 12)), "curve")
        for t in rng.uniform(.15, .75, 3):   # узкие листья на стебле
            q = p[int(t * 13)]; s = rng.choice((-1, 1)); L = rng.uniform(70, 170)
            d.polygon([q, (q[0] + s * L * .5, q[1] - L * .55 - 12), (q[0] + s * L, q[1] - L * .7), (q[0] + s * L * .5, q[1] - L * .4)], (56, 118, 34, 255))
        heads.append((p[-1], rng.choice(4, p=(.46, .22, .22, .10))))
    for (x, y), kind in heads:
        r = rng.uniform(36, 58); flat = rng.uniform(.45, .95); a0 = rng.uniform(0, 6.28); tilt = rng.normal(0, .3)
        def at(a, q):
            u, v = np.cos(a) * q, np.sin(a) * q * flat
            return x + u * np.cos(tilt) - v * np.sin(tilt), y + u * np.sin(tilt) + v * np.cos(tilt)
        m, w, tones, heart = ((15, .15, ((250, 250, 244), (226, 230, 232)), (240, 190, 40)), (11, .22, ((72, 92, 214), (102, 120, 232)), (54, 44, 130)),
                              (5, .56, ((250, 214, 44), (240, 192, 26)), (206, 150, 20)), (4, .78, ((214, 44, 30), (186, 30, 24)), (34, 22, 24)))[kind]
        for i in range(m):
            a = a0 + i * 6.283 / m; c = tones[i % 2]; q = r * rng.uniform(.88, 1.06)
            d.polygon([at(a, r * .1)] + [at(a + s * w * k, q * f) for s, k, f in ((-1, .8, .55), (-1, 1, .85), (-1, .5, 1), (1, .5, 1), (1, 1, .85), (1, .8, .55))], c + (255,))
        h = r * (.3 if kind != 2 else .22); d.polygon([at(a, h) for a in np.linspace(0, 6.28, 18)], heart + (255,))
    im = im.resize((1024, 1024), Image.LANCZOS); a = np.asarray(im).astype(float) / 255
    # цвет растекается под прозрачное, иначе вокруг лепестков кайма
    c, al = a[..., :3], a[..., 3:]; acc, wt = c * al, al.copy()
    for r in (1, 2, 4, 8, 16, 32):
        for ax in (0, 1):
            acc = acc + (np.roll(acc, r, ax) + np.roll(acc, -r, ax)) * .5; wt = wt + (np.roll(wt, r, ax) + np.roll(wt, -r, ax)) * .5
    write("m_flowers", np.dstack([np.where(al > .6, c, acc / np.maximum(wt, 1e-3)), al]))


def ground():
    """Трава сверху: слои травинок от тёмных у земли к светлым, рисуется вдвое крупнее и уменьшается."""
    n = 2048; big, dryness = fbm(n, 4, 3), smooth(fbm(n, 9, 77, 4), .55, .75)
    base = ramp(np.clip(.5 + (big - .5) * .8 + (fbm(n, 60, 21, 4, .7) - .5) * .7, 0, 1), [(0, (24, 38, 14)), (.6, (42, 62, 22)), (1, (62, 84, 32))])
    rng = np.random.default_rng(8); im = Image.fromarray((base * 255).astype("uint8")).resize((n * 2, n * 2), 1); d = ImageDraw.Draw(im); N = n * 2
    for layer, (count, light) in enumerate(((52000, .62), (46000, .82), (30000, 1.0))):
        for _ in range(count):
            x, y = rng.uniform(0, N, 2); a, L, w = rng.uniform(0, 6.28), rng.uniform(34, 92), rng.uniform(2.4, 5)
            i, j = int(y / 2) % n, int(x / 2) % n; q = dryness[i, j] * .2; g = light * rng.uniform(.8, 1.16) * (.86 + .28 * big[i, j])
            col = tuple(int(min(255, ((1 - q) * u + q * v) * g)) for u, v in zip((84, 118, 42), (146, 138, 78)))
            bend = rng.uniform(-.5, .5); dx, dy = np.cos(a), np.sin(a); mx, my = np.cos(a + bend), np.sin(a + bend)
            pts = [(-dy * w, dx * w), (dx * L * .55 - dy * w * .7, dy * L * .55 + dx * w * .7), (dx * L * .55 + mx * L * .45, dy * L * .55 + my * L * .45), (dx * L * .55 + dy * w * .7, dy * L * .55 - dx * w * .7), (dy * w, -dx * w)]
            for ox in ((0, -N) if x > N - 200 else (0, N) if x < 200 else (0,)):
                for oy in ((0, -N) if y > N - 200 else (0, N) if y < 200 else (0,)):
                    d.polygon([(x + ox + u, y + oy + v) for u, v in pts], col)
    im.resize((n, n), Image.LANCZOS).save(os.path.join(OUT, "m_ground.png"))


def sky():
    """Ясное летнее небо: одна боковая грань на четыре стороны, к краям чистый градиент, поэтому швов нет."""
    n = 1024; v, u = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; edge = smooth(1 - np.maximum(abs(u), abs(v)), 0, .3); d = np.sqrt(u * u + v * v + 1)
    stops = [(-1, (120, 146, 120)), (-.06, (172, 200, 206)), (0, (206, 226, 236)), (.12, (164, 204, 236)), (.4, (96, 158, 222)), (1, (48, 106, 190))]
    up = -v / d; im = ramp(up, stops)
    w = fbm(n * 2, 5, 12, 6)[:n, :n]; w2 = fbm(n * 2, 3, 60, 5)[:n, :n]
    wisp = smooth(w * .6 + w2 * .4, .5, .68) * smooth(up, .02, .2) * edge
    im = im + (np.array((.96, .97, .98)) - im) * (wisp * .5)[..., None]
    noise = np.random.default_rng(1).normal(0, .004, im.shape)
    write("m_sky_side", im + noise); write("m_sky_up", ramp(1 / d, stops) + noise); write("m_sky_dn", ramp(-1 / d, stops) + noise)


def portal():
    """Воронка портала: рукава, закрученные к середине, и рваное кольцо по краю. Белая, цвет даёт игра."""
    n = 1024; v, u = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; r = np.hypot(u, v); a = np.arctan2(v, u); rng = np.random.default_rng(3)
    twist = a + 3.2 * np.log(np.maximum(r, .03))
    arms = np.zeros_like(r)
    for k, g in ((3, .5), (5, .34), (8, .26), (13, .18), (21, .12)):
        arms += g * np.sin(k * twist + rng.uniform(0, 6.28) + 1.4 * np.sin(2 * a + k))
    arms = smooth(arms, -.25, .9)
    rim = smooth(1 - r, .02, .22); core = smooth(r, .02, .3)
    write("portal", np.dstack([np.ones((n, n, 3)), np.clip(arms * rim * (.35 + .65 * core) + np.exp(-(r / .16) ** 2) * .8, 0, 1)]))
    wob = r + .03 * np.sin(5 * a + 1) + .02 * np.sin(11 * a + 2) + .012 * np.sin(23 * a)
    ring = np.exp(-((wob - .8) / .035) ** 2) + .45 * np.exp(-((wob - .8) / .11) ** 2)
    write("portal_ring", np.dstack([np.ones((n, n, 3)), np.clip(ring * smooth(1 - r, 0, .1), 0, 1)]))


flowers(); ground(); sky(); portal()
s = Image.new("RGB", (2048, 1024), (110, 150, 200))
for i, k in enumerate(("m_flowers", "m_ground", "m_sky_side", "portal", "portal_ring", "m_grass", "m_leaf", "m_sky_up")):
    q = Image.open(os.path.join(OUT, k + ".png")).convert("RGBA").resize((512, 512))
    if "portal" in k: s.paste((8, 20, 24), (i % 4 * 512, i // 4 * 512, i % 4 * 512 + 512, i // 4 * 512 + 512))
    s.paste(q, (i % 4 * 512, i // 4 * 512), q)
s.save(os.path.join(ROOT, "art", "out", "_meadow_sheet.jpg"))
