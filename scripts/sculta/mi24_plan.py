"""Чертёж обшивки Ми-24: швы, заклёпки, лючки, надписи в проекциях сбоку (s, z) и сверху (s, x).
-> art/out/mi24/{side_h,top_h,side_l,side_r}.png. Нужны numpy и Pillow (.tools/voice/env)."""
import os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "out", "mi24"))
K, S0, LEN = 320, .4, 18.4; ZT, ZB = 4.4, -.4; XW = 3.4; rng = random.Random(7)
W, HS, HT = int(LEN * K), int((ZT - ZB) * K), int(2 * XW * K)


class Plan:
    """Серый лист: 128 — обшивка, темнее — шов, светлее — головка заклёпки или накладка."""
    def __init__(self, h, v): self.v = v; self.im = Image.new("L", (W, h), 128); self.d = ImageDraw.Draw(self.im)
    def px(self, s, t): return ((s + S0) * K, self.v(t) * K)
    def riv(self, a, b, step=.055, off=0.0, r=.0052, deep=False):
        a, b = np.array(a, float), np.array(b, float); d = b - a; l = np.hypot(*d)
        if l < .02: return
        u = d / l; n = np.array([-u[1], u[0]]) * off
        for i in range(int(l / step) + 1):
            x, y = self.px(*(a + u * step * (i + .35) + n)); q = r * K; self.d.ellipse([x - q, y - q, x + q, y + q], fill=70 if deep else 205)
    def seam(self, a, b, rows=(-.024, .024), w=.007, step=.055):
        self.d.line([self.px(*a), self.px(*b)], fill=18, width=max(2, round(w * K)))
        for o in rows: self.riv(a, b, step, o)
    def hatch(self, s, t, w, h, r=.03, raised=False, screws=True):
        x0, y0 = self.px(s - w / 2, t + h / 2); x1, y1 = self.px(s + w / 2, t - h / 2); x0, x1, y0, y1 = min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1)
        self.d.rounded_rectangle([x0, y0, x1, y1], r * K, outline=18, width=2, fill=158 if raised else None)
        if screws:
            m = .02
            for a, b in (((s - w / 2 + m, t - h / 2 + m), (s + w / 2 - m, t - h / 2 + m)), ((s - w / 2 + m, t + h / 2 - m), (s + w / 2 - m, t + h / 2 - m)), ((s - w / 2 + m, t - h / 2 + m), (s - w / 2 + m, t + h / 2 - m)), ((s + w / 2 - m, t - h / 2 + m), (s + w / 2 - m, t + h / 2 - m))): self.riv(a, b, .075, 0, .0055, True)
    def save(self, n): self.im.filter(ImageFilter.GaussianBlur(.6)).save(os.path.join(OUT, n))


side = Plan(HS, lambda z: ZT - z)
FR = [.42, .92, 1.62, 2.50, 3.35, 4.42, 5.94, 6.49, 7.14, 7.72, 8.38, 9.05, 9.75, 10.45, 11.1, 11.75, 12.35, 13.05, 13.75, 14.45, 15.2, 15.95]
for s in FR: side.seam((s, -.1), (s, 1.96 if s < 4 or s > 9 else 1.90))
for s in (1.26, 2.05, 2.92, 3.88): side.riv((s, 0), (s, 1.3), .055)
for z, a, b in ((.30, .2, 8.4), (.62, .42, 4.42), (.62, 5.94, 8.38), (1.02, .9, 4.42), (1.56, 2.5, 9.05), (1.22, 9.05, 12.35), (1.70, 9.05, 15.95), (1.40, 12.35, 15.2)): side.seam((a, z), (b, z), (-.022, .022))
for z, a, b in ((.46, .42, 8.3), (.86, .6, 4.4), (.86, 6.0, 8.3), (1.38, 5.9, 9), (1.55, 9.2, 15.9), (1.02, 9.1, 11.7)): side.riv((a, z), (b, z), .06, 0, .0048)
side.hatch(5.27, 1.215, 1.24, .71, .09, False, False); side.hatch(5.27, .51, 1.24, .70, .09, False, False)
for s, z, w, h in ((.68, .46, .26, .20), (1.9, .30, .44, .26), (2.15, .74, .30, .18), (2.95, .46, .46, .28), (3.65, .36, .36, .36), (3.9, 1.28, .34, .30), (6.85, .42, .50, .30), (7.4, 1.50, .30, .16), (8.05, 1.20, .40, .40), (9.4, .92, .34, .26), (10.0, 1.52, .36, .22), (11.45, 1.04, .30, .16), (12.0, 1.62, .34, .16), (13.4, 1.62, .32, .18), (14.1, 1.52, .26, .18), (14.95, 1.60, .22, .14)): side.hatch(s, z, w, h, .035, rng.random() < .45)
for s in (4.72, 4.90, 6.50, 7.0, 7.62, 8.2, 8.8): side.seam((s, 1.9), (s, 3.0))
side.hatch(5.70, 2.25, 1.50, .54, .07); side.hatch(7.33, 2.25, .40, .46, .08); side.seam((4.2, 1.94), (9.6, 1.94), (.022,)); side.seam((4.3, 2.55), (8.6, 2.55)); side.riv((5, 2.42), (6.4, 2.42), .055)
for s in (5.1, 5.5, 5.9, 6.3): side.hatch(s, 2.04, .05, .03, .008, True, False)
side.seam((14.6, 1.97), (16.75, 1.97)); side.seam((15.55, 1.97), (17.05, 3.92)); side.seam((16.1, 1.97), (17.2, 3.7))                                                 # киль
for z in (2.35, 2.75, 3.15, 3.5): side.seam((14.9 + (z - 2) * .95, z), (17.3, z), (.022,))
side.hatch(16.95, 3.62, .5, .42, .12); side.save("side_h.png")
top = Plan(HT, lambda x: x + XW)
for s in FR: top.seam((s, -.9), (s, .9))
for x in (-.42, 0, .42): top.seam((.3, x), (15.9, x), (-.022, .022) if x else (.05, -.05))
for sd in (-1, 1):
    top.seam((6.55, sd * .92), (8.1, sd * .92)); top.seam((6.95, sd * .9), (7.18, sd * 3.05)); top.seam((7.55, sd * .9), (7.55, sd * 3.05)); top.riv((7.25, sd * .95), (7.36, sd * 3.0)); top.riv((7.8, sd * .95), (7.75, sd * 3.0))
    for x in (1.25, 1.52, 1.9, 2.28, 2.7): top.seam((6.6, sd * x), (8.1, sd * x), (-.022, .022))
    top.hatch(7.38, sd * 1.08, .22, .18, .03, True); top.hatch(7.34, sd * 2.1, .24, .2, .09); top.seam((14.9, sd * .3), (14.95, sd * 1.63)); top.seam((14.55, sd * .3), (14.75, sd * 1.63), (.022,))
    for x in (.55, .9, 1.25): top.riv((14.4, sd * x), (15.35, sd * x))
    top.hatch(5.75, sd * .43, 1.4, .42, .08); top.seam((4.7, sd * .1), (4.7, sd * .85)); top.seam((7.05, sd * .1), (7.05, sd * .85))
top.hatch(6.3, 0, .9, .9, .44); top.hatch(8.0, 0, .5, .4, .06); top.hatch(9.2, .0, .36, .24, .05); top.save("top_h.png")

# ---------------------------------------------------------------- краска: знаки и надписи
F = lambda h, n="bahnschrift.ttf": ImageFont.truetype("C:/Windows/Fonts/" + n, int(h * K * 1.35))
def decals(right):
    im = Image.new("RGBA", (W, HS), (0, 0, 0, 0)); d = ImageDraw.Draw(im); px = lambda s, z: ((s + S0) * K, (ZT - z) * K)
    def text(s, z, t, h, col, n="bahnschrift.ttf", edge=None, bold=0):
        f = F(h, n); b = f.getbbox(t, stroke_width=6 if edge else 0); tm = Image.new("RGBA", (b[2] - b[0] + 20, b[3] - b[1] + 20), (0, 0, 0, 0))
        ImageDraw.Draw(tm).text((10 - b[0], 10 - b[1]), t, font=f, fill=col, stroke_width=6 if edge else bold, stroke_fill=edge or col)
        if right: tm = tm.transpose(Image.FLIP_LEFT_RIGHT)
        x, y = px(s, z); im.alpha_composite(tm, (int(x - tm.width / 2), int(y - tm.height / 2)))
    def ring(s, z, r, col): x, y = px(s, z); r *= K; d.ellipse([x - r, y - r, x + r, y + r], fill=col)
    ring(10.62, 1.38, .27, (168, 132, 34, 255)); ring(10.62, 1.38, .165, (34, 72, 118, 255))
    text(3.86, .98, "27", .46, (146, 32, 26, 255), "ariblk.ttf", (190, 185, 168, 255))
    for i, c in enumerate(((34, 72, 118, 255), (168, 132, 34, 255))): x, y = px(15.98, 3.05 - i * .15); d.polygon([(x, y), (x + .46 * K, y), (x + .46 * K, y + .15 * K), (x, y + .15 * K)], fill=c)
    y_, r_, w_ = (226, 190, 60, 255), (190, 40, 30, 255), (222, 218, 204, 255)
    text(5.27, 1.50, "ВИХІД", .045, r_); text(5.27, .78, "ТЯГНИ РУЧКУ ВНИЗ", .034, w_); text(2.15, .88, "АКУМУЛЯТОР", .040, w_); text(2.95, .64, "НЕ СТАВАТИ", .046, r_); text(13.95, 1.78, "НЕБЕЗПЕЧНО! ГВИНТ", .075, r_)
    text(8.05, .95, "ПАЛИВО ТС-1", .048, y_); text(6.85, .23, "ПІДЙОМ ТУТ", .038, w_); text(9.4, 1.10, "24 В", .05, y_); text(1.9, .47, "ПІДНЯТИ", .032, w_); text(16.15, 2.55, "24-063", .085, w_); text(5.7, 1.965, "НЕ НАСТУПАТИ", .036, r_)
    for s in (14.62, 14.78): a, b = px(s, 1.95), px(s + .07, 1.2); d.rectangle([*a, *b], fill=(176, 36, 28, 235))
    a = np.array(px(1.48, 1.12)); q = .07 * K; d.polygon([(a[0] - q, a[1] + q), (a[0] + q, a[1] + q), (a[0], a[1] - q)], fill=r_)
    im.filter(ImageFilter.GaussianBlur(.5)).save(os.path.join(OUT, "side_r.png" if right else "side_l.png"))
decals(False); decals(True); print("чертёж", W, HS, HT)
