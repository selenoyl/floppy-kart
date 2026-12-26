"""Makes the sounds of Crumple Mine, in mine/. Run: python3 tools/make_mine_sounds.py"""
import importlib.util
from pathlib import Path

import numpy as np

HERE = Path(__file__).parent
text = (HERE / "make_sounds.py").read_text()
# Only its tools, not all of its sounds.
tools = {"__file__": str(HERE / "make_sounds.py"), "__name__": "tools"}
exec(text[: text.index("\nsave(")], tools)
tools["OUT"] = HERE.parent / "mine"
RATE, times, save, noise, tone, fade_out = (tools[name] for name in ("RATE", "times", "save", "noise", "tone", "fade_out"))
rng = np.random.default_rng(8)


def raspberry(seconds, start, end, flutter):
    """A rubber lip slapping shut: short bursts, each a bit different from the last."""
    t = times(seconds)
    hertz = start * (end / start) ** (t / seconds) * (1 + 0.10 * np.sin(2 * np.pi * flutter * t) + 0.16 * noise(seconds, 2, 14))
    phase = np.cumsum(hertz) / RATE
    slap = np.maximum(1 - (phase % 1) * 2.4, 0) ** 1.5
    luck = 0.7 + 0.6 * rng.random(int(phase[-1]) + 2)[phase.astype(int)]
    body = np.tanh(4 * slap * luck * (0.7 + 0.5 * noise(seconds, 200, 1500))) - 0.3
    return tools["band"](body, 70, 1900) + 0.12 * noise(seconds, 700, 3000) * slap


t = times(1.15)
save("raspberry", raspberry(1.15, 128, 62, 6.5) * np.minimum(1, t * 60) * np.clip((1.15 - t) * 4, 0, 1) ** 0.6, 0.85)
t = times(3.0)
save("shaft_wind", noise(3.0, 180, 900) * 0.7 + noise(3.0, 60, 260) + 0.25 * noise(3.0, 1500, 3200), 0.6, loop=True)
t = times(1.6)
clack = np.zeros(len(t))
for at in (0.05, 0.21, 0.85, 1.01):
    i = int(at * RATE)
    hit = fade_out(noise(0.12, 500, 2600) + tone(0.12, 240, 160), 40)
    clack[i : i + len(hit)] += hit
save("cart_roll", noise(1.6, 90, 420) * 0.8 + 0.25 * noise(1.6, 900, 2200) + clack, 0.6, loop=True)
t = times(0.9)
save("stamp", fade_out(tone(0.9, 95, 38), 6) + fade_out(noise(0.9, 60, 700), 11) + 0.35 * fade_out(tone(0.9, 610) + tone(0.9, 947), 14), 0.9)
t = times(0.7)
squeak = np.zeros(len(t))
for at in (0.0, 0.09, 0.2, 0.27, 0.4, 0.52):
    i = int(at * RATE)
    chirp = fade_out(tone(0.07, rng.uniform(4200, 5200), rng.uniform(2700, 3300)), 30)
    squeak[i : i + len(chirp)] += chirp * rng.uniform(0.5, 1)
save("bats", squeak, 0.35)
t = times(1.6)
save("power_down", tone(1.6, 220, 28, tools["soft_square"]) * np.clip((1.6 - t) * 2, 0, 1) + 0.4 * noise(1.6, 80, 500) * np.exp(-3 * t), 0.6)
