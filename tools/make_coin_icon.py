"""Draws coins/coin.png, the coin in the counter and the shop, and coins/stamp.png,
what is stamped on the coins in the world. Needs Pillow."""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE = 128
BIG = SIZE * 8
C = BIG / 2
GOLD, LIGHT, DARK, EDGE = (250, 199, 26), (255, 224, 106), (58, 38, 6), (176, 112, 10)
FOLDER = Path(__file__).parent.parent / "coins"


def gear(draw, middle, radius, color):
    points = []
    for i in range(48):
        far = radius * (1.0 if i % 4 < 2 else 0.88)
        points.append((middle[0] + far * cos(i / 48 * 2 * pi), middle[1] + far * sin(i / 48 * 2 * pi)))
    draw.polygon(points, fill=color)


def disc(draw, middle, radius, color):
    draw.ellipse((middle[0] - radius, middle[1] - radius, middle[0] + radius, middle[1] + radius), fill=color)


def turned(mask, degrees):
    return mask.rotate(degrees, center=(C, C), resample=Image.BICUBIC)


def wrench():
    mask = Image.new("L", (BIG, BIG))
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((C - 32, C - 190, C + 32, C + 210), 30, fill=255)
    disc(draw, (C, C - 215), 98, 255)
    draw.polygon([(C - 42, C - 340), (C + 42, C - 340), (C + 42, C - 215), (C, C - 185), (C - 42, C - 215)], fill=0)
    disc(draw, (C, C + 225), 70, 255)
    disc(draw, (C, C + 225), 32, 0)
    return turned(mask, 45)


def bolt():
    mask = Image.new("L", (BIG, BIG))
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((C - 42, C - 180, C + 42, C + 275), 20, fill=255)
    draw.polygon([(C + 115 * cos(i * pi / 3), C - 225 + 115 * sin(i * pi / 3)) for i in range(6)], fill=255)
    for y in range(60, 250, 48):
        draw.line((C - 42, C + y + 12, C + 42, C + y - 12), fill=0, width=15)
    return turned(mask, -45)


def stamp():
    """A wrench across a bolt, with a gap where they cross."""
    front = wrench()
    gap = ImageChops.invert(front.filter(ImageFilter.MaxFilter(31)))
    return ImageChops.lighter(ImageChops.multiply(bolt(), gap), front)


art = stamp()
image = Image.new("RGBA", (BIG, BIG))
draw = ImageDraw.Draw(image)
gear(draw, (C, C + 28), C * 0.94, EDGE)
gear(draw, (C, C - 16), C * 0.94, GOLD)
disc(draw, (C, C - 16), C * 0.74, EDGE)
disc(draw, (C, C - 16), C * 0.67, LIGHT)
image.paste(DARK + (255,), (0, -16), art)
image.resize((SIZE, SIZE), Image.LANCZOS).save(FOLDER / "coin.png")
art.resize((SIZE * 2, SIZE * 2), Image.LANCZOS).save(FOLDER / "stamp.png")
