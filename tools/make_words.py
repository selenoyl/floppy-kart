"""Words painted on round things, which always follow the surface, white on black. Run: python3 tools/make_words.py path/to/lilita_one.ttf"""
import sys
from PIL import Image, ImageDraw, ImageFont

WORDS = {
    "army/words/boom": "BOOM", "army/words/taxi": "TAXI", "army/words/crumple_air": "CRUMPLE AIR", "army/words/we_land": "WE ALMOST ALWAYS LAND",
    "golf/oil_cola": "OIL COLA", "west/oil_only": "OIL ONLY", "karts/bodies/thirteen": "13",
}
HIGH = 128

for name, words in WORDS.items():
    font = ImageFont.truetype(sys.argv[1], 130)
    left, top, right, bottom = font.getbbox(words)
    wide = (right - left + 16 + 3) // 4 * 4
    image = Image.new("L", (wide, HIGH))
    ImageDraw.Draw(image).text((8 - left, (HIGH - (bottom - top)) / 2 - top), words, 255, font)
    image.save(f"{name}.png")
    print(name, image.size)
