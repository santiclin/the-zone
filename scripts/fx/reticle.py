"""Марка коллиматора: точка, две боковые риски и столбик снизу. Белая с прозрачностью, цвет задаёт игра.
Запуск: python scripts/fx/reticle.py -> art/fx/reticle.png"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

N, K = 256, 4
y, x = np.mgrid[0:N * K, 0:N * K] / (N * K / 2) - 1
line = np.zeros_like(x)
line[np.hypot(x, y) < .055] = 1
line[(np.abs(y) < .021) & (np.abs(x) > .30) & (np.abs(x) < .70)] = 1
line[(np.abs(x) < .021) & (y > .30) & (y < .70)] = 1
line = line.reshape(N, K, N, K).mean((1, 3))
a = np.clip(line + gaussian_filter(line, 3) * .55 + gaussian_filter(line, 9) * .45, 0, 1)
rgba = np.dstack([np.full((N, N, 3), 255, np.uint8), (a * 255).astype(np.uint8)])
Image.fromarray(rgba, "RGBA").save(os.path.join(os.path.dirname(__file__), "..", "..", "art", "fx", "reticle.png"))
