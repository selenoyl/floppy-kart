"""Draws coins/coin.png, the coin in the counter and the shop. Needs Pillow."""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 128
BIG = SIZE * 4
GOLD, LIGHT, DARK, EDGE = (250, 199, 26), (255, 224, 106), (58, 38, 6), (176, 112, 10)


def gear(draw, middle, radius, color):
    points = []
    for i in range(48):
        far = radius * (1.0 if i % 4 < 2 else 0.88)
        points.append((middle[0] + far * cos(i / 48 * 2 * pi), middle[1] + far * sin(i / 48 * 2 * pi)))
    draw.polygon(points, fill=color)


def disc(draw, middle, rx, ry, color):
    draw.ellipse((middle[0] - rx, middle[1] - ry, middle[0] + rx, middle[1] + ry), fill=color)


image = Image.new("RGBA", (BIG, BIG))
draw = ImageDraw.Draw(image)
c = BIG / 2
gear(draw, (c, c + 14), c * 0.94, EDGE)
gear(draw, (c, c - 8), c * 0.94, GOLD)
disc(draw, (c, c - 8), c * 0.72, c * 0.72, EDGE)
disc(draw, (c, c - 8), c * 0.65, c * 0.65, LIGHT)
for side in (-1, 1):
    disc(draw, (c + side * c * 0.25, c - c * 0.16), c * 0.125, c * 0.19, DARK)
draw.arc((c - c * 0.36, c - c * 0.28, c + c * 0.36, c + c * 0.36), 28, 152, fill=DARK, width=int(c * 0.09))
image.resize((SIZE, SIZE), Image.LANCZOS).save(Path(__file__).parent.parent / "coins" / "coin.png")
