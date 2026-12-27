"""Логотип меню и загрузки: битые золотые буквы с тёмной кромкой и слабым заревом, прозрачный фон.
.tools/voice/env/Scripts/python.exe scripts/ui/logo.py -> art/ui/logo.png (1024x400)"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
W, H, Q = 1024, 400, 2
font = lambda s: ImageFont.truetype(os.path.join(ROOT, "art/promo/title.ttf"), s * Q)
rng = np.random.default_rng(1986)


def spaced(draw, xy, text, f, gap):
    x, y = xy
    for c in text:
        draw.text((x, y), c, font=f, fill=255)
        x += draw.textlength(c, font=f) + gap * Q
    return x


def cloud(w, h, cell):
    a = rng.random((h // cell + 2, w // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(a).resize((w, h), Image.BICUBIC))


mask = Image.new("L", (W * Q, H * Q)); d = ImageDraw.Draw(mask)
end = spaced(d, (36 * Q, 4 * Q), "THE ZONE", font(236), 6)
sub = Image.new("L", mask.size); s = ImageDraw.Draw(sub)
spaced(s, (44 * Q, 300 * Q), "ТИХИЙ СИГНАЛ", font(54), 13)
m = np.asarray(mask, np.float32) / 255
w, h = mask.size
# потёртость: мелкая сыпь, крупные проплешины у кромок, царапины
wear = np.roll(cloud(w, h, 4), 7, 1) * .3 + cloud(w, h, 7) * .22 + cloud(w, h, 22) * .3 + cloud(w, h, 90) * .35
soft = np.asarray(mask.filter(ImageFilter.GaussianBlur(9 * Q)), np.float32) / 255
hole = np.clip((wear - .685 - .24 * (soft - .55)) * 9, 0, 1)
lines = Image.new("L", mask.size); ld = ImageDraw.Draw(lines)
for _ in range(60):
    x, y, a, n = rng.uniform(0, w), rng.uniform(0, 280 * Q), rng.uniform(-.9, -.3), rng.uniform(20, 190) * Q
    ld.line((x, y, x + np.cos(a) * n, y + np.sin(a) * n), fill=int(rng.uniform(70, 230)), width=int(rng.integers(1, 4)))
hole = np.clip(hole + np.asarray(lines, np.float32) / 255 * (cloud(w, h, 9) > .42), 0, 1)
body = m * (1 - hole * .92)
t = np.clip((np.arange(h) / Q - 60) / 230, 0, 1)[:, None]
top, low = np.array([250, 226, 160]), np.array([168, 98, 36])
gold = top * (1 - t[..., None]) + low * t[..., None]
light = np.asarray(mask.filter(ImageFilter.GaussianBlur(2 * Q)), np.float32) / 255
rim = np.clip((np.roll(light, 3 * Q, 0) - np.roll(light, -3 * Q, 0)), -1, 1)[..., None]  # свет сверху
color = np.clip(gold * (.86 + .22 * cloud(w, h, 14)[..., None]) - rim * 70, 0, 255)
sb = np.asarray(sub, np.float32) / 255 * (1 - np.clip((wear - .74) * 8, 0, 1) * .7)
color = np.where(sb[..., None] > 0.01, np.array([214, 160, 84]), color)
alpha = np.maximum(body, sb)
both = Image.fromarray((np.maximum(m, np.asarray(sub, np.float32) / 255) * 255).astype(np.uint8))
dark = np.asarray(both.filter(ImageFilter.GaussianBlur(5 * Q)), np.float32) / 255 * .85
glow = np.asarray(both.filter(ImageFilter.GaussianBlur(20 * Q)), np.float32) / 255 * .28
back = np.clip(dark + glow * (1 - dark), 0, 1)
base = np.array([8, 7, 5]) * dark[..., None] + np.array([150, 82, 26]) * (glow * (1 - dark))[..., None]
base = base / np.maximum(back, 1e-4)[..., None]
A = alpha + back * (1 - alpha)
rgb = (color * alpha[..., None] + base * (back * (1 - alpha))[..., None]) / np.maximum(A, 1e-4)[..., None]
out = np.dstack([rgb, A * 255]).clip(0, 255).astype(np.uint8)
im = Image.fromarray(out, "RGBA").resize((W, H), Image.LANCZOS)
im.save(os.path.join(ROOT, "art/ui/logo.png"))
bg = Image.new("RGBA", im.size, (30, 36, 42, 255)); bg.alpha_composite(im); bg.save(os.path.join(ROOT, "art/out/logo_check.png")); print("конец букв", end / Q)
