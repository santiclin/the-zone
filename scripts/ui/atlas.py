"""Собирает атласы интерфейса из кадров съёмочной площадки (чёрный и белый фон) и рендеров Blender.
<python Blender> scripts/ui/atlas.py  ->  art/ui/icons.png guns.png dolls.png faces.png map.png   (с аргументом items только icons, guns и dolls, с fittings только fittings.png, с named только named.png, с extra только extra.png)
Исходники: art/ui/shots/*.jpg (scripts/studio/icon_stage.luau), art/ui/items/*.png, art/ui/map/raw.png"""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from plates import png, blur

R = "art/ui/"


def read(path):
    w, h = map(int, subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "stream=width,height", "-of", "csv=p=0", path]).decode().strip().split(",")[:2])
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgba", "-"])
    return np.frombuffer(raw, np.uint8).reshape(h, w, 4).astype(float) / 255


def cutout(name, solid=False):
    b, w = read(R + f"shots/{name}_b.jpg")[..., :3], read(R + f"shots/{name}_w.jpg")[..., :3]
    h = min(b.shape[0], w.shape[0]); b, w = b[:h], w[:h]
    bg = np.median(b[:, :6].reshape(-1, 3), 0)
    a = 1 - np.clip((w - b).mean(2), 0, 1) / 0.97
    a = np.clip((a - 0.10) / 0.80, 0, 1)
    if solid: a = np.maximum(a, np.clip((np.abs(b - bg).max(2) - 0.07) / 0.10, 0, 1))  # стекло и свечение на белом пропадают, берём их с чёрного
    a[:40, :12] = 0  # метка в углу окна Studio
    c = np.clip((b - bg * (1 - a[..., None])) / np.maximum(a, 0.12)[..., None], 0, 1)
    return np.dstack([c, a])


def crop(img, pad=2, thr=0.12):
    ys, xs = np.where(img[..., 3] > thr)
    return img[max(0, ys.min() - pad) : ys.max() + pad + 1, max(0, xs.min() - pad) : xs.max() + pad + 1]


def cell(img, cols, rows, i):
    h, w = img.shape[:2]; r, c = divmod(i, cols)
    return img[r * h // rows : (r + 1) * h // rows, c * w // cols : (c + 1) * w // cols]


def resize(img, w, h):
    """Площадное уменьшение или билинейное увеличение, цвет премножен на альфу."""
    p = img.copy(); p[..., :3] *= p[..., 3:]
    def axis(a, n):
        m = a.shape[0]; k = m / n
        if k <= 1:
            y = np.clip((np.arange(n) + 0.5) * k - 0.5, 0, m - 1); y0 = y.astype(int); y1 = np.minimum(y0 + 1, m - 1); f = (y - y0)[:, None, None]
            return a[y0] * (1 - f) + a[y1] * f
        cs = np.concatenate([np.zeros((1,) + a.shape[1:]), np.cumsum(a, 0)]); e = np.arange(n + 1) * k; i0 = np.minimum(e.astype(int), m - 1); f = (e - i0)[:, None, None]
        s = cs[i0] + (cs[i0 + 1] - cs[i0]) * f
        return (s[1:] - s[:-1]) / k
    p = axis(axis(p, h).transpose(1, 0, 2), w).transpose(1, 0, 2)
    p[..., :3] /= np.maximum(p[..., 3:], 1e-4)
    return np.clip(p, 0, 1)


def fit(img, w, h, fill=0.9, up=1.6):
    k = min(w * fill / img.shape[1], h * fill / img.shape[0], up)
    s = resize(img, max(1, round(img.shape[1] * k)), max(1, round(img.shape[0] * k)))
    out = np.zeros((h, w, 4)); y, x = (h - s.shape[0]) // 2, (w - s.shape[1]) // 2
    out[y : y + s.shape[0], x : x + s.shape[1]] = s
    return out


def finish(img, gain=1.12, sat=0.86):
    """Общий тон: чуть светлее, меньше насыщенности, мягкая тень под предметом."""
    c, a = img[..., :3], img[..., 3]
    g = c.mean(2, keepdims=True); c = np.clip((g + (c - g) * sat) * gain, 0, 1) ** 0.94
    sh = np.roll(blur(a, 2.6), (3, 2), (0, 1)) * 0.55
    out = a + sh * (1 - a)
    return np.dstack([c * (a / np.maximum(out, 1e-4))[..., None], out])


def bleed(sheet):
    sheet[..., :3] = np.where(sheet[..., 3:] > 0, sheet[..., :3], 0.1); return sheet


if "fittings" in sys.argv:  # отдельный лист 3 × 2: art/ui/fittings.png
    shot = cutout("fittings"); M = 112
    F = [finish(fit(crop(cell(shot, 3, 2, i)), M, M), 1.5) for i in range(6)]
    sheet = np.concatenate([np.concatenate(F[:3], 1), np.concatenate(F[3:], 1)], 0)
    png(R + "fittings.png", bleed(sheet)); print("fittings", sheet.shape); sys.exit()

if "named" in sys.argv:  # именные вещи одним листом 1024 × 1024: art/ui/named.png. Стволы 320 × 160 сверху, фигуры 200 × 400 слева, значки 112 × 112 справа
    shot, suits = cutout("named"), cutout("named_suits")
    guns = [crop(cell(shot, 3, 3, i)) for i in range(7)]; dolls = [crop(cell(suits, 4, 1, i)) for i in range(3)]
    sheet = np.zeros((1024, 1024, 4))
    def put(img, x, y): sheet[y : y + img.shape[0], x : x + img.shape[1]] = img
    for i, g in enumerate(guns): put(finish(fit(g[:, ::-1], 320, 160, 0.92, 1.25)), i % 3 * 320, i // 3 * 160)
    for i, d in enumerate(dolls): put(finish(fit(d, 200, 400, 0.96), 1.18), i * 200, 480)
    for i, g in enumerate(guns + [d[: int(d.shape[0] * 0.56)] for d in dolls]): put(finish(fit(g, 112, 112)), 624 + i % 3 * 112, 480 + i // 3 * 112)
    png(R + "named.png", bleed(sheet)); print("named", sheet.shape); sys.exit()

if "extra" in sys.argv:  # вещи, добавленные после общего листа: art/ui/extra.png, 4 в ряд, порядок как в Art.luau
    M = 112; E = [finish(fit(crop(read(R + f"items/{n}.png")), M, M)) for n in ("helmet_psi",)]
    sheet = np.zeros((M * -(-len(E) // 4), M * 4, 4))
    for i, e in enumerate(E): sheet[i // 4 * M : (i // 4 + 1) * M, i % 4 * M : (i % 4 + 1) * M] = e
    png(R + "extra.png", bleed(sheet)); print("extra", sheet.shape); sys.exit()

goods = cutout("goods"); guns = cutout("guns"); dolls = cutout("dolls")
G = {n: crop(cell(goods, 5, 4, i)) for i, n in enumerate("art_cinder art_shellstone art_moonglass art_veinroot art_stormheart art_lodestar med_kit_army med_bandage med_antirad food_canned tool_detector helmet_gasmask backpack grenade_burr tool_bolt".split())}
arts = cutout("arts", True)
for i, n in enumerate("cinder shellstone moonglass veinroot stormheart lodestar battery droplet twist goldfish bubble nightstar soul".split()): G["art_" + n] = crop(cell(arts, 5, 3, i))
suits = cutout("suits"); D = [crop(cell(dolls, 4, 1, i)) for i in range(4)] + [crop(cell(suits, 4, 1, i)) for i in range(3)]
for n, d in zip("armor_jacket armor_drifter armor_garrison armor_hazmat armor_raincoat armor_assault armor_exo".split(), D): G[n] = d[: int(d.shape[0] * 0.56)]
W = {n: crop(cell(guns, 3, 3, i)) for i, n in enumerate("knife_field pistol_vektor smg_kestrel shotgun_hound rifle_kvr dmr_lance rifle_val shotgun_chaser".split())}
guns2 = cutout("guns2")
W |= {n: crop(cell(guns2, 3, 3, i)) for i, n in enumerate("pistol_hawk rifle_aks74u rifle_tr301 rifle_vintar mg_pkm rifle_gauss launcher_rg6 launcher_rpg7".split())}
files = sorted(os.listdir(R + "items"))
with ThreadPoolExecutor(6) as pool:  # ffmpeg запускается на каждый файл, по одному это больше минуты
    for f, im in zip(files, pool.map(lambda f: read(R + "items/" + f), files)): G[f[:-4]] = crop(im)
for n, g in W.items(): G[n] = g

N, COLS = 112, 9  # Roblox ужимает картинки крупнее 1024 px: 9 × 112 = 1008, место на 81 предмет
names = sorted(G); sheet = np.zeros((N * -(-len(names) // COLS), N * COLS, 4)); index = {}
for i, n in enumerate(names):
    r, c = divmod(i, COLS); sheet[r * N : (r + 1) * N, c * N : (c + 1) * N] = finish(fit(G[n], N, N)); index[n] = i
png(R + "icons.png", bleed(sheet)); print("icons", sheet.shape, json.dumps(index))
sheet = np.zeros((160 * -(-len(W) // 3), 960, 4))
for i, (n, g) in enumerate(W.items()):
    r, c = divmod(i, 3); sheet[r * 160 : (r + 1) * 160, c * 320 : (c + 1) * 320] = finish(fit(g[:, ::-1], 320, 160, 0.92, 1.25))
png(R + "guns.png", bleed(sheet)); print("guns", list(W))
F = [finish(fit(d, 200, 400, 0.96), 1.18) for d in D]; F += [np.zeros_like(F[0])] * (-len(F) % 4)  # по четыре в ряд
sheet = np.concatenate([np.concatenate(F[i : i + 4], 1) for i in range(0, len(F), 4)], 0); png(R + "dolls.png", bleed(sheet)); print("dolls", sheet.shape)
if "items" in sys.argv: sys.exit()  # только предметы, оружие и фигуры, без портретов и карты
f = read(R + "shots/faces_b.jpg"); out = []
for i in range(7):
    r, c = divmod(i, 4); x0, y0 = c * 250 + 125 - 104, (30, 416)[r]; p = f[y0 : y0 + 260, max(0, x0) : max(0, x0) + 208, :3]
    y, x = np.mgrid[0 : p.shape[0], 0 : p.shape[1]]; g = p.mean(2, keepdims=True); p = np.clip((g + (p - g) * 0.72) * np.array((1.12, 1.10, 1.0)), 0, 1)
    v = 1 - 0.75 * np.clip((np.hypot(x / p.shape[1] - 0.5, (y / p.shape[0] - 0.42) * 0.9) - 0.30) / 0.42, 0, 1) ** 1.4
    p = p * v[..., None] + np.array((0.035, 0.045, 0.035)) + 0.012 * np.random.default_rng(i).normal(0, 1, p.shape[:2])[..., None]
    out.append(resize(np.dstack([np.clip(p, 0, 1), np.ones(p.shape[:2])]), 208, 260))
out.append(np.zeros_like(out[0])); sheet = np.concatenate([np.concatenate(out[:4], 1), np.concatenate(out[4:], 1)], 0); png(R + "faces.png", sheet[..., :3]); print("faces", sheet.shape)

# карта: старая бумага, лес и постройки остаются читаемыми
m = read(R + "map/raw.png")[:, 240:1780, :3]; void = np.abs(m - np.array((0.305, 0.318, 0.29))).max(2) < 0.035
void = (blur(void.astype(float), 3) > 0.6) & (blur(void.astype(float), 34) > 0.42)
lum = m.mean(2); paper = np.array((0.60, 0.565, 0.43)); inkc = np.array((0.15, 0.16, 0.12))
t = np.clip((lum - 0.16) / 0.36, 0, 1) ** 0.85; base = inkc + (paper - inkc) * t[..., None]; base = base * 0.72 + m * 0.42
rng = np.random.default_rng(3); H, WD = lum.shape
n1 = blur(rng.normal(0, 1, (H, WD)), 26); n1 /= n1.std(); n2 = blur(rng.normal(0, 1, (H, WD)), 1.2); n2 /= n2.std()
base *= (1 + 0.05 * n1 + 0.035 * n2)[..., None]
edge = np.clip(blur(void.astype(float), 7) * 2, 0, 1) * (~void); base *= (1 - 0.55 * edge)[..., None]
base[void] = (np.array((0.085, 0.095, 0.075)) * (1 + 0.10 * n1 + 0.10 * n2)[..., None])[void]
y, x = np.mgrid[0:H, 0:WD]; X0 = (240 / 999 * 830 - 830); wx, wz = x / 999 * 830 + X0, y / 764 * 634.8 - 1222.7 - 317.4
for c in (np.abs((wx + 1000) % 100 - 50), np.abs((wz + 2000) % 100 - 50)): base = np.where((c > 49.4)[..., None], base * 0.78, base)
png(R + "map.png", np.clip(base, 0, 1)); print("map", base.shape, "x", X0, wx.max(), "z", wz.min(), wz.max())
