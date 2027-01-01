#!/usr/bin/env python3
"""Paints the signs on the walls of the Break Room into breakroom/signs/.

Run from the project folder: python3 tools/make_signs.py
"""
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

FONT = "menu/fonts/lilita_one.woff2"
OUT = "breakroom/signs"
# Everything is painted this much bigger, for smooth edges.
BIG = 2

CREAM = (250, 238, 208)
INK = (38, 30, 34)
RED = (206, 48, 40)
YELLOW = (250, 194, 36)
GREEN = (38, 122, 74)
BLUE = (44, 108, 168)
WOOD = (120, 72, 38)
PINK = (255, 96, 150)


def font(size):
    return ImageFont.truetype(FONT, round(size * BIG))


class Sign:
    def __init__(self, wide, high, color=(0, 0, 0, 0)):
        self.wide, self.high = wide, high
        self.image = Image.new("RGBA", (wide * BIG, high * BIG), color)
        self.draw = ImageDraw.Draw(self.image)

    def box(self, x, y, x2, y2, color, r=0, line=None, thick=0):
        self.draw.rounded_rectangle([v * BIG for v in (x, y, x2, y2)], r * BIG, color, line, thick * BIG)

    def ball(self, x, y, r, color, line=None, thick=0):
        self.draw.ellipse([v * BIG for v in (x - r, y - r, x + r, y + r)], color, line, thick * BIG)

    def shape(self, points, color):
        self.draw.polygon([(x * BIG, y * BIG) for x, y in points], color)

    def line(self, points, color, thick):
        self.draw.line([(x * BIG, y * BIG) for x, y in points], color, round(thick * BIG), "curve")
        for x, y in points:
            self.ball(x, y, thick / 2, color)

    def text(self, x, y, words, size, color, rim=None, thick=0, shade=None, drop=4, turn=0, most=None):
        """Written around a middle. Shrinks to fit a width."""
        while most and font(size).getlength(words) > most * BIG:
            size -= 1
        layer = Image.new("RGBA", self.image.size) if turn else self.image
        pen = ImageDraw.Draw(layer)
        at = (x * BIG, y * BIG)
        if shade:
            pen.text((at[0] + drop * BIG, at[1] + drop * BIG), words, shade, font(size), "mm", stroke_width=thick * BIG, stroke_fill=shade)
        pen.text(at, words, color, font(size), "mm", stroke_width=thick * BIG, stroke_fill=rim)
        if turn:
            self.image.alpha_composite(layer.rotate(turn, Image.BICUBIC, center=at))

    def arched(self, x, y, words, size, color, radius, rim=None, thick=0):
        """Letters around the top of a circle whose middle is (x, y)."""
        f = font(size)
        turn = -f.getlength(words) / BIG / radius / 2
        for letter in words:
            wide = f.getlength(letter) / BIG / radius
            angle = turn + wide / 2
            self.text(x + math.sin(angle) * radius, y - math.cos(angle) * radius, letter, size, color, rim, thick, turn=-math.degrees(angle))
            turn += wide

    def wear(self, seed, chips=14, stain=0.12):
        """Years of oil, smoke and thrown mugs."""
        luck = random.Random(seed)
        w, h = self.image.size
        noise = Image.effect_noise((w // 24, h // 24), 60).resize((w, h), Image.BICUBIC)
        dirt = noise.point(lambda v: max(0, min(255, (v - 118) * 3)))
        alpha = self.image.getchannel("A")
        brown = Image.new("RGBA", (w, h), (70, 44, 22, 255))
        brown.putalpha(ImageChops.multiply(dirt.point(lambda v: int(v * stain)), alpha))
        self.image.alpha_composite(brown)
        for _ in range(chips):
            # Along the edges, where they get knocked.
            along = luck.random()
            side = luck.randrange(4)
            x, y = [(along * w, 0), (along * w, h), (0, along * h), (w, along * h)][side]
            r = luck.uniform(3, 9) * BIG
            ragged = [(x + math.cos(a) * r * luck.uniform(0.5, 1.2), y + math.sin(a) * r * luck.uniform(0.5, 1.2)) for a in [i * math.tau / 9 for i in range(9)]]
            self.draw.polygon(ragged, (96, 60, 40, 255))
        self.image.putalpha(alpha)

    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        self.image.resize((self.wide, self.high), Image.LANCZOS).save(f"{OUT}/{name}.png")


def target(sign, x, y, r, dark=INK, light=CREAM):
    """The crash test mark: a plus of light on dark, like the coins."""
    sign.ball(x, y, r, dark)
    for turn in range(4):
        a = math.radians(turn * 90)
        across = (math.cos(a) * r * 0.26, math.sin(a) * r * 0.26)
        out = (-math.sin(a) * r * 0.82, math.cos(a) * r * 0.82)
        sign.shape([(x + across[0], y + across[1]), (x + across[0] + out[0], y + across[1] + out[1]), (x - across[0] + out[0], y - across[1] + out[1]), (x - across[0], y - across[1])], light)


def dummy_head(sign, x, y, r, skin=YELLOW):
    sign.ball(x, y, r + 5, INK)
    sign.ball(x, y, r, skin)
    for side in (-1, 1):
        sign.ball(x + side * r * 0.36, y - r * 0.05, r * 0.15, INK)
        sign.ball(x + side * r * 0.36 + r * 0.05, y - r * 0.11, r * 0.045, (255, 255, 255))


def enamel(sign, color, rim, r=34):
    sign.box(0, 0, sign.wide, sign.high, INK, r)
    sign.box(5, 5, sign.wide - 5, sign.high - 5, rim, r - 4)
    sign.box(17, 17, sign.wide - 17, sign.high - 17, color, r - 14)
    for x in (30, sign.wide - 30):
        for y in (30, sign.high - 30):
            sign.ball(x, y, 6, (130, 126, 118))
            sign.ball(x - 1, y - 2, 3, (220, 216, 205))


def not_crashing():
    sign = Sign(768, 440)
    enamel(sign, YELLOW, INK)
    for i in range(-2, 24):
        x = i * 46
        sign.shape([(x, 418), (x + 23, 418), (x + 51, 368), (x + 28, 368)], INK)
    sign.box(0, 418, 768, 440, INK, 0)
    sign.box(0, 368, 17, 440, INK)
    sign.box(751, 368, 768, 440, INK)
    sign.text(384, 82, "HAVE YOU TRIED", 60, INK, most=660)
    sign.text(384, 188, "NOT CRASHING?", 98, RED, CREAM, 6, INK, 5, most=660)
    sign.text(384, 292, "Ask your supervisor if it is right for you", 32, INK, most=640)
    sign.text(384, 334, "(it isn't)", 24, (110, 78, 14))
    mask = Image.new("L", sign.image.size)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sign.image.width, sign.image.height], 34 * BIG, 255)
    sign.image.putalpha(mask)
    sign.wear(3)
    sign.save("not_crashing")


def employee():
    sign = Sign(560, 700)
    gold, dark_gold = (222, 170, 62), (150, 104, 30)
    sign.box(0, 0, 560, 700, dark_gold, 12)
    sign.box(8, 8, 552, 692, gold, 10)
    sign.box(30, 30, 530, 670, dark_gold, 6)
    sign.box(40, 40, 520, 660, CREAM, 4)
    sign.text(280, 82, "EMPLOYEE", 62, RED, most=430)
    sign.text(280, 134, "OF THE MONTH", 42, INK, most=430)
    sign.box(80, 170, 480, 540, (98, 156, 176))
    rays = Sign(560, 700)
    for i in range(9):
        a = i * math.tau / 18 + math.pi
        rays.shape([(280, 440), (280 + math.cos(a) * 420, 440 + math.sin(a) * 420), (280 + math.cos(a + 0.17) * 420, 440 + math.sin(a + 0.17) * 420)], (124, 182, 200))
    photo = tuple(v * BIG for v in (80, 170, 480, 540))
    sign.image.alpha_composite(rays.image.crop(photo), photo[:2])
    # What is left: a head, a spring and a pile.
    sign.box(80, 470, 480, 540, (84, 66, 58))
    for i in range(7):
        sign.line([(258, 402 + i * 11), (302, 408 + i * 11)], (170, 176, 182), 7)
    sign.line([(140, 500), (214, 478)], INK, 40)
    sign.line([(140, 500), (214, 478)], YELLOW, 30)
    sign.line([(356, 508), (420, 482), (440, 512)], INK, 40)
    sign.line([(356, 508), (420, 482), (440, 512)], YELLOW, 30)
    sign.box(222, 474, 340, 532, INK, 20)
    sign.box(227, 479, 335, 527, YELLOW, 16)
    target(sign, 281, 503, 19)
    dummy_head(sign, 280, 326, 78)
    sign.line([(250, 352), (264, 364), (296, 364), (310, 352)], INK, 6)
    sign.shape([(222, 262), (338, 262), (324, 214), (236, 214)], INK)
    sign.box(200, 256, 360, 272, INK, 8)
    sign.box(120, 562, 440, 640, dark_gold, 8)
    sign.box(124, 566, 436, 636, gold, 6)
    sign.text(280, 588, "GARY", 38, INK)
    sign.text(280, 619, "(mostly)", 22, INK)
    sign.wear(5, 0, 0.1)
    sign.save("employee")


def no_fighting():
    sign = Sign(768, 460)
    enamel(sign, CREAM, RED)
    # A fist, crossed out.
    sign.ball(170, 226, 124, CREAM, RED, 22)
    for i in range(4):
        sign.box(112 + i * 28, 172, 144 + i * 28, 236, INK, 14)
        sign.box(116 + i * 28, 176, 140 + i * 28, 232, YELLOW, 11)
    sign.box(108, 214, 228, 290, INK, 20)
    sign.box(113, 219, 223, 285, YELLOW, 16)
    sign.box(100, 206, 190, 240, INK, 16)
    sign.box(105, 211, 185, 235, YELLOW, 12)
    sign.line([(92, 148), (248, 304)], RED, 20)
    sign.text(520, 122, "NO FIGHTING", 84, RED, most=420)
    sign.text(520, 208, "during happy hour", 48, INK, most=420)
    sign.box(330, 262, 712, 334, INK, 12)
    sign.text(521, 298, "5:00 - 5:05", 46, YELLOW)
    sign.text(384, 400, "The rest of the day is between you and the floor", 30, (110, 84, 66), most=660)
    sign.wear(7)
    sign.save("no_fighting")


def races():
    """An arrow with bulbs around it. The bulbs glow on their own, see the scene."""
    sign = Sign(900, 420)
    whole = Image.new("L", sign.image.size)
    ImageDraw.Draw(whole).polygon([(x * BIG, y * BIG) for x, y in [(12, 84), (600, 84), (600, 12), (884, 210), (600, 408), (600, 336), (12, 336)]], 255)
    # Rounds the corners, and draws smaller ones inside each other.
    for inset, color in ((0, (92, 16, 22)), (9, YELLOW), (46, INK), (52, RED)):
        soft = whole
        for _ in range(inset * BIG // 8):
            soft = soft.filter(ImageFilter.MinFilter(17))
        soft = soft.filter(ImageFilter.GaussianBlur(7 * BIG)).point(lambda v: max(0, min(255, (v - 118) * 13)))
        sign.image.paste(Image.new("RGBA", sign.image.size, color + (255,)), (0, 0), soft)
    sign.text(330, 192, "RACES", 150, CREAM, INK, 6, INK, 7, most=440)
    sign.text(330, 278, "THIS WAY", 40, YELLOW, INK, 4)
    for i in range(4):
        x = 640 + i * 26
        for k in range(4):
            sign.box(x, 158 + k * 26, x + 26, 184 + k * 26, CREAM if (i + k) % 2 else INK)
    sign.save("races")


def specials():
    sign = Sign(640, 800)
    luck = random.Random(11)
    sign.box(0, 0, 640, 800, (78, 44, 22), 16)
    sign.box(6, 6, 634, 794, WOOD, 13)
    sign.box(34, 34, 606, 766, (26, 38, 34), 4)
    # Yesterday's special, badly wiped.
    smear = Image.new("RGBA", sign.image.size)
    pen = ImageDraw.Draw(smear)
    for _ in range(26):
        x, y = luck.uniform(80, 420) * BIG, luck.uniform(90, 720) * BIG
        pen.line([(x, y), (x + luck.uniform(80, 190) * BIG, y + luck.uniform(-26, 26) * BIG)], (190, 205, 198, 16), 34 * BIG)
    sign.image.alpha_composite(smear.filter(ImageFilter.GaussianBlur(9 * BIG)))
    white, amber, mint, rose = (238, 240, 230), (255, 208, 96), (150, 232, 190), (255, 150, 160)
    sign.text(320, 92, "TODAY'S", 46, white, turn=3)
    sign.text(320, 156, "SPECIALS", 88, amber, turn=2, most=500)
    sign.line([(120, 214), (240, 208), (400, 212), (522, 204)], amber, 4)
    for i, (name, about, price, color) in enumerate((("10W-30", "on the rocks", "2", white), ("5W-20", "shaken", "3", mint), ("MYSTERY DRUM", "don't ask", "?", rose))):
        y = 272 + i * 106
        sign.text(66 + font(46).getlength(name) / BIG / 2, y, name, 46, color)
        sign.text(70 + font(30).getlength(about) / BIG / 2, y + 40, about, 30, (182, 196, 188))
        sign.line([(440, y + 8), (494, y + 8)], (110, 126, 120), 3)
        sign.ball(538, y + 6, 27, None, color, 4)
        sign.text(538, y + 5, price, 34, color)
    # A mug, foaming over.
    sign.line([(256, 606), (262, 722), (372, 722), (378, 606)], white, 6)
    sign.line([(378, 628), (424, 632), (424, 688), (374, 694)], white, 6)
    sign.shape([(262, 636), (374, 636), (370, 716), (266, 716)], (92, 74, 34))
    for x, y, r in ((262, 606, 19), (292, 594, 24), (326, 598, 22), (358, 592, 24), (382, 608, 16)):
        sign.ball(x, y, r, (26, 38, 34), white, 5)
    sign.text(150, 668, "ALL YOU", 30, amber, turn=12)
    sign.text(160, 700, "CAN LEAK", 30, amber, turn=12)
    sign.text(504, 664, "GARY", 30, rose, turn=-10)
    sign.text(504, 696, "PAY UP", 30, rose, turn=-10)
    chalk = Image.effect_noise(sign.image.size, 46).point(lambda v: 26 if v > 150 else 0)
    dust = Image.new("RGBA", sign.image.size, (26, 38, 34, 255))
    inside = Image.new("L", sign.image.size)
    ImageDraw.Draw(inside).rectangle([v * BIG for v in (34, 34, 606, 766)], 255)
    dust.putalpha(ImageChops.multiply(chalk, inside))
    sign.image.alpha_composite(dust)
    sign.save("specials")


def plank(name, words, wide, color=YELLOW, small=None):
    """Two boards on a bit of rope, painted by hand."""
    luck = random.Random(name)
    high = 220
    sign = Sign(wide, high)
    for row, (y, y2) in enumerate(((24, 116), (112, 204))):
        lean = luck.uniform(-5, 5)
        edge = [(8 + luck.uniform(0, 8), y + lean), (wide - 8 - luck.uniform(0, 8), y - lean), (wide - 6, (y + y2) / 2), (wide - 10, y2 - lean), (10, y2 + lean), (4, (y + y2) / 2)]
        sign.shape([(x, v + 5) for x, v in edge], (60, 34, 18))
        sign.shape(edge, (140 - row * 10, 86 - row * 7, 46 - row * 5))
        for _ in range(9):
            at = luck.uniform(y + 14, y2 - 12)
            x = luck.uniform(20, wide * 0.6)
            sign.line([(x, at), (x + luck.uniform(60, wide * 0.35), at + luck.uniform(-3, 3))], (112, 66, 34), 2.5)
        for x in (32, wide - 32):
            sign.ball(x, (y + y2) / 2, 7, (58, 40, 30))
            sign.ball(x - 1, (y + y2) / 2 - 2, 3, (190, 180, 160))
    sign.text(wide / 2, 96 if small else 113, words, 96, color, INK, 6, INK, 5, most=wide - 100)
    if small:
        sign.text(wide / 2, 168, small, 34, CREAM, INK, 3, most=wide - 100)
    sign.save(name)


def incidents():
    sign = Sign(1000, 460)
    enamel(sign, CREAM, GREEN)
    sign.box(17, 17, 983, 134, GREEN, 18)
    sign.box(17, 100, 983, 134, GREEN)
    target(sign, 84, 78, 38, CREAM, GREEN)
    target(sign, 916, 78, 38, CREAM, GREEN)
    sign.text(500, 78, "SAFETY FIRST", 84, CREAM, most=700)
    sign.text(334, 222, "Workplace incidents", 56, INK, most=540)
    sign.text(334, 292, "since you walked in", 56, INK, most=540)
    sign.text(334, 372, "Second place gets a mop", 34, RED)
    sign.box(650, 160, 946, 412, (20, 18, 20), 18)
    sign.box(662, 172, 934, 400, (44, 12, 14), 10)
    sign.wear(9)
    sign.save("incidents")


if __name__ == "__main__":
    not_crashing()
    employee()
    no_fighting()
    races()
    specials()
    plank("lost_found", "LOST & FOUND", 720, small="mostly found")
    plank("cues", "CUES", 420, small="put them back")
    plank("wardrobe", "WARDROBE", 720)
    plank("armory", "ARMORY", 720)
    incidents()
