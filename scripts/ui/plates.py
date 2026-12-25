"""Панели интерфейса: рельеф из прямоугольников и скруглений, затем краска, сколы, ржавчина, царапины и свет.
Запуск: <python Blender> scripts/ui/plates.py [имя ...]   ->  art/ui/*.png"""
import os, struct, sys, zlib
import numpy as np

S = 2  # пикселей на единицу разметки
OUT = "art/ui"


def png(path, rgba):
    a = np.clip(rgba * 255 + 0.5, 0, 255).astype(np.uint8)
    h, w, c = a.shape
    raw = np.concatenate([np.zeros((h, 1), np.uint8), a.reshape(h, w * c)], 1).tobytes()
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6 if c == 4 else 2, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def blur(x, r):
    p = int(r * 3) + 1
    y = np.pad(x, p, mode="edge")
    fy, fx = np.fft.fftfreq(y.shape[0])[:, None], np.fft.rfftfreq(y.shape[1])[None]
    g = np.exp(-2 * (np.pi * r) ** 2 * (fx ** 2 + fy ** 2))
    return np.fft.irfft2(np.fft.rfft2(y) * g, y.shape)[p:-p, p:-p]


class Plate:
    def __init__(self, w, h, seed, paint=(0.215, 0.225, 0.185), radius=10, wear=1.0):
        self.W, self.H = int(w * S), int(h * S)
        self.rng = np.random.default_rng(seed)
        self.y, self.x = np.mgrid[0 : self.H, 0 : self.W].astype(np.float64)
        self.h = np.zeros((self.H, self.W))
        self.color = np.ones((self.H, self.W, 3)) * np.array(paint)
        self.wear = np.full((self.H, self.W), float(wear))
        self.gloss = np.full((self.H, self.W), 0.35)
        self.flat = np.zeros((self.H, self.W))  # 1: стекло и ткань, без ржавчины
        self.body = -self.rrect(0, 0, w, h, radius)
        self.h += 5 * smooth(0, 7 * S / 2, self.body)

    def noise(self, power, seed=None):
        r = self.rng if seed is None else np.random.default_rng(seed)
        f = np.fft.rfft2(r.normal(0, 1, (self.H, self.W)))
        d = np.hypot(np.fft.fftfreq(self.H)[:, None], np.fft.rfftfreq(self.W)[None] )
        d[0, 0] = 1
        n = np.fft.irfft2(f / d ** power, (self.H, self.W))
        return (n - n.mean()) / n.std()

    def rrect(self, x, y, w, h, r):
        cx, cy = (x + w / 2) * S, (y + h / 2) * S
        dx, dy = np.abs(self.x + 0.5 - cx) - w * S / 2 + r * S, np.abs(self.y + 0.5 - cy) - h * S / 2 + r * S
        return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r * S

    def disc(self, x, y, r):
        return np.hypot(self.x + 0.5 - x * S, self.y + 0.5 - y * S) - r * S

    def step(self, sdf, height, soft=2.0):
        self.h += height * smooth(soft * S / 2, -soft * S / 2, sdf)

    def recess(self, x, y, w, h, r=5, depth=7, color=(0.055, 0.06, 0.05), lip=True, flat=1.0):
        d = self.rrect(x, y, w, h, r)
        if lip:
            self.step(self.rrect(x - 4, y - 4, w + 8, h + 8, r + 3), 2.2, 2)
        self.step(d, -depth, 3)
        m = smooth(1, -1, d)[..., None]
        self.color = self.color * (1 - m) + np.array(color) * m
        self.flat = np.maximum(self.flat, m[..., 0] * flat)
        self.gloss = self.gloss * (1 - m[..., 0]) + 0.12 * m[..., 0]
        return d

    def raised(self, x, y, w, h, r=4, height=3):
        self.step(self.rrect(x, y, w, h, r), height, 2.5)

    def groove(self, x, y, w, h):
        self.step(self.rrect(x, y, w, h, 0.6), -2.4, 1.2)

    def screw(self, x, y, r=5.5, turn=None):
        d = self.disc(x, y, r + 1.4)
        self.step(d, -2.0, 1.5)
        d = self.disc(x, y, r)
        self.step(d, 3.6, 2)
        a = self.rng.uniform(0, 3.14) if turn is None else turn
        u = (self.x - x * S) * np.cos(a) + (self.y - y * S) * np.sin(a)
        v = -(self.x - x * S) * np.sin(a) + (self.y - y * S) * np.cos(a)
        slot = np.maximum(np.abs(v) - 0.9 * S, np.abs(u) - r * 0.8 * S)
        self.step(slot, -3, 1)
        m = smooth(1, -1, d)[..., None]
        self.color = self.color * (1 - m) + np.array((0.30, 0.29, 0.26)) * m
        self.gloss = np.maximum(self.gloss, m[..., 0] * 0.8)

    def rivet(self, x, y, r=3):
        d = self.disc(x, y, r) / (r * S)
        self.h += 3.4 * np.sqrt(np.clip(1 - (d + 1) ** 2, 0, 1))

    def scratches(self, n, strength=1.0):
        out = np.zeros_like(self.h)
        for _ in range(n):
            L = self.rng.exponential(60) * S / 2 + 8
            a = self.rng.normal(0.5, 0.5) * (1 if self.rng.random() < 0.7 else -1)
            x0, y0 = self.rng.uniform(0, self.W), self.rng.uniform(0, self.H)
            t = np.arange(0, L, 0.5)
            bend = self.rng.normal(0, 0.0015)
            xs, ys = x0 + t * np.cos(a + bend * t), y0 + t * np.sin(a + bend * t)
            ok = (xs >= 0) & (xs < self.W) & (ys >= 0) & (ys < self.H)
            v = self.rng.uniform(0.25, 1) * np.sin(np.pi * t / L)
            np.maximum.at(out, (ys[ok].astype(int), xs[ok].astype(int)), v[ok])
        return np.clip(blur(out, 0.55) * 2.0, 0, 1) * strength

    def render(self, rust=1.0, scratch=260, alpha=None, light=1.0):
        big, mid, fine = self.noise(1.7), self.noise(1.15), self.noise(0.35)
        hh = self.h + 0.10 * mid + 0.05 * fine * (1 - self.flat * 0.6)
        dents = self.noise(2.2)
        hh += 0.9 * np.clip(dents - 1.2, 0, 1.5) * -1 * (1 - self.flat)
        edge = self.h - blur(self.h, 3.2 * S)
        cavity = np.clip(blur(self.h, 5 * S) - self.h, 0, 6) / 6
        metal = 1 - self.flat
        out_edge = np.clip(1 - self.body / (9 * S), 0, 1)
        chip_f = 0.62 * mid + 0.34 * big + 0.95 * np.clip(edge, 0, 2) + 0.9 * out_edge
        chips = smooth(1.75, 2.02, chip_f * self.wear) * metal
        rust_f = 0.75 * big + 0.42 * mid + 1.1 * np.clip(edge, 0, 2) + 0.95 * out_edge + 0.9 * cavity
        rusty = smooth(1.45, 2.5, rust_f) * metal * rust
        # потёки ржавчины вниз
        drip = rusty * smooth(0.7, 1.6, self.noise(0.9))
        run = np.zeros_like(drip)
        for k in range(1, 26):
            run = np.maximum(run, np.roll(drip, k * 2, 0) * (1 - k / 26))
        run = blur(run, 1.0) * metal
        scr = self.scratches(int(scratch))
        c = self.color * (1 + 0.075 * big + 0.05 * mid + 0.035 * fine)[..., None]
        lerp = lambda a, b, m: a * (1 - m[..., None]) + np.array(b) * m[..., None]
        c = lerp(c, (0.17, 0.095, 0.05), 0.42 * run)
        primer = (0.33, 0.315, 0.28)
        c = lerp(c, primer, chips * 0.75)
        tone = np.clip(0.5 + 0.3 * mid + 0.15 * fine, 0, 1)[..., None]
        rustc = np.array((0.17, 0.085, 0.045)) * (1 - tone) + np.array((0.31, 0.175, 0.095)) * tone
        rm = (np.clip(rusty * (0.55 + 0.35 * tone[..., 0]) + 0.35 * chips * smooth(0, 1, big), 0, 0.9))[..., None]
        c = c * (1 - rm) + rustc * rm
        c = lerp(c, (0.44, 0.43, 0.39), scr * (0.35 * metal + 0.05))
        hh -= 0.8 * scr * metal + 0.9 * chips * 0.6
        gy, gx = np.gradient(blur(hh, 0.6))
        nz = 1 / np.sqrt(1 + (gx * 0.95) ** 2 + (gy * 0.95) ** 2)
        lx, ly, lz = -0.42, -0.66, 0.62
        diff = np.clip((-gx * 0.95 * lx - gy * 0.95 * ly + lz) * nz, 0, 2)
        hx, hy, hz = np.array((lx, ly, lz + 1)) / np.linalg.norm((lx, ly, lz + 1))
        spec = np.clip((-gx * 0.95 * hx - gy * 0.95 * hy + hz) * nz, 0, 1) ** 26
        glossy = self.gloss * (1 - 0.7 * rm[..., 0]) + 0.35 * chips
        ao = 1 - 0.62 * cavity
        gx2 = (self.x / self.W - 0.42) * 1.0
        gy2 = (self.y / self.H - 0.30) * 1.1
        fall = 1.10 - 0.42 * np.clip(gx2 ** 2 + gy2 ** 2, 0, 1)
        lit = c * (0.30 + 1.13 * diff)[..., None] * (ao * fall)[..., None] + (spec * glossy * 0.20 * metal)[..., None] * np.array((1, 0.97, 0.88))
        lit = np.clip(lit * 1.12 * light, 0, 1) ** 0.86
        a = smooth(-1, 1, self.body) if alpha is None else alpha
        return np.dstack([lit, a])


def corner_screws(p, w, h, d=15, r=5.5):
    for x, y in ((d, d), (w - d, d), (d, h - d), (w - d, h - d)):
        p.screw(x, y, r)


# ------------------------------------------------------------------ растяжимые части (9-slice) и КПК
def plate():  # корпус панели: края 26
    p = Plate(960, 560, 11)
    p.step(p.rrect(13, 13, 934, 534, 5), -1.6, 2)
    for y in (100, 220, 340, 460):
        p.rivet(6.5, y, 2.4); p.rivet(953.5, y, 2.4)
    corner_screws(p, 960, 560, 12, 5)
    return p.render(scratch=420)


def recess():  # окно: края 16, вокруг прозрачно
    p = Plate(320, 220, 31, radius=9)
    p.body = -p.rrect(0, 0, 320, 220, 9)
    p.h[:] = 3.2 * smooth(0, 4, p.body)
    d = p.recess(7, 7, 306, 206, 5, 7, lip=False)
    return p.render(scratch=34)


def strip():  # выпуклая планка заголовка: края 12
    p = Plate(480, 38, 47, paint=(0.235, 0.245, 0.20), radius=5, wear=0.9)
    return p.render(scratch=70)


def pda():
    p = Plate(960, 560, 71, paint=(0.115, 0.12, 0.105), radius=34, wear=0.72)
    p.step(p.rrect(26, 20, 908, 520, 26), 2.5, 5)
    p.step(p.rrect(66, 30, 790, 500, 14), -2.5, 4)
    p.recess(80, 44, 762, 472, 6, 6, (0.035, 0.05, 0.04), lip=False)
    for i in range(5):  # кнопки справа
        p.recess(872, 150 + i * 46, 46, 34, 8, 3, (0.05, 0.052, 0.046), lip=False, flat=0.6)
        p.raised(876, 153 + i * 46, 38, 28, 7, 5)
    for i in range(7):  # динамик
        p.step(p.rrect(874, 58 + i * 9, 42, 3.4, 1.7), -5, 1)
    d = p.disc(895, 440, 23)
    p.step(d, -3, 2); p.step(p.disc(895, 440, 20), 6, 4); p.step(p.disc(895, 440, 8), -3, 4)
    for i in range(9):  # рёбра слева
        p.step(p.rrect(30, 120 + i * 36, 22, 20, 4), 3, 3)
    for x, y in ((40, 36), (920, 36), (40, 524), (920, 524)):
        p.screw(x, y, 7)
    p.screw(894, 500, 5)
    return p.render(rust=0.35, scratch=420)


# ------------------------------------------------------------------ мелкие части
def slot():
    p = Plate(66, 66, 5, paint=(0.115, 0.12, 0.10), radius=4, wear=0.7)
    p.recess(4, 4, 58, 58, 3, 4, (0.075, 0.08, 0.068), lip=False, flat=0.75)
    return p.render(rust=0.35, scratch=9)


def button():
    p = Plate(160, 40, 9, paint=(0.27, 0.275, 0.235), radius=4, wear=0.85)
    p.step(p.rrect(5, 5, 150, 30, 3), 1.6, 2)
    return p.render(rust=0.6, scratch=26)


def tab():
    p = Plate(160, 34, 19, paint=(0.13, 0.15, 0.12), radius=3, wear=0.3)
    return p.render(rust=0.0, scratch=8)


def weapon():  # табличка оружия на HUD
    p = Plate(300, 104, 83, radius=7)
    p.recess(12, 12, 176, 56, 4, 5)
    p.recess(198, 12, 90, 56, 4, 5, (0.05, 0.062, 0.045))
    p.recess(12, 78, 276, 6, 2, 3, lip=False)
    p.recess(12, 90, 276, 4, 1.5, 3, lip=False)
    corner_screws(p, 300, 104, 5.6, 3)
    return p.render(scratch=60)


def ring():  # корпус мини-карты, окно прозрачное
    w = 184
    p = Plate(w, w, 91, radius=92)
    c = w / 2
    p.body = -p.disc(c, c, 91)
    p.h[:] = 5 * smooth(0, 7, p.body)
    p.step(p.disc(c, c, 77), 2.2, 2)
    p.step(p.disc(c, c, 72), -9, 3)
    for i in range(24):
        a = i * np.pi / 12
        if i % 6 == 0:
            p.rivet(c + 84 * np.sin(a), c - 84 * np.cos(a), 3.6)
        else:
            p.step(p.disc(c + 84 * np.sin(a), c - 84 * np.cos(a), 1.0), -2, 1)
    img = p.render(scratch=50)
    img[..., 3] = smooth(-1, 1, p.body) * smooth(-1.5, 1.5, p.disc(c, c, 71))
    return img


def glass():  # блик и царапины поверх экрана КПК
    p = Plate(762, 472, 99, radius=6)
    n, m = p.noise(1.8), p.noise(1.0)
    s = p.scratches(150)
    u = (p.x / p.W) * 0.9 + (p.y / p.H)
    sheen = 0.075 * smooth(0.42, 0.40, u) * smooth(0, 0.45, u) + 0.05 * smooth(0.50, 0.485, u) * smooth(0.455, 0.47, u)
    ex, ey = np.minimum(p.x, p.W - p.x) / (46 * S), np.minimum(p.y, p.H - p.y) / (46 * S)
    dark = 0.55 * (1 - smooth(0, 1, np.minimum(ex, 1) * 0.5 + 0.5 * np.minimum(ex, ey)))
    dust = 0.03 * np.clip(n * 0.6 + m * 0.5, 0, 2)
    light = sheen + dust + 0.13 * s
    lines = 0.055 * ((p.y.astype(int) // 2) % 2)
    a = np.clip(light + dark + lines, 0, 1)
    v = light / np.maximum(a, 1e-4)
    return np.dstack([v * 0.86, v * 0.95, v * 0.80, a * smooth(-1, 1, p.body)])


def grunge():  # грязь поверх затемнения: титульный экран, загрузка
    p = Plate(960, 560, 123, radius=0)
    n, m, f = p.noise(1.9), p.noise(1.2), p.noise(0.5)
    a = np.clip(0.10 + 0.07 * n + 0.05 * m + 0.02 * f, 0, 0.5)
    s = p.scratches(160)
    k = np.clip(0.10 * s, 0, 1)
    t = np.clip(a + k, 1e-4, 1)
    return np.dstack([(k * 0.8 + a * 0.05) / t, (k * 0.78 + a * 0.05) / t, (k * 0.68 + a * 0.04) / t, t])


ALL = dict(plate=plate, recess=recess, strip=strip, pda=pda, slot=slot, button=button, tab=tab, weapon=weapon, ring=ring, glass=glass, grunge=grunge)
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or ALL:
        png(f"{OUT}/{name}.png", ALL[name]())
        print(name)
