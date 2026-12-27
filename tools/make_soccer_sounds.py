"""Makes the sounds of the soccer arena in sounds/. Run: python3 tools/make_soccer_sounds.py"""
import struct
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).parent.parent / "sounds"
rng = np.random.default_rng(11)


def save(name, wave, loud):
    wave = wave / np.max(np.abs(wave)) * loud
    wave[-400:] *= np.linspace(1, 0, 400)
    data = (wave * 32767).astype("<i2").tobytes()
    chunks = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16) + b"data" + struct.pack("<I", len(data)) + data
    (OUT / f"{name}.wav").write_bytes(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


def band(wave, low, high):
    spectrum = np.fft.rfft(wave)
    hertz = np.fft.rfftfreq(len(wave), 1 / RATE)
    spectrum *= np.exp(-0.5 * ((hertz - (low + high) / 2) / ((high - low) / 2)) ** 2)
    return np.fft.irfft(spectrum, len(wave))


def times(seconds):
    return np.arange(int(RATE * seconds)) / RATE


# A crowd: many voices going "yeah" at slightly different moments, over a roar.
seconds = 5.0
t = times(seconds)
swell = np.clip(t * 5, 0, 1) * np.exp(-np.clip(t - 1.6, 0, None) * 0.75)
roar = band(rng.standard_normal(len(t)), 350, 1100) * 1.0 + band(rng.standard_normal(len(t)), 1200, 2600) * 0.5
roar /= np.max(np.abs(roar))
voices = np.zeros(len(t))
for i in range(70):
    pitch = rng.uniform(130, 420)
    length = rng.uniform(0.7, 2.0)
    s = times(length)
    bend = pitch * (1 + 0.25 * np.sin(np.pi * np.clip(s / length, 0, 1))) * (1 + 0.012 * np.sin(2 * np.pi * rng.uniform(4, 7) * s))
    phase = np.cumsum(bend) / RATE
    buzz = 2 * (phase % 1) - 1
    voice = band(buzz, 500, 900) + 0.6 * band(buzz, 1300, 2100)
    voice *= np.sin(np.pi * s / length) ** 0.6
    at = int(RATE * rng.uniform(0, 2.4) ** 1.2)
    end = min(at + len(voice), len(t))
    voices[at:end] += voice[: end - at] / np.max(np.abs(voice))
voices /= np.max(np.abs(voices))
save("cheer", (roar * 0.55 + voices) * swell, 0.8)

# Two horns, not quite in tune.
t = times(1.9)
horn = sum(np.tanh(2.5 * np.sin(2 * np.pi * f * t)) * loud for f, loud in ((185, 1), (233, 0.8), (277, 0.6), (92.5, 0.6)))
save("goal_horn", band(horn, 60, 1500) * np.clip(t * 25, 0, 1) * np.clip((1.9 - t) * 5, 0, 1), 0.6)

# A referee's whistle, with the pea rattling: short, short, long.
def blow(length):
    s = times(length)
    rattle = 0.65 + 0.35 * np.sign(np.sin(2 * np.pi * 34 * s))
    return (np.sin(2 * np.pi * 2750 * s) + 0.7 * np.sin(2 * np.pi * 2930 * s) + 0.12 * band(rng.standard_normal(len(s)), 2000, 6000)) * rattle * np.clip(s * 60, 0, 1) * np.clip((length - s) * 40, 0, 1)
gap = np.zeros(int(RATE * 0.09))
save("referee", np.concatenate([blow(0.2), gap, blow(0.2), gap, blow(0.75)]), 0.4)

# A big leather ball.
t = times(0.45)
thump = np.sin(2 * np.pi * np.cumsum(70 + 90 * np.exp(-t * 26)) / RATE) * np.exp(-t * 11)
skin = band(rng.standard_normal(len(t)), 300, 1300) * np.exp(-t * 48)
save("ball", thump + 0.8 * skin / np.max(np.abs(skin)) * np.exp(-t * 5) + 0.25 * np.sin(2 * np.pi * 310 * t) * np.exp(-t * 24), 0.85)
