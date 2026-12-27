"""Бесшовные материалы мира. Цвет нейтральный: оттенок задаёт Color детали или террейна.
blender -b --factory-startup --python scripts/blender/materials.py -- <группа>   (build | detail | ground | soil | rest | rest2 | npp), группы можно запускать одновременно"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from zonelib import *

N = 1024
GROUP = sys.argv[sys.argv.index("--") + 1]
DONE = []


def out(name, col, h, bump, rough, metal=None, light=.62):
    # средняя яркость приводится к light, чтобы цвет детали не темнел
    lum = (col ** 2.2 @ np.array([.2126, .7152, .0722])).mean() ** (1 / 2.2)
    col = np.clip(col * (light / lum), 0, 1)
    c = save(name + "_c", col)
    n = save(name + "_n", normal_map(h, bump), False)
    orm = np.dstack([np.ones((N, N)), np.clip(rough, 0, 1), np.zeros((N, N)) if metal is None else metal])
    o = save(name + "_orm", orm, False)
    DONE.append((name, c, n, o))


def g(v):
    return np.array([v, v, v], float)


def cracks(n, seed, width=.02, warp=.25):
    f1, f2 = worley(N, N, n, seed, warp * 4)
    return 1 - smooth(f2 - f1, 0, width * (.4 + 1.6 * noise(N, N, 9, seed + 1, 4)))


def streaks(seed, lo=.55, hi=.85):
    return smooth(noise(N, N, 26, seed, 4, .6, stretch=(16, 1)), lo, hi)


def concrete():
    big, fine = noise(N, N, 3, 1), noise(N, N, 60, 2, 4, .6)
    f1, _ = worley(N, N, 16000, 3, .9)
    pores = 1 - smooth(f1, .05, .2)
    pores *= smooth(noise(N, N, 14, 4, 6, .65), .56, .8)
    cr = cracks(7, 5, .016) * smooth(noise(N, N, 3, 6), .5, .68)
    seam = np.zeros((N, N)); seam[(np.arange(N) % 512) < 5, :] = 1  # следы опалубки
    chip = smooth(noise(N, N, 8, 7, 6, .6), .7, .76)
    st = streaks(8)
    col = ramp(big * .6 + fine * .4, (0, g(.44)), (.5, g(.6)), (1, g(.74)))
    col = mix(col, rgb(120, 112, 98), chip * .55)
    col = mix(col, rgb(62, 60, 54), st * .5)
    col = mix(col, rgb(84, 92, 66), smooth(noise(N, N, 5, 9, 6, .6), .66, .9) * .35)
    col = mix(col, rgb(48, 47, 44), np.maximum(cr * .75, np.maximum(pores * .4, seam * .4)))
    h = big * .2 + fine * .18 - pores * .2 - cr * .5 - seam * .3 - chip * .45
    out("Concrete", col, h, 5, .84 + .12 * fine - st * .22)


def plaster():
    fine = noise(N, N, 50, 12, 5, .6); big = noise(N, N, 3, 13)
    peel = smooth(noise(N, N, 3, 14, 8, .6), .645, .67)
    edge = smooth(noise(N, N, 3, 14, 8, .6), .625, .645) - peel
    f1, f2 = worley(N, N, 420, 15, 1.1)
    craq = (1 - smooth(f2 - f1, 0, .05)) * smooth(noise(N, N, 5, 18, 5), .45, .7)
    paint = ramp(big * .5 + fine * .5, (0, g(.62)), (1, g(.8)))
    paint = mix(paint, g(.36), craq * .4)
    under = ramp(fine, (0, rgb(122, 114, 102)), (1, rgb(168, 158, 142)))
    col = mix(paint, under, peel)
    col = mix(col, g(.88), edge * .3)
    damp = smooth(noise(N, N, 2, 19, 6, .6), .45, .75)
    col = mix(col, rgb(112, 108, 92), damp * .45)
    col = mix(col, rgb(70, 64, 52), streaks(16) * .5)
    h = (1 - peel) * .55 + fine * .16 - craq * .12 * (1 - peel)
    out("Plaster", col, h, 5, .78 + .16 * peel + .05 * fine)


def brick():
    rng = np.random.default_rng(21); rows, cols = 16, 8
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    wob = (noise(N, N, 24, 22, 4) - .5) * 7; wob2 = (noise(N, N, 24, 23, 4) - .5) * 7
    y, x = (yy + wob) % N, (xx + wob2) % N
    bh, bw = N / rows, N / cols
    r = (y // bh).astype(int); sx = (x + (r % 2) * bw / 2) % N; c = (sx // bw).astype(int)
    dy, dx = np.minimum(y % bh, bh - y % bh), np.minimum(sx % bw, bw - sx % bw)
    m = smooth(np.minimum(dy, dx), 3.5, 8)  # 1 кирпич, 0 шов
    tone = rng.random((rows, cols))[r % rows, c % cols]; deep = rng.random((rows, cols))[c % cols, r % cols] if False else rng.random((rows, cols))[r % rows, c % cols]
    fine = noise(N, N, 60, 24, 5, .6)
    lost = (deep > .9) * smooth(noise(N, N, 10, 25), .3, .5)
    bc = ramp(np.clip(tone * .65 + fine * .35, 0, 1), (0, rgb(104, 78, 68)), (.5, rgb(146, 110, 95)), (1, rgb(170, 138, 122)))
    bc = mix(bc, rgb(70, 60, 54), lost * .8)
    col = mix(rgb(136, 130, 118) * (.65 + fine[..., None] * .5), bc, m)
    col = mix(col, rgb(196, 190, 178), smooth(noise(N, N, 5, 26, 6, .6), .66, .82) * .35)  # высолы
    col = mix(col, rgb(52, 48, 42), streaks(27, .58, .9) * .5)
    h = m * (.62 + tone * .12 - lost * .55) + fine * .2
    out("Brick", col, h, 5, .86 + .1 * fine)


def planks():
    k = 8; rng = np.random.default_rng(31)
    xx = np.tile(np.arange(N), (N, 1)); i = xx // (N // k); d = xx % (N // k)
    gap = 1 - smooth(np.minimum(d, N // k - d).astype(float), 1.5, 5)
    shift = rng.integers(0, N, k); base = noise(N, N, 70, 32, 5, .62, stretch=(18, 1)); swirl = noise(N, N, 12, 33, 4, stretch=(5, 1))
    gr = base.copy(); sw = swirl.copy()
    for j in range(k):
        s = slice(j * N // k, (j + 1) * N // k)
        gr[:, s] = np.roll(base[:, s], shift[j], 0); sw[:, s] = np.roll(swirl[:, s], shift[j], 0)
    tone = rng.random(k)[i]
    ring = .5 + .5 * np.sin(sw * 40)
    split = smooth(gr, .74, .82)
    v = np.clip(gr * .55 + ring * .15 + tone * .3, 0, 1)
    col = ramp(v, (0, rgb(76, 66, 56)), (.45, rgb(132, 120, 106)), (1, rgb(178, 168, 152)))
    f1, _ = worley(N, N, 9, 34, .3); knot = 1 - smooth(f1, .04, .09)
    nail = np.zeros((N, N)); yy = np.arange(N)
    for j in range(k):
        for y0 in (90, 602):
            for x0 in (32, 96):
                nail = np.maximum(nail, 1 - smooth(np.hypot(yy[:, None] - y0 - rng.integers(-8, 8), xx - (j * 128 + x0)), 3.5, 6))
    halo = smooth(noise(N, N, 3, 36), .4, .9)
    col = mix(col, rgb(48, 38, 30), np.maximum(knot * .8, np.maximum(gap, split * .6)))
    col = mix(col, rgb(70, 48, 34), nail)
    col = mix(col, rgb(82, 88, 62), smooth(noise(N, N, 5, 37, 6), .66, .85) * .4 * halo)
    h = .6 + gr * .3 - gap * .8 - split * .25 + tone * .12 - nail * .1
    out("WoodPlanks", col, h, 5, .82 + .12 * gr)


def wood():
    gr = noise(N, N, 60, 41, 5, .62, stretch=(16, 1)); sw = noise(N, N, 7, 42, 4, stretch=(6, 1))
    ring = .5 + .5 * np.sin(sw * 60 + gr * 3); split = smooth(gr, .75, .84)
    col = ramp(gr * .6 + ring * .4, (0, rgb(84, 70, 58)), (.5, rgb(136, 118, 100)), (1, rgb(172, 156, 136)))
    col = mix(col, rgb(40, 32, 26), split * .75)
    col = mix(col, rgb(70, 72, 62), smooth(noise(N, N, 4, 43, 6), .6, .85) * .4)
    out("Wood", col, gr * .5 + ring * .15 - split * .4, 5, .8 + .12 * gr)


def rust():
    a = noise(N, N, 5, 51, 7, .6); b = noise(N, N, 16, 52, 6, .62); fine = noise(N, N, 70, 53, 4, .65)
    v = a * .5 + b * .35 + fine * .15
    v = (v - v.min()) / (v.max() - v.min())
    col = ramp(v, (0, rgb(40, 31, 27)), (.35, rgb(80, 56, 44)), (.6, rgb(116, 78, 57)), (.82, rgb(140, 102, 76)), (1, rgb(160, 130, 102)))
    paint = smooth(noise(N, N, 6, 54, 7, .6), .55, .575); lip = smooth(noise(N, N, 6, 54, 7, .6), .53, .55) - paint
    pc = ramp(fine * .5 + a * .5, (0, rgb(108, 116, 108)), (1, rgb(152, 158, 146)))
    col = mix(col, pc, paint)
    col = mix(col, rgb(60, 36, 26), np.maximum(lip * .8, streaks(55, .6, .85) * .55))
    h = v * .35 + paint * .4 + fine * .12
    out("CorrodedMetal", col, h, 5, .88 - paint * .3 + .08 * fine, paint * .15 + (1 - paint) * .1, light=.5)


def metal():
    br = noise(N, N, 90, 61, 3, .6, stretch=(1, 22)); big = noise(N, N, 4, 62, 5); fine = noise(N, N, 60, 63, 4)
    rng = np.random.default_rng(64); sc = np.zeros((N, N))
    for _ in range(130):
        x, y, an, L = rng.random() * N, rng.random() * N, rng.random() * 3.14, rng.integers(20, 170)
        t = np.arange(L); sc[((y + np.sin(an) * t).astype(int)) % N, ((x + np.cos(an) * t).astype(int)) % N] = rng.uniform(.4, 1)
    rs = smooth(noise(N, N, 8, 65, 7, .62), .64, .72)
    col = ramp(br * .4 + big * .6, (0, g(.46)), (1, g(.66)))
    col = mix(col, g(.85), sc * .6)
    col = mix(col, rgb(104, 68, 46) * (.6 + fine[..., None] * .8), rs * .9)
    col = mix(col, g(.24), streaks(66, .62, .9) * .45)
    out("Metal", col, br * .1 - sc * .3 + rs * fine * .5, 3, .42 + .2 * big + rs * .4 - sc * .15, .75 * (1 - rs))


def plate():
    yy, xx = np.mgrid[0:N, 0:N].astype(float); h = np.zeros((N, N)); p = 128
    for ox, oy, s in ((32, 32, 1), (96, 96, 1), (96, 32, -1), (32, 96, -1)):
        dx, dy = (xx - ox + p / 2) % p - p / 2, (yy - oy + p / 2) % p - p / 2
        u, w = (dx + s * dy) * .7071, (dx - s * dy) * .7071
        h = np.maximum(h, 1 - smooth(np.hypot(u / 27, w / 7.5), .72, 1.0))
    fine = noise(N, N, 60, 71, 5); d = smooth(noise(N, N, 6, 72, 7, .6), .48, .7)
    col = ramp(fine, (0, g(.44)), (1, g(.6))); col = mix(col, g(.8), h * .6)
    col = mix(col, rgb(88, 62, 44) * (.6 + fine[..., None] * .8), d * (1 - h * .7) * .85)
    out("DiamondPlate", col, h * .6 + fine * .06, 5, .5 + d * .4 * (1 - h), .7 * (1 - d))


def fabric():
    yy, xx = np.mgrid[0:N, 0:N]; t = 2 * np.pi * 128 / N
    wv = np.where(((xx // 8) + (yy // 8)) % 2 == 0, np.abs(np.sin(xx * t / 2)), np.abs(np.sin(yy * t / 2)))
    fold = noise(N, N, 5, 81, 4, stretch=(2.5, 1)); fine = noise(N, N, 80, 82, 3); dirt = smooth(noise(N, N, 5, 83, 7, .6), .5, .8)
    col = ramp(wv * .5 + fine * .25 + fold * .25, (0, g(.4)), (1, g(.74))); col = mix(col, rgb(92, 78, 60), dirt * .5)
    out("Fabric", col, wv * .14 + fold * 1.6, 5, .92 + .06 * fine)


def leather():
    f1, f2 = worley(N, N, 16000, 91, .6); cell = smooth(f2 - f1, 0, .3); big = noise(N, N, 5, 92, 6); wear = smooth(noise(N, N, 7, 93, 7, .6), .6, .75)
    col = ramp(cell * .4 + big * .6, (0, g(.4)), (1, g(.64))); col = mix(col, rgb(170, 148, 122), wear * .5)
    out("Leather", col, cell * .25 + big * .4 - wear * .1, 5, .5 + .3 * wear + .1 * big)


def painted():
    big, fine = noise(N, N, 4, 101, 6), noise(N, N, 70, 102, 4); ch = smooth(noise(N, N, 9, 103, 7, .64), .72, .74)
    col = ramp(big * .5 + fine * .5, (0, g(.54)), (1, g(.72))); col = mix(col, g(.3), ch * .8); col = mix(col, rgb(84, 78, 64), streaks(104, .6, .9) * .4)
    out("Plastic", col, fine * .06 - ch * .3 + big * .1, 3, .6 + .2 * big + ch * .2)


def rock(name, seed, n, stretch):
    f1, f2 = worley(N, N, n, seed, 1.0); w = noise(N, N, 6, seed + 1, 7, .58, stretch=stretch); fine = noise(N, N, 50, seed + 2, 5, .62)
    cr = 1 - smooth(f2 - f1 + (w - .5) * .4, 0, .1); h = w * 1.4 + fine * .3 - cr * .5 + f1 * .3
    v = (h - h.min()) / (h.max() - h.min())
    col = ramp(v, (0, rgb(62, 58, 54)), (.5, rgb(128, 124, 116)), (1, rgb(178, 174, 164)))
    col = mix(col, rgb(96, 104, 70), smooth(noise(N, N, 5, seed + 3, 7), .6, .8) * .5); col = mix(col, rgb(160, 158, 140), smooth(noise(N, N, 14, seed + 4, 5), .74, .8) * .5)
    out(name, col, h, 6, .84 + .12 * fine)


def debris(seed, count, size, cols, base_h, col, h, lift=.25, long=1.9):
    """Разбросанные листья, травинки или камешки поверх грунта."""
    rng = np.random.default_rng(seed)
    for _ in range(count):
        L = rng.uniform(*size); W = L / rng.uniform(long * .8, long * 1.25); a = rng.random() * np.pi; R = int(L) + 2
        yy, xx = np.mgrid[-R:R + 1, -R:R + 1].astype(float); u = xx * np.cos(a) + yy * np.sin(a); w = -xx * np.sin(a) + yy * np.cos(a)
        w = w + (u / L) ** 2 * W * rng.uniform(-1, 1)
        m = 1 - smooth(np.abs(w) / np.maximum(W * (1 - (u / L) ** 2), .3), .75, 1.1); m[np.abs(u) >= L] = 0
        cy, cx = rng.integers(0, N, 2); iy, ix = (np.arange(-R, R + 1) + cy) % N, (np.arange(-R, R + 1) + cx) % N; ij = np.ix_(iy, ix)
        c = cols[rng.integers(len(cols))] * rng.uniform(.75, 1.2) * (.82 + .3 * (w / max(W, 1) * .5 + .5))[..., None]
        col[ij] = mix(col[ij], np.clip(c, 0, 1), m)
        h[ij] = h[ij] * (1 - m) + (h[ij].mean() + lift * rng.uniform(.5, 1)) * m


def soil(seed, wet):
    big, mid, fine = noise(N, N, 4, seed, 6), noise(N, N, 18, seed + 1, 6, .62), noise(N, N, 80, seed + 2, 4, .65)
    h = big * .6 + mid * .5 + fine * .2; h = (h - h.min()) / (h.max() - h.min())
    return ramp(h, (0, rgb(64, 54, 44)), (.5, rgb(112, 98, 82)), (1, rgb(150, 136, 118))), h, fine


STRAW = [rgb(166, 150, 108), rgb(142, 128, 88), rgb(120, 118, 78), rgb(100, 108, 66), rgb(136, 112, 78)]
LEAF = [rgb(150, 112, 62), rgb(120, 86, 54), rgb(166, 138, 80), rgb(96, 74, 54), rgb(130, 118, 74)]
STONE = [rgb(150, 146, 138), rgb(118, 114, 108), rgb(176, 170, 158), rgb(96, 90, 84)]


def grass():
    col, h, fine = soil(201, 0); col *= .8
    debris(202, 6500, (14, 38), STRAW, 0, col, h, .3, 14); debris(203, 90, (9, 18), LEAF, 0, col, h, .25)
    out("Grass", col, h, 4, .92 + .06 * fine)


def litter():
    col, h, fine = soil(211, 0); col *= .75
    debris(212, 1800, (12, 34), STRAW, 0, col, h, .2, 14); debris(213, 1500, (11, 24), LEAF, 0, col, h, .3, 1.7); debris(214, 60, (30, 80), [rgb(78, 64, 52)], 0, col, h, .5, 16)
    out("LeafyGrass", col, h, 4, .88 + .1 * fine)


def mud():
    col, h, fine = soil(221, 1); debris(222, 260, (3, 8), STONE, 0, col, h, .15, 1.2); debris(223, 220, (10, 26), STRAW, 0, col, h, .1, 14)
    pool = 1 - smooth(h, .3, .46); col = mix(col, col * .55, pool); h2 = np.maximum(h, .36)
    out("Mud", col, h2, 5, .72 - pool * .52 + .12 * fine)


def ground():
    col, h, fine = soil(231, 0); debris(232, 1500, (2.5, 9), STONE, 0, col, h, .3, 1.25); debris(233, 420, (10, 28), STRAW, 0, col, h, .15, 14)
    out("Ground", col, h, 4, .92 + .06 * fine)


def asphalt():
    fine = noise(N, N, 110, 241, 3, .7); big = noise(N, N, 3, 242, 5); f1, _ = worley(N, N, 5200, 243); st = 1 - smooth(f1, .25, .5)
    cr = np.maximum(cracks(9, 244, .035, .5), cracks(60, 245, .05, .4) * smooth(noise(N, N, 3, 246), .55, .7)); pat = smooth(noise(N, N, 3, 247, 6), .62, .66)
    col = ramp(fine * .4 + st * .35 + big * .25, (0, g(.38)), (1, g(.72))); col = mix(col, col * .7, pat); col = mix(col, rgb(56, 50, 42), cr * .95)
    out("Asphalt", col, st * .25 + fine * .15 - cr * .8 - pat * .06, 4, .86 - pat * .15 + .08 * fine)


def sand():
    fine = noise(N, N, 120, 251, 3, .7); rip = noise(N, N, 14, 252, 4, stretch=(1, 3)); col = ramp(fine * .5 + rip * .5, (0, g(.5) * [1.05, 1, .9]), (1, g(.72) * [1.05, 1, .9])); h = rip * .6 + fine * .15
    debris(253, 420, (2.5, 7), STONE, 0, col, h, .2, 1.25); out("Sand", col, h, 4, .9 + .06 * fine)


def ballast():
    """Щебень и галька: крупные камни вплотную, между ними грязь."""
    f1, f2 = worley(N, N, 900, 401, .55); d1, d2 = worley(N, N, 3600, 402, .5)
    edge = smooth(f2 - f1, .02, .3); small = smooth(d2 - d1, .03, .3); fine = noise(N, N, 90, 403, 3, .65); tone = noise(N, N, 34, 404, 2, .4)
    big = edge * (.55 + .45 * tone); h = np.maximum(big, small * .42) + fine * .06
    col = ramp(tone * .75 + fine * .25, (0, g(.4) * [1.02, 1, .95]), (.5, g(.6) * [1.02, 1, .95]), (1, g(.78)))
    col = mix(rgb(70, 62, 52) * (.8 + .4 * fine[..., None]), col, np.maximum(edge, small * .75)); col = mix(col, rgb(104, 70, 46), smooth(noise(N, N, 5, 405, 6), .62, .85) * .4)
    out("Pebble", col, h, 7, .9 + .08 * fine, light=.58)


def cobble():
    """Булыжная мостовая рядами со сбитой кладкой."""
    y, x = np.mgrid[0:N, 0:N] / N; ny, nx = 9, 9; w = (noise(N, N, 9, 411, 3) - .5) * .35; row = np.floor(y * ny + w).astype(int); px = x * nx + (row % 2) * .5 + (noise(N, N, 9, 412, 3) - .5) * .35; py = y * ny + w
    cx, cy = np.floor(px), np.floor(py); dx, dy = np.abs(px - cx - .5) * 2, np.abs(py - cy - .5) * 2; r = (dx ** 3.4 + dy ** 3.4) ** (1 / 3.4); stone = 1 - smooth(r, .74, .95); dome = np.sqrt(np.clip(1 - (r * .95) ** 2, 0, 1))
    seed = ((cx.astype(int) % nx) * 7 + (cy.astype(int) % ny) * 13) % 17 / 16.0; fine = noise(N, N, 70, 413, 4, .6); f1, _ = worley(N, N, 9000, 414, .5); pit = 1 - smooth(f1, .1, .32)
    col = ramp(seed * .5 + fine * .5, (0, g(.44)), (1, g(.72))); col = mix(rgb(66, 62, 48) * (.7 + .6 * fine[..., None]), col, stone); col = mix(col, rgb(78, 86, 56), (1 - stone) * smooth(noise(N, N, 6, 415), .45, .7) * .7); col = col * (1 - pit * .18)[..., None]
    out("Cobblestone", col, stone * (.35 + dome * .5) + fine * .1 - pit * .05, 6, .8 + .14 * fine)


def slabs():
    """Тротуарная плита 4x4 с трещинами и травой в швах."""
    k = 4; y, x = np.mgrid[0:N, 0:N] / N * k; fx, fy = x % 1, y % 1; w = (noise(N, N, 40, 421, 3) - .5) * .012; d = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)) + w; slab = smooth(d, .012, .03)
    ix, iy = x.astype(int), y.astype(int); tone = np.random.default_rng(422).random((k, k))[iy, ix]; tilt = (np.random.default_rng(423).random((k, k))[iy, ix] - .5) * (fx - .5) * .3
    fine = noise(N, N, 80, 424, 4, .62); big = noise(N, N, 4, 425); cr = cracks(10, 426, .014, .5) * smooth(noise(N, N, 3, 427), .48, .62); chip = smooth(noise(N, N, 12, 428, 5), .7, .76)
    col = ramp(tone * .35 + fine * .35 + big * .3, (0, g(.46)), (1, g(.74))); col = mix(col, rgb(96, 90, 76), chip * .5); col = mix(rgb(62, 66, 40) * (.6 + .8 * fine[..., None]), col, slab); col = mix(col, rgb(48, 46, 42), cr * .85)
    out("Pavement", col, slab * .5 + tilt * slab + fine * .1 - cr * .4 - chip * .15, 6, .88 + .08 * fine)


def rubber():
    """Старая резина: мелкая сетка трещин, белёсый налёт, пыль."""
    fine = noise(N, N, 120, 431, 3, .6); net = cracks(900, 432, .06, .8) * smooth(noise(N, N, 6, 433), .4, .65); bloom = smooth(noise(N, N, 5, 434, 6), .5, .85); st = streaks(435)
    col = ramp(fine, (0, g(.56)), (1, g(.68))); col = mix(col, rgb(196, 190, 176), bloom * .3); col = mix(col, rgb(40, 38, 36), net * .7); col = mix(col, rgb(120, 104, 82), st * .25)
    out("Rubber", col, fine * .12 - net * .3, 4, .78 + .14 * bloom, light=.6)


def cardboard():
    """Гофрокартон: рёбра, замятые углы, пятна сырости."""
    y = np.mgrid[0:N, 0:N][0] / N; rib = .5 + .5 * np.sin(y * 2 * np.pi * 64); fibre = noise(N, N, 60, 441, 4, .6, stretch=(1, 5)); big = noise(N, N, 4, 442); fold = cracks(6, 443, .012, .2); wet = smooth(noise(N, N, 3, 444, 6), .6, .64); rim = smooth(noise(N, N, 3, 444, 6), .57, .6) - wet
    col = ramp(fibre * .6 + big * .4, (0, rgb(140, 116, 86)), (1, rgb(190, 164, 128))); col = col * (1 - .06 * rib)[..., None]; col = mix(col, rgb(96, 76, 54), wet * .4 + rim * .6); col = mix(col, rgb(214, 196, 166), fold * .5)
    out("Cardboard", col, rib * .1 + fibre * .08 - fold * .3, 4, .9 + .06 * fibre)


def smooth_plastic():
    """Гладкая крашеная пластмасса: потёртости и царапины, без рисунка."""
    fine = noise(N, N, 150, 451, 2, .6); big = noise(N, N, 3, 452); scr = smooth(noise(N, N, 40, 453, 3, .55, stretch=(.6, 14)), .76, .8) * .5; dust = smooth(noise(N, N, 6, 454, 6), .55, .9)
    col = ramp(big * .6 + fine * .4, (0, g(.62)), (1, g(.7))); col = mix(col, g(.82), scr * .5); col = mix(col, rgb(134, 124, 104), dust * .16)
    out("SmoothPlastic", col, fine * .03 - scr * .1, 2, .5 + .25 * dust + .15 * scr, light=.66)


def tiles():
    """Кафель со сколами: общая карта для плитки, мрамора и гладкого камня."""
    k = 6; y, x = np.mgrid[0:N, 0:N] / N * k; fx, fy = x % 1, y % 1; d = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)); t = smooth(d, .012, .028); tone = np.random.default_rng(461).random((k, k))[y.astype(int), x.astype(int)]
    fine = noise(N, N, 60, 462, 4); craq = cracks(260, 463, .02, .3) * smooth(noise(N, N, 5, 464), .5, .7); chip = smooth(noise(N, N, 9, 465, 6), .72, .75); st = streaks(466)
    col = ramp(tone * .5 + fine * .5, (0, g(.64)), (1, g(.78))); col = mix(rgb(88, 82, 70), col, t); col = mix(col, rgb(116, 104, 88), chip); col = mix(col, rgb(90, 76, 56), craq * .45 + st * .3)
    out("CeramicTiles", col, t * .4 - chip * .35 - craq * .05 + fine * .02, 5, .34 + .5 * chip + .3 * st + .4 * (1 - t))


def grid(rows, cols, shift, seed, gap, soft):
    """Панели: номер ряда и столбца, тон, расстояние до шва (0 шов, 1 панель)."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float); bh, bw = N / rows, N / cols
    r = (yy // bh).astype(int); sx = (xx + (r % 2) * bw * shift) % N; c = (sx // bw).astype(int)
    dy, dx = np.minimum(yy % bh, bh - yy % bh), np.minimum(sx % bw, bw - sx % bw)
    tone = np.random.default_rng(seed).random((rows, cols))[r, c]
    return dy, dx, tone, smooth(np.minimum(dy, dx), gap, gap + soft)


def siding():
    """Станция: длинные светлые панели рядами, грязь стекает из каждого шва."""
    dy, dx, tone, m = grid(10, 1, .37, 501, 1.2, 3); fine = noise(N, N, 70, 502, 4, .6); big = noise(N, N, 3, 503, 5)
    st = smooth(noise(N, N, 40, 504, 4, .6, stretch=(9, 1)), .5, .86); y = np.mgrid[0:N, 0:N][0] % (N / 10) / (N / 10)
    lip = (1 - smooth(y, 0, .55)) * st                      # подтёк под верхним краем панели
    rust = smooth(noise(N, N, 9, 505, 6, .6), .7, .82); drip = smooth(noise(N, N, 55, 506, 3, .6, stretch=(22, 1)), .74, .9) * (1 - y)
    col = ramp(np.clip(tone * .55 + fine * .25 + big * .2, 0, 1), (0, g(.5)), (.5, g(.66)), (1, g(.8)))
    col = mix(col, rgb(104, 102, 94), lip * .75); col = mix(col, rgb(70, 68, 62), smooth(big, .55, .85) * .35); col = mix(col, rgb(112, 82, 62), np.maximum(rust * .12, drip * .4))
    col = mix(rgb(84, 83, 78) * np.ones((N, N, 1)), col, m)
    out("NppSiding", col, m * .5 + tone * .06 + fine * .05 - rust * .08, 6, .74 + .16 * fine + .06 * lip)


def shields():
    """Стальные щиты саркофага: высокие листы, рёбра, сварка, ржавчина снизу."""
    dy, dx, tone, m = grid(2, 5, 0, 511, 3, 4); fine = noise(N, N, 60, 512, 5, .6); big = noise(N, N, 4, 513, 6, .6); x = np.mgrid[0:N, 0:N][1]
    rib = smooth(np.abs((x % (N / 5)) / (N / 5) - .5), .06, .035); st = streaks(514, .5, .85); rust = smooth(noise(N, N, 6, 515, 7, .62), .6, .72)
    col = ramp(np.clip(tone * .4 + big * .35 + fine * .25, 0, 1), (0, g(.46)), (1, g(.68)))
    col = mix(col, rgb(66, 64, 60), st * .55); col = mix(col, rgb(108, 78, 60), rust * .2); col = mix(col, g(.8), rib * .1); col = mix(rgb(58, 48, 42) * np.ones((N, N, 1)), col, m)
    out("NppShield", col, m * .35 + rib * .45 + fine * .08 - rust * .08, 6, .68 + .2 * rust + .1 * fine)


def dark():
    """Блок химводоочистки: чёрные панели сеткой, светлые швы."""
    dy, dx, tone, m = grid(8, 4, .5, 521, 1.5, 3); fine = noise(N, N, 70, 522, 4, .6); big = noise(N, N, 3, 523, 5); st = streaks(524, .55, .9)
    lost = .35 * (tone > .93) * smooth(noise(N, N, 12, 525), .35, .5)
    col = ramp(np.clip(tone * .5 + fine * .3 + big * .2, 0, 1), (0, g(.5)), (1, g(.68))); col = mix(col, g(.9), st * .3); col = mix(col, g(.32), lost); col = mix(g(.86) * np.ones((N, N, 1)), col, m)
    out("NppDark", col, m * .4 + tone * .1 - lost * .5 + fine * .06, 6, .62 + .2 * fine + .1 * st)


def tank():
    """Корпус бака: сварные пояса, краска держится пятнами, ржавчина полосами вниз."""
    dy, dx, tone, m = grid(4, 3, .5, 531, 1, 3); fine = noise(N, N, 60, 532, 5, .62); big = noise(N, N, 4, 533, 7, .62)
    st = smooth(noise(N, N, 30, 534, 5, .62, stretch=(14, 1)), .42, .8); rust = np.clip(smooth(big, .42, .62) * .8 + st * .6, 0, 1); weld = 1 - smooth(np.minimum(dy, dx), 2, 7)
    paint = ramp(fine, (0, rgb(136, 134, 124)), (1, rgb(180, 176, 164))); iron = ramp(np.clip(fine * .6 + big * .4, 0, 1), (0, rgb(74, 54, 44)), (.55, rgb(120, 84, 62)), (1, rgb(158, 112, 80)))
    col = mix(paint, iron, rust); col = mix(col, rgb(56, 46, 40), np.maximum(weld * .6, smooth(st, .7, 1) * .4))
    out("NppTank", col, weld * .5 + fine * .14 - rust * .14, 5, .72 + .22 * rust)


{"concrete": lambda: (concrete(),),
 "plaster": lambda: (plaster(),),
 "build": lambda: (concrete(), plaster(), brick(), planks(), wood(), rust()),
 "detail": lambda: (metal(), plate(), fabric(), leather(), painted()),
 "ground": lambda: (rock("Rock", 301, 12, (1, 1)), rock("Slate", 311, 26, (1, 3)), asphalt(), sand()),
 "soil": lambda: (grass(), litter(), mud(), ground()),
 "rest": lambda: (ballast(), cobble(), slabs(), rubber()),
 "rest2": lambda: (cardboard(), smooth_plastic(), tiles()),
 "npp": lambda: (siding(), shields(), dark(), tank())}[GROUP]()

# Носитель: по плоскости на материал. Импортёр Roblox создаёт из него готовые картинки.
reset_done = [(n, c.filepath_raw, nn.filepath_raw, o.filepath_raw) for n, c, nn, o in DONE]
obs = []
for i, (name, c, n, o) in enumerate(reset_done):
    img = lambda p, s: load(os.path.basename(p)[:-4], s)
    m = material("Z_" + name, img(c, True), img(n, False)); nt = m.node_tree
    b = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED"); t = nt.nodes.new("ShaderNodeTexImage"); t.image = img(o, False)
    s = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(t.outputs[0], s.inputs[0]); nt.links.new(s.outputs[1], b.inputs["Roughness"]); nt.links.new(s.outputs[2], b.inputs["Metallic"])
    q = Mesh(); x = (i % 4) * 11; y = -(i // 4) * 11
    q.face([(x, y, 0), (x + 10, y, 0), (x + 10, y + 10, 0), (x, y + 10, 0)], [(0, 0), (1, 0), (1, 1), (0, 1)]); obs.append(q.build("Z_" + name, m))
bpy.ops.object.select_all(action="SELECT")
path = os.path.join(OUT, "mat_" + GROUP + ".glb")
bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_image_format="JPEG", export_image_quality=88)
print("EXPORT", GROUP, round(os.path.getsize(path) / 1e6, 2), "MB")
preview("mat_" + GROUP, obs, (1200, 650), yaw=0, pitch=62, dist=46)
