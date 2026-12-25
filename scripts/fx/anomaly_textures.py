"""Текстуры эффектов аномалий. Запуск: python scripts/fx/anomaly_textures.py -> art/fx/*.png
Всё нарисовано кодом, внешних источников нет."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "fx")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def noise(shape, scales, seed):
    r = np.random.default_rng(seed)
    out = np.zeros(shape)
    for s, w in scales:
        n = gaussian_filter(r.standard_normal(shape), s, mode="wrap")
        out += w * n / n.std()
    out -= out.min()
    return out / out.max()


def save(name, rgb, a):
    rgb = np.clip(rgb, 0, 1)
    a = np.clip(a, 0, 1)
    img = np.dstack([rgb, a[..., None]])
    Image.fromarray((img * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))


def ramp(t, stops):
    t = np.clip(t, 0, 1)
    xs = [s[0] for s in stops]
    return np.dstack([np.interp(t, xs, [s[1][c] for s in stops]) for c in range(3)])


def flame():
    """8x8 кадров: язык пламени рождается, рвётся и гаснет."""
    n, f = 8, 128
    sheet_c = np.zeros((n * f, n * f, 3))
    sheet_a = np.zeros((n * f, n * f))
    big = noise((512, 512), [(3, 0.35), (8, 0.7), (18, 1.0)], 3)
    warp = noise((512, 512), [(10, 1), (24, 1)], 4) - 0.5
    y, x = np.mgrid[0:f, 0:f] / (f - 1)
    for i in range(n * n):
        t = i / (n * n - 1)
        up = i * 5.0
        wx = x + 0.28 * (1 - y) * map_coordinates(warp, [(y * f * 1.2 + up * 1.3) % 512, (x * f) % 512], order=1, mode="wrap")
        body = np.interp(1 - y, [0, 0.06, 0.25, 0.6, 1.0], [0.0, 0.26, 0.34, 0.2, 0.02])
        d = 1 - np.abs(wx - 0.5) / np.maximum(body, 1e-3)
        tex = map_coordinates(big, [(y * f * 1.4 + up * 2) % 512, (wx * f * 1.6 + 200) % 512], order=1, mode="wrap")
        birth = min(1, t / 0.12)
        erode = 0.18 + 0.75 * max(0, t - 0.25) / 0.75 + 0.25 * (1 - y)
        v = np.clip(d, 0, 1) ** 0.7 * 0.8 + tex * 0.75 - erode - 0.35
        v = np.clip(v * 2.2, 0, 1) * birth
        v *= np.clip(np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) / 0.05, 0, 1)
        c = ramp(v * (1 - 0.35 * t), [(0, (0.35, 0.04, 0.01)), (0.35, (0.95, 0.28, 0.04)), (0.7, (1, 0.66, 0.2)), (1, (1, 0.96, 0.75))])
        r, q = divmod(i, n)
        sheet_c[r * f:(r + 1) * f, q * f:(q + 1) * f] = c
        sheet_a[r * f:(r + 1) * f, q * f:(q + 1) * f] = v ** 0.8
    save("flame.png", sheet_c, sheet_a)


def bolt(name, seed):
    """Молния вдоль X с ветками; Beam тянет её между точками."""
    w, h = 1024, 256
    r = np.random.default_rng(seed)
    core = np.zeros((h, w))

    def draw(x0, y0, x1, y1, wide, rough):
        pts = [(x0, y0), (x1, y1)]
        amp = rough
        while len(pts) < 200:
            new = [pts[0]]
            for a, b in zip(pts, pts[1:]):
                new.append(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + r.normal() * amp))
                new.append(b)
            pts = new
            amp *= 0.55
        for a, b in zip(pts, pts[1:]):
            k = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 2) + 1
            for t in np.linspace(0, 1, k):
                px, py = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                if 0 <= px < w and 2 <= py < h - 2:
                    core[int(py), int(px)] = max(core[int(py), int(px)], wide)
        return pts

    main = draw(0, h / 2, w - 1, h / 2, 1.0, 34)
    for _ in range(9):
        p = main[r.integers(20, len(main) - 60)]
        draw(p[0], p[1], p[0] + r.uniform(90, 260), p[1] + r.choice([-1, 1]) * r.uniform(30, 95), 0.55, 12)
    line = gaussian_filter(core, 1.4)
    line /= line.max()
    halo = gaussian_filter(core, 7)
    halo /= halo.max()
    wide = gaussian_filter(core, 18)
    wide /= wide.max()
    a = np.clip(line * 1.6 + halo * 0.55 + wide * 0.22, 0, 1)
    edge = np.clip(np.minimum(np.arange(h), h - 1 - np.arange(h)) / 20, 0, 1)[:, None]
    c = ramp(line * 1.5, [(0, (0.3, 0.55, 1)), (0.5, (0.65, 0.85, 1)), (1, (1, 1, 1))])
    save(name, c, a * edge)


def polar(n):
    y, x = (np.mgrid[0:n, 0:n] - (n - 1) / 2) / ((n - 1) / 2)
    return np.hypot(x, y), np.arctan2(y, x)


def around(tex, rad, ang, turns=1.0, shift=0.0):
    k = tex.shape[0]
    return map_coordinates(tex, [(rad * k * 0.6) % k, ((ang / (2 * np.pi) + shift) * k * turns) % k], order=1, mode="wrap")


def ring():
    n = 512
    r, a = polar(n)
    tex = noise((512, 512), [(4, 0.5), (12, 1)], 11)
    n1 = around(tex, r * 0.5, a, 2)
    front = np.exp(-((r - 0.86) / 0.035) ** 2)
    tail = np.clip((r - 0.35) / 0.5, 0, 1) ** 2.5 * (r < 0.88) * (0.35 + 0.75 * n1)
    v = (front * (0.6 + 0.5 * n1) + tail * 0.55) * np.clip((0.99 - r) / 0.05, 0, 1)
    save("ring.png", np.ones((n, n, 3)), v)


def vortex():
    n = 1024
    r, a = polar(n)
    tex = noise((512, 512), [(3, 0.4), (9, 0.8), (22, 1)], 21)
    v = np.zeros((n, n))
    for turns, twist, w in ((3, 2.6, 0.6), (5, 3.4, 0.5)):
        v += w * around(tex, r * 0.25, a + twist * np.log(r + 0.08), turns)
    v = np.clip((v - 0.5) * 2.6, 0, 1)
    v *= np.clip((1 - r) / 0.45, 0, 1) ** 1.2 * np.clip(r / 0.12, 0, 1)
    dark = np.exp(-(r / 0.2) ** 2) * 0.75
    c = np.ones((n, n, 3)) * (0.62 - 0.4 * np.exp(-(r / 0.3) ** 2))[..., None] * np.array([1, 0.97, 0.9])
    save("vortex.png", c, np.maximum(v * 0.85, dark))


def bubble():
    n = 128
    r, _ = polar(n)
    y, x = (np.mgrid[0:n, 0:n] - 63.5) / 63.5
    rim = np.exp(-((r - 0.8) / 0.09) ** 2)
    shine = np.exp(-(((x + 0.32) / 0.16) ** 2 + ((y + 0.38) / 0.11) ** 2))
    v = np.clip(rim * 0.75 + (r < 0.82) * 0.14 + shine, 0, 1) * (r < 0.97)
    c = np.ones((n, n, 3)) * np.clip(0.75 + shine, 0, 1)[..., None]
    save("bubble.png", c, v)


def wisp():
    """4x4 клуба: дымка, пар, пыль. Белые, цвет задаёт игра."""
    n, f = 4, 256
    sheet = np.zeros((n * f, n * f))
    big = noise((512, 512), [(5, 0.35), (14, 0.8), (34, 1)], 31)
    r, _ = polar(f)
    y, x = np.mgrid[0:f, 0:f]
    for i in range(n * n):
        sx, sy = rng.integers(0, 512, 2)
        t = big[(y + sy) % 512, (x + sx) % 512]
        v = np.clip(1 - r / 0.95, 0, 1) ** 1.1 * 1.35 + (t - 0.55) * 1.3 - 0.25
        q, p = divmod(i, n)
        sheet[q * f:(q + 1) * f, p * f:(p + 1) * f] = np.clip(v, 0, 1) * np.clip((0.98 - r) / 0.1, 0, 1)
    save("wisp.png", np.ones((n * f, n * f, 3)), sheet)


def psi():
    """Кольца на воде вокруг глаза: пси-поле."""
    n = 1024
    r, a = polar(n)
    tex = noise((512, 512), [(8, 0.6), (20, 1)], 41)
    w = around(tex, r * 0.4, a, 1) - 0.5
    rr = r + 0.09 * w
    v = np.clip(np.sin(rr * 42) * 1.4 - 0.55, 0, 1) * np.clip((1 - r) / 0.5, 0, 1) * np.clip(r / 0.1, 0, 1)
    v = np.maximum(v * (0.35 + 0.8 * around(tex, r * 0.2, a, 3)), 0.55 * np.exp(-(r / 0.13) ** 2))
    save("psi.png", np.ones((n, n, 3)), v)


if __name__ == "__main__":
    flame()
    bolt("bolt_a.png", 5)
    bolt("bolt_b.png", 17)
    ring()
    vortex()
    bubble()
    wisp()
    psi()
