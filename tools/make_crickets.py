"""Makes the crickets on the patio, patio/crickets.wav. Run: python3 tools/make_crickets.py"""
import sys
from pathlib import Path

import numpy as np

sys.argv = [sys.argv[0]]
code = (Path(__file__).parent / "make_sounds.py").read_text()
exec(code[: code.index("def notes(")])
OUT = Path(__file__).parent.parent / "patio"
RATE = 22050
rng = np.random.default_rng(8)
SECONDS = 6
total = np.zeros(RATE * SECONDS)
for hertz, every, chirps, loud in ((4300, 0.75, 3, 1.0), (4750, 1.0, 4, 0.55), (3900, 1.5, 5, 0.4), (5200, 0.5, 2, 0.25)):
    offset = rng.uniform(0, every)
    for start in np.arange(0, SECONDS, every):
        for i in range(chirps):
            t = np.arange(int(RATE * 0.03)) / RATE
            chirp = np.sin(2 * np.pi * hertz * t) * np.sin(np.pi * t / 0.03) ** 2 * loud
            at = int(RATE * (offset + start + i * 0.052)) + np.arange(len(t))
            total[at % len(total)] += chirp
total += 0.05 * band(rng.standard_normal(len(total)), 200, 1200) / 1.0
save("crickets", total, 0.5, loop=True)
