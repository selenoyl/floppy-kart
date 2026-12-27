"""Draws the reels and the pay table of the slot machines.
Run from the project folder: python3 tools/make_slots.py"""
from math import cos, pi, sin
from PIL import Image, ImageDraw, ImageFont

C = 512  # one symbol, before shrinking
INK = (24, 20, 22)


def nut(d):
    d.regular_polygon((256, 256, 190), 6, 0, fill=(150, 158, 170), outline=INK, width=16)
    d.ellipse((160, 160, 352, 352), fill=(196, 204, 214), outline=INK, width=14)
    d.ellipse((196, 196, 316, 316), fill=INK)


def can(d):
    d.polygon([(330, 200), (440, 96), (466, 118), (360, 260)], fill=(200, 60, 40), outline=INK)
    d.line([(330, 200), (440, 96), (466, 118), (360, 260)], fill=INK, width=14)
    d.rounded_rectangle((110, 180, 370, 440), 26, fill=(214, 66, 44), outline=INK, width=16)
    d.rounded_rectangle((170, 90, 310, 190), 40, outline=INK, width=30)
    d.ellipse((190, 250, 290, 390), fill=INK)
    d.polygon([(240, 215), (200, 300), (280, 300)], fill=INK)


def tire(d):
    d.ellipse((66, 66, 446, 446), fill=(38, 38, 44), outline=INK, width=14)
    for i in range(16):
        a = i * pi / 8
        d.line([(256 + 160 * cos(a), 256 + 160 * sin(a)), (256 + 186 * cos(a), 256 + 186 * sin(a))], fill=(92, 92, 102), width=16)
    d.ellipse((136, 136, 376, 376), fill=(240, 170, 40), outline=INK, width=14)
    for i in range(5):
        a = i * 2 * pi / 5 - pi / 2
        x, y = 256 + 70 * cos(a), 256 + 70 * sin(a)
        d.ellipse((x - 20, y - 20, x + 20, y + 20), fill=INK)
    d.ellipse((228, 228, 284, 284), fill=INK)


def chicken(d):
    for x in (215, 295):
        d.line([(x, 390), (x, 470)], fill=(240, 150, 30), width=20)
        d.line([(x - 30, 470), (x + 34, 470)], fill=(240, 150, 30), width=20)
    for x in (290, 325, 360):
        d.ellipse((x - 26, 44, x + 26, 110), fill=(214, 40, 40), outline=INK, width=10)
    d.polygon([(90, 190), (180, 300), (90, 330)], fill=(245, 245, 240), outline=INK)
    d.line([(180, 260), (90, 190), (90, 330)], fill=INK, width=14)
    d.ellipse((90, 200, 390, 420), fill=(250, 250, 246), outline=INK, width=16)
    d.ellipse((240, 76, 410, 260), fill=(250, 250, 246), outline=INK, width=16)
    d.rectangle((262, 220, 370, 290), fill=(250, 250, 246))
    d.polygon([(402, 150), (474, 178), (402, 204)], fill=(250, 170, 40), outline=INK)
    d.ellipse((330, 134, 366, 170), fill=INK)
    d.arc((150, 260, 300, 370), 20, 170, fill=INK, width=14)


def head(d):
    for x in (62, 450):
        d.ellipse((x - 52, 190, x + 52, 322), fill=INK)
    d.ellipse((60, 60, 452, 452), fill=(250, 200, 34), outline=INK, width=16)
    for x in (180, 332):
        d.ellipse((x - 40, 180, x + 40, 276), fill=INK)
    d.arc((180, 260, 332, 380), 20, 160, fill=INK, width=20)
    d.rectangle((232, 78, 280, 162), fill=(255, 255, 255))
    d.rectangle((214, 96, 298, 144), fill=(255, 255, 255))


KINDS = [nut, can, tire, chicken, head]
# As Slots.FACES.
FACES = [0, 1, 2, 0, 3, 1, 0, 4, 2, 3]


def symbol(kind, back=None):
    im = Image.new("RGBA", (C, C), back or (0, 0, 0, 0))
    KINDS[kind](ImageDraw.Draw(im))
    return im


strip = Image.new("RGB", (160, 1280), (238, 232, 216))
d = ImageDraw.Draw(strip)
for row, kind in enumerate(FACES):
    if kind == 4:
        d.rectangle((0, row * 128, 160, row * 128 + 128), fill=(196, 34, 44))
    s = symbol(kind).resize((112, 112), Image.LANCZOS)
    strip.paste(s, (24, row * 128 + 8), s)
    d.line([(0, row * 128), (160, row * 128)], fill=(170, 160, 140), width=2)
strip.save("breakroom/reel.png")

lil = "menu/fonts/lilita_one.ttf"
try:
    font = ImageFont.truetype(lil, 74)
except OSError:
    from fontTools.ttLib import TTFont
    f = TTFont("menu/fonts/lilita_one.woff2")
    f.flavor = None
    f.save("/tmp/lilita.ttf")
    font = ImageFont.truetype("/tmp/lilita.ttf", 74)
# As many times the price, as in breakroom/slots.gd.
PAYS = [(4, 100), (3, 40), (2, 20), (1, 10), (0, 5)]
for price in (10, 15, 20, 30, 40, 50):
    table = Image.new("RGB", (640, 660), (30, 18, 26))
    d = ImageDraw.Draw(table)
    d.rounded_rectangle((8, 8, 632, 652), 24, outline=(240, 186, 60), width=8)
    for i, (kind, times) in enumerate(PAYS):
        y = 28 + i * 102
        s = symbol(kind).resize((92, 92), Image.LANCZOS)
        for j in range(3):
            d.rounded_rectangle((36 + j * 108, y, 134 + j * 108, y + 94), 12, fill=(238, 232, 216))
            table.paste(s, (39 + j * 108, y + 1), s)
        d.text((600, y + 47), str(times * price), font=font, fill=(255, 206, 84), anchor="rm")
    y = 28 + 5 * 102
    for j in range(2):
        d.rounded_rectangle((36 + j * 108, y, 134 + j * 108, y + 94), 12, fill=(238, 232, 216))
        d.text((85 + j * 108, y + 47), "?", font=font, fill=INK, anchor="mm")
    d.text((600, y + 47), str(price), font=font, fill=(255, 206, 84), anchor="rm")
    table.resize((320, 330), Image.LANCZOS).save(f"breakroom/slot_pays_{price}.png")
