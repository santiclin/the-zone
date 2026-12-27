"""Портреты прохожих: 14 обликов, сетка 5x3, ячейка 200x250.
<python Blender> scripts/ui/crowd_faces.py <кадр crowd1> <кадр crowd2>  ->  art/ui/crowd.png
Кадры: scripts/studio/icon_stage.luau, листы crowd1 и crowd2, чёрный фон. Порядок имён совпадает с crowd в Client/Art.luau.
Один кадр (лист crowd3) -> art/ui/camp.png: Волк и Шустрый, 2 ячейки, порядок camp в Client/Art.luau."""
import sys, os
import numpy as np
args = sys.argv[1:]
sys.path.insert(0, os.path.dirname(__file__))
from plates import png
import subprocess

W, H = 200, 250


def read(path):
    w, h = map(int, subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "stream=width,height", "-of", "csv=p=0", path]).decode().strip().split(",")[:2])
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"])
    a = np.frombuffer(raw, np.uint8).reshape(h, w, 3).astype(float) / 255
    left = (w - 999) // 2
    return a[:, left : left + 999]


def cell(shot, i, seed):
    r, c = divmod(i, 4); mid = c * 250 + 125; y0 = (10, 392)[r]
    p = shot[y0 : y0 + H, mid - W // 2 : mid + W // 2].copy()
    if seed in (7, 12): p[:16] = p[20:21].min(1, keepdims=True)  # сюда свисает пояс фигуры сверху
    if seed == 2:  # прорези балаклавы: кожа пересвечена
        e = p[45:95, 70:145]; e *= np.where(e.mean(2, keepdims=True) > 0.3, np.array((0.62, 0.58, 0.58)), 1)
    # та же обработка, что у портретов торговцев (face_cell.py)
    y, x = np.mgrid[0:H, 0:W]; g = p.mean(2, keepdims=True); p = np.clip((g + (p - g) * 0.72) * np.array((1.12, 1.10, 1.0)) * 1.12, 0, 1)
    v = 1 - 0.75 * np.clip((np.hypot(x / W - 0.5, (y / H - 0.42) * 0.9) - 0.30) / 0.42, 0, 1) ** 1.4
    return np.clip(p * v[..., None] + np.array((0.035, 0.045, 0.035)) + 0.012 * np.random.default_rng(seed).normal(0, 1, (H, W))[..., None], 0, 1)


if len(args) == 1:  # лист crowd3: Волк и Шустрый -> art/ui/camp.png
    shot = read(args[0])
    png("art/ui/camp.png", np.concatenate([cell(shot, i, 20 + i) for i in range(2)], 1))
    print("camp 2")
    sys.exit()
one, two = read(args[0]), read(args[1])
cells = [cell(one, i, i) for i in range(8)] + [cell(two, i, 8 + i) for i in range(6)]
cells.append(np.zeros_like(cells[0]))
png("art/ui/crowd.png", np.concatenate([np.concatenate(cells[i : i + 5], 1) for i in range(0, 15, 5)], 0))
print("crowd", len(cells))
