"""Карта КПК из шести кадров сверху: art/ui/map/t0..t5.jpg -> art/ui/map.png, art/ui/map/0..5.png, art/ui/map/all.png
Съёмка (Studio, Edit, без тумана, облаков и эффектов кадра, 13:00): камера на y=3114, FOV 13.82, смотрит вниз, верх кадра к +Z;
центры x = -400, 400; z = -1433.3, -700, 33.3. Кадр по высоте 750 stud. Нужны numpy и Pillow."""
import numpy as np
from PIL import Image, ImageFilter

R = "art/ui/"
W, H = 2048, 2817  # 1600 x 2200 stud
TW, TH = W // 2, H // 3
SPAN = 2 * 3094 * np.tan(np.radians(13.82 / 2))


def blur(a, r):
    k = int(max(1, r)); p = np.pad(a, k, mode="edge")  # три прохода скользящего среднего
    for _ in range(2):
        for ax in (0, 1):
            c = np.cumsum(np.insert(p, 0, 0, axis=ax), axis=ax); n = 2 * k + 1
            m = (np.take(c, range(n, c.shape[ax]), ax) - np.take(c, range(0, c.shape[ax] - n), ax)) / n
            pad = [(0, 0), (0, 0)]; pad[ax] = (k, k); p = np.pad(m, pad, mode="edge")
    return p[k:-k, k:-k]


full = Image.new("RGB", (W, H))
for i in range(6):
    im = Image.open(R + f"map/t{i}.jpg").convert("RGB").rotate(180)
    s = im.height / SPAN; w, h = 800 * s, 2200 / 3 * s
    box = ((im.width - w) / 2, (im.height - h) / 2, (im.width + w) / 2, (im.height + h) / 2)
    full.paste(im.resize((TW, TH), Image.LANCZOS, box=box), (i % 2 * TW, i // 2 * TH))
m = np.asarray(full).astype(float) / 255
water = (m[..., 1] > m[..., 0] + 0.03) & (m[..., 1] > m[..., 2] + 0.02) & (m.mean(2) < 0.36)
water = blur(water.astype(float), 5) > 0.75
lum = m.mean(2); paper = np.array((0.60, 0.565, 0.43)); ink = np.array((0.15, 0.16, 0.12))
t = np.clip((lum - 0.16) / 0.36, 0, 1) ** 0.85; base = ink + (paper - ink) * t[..., None]; base = base * 0.72 + (lum[..., None] + (m - lum[..., None]) * 0.4) * 0.42
rng = np.random.default_rng(3)
n1 = blur(rng.normal(0, 1, (H, W)), 22); n1 /= n1.std(); n2 = blur(rng.normal(0, 1, (H, W)), 1); n2 /= n2.std()
base *= (1 + 0.05 * n1 + 0.03 * n2)[..., None]
base[water] = (np.array((0.19, 0.27, 0.27)) * (1 + 0.05 * n2)[..., None])[water]
y, x = np.mgrid[0:H, 0:W]; wx, wz = x / W * 1600 - 800, y / H * 2200 - 1800
edge = np.minimum(np.minimum(wx + 800, 800 - wx), np.minimum(wz + 1800, 400 - wz))
fade = np.clip((edge + 6 * np.clip(n1, -2, 2) - 14) / 70, 0, 1)[..., None] * np.clip(edge / 20, 0, 1)[..., None]  # край карты уходит в темноту
base = np.array((0.085, 0.095, 0.075)) + (base - np.array((0.085, 0.095, 0.075))) * fade
for c in (np.abs((wx + 1000) % 100 - 50), np.abs((wz + 2000) % 100 - 50)): base = np.where((c > 49.5)[..., None], base * 0.80, base)
out = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8)); out.save(R + "map.png")
for i in range(6): out.crop((i % 2 * TW, i // 2 * TH, (i % 2 + 1) * TW, (i // 2 + 1) * TH)).save(R + f"map/{i}.png")
out.resize((745, 1024), Image.LANCZOS).save(R + "map/all.png")
