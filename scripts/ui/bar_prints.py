"""Печать для бара «Перекрёсток»: плакат, доска объявлений, газета. Рисуется с нуля, без чужих изображений.
.tools/voice/env/Scripts/python.exe -X utf8 scripts/ui/bar_prints.py -> art/out/bar_*.png"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "out")
F = "C:/Windows/Fonts/"
font = lambda n, s: ImageFont.truetype(F + n, s)
rng = random.Random(7)


def age(im, seed, dirt=0.35, edge=60):
    """Пятна, сгибы, выцветание, грязный край."""
    w, h = im.size
    r = np.random.default_rng(seed)
    n = np.zeros((h, w))
    for k, a in ((6, 1), (18, .6), (60, .35), (200, .18)):
        g = Image.fromarray((r.random((max(2, k * h // w), k)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
        n += np.asarray(g) / 255 * a
    n = (n - n.min()) / (n.max() - n.min())
    a = np.asarray(im).astype(float) / 255
    y, x = np.mgrid[0:h, 0:w]
    rim = np.clip(np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / edge, 0, 1)
    k = (1 - dirt * n ** 1.6) * (.6 + .4 * rim)
    a = a * k[..., None] * np.array([1, .96, .86])
    grey = a.mean(2, keepdims=True)
    a = a * .84 + grey * .16
    for q in (w // 3, 2 * w // 3):
        a[:, q - 1:q + 1] *= .72
        a[:, q + 1:q + 3] = np.minimum(1, a[:, q + 1:q + 3] * 1.18)
    a[h // 2 - 1:h // 2 + 1] *= .74
    a += (r.random((h, w, 1)) - .5) * .05
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8"))


def poster():
    w, h = 1024, 680
    im = Image.new("RGB", (w, h), (170, 36, 28))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 250, h), fill=(52, 62, 52))
    d.rectangle((250, 0, 690, 400), fill=(206, 190, 142))
    for i in range(9):  # лучи над станцией
        a = math.pi * (i + .5) / 9
        d.polygon([(470, 400), (470 + 700 * math.cos(a - .06), 400 - 700 * math.sin(a - .06)), (470 + 700 * math.cos(a + .06), 400 - 700 * math.sin(a + .06))], fill=(190, 168, 112))
    d.rectangle((0, 0, 250, h), fill=(52, 62, 52))
    d.rectangle((690, 0, w, h), fill=(170, 36, 28))
    for i in range(6):  # свод станции
        r = 210 - i * 34
        d.arc((470 - r, 330 - r, 470 + r, 330 + r), 180, 360, fill=(74, 92, 66), width=12)
        d.line((470 - r, 330, 470 - r, 400), fill=(74, 92, 66), width=12)
        d.line((470 + r, 330, 470 + r, 400), fill=(74, 92, 66), width=12)
    d.polygon([(0, h), (0, 430), (430, 400), (510, 400), (w, 560), (w, h)], fill=(112, 30, 24))
    d.polygon([(300, h), (455, 400), (485, 400), (640, h)], fill=(206, 190, 142))
    for i in range(16):  # ступени эскалатора
        t = (i / 16) ** 1.7
        y = 400 + (h - 400) * t
        d.line((455 - 155 * t, y, 485 + 155 * t, y), fill=(84, 60, 44), width=1 + int(7 * t))
    for k, x, s in ((0, 380, 1.0), (1, 566, 1.12), (2, 300, 1.35), (3, 690, 1.6)):  # силуэты
        y = 470 + 60 * k * .7
        c = (30, 34, 32) if k % 2 else (206, 190, 142)
        d.ellipse((x - 12 * s, y - 92 * s, x + 12 * s, y - 66 * s), fill=c)
        d.polygon([(x - 22 * s, y - 62 * s), (x + 22 * s, y - 62 * s), (x + 28 * s, y + 40 * s), (x - 28 * s, y + 40 * s)], fill=c)
    # поезд справа
    d.polygon([(740, 420), (1010, 300), (1024, 300), (1024, 560), (740, 500)], fill=(206, 190, 142))
    for i in range(5):
        x0 = 762 + i * 52
        t = (x0 - 740) / 284
        d.polygon([(x0, 430 - 100 * t), (x0 + 36, 414 - 100 * t), (x0 + 36, 462 - 40 * t), (x0, 464 - 34 * t)], fill=(52, 62, 52))
    d.text((470, 34), "МЕТРОПОЛИТЕН", font=font("impact.ttf", 62), fill=(170, 36, 28), anchor="ma")
    d.text((125, 60), "ГЛУБЖЕ\nНАДЁЖНЕЕ\nТИШЕ", font=font("impact.ttf", 46), fill=(206, 190, 142), anchor="ma", align="center", spacing=14)
    d.text((860, 40), "ПОД ЗЕМЛЁЙ\nСВЕТЛО\nКАК ДНЁМ", font=font("impact.ttf", 50), fill=(206, 190, 142), anchor="ma", align="center", spacing=12)
    d.rectangle((0, 0, w - 1, h - 1), outline=(206, 190, 142), width=12)
    return age(im, 3, .42, 50)


NOTES = ["Куплю «Медузу».\nСпросить Арни", "ПРОПАЛ напарник\nКостя Рыжий\nУшёл к озеру 12-го", "Сниму угол.\nТихий. Не храплю", "МЕНЯЮ\nтушёнку\nна бинты", "Долги\nвозвращай сам.\nМатвей", "Ищу проводника\nдо Припяти.\nПлачу после",
         "Не ходи\nза насыпь\nночью!!!", "Гитара есть.\nСтрун нет.\nПомогите", "ПРАВИЛА БАРА\n1. Оружие убрать\n2. Не стрелять\n3. В долг не наливаем", "Кто взял\nмой фонарь —\nвидел твои сапоги", "ВЫБРОС\nслушай сирену", "Чиню ПДА.\nГараж 4", "Продам шкуру.\nПочти целую", "Лысый,\nмы ушли\nк заводу"]


def board():
    w, h = 1024, 680
    im = Image.new("RGB", (w, h), (112, 92, 62))
    r = np.random.default_rng(1)
    a = np.asarray(im).astype(float) + (r.random((h, w, 1)) - .5) * 44
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(.6))
    hands = [font("segoepr.ttf", 23), font("segoesc.ttf", 26), font("Inkfree.ttf", 28), font("arialbd.ttf", 21)]
    for i in range(20):  # старые бумаги снизу, записки сверху
        text = NOTES[i - 6] if i >= 6 else ""
        pw, ph = (rng.randint(150, 230), rng.randint(130, 210)) if i < 6 else (rng.randint(176, 190), rng.randint(140, 172))
        c = rng.choice(((204, 198, 176), (190, 180, 150), (170, 178, 180), (212, 206, 190)))
        if i in (9, 15):
            c = (206, 184, 72)
        p = Image.new("RGBA", (pw, ph), (*c, 255))
        d = ImageDraw.Draw(p)
        if text:
            f = hands[3] if "ПРАВИЛА" in text or "ВЫБРОС" in text else rng.choice(hands[:3])
            while d.multiline_textbbox((0, 0), text, font=f, spacing=4)[2] > pw - 18:
                f = ImageFont.truetype(f.path, f.size - 1)
            d.multiline_text((pw / 2, ph / 2 + 4), text, font=f, fill=rng.choice(((34, 38, 58), (40, 34, 30), (96, 30, 26))), anchor="mm", align="center", spacing=4)
        else:
            for y in range(20, ph - 14, 13):
                d.line((14, y, pw - rng.randint(14, 60), y), fill=(120, 114, 100), width=3)
        p = p.rotate(rng.uniform(-4, 4), expand=True, resample=Image.BICUBIC)
        if i < 6:
            x, y = rng.randint(10, w - 240), rng.randint(10, h - 220)
        else:
            j = i - 6
            x, y = 14 + (j % 5) * 200 + rng.randint(-8, 8) + (90 if j >= 10 else 0), 14 + (j // 5) * 218 + rng.randint(-8, 14)
        sh = Image.new("RGBA", p.size, (0, 0, 0, 0))
        sh.putalpha(p.getchannel("A").point(lambda v: v * 110 // 255))
        im.paste(sh, (x + 5, y + 6), sh)
        im.paste(p, (x, y), p)
        ImageDraw.Draw(im).ellipse((x + p.width // 2 - 6, y + 8, x + p.width // 2 + 6, y + 20), fill=rng.choice(((150, 40, 34), (60, 66, 70), (160, 140, 60))))
    return age(im, 9, .4, 40)


def paper():
    w, h = 680, 480
    im = Image.new("RGB", (w, h), (196, 188, 164))
    d = ImageDraw.Draw(im)
    d.text((w / 2, 14), "ВЕСТИ ЗА ПЕРИМЕТРОМ", font=font("impact.ttf", 46), fill=(30, 28, 26), anchor="ma")
    d.line((20, 74, w - 20, 74), fill=(30, 28, 26), width=3)
    d.text((24, 84), "УЧЁНЫЕ МОЛЧАТ,\nСТАЛКЕРЫ ПЬЮТ", font=font("arialbd.ttf", 26), fill=(30, 28, 26))
    d.rectangle((360, 88, w - 24, 250), fill=(92, 88, 80))
    d.polygon([(380, 250), (450, 150), (520, 220), (580, 130), (650, 250)], fill=(52, 50, 46))
    for c in range(3):
        for y in range(160 if c < 1 else 266, h - 16, 9):
            x = 24 + c * 216
            d.line((x, y, x + 196 - rng.choice((0, 0, 0, 40, 90)), y), fill=(96, 90, 80), width=3)
    return age(im, 21, .5, 40)


for name, im in (("poster", poster()), ("board", board()), ("paper", paper())):
    im.save(os.path.join(OUT, f"bar_{name}.png"))
