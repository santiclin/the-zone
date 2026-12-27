"""Меняет один портрет в готовом листе, остальные остаются как были.
<python Blender> scripts/ui/face_cell.py <кадр faces.jpg> <номер ячейки 0..7>  ->  art/ui/faces.png
Кадр: scripts/studio/icon_stage.luau, лист faces, чёрный фон; шире 999x764 обрезается по центру."""
import sys, os
import numpy as np
args = sys.argv[1:]
sys.path.insert(0, os.path.dirname(__file__))
from plates import png
import subprocess


def read(path):
    w, h = map(int, subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "stream=width,height", "-of", "csv=p=0", path]).decode().strip().split(",")[:2])
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"])
    return np.frombuffer(raw, np.uint8).reshape(h, w, 3).astype(float) / 255


shot, i = read(args[0]), int(args[1]); left = (shot.shape[1] - 999) // 2; shot = shot[:, left : left + 999]
r, c = divmod(i, 4); x0, y0 = c * 250 + 125 - 104, (30, 416)[r]; p = shot[y0 : y0 + 260, x0 : x0 + 208]
# та же обработка, что в atlas.py
y, x = np.mgrid[0:260, 0:208]; g = p.mean(2, keepdims=True); p = np.clip((g + (p - g) * 0.72) * np.array((1.12, 1.10, 1.0)), 0, 1)
v = 1 - 0.75 * np.clip((np.hypot(x / 208 - 0.5, (y / 260 - 0.42) * 0.9) - 0.30) / 0.42, 0, 1) ** 1.4
p = p * v[..., None] + np.array((0.035, 0.045, 0.035)) + 0.012 * np.random.default_rng(i).normal(0, 1, (260, 208))[..., None]
sheet = read("art/ui/faces.png"); sheet[r * 260 : (r + 1) * 260, c * 208 : (c + 1) * 208] = np.clip(p, 0, 1)
png("art/ui/faces.png", sheet); print("faces", sheet.shape)
