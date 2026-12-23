#!/usr/bin/env python3
"""Paints assets/ui/logo.png and assets/ui/crossing.png. Needs Pillow."""
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets")
INK = (24, 14, 18, 255)


def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def word_mask(text, size, font):
    img = Image.new("1", (size[0] // 5, size[1] // 5))
    ImageDraw.Draw(img).text((0, 0), text, font=font, fill=1)
    return img.resize(size, Image.NEAREST)


def logo():
    # The 8 px font at 5x, so every font pixel is a 5x5 block.
    font = ImageFont.truetype(os.path.join(ROOT, "fonts", "press_start_2p.ttf"), 8)
    w, h = 252, 94
    mask = Image.new("1", (w, h))
    mask.paste(word_mask("MORTAL", (240, 40), font), (6, 5))
    mask.paste(word_mask("WOMBAT", (240, 40), font), (6, 49))
    # Three claw marks torn through both words.
    claw = Image.new("1", (w, h))
    d = ImageDraw.Draw(claw)
    for i in range(3):
        x = 158 + i * 19
        d.polygon([(x + 34, 2), (x + 37, 4), (x - 1, 90), (x - 6, 92)], fill=1)
    m, c = mask.load(), claw.load()
    out = Image.new("RGBA", (w, h))
    o = out.load()
    for y in range(h):
        for x in range(w):
            if m[x, y]:
                for ax in range(-3, 4):
                    for ay in range(-3, 6):
                        if 0 <= x + ax < w and 0 <= y + ay < h:
                            o[x + ax, y + ay] = INK
    for y in range(h):
        # Each word runs from sunlit sand to red earth.
        t = ((y - 5) % 44) / 36
        for x in range(w):
            if m[x, y]:
                col = mix((255, 222, 120), (206, 62, 34), min(1, max(0, t)))
                if y > 0 and not m[x, y - 1]:
                    col = (255, 246, 206, 255)
                elif y + 1 < h and not m[x, y + 1]:
                    col = (128, 32, 28, 255)
                o[x, y] = (70, 12, 20, 255) if c[x, y] else col
    out.save(os.path.join(ROOT, "ui", "logo.png"))


def crossing():
    """The roadside animal warning sign."""
    n = 96
    img = Image.new("RGBA", (n, 150))
    d = ImageDraw.Draw(img)
    d.rectangle([44, 80, 51, 149], fill=(118, 112, 112, 255), outline=INK)
    c = 48
    for r, col in ((47, INK), (45, (250, 196, 44, 255)), (41, INK), (39, (250, 196, 44, 255))):
        d.polygon([(c, c - r), (c + r, c), (c, c + r), (c - r, c)], fill=col)
    # Wombat, side on.
    d.ellipse([25, 34, 63, 58], fill=INK)
    d.ellipse([52, 35, 72, 52], fill=INK)
    d.rectangle([66, 42, 75, 50], fill=INK)
    d.polygon([(56, 38), (57, 31), (62, 37)], fill=INK)
    for x in (29, 36, 52, 59):
        d.rectangle([x, 52, x + 5, 63], fill=INK)
    d.rectangle([66, 41, 67, 42], fill=(250, 196, 44, 255))
    d.rectangle([14, 98, 82, 116], fill=INK)
    d.rectangle([16, 100, 80, 114], fill=(250, 196, 44, 255))
    f = ImageFont.truetype(os.path.join(ROOT, "fonts", "silkscreen.ttf"), 8)
    d.fontmode = "1"
    d.text((20, 102), "NEXT 5 KM", font=f, fill=INK)
    img.save(os.path.join(ROOT, "ui", "crossing.png"))


logo()
crossing()
