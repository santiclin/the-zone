"""Белые значки интерфейса на прозрачном фоне: сетка 8x4 по 128 пикселей.
Запуск: <python Blender> scripts/ui/glyphs.py -> art/ui/glyphs.png"""
import numpy as np
from plates import png, blur

C, COLS, ROWS = 128, 8, 4
y, x = np.mgrid[0:C, 0:C].astype(float)
x, y = (x + 0.5) / C * 64, (y + 0.5) / C * 64  # координаты значка 64x64

def circle(cx, cy, r): return np.hypot(x - cx, y - cy) - r
def cap(x0, y0, x1, y1, r):
    dx, dy = x1 - x0, y1 - y0
    t = np.clip(((x - x0) * dx + (y - y0) * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
    return np.hypot(x - x0 - t * dx, y - y0 - t * dy) - r
def box(cx, cy, w, h, r=0):
    dx, dy = np.abs(x - cx) - w / 2 + r, np.abs(y - cy) - h / 2 + r
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r
def poly(*p):
    d, inside = np.full((C, C), 1e9), np.zeros((C, C), bool)
    for (x0, y0), (x1, y1) in zip(p, p[1:] + p[:1]):
        d = np.minimum(d, cap(x0, y0, x1, y1, 0))
        if y0 != y1:
            inside ^= ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0) + x0)
    return np.where(inside, -d, d)
def U(*s): return np.minimum.reduce(s)
def cut(a, *b): return np.maximum(a, -U(*b))
def ring(cx, cy, r, w): return np.abs(np.hypot(x - cx, y - cy) - r) - w / 2
def drop(cx, cy, r, h):
    return U(circle(cx, cy, r), poly((cx, cy - h), (cx + r * 0.93, cy - r * 0.36), (cx - r * 0.93, cy - r * 0.36)))
def trefoil():
    a, d = np.arctan2(y - 32, x - 32), np.hypot(x - 32, y - 32)
    k = (a + np.pi / 2 + np.pi / 3) % (2 * np.pi / 3) - np.pi / 3
    blade = np.maximum.reduce([np.abs(k) * d - np.pi / 6 * d, d - 26, 9 - d])
    return U(blade, circle(32, 32, 5.5))
def star(n, r0, r1, cx=32, cy=32):
    return poly(*[(cx + (r0 if i % 2 else r1) * np.sin(i * np.pi / n), cy - (r0 if i % 2 else r1) * np.cos(i * np.pi / n)) for i in range(2 * n)])
def hexagon(r): return poly(*[(32 + r * np.cos(i * np.pi / 3), 32 + r * np.sin(i * np.pi / 3)) for i in range(6)])
SHIELD = [(32, 6), (54, 13), (53, 34), (46, 48), (32, 58), (18, 48), (11, 34), (10, 13)]

G = [
    ("health", U(box(32, 32, 16, 48, 2), box(32, 32, 48, 16, 2))),
    ("blood", cut(drop(32, 40, 17, 34), cap(24, 43, 27, 49, 2.2))),
    ("radiation", trefoil()),
    ("food", U(cut(box(32, 35, 36, 40, 3), box(32, 25, 30, 2.6), box(32, 47, 30, 2.6)), box(32, 13, 40, 5, 2), box(32, 57, 40, 5, 2))),
    ("water", cut(U(box(32, 38, 26, 42, 6), box(32, 15, 13, 10, 1), box(32, 8, 17, 7, 2)), box(32, 34, 19, 15, 1))),
    ("weight", cut(U(poly((18, 24), (46, 24), (56, 58), (8, 58)), ring(32, 16, 9, 5)), circle(32, 42, 7))),
    ("stamina", poly((37, 4), (12, 37), (29, 37), (24, 60), (52, 25), (34, 25))),
    ("crouch", U(circle(39, 18, 6), cap(34, 30, 22, 40, 6), cap(22, 42, 40, 44, 4.6), cap(40, 44, 36, 57, 4), cap(22, 44, 30, 55, 4), cap(30, 55, 18, 57, 3), cap(35, 30, 47, 36, 3.2))),
    ("stand", U(circle(32, 11, 6.5), cap(32, 25, 32, 36, 7.5), cap(28, 38, 27, 58, 4), cap(36, 38, 37, 58, 4), cap(24, 24, 20, 38, 3.2), cap(40, 24, 44, 38, 3.2))),
    ("run", U(circle(42, 11, 6), cap(37, 23, 29, 35, 6.5), cap(30, 36, 42, 44, 4.4), cap(42, 44, 36, 57, 3.8), cap(27, 37, 20, 47, 4.2), cap(20, 47, 8, 49, 3.4), cap(37, 22, 49, 31, 3), cap(32, 21, 20, 25, 3), cap(20, 25, 16, 33, 2.8))),
    ("arrow", poly((32, 6), (51, 56), (32, 45), (13, 56))),
    ("quest", cut(poly((32, 3), (61, 32), (32, 61), (3, 32)), cap(32, 18, 32, 35, 3.6), circle(32, 45, 4.2))),
    ("skull", cut(U(circle(32, 27, 20), box(32, 47, 22, 16, 3)), circle(24, 29, 5.6), circle(40, 29, 5.6), poly((32, 35), (35.5, 42), (28.5, 42)), box(27.5, 52, 1.8, 8), box(32, 52, 1.8, 8), box(36.5, 52, 1.8, 8))),
    ("money", cut(U(box(32, 32, 56, 32, 3)), np.abs(box(32, 32, 48, 24, 2)) - 0.9, ring(32, 32, 7, 3), circle(14, 32, 2.2), circle(50, 32, 2.2))),
    ("stash", cut(U(box(32, 38, 44, 34, 5), cut(ring(32, 20, 11, 5), box(32, 32, 60, 14))), box(32, 34, 44, 2.6), box(32, 36, 9, 9, 1))),
    ("shelter", cut(U(poly((32, 7), (60, 32), (4, 32)), box(32, 44, 42, 26, 1)), box(32, 48, 13, 19, 1))),
    ("emission", U(star(12, 13, 29), circle(32, 32, 13))),
    ("lock", cut(U(box(32, 42, 38, 30, 4), cut(ring(32, 25, 12, 6), box(32, 42, 60, 24))), circle(32, 39, 4), box(32, 46, 4, 9, 1))),
    ("shield", cut(poly(*SHIELD), np.abs(poly(*[(32 + (a - 32) * 0.78, 32 + (b - 32) * 0.78) for a, b in SHIELD])) - 1.1)),
    ("claw", U(*[poly((14 + i * 13, 6 + i * 2), (22 + i * 13, 8 + i * 2), (18 + i * 11, 34), (8 + i * 10, 58)) for i in range(3)])),
    ("fire", cut(poly((33, 4), (45, 20), (43, 28), (50, 24), (54, 38), (50, 51), (39, 60), (25, 60), (13, 51), (10, 38), (16, 25), (22, 31), (24, 17)), poly((32, 34), (40, 46), (37, 55), (28, 55), (24, 46)))),
    ("chemical", cut(U(poly((26, 24), (38, 24), (55, 54), (52, 59), (12, 59), (9, 54)), box(32, 17, 12, 18), box(32, 8, 20, 5, 2)), poly((27, 30), (37, 30), (42, 39), (22, 39)))),
    ("electric", poly((37, 4), (12, 37), (29, 37), (24, 60), (52, 25), (34, 25))),
    ("bullet", cut(U(box(32, 44, 20, 28, 1), poly((22, 28), (24, 16), (32, 4), (40, 16), (42, 28))), box(32, 29, 20, 2), box(32, 53, 20, 2.4))),
    ("chat", cut(U(box(32, 27, 54, 36, 6), poly((16, 42), (32, 42), (14, 59))), circle(19, 27, 3.6), circle(32, 27, 3.6), circle(45, 27, 3.6))),
    ("map", cut(poly((5, 14), (22, 7), (42, 14), (59, 7), (59, 50), (42, 57), (22, 50), (5, 57)), cap(22, 9, 22, 48, 0.9), cap(42, 16, 42, 55, 0.9), circle(32, 28, 4))),
    ("journal", cut(box(32, 32, 42, 54, 3), box(19, 32, 1.8, 54), box(38, 19, 22, 3), box(38, 28, 22, 3), box(38, 37, 14, 3))),
    ("info", cut(circle(32, 32, 27), circle(32, 18, 3.8), box(32, 38, 6.5, 23, 1))),
    ("people", U(circle(22, 20, 8.5), np.maximum(circle(22, 48, 17), y - 52), circle(44, 23, 7), np.maximum(cut(circle(45, 49, 14), circle(22, 48, 20)), y - 52))),
    ("grenade", cut(U(box(31, 39, 30, 38, 12), box(31, 16, 14, 10, 1), cap(32, 11, 50, 15, 2.6), cap(50, 15, 54, 34, 2.4)), box(31, 33, 30, 1.8), box(31, 44, 30, 1.8), box(31, 39, 1.8, 36))),
    ("bolt", cut(hexagon(28), circle(32, 32, 13))),
    ("wrench", cut(U(cap(20, 44, 44, 20, 5.2), circle(46, 18, 12.5), circle(16, 48, 8.5)), poly((44, 20), (52, 0), (66, 14)), circle(16, 48, 3.6))),
]
assert len(G) == COLS * ROWS
if __name__ == "__main__":
    sheet = np.ones((ROWS * C, COLS * C, 4))
    rng = np.random.default_rng(4)
    for i, (name, d) in enumerate(G):
        a = np.clip(0.5 - d * C / 64, 0, 1)
        a *= 1 - 0.30 * np.clip(blur(rng.normal(0, 1, (C, C)), 1.6) * 5 - 1.1, 0, 1)  # лёгкая потёртость
        r, c = divmod(i, COLS)
        sheet[r * C : (r + 1) * C, c * C : (c + 1) * C, 3] = a
    png("art/ui/glyphs.png", sheet)
    print(" ".join(n for n, _ in G))
