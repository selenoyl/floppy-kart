# Makes space/clouds.png: a cloudy pattern that repeats without a seam, for the rock, the deck and the nebula of the space
# level. Run from the repo: python3 tools/make_space_clouds.py
import numpy as np
from PIL import Image
N = 256
luck = np.random.default_rng(11)
total = np.zeros((N, N))
for cells, weight in ((4, 1.0), (8, 0.62), (16, 0.4), (32, 0.26), (64, 0.18), (128, 0.12)):
    grid = luck.random((cells, cells))
    at = np.arange(N) * cells / N
    low = at.astype(int); share = at - low; share = share * share * (3 - 2 * share)
    a, b = low % cells, (low + 1) % cells
    rows = grid[a][:, a] * (1 - share) + grid[a][:, b] * share
    more = grid[b][:, a] * (1 - share) + grid[b][:, b] * share
    total += weight * (rows * (1 - share[:, None]) + more * share[:, None])
# Every brightness equally often, which makes thresholds in the shaders easy to pick, but softened towards the middle.
order = total.ravel().argsort().argsort().reshape(N, N) / (N * N - 1)
Image.fromarray((255 * (0.15 * order + 0.85 * (total - total.min()) / (total.max() - total.min()))).astype('uint8')).save('space/clouds.png')
