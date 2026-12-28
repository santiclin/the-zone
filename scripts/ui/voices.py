"""Портреты тех, у кого нет лица: Монолит и Хор (капсула). Два кадра 416×520 в ряд -> art/ui/voices.png
Запуск: .tools/voice/env/Scripts/python.exe -X utf8 scripts/ui/voices.py <кадр зала Монолита> <кадр зала управления>
Кадры сняты в Play без интерфейса, 1571×764: камера (6,-90,-1428)->(0,-79,-1462) и (180,-129,-1440)->(164,-129,-1446)."""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
out = Image.new("RGB", (832, 520)); y, x = np.mgrid[0:520, 0:416]
dark = 1 - .5 * np.clip(((x - 208) / 208) ** 2 * .6 + ((y - 260) / 260) ** 2 * .6, 0, 1)
for i, (path, box, light) in enumerate(((sys.argv[1], (600, 165, 976, 635), 1.0), (sys.argv[2], (100, 160, 420, 560), 1.9))):
    im = Image.open(path).convert("RGB").crop(box).resize((416, 520), Image.LANCZOS).filter(ImageFilter.UnsharpMask(2, 50, 2))
    a = 255 * (1 - (1 - np.asarray(im) / 255) ** light) * dark[..., None] + np.random.default_rng(1).normal(0, 3, (520, 416))[..., None]
    out.paste(Image.fromarray(np.clip(a, 0, 255).astype("uint8")), (i * 416, 0))
out.save(os.path.join(ROOT, "art", "ui", "voices.png"))
