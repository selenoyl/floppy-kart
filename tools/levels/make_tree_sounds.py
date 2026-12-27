"""Makes the sounds of the treehouse. Run: python3 tools/levels/make_tree_sounds.py"""
import struct
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).parent.parent.parent / "treehouse" / "sounds"
rng = np.random.default_rng(8)


def times(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def save(name, wave, loud=0.8, loop=False):
    wave = wave / np.max(np.abs(wave)) * loud
    if not loop:
        fade = min(400, len(wave))
        wave[-fade:] *= np.linspace(1, 0, fade)
    data = (wave * 32767).astype("<i2").tobytes()
    chunks = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16)
    if loop:  # Tells the game to play it round and round.
        chunks += b"smpl" + struct.pack("<I9I6I", 60, 0, 0, 0, 60, 0, 0, 0, 1, 0, 0, 0, 0, len(wave) - 1, 0, 0)
    chunks += b"data" + struct.pack("<I", len(data)) + data
    (OUT / f"{name}.wav").write_bytes(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


def noise(seconds, low, high):
    """Only these frequencies. Loops without a click."""
    count = int(RATE * seconds)
    spectrum = np.fft.rfft(rng.standard_normal(count))
    hertz = np.fft.rfftfreq(count, 1 / RATE)
    spectrum *= np.clip((hertz - low * 0.7) / (low * 0.3 + 1), 0, 1) * np.clip((high * 1.4 - hertz) / (high * 0.4), 0, 1)
    wave = np.fft.irfft(spectrum, count)
    return wave / np.max(np.abs(wave))


def tone(pitch):
    """A pitch in hertz for every sample, as an angle."""
    return 2 * np.pi * np.cumsum(pitch) / RATE


def saw(angle, most=14):
    return sum(np.sin(angle * k) / k for k in range(1, most))


# A very big owl: hoo, hoo-hoo, hooo.
t = times(2.3)
hoot = np.zeros_like(t)
for start, long, high in ((0.0, 0.42, 1.0), (0.62, 0.17, 1.06), (0.84, 0.22, 1.02), (1.25, 0.85, 0.94)):
    at = np.clip((t - start) / long, 0, 1)
    swell = np.sin(at * np.pi) ** 0.6 * ((t > start) & (t < start + long))
    angle = tone(172 * high * (1 + 0.05 * np.sin(at * np.pi)))
    hoot += swell * (np.sin(angle) + 0.35 * np.sin(2 * angle) + 0.12 * np.sin(3 * angle))
save("hoot", hoot + 0.05 * noise(2.3, 200, 700) * np.abs(hoot), 0.85)

# A giant chainsaw, revving. Everything in it fits a whole number of times.
SECONDS = 4.0
t = times(SECONDS)
rev = 58 + 16 * np.sin(2 * np.pi * t / SECONDS * 3) ** 3
rev *= round(rev.mean() * SECONDS) / (rev.mean() * SECONDS)
angle = tone(rev)
chain = saw(angle, 18) * (0.75 + 0.25 * np.sin(angle / 1.0 * 0.5 * 2)) + 0.5 * saw(angle * 2, 8)
chain = np.tanh(chain * 1.6) + 0.35 * noise(SECONDS, 900, 5200) * (0.6 + 0.4 * np.sin(angle))
save("chainsaw", chain, 0.8, True)

# Bees.
SECONDS = 2.0
t = times(SECONDS)
buzz = np.zeros_like(t)
for pitch, wander in ((188, 2), (203, 3), (222, 4), (241, 2.5), (176, 3.5)):
    angle = 2 * np.pi * pitch * t + 2.2 * np.sin(2 * np.pi * wander * t + pitch)
    buzz += saw(angle, 9) * (0.7 + 0.3 * np.sin(2 * np.pi * (wander + 1) * t))
save("buzz", buzz, 0.6, True)

# A bent branch letting go.
t = times(1.5)
twang = np.sin(tone(95 + 70 * np.exp(-t * 7)) + 1.8 * np.sin(2 * np.pi * 23 * t) * np.exp(-t * 2.5)) * np.exp(-t * 3.2)
twang += 0.5 * saw(tone(210 + 30 * np.sin(2 * np.pi * 23 * t) * np.exp(-t * 3)), 6) * np.exp(-t * 5)
whip = noise(1.5, 500, 3500) * np.exp(-((t - 0.09) / 0.07) ** 2)
crack = noise(1.5, 300, 4000) * np.exp(-t * 60) * 1.4
save("twang", twang + whip * 0.8 + crack, 0.9)

# Wind in a lot of leaves, with wood creaking in it now and then.
SECONDS = 8.0
t = times(SECONDS)
gust = 0.6 + 0.25 * np.sin(2 * np.pi * t / SECONDS) + 0.15 * np.sin(2 * np.pi * t * 3 / SECONDS + 1)
wind = noise(SECONDS, 250, 900) * gust + 0.55 * noise(SECONDS, 2200, 6000) * gust ** 2
for start, long, pitch in ((1.4, 0.8, 71), (4.9, 1.1, 58)):
    at = np.clip((t - start) / long, 0, 1)
    creak = (np.mod(tone(pitch * (1 + 0.5 * at)) / 2 / np.pi, 1) < 0.12) * np.sin(at * np.pi)
    wind += 0.22 * creak * np.sin(2 * np.pi * 420 * t)
save("wind", wind, 0.5, True)

# Falling through a treetop.
t = times(1.3)
rustle = noise(1.3, 900, 6500) * np.exp(-t * 3.5) * (0.6 + 0.4 * np.abs(noise(1.3, 8, 30)))
for start in (0.02, 0.09, 0.2, 0.34):
    rustle += 1.1 * noise(1.3, 400, 3000) * np.exp(-np.maximum(t - start, 0) * 70) * (t > start) * (1 - start * 2)
save("rustle", rustle, 0.85)
