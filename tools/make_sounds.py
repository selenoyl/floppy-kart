"""Makes every sound in sounds/ from scratch. Run: python3 tools/make_sounds.py"""
import struct
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).parent.parent / "sounds"
rng = np.random.default_rng(3)


def times(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def save(name, wave, loud=0.8, loop=False):
    wave = wave / np.max(np.abs(wave)) * loud
    if not loop:
        fade = min(200, len(wave))
        wave[-fade:] *= np.linspace(1, 0, fade)
    data = (wave * 32767).astype("<i2").tobytes()
    chunks = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16)
    if loop:  # Tells the game to play it round and round.
        chunks += b"smpl" + struct.pack("<I9I6I", 60, 0, 0, 0, 60, 0, 0, 0, 1, 0, 0, 0, 0, len(wave) - 1, 0, 0)
    chunks += b"data" + struct.pack("<I", len(data)) + data
    (OUT / f"{name}.wav").write_bytes(b"RIFF" + struct.pack("<I", 4 + len(chunks)) + b"WAVE" + chunks)


def band(noise, low, high):
    """Keeps only these frequencies. The result loops without a click."""
    spectrum = np.fft.rfft(noise)
    hertz = np.fft.rfftfreq(len(noise), 1 / RATE)
    spectrum *= np.clip((hertz - low * 0.7) / (low * 0.3 + 1), 0, 1) * np.clip((high * 1.4 - hertz) / (high * 0.4), 0, 1)
    return np.fft.irfft(spectrum, len(noise))


def noise(seconds, low, high):
    wave = band(rng.standard_normal(int(RATE * seconds)), low, high)
    return wave / np.max(np.abs(wave))


def tone(seconds, start, end=None, shape=np.sin):
    t = times(seconds)
    hertz = start * ((end or start) / start) ** (t / seconds)
    return shape(2 * np.pi * np.cumsum(hertz) / RATE)


def fade_out(wave, speed):
    return wave * np.exp(-speed * times(len(wave) / RATE)[: len(wave)])


def soft_square(x):
    return np.tanh(3 * np.sin(x))


def notes(pitches, length, gap, shape=soft_square):
    total = np.zeros(int(RATE * (gap * (len(pitches) - 1) + length)))
    for i, pitch in enumerate(pitches):
        note = fade_out(tone(length, pitch, shape=shape) + 0.4 * tone(length, pitch * 2), 7)
        start = int(RATE * gap * i)
        end = min(start + len(note), len(total))
        total[start:end] += note[: end - start]
    return total


def engine():
    # One second of a small two-stroke: 40 slightly uneven pops.
    pops = 40
    wave = np.zeros(RATE)
    for i in range(pops):
        pop = fade_out(tone(0.05, 170, 70) + 0.5 * noise(0.05, 200, 1800), 75) * rng.uniform(0.75, 1.0)
        spots = (int(i * RATE / pops) + np.arange(len(pop))) % RATE
        wave[spots] += pop
    return np.tanh(wave * 1.4)


def electric():
    """A motor that hums and whines. Whole numbers of turns, so that it loops."""
    wave = 0.5 * tone(1, 240) + 0.28 * tone(1, 480)
    # Two that are nearly the same drift in and out of step, which sounds alive.
    wave += 0.4 * tone(1, 960) + 0.3 * tone(1, 963) + 0.1 * tone(1, 1924)
    return wave * (1 + 0.06 * tone(1, 7)) + 0.22 * noise(1, 300, 1500)


def skid():
    t = times(1.0)
    squeal = sum(np.sin(2 * np.pi * f * t + 6 * np.sin(2 * np.pi * w * t)) for f, w in ((620, 7), (933, 11), (1240, 5)))
    return 0.35 * squeal / 3 + 0.8 * noise(1.0, 500, 2600)


def scrape():
    t = times(1.0)
    ring = sum(np.sin(2 * np.pi * f * t) for f in (1710, 2390, 3370)) / 3
    grit = noise(1.0, 1500, 7000) * (0.6 + 0.4 * noise(1.0, 10, 60))
    return grit + 0.3 * ring * noise(1.0, 15, 90)


def crash():
    clang = sum(fade_out(tone(0.8, f), d) for f, d in ((310, 9), (523, 11), (817, 13), (1290, 17)))
    return fade_out(noise(0.8, 100, 5000), 14) * 1.6 + 0.35 * clang + fade_out(tone(0.8, 120, 45), 10) * 1.4


def squeak(up):
    first = tone(0.13, 700 * up, 1500 * up) * np.hanning(int(RATE * 0.13))
    second = tone(0.17, 1450 * up, 620 * up) * np.hanning(int(RATE * 0.17))
    return np.concatenate([first, second])


def whoosh(seconds, low, high):
    return noise(seconds, low, high) * np.hanning(int(RATE * seconds)) ** 1.5


def boost():
    length = int(RATE * 0.9)
    t = times(0.9)
    jet = noise(0.9, 300, 4000) * np.minimum(t * 25, 1) * np.exp(-3 * t)
    return jet + 0.4 * tone(0.9, 180, 520, soft_square)[:length] * np.exp(-6 * t)


def box():
    return fade_out(noise(0.22, 80, 900), 26) + 0.8 * fade_out(tone(0.22, 190, 90), 24)


def thud():
    return fade_out(tone(0.25, 130, 50), 18) + 0.5 * fade_out(noise(0.25, 60, 700), 30)


OUT.mkdir(exist_ok=True)
save("engine", engine(), 0.7, loop=True)
save("skid", skid(), 0.6, loop=True)
save("scrape", scrape(), 0.7, loop=True)
save("crash", crash(), 0.95)
save("boost", boost(), 0.8)
save("squeak1", squeak(1.0), 0.6)
save("squeak2", squeak(0.8), 0.6)
save("squeak3", squeak(1.25), 0.6)
save("thud", thud(), 0.9)
save("box", box(), 0.8)
save("grab", fade_out(tone(0.08, 420, 260), 30), 0.6)
save("throw", whoosh(0.28, 400, 2600), 0.7)
save("beep", fade_out(tone(0.28, 440, shape=soft_square), 6), 0.6)
save("go", fade_out(tone(0.7, 880, shape=soft_square), 4), 0.65)
save("lap", notes([659, 988], 0.35, 0.1), 0.6)
save("finish", notes([523, 659, 784, 1047, 784, 1047], 0.5, 0.13), 0.7)
save("click", fade_out(tone(0.07, 620, 880), 45), 0.5)
save("tick", fade_out(tone(0.03, 900), 110), 0.3)
save("item", notes([784, 988, 1175], 0.22, 0.06), 0.55)
save("bang", fade_out(noise(1.1, 30, 2500), 5) * 1.5 + fade_out(tone(1.1, 90, 28), 4), 0.98)
save("shield", tone(0.5, 330, 990) * np.hanning(int(RATE * 0.5)) + 0.4 * tone(0.5, 495, 1485) * np.hanning(int(RATE * 0.5)), 0.6)


def honk():
    t = times(0.3)
    pitch = 330 + 90 * np.sin(np.pi * t / 0.3)
    buzz = np.tanh(4 * np.sin(2 * np.pi * np.cumsum(pitch) / RATE)) + 0.5 * np.sin(6 * np.pi * np.cumsum(pitch) / RATE)
    return buzz * np.minimum(t * 60, 1) * np.minimum((0.3 - t) * 25, 1)


def blower():
    t = times(1.0)
    return noise(1.0, 250, 3500) + 0.5 * np.tanh(2 * np.sin(2 * np.pi * 118 * t)) + 0.25 * np.sin(2 * np.pi * 1180 * t)


save("honk", honk(), 0.75)
save("blower", blower(), 0.6, loop=True)
save("plunk", fade_out(tone(0.2, 260, 640), 14) + 0.5 * fade_out(noise(0.2, 200, 1500), 40), 0.75)
save("pop", sum(np.pad(fade_out(noise(0.05, 700, 6000), 90), (int(RATE * d), int(RATE * (0.2 - d)))) for d in (0, 0.04, 0.07, 0.12, 0.16)), 0.8)


def voice(seconds, pitch, vowels, rough=0.0):
    """A buzz shaped by two mouth resonances, like a cartoon voice."""
    t = times(seconds)
    hertz = np.interp(t / seconds, np.linspace(0, 1, len(pitch)), pitch)
    phase = np.cumsum(hertz) / RATE
    buzz = 2 * (phase % 1) - 1 + rough * rng.standard_normal(len(t))
    low, high = vowels
    wave = band(buzz, low * 0.8, low * 1.2) + 0.7 * band(buzz, high * 0.88, high * 1.12) + 0.12 * buzz
    return wave * np.minimum(t * 40, 1) * np.minimum((seconds - t) * 12, 1)


def grumble():
    t = times(0.9)
    wave = voice(0.9, [170, 230, 150, 210, 140, 190, 110], (520, 1050), 0.25)
    return wave * (0.35 + 0.65 * np.abs(np.sin(2 * np.pi * 4.4 * t)))


save("yelp1", voice(0.42, [380, 760, 700, 420], (850, 1300)), 0.7)
save("yelp2", voice(0.55, [520, 640, 540, 660, 520, 300], (700, 1150)), 0.7)
save("yelp3", voice(0.3, [450, 900, 820], (900, 1700)), 0.7)
save("grumble", grumble(), 0.7)
save("bonk", fade_out(tone(0.28, 330, 120), 13) + 0.6 * fade_out(noise(0.28, 300, 2200), 45) + 0.4 * fade_out(tone(0.28, 660, 250), 20), 0.85)
save("clang", sum(fade_out(tone(1.0, f), 4 + i) / (i + 1) for i, f in enumerate((410, 655, 1130, 1790, 2470))), 0.85)
save("whoosh", fade_out(noise(0.24, 500, 2600), 9) * np.sin(np.linspace(0, np.pi, int(RATE * 0.24))), 0.45)
save("jab", fade_out(noise(0.14, 300, 3200), 40) + fade_out(tone(0.14, 260, 110), 28), 0.7)
save("haymaker", fade_out(noise(0.4, 150, 2600), 22) + 1.2 * fade_out(tone(0.4, 170, 45), 11) + 0.4 * fade_out(tone(0.4, 900, 200), 30), 0.95)
t = times(0.9)
save("burst", np.pad(fade_out(noise(0.5, 60, 3000), 11) * 1.3 + fade_out(tone(0.5, 130, 35), 7), (0, int(RATE * 0.4)))
     + 0.45 * np.exp(-4 * t) * np.sin(2 * np.pi * (300 * t + 9 * np.sin(2 * np.pi * 13 * t) / 1.3)), 0.98)
t = times(0.9)
save("boing", fade_out(np.sin(2 * np.pi * np.cumsum(150 + 330 * np.exp(-5 * t) * (1 + 0.5 * np.sin(2 * np.pi * 13 * t))) / RATE), 4) + 0.4 * fade_out(noise(0.9, 80, 500), 25), 0.85)
t = times(1.3)
save("whistle", np.sin(2 * np.pi * np.cumsum(1900 * np.exp(-1.0 * t) * (1 + 0.012 * np.sin(2 * np.pi * 7 * t))) / RATE) * np.minimum(1, 12 * t) * np.minimum(1, 5 * (1.3 - t)), 0.35)
t = times(0.8)
save("wheel", fade_out(np.sin(2 * np.pi * np.cumsum(520 - 260 * t + 160 * np.sin(2 * np.pi * 9 * t)) / RATE), 5) + 0.7 * fade_out(noise(0.8, 900, 5000), 30) + 0.4 * fade_out(tone(0.8, 1400, 900), 14), 0.8)
save("slip", whoosh(0.6, 700, 1800) * 0.4 + 0.8 * fade_out(tone(0.6, 1300, 320), 2.5) * np.hanning(int(RATE * 0.6)), 0.55)
save("airbag", fade_out(noise(0.7, 60, 1400), 9) * 1.6 + 0.6 * fade_out(tone(0.7, 120, 50), 8) + 0.15 * fade_out(noise(0.7, 2500, 7000), 3), 0.95)
save("strike", sum(np.pad(fade_out(tone(0.3, f, f * 0.8), 28) + 0.5 * fade_out(noise(0.3, 600, 4500), 45), (int(RATE * d), int(RATE * (0.4 - d)))) for d, f in ((0, 820), (0.05, 1010), (0.09, 700), (0.16, 930), (0.25, 760), (0.36, 880))), 0.85)
save("splat", fade_out(noise(0.45, 150, 2200), 16) + 0.5 * fade_out(tone(0.45, 210, 70), 12) + 0.35 * np.pad(fade_out(noise(0.25, 300, 1500), 14), (int(RATE * 0.2), 0)), 0.85)
save("fixed", sum(np.pad(fade_out(tone(0.12, 1900, 1500), 40), (int(RATE * d), int(RATE * (0.5 - d)))) for d in (0, 0.09, 0.18)) + np.pad(fade_out(tone(0.32, 700, 1250, soft_square), 8), (int(RATE * 0.3), 0)) * 0.6, 0.55)
save("fore", np.pad(whoosh(0.2, 500, 3200) * 0.6, (0, int(RATE * 0.4))) + np.pad(fade_out(noise(0.4, 700, 6000), 34) + 0.8 * fade_out(tone(0.4, 1150, 900), 18), (int(RATE * 0.2), 0)), 0.9)
t = times(0.35)
save("squawk", np.sin(2 * np.pi * np.cumsum(900 + 700 * np.sin(np.pi * t / 0.35) + 120 * np.sin(2 * np.pi * 38 * t)) / RATE) * np.hanning(len(t)) + 0.15 * noise(0.35, 1500, 5000) * np.hanning(len(t)), 0.7)
save("blast", fade_out(noise(0.8, 40, 3500), 10) * 1.6 + fade_out(tone(0.8, 140, 35), 7) + 0.25 * sum(np.pad(fade_out(tone(0.1, f), 45), (int(RATE * d), int(RATE * 0.7) - int(RATE * d))) for d, f in ((0.15, 2100), (0.22, 2700), (0.33, 2300), (0.45, 2900))), 0.95)
save("thwop", fade_out(tone(0.14, 520, 180), 24) + 0.6 * fade_out(noise(0.14, 300, 2400), 45), 0.6)
save("coin", np.concatenate([fade_out(tone(0.055, 1318), 8), fade_out(tone(0.4, 1976), 11) + 0.35 * fade_out(tone(0.4, 3952), 16)]), 0.55)
save("buy", sum(np.pad(fade_out(tone(0.45, f) + 0.4 * tone(0.45, f * 2), 10), (int(RATE * d), int(RATE * 0.3) - int(RATE * d))) for d, f in ((0.0, 1047), (0.08, 1319), (0.16, 1568), (0.24, 2093))) + np.pad(fade_out(noise(0.12, 2500, 8000), 40) * 0.5, (0, int(RATE * 0.75) - int(RATE * 0.12))), 0.6)
save("nope", notes([220, 175], 0.16, 0.11), 0.4)
save("pool", fade_out(tone(0.09, 2300), 60) + 0.6 * fade_out(tone(0.09, 3700), 80) + 0.4 * fade_out(noise(0.09, 1500, 7000), 90), 0.6)
save("donk", fade_out(tone(0.16, 620, 300), 26) + 0.5 * fade_out(tone(0.16, 1500, 1100), 50) + 0.3 * fade_out(noise(0.16, 500, 3000), 60), 0.6)
save("ignite", fade_out(noise(0.9, 80, 2200), 4) * np.minimum(1, 14 * times(0.9)) * 1.4 + 0.5 * fade_out(tone(0.9, 60, 210), 3), 0.9)
save("jet", noise(1.0, 60, 1500), 0.6, loop=True)
t = times(9.0)
save("siren", np.tanh(3 * np.sin(2 * np.pi * np.cumsum(520 + 260 * np.sign(np.sin(2 * np.pi * 1.25 * t))) / RATE)) * np.minimum(1, 3 * (9.0 - t)), 0.4)
t = times(0.3)
save("cluck", np.sin(2 * np.pi * np.cumsum(620 + 420 * np.sin(np.pi * t / 0.3) ** 3 + 60 * np.sin(2 * np.pi * 30 * t)) / RATE) * np.hanning(len(t)) + 0.1 * noise(0.3, 1200, 4000) * np.hanning(len(t)), 0.5)
save("splash", fade_out(noise(1.1, 250, 5000), 5) * np.minimum(1, 30 * times(1.1)) + 0.9 * fade_out(tone(1.1, 180, 60), 9) + 0.3 * sum(np.pad(fade_out(tone(0.12, f, f * 1.7), 26), (int(RATE * d), int(RATE * 1.1) - int(RATE * 0.12) - int(RATE * d))) for d, f in ((0.3, 420), (0.42, 560), (0.55, 380), (0.7, 640), (0.82, 500))), 0.85)
t = times(1.9)
save("whistle_stop", sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.006 * np.sin(2 * np.pi * 6 * t) - 0.05 * np.clip(t - 1.5, 0, 1))) / RATE) for f in (440, 523, 659, 784)) * np.clip(t * 16, 0, 1) * np.clip((1.9 - t) * 4, 0, 1) * (1 - 0.85 * np.exp(-((t - 0.52) / 0.05) ** 2)) + 0.5 * noise(1.9, 900, 5000) * np.clip(t * 16, 0, 1) * np.clip((1.9 - t) * 4, 0, 1), 0.6)
save("chug", sum(np.pad(fade_out(noise(0.2, 200, 2600), 16) * loud, (int(RATE * i * 0.25), int(RATE * 0.8) - int(RATE * i * 0.25))) for i, loud in enumerate((1.0, 0.55, 0.75, 0.55))), 0.6, loop=True)
t = times(3.2)
save("kaboom", fade_out(noise(3.2, 25, 900), 1.7) * 1.8 + fade_out(tone(3.2, 90, 24), 2.2) * 1.2 + 0.7 * sum(np.pad(fade_out(noise(0.6, 60, 4000), 9), (int(RATE * d), int(RATE * 2.6) - int(RATE * d))) for d in (0, 0.12, 0.27, 0.38, 0.6)), 0.98)
save("fuse", noise(2.4, 2500, 9000) * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 17 * times(2.4)))), 0.45)
t = times(4.5)
save("bell", sum(np.pad(fade_out(tone(0.45, 1250) + 0.6 * tone(0.45, 2630) + 0.3 * tone(0.45, 3900), 9), (int(RATE * i * 0.45), int(RATE * 4.05) - int(RATE * i * 0.45))) for i in range(10)), 0.45)
save("spur", fade_out(tone(0.3, 170, 520, soft_square), 9) * 0.6 + fade_out(tone(0.3, 1318, 1976), 13) * 0.5 + fade_out(noise(0.3, 500, 4000), 16) * 0.6, 0.6)
save("rifle", fade_out(noise(0.16, 300, 6000), 38) + 0.8 * fade_out(tone(0.16, 260, 70), 30), 0.75)
save("rocket", np.pad(fade_out(noise(0.25, 60, 3000), 16) * 1.2, (0, int(RATE * 0.95))) + fade_out(noise(1.2, 400, 4500), 3.2) * np.minimum(1, 10 * times(1.2)) * 0.7, 0.8)
save("crack", fade_out(noise(1.3, 200, 9000), 26) * 1.5 + 0.35 * np.pad(fade_out(noise(1.1, 150, 1600), 5), (int(RATE * 1.3) - int(RATE * 1.1), 0)) + fade_out(tone(1.3, 190, 45), 16), 0.9)
save("cannon", fade_out(noise(1.4, 25, 1800), 6) * 1.6 + fade_out(tone(1.4, 105, 30), 5) * 1.3 + 0.3 * fade_out(tone(1.4, 820, 780), 9), 0.98)
save("boom", fade_out(noise(1.7, 25, 1500), 4) * 1.8 + fade_out(tone(1.7, 85, 25), 4) * 1.2 + 0.5 * fade_out(noise(1.7, 1200, 6000), 14), 0.98)
save("incoming", tone(1.5, 1900, 520) * np.clip(times(1.5) * 2, 0, 1) * (0.8 + 0.2 * np.sin(2 * np.pi * 9 * times(1.5))), 0.4)
save("treads", sum(np.pad(fade_out(noise(0.1, 300, 2600) + 0.5 * tone(0.1, 480), 40), (int(RATE * i * 0.1), int(RATE * 0.7) - int(RATE * i * 0.1))) for i in range(8)) + 0.5 * noise(0.8, 40, 300), 0.6, loop=True)
t = times(1.75)
whine = np.sin(2 * np.pi * np.cumsum(150 + 95 * np.clip(t * 5, 0, 1) - 22 * np.clip((t - 1.2) * 3, 0, 1)) / RATE)
running = np.clip(t * 12, 0, 1) * np.clip((1.62 - t) * 18, 0, 1)
save("gear", (0.5 * np.tanh(2.2 * whine) * (0.8 + 0.2 * np.sin(2 * np.pi * 23 * t)) + 0.3 * noise(1.75, 500, 2600)) * running + sum(np.pad(fade_out(noise(0.14, 90, 2400), 40) * 1.5 + fade_out(tone(0.14, 210, 90), 30) * 1.2, (int(RATE * d), len(t) - int(RATE * 0.14) - int(RATE * d))) for d in (1.3, 1.6)), 0.6)
save("electric", electric(), 0.5, loop=True)
save("ding", fade_out(tone(0.5, 2093), 9) + 0.45 * fade_out(tone(0.5, 4186), 15) + 0.25 * fade_out(tone(0.5, 5651), 24) + 0.2 * np.pad(fade_out(noise(0.03, 3000, 9000), 90), (0, int(RATE * 0.5) - int(RATE * 0.03))), 0.5)
