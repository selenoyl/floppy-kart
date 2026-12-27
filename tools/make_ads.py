#!/usr/bin/env python3
"""Paints the ads for the factory-built karts into ads/. Take their pictures
with tools/make_showroom.gd first. Run: python3 tools/make_ads.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_signs import BIG, Sign
from PIL import Image, ImageDraw, ImageFilter

WIDE, HIGH = 1024, 512


def slope(top, bottom):
    strip = Image.new("RGB", (1, HIGH * BIG))
    for y in range(HIGH * BIG):
        share = y / (HIGH * BIG)
        strip.putpixel((0, y), tuple(round(a + (b - a) * share) for a, b in zip(top, bottom)))
    return strip.resize((WIDE * BIG, HIGH * BIG)).convert("RGBA")


def kart(sign, name, x, y, wide):
    picture = Image.open(f"karts/showroom/{name}.png")
    size = (wide * BIG, round(wide * picture.height / picture.width) * BIG)
    picture = picture.resize(size, Image.LANCZOS)
    at = (x * BIG, y * BIG)
    shade = Image.new("RGBA", sign.image.size)
    low = at[1] + size[1]
    ImageDraw.Draw(shade).ellipse([at[0] + size[0] * 0.02, low - size[1] * 0.3, at[0] + size[0] * 0.99, low + size[1] * 0.04], (0, 0, 0, 150))
    sign.image.alpha_composite(shade.filter(ImageFilter.GaussianBlur(12 * BIG)))
    sign.image.alpha_composite(picture, at)


def new(top, bottom):
    sign = Sign(WIDE, HIGH)
    sign.image.paste(slope(top, bottom))
    return sign


def save(sign, name):
    os.makedirs("ads", exist_ok=True)
    sign.image.convert("RGB").resize((WIDE, HIGH), Image.LANCZOS).save(f"ads/{name}.png")


def dentissimo():
    sign = new((255, 214, 120), (232, 96, 52))
    sign.ball(760, 300, 215, (255, 236, 170))
    for i in range(7):
        sign.box(-20, 330 + i * 27, 330 + i * 60, 336 + i * 27, (255, 240, 200))
    kart(sign, "dentissimo", 440, 96, 560)
    sign.text(330, 92, "DENTISSIMO", 104, (190, 20, 24), (255, 248, 230), 5, most=600)
    sign.text(196, 184, "You'll feel it.", 50, (110, 24, 20))
    save(sign, "dentissimo")


def brickwell():
    sign = new((120, 176, 216), (236, 220, 184))
    for row in range(6):
        for i in range(12):
            x = i * 100 - (row % 2) * 50 - 10
            sign.box(x, 392 + row * 22, x + 95, 410 + row * 22, ((168, 72, 48), (150, 60, 40), (182, 84, 58))[(i * 5 + row * 3) % 3])
    kart(sign, "brickwell", 26, 34, 500)
    sign.text(760, 142, "BRICKWELL", 104, (28, 58, 120), (250, 246, 236), 5, most=470)
    sign.text(760, 232, "Built like one.", 52, (70, 40, 30))
    save(sign, "brickwell")


def ohmy():
    sign = new((18, 34, 58), (34, 96, 120))
    for i in range(6):
        sign.ball(700, 330, 330 - i * 44, tuple(round(v + i * 6) for v in (30, 78, 104)))
    sign.box(0, 452, 1024, 512, (20, 44, 62))
    kart(sign, "ohmy", 430, 66, 560)
    sign.text(236, 130, "AMPERATOR", 150, (255, 255, 255), most=430)
    sign.text(236, 216, "It plugs in.", 50, (110, 235, 245))
    save(sign, "ohmy")


if __name__ == "__main__":
    dentissimo()
    brickwell()
    ohmy()
