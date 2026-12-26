"""Draws breakroom/numbers.png, the numbers 1 to 15 in a row. Needs Pillow."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

CELL = 64
font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 44)
image = Image.new("L", (CELL * 15, CELL), 255)
draw = ImageDraw.Draw(image)
for i in range(15):
    draw.text((CELL * i + CELL / 2, CELL / 2), str(i + 1), font=font, fill=0, anchor="mm", stroke_width=1)
image.save(Path(__file__).parent.parent / "breakroom" / "numbers.png")
