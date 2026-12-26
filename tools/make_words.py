"""Words painted on round things, white on black. Run: python3 tools/make_words.py path/to/lilita_one.ttf"""
import sys
from PIL import Image, ImageDraw, ImageFont

WORDS = {"boom": "BOOM", "taxi": "TAXI", "crumple_air": "CRUMPLE AIR", "we_land": "WE ALMOST ALWAYS LAND"}
HIGH = 128

for name, words in WORDS.items():
    font = ImageFont.truetype(sys.argv[1], 130)
    left, top, right, bottom = font.getbbox(words)
    wide = (right - left + 16 + 3) // 4 * 4
    image = Image.new("L", (wide, HIGH))
    ImageDraw.Draw(image).text((8 - left, (HIGH - (bottom - top)) / 2 - top), words, 255, font)
    image.save(f"army/words/{name}.png")
    print(name, image.size)
