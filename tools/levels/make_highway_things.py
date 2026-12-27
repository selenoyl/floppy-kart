"""Makes the sounds of the highway and the words on its trailers.
Run: python3 tools/levels/make_highway_things.py path/to/lilita.ttf"""
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RATE = 32000
HOME = Path(__file__).parent.parent.parent / "highway"
rng = np.random.default_rng(4)


def save(name, wave, loud=0.8):
    wave = wave / np.max(np.abs(wave)) * loud
    fade = min(900, len(wave))
    wave[-fade:] *= np.linspace(1, 0, fade)
    data = (wave * 32767).astype("<i2").tobytes()
    chunks = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16)
    chunks += b"data" + struct.pack("<I", len(data)) + data
    (HOME / "sounds" / f"{name}.wav").write_bytes(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


def times(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def noise(seconds, low, high):
    count = int(RATE * seconds)
    spectrum = np.fft.rfft(rng.standard_normal(count))
    hertz = np.fft.rfftfreq(count, 1 / RATE)
    spectrum *= np.clip((hertz - low * 0.7) / (low * 0.3 + 1), 0, 1) * np.clip((high * 1.4 - hertz) / (high * 0.4), 0, 1)
    wave = np.fft.irfft(spectrum, count)
    return wave / np.max(np.abs(wave))


def buzz(pitch, most=12):
    angle = 2 * np.pi * np.cumsum(pitch) / RATE
    return sum(np.sin(angle * k) / k ** 1.2 for k in range(1, most))


# The pitch drops as whatever makes the sound goes past.
def going_past(t, at, much):
    return 1 + much * (0.5 - 1 / (1 + np.exp(-(t - at) * 9)))


t = times(1.15)
bend = going_past(t, 0.75, 0.22)
swell = np.clip(t / 0.02, 0, 1) * np.where(t < 0.75, 1, np.exp(-(t - 0.75) * 7))
save("horn_car", swell * (buzz(415 * bend) + buzz(520 * bend)), 0.7)

t = times(1.7)
bend = going_past(t, 1.05, 0.2)
swell = np.clip(t / 0.06, 0, 1) * np.where(t < 1.05, 1, np.exp(-(t - 1.05) * 5))
save("horn_truck", swell * (buzz(147 * bend, 16) + buzz(185 * bend, 16) + buzz(220 * bend, 16)) + 0.05 * swell * noise(1.7, 300, 2000), 0.85)

for name, seconds, low, high, engine in (("pass_car", 0.75, 350, 2600, 95), ("pass_truck", 1.3, 90, 1300, 52)):
    t = times(seconds)
    peak = seconds * 0.3
    swell = np.exp(-(((t - peak) / (seconds * 0.17)) ** 2)) + 0.25 * np.exp(-(((t - peak * 1.7) / (seconds * 0.3)) ** 2))
    save(name, swell * (noise(seconds, low, high) + 0.35 * buzz(engine * going_past(t, peak, 0.4), 8)), 0.8)

# White on black, one line for each trailer and the last for the doors.
WIDE, HIGH = 1024, 256
LINES = ["OIL COLA", "CRASH TEST CO.", "BRICKWELL", "BOOMTOWN FREIGHT", "LIVE CHICKENS", "DENTISSIMO", "CRUMPLE MINE", "HOW'S MY\nDRIVING?"]
sheet = Image.new("L", (WIDE, HIGH * len(LINES)))
draw = ImageDraw.Draw(sheet)
for i, line in enumerate(LINES):
    size = 230
    while True:
        font = ImageFont.truetype(sys.argv[1], size)
        box = draw.multiline_textbbox((0, 0), line, font=font, align="center", spacing=4)
        # The doors are square, so their words get stretched back.
        if box[2] - box[0] < WIDE * 0.9 and box[3] - box[1] < HIGH * 0.72:
            break
        size -= 4
    place = Image.new("L", (WIDE, HIGH))
    pen = ImageDraw.Draw(place)
    if i == len(LINES) - 1:
        square = Image.new("L", (HIGH, HIGH))
        font = ImageFont.truetype(sys.argv[1], 50)
        ImageDraw.Draw(square).multiline_text((HIGH / 2, HIGH / 2), line, 255, font=font, anchor="mm", align="center", spacing=4)
        place = square.resize((WIDE, HIGH), Image.LANCZOS)
    else:
        pen.text((WIDE / 2 - (box[0] + box[2]) / 2, HIGH / 2 - (box[1] + box[3]) / 2), line, 255, font=font)
        for y in (10, HIGH - 22):
            pen.rectangle((30, y, WIDE - 30, y + 11), 255)
    sheet.paste(place, (0, i * HIGH))
sheet.resize((WIDE // 2, sheet.height // 2), Image.LANCZOS).save(HOME / "trailers.png")
