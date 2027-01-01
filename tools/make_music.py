"""Makes every tune in music/ from scratch: python3 tools/make_music.py [name...]
Needs numpy and ffmpeg. Everything wraps round, so each tune loops without a gap."""
import subprocess
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).parent.parent / "music"
NOTES = {"C": 0, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "Gb": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}
KINDS = {
    "": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "maj7": (0, 4, 7, 11), "m7": (0, 3, 7, 10), "6": (0, 4, 7, 9),
    "m6": (0, 3, 7, 9), "9": (0, 4, 10, 14), "dim": (0, 3, 6, 9), "m9": (0, 3, 10, 14),
}
MAJOR = (0, 2, 4, 5, 7, 9, 11)
MINOR = (0, 2, 3, 5, 7, 8, 10)
BLUES = (0, 3, 5, 6, 7, 10)
DORIAN = (0, 2, 3, 5, 7, 9, 10)


def hertz(note):
    return 440 * 2 ** ((note - 69) / 12)


def chord(name):
    root = name[:2] if name[1:2] == "b" else name[:1]
    return NOTES[root], KINDS[name[len(root):]]


# ---- instruments: (note, seconds) -> wave

def _t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def _held(t, seconds, attack=0.01, release=0.06):
    return np.clip(t / attack, 0, 1) * np.clip((seconds + release - t) / release, 0, 1)


def _harmonics(f, t, levels, fade=0.0, faster=0.0):
    wave = np.zeros(len(t))
    for i, level in enumerate(levels, 1):
        if f * i < RATE * 0.45:
            wave += level * np.sin(2 * np.pi * f * i * t + i) * np.exp(-t * (fade + faster * i))
    return wave


def bass(note, seconds):
    t = _t(seconds + 0.08)
    return _harmonics(hertz(note), t, (1, 0.55, 0.28, 0.12, 0.06), 1.2, 1.3) * _held(t, seconds, 0.006, 0.08)


def slap(note, seconds):
    t = _t(seconds + 0.05)
    return np.tanh(1.6 * _harmonics(hertz(note), t, (1, 0.8, 0.6, 0.45, 0.35, 0.25, 0.18), 0.8, 1.6)) * _held(t, seconds, 0.003, 0.05)


def epiano(note, seconds):
    t = _t(seconds + 0.35)
    f = hertz(note)
    body = np.sin(2 * np.pi * f * t + 1.3 * np.exp(-t * 5) * np.sin(2 * np.pi * f * t))
    tine = 0.18 * np.exp(-t * 18) * np.sin(2 * np.pi * f * 7 * t) if f * 7 < 14000 else 0
    return (body * np.exp(-t * 1.6) + tine) * _held(t, seconds, 0.004, 0.35) * (1 + 0.12 * np.sin(2 * np.pi * 4.5 * t))


def vibes(note, seconds):
    t = _t(seconds + 1.0)
    f = hertz(note)
    return (np.sin(2 * np.pi * f * t) + 0.3 * np.exp(-t * 9) * np.sin(2 * np.pi * f * 4 * t)) * np.exp(-t * 2.2) * (1 + 0.25 * np.sin(2 * np.pi * 5.2 * t)) * _held(t, seconds + 0.8, 0.003, 0.2)


def marimba(note, seconds):
    t = _t(0.7)
    f = hertz(note)
    return np.sin(2 * np.pi * f * t) * np.exp(-t * 8) + 0.35 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t * 28)


def nylon(note, seconds):
    t = _t(seconds + 0.25)
    return _harmonics(hertz(note), t, [1 / n ** 1.25 for n in range(1, 11)], 1.5, 1.6) * _held(t, seconds, 0.003, 0.25)


def twang(note, seconds):
    t = _t(seconds + 0.2)
    wave = _harmonics(hertz(note), t, [1 / n ** 0.75 for n in range(1, 15)], 1.4, 0.55)
    return np.tanh(1.1 * wave) * _held(t, seconds, 0.002, 0.2) * (1 + 0.35 * np.sin(2 * np.pi * 9 * t))


def crunch(note, seconds):
    t = _t(seconds + 0.05)
    f = hertz(note)
    wave = _harmonics(f, t, [1 / n for n in range(1, 13)], 0.4) + _harmonics(f * 1.4983, t, [0.8 / n for n in range(1, 10)], 0.4)
    return np.tanh(2.6 * wave) * _held(t, seconds, 0.004, 0.05) * 0.7


def organ(note, seconds):
    t = _t(seconds + 0.06)
    f = hertz(note)
    wobble = 0.8 * np.sin(2 * np.pi * 6.3 * t)
    return sum(level * np.sin(2 * np.pi * f * n * t + wobble * 0.25 * n) for n, level in ((0.5, 0.5), (1, 1), (1.5, 0.45), (2, 0.6), (3, 0.3), (4, 0.25))) * _held(t, seconds, 0.008, 0.05) * 0.6


def brass(note, seconds):
    t = _t(seconds + 0.08)
    f = hertz(note)
    vibrato = 0.02 * f / 6 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t * 3 - 0.5, 0, 1)
    opens = np.clip(t / 0.05, 0.15, 1) * np.exp(-t * 0.7)
    return sum((opens ** (0.4 * n)) / n * np.sin(2 * np.pi * f * n * t + n * vibrato) for n in range(1, 13) if f * n < 14000) * _held(t, seconds, 0.018, 0.08)


def flute(note, seconds):
    t = _t(seconds + 0.12)
    f = hertz(note)
    phase = 2 * np.pi * f * t + 0.012 * f / 5 * np.sin(2 * np.pi * 5 * t) * np.clip(t * 4 - 0.8, 0, 1)
    breath = np.random.default_rng(note).standard_normal(len(t)) * 0.03
    return (np.sin(phase) + 0.22 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase) + breath) * _held(t, seconds, 0.045, 0.12)


def tack_piano(note, seconds):
    t = _t(seconds + 0.2)
    f = hertz(note)
    levels = [1 / n ** 1.05 for n in range(1, 11)]
    return (_harmonics(f * 0.9975, t, levels, 1.5, 0.7) + _harmonics(f * 1.0035, t, levels, 1.5, 0.7)) * _held(t, seconds, 0.002, 0.2) * 0.6


def beep(note, seconds):
    t = _t(seconds + 0.03)
    return _harmonics(hertz(note), t, [1 / n if n % 2 else 0 for n in range(1, 14)], 1.0) * _held(t, seconds, 0.003, 0.03) * 0.8


# ---- drums

def _hiss(seconds, low, high, seed=1):
    size = int(RATE * seconds)
    spectrum = np.fft.rfft(np.random.default_rng(seed).standard_normal(size))
    f = np.fft.rfftfreq(size, 1 / RATE)
    spectrum *= np.clip(f / low, 0, 1) ** 3 * np.clip(high / (f + 1), 0, 1) ** 2
    wave = np.fft.irfft(spectrum, size)
    return wave / np.max(np.abs(wave))


def kick():
    t = _t(0.28)
    return np.sin(2 * np.pi * (48 * t + 9 * (1 - np.exp(-t * 32)) / 2.2)) * np.exp(-t * 13)


def snare():
    t = _t(0.2)
    return 0.8 * _hiss(0.2, 1200, 8000) * np.exp(-t * 22) + 0.6 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 28)


def rim():
    t = _t(0.06)
    return np.sin(2 * np.pi * 1700 * t) * np.exp(-t * 90) + 0.5 * np.sin(2 * np.pi * 820 * t) * np.exp(-t * 70)


def hat(length=0.05):
    t = _t(length * 4)
    return _hiss(length * 4, 6500, 14000, 2) * np.exp(-t / length)


def ride():
    t = _t(0.5)
    return 0.6 * _hiss(0.5, 5000, 12000, 3) * np.exp(-t * 9) + 0.25 * np.sin(2 * np.pi * 5200 * t) * np.exp(-t * 14)


def brush():
    t = _t(0.24)
    return _hiss(0.24, 1500, 7000, 4) * np.sin(np.pi * np.clip(t / 0.24, 0, 1)) ** 2


def clap():
    t = _t(0.22)
    bursts = sum(np.exp(-np.abs(t - at) * 220) for at in (0.005, 0.016, 0.028))
    return _hiss(0.22, 900, 5000, 5) * (bursts + 0.6 * np.exp(-t * 24))


def shaker():
    t = _t(0.09)
    return _hiss(0.09, 5000, 12000, 6) * np.sin(np.pi * t / 0.09)


def cowbell():
    t = _t(0.25)
    return (np.sign(np.sin(2 * np.pi * 562 * t)) + np.sign(np.sin(2 * np.pi * 845 * t))) * 0.4 * np.exp(-t * 16)


def crash():
    t = _t(1.6)
    return _hiss(1.6, 3500, 12000, 7) * np.exp(-t * 3)


# ---- putting it together

class Tune:
    def __init__(self, speed, bars, swing=0.0, beats=4, seed=1):
        self.beat = 60 / speed
        self.beats = beats
        self.swing = swing
        self.size = int(RATE * self.beat * beats * bars)
        self.left = np.zeros(self.size)
        self.right = np.zeros(self.size)
        self.wet = np.zeros(self.size)
        self.luck = np.random.default_rng(seed)

    def at(self, beat):
        whole = np.floor(beat)
        part = beat - whole
        # Later off-beats, for a shuffle.
        part = part * (1 + 2 * self.swing) if part <= 0.5 else (0.5 + self.swing) + (part - 0.5) * (1 - 2 * self.swing)
        return (whole + part) * self.beat

    def add(self, beat, wave, loud, side=0.0, echo=0.15):
        start = int(self.at(beat) * RATE + self.luck.normal(0, 0.003) * RATE) % self.size
        places = (start + np.arange(len(wave))) % self.size
        np.add.at(self.left, places, wave * loud * min(1, 1 - side))
        np.add.at(self.right, places, wave * loud * min(1, 1 + side))
        np.add.at(self.wet, places, wave * loud * echo)

    def play(self, instrument, beat, note, beats, loud, side=0.0, echo=0.15):
        length = self.at(beat + beats) - self.at(beat)
        self.add(beat, instrument(note, length * 0.95), loud * self.luck.uniform(0.88, 1.0), side, echo)

    def save(self, name, room=1.1):
        size = int(RATE * room * 1.5)
        t = np.arange(size) / RATE
        sides = []
        for dry, seed in ((self.left, 11), (self.right, 12)):
            tail = np.zeros(self.size)
            tail[:size] = np.random.default_rng(seed).standard_normal(size) * np.exp(-t * 5 / room) * np.clip(t / 0.012, 0, 1)
            tail /= np.sqrt(np.sum(tail ** 2))
            sides.append(dry + np.fft.irfft(np.fft.rfft(self.wet) * np.fft.rfft(tail), self.size) * 1.6)
        both = np.stack(sides, 1)
        # All equally loud, with the peaks rounded off.
        both *= 0.13 / np.sqrt(np.mean(both ** 2))
        both = np.tanh(both * 1.05)
        OUT.mkdir(exist_ok=True)
        subprocess.run(
            ["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", str(OUT / f"{name}.ogg")],
            input=both.astype("<f4").tobytes(), check=True)
        print(f"{name}: {self.size / RATE:.0f} s, peak {np.max(np.abs(both)):.2f}")


def near(pitch, middle):
    """The same note in the octave closest to the middle."""
    return pitch + 12 * round((middle - pitch) / 12)


def voicing(name, middle=60):
    root, kind = chord(name)
    return sorted(near(root + step, middle) for step in kind)


def melody(luck, chords, beats, key, scale, rhythms, middle, reach=9):
    """A line of (beat, note, beats). Lands on the chord on strong beats and
    walks along the scale in between."""
    steps = [key + 12 * octave + step for octave in range(3, 8) for step in scale]
    steps = sorted(s for s in steps if abs(s - middle) <= reach)
    now = min(steps, key=lambda s: abs(s - middle))
    drift = 1
    line = []
    for bar, name in enumerate(chords):
        root, kind = chord(name)
        tones = [s for s in range(middle - reach, middle + reach + 1) if (s - root) % 12 in [k % 12 for k in kind]]
        for start, length in rhythms[bar % len(rhythms)]:
            if start % 2 == 0 or length >= 1.5:
                goal = now + drift * luck.integers(1, 5)
                now = min(tones, key=lambda s: abs(s - goal))
            else:
                place = min(range(len(steps)), key=lambda i: abs(steps[i] - now))
                now = steps[int(np.clip(place + drift * luck.choice([1, 1, 2, -1]), 0, len(steps) - 1))]
            if now > middle + reach * 0.6:
                drift = -1
            elif now < middle - reach * 0.6:
                drift = 1
            elif luck.random() < 0.3:
                drift = -drift
            line.append((bar * beats + start, now, length))
    return line


def sing(tune, instrument, line, start, loud, side=0.0, echo=0.25, up=0):
    for beat, note, length in line:
        tune.play(instrument, start + beat, note + up, length, loud, side, echo)


def walk(tune, chords, instrument=bass, loud=0.75, middle=38):
    """A walking bass: root, chord tones, then a step into the next root."""
    for bar, name in enumerate(chords):
        root, kind = chord(name)
        low = near(root, middle)
        next_low = near(chord(chords[(bar + 1) % len(chords)])[0], middle)
        third = low + kind[1]
        fifth = low + 7 if 6 not in kind else low + 6
        lead = next_low + tune.luck.choice([-1, 1, 2])
        for i, note in enumerate((low, third, fifth, lead)):
            tune.play(instrument, bar * 4 + i, note, 1, loud, echo=0.04)


def ten_w_thirty():
    """Late, slow and slightly spilled."""
    a = ["Dm9", "G7", "Cmaj7", "A7", "Dm9", "G7", "C6", "C6"]
    b = ["Fmaj7", "Fm6", "Em7", "A7", "Dm7", "Ab7", "G7", "G7"]
    chords = a + a + b + a
    tune = Tune(88, len(chords), 0.16, seed=4)
    walk(tune, chords)
    for bar, name in enumerate(chords):
        for beat in ((0.5, 2.5) if bar % 2 else (1.5, 3.0)):
            for note in voicing(name, 58):
                tune.play(epiano, bar * 4 + beat, note, 0.8, 0.16, -0.3)
        for beat, loud in ((0, 0.16), (1, 0.2), (1.5, 0.1), (2, 0.16), (3, 0.2), (3.5, 0.1)):
            tune.add(bar * 4 + beat, ride(), loud, 0.35)
        for beat in (1, 3):
            tune.add(bar * 4 + beat, brush(), 0.22, 0.1)
            tune.add(bar * 4 + beat, hat(0.03), 0.1, 0.2)
        tune.add(bar * 4, kick(), 0.3)
    rhythms = [[(0.5, 0.5), (1, 0.5), (1.5, 1.5), (3.5, 0.5)], [(0, 2)], [(0.5, 0.5), (1, 1), (2, 0.5), (2.5, 1.5)], [(0, 1.5), (3, 0.5), (3.5, 0.5)]]
    tune_a = melody(tune.luck, a, 4, 0, MAJOR, rhythms, 74)
    tune_b = melody(tune.luck, b, 4, 0, MAJOR, rhythms[::-1], 76)
    for start in (0, 32, 96):
        sing(tune, vibes, tune_a, start, 0.34, 0.25)
    sing(tune, flute, tune_b, 64, 0.3, 0.1)
    tune.save("ten_w_thirty")


def oil_change_bossa():
    a = ["Am7", "Am7", "Dm7", "G7", "Cmaj7", "Fmaj7", "Bdim", "E7"]
    b = ["Dm7", "G7", "Cmaj7", "Am7", "Dm7", "E7", "Am7", "E7"]
    chords = a + a + b + a
    tune = Tune(126, len(chords), seed=8)
    for bar, name in enumerate(chords):
        root, _ = chord(name)
        low = near(root, 40)
        for beat, note, length in ((0, low, 1.4), (1.5, low + 7 if low < 41 else low - 5, 0.5), (2, low + 7 if low < 41 else low - 5, 1.4), (3.5, low, 0.5)):
            tune.play(bass, bar * 4 + beat, note, length, 0.62, echo=0.04)
        for beat in ((0, 1, 2.5, 3.5) if bar % 2 == 0 else (0.5, 1.5, 2, 3)):
            for note in voicing(name, 60):
                tune.play(nylon, bar * 4 + beat, note, 0.6, 0.19, -0.35)
        for i in range(8):
            tune.add(bar * 4 + i / 2, shaker(), 0.16 if i % 2 else 0.09, 0.4)
        for beat in ((0, 1.5, 3) if bar % 2 == 0 else (1, 2.5)):
            tune.add(bar * 4 + beat, rim(), 0.2, 0.25, 0.3)
        for beat in (0, 1.5, 2, 3.5):
            tune.add(bar * 4 + beat, kick(), 0.24)
    rhythms = [[(0, 1.5), (1.5, 0.5), (2.5, 0.5), (3, 1)], [(0.5, 2.5), (3.5, 0.5)], [(0, 0.5), (0.5, 1), (1.5, 1), (2.5, 1.5)], [(0, 3)]]
    tune_a = melody(tune.luck, a, 4, 9, MINOR, rhythms, 72)
    tune_b = melody(tune.luck, b, 4, 9, MINOR, rhythms, 77)
    sing(tune, flute, tune_a, 0, 0.36, 0.15)
    sing(tune, vibes, tune_a, 32, 0.32, 0.15)
    sing(tune, flute, tune_b, 64, 0.36, 0.15)
    sing(tune, flute, tune_a, 96, 0.3, 0.15)
    sing(tune, nylon, tune_a, 96, 0.3, -0.1, up=-12)
    tune.save("oil_change_bossa")


def whiplash_blues():
    chorus = ["G7", "C7", "G7", "G7", "C7", "C7", "G7", "E7", "Am7", "D7", "G7", "D7"]
    chords = chorus * 3
    tune = Tune(112, len(chords), 0.165, seed=15)
    walk(tune, chords, loud=0.78, middle=40)
    for bar, name in enumerate(chords):
        for beat in (0, 1, 2, 3):
            tune.add(bar * 4 + beat, ride(), 0.18, 0.35)
            tune.add(bar * 4 + beat + 0.5, ride(), 0.09, 0.35)
        for beat in (1, 3):
            tune.add(bar * 4 + beat, snare(), 0.3)
        for beat in (0, 2):
            tune.add(bar * 4 + beat, kick(), 0.42)
        for beat in ((1.5,) if bar % 2 else (0, 2.5)):
            for note in voicing(name, 59):
                tune.play(tack_piano, bar * 4 + beat, note, 0.5, 0.15, 0.3)
    rhythms = [[(0, 0.5), (0.5, 0.5), (1, 0.5), (1.5, 1.5)], [(2.5, 0.5), (3, 0.5), (3.5, 0.5)], [(0, 1), (1.5, 0.5), (2, 1.5)], [(3, 0.5), (3.5, 0.5)]]
    for i, instrument in enumerate((organ, brass, organ)):
        sing(tune, instrument, melody(tune.luck, chorus, 4, 7, BLUES, rhythms, 70 + 2 * i), 48 * i, (0.3, 0.32, 0.3)[i], -0.15)
    tune.save("whiplash_blues")


def headrest_rag():
    a = ["C", "C", "G7", "G7", "G7", "G7", "C", "C", "C", "C7", "F", "Fm", "C", "A7", "D7", "G7"]
    b = ["F", "F", "C", "C", "D7", "D7", "G7", "G7", "F", "F", "C", "A7", "D7", "G7", "C", "C"]
    chords = a + b + a
    tune = Tune(208, len(chords), 0.08, seed=23)
    for bar, name in enumerate(chords):
        root, kind = chord(name)
        low = near(root, 41)
        for beat, note in ((0, low), (2, low + 7 if low < 42 else low - 5)):
            tune.play(tack_piano, bar * 4 + beat, note, 0.8, 0.4, -0.25, 0.1)
            tune.play(bass, bar * 4 + beat, note, 0.8, 0.4, echo=0.04)
        for beat in (1, 3):
            for note in voicing(name, 58):
                tune.play(tack_piano, bar * 4 + beat, note, 0.5, 0.17, -0.2, 0.1)
            tune.add(bar * 4 + beat, brush(), 0.3, 0.2)
        if bar % 8 == 7:
            for beat in (2, 2.5, 3):
                tune.add(bar * 4 + beat, rim(), 0.4, 0.3)
    rhythms = [[(0, 0.5), (0.5, 1), (1.5, 0.5), (2, 1), (3, 1)], [(0, 0.5), (0.5, 0.5), (1, 0.5), (1.5, 1), (2.5, 0.5), (3, 1)], [(0.5, 0.5), (1, 1), (2, 0.5), (2.5, 1), (3.5, 0.5)], [(0, 1), (1, 1), (2, 2)]]
    tune_a = melody(tune.luck, a, 4, 0, MAJOR, rhythms, 76, 10)
    sing(tune, tack_piano, tune_a, 0, 0.42, 0.25, 0.12)
    sing(tune, tack_piano, melody(tune.luck, b, 4, 0, MAJOR, rhythms, 79, 10), 64, 0.42, 0.25, 0.12)
    sing(tune, tack_piano, tune_a, 128, 0.36, 0.25, 0.12)
    sing(tune, tack_piano, tune_a, 128, 0.2, 0.25, 0.12, 12)
    tune.save("headrest_rag", 0.6)


def crumple_zone_disco():
    a = ["Em7", "Em7", "A7", "A7", "Em7", "Em7", "D", "B7"]
    b = ["Cmaj7", "D", "Bm7", "Em7", "Cmaj7", "D", "B7", "B7"]
    chords = a + a + b + a
    tune = Tune(118, len(chords), seed=31)
    for bar, name in enumerate(chords):
        root, kind = chord(name)
        low = near(root, 38)
        for beat, up in ((0, 0), (0.75, 0), (1.5, 12), (2, 0), (2.5, 12), (3, 10 if 10 in kind else 7), (3.5, 12)):
            tune.play(slap, bar * 4 + beat, low + up, 0.4, 0.5, echo=0.04)
        for beat in range(4):
            tune.add(bar * 4 + beat, kick(), 0.62, echo=0.05)
            tune.add(bar * 4 + beat + 0.5, hat(0.09), 0.2, 0.3)
            tune.add(bar * 4 + beat, hat(0.02), 0.1, 0.3)
        for beat in (1, 3):
            tune.add(bar * 4 + beat, clap(), 0.4, 0, 0.3)
        for beat in (0.5, 1.25, 1.75, 2.5, 3.25):
            for note in voicing(name, 64)[-3:]:
                tune.play(nylon, bar * 4 + beat, note, 0.15, 0.2, -0.45, 0.1)
        if bar >= 16:
            for note in voicing(name, 67):
                tune.play(organ, bar * 4, note, 3.8, 0.07, 0.3, 0.3)
        if bar % 8 == 0:
            tune.add(bar * 4, crash(), 0.2, 0.2)
    rhythms = [[(0, 0.5), (0.75, 0.5), (1.5, 1)], [(2, 0.5), (2.5, 0.5), (3, 1)], [(0, 0.5), (0.75, 0.5), (1.5, 0.5), (2.5, 1)], [(0.5, 2)]]
    tune_a = melody(tune.luck, a, 4, 4, DORIAN, rhythms, 69)
    for start in (0, 32, 96):
        sing(tune, brass if start else epiano, tune_a, start, 0.32, 0.1)
    sing(tune, flute, melody(tune.luck, b, 4, 4, MINOR, [[(0, 2), (2, 2)], [(0, 1.5), (1.5, 2.5)]], 76), 64, 0.34, 0.1)
    tune.save("crumple_zone_disco")


def _rock_drums(tune, bar, busy=True):
    for beat in ((0, 0.5, 2.5) if bar % 2 else (0, 2, 2.5)):
        tune.add(bar * 4 + beat, kick(), 0.65, echo=0.05)
    for beat in (1, 3):
        tune.add(bar * 4 + beat, snare(), 0.55, 0, 0.25)
    for i in range(8 if busy else 4):
        tune.add(bar * 4 + (i / 2 if busy else i), hat(0.03), 0.18 if i % 2 == 0 else 0.11, 0.35)
    if bar % 8 == 0:
        tune.add(bar * 4, crash(), 0.3, 0.2)
    if bar % 8 == 7:
        for i in range(4):
            tune.add(bar * 4 + 3 + i / 4, snare(), 0.3 + 0.08 * i)


def airbag_surf():
    a = ["Em", "Em", "G", "G", "A", "C", "Em", "B7"]
    b = ["Am", "Am", "Em", "Em", "C", "C", "B7", "B7"]
    chords = a + a + b + a
    tune = Tune(172, len(chords), seed=42)
    for bar, name in enumerate(chords):
        low = near(chord(name)[0], 40)
        for i in range(8):
            tune.play(slap, bar * 4 + i / 2, low + (7 if i in (3, 7) else 0), 0.45, 0.42, echo=0.04)
        for beat in (0.5, 1.5, 2.5, 3.5):
            for note in voicing(name, 62):
                tune.play(nylon, bar * 4 + beat, note, 0.25, 0.22, -0.4)
        _rock_drums(tune, bar)
    rhythms = [[(i / 2, 0.5) for i in range(8)], [(0, 0.5), (0.5, 0.5), (1, 1), (2, 2)], [(i / 2, 0.5) for i in range(6)] + [(3, 1)], [(0, 1.5), (1.5, 0.5), (2, 2)]]
    tune_a = melody(tune.luck, a, 4, 4, MINOR, rhythms, 64)
    for start in (0, 32, 96):
        sing(tune, twang, tune_a, start, 0.36, 0.15, 0.55, 12 if start == 32 else 0)
    sing(tune, twang, melody(tune.luck, b, 4, 4, MINOR, [[(0, 1.5), (1.5, 1.5), (3, 1)], [(0, 3), (3, 1)]], 71), 64, 0.4, 0.15, 0.55)
    sing(tune, organ, melody(tune.luck, a, 4, 4, MINOR, [[(0, 2), (2, 2)]], 76), 96, 0.14, -0.3)
    tune.save("airbag_surf")


def coconut_concussion():
    a = ["C", "F", "G7", "C", "C", "F", "G7", "C"]
    b = ["Am", "F", "C", "G7", "Am", "F", "G7", "G7"]
    chords = a + a + b + a
    tune = Tune(118, len(chords), seed=21)
    for bar, name in enumerate(chords):
        low = near(chord(name)[0], 40)
        for beat, note, length in ((0, low, 0.9), (1.5, low + 4 if "m" not in name else low + 3, 0.5), (2, low + 7, 0.9), (3.5, low + 7, 0.4)):
            tune.play(bass, bar * 4 + beat, note, length, 0.6, echo=0.04)
        for beat in (0.5, 1.5, 2.5, 3.5):
            for note in voicing(name, 62):
                tune.play(nylon, bar * 4 + beat, note, 0.3, 0.2, -0.4)
        for i in range(16):
            tune.add(bar * 4 + i / 4, shaker(), 0.15 if i % 4 == 2 else 0.07, 0.4)
        for beat in ((0, 1.5, 3) if bar % 2 == 0 else (1, 2)):
            tune.add(bar * 4 + beat, rim(), 0.2, 0.25, 0.3)
        for beat in (0, 1, 2, 3):
            tune.add(bar * 4 + beat, kick(), 0.26)
    rhythms = [[(0, 0.5), (0.5, 0.5), (1.5, 0.5), (2, 0.5), (3, 1)], [(0, 1), (1.5, 0.5), (2, 1), (3, 0.5), (3.5, 0.5)], [(0.5, 0.5), (1, 0.5), (2, 1.5)], [(0, 0.75), (0.75, 0.75), (1.5, 0.5), (2, 2)]]
    tune_a = melody(tune.luck, a, 4, 0, MAJOR, rhythms, 74)
    tune_b = melody(tune.luck, b, 4, 0, MAJOR, rhythms, 77)
    sing(tune, marimba, tune_a, 0, 0.4, 0.15)
    sing(tune, vibes, tune_a, 32, 0.26, 0.15)
    sing(tune, marimba, tune_a, 32, 0.34, -0.1)
    sing(tune, flute, tune_b, 64, 0.34, 0.15)
    sing(tune, marimba, tune_a, 96, 0.4, 0.15)
    sing(tune, vibes, tune_a, 96, 0.22, -0.3, up=12)
    tune.save("coconut_concussion")


def brake_failure():
    a = ["A", "A", "D", "E", "A", "A", "D", "E"]
    b = ["Gb" + "m", "D", "A", "E", "Gb" + "m", "D", "E", "E"]
    chords = a + a + b + b[:4] + ["D", "D", "E", "E"]
    tune = Tune(164, len(chords), seed=51)
    for bar, name in enumerate(chords):
        root, kind = chord(name)
        low = near(root, 40)
        for i, up in enumerate((0, 4 if 4 in kind else 3, 7, 9, 12, 9, 7, 4 if 4 in kind else 3)):
            tune.play(bass, bar * 4 + i / 2, low + up, 0.45, 0.6, echo=0.04)
        # Ska: everything happens on the off-beat.
        for beat in (0.5, 1.5, 2.5, 3.5):
            for note in voicing(name, 64):
                tune.play(organ, bar * 4 + beat, note, 0.2, 0.16, -0.35)
                tune.play(nylon, bar * 4 + beat, note + 12, 0.15, 0.14, 0.35)
        _rock_drums(tune, bar, False)
    rhythms = [[(0, 1), (1, 0.5), (1.5, 1), (3, 0.5), (3.5, 0.5)], [(0, 1), (1.5, 0.5), (2, 1.5)], [(0, 0.5), (0.5, 0.5), (1, 0.5), (1.5, 1), (3, 1)], [(0, 1), (1, 1), (2, 1.5)]]
    tune_a = melody(tune.luck, a, 4, 9, MAJOR, rhythms, 69)
    tune_b = melody(tune.luck, b, 4, 9, MAJOR, rhythms, 73)
    for start, line in ((0, tune_a), (32, tune_a), (64, tune_b), (96, tune_b)):
        sing(tune, brass, line, start, 0.38, 0.1)
        if start in (32, 96):
            sing(tune, brass, line, start, 0.22, -0.3, up=-5)
    tune.save("brake_failure", 0.8)


def no_seatbelt():
    a = ["Dm", "Dm", "Bb", "C", "Dm", "Dm", "Bb", "A7"]
    b = ["F", "C", "Gm", "Dm", "Bb", "F", "A7", "A7"]
    chords = a + a + b + a
    tune = Tune(152, len(chords), seed=66)
    for bar, name in enumerate(chords):
        root, _ = chord(name)
        low = near(root, 40)
        for i in range(8):
            tune.play(slap, bar * 4 + i / 2, low, 0.4, 0.4, echo=0.04)
        for beat, length in ((0, 1.4), (1.5, 0.9), (2.5, 1.4)):
            tune.play(crunch, bar * 4 + beat, near(root, 50), length, 0.2, -0.45, 0.1)
            tune.play(crunch, bar * 4 + beat, near(root, 50) + 0.07, length, 0.2, 0.45, 0.1)
        for i in range(16):
            tones = voicing(name, 74)
            tune.play(beep, bar * 4 + i / 4, tones[(0, 1, 2, 1)[i % 4] % len(tones)], 0.2, 0.07, 0.4 if i % 2 else -0.4)
        _rock_drums(tune, bar)
    rhythms = [[(0, 0.75), (0.75, 0.75), (1.5, 0.5), (2, 1), (3, 1)], [(0, 1.5), (2, 0.5), (2.5, 0.5), (3, 1)], [(0, 0.75), (0.75, 0.75), (1.5, 0.5), (2, 2)], [(0, 3)]]
    tune_a = melody(tune.luck, a, 4, 2, MINOR, rhythms, 74)
    for start in (0, 32, 96):
        sing(tune, beep, tune_a, start, 0.26, 0, 0.35)
        if start:
            sing(tune, brass, tune_a, start, 0.2, 0.2, up=-12)
    sing(tune, beep, melody(tune.luck, b, 4, 2, MINOR, rhythms, 77), 64, 0.28, 0, 0.35)
    tune.save("no_seatbelt", 0.8)


def fore():
    """For the mini golf: a bouncy walk with a marimba."""
    a = ["F", "F", "C7", "C7", "Gm", "C7", "F", "C7"]
    b = ["Bb", "Bb", "F", "D7", "Gm", "C7", "F", "F"]
    chords = a + a + b + a
    tune = Tune(144, len(chords), 0.12, seed=73)
    for bar, name in enumerate(chords):
        root, _ = chord(name)
        low = near(root, 41)
        for beat, note in ((0, low), (2, low + 7 if low < 42 else low - 5)):
            tune.play(brass, bar * 4 + beat, note, 0.7, 0.42, -0.1, 0.1)
            tune.add(bar * 4 + beat, kick(), 0.45)
        for beat in (1, 3):
            for note in voicing(name, 63):
                tune.play(nylon, bar * 4 + beat, note, 0.3, 0.24, -0.35)
            tune.add(bar * 4 + beat, clap(), 0.18, 0.2)
        for i in range(8):
            tune.add(bar * 4 + i / 2, shaker(), 0.13 if i % 2 else 0.07, 0.4)
        if bar % 4 == 3:
            for beat in (2, 2.5, 3):
                tune.add(bar * 4 + beat, cowbell(), 0.16, 0.35)
    rhythms = [[(0, 0.5), (0.5, 0.5), (1, 0.5), (1.5, 0.5), (2, 1), (3, 1)], [(0, 1), (1, 0.5), (1.5, 0.5), (2, 2)], [(0, 0.5), (0.5, 0.5), (1, 1), (2, 0.5), (2.5, 0.5), (3, 1)], [(0, 1), (1, 1), (2, 1)]]
    tune_a = melody(tune.luck, a, 4, 5, MAJOR, rhythms, 77)
    tune_b = melody(tune.luck, b, 4, 5, MAJOR, rhythms, 79)
    for start, line in ((0, tune_a), (32, tune_a), (64, tune_b), (96, tune_a)):
        sing(tune, marimba, line, start, 0.55, 0.15)
        if start != 0:
            sing(tune, flute, line, start, 0.2, -0.15)
    tune.save("fore", 0.7)


def high_noonish():
    """For Boomtown: a gallop with a twang, and somebody whistling."""
    a = ["Am", "Am", "F", "G", "Am", "C", "E7", "Am"]
    b = ["C", "G", "Am", "Em", "F", "C", "E7", "E7"]
    chords = a + a + b + a
    tune = Tune(152, len(chords), 0.0, seed=59)
    for bar, name in enumerate(chords):
        root, _ = chord(name)
        low = near(root, 40)
        for beat, note in ((0, low), (1.5, low), (2, low + 7 if low < 42 else low - 5), (3.5, low)):
            tune.play(bass, bar * 4 + beat, note, 0.45, 0.6, echo=0.05)
        for beat in range(4):
            # The gallop.
            for off, loud in ((0, 0.2), (0.5, 0.12), (0.75, 0.15)):
                tune.add(bar * 4 + beat + off, brush(), loud, -0.25)
            for note in voicing(name, 60):
                tune.play(nylon, bar * 4 + beat + 0.5, note, 0.2, 0.2, -0.35)
        tune.add(bar * 4, kick(), 0.5)
        tune.add(bar * 4 + 2, kick(), 0.42)
        if bar % 8 == 7:
            for beat in (2, 2.5, 3, 3.5):
                tune.add(bar * 4 + beat, snare(), 0.24, 0.1)
        if bar % 4 == 0:
            tune.add(bar * 4, cowbell(), 0.14, 0.4)
    rhythms = [[(0, 0.5), (0.5, 0.5), (1, 2)], [(0, 0.75), (0.75, 0.25), (1, 1), (2, 1), (3, 1)], [(0, 1), (1, 0.5), (1.5, 0.5), (2, 2)], [(0, 3)]]
    tune_a = melody(tune.luck, a, 4, 9, MINOR, rhythms, 69)
    tune_b = melody(tune.luck, b, 4, 9, MINOR, rhythms, 76)
    sing(tune, twang, tune_a, 0, 0.4, 0.2, 0.4)
    sing(tune, twang, tune_a, 32, 0.32, 0.2, 0.4)
    sing(tune, flute, tune_a, 32, 0.34, -0.1, 0.5, up=12)
    sing(tune, flute, tune_b, 64, 0.42, -0.1, 0.5)
    sing(tune, brass, tune_b, 64, 0.14, 0.25, 0.4, up=-12)
    sing(tune, twang, tune_a, 96, 0.4, 0.2, 0.4)
    sing(tune, brass, tune_a, 96, 0.18, -0.2, 0.4)
    tune.save("high_noonish", 1.6)


def double_time():
    """For Camp Crumple: a march for people in a hurry."""
    a = ["Bb", "Bb", "F7", "F7", "Bb", "Eb", "F7", "Bb"]
    b = ["Eb", "Eb", "Bb", "Bb", "C7", "C7", "F7", "F7"]
    chords = a + a + b + a
    tune = Tune(138, len(chords), 0.0, seed=73)
    for bar, name in enumerate(chords):
        root, _ = chord(name)
        low = near(root, 38)
        for beat, note in ((0, low), (1, low + 7), (2, low), (3, low - 5 if low > 40 else low + 7)):
            tune.play(brass, bar * 4 + beat, note, 0.4, 0.34, -0.1, echo=0.08)
            tune.play(bass, bar * 4 + beat, note, 0.35, 0.4, echo=0.05)
        for beat in range(4):
            for note in voicing(name, 60):
                tune.play(brass, bar * 4 + beat + 0.5, note, 0.2, 0.1, -0.4)
        for beat in (0, 2):
            tune.add(bar * 4 + beat, kick(), 0.55)
        # Snares never stop in the army.
        for beat, loud in ((0, 0.3), (0.5, 0.16), (0.75, 0.16), (1, 0.32), (1.5, 0.16), (2, 0.28), (2.25, 0.14), (2.5, 0.16), (2.75, 0.14), (3, 0.34), (3.5, 0.2)):
            tune.add(bar * 4 + beat, snare(), loud, 0.15)
        if bar % 8 == 0:
            tune.add(bar * 4, crash(), 0.2, 0.3)
        if bar % 8 == 7:
            for i in range(8):
                tune.add(bar * 4 + 2 + i / 4, snare(), 0.12 + 0.03 * i, 0.15)
    rhythms = [[(0, 0.75), (0.75, 0.25), (1, 1), (2, 1), (3, 1)], [(0, 1), (1, 0.5), (1.5, 0.5), (2, 2)], [(0, 1.5), (1.5, 0.5), (2, 1), (3, 1)], [(0, 3)]]
    tune_a = melody(tune.luck, a, 4, 10, MAJOR, rhythms, 70)
    tune_b = melody(tune.luck, b, 4, 10, MAJOR, rhythms, 72)
    sing(tune, brass, tune_a, 0, 0.3, 0.2, 0.35)
    sing(tune, brass, tune_a, 32, 0.28, 0.2, 0.35)
    sing(tune, flute, tune_a, 32, 0.34, -0.15, 0.4, up=12)
    sing(tune, flute, tune_b, 64, 0.42, -0.1, 0.4, up=12)
    sing(tune, brass, tune_b, 64, 0.2, 0.25, 0.35, up=-12)
    sing(tune, brass, tune_a, 96, 0.32, 0.2, 0.35)
    sing(tune, flute, tune_a, 96, 0.32, -0.2, 0.4, up=12)
    tune.save("double_time", 1.4)


def clipboard_groove():
    """For the menu."""
    a = ["Cm7", "F9", "Cm7", "F9", "Abmaj7", "Bb", "Cm7", "G7"]
    b = ["Abmaj7", "Bb", "Gm7", "Cm7", "Abmaj7", "Bb", "G7", "G7"]
    chords = a + a + b + a
    tune = Tune(102, len(chords), 0.07, seed=86)
    for bar, name in enumerate(chords):
        root, _ = chord(name)
        low = near(root, 38)
        for beat, up, length in ((0, 0, 0.7), (1.5, 0, 0.4), (2, 12, 0.3), (2.75, 7, 0.3), (3.5, 10, 0.4)):
            tune.play(slap, bar * 4 + beat, low + up, length, 0.5, echo=0.04)
        for beat, length in ((0.5, 0.3), (1.75, 0.3), (2.5, 1.0)):
            for note in voicing(name, 62):
                tune.play(epiano, bar * 4 + beat, note, length, 0.17, -0.3)
        for beat in (0, 1.75, 2.5):
            tune.add(bar * 4 + beat, kick(), 0.6)
        for beat in (1, 3):
            tune.add(bar * 4 + beat, snare(), 0.42)
        for i in range(8):
            tune.add(bar * 4 + i / 2, hat(0.025), 0.14, 0.3)
    rhythms = [[(0.5, 0.5), (1, 0.5), (1.5, 1), (3, 0.5), (3.5, 0.5)], [(0, 1.5), (2.5, 0.5), (3, 1)], [(0.5, 0.5), (1, 0.5), (1.5, 0.5), (2, 1.5)], []]
    tune_a = melody(tune.luck, a, 4, 0, BLUES, rhythms, 72)
    sing(tune, epiano, tune_a, 0, 0.38, 0.2, 0.35)
    sing(tune, brass, tune_a, 32, 0.3, 0.2, 0.35)
    sing(tune, flute, melody(tune.luck, b, 4, 0, MINOR, rhythms, 75), 64, 0.34, 0.1, 0.35)
    sing(tune, brass, tune_a, 96, 0.28, 0.2, 0.35)
    tune.save("clipboard_groove")


def one_small_stomp():
    a = ["C", "Ab", "C", "Ab", "Fm", "C", "Ab", "G7"]
    b = ["Eb", "Bb", "Fm", "C", "Eb", "Bb", "Ab", "G7"]
    chords = a + a + b + a
    tune = Tune(104, len(chords), seed=43)
    for bar, name in enumerate(chords):
        low = near(chord(name)[0], 40)
        # Something heavy, in slow motion.
        for beat, up, length in ((0, 0, 1.4), (1.5, 0, 0.4), (2, 7, 0.9), (3.5, 12, 0.4)):
            tune.play(bass, bar * 4 + beat, low + up, length, 0.62, echo=0.08)
        for note in voicing(name, 60):
            tune.play(organ, bar * 4, note, 3.8, 0.075, -0.35, 0.35)
        notes = voicing(name, 72)
        for i in range(8):
            tune.play(vibes, bar * 4 + i / 2, notes[(i * 2 + bar) % len(notes)], 0.5, 0.11, 0.45 if i % 2 else -0.45, 0.45)
        for beat in (0, 2.5):
            tune.add(bar * 4 + beat, kick(), 0.55)
        for beat in (1, 3):
            tune.add(bar * 4 + beat, snare(), 0.3, 0.1, 0.3)
        for i in range(8):
            tune.add(bar * 4 + i / 2, shaker(), 0.1 if i % 2 else 0.05, 0.4)
    rhythms = [[(0, 1.5), (1.5, 0.5), (2, 2)], [(0, 1), (1, 1), (2, 1.5)], [(0.5, 0.5), (1, 1), (2.5, 1.5)], [(0, 3)]]
    tune_a = melody(tune.luck, a, 4, 0, MINOR, rhythms, 74)
    tune_b = melody(tune.luck, b, 4, 0, MINOR, rhythms, 77)
    sing(tune, flute, tune_a, 0, 0.34, 0.1, 0.45)
    sing(tune, flute, tune_a, 32, 0.3, 0.1, 0.45)
    sing(tune, twang, tune_a, 32, 0.22, -0.2, 0.4, up=-12)
    sing(tune, epiano, tune_b, 64, 0.36, 0.15, 0.45)
    sing(tune, flute, tune_b, 64, 0.2, -0.2, 0.45)
    sing(tune, flute, tune_a, 96, 0.34, 0.1, 0.45)
    sing(tune, vibes, tune_a, 96, 0.2, -0.2, 0.45, up=12)
    tune.save("one_small_stomp")


def timpani(note, seconds):
    t = _t(0.9)
    f = hertz(note) * (1 + 0.05 * np.exp(-t * 30))
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 5) + 0.35 * _hiss(0.9, 60, 500) * np.exp(-t * 26)


def strings(note, seconds):
    t = _t(seconds + 0.1)
    return sum(_harmonics(hertz(note) * (1 + d), t, [1 / n for n in range(1, 11)]) for d in (-0.004, 0.0, 0.005)) / 3 * _held(t, seconds, 0.03, 0.1)


def beach_dent():
    """For Crash Island: a war march, dark first and then proud."""
    dark = ["Dm", "Dm", "Bb", "C", "Dm", "Gm", "A7", "Dm"]
    proud = ["F", "C", "Dm", "Bb", "F", "Gm", "C7", "F"]
    storm = ["Gm", "Gm", "Dm", "Dm", "Bb", "C", "A7", "A7"]
    chords = dark[:4] + dark + dark + proud + proud + storm + dark
    tune = Tune(116, len(chords), 0.0, seed=1943)

    for bar, name in enumerate(chords):
        at = bar * 4
        root, _ = chord(name)
        low = near(root, 38)
        part = 0 if bar < 4 else 1 if bar < 12 else 2 if bar < 20 else 3 if bar < 28 else 4 if bar < 36 else 5 if bar < 44 else 6
        # The march itself: drum, da-da-dum.
        for beat, long, loud in ((0, 0.7, 0.42), (1.5, 0.25, 0.22), (2, 0.7, 0.38), (3, 0.3, 0.24), (3.5, 0.3, 0.26)):
            tune.play(brass, at + beat, low, long, loud, 0.15, 0.2)
            tune.play(bass, at + beat, low, long, loud, 0.0, 0.05)
        tune.play(timpani, at, low, 1, 0.5, -0.15, 0.3)
        tune.play(timpani, at + 2, low + (7 if low < 36 else -5), 1, 0.38, -0.15, 0.3)
        if bar % 4 == 3:
            for i in range(4):
                tune.play(timpani, at + 3 + i / 4, low, 0.25, 0.2 + 0.07 * i, -0.15, 0.3)
        for i, loud in enumerate((0.3, 0, 0.12, 0.12, 0.32, 0, 0.16, 0, 0.28, 0.12, 0.12, 0.12, 0.34, 0, 0.2, 0.2)):
            if loud:
                tune.add(at + i / 4, snare(), loud * (0.7 if part == 0 else 1.0), 0.18)
        if bar % 8 == 3 or bar % 4 == 3 and part > 2:
            for i in range(12):
                tune.add(at + 2 + i / 6, snare(), 0.07 + 0.02 * i, 0.18)
        if part and (bar - 4) % 8 == 0:
            tune.add(at, crash(), 0.26, 0.3)
        # Strings saw away under it.
        if part in (1, 2, 5, 6):
            notes = voicing(name, 55)
            for i in range(8):
                tune.play(strings, at + i / 2, notes[(0, 2, 1, 2)[i % 4] % len(notes)], 0.4, 0.13, -0.35, 0.3)
        else:
            for note in voicing(name, 58):
                tune.play(strings, at, note, 3.9, 0.12, -0.35, 0.4)
        if part > 2:
            for note in voicing(name, 62):
                for beat in (1, 3):
                    tune.play(brass, at + beat, note, 0.35, 0.1, -0.3, 0.3)

    # (bar, beat, note, beats)
    theme = [
        (0, 0, 62, 1.5), (0, 1.5, 62, 0.5), (0, 2, 69, 2), (1, 0, 67, 0.75), (1, 0.75, 65, 0.25), (1, 1, 64, 1), (1, 2, 65, 1), (1, 3, 62, 1),
        (2, 0, 70, 1.5), (2, 1.5, 69, 0.5), (2, 2, 67, 1), (2, 3, 65, 1), (3, 0, 67, 3), (3, 3, 64, 0.5), (3, 3.5, 67, 0.5),
        (4, 0, 69, 1.5), (4, 1.5, 69, 0.5), (4, 2, 74, 2), (5, 0, 72, 0.75), (5, 0.75, 70, 0.25), (5, 1, 69, 1), (5, 2, 70, 1), (5, 3, 67, 1),
        (6, 0, 69, 1), (6, 1, 73, 1), (6, 2, 76, 1.5), (6, 3.5, 73, 0.5), (7, 0, 74, 3),
    ]
    anthem = [
        (0, 0, 72, 1.5), (0, 1.5, 69, 0.5), (0, 2, 65, 1), (0, 3, 69, 1), (1, 0, 67, 1.5), (1, 1.5, 69, 0.5), (1, 2, 67, 2),
        (2, 0, 69, 1.5), (2, 1.5, 70, 0.5), (2, 2, 74, 2), (3, 0, 72, 1), (3, 1, 70, 1), (3, 2, 69, 1), (3, 3, 67, 1),
        (4, 0, 72, 1.5), (4, 1.5, 72, 0.5), (4, 2, 77, 2), (5, 0, 76, 0.75), (5, 0.75, 74, 0.25), (5, 1, 72, 1), (5, 2, 70, 1), (5, 3, 74, 1),
        (6, 0, 72, 1), (6, 1, 70, 1), (6, 2, 69, 1), (6, 3, 67, 1), (7, 0, 65, 3),
    ]
    alarm = [(bar, beat, (67, 67, 65, 65, 70, 72, 73, 76)[bar] + up, long) for bar in range(8) for beat, up, long in ((0, 0, 0.5), (0.5, 0, 0.25), (0.75, 0, 0.25), (1, 5 if bar < 6 else 4, 2.5))]

    def lead(instrument, line, start, loud, side=0.0, echo=0.35, up=0):
        for bar, beat, note, length in line:
            tune.play(instrument, (start + bar) * 4 + beat, note + up, length, loud, side, echo)

    lead(brass, theme, 4, 0.34, 0.1, up=-12)
    lead(brass, theme, 12, 0.36, 0.1)
    lead(brass, theme, 12, 0.2, 0.3, up=-12)
    lead(brass, anthem, 20, 0.36, 0.1)
    lead(strings, anthem, 20, 0.16, -0.2)
    lead(brass, anthem, 28, 0.36, 0.1)
    lead(flute, anthem, 28, 0.3, -0.2, up=12)
    lead(brass, anthem, 28, 0.2, 0.3, up=-12)
    lead(brass, alarm, 36, 0.32, 0.15)
    lead(brass, theme, 44, 0.38, 0.1)
    lead(flute, theme, 44, 0.26, -0.2, up=12)
    lead(brass, theme, 44, 0.24, 0.3, up=-12)
    tune.save("beach_dent", 1.9)


def sleigh():
    return _hiss(0.16, 5200, 11000) * np.exp(-_t(0.16) * 30) * 0.5 + sum(np.sin(2 * np.pi * f * _t(0.16)) for f in (4700, 5900, 7100)) * np.exp(-_t(0.16) * 24) * 0.12


def cold_feet():
    """For Cold Snap: the same war, with sleigh bells."""
    creep = ["Am", "Am", "F", "E7", "Am", "Dm", "E7", "Am"]
    bold = ["C", "G", "Am", "F", "C", "Dm", "G7", "C"]
    storm = ["Dm", "Am", "Dm", "Am", "F", "G", "E7", "E7"]
    chords = creep[:4] + creep + creep + bold + bold + storm + creep + creep
    tune = Tune(124, len(chords), 0.0, seed=1224)
    for bar, name in enumerate(chords):
        at = bar * 4
        low = near(chord(name)[0], 36)
        part = 0 if bar < 4 else 1 + (bar - 4) // 8
        is_loud = part in (2, 4, 5, 7)
        # Boots in the snow.
        for beat, long, loud in ((0, 0.6, 0.4), (1, 0.3, 0.2), (2, 0.6, 0.36), (3, 0.3, 0.22), (3.5, 0.3, 0.2)):
            tune.play(bass, at + beat, low + (0 if beat in (0, 2) else 7 if low < 36 else -5), long, loud, 0.0, 0.05)
            if is_loud:
                tune.play(brass, at + beat, low, long, loud * 0.8, 0.15, 0.2)
        tune.play(timpani, at, low + 12, 1, 0.42, -0.15, 0.3)
        if bar % 2:
            tune.play(timpani, at + 2.5, low + 7, 1, 0.26, -0.15, 0.3)
            tune.play(timpani, at + 3, low + 12, 1, 0.3, -0.15, 0.3)
        for i in range(8):
            tune.add(at + i / 2, sleigh(), 0.3 if i % 2 == 0 else 0.17, -0.25)
        if part:
            for i, loud in enumerate((0.24, 0, 0.08, 0.1, 0.28, 0, 0.1, 0, 0.22, 0, 0.1, 0.1, 0.3, 0.08, 0.16, 0.16)):
                if loud:
                    tune.add(at + i / 4, snare(), loud, 0.18)
        if part and bar % 4 == 3:
            for i in range(12):
                tune.add(at + 2 + i / 6, snare(), 0.06 + 0.018 * i, 0.18)
        if part and (bar - 4) % 8 == 0:
            tune.add(at, crash(), 0.22, 0.3)
        notes = voicing(name, 57)
        if part in (3, 4):
            for note in notes:
                tune.play(strings, at, note, 3.9, 0.12, -0.35, 0.4)
        else:
            for i in range(8):
                tune.play(strings, at + i / 2, notes[(0, 1, 2, 1)[i % 4] % len(notes)], 0.3, 0.12, -0.35, 0.3)
        # Icicles.
        high = voicing(name, 81)
        for i in range(4):
            tune.play(vibes, at + i + 0.5, high[(2, 1, 0, 1)[i] % len(high)], 0.4, 0.09, 0.4, 0.5)

    creeping = [
        (0, 0, 69, 1), (0, 1, 71, 0.5), (0, 1.5, 72, 0.5), (0, 2, 76, 2), (1, 0, 74, 0.5), (1, 0.5, 72, 0.5), (1, 1, 71, 1), (1, 2, 72, 0.5), (1, 2.5, 71, 0.5), (1, 3, 69, 1),
        (2, 0, 65, 1), (2, 1, 69, 0.5), (2, 1.5, 72, 0.5), (2, 2, 77, 1.5), (2, 3.5, 76, 0.5), (3, 0, 74, 1), (3, 1, 71, 1), (3, 2, 68, 2),
        (4, 0, 69, 1), (4, 1, 71, 0.5), (4, 1.5, 72, 0.5), (4, 2, 76, 2), (5, 0, 77, 0.5), (5, 0.5, 76, 0.5), (5, 1, 74, 1), (5, 2, 77, 1), (5, 3, 74, 1),
        (6, 0, 76, 1), (6, 1, 74, 0.5), (6, 1.5, 72, 0.5), (6, 2, 71, 1), (6, 3, 68, 1), (7, 0, 69, 3),
    ]
    marching = [
        (0, 0, 72, 1), (0, 1, 67, 1), (0, 2, 76, 1.5), (0, 3.5, 74, 0.5), (1, 0, 74, 1), (1, 1, 71, 1), (1, 2, 67, 2),
        (2, 0, 72, 1), (2, 1, 69, 1), (2, 2, 76, 1.5), (2, 3.5, 77, 0.5), (3, 0, 77, 1), (3, 1, 76, 0.5), (3, 1.5, 74, 0.5), (3, 2, 72, 2),
        (4, 0, 79, 1.5), (4, 1.5, 77, 0.5), (4, 2, 76, 1), (4, 3, 72, 1), (5, 0, 74, 1), (5, 1, 77, 1), (5, 2, 81, 2),
        (6, 0, 79, 1), (6, 1, 77, 0.5), (6, 1.5, 76, 0.5), (6, 2, 74, 1), (6, 3, 71, 1), (7, 0, 72, 3),
    ]
    blizzard = [(bar, beat, (74, 72, 77, 76, 81, 83, 80, 76)[bar] - down, long) for bar in range(8) for beat, down, long in ((0, 0, 1.5), (1.5, 2 if bar in (0, 2, 4) else 1, 0.5), (2, 5 if bar < 4 else 4, 1.5))]

    def lead(instrument, line, start, loud, side=0.0, up=0):
        for bar, beat, note, length in line:
            tune.play(instrument, (start + bar) * 4 + beat, note + up, length, loud, side, 0.35)

    lead(vibes, creeping, 4, 0.34, 0.1)
    lead(flute, creeping, 4, 0.16, -0.2)
    lead(brass, creeping, 12, 0.34, 0.1, -12)
    lead(vibes, creeping, 12, 0.24, -0.2)
    lead(flute, marching, 20, 0.34, 0.1)
    lead(vibes, marching, 20, 0.16, -0.2, 12)
    lead(brass, marching, 28, 0.34, 0.1)
    lead(flute, marching, 28, 0.24, -0.2, 12)
    lead(brass, blizzard, 36, 0.3, 0.12, -12)
    lead(strings, blizzard, 36, 0.2, -0.2)
    lead(vibes, creeping, 44, 0.3, 0.1)
    lead(strings, creeping, 44, 0.14, -0.2, -12)
    lead(brass, creeping, 52, 0.36, 0.1)
    lead(flute, creeping, 52, 0.24, -0.2, 12)
    lead(brass, creeping, 52, 0.2, 0.3, -12)
    tune.save("cold_feet", 1.9)


def clank():
    """Something heavy dropped on something big."""
    return sum(np.sin(2 * np.pi * f * _t(0.5)) * np.exp(-_t(0.5) * fade) for f, fade in ((311, 9), (467, 11), (733, 14), (1187, 18), (1934, 26))) * 0.24 + np.pad(_hiss(0.03, 900, 6000), (0, len(_t(0.5)) - len(_hiss(0.03, 900, 6000)))) * 0.5


def scrap_value():
    """For Fort Scrap: guitars, a junkyard for a drum kit, and a horn that warns."""
    dread = ["Dm", "Dm", "Bb", "A7", "Dm", "Gm", "A7", "Dm"]
    stand = ["F", "C", "Dm", "Bb", "F", "Gm", "A7", "Dm"]
    hush = ["Dm", "Dm", "Gm", "Gm", "Bb", "Bb", "A7", "A7"]
    chords = dread[:4] + dread + stand + dread + hush + stand + dread
    tune = Tune(118, len(chords), 0.0, seed=58)
    for bar, name in enumerate(chords):
        at = bar * 4
        low = near(chord(name)[0], 36)
        part = -1 if bar < 4 else (bar - 4) // 8
        is_hush = part == 3
        for i in range(8):
            loud = 0.42 if i in (0, 3, 6) else 0.24
            tune.play(bass, at + i / 2, low + (12 if i in (3, 7) else 0), 0.4, loud * (0.7 if is_hush else 1.0), 0.0, 0.05)
        if not is_hush:
            for beat, long in ((0, 1.2), (1.5, 0.4), (2, 0.4), (3, 0.8)):
                for up, side in ((12, -0.35), (19, 0.35)):
                    tune.play(crunch, at + beat, low + up, long, 0.13 if part in (-1, 0) else 0.17, side, 0.1)
        for beat in (0, 2.5) if is_hush else (0, 1.5, 2, 3.5):
            tune.add(at + beat, kick(), 0.5)
        if part >= 0 and not is_hush:
            for beat in (1, 3):
                tune.add(at + beat, snare(), 0.3, 0.1)
        tune.add(at + 1, clank(), 0.16, -0.4, 0.4)
        tune.add(at + 2.75, clank(), 0.1, 0.45, 0.4)
        if bar % 4 == 3:
            tune.add(at + 3.5, clank(), 0.2, 0.2, 0.5)
            if not is_hush:
                for i in range(6):
                    tune.add(at + 2 + i / 3, snare(), 0.08 + 0.03 * i, 0.15)
        if part >= 0 and (bar - 4) % 8 == 0:
            tune.add(at, crash(), 0.2, 0.3)
        tune.play(timpani, at, low + 12, 1, 0.36, -0.15, 0.3)
        for note in voicing(name, 57):
            tune.play(strings, at, note, 3.9, 0.11 if not is_hush else 0.16, -0.3, 0.4)

    warning = [
        (0, 0, 62, 1.5), (0, 1.5, 65, 0.5), (0, 2, 69, 2), (1, 0, 67, 0.5), (1, 0.5, 65, 0.5), (1, 1, 64, 1), (1, 2, 62, 2),
        (2, 0, 65, 1.5), (2, 1.5, 67, 0.5), (2, 2, 70, 2), (3, 0, 69, 1), (3, 1, 67, 1), (3, 2, 64, 2),
        (4, 0, 62, 1.5), (4, 1.5, 65, 0.5), (4, 2, 69, 2), (5, 0, 70, 1), (5, 1, 69, 0.5), (5, 1.5, 67, 0.5), (5, 2, 74, 2),
        (6, 0, 73, 1.5), (6, 1.5, 71, 0.5), (6, 2, 69, 1), (6, 3, 64, 1), (7, 0, 62, 3),
    ]
    holding = [
        (0, 0, 69, 1), (0, 1, 72, 1), (0, 2, 77, 2), (1, 0, 76, 1), (1, 1, 74, 0.5), (1, 1.5, 76, 0.5), (1, 2, 72, 2),
        (2, 0, 74, 1), (2, 1, 69, 1), (2, 2, 77, 1.5), (2, 3.5, 76, 0.5), (3, 0, 74, 1), (3, 1, 70, 1), (3, 2, 65, 2),
        (4, 0, 69, 1), (4, 1, 72, 1), (4, 2, 77, 2), (5, 0, 79, 1), (5, 1, 77, 0.5), (5, 1.5, 74, 0.5), (5, 2, 70, 2),
        (6, 0, 73, 1), (6, 1, 76, 1), (6, 2, 79, 1), (6, 3, 76, 1), (7, 0, 74, 3),
    ]
    creak = [(bar, beat, note, 1.4) for bar, pair in enumerate(((62, 65), (69, 68), (67, 70), (74, 73), (70, 74), (77, 76), (73, 76), (79, 69))) for beat, note in zip((0, 2), pair)]

    def lead(instrument, line, start, loud, side=0.0, up=0):
        for bar, beat, note, length in line:
            tune.play(instrument, (start + bar) * 4 + beat, note + up, length, loud, side, 0.35)

    lead(brass, warning, 4, 0.34, 0.1)
    lead(brass, warning, 4, 0.2, -0.2, -12)
    lead(twang, holding, 12, 0.34, 0.1)
    lead(brass, holding, 12, 0.22, -0.2, -12)
    lead(brass, warning, 20, 0.36, 0.1)
    lead(twang, warning, 20, 0.26, -0.2, 12)
    lead(vibes, creak, 28, 0.34, 0.1)
    lead(strings, creak, 28, 0.16, -0.2, -12)
    lead(brass, holding, 36, 0.36, 0.1)
    lead(twang, holding, 36, 0.28, -0.2)
    lead(strings, holding, 36, 0.14, 0.3, 12)
    lead(brass, warning, 44, 0.38, 0.1)
    lead(brass, warning, 44, 0.22, 0.3, -12)
    lead(twang, warning, 44, 0.24, -0.2, 12)
    tune.save("scrap_value", 1.5)


def rubble_rouser():
    """For Wreckingham: a slow march, and a piano in a bar without a front wall."""
    march = ["Gm", "Gm", "Eb", "D7", "Gm", "Cm", "D7", "Gm"]
    bar_room = ["Bb", "F", "Gm", "Eb", "Bb", "Cm", "D7", "Gm"]
    ruins = ["Eb", "Bb", "Cm", "Gm", "Eb", "Cm", "D7", "D7"]
    chords = march[:4] + march + bar_room + march + ruins + bar_room + march
    tune = Tune(108, len(chords), 0.06, seed=1944)
    for bar, name in enumerate(chords):
        at = bar * 4
        low = near(chord(name)[0], 36)
        part = -1 if bar < 4 else (bar - 4) // 8
        is_hush = part == 3
        is_bar = part in (1, 4)
        tune.play(bass, at, low, 0.9, 0.42, 0.0, 0.05)
        tune.play(bass, at + 2, low + (7 if low < 36 else -5), 0.9, 0.36, 0.0, 0.05)
        if not is_hush:
            tune.play(timpani, at, low + 12, 1, 0.4, -0.15, 0.3)
            if bar % 2:
                tune.play(timpani, at + 3, low + 7, 0.5, 0.24, -0.15, 0.3)
                tune.play(timpani, at + 3.5, low + 7, 0.5, 0.3, -0.15, 0.3)
            # The drummer is a few streets away.
            for i, loud in enumerate((0.3, 0, 0.1, 0.1, 0.2, 0, 0.12, 0, 0.26, 0.1, 0.12, 0.1, 0.2, 0, 0.16, 0.12)):
                if loud:
                    tune.add(at + i / 4, snare(), loud * (0.7 if is_bar else 0.9), 0.2, 0.3)
            if bar % 4 == 3:
                for i in range(8):
                    tune.add(at + 3 + i / 8, snare(), 0.08 + 0.025 * i, 0.2, 0.3)
        if part >= 0 and (bar - 4) % 8 == 0:
            tune.add(at, crash(), 0.2, 0.3)
        notes = voicing(name, 62)
        if is_bar or part == 5:
            # Left hand: oom-pah.
            tune.play(tack_piano, at, low + 12, 0.8, 0.2, -0.2, 0.2)
            tune.play(tack_piano, at + 2, low + 19, 0.8, 0.18, -0.2, 0.2)
            for beat in (1, 3):
                for note in notes:
                    tune.play(tack_piano, at + beat, note, 0.4, 0.1, -0.2, 0.2)
        for note in voicing(name, 55):
            tune.play(strings, at, note, 3.9, 0.15 if is_hush else 0.09, -0.35, 0.4)
        if is_hush:
            tune.play(timpani, at, low + 12, 2, 0.2, -0.15, 0.5)

    marching = [
        (0, 0, 67, 1.5), (0, 1.5, 69, 0.5), (0, 2, 70, 1), (0, 3, 74, 1), (1, 0, 72, 0.5), (1, 0.5, 70, 0.5), (1, 1, 69, 1), (1, 2, 67, 2),
        (2, 0, 70, 1.5), (2, 1.5, 72, 0.5), (2, 2, 75, 2), (3, 0, 74, 1), (3, 1, 72, 1), (3, 2, 66, 2),
        (4, 0, 67, 1.5), (4, 1.5, 69, 0.5), (4, 2, 70, 1), (4, 3, 74, 1), (5, 0, 75, 1), (5, 1, 74, 0.5), (5, 1.5, 72, 0.5), (5, 2, 79, 2),
        (6, 0, 78, 1), (6, 1, 74, 0.5), (6, 1.5, 72, 0.5), (6, 2, 69, 1), (6, 3, 66, 1), (7, 0, 67, 3),
    ]
    sing_along = [
        (0, 0, 74, 1), (0, 1, 74, 0.5), (0, 1.5, 75, 0.5), (0, 2, 77, 1), (0, 3, 74, 1), (1, 0, 72, 1), (1, 1, 69, 1), (1, 2, 72, 2),
        (2, 0, 70, 1), (2, 1, 70, 0.5), (2, 1.5, 72, 0.5), (2, 2, 74, 1), (2, 3, 70, 1), (3, 0, 67, 1), (3, 1, 70, 1), (3, 2, 75, 2),
        (4, 0, 74, 1), (4, 1, 74, 0.5), (4, 1.5, 75, 0.5), (4, 2, 77, 1), (4, 3, 82, 1), (5, 0, 79, 1), (5, 1, 75, 1), (5, 2, 72, 2),
        (6, 0, 74, 1), (6, 1, 78, 0.5), (6, 1.5, 76, 0.5), (6, 2, 74, 1), (6, 3, 72, 1), (7, 0, 70, 1), (7, 1, 69, 1), (7, 2, 67, 1.5),
    ]
    empty_streets = [(0, 0, 79, 3), (0, 3, 77, 1), (1, 0, 74, 4), (2, 0, 75, 3), (2, 3, 74, 1), (3, 0, 70, 4), (4, 0, 79, 2), (4, 2, 82, 2), (5, 0, 80, 1), (5, 1, 79, 1), (5, 2, 75, 2), (6, 0, 74, 4), (7, 0, 72, 2), (7, 2, 69, 2)]

    def lead(instrument, line, start, loud, side=0.0, up=0):
        for bar, beat, note, length in line:
            tune.play(instrument, (start + bar) * 4 + beat, note + up, length, loud, side, 0.35)

    lead(brass, marching, 4, 0.34, 0.1)
    lead(brass, marching, 4, 0.2, -0.2, -12)
    lead(tack_piano, sing_along, 12, 0.32, 0.1)
    lead(tack_piano, sing_along, 12, 0.14, 0.1, 12)
    lead(brass, marching, 20, 0.34, 0.1)
    lead(flute, marching, 20, 0.24, -0.2, 12)
    lead(brass, marching, 20, 0.18, 0.3, -12)
    lead(tack_piano, empty_streets, 28, 0.3, 0.1)
    lead(flute, empty_streets, 28, 0.14, -0.2)
    lead(tack_piano, sing_along, 36, 0.3, 0.1)
    lead(brass, sing_along, 36, 0.24, -0.2, -12)
    lead(tack_piano, sing_along, 36, 0.16, 0.1, 12)
    lead(brass, marching, 44, 0.38, 0.1)
    lead(flute, marching, 44, 0.22, -0.2, 12)
    lead(tack_piano, marching, 44, 0.24, 0.25)
    lead(brass, marching, 44, 0.2, 0.3, -12)
    tune.save("rubble_rouser", 1.8)


TUNES = [ten_w_thirty, oil_change_bossa, whiplash_blues, headrest_rag, crumple_zone_disco, airbag_surf, brake_failure, no_seatbelt, fore, high_noonish, double_time, clipboard_groove, coconut_concussion, one_small_stomp, beach_dent, cold_feet, scrap_value, rubble_rouser]


def _make(name):
    globals()[name]()


if __name__ == "__main__":
    with Pool(4) as pool:
        pool.map(_make, sys.argv[1:] or [tune.__name__ for tune in TUNES], 1)
