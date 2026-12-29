#!/usr/bin/env python3
"""Paints the habitat backdrops into assets/stage/. Needs Pillow.

    python3 art_src/make_habitats.py

Each picture is 520x310: the 480x270 view plus 20 px of camera shake margin
on every side. The fight happens on the line y = GROUND. The High Country
stage is separate; it is baked from stage_source.tscn.
"""
import math
import os
import random

from PIL import Image, ImageDraw

W, H, GROUND = 520, 310, 232
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "stage")


def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


class Scene:
    def __init__(self, seed):
        self.img = Image.new("RGB", (W, H))
        self.d = ImageDraw.Draw(self.img)
        self.r = random.Random(seed)

    def sky(self, stops, y1=GROUND):
        """stops: [(0..1, colour), ...] from top to y1."""
        for y in range(y1 + 1):
            t = y / y1
            for (ta, ca), (tb, cb) in zip(stops, stops[1:]):
                if ta <= t <= tb:
                    self.d.line([(0, y), (W, y)], fill=mix(ca, cb, (t - ta) / (tb - ta)))
                    break

    def soft(self, draw_fn):
        """Draws with alpha. draw_fn gets an RGBA ImageDraw."""
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        draw_fn(ImageDraw.Draw(layer))
        self.img = Image.alpha_composite(self.img.convert("RGBA"), layer).convert("RGB")
        self.d = ImageDraw.Draw(self.img)

    def mist(self, y0, colour, alpha):
        """Thickens smoothly from y0 down to the ground."""
        self.soft(lambda d: [d.line([(0, y), (W, y)], fill=(*colour, round(alpha * (y - y0) / (GROUND - y0)))) for y in range(y0, GROUND)])

    def glow(self, x, y, radii, colour, alpha):
        for rad in radii:
            self.soft(lambda d: d.ellipse([x - rad, y - rad, x + rad, y + rad], fill=(*colour, alpha)))

    def ridge(self, base, amp, step, colour, shade=None, rough=1.0):
        """A noisy horizon filled down to the ground."""
        p = [self.r.uniform(0, 6.28) for _ in range(4)]
        tops = []
        for x in range(0, W + 1, step):
            n = math.sin(x * .011 + p[0]) + .6 * math.sin(x * .027 + p[1]) + .3 * rough * math.sin(x * .07 + p[2]) + .15 * rough * math.sin(x * .19 + p[3])
            tops.append((x, base - amp * n / 2))
        self.d.polygon(tops + [(W, GROUND), (0, GROUND)], fill=colour)
        if shade:
            for (xa, ya), (xb, yb) in zip(tops, tops[1:]):
                self.d.line([(xa, ya + 1), (xb, yb + 1)], fill=shade)
        return tops

    def ground(self, top, bottom, edge, edge_dark, tufts, speck, tuft_h=(3, 7), gap=(5, 11)):
        for y in range(GROUND, H):
            self.d.line([(0, y), (W, y)], fill=mix(top, bottom, (y - GROUND) / (H - GROUND)))
        for _ in range(110):
            x, y = self.r.randrange(W), self.r.randrange(GROUND + 8, H)
            w = self.r.choice([1, 2, 2, 3])
            self.d.rectangle([x, y, x + w, y + (w > 2)], fill=speck)
        self.d.rectangle([0, GROUND - 2, W, GROUND], fill=edge)
        self.d.rectangle([0, GROUND + 1, W, GROUND + 3], fill=edge_dark)
        x = 0
        while x < W:
            h = self.r.uniform(*tuft_h)
            for k in (-1, 0, 1):
                self.d.line([(x, GROUND - 1), (x + k * h * .5, GROUND - h + abs(k) * 1.5)], fill=self.r.choice(tufts))
            x += self.r.uniform(*gap)

    def save(self, name):
        self.img.save(os.path.join(OUT, name + ".png"), optimize=True)
        print("painted", name)


def outback():
    s = Scene(4)
    d = lambda: s.d
    s.sky([(0, (38, 104, 168)), (.45, (120, 176, 204)), (.78, (246, 208, 150)), (1, (250, 178, 108))])
    s.glow(112, 84, (44, 32), (255, 240, 190), 60)
    d().ellipse([92, 64, 132, 104], fill=(255, 250, 220))
    # Thin high cloud.
    for x, y, w in ((230, 58, 110), (300, 66, 70), (420, 40, 80), (20, 44, 60), (400, 100, 90)):
        s.soft(lambda g: g.ellipse([x, y, x + w, y + 5], fill=(255, 246, 228, 120)))

    def mesa(x0, x1, top, base, lit, dark, slope):
        left = [(x0 - slope, base), (x0 - slope * .35, top + (base - top) * .45), (x0, top + 3), (x0 + 5, top)]
        right = [(x1 - 6, top + 1), (x1, top + 5), (x1 + slope * .4, top + (base - top) * .5), (x1 + slope, base)]
        s.d.polygon(left + right, fill=lit)
        # Shaded right flank and strata.
        s.d.polygon([(x1 - (x1 - x0) * .28, top + 1)] + right + [(x1 - (x1 - x0) * .18, base)], fill=dark)
        for i in range(1, 4):
            y = top + (base - top) * i * .2
            s.d.line([(x0 - slope * i * .1, y), (x1 - (x1 - x0) * .27, y + 1)], fill=mix(lit, dark, .55))
        for i in range(5):
            x = x0 + (x1 - x0) * (.08 + i * .13)
            s.d.line([(x, top + 6), (x - 2, top + (base - top) * .4)], fill=mix(lit, dark, .4))
    mesa(300, 356, 158, 206, (226, 148, 112), (192, 112, 96), 26)
    mesa(24, 70, 164, 206, (228, 152, 116), (196, 116, 98), 22)
    s.ridge(200, 8, 4, (218, 132, 88))
    mesa(150, 268, 128, 214, (212, 96, 52), (150, 56, 44), 34)
    mesa(404, 470, 140, 214, (206, 92, 52), (146, 54, 44), 28)
    s.ridge(214, 9, 4, (196, 88, 46), (224, 118, 62))
    # Windmill and tank.
    m = (70, 40, 40)
    x, y = 352, 142
    for a in (-1, 1):
        s.d.line([(x, y), (x + a * 13, 224)], fill=m, width=2)
    for i in range(1, 6):
        w = 2.4 * i
        s.d.line([(x - w, y + i * 14), (x + w, y + i * 14)], fill=m)
        s.d.line([(x - w, y + i * 14), (x + w + 2, y + i * 14 + 13)], fill=m)
    for i in range(12):
        a = i * math.pi / 6 + .15
        s.d.polygon([(x, y), (x + 17 * math.cos(a), y + 17 * math.sin(a)), (x + 17 * math.cos(a + .28), y + 17 * math.sin(a + .28))], fill=(122, 100, 96))
    s.d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=m)
    s.d.polygon([(x + 4, y - 1), (x + 22, y - 6), (x + 26, y + 5), (x + 20, y + 3)], fill=(168, 60, 44))
    s.d.rectangle([374, 204, 400, 226], fill=(128, 112, 108))
    for yy in range(207, 226, 4):
        s.d.line([(374, yy), (400, yy)], fill=(98, 84, 84))
    s.d.rectangle([393, 204, 400, 226], fill=(92, 78, 80))

    # A dead tree.
    def branch(x, y, a, n, w):
        if n < 7:
            return
        xb, yb = x + n * math.cos(a), y - n * math.sin(a)
        s.d.line([(x, y), (xb, yb)], fill=(92, 58, 50), width=max(1, w))
        branch(xb, yb, a + s.r.uniform(.25, .6), n * .68, w - 1)
        branch(xb, yb, a - s.r.uniform(.25, .7), n * .66, w - 1)
    branch(88, 230, 1.5, 28, 4)
    # Spinifex.
    for _ in range(24):
        x, y, n = s.r.randrange(W), s.r.uniform(219, 230), s.r.uniform(5, 10)
        for k in range(9):
            a = math.pi * (k + .5) / 9
            s.d.line([(x, y), (x + n * math.cos(a), y - n * .7 * math.sin(a))], fill=s.r.choice([(196, 168, 84), (164, 140, 70), (222, 196, 112)]))
    s.ground((200, 84, 42), (108, 38, 30), (228, 122, 62), (166, 62, 36), [(206, 176, 90), (168, 140, 66), (228, 200, 116)], (142, 52, 34), gap=(12, 30))
    for y in (246, 256, 268, 282):
        for x in range(0, W, 3):
            s.d.point((x, y + round(1.6 * math.sin(x * .06 + y))), fill=(170, 66, 38))
    s.save("outback")


def billabong():
    s = Scene(11)
    s.sky([(0, (28, 44, 66)), (.4, (62, 92, 108)), (.75, (170, 188, 150)), (1, (230, 214, 146))])
    # Wet season cloud banks.
    for _ in range(46):
        x, y = s.r.uniform(-30, W), s.r.uniform(-14, 92)
        w, h = s.r.uniform(50, 120), s.r.uniform(12, 26)
        c = mix((36, 50, 72), (98, 118, 130), max(0, y) / 92)
        s.soft(lambda g: g.ellipse([x, y, x + w, y + h], fill=(*c, 80)))
    s.soft(lambda g: [g.line([(x, 96), (x - 26, 176)], fill=(200, 214, 210, 26)) for x in range(300, 440, 5)])
    s.ridge(164, 8, 3, (92, 122, 104), rough=2.5)
    s.ridge(172, 9, 2, (52, 86, 74), rough=3.5)
    # Paperbarks along the far bank.
    for _ in range(34):
        x, h = s.r.randrange(W), s.r.uniform(20, 44)
        s.d.line([(x, 178), (x + 1, 178 - h)], fill=(148, 150, 128))
        for _ in range(4):
            a, b = x + s.r.uniform(-8, 8), 178 - h + s.r.uniform(-6, 8)
            s.d.ellipse([a - 7, b - 3, a + 7, b + 4], fill=s.r.choice([(46, 80, 66), (62, 100, 76), (38, 68, 62)]))
    # Water, brightest toward the horizon.
    for y in range(178, GROUND + 1):
        s.d.line([(0, y), (W, y)], fill=mix((190, 196, 148), (34, 70, 76), ((y - 178) / 54) ** .6))
    for _ in range(210):
        x, y = s.r.randrange(W), s.r.randrange(180, 230)
        n = 2 + (y - 178) * .35 * s.r.random()
        s.d.line([(x, y), (x + n, y)], fill=s.r.choice([(214, 214, 166), (72, 108, 104), (40, 78, 80), (120, 148, 128)]))
    for x in (60, 170, 246, 350, 470):
        for y in range(180, 206, 2):
            j = s.r.uniform(-2, 2)
            s.d.line([(x + j, y), (x + j + 9, y)], fill=(52, 86, 78))

    # Mangroves on stilt roots, framing the sides.
    def mangrove(x, y, k, dark, lit):
        for i in range(9):
            a = (i - 4) / 4
            pts = [(x + a * 40 * k * t, y - (1 - t ** 2) * 36 * k) for t in (0, .3, .6, .85, 1)]
            s.d.line(pts, fill=dark if i % 2 else mix(dark, lit, .3), width=max(2, round(3 * k)))
        s.d.line([(x, y - 34 * k), (x - 5 * k, y - 74 * k), (x + 3 * k, y - 112 * k)], fill=dark, width=round(8 * k))
        s.d.line([(x - 2 * k, y - 34 * k), (x - 7 * k, y - 74 * k)], fill=mix(dark, lit, .5), width=2)
        for a in (-1, 1):
            s.d.line([(x - 4 * k, y - 70 * k), (x + a * 34 * k, y - 108 * k)], fill=dark, width=round(4 * k))
        for _ in range(60):
            a = x + max(-62, min(62, s.r.gauss(0, 34))) * k
            b = y - 118 * k + max(-20, min(20, s.r.gauss(0, 13))) * k
            n = s.r.uniform(6, 12) * k
            c = mix(lit, (22, 46, 44), min(1, max(0, (b - (y - 142 * k)) / (46 * k))))
            s.d.ellipse([a - n, b - n * .55, a + n, b + n * .55], fill=c)
    mangrove(34, 230, 1.05, (48, 40, 42), (84, 138, 84))
    mangrove(488, 230, 1.15, (44, 38, 42), (76, 128, 80))
    # Lilies.
    for _ in range(26):
        x, y = s.r.randrange(90, 440), s.r.uniform(196, 226)
        n = 3 + (y - 190) * .2
        s.d.ellipse([x - n, y - n * .3, x + n, y + n * .3], fill=(72, 128, 82))
        s.d.line([(x - n * .6, y - 1), (x + n * .5, y - 1)], fill=(120, 172, 106))
        if s.r.random() < .4:
            s.d.polygon([(x - 3, y - 1), (x - 2, y - 5), (x, y - 3), (x + 2, y - 5), (x + 3, y - 1)], fill=(238, 172, 206))
    # Something is watching.
    s.d.ellipse([292, 204, 298, 209], fill=(58, 78, 58)); s.d.ellipse([302, 204, 308, 209], fill=(58, 78, 58))
    s.d.point([(294, 206), (304, 206)], fill=(250, 214, 90))
    s.d.line([(284, 210), (326, 210)], fill=(150, 170, 140))
    # Reeds.
    for _ in range(90):
        x = s.r.choice([s.r.gauss(110, 26), s.r.gauss(410, 26), s.r.uniform(0, W)])
        h = s.r.uniform(10, 30)
        s.d.line([(x, 232), (x + s.r.uniform(-4, 4), 232 - h)], fill=s.r.choice([(66, 104, 66), (96, 134, 76), (46, 82, 62)]))
        if h > 24:
            s.d.rectangle([x, 232 - h, x + 1, 238 - h], fill=(112, 74, 50))
    s.ground((78, 66, 54), (34, 32, 36), (104, 148, 78), (62, 92, 58), [(120, 166, 86), (84, 128, 70), (146, 186, 98)], (54, 48, 44), tuft_h=(3, 8))
    for _ in range(7):
        x, y = s.r.randrange(W), s.r.randrange(246, 296)
        n = s.r.uniform(14, 34)
        s.d.ellipse([x - n, y - 2, x + n, y + 3], fill=(52, 68, 72))
        s.d.line([(x - n * .6, y - 1), (x + n * .2, y - 1)], fill=(116, 134, 126))
    s.save("billabong")


def gum_forest():
    s = Scene(23)
    s.sky([(0, (10, 16, 40)), (.5, (24, 48, 84)), (1, (76, 122, 140))])
    for _ in range(90):
        s.d.point((s.r.randrange(W), s.r.randrange(130)), fill=s.r.choice([(210, 224, 244), (140, 160, 200)]))
    s.glow(330, 82, (64, 48, 38), (170, 210, 240), 34)
    s.d.ellipse([302, 54, 358, 110], fill=(236, 242, 236))
    for x, y, n in ((318, 74, 6), (338, 92, 8), (342, 68, 4), (322, 96, 3)):
        s.d.ellipse([x - n, y - n, x + n, y + n], fill=(208, 220, 220))
    s.ridge(196, 12, 3, (46, 84, 104), rough=3)

    # Trunks, back to front. Gums are pale, with bark peeling in ribbons.
    def trunk(x, w, base, lit, dark, ribbons):
        lean = s.r.uniform(-14, 14)
        for y in range(-2, base):
            t = 1 - y / base
            cx = x + lean * t * t
            hw = w * (.62 + .38 * (1 - t)) / 2 + (3 * (1 - t) ** 12 * w / 8)
            s.d.line([(cx - hw, y), (cx + hw, y)], fill=dark)
            s.d.line([(cx - hw * .2, y), (cx + hw * .72, y)], fill=lit)
        for _ in range(ribbons):
            y = s.r.uniform(6, base - 34)
            t = 1 - y / base
            cx = x + lean * t * t + s.r.uniform(-w * .3, w * .3)
            s.d.line([(cx, y), (cx + s.r.uniform(-2, 2), y + s.r.uniform(8, 26))], fill=mix(dark, (92, 70, 66), .5), width=1 + (w > 14))
        return lean
    for _ in range(26):
        trunk(s.r.uniform(-10, W), s.r.uniform(3, 6), 214, (72, 112, 128), (54, 90, 108), 0)
    s.mist(110, (110, 160, 170), 80)
    for x in (40, 118, 176, 236, 286, 372, 420, 484):
        trunk(x + s.r.uniform(-8, 8), s.r.uniform(8, 12), 224, (112, 144, 150), (58, 84, 98), 5)
    s.mist(150, (120, 170, 176), 80)
    # Eyes between the trees.
    for x, y in ((92, 96), (206, 62), (262, 128), (398, 118), (452, 80), (150, 148)):
        s.d.rectangle([x, y, x + 2, y + 1], fill=(255, 70, 50)); s.d.rectangle([x + 6, y, x + 8, y + 1], fill=(255, 70, 50))
    trunk(6, 34, 232, (168, 180, 176), (74, 88, 100), 16)
    trunk(506, 40, 232, (160, 174, 172), (70, 84, 98), 18)
    for x, y, a in ((20, 92, 1), (494, 70, -1)):
        s.d.line([(x, y), (x + a * 60, y - 34), (x + a * 104, y - 42)], fill=(82, 96, 106), width=7)
        s.d.line([(x, y - 2), (x + a * 60, y - 36), (x + a * 104, y - 44)], fill=(150, 166, 166), width=2)
    # Canopy: hanging, sickle-shaped leaves.
    for _ in range(1100):
        x = s.r.uniform(-5, W)
        y = abs(s.r.gauss(0, 22)) + 10 * abs(math.sin(x * .021 + 1)) - 4
        a, n = s.r.uniform(1.1, 2.0), s.r.uniform(6, 13)
        s.d.line([(x, y), (x + n * math.cos(a), y + n * math.sin(a))], fill=s.r.choice([(20, 42, 52), (28, 58, 64), (42, 82, 82), (16, 32, 46)]), width=2)
    # Bracken.
    for _ in range(80):
        x, h = s.r.randrange(W), s.r.uniform(8, 20)
        for k in range(-3, 4):
            s.d.line([(x, 232), (x + k * h * .32, 232 - h + abs(k) * 2.6)], fill=s.r.choice([(30, 66, 66), (44, 90, 80), (24, 52, 58)]))
    s.ground((52, 60, 58), (18, 22, 34), (78, 122, 98), (44, 74, 70), [(92, 142, 108), (62, 104, 90), (118, 160, 118)], (36, 42, 48))
    for _ in range(90):
        x, y, a = s.r.randrange(W), s.r.randrange(238, 306), s.r.uniform(-.6, .6)
        s.d.line([(x, y), (x + 5 * math.cos(a), y + 5 * math.sin(a))], fill=s.r.choice([(120, 84, 66), (92, 70, 66), (146, 108, 74)]))
    s.save("gum_forest")


def fern_creek():
    s = Scene(37)
    s.sky([(0, (120, 176, 168)), (.5, (190, 216, 180)), (1, (244, 236, 196))])
    s.ridge(130, 26, 3, (158, 196, 172), rough=2)
    s.ridge(156, 24, 3, (118, 168, 144), rough=2.5)
    # Rainforest trunks fading into mist.
    for _ in range(26):
        x, w = s.r.uniform(0, W), s.r.uniform(3, 7)
        s.d.rectangle([x, 0, x + w, 210], fill=mix((104, 150, 132), (134, 176, 152), s.r.random()))
    s.mist(60, (236, 240, 210), 130)

    # Cliff and waterfall.
    def rock(x, y, n, k=.7):
        pts = [(x + n * math.cos(a) * s.r.uniform(.82, 1.08), y + n * k * math.sin(a) * s.r.uniform(.82, 1.08)) for a in [i * math.tau / 9 for i in range(9)]]
        s.d.polygon(pts, fill=(84, 98, 98))
        s.d.polygon([(px - n * .1, py - n * k * .16) if py < y else (px * .7 + x * .3, y + n * .05) for px, py in pts], fill=(126, 142, 134))
        s.d.line([p for p in sorted(pts) if p[1] < y - n * k * .3], fill=(110, 158, 84), width=3)
    for y in range(66, 226, 15):
        for x in range(318, 470, 24):
            rock(x + s.r.uniform(-7, 7) + (y % 2) * 9, y + s.r.uniform(-4, 4), s.r.uniform(15, 22))
    for x in range(376, 414):
        edge = min(x - 376, 413 - x) / 19
        for y in range(56, 214):
            v = .5 + .5 * math.sin(x * 1.7 + 3 * math.sin(y * .05 + x)) * (.4 + .6 * edge)
            s.d.point((x, y), fill=mix((150, 198, 204), (250, 254, 250), min(1, max(0, v))))
    # Pool.
    for y in range(204, GROUND + 1):
        s.d.line([(0, y), (W, y)], fill=mix((176, 216, 200), (58, 124, 128), ((y - 204) / 28) ** .7))
    for _ in range(170):
        x, y = s.r.randrange(W), s.r.randrange(206, 231)
        s.d.line([(x, y), (x + s.r.uniform(3, 14), y)], fill=s.r.choice([(214, 238, 220), (96, 158, 154), (70, 134, 136)]))
    s.soft(lambda g: [g.ellipse([395 + a - 17, 206 + b - 7, 395 + a + 17, 206 + b + 7], fill=(255, 255, 250, 80)) for a, b in ((-22, 2), (20, 1), (0, -3), (-8, 5), (12, 6), (30, 5), (-34, 6))])
    for x, y, n in ((300, 216, 15), (468, 214, 18), (330, 224, 10), (250, 226, 9), (150, 224, 13), (118, 228, 9), (500, 226, 14)):
        rock(x, y, n, .55)

    # Tree ferns.
    def fern(x, base, h, n, dark, lit):
        s.d.line([(x, base), (x + 3, base - h)], fill=(74, 58, 48), width=8)
        for y in range(int(base - h), base, 5):
            s.d.line([(x - 3, y), (x + 5, y + 2)], fill=(104, 82, 62))
        for i in range(13):
            a = math.pi * (i + .5) / 13
            pts = []
            for k in range(12):
                t = k / 11
                pts.append((x + 3 + n * t * math.cos(a), base - h - n * .62 * math.sin(a) * t + n * .62 * t * t))
            c = mix(dark, lit, s.r.random())
            s.d.line(pts, fill=c, width=2)
            for (xa, ya), k in zip(pts[1:], range(1, 12)):
                m = 7 * math.sin(math.pi * k / 12) + 2
                s.d.line([(xa, ya), (xa - m * .3, ya + m)], fill=c)
                s.d.line([(xa, ya), (xa + m * .5, ya - m * .4)], fill=mix(c, lit, .3))
    fern(214, 226, 62, 46, (62, 116, 76), (120, 174, 96))
    fern(66, 232, 98, 72, (40, 92, 64), (104, 162, 84))
    fern(494, 232, 84, 60, (38, 88, 62), (98, 154, 82))
    # Sun through the canopy.
    def rays(g):
        for x, w in ((40, 26), (120, 40), (204, 18), (262, 34)):
            g.polygon([(x, 0), (x + w, 0), (x + w + 120, GROUND), (x + 90, GROUND)], fill=(255, 250, 206, 34))
    s.soft(rays)
    for _ in range(420):
        x = s.r.uniform(-5, W)
        y = abs(s.r.gauss(0, 13)) + 8 * abs(math.sin(x * .025))
        n = s.r.uniform(3, 7)
        s.d.ellipse([x - n, y - n * .6, x + n, y + n * .6], fill=s.r.choice([(44, 96, 68), (66, 124, 80), (96, 156, 88), (34, 78, 62)]))
    s.ground((104, 100, 82), (46, 54, 54), (124, 176, 84), (70, 116, 66), [(146, 196, 96), (96, 150, 78), (178, 214, 116)], (74, 76, 68), gap=(4, 9))
    for _ in range(46):
        x, y, n = s.r.randrange(W), s.r.randrange(244, 304), s.r.uniform(3, 8)
        s.d.ellipse([x - n, y - n * .5, x + n, y + n * .5], fill=(72, 78, 76))
        s.d.ellipse([x - n * .8, y - n * .5, x + n * .6, y + n * .1], fill=s.r.choice([(142, 148, 136), (122, 132, 126), (158, 152, 128)]))
    s.save("fern_creek")


def worksite():
    """A house going up on the edge of town, at smoko."""
    s = Scene(52)
    s.sky([(0, (74, 146, 200)), (.55, (150, 200, 218)), (.85, (240, 226, 190)), (1, (248, 214, 164))])
    for x, y, w in ((40, 50, 70), (66, 42, 50), (330, 66, 90), (366, 56, 54), (210, 34, 60)):
        s.soft(lambda g: g.ellipse([x, y, x + w, y + w * .22], fill=(255, 255, 250, 150)))
    s.ridge(184, 14, 4, (138, 176, 168))
    # Rooftops of the finished houses.
    for _ in range(16):
        x, w, h = s.r.uniform(-10, W), s.r.uniform(26, 44), s.r.uniform(10, 15)
        c = s.r.choice([(166, 92, 76), (110, 116, 128), (150, 112, 88), (92, 104, 112)])
        s.d.rectangle([x + 3, 196, x + w - 3, 216], fill=s.r.choice([(220, 206, 178), (206, 184, 158), (190, 196, 190)]))
        s.d.polygon([(x - 2, 197), (x + w * .28, 197 - h), (x + w * .72, 197 - h), (x + w + 2, 197)], fill=c)
        s.d.line([(x + w * .28, 197 - h), (x + w * .72, 197 - h)], fill=mix(c, (255, 255, 255), .3))
    s.ridge(212, 6, 4, (150, 158, 96), (178, 182, 112), rough=2)

    # Crane.
    yel, yel_d = (246, 184, 40), (182, 120, 26)
    for y in range(26, 222, 10):
        s.d.line([(428, y), (440, y + 10)], fill=yel_d)
        s.d.line([(440, y), (428, y + 10)], fill=yel_d)
    s.d.rectangle([426, 26, 429, 226], fill=yel); s.d.rectangle([439, 26, 442, 226], fill=yel_d)
    s.d.line([(262, 40), (500, 40)], fill=yel, width=3); s.d.line([(262, 50), (500, 50)], fill=yel_d, width=2)
    for x in range(264, 500, 10):
        s.d.line([(x, 50), (x + 5, 41), (x + 10, 50)], fill=yel_d)
    s.d.polygon([(434, 14), (426, 40), (442, 40)], fill=yel_d)
    s.d.line([(434, 15), (270, 40)], fill=(90, 80, 80)); s.d.line([(434, 15), (494, 40)], fill=(90, 80, 80))
    s.d.rectangle([478, 50, 498, 66], fill=(120, 118, 124)); s.d.rectangle([442, 44, 456, 60], fill=(226, 232, 236))
    s.d.line([(300, 51), (300, 92)], fill=(70, 64, 70))
    s.d.rectangle([282, 92, 318, 97], fill=(176, 122, 72)); s.d.rectangle([284, 98, 316, 102], fill=(148, 98, 56))
    s.d.line([(283, 92), (300, 84), (317, 92)], fill=(70, 64, 70))

    # Timber frame, half clad.
    pine, pine_d = (226, 178, 112), (166, 118, 70)
    s.d.rectangle([92, 222, 278, 230], fill=(176, 174, 168))
    for x in range(96, 276, 15):
        s.d.rectangle([x, 148, x + 3, 222], fill=pine); s.d.line([(x + 3, 148), (x + 3, 222)], fill=pine_d)
    for y in (146, 184, 218):
        s.d.rectangle([94, y, 277, y + 4], fill=pine); s.d.line([(94, y + 4), (277, y + 4)], fill=pine_d)
    for x in range(96, 276, 30):
        s.d.line([(x, 146), (185, 104)] if x < 185 else [(x + 2, 146), (185, 104)], fill=pine_d, width=2)
    s.d.line([(86, 150), (185, 102), (284, 150)], fill=pine, width=4)
    s.d.rectangle([96, 150, 140, 220], fill=(188, 96, 70))
    for r, y in enumerate(range(150, 220, 5)):
        s.d.line([(96, y), (140, y)], fill=(214, 160, 130))
        for x in range(96 + (r % 2) * 5, 140, 10):
            s.d.line([(x, y), (x, y + 5)], fill=(214, 160, 130))
    # Scaffolding.
    pole, pole_d = (150, 158, 170), (102, 110, 124)
    for x in (246, 274, 302, 330):
        s.d.rectangle([x, 112, x + 2, 230], fill=pole); s.d.line([(x + 2, 112), (x + 2, 230)], fill=pole_d)
    for y in (126, 162, 198):
        s.d.rectangle([240, y, 338, y + 3], fill=(196, 148, 92)); s.d.line([(240, y + 4), (338, y + 4)], fill=pole_d)
        s.d.line([(246, y - 12), (332, y - 12)], fill=pole)
    for x in (246, 302):
        s.d.line([(x, 230), (x + 28, 200)], fill=pole_d); s.d.line([(x + 28, 196), (x, 166)], fill=pole_d)

    # Portaloo, and a ute with the tools in the back.
    s.d.rectangle([22, 176, 50, 230], fill=(54, 128, 172)); s.d.rectangle([44, 176, 50, 230], fill=(38, 96, 136))
    s.d.rectangle([19, 171, 53, 177], fill=(226, 232, 236)); s.d.rectangle([26, 184, 41, 228], outline=(38, 96, 136))
    s.d.rectangle([31, 188, 36, 193], fill=(226, 232, 236))
    white, shade = (238, 240, 238), (178, 184, 190)
    s.d.polygon([(362, 208), (404, 208), (412, 188), (438, 188), (450, 207), (478, 210), (482, 226), (360, 226)], fill=white)
    s.d.rectangle([360, 218, 482, 226], fill=shade)
    s.d.polygon([(410, 206), (415, 192), (424, 192), (424, 206)], fill=(74, 104, 126)); s.d.polygon([(428, 206), (428, 192), (437, 192), (445, 206)], fill=(92, 126, 148))
    s.d.rectangle([364, 198, 402, 208], fill=(196, 62, 48)); s.d.line([(364, 202), (402, 202)], fill=(142, 40, 36))
    s.d.line([(358, 196), (408, 184)], fill=pine, width=2)
    for x in (384, 458):
        s.d.ellipse([x - 10, 215, x + 10, 235], fill=(42, 40, 46)); s.d.ellipse([x - 4, 221, x + 4, 229], fill=shade)
    s.d.rectangle([477, 212, 482, 216], fill=(255, 214, 110))
    # Cones, and an esky.
    for x in (70, 344, 500):
        s.d.polygon([(x - 5, 230), (x - 1, 214), (x + 1, 214), (x + 5, 230)], fill=(250, 110, 34))
        s.d.line([(x - 3, 222), (x + 3, 222)], fill=white, width=3); s.d.rectangle([x - 8, 229, x + 8, 231], fill=(206, 82, 28))
    s.d.rectangle([150, 220, 170, 230], fill=(206, 52, 48)); s.d.rectangle([149, 216, 171, 220], fill=white)

    s.ground((176, 134, 92), (92, 64, 50), (204, 164, 112), (146, 106, 72), [(150, 156, 82), (182, 178, 100), (128, 134, 72)], (138, 102, 70), tuft_h=(2, 5), gap=(16, 44))
    # Tyre tracks.
    for y in (250, 266):
        for x in range(0, W, 7):
            s.d.line([(x, y + round(2 * math.sin(x * .02))), (x + 4, y + 4 + round(2 * math.sin(x * .02)))], fill=(140, 102, 70))
    s.save("worksite")


def lounge_room():
    """Doug's place, the week after Christmas. Everyone else has cleared out."""
    s = Scene(61)
    s.sky([(0, (92, 62, 40)), (.35, (134, 94, 56)), (1, (168, 122, 72))])
    # Lamplight up the wall.
    s.glow(424, 118, (150, 118, 88, 60, 36), (255, 206, 110), 30)
    s.d.rectangle([0, 212, W, GROUND], fill=(86, 52, 36)); s.d.line([(0, 212), (W, 212)], fill=(126, 82, 54))
    s.d.rectangle([0, 18, W, 24], fill=(116, 78, 48)); s.d.line([(0, 25), (W, 25)], fill=(74, 48, 34))
    # Window onto a warm night.
    s.d.rectangle([44, 50, 118, 134], fill=(226, 206, 172)); s.d.rectangle([49, 55, 113, 129], fill=(28, 36, 74))
    for _ in range(26):
        s.d.point((s.r.randrange(50, 112), s.r.randrange(56, 110)), fill=(200, 210, 240))
    s.d.ellipse([88, 62, 100, 74], fill=(244, 240, 214))
    s.d.polygon([(49, 129), (49, 116), (64, 110), (82, 117), (98, 108), (113, 116), (113, 129)], fill=(18, 26, 48))
    s.d.rectangle([79, 55, 82, 129], fill=(226, 206, 172)); s.d.rectangle([49, 90, 113, 93], fill=(226, 206, 172))
    for a, b in ((36, 54), (108, 126)):
        s.d.polygon([(a, 44), (b, 44), (b - (4 if a < 80 else 0), 146), (a + (0 if a < 80 else 4), 146)], fill=(122, 40, 44))
        for x in range(a + 3, b - 2, 5):
            s.d.line([(x, 46), (x, 144)], fill=(92, 28, 36))
    s.d.line([(30, 43), (132, 43)], fill=(196, 150, 70), width=3)
    # A family of odd frames.
    for x, y, w, h, c in ((150, 62, 30, 24, (84, 120, 110)), (190, 50, 24, 32, (178, 104, 70)), (224, 66, 34, 24, (96, 104, 146)), (160, 94, 22, 18, (198, 166, 92))):
        s.d.rectangle([x - 2, y - 2, x + w + 2, y + h + 2], fill=(66, 40, 28)); s.d.rectangle([x, y, x + w, y + h], fill=c)
        s.d.polygon([(x, y + h), (x + w * .35, y + h * .45), (x + w * .6, y + h * .75), (x + w * .8, y + h * .5), (x + w, y + h)], fill=mix(c, (30, 24, 30), .4))
    # Bookshelf, overflowing.
    s.d.rectangle([450, 60, 520, 226], fill=(64, 38, 28)); s.d.rectangle([450, 60, 453, 226], fill=(104, 66, 44))
    for y in (92, 126, 160, 194, 224):
        x = 455
        while x < 518:
            w, h = s.r.randrange(3, 8), s.r.randrange(17, 28)
            c = s.r.choice([(170, 60, 50), (62, 98, 120), (200, 160, 80), (86, 120, 82), (214, 200, 172), (110, 70, 110), (190, 110, 60)])
            s.d.rectangle([x, y - h, x + w - 1, y], fill=c); s.d.line([(x, y - h + 5), (x + w - 1, y - h + 5)], fill=mix(c, (255, 240, 200), .5))
            x += w + (s.r.random() < .12) * 5
        s.d.rectangle([453, y + 1, 520, y + 4], fill=(104, 66, 44))

    # The leather couch.
    le, hi, lo = (70, 38, 34), (110, 64, 48), (42, 22, 24)
    s.d.rounded_rectangle([176, 146, 372, 214], 14, fill=le)
    s.d.rounded_rectangle([182, 146, 366, 154], 5, fill=hi)
    for x in range(194, 366, 17):
        for y in (164, 178):
            s.d.ellipse([x - 1, y - 1, x + 1, y + 1], fill=lo)
            s.d.line([(x, y), (x + 8, y + 9)], fill=mix(le, lo, .5)); s.d.line([(x, y), (x - 8, y + 9)], fill=mix(le, lo, .5))
    for a in (188, 247, 306):
        s.d.rounded_rectangle([a, 188, a + 57, 208], 6, fill=mix(le, hi, .25)); s.d.line([(a + 5, 189), (a + 52, 189)], fill=hi)
    s.d.rectangle([184, 206, 364, 222], fill=lo)
    for a, b in ((158, 192), (356, 390)):
        s.d.rounded_rectangle([a, 166, b, 224], 12, fill=le); s.d.ellipse([a + 3, 166, b - 3, 192], fill=hi); s.d.ellipse([a + 8, 171, b - 8, 187], fill=le)
    for x in (166, 382):
        s.d.rectangle([x - 3, 224, x + 3, 231], fill=(48, 28, 22))
    # A cushion with a kangaroo-coloured pattern, thrown any old how.
    s.d.polygon([(318, 172), (348, 166), (354, 190), (324, 196)], fill=(206, 130, 84)); s.d.line([(322, 184), (351, 178)], fill=(240, 200, 150), width=2)

    # Side table and lamp.
    s.d.rectangle([402, 186, 444, 191], fill=(140, 86, 52)); s.d.rectangle([406, 191, 410, 230], fill=(92, 54, 36)); s.d.rectangle([436, 191, 440, 230], fill=(92, 54, 36))
    s.d.polygon([(418, 186), (428, 186), (432, 168), (426, 152), (420, 152), (414, 168)], fill=(150, 52, 36)); s.d.line([(419, 178), (417, 168), (421, 156)], fill=(224, 130, 84))
    s.d.rectangle([421, 144, 425, 152], fill=(206, 160, 70))
    s.d.polygon([(410, 108), (436, 108), (448, 145), (398, 145)], fill=(255, 226, 150)); s.d.polygon([(416, 108), (430, 108), (434, 145), (412, 145)], fill=(255, 246, 204))
    s.d.line([(398, 145), (448, 145)], fill=(230, 160, 80), width=2)

    # Coffee table: Santa hat, a game controller, a box of something.
    s.d.rectangle([26, 200, 142, 207], fill=(150, 84, 48)); s.d.line([(26, 200), (142, 200)], fill=(204, 130, 78)); s.d.rectangle([26, 207, 142, 210], fill=(96, 50, 34))
    for x in (32, 132):
        s.d.rectangle([x, 210, x + 5, 231], fill=(96, 50, 34))
    s.d.rectangle([94, 164, 122, 200], fill=(196, 150, 98)); s.d.rectangle([94, 164, 99, 200], fill=(162, 118, 74)); s.d.rectangle([102, 176, 119, 194], fill=(236, 232, 222))
    s.d.polygon([(107, 190), (104, 182), (110, 185), (112, 179), (115, 186), (117, 183), (115, 190)], fill=(92, 142, 82)); s.d.rectangle([94, 160, 122, 164], fill=(176, 130, 84))
    s.d.polygon([(38, 196), (46, 182), (60, 178), (70, 188), (66, 197)], fill=(196, 36, 40)); s.d.line([(38, 197), (68, 197)], fill=(246, 244, 240), width=5); s.d.ellipse([68, 188, 77, 197], fill=(250, 248, 244))
    s.d.rounded_rectangle([76, 194, 92, 200], 3, fill=(44, 44, 52)); s.d.ellipse([74, 195, 80, 203], fill=(44, 44, 52)); s.d.ellipse([88, 195, 94, 203], fill=(44, 44, 52)); s.d.point([(80, 196), (88, 196)], fill=(120, 220, 130))
    # Green tub of wrapping paper.
    s.d.polygon([(3, 198), (27, 198), (24, 231), (6, 231)], fill=(34, 104, 70)); s.d.line([(3, 199), (27, 199)], fill=(72, 152, 104), width=2)
    for k, c in ((6, (220, 70, 64)), (12, (236, 226, 190)), (18, (80, 140, 200)), (23, (240, 190, 80))):
        s.d.polygon([(k - 4, 198), (k - 2, 188), (k + 3, 186), (k + 4, 198)], fill=c)
    # Fairy lights nobody has taken down.
    for x in range(0, W, 3):
        s.d.point((x, 30 + round(7 * abs(math.sin(x * .03)))), fill=(50, 60, 46))
    for i, x in enumerate(range(6, W, 17)):
        y = 32 + round(7 * abs(math.sin(x * .03)))
        c = ((250, 90, 80), (255, 214, 100), (110, 220, 140), (120, 180, 255))[i % 4]
        s.soft(lambda g: g.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(*c, 70))); s.d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=c)

    # The good rug, seen from the front edge.
    for y in range(GROUND, H):
        s.d.line([(0, y), (W, y)], fill=mix((158, 34, 38), (84, 18, 28), (y - GROUND) / (H - GROUND)))
    s.d.rectangle([0, GROUND - 1, W, GROUND], fill=(222, 196, 156)); s.d.rectangle([0, GROUND + 1, W, GROUND + 3], fill=(66, 20, 28))
    for x in range(0, W, 4):
        s.d.line([(x, GROUND + 1), (x + 1, GROUND + 4)], fill=(222, 196, 156))
    for x in range(-6, W, 14):
        s.d.polygon([(x, 243), (x + 7, 239), (x + 14, 243), (x + 7, 247)], fill=(48, 22, 36)); s.d.point((x + 7, 243), fill=(226, 200, 160))
    s.d.line([(0, 250), (W, 250)], fill=(214, 176, 130)); s.d.line([(0, 252), (W, 252)], fill=(48, 22, 36))
    for r, (y, n) in enumerate(((263, 15), (281, 19), (301, 23))):
        for x in range((r % 2) * 28 - 10, W + 30, 56):
            s.d.ellipse([x - n, y - n * .36, x + n, y + n * .36], fill=(40, 24, 40)); s.d.ellipse([x - n * .8, y - n * .27, x + n * .8, y + n * .27], fill=(222, 196, 160))
            s.d.ellipse([x - n * .5, y - n * .17, x + n * .5, y + n * .17], fill=(150, 34, 40)); s.d.line([(x - n * .7, y), (x + n * .7, y)], fill=(40, 24, 40))
            s.d.polygon([(x + 22, y), (x + 28, y - 3), (x + 34, y), (x + 28, y + 3)], fill=(206, 150, 110))
    s.save("lounge_room")


if __name__ == "__main__":
    outback()
    billabong()
    gum_forest()
    fern_creek()
    worksite()
    lounge_room()
