"""The names of the kart makers, to stick on their karts. Run: python3 tools/make_brand_names.py"""
from PIL import Image, ImageDraw, ImageFont

FONTS = ("menu/fonts/lilita_one.woff2", "menu/fonts/lilita_one.woff2")
HIGH = 96


def name(file, words, color, lean=0.0, gap=0):
    font = ImageFont.truetype("menu/fonts/lilita_one.woff2", 96)
    wide = sum(round(font.getlength(c)) + gap for c in words) + 40
    big = Image.new("RGBA", (wide, 128), color + (0,))
    draw = ImageDraw.Draw(big)
    x = 20
    for c in words:
        draw.text((x, 64), c, color + (255,), font, "lm")
        x += round(font.getlength(c)) + gap
    if lean:
        big = big.transform(big.size, Image.Transform.AFFINE, (1, lean, -lean * 64, 0, 1, 0), Image.Resampling.BICUBIC)
    big = big.crop(big.getbbox())
    pad = Image.new("RGBA", ((big.width * HIGH // big.height + 12 + 3) // 4 * 4, HIGH + 12), color + (0,))
    pad.paste(big.resize((big.width * HIGH // big.height, HIGH), Image.Resampling.LANCZOS), (6, 6))
    pad.save(f"karts/bodies/{file}.png")
    print(file, pad.size)


name("dentissimo", "DENTISSIMO", (255, 255, 255), 0.22)
name("brickwell", "BRICKWELL", (240, 240, 235), 0, 8)
name("ohmy", "AMPERATOR", (40, 48, 60), 0, 12)
