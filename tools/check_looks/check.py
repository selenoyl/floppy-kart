#!/usr/bin/env python3
"""Looks for things that look broken in the triangles dump.gd wrote.

FLICKER   two different surfaces in exactly the same place, facing the same way
FLOATING  a part that touches nothing
HOLE      a thing with a missing side that isn't pressed against anything
IN ROAD   something sticking into the road or the air right above it

python3 check.py folder map [map ...]   known.txt lists what is meant to be so.
"""
import json, os, re, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
folder = sys.argv[1]


def known():
    path = os.path.join(HERE, 'known.txt')
    return [l.split('#')[0].strip() for l in open(path) if l.split('#')[0].strip()] if os.path.exists(path) else []


KNOWN = known()


def tidy(name):
    return re.sub(r'\d+', '#', re.sub(r'@(\w+)@\d+', r'\1', name))


def flicker(tri, part, names, color):
    a = tri[:, 1] - tri[:, 0]; b = tri[:, 2] - tri[:, 0]; n = np.cross(a, b); area = np.linalg.norm(n, axis=1) / 2
    ok = (area > 4e-4) & (n[:, 1] > -1.9 * area - 1e-9); idx = np.nonzero(ok)[0]; n = n[ok] / (2 * area[ok, None]); t = tri[ok]
    d = (n * t[:, 0]).sum(1)
    keys = np.concatenate([np.round(n * 200), np.round(d * 400)[:, None]], 1).astype(np.int64)
    _, inv, count = np.unique(keys, axis=0, return_inverse=True, return_counts=True); inv = inv.ravel()
    order = np.argsort(inv, kind='stable'); starts = np.r_[0, np.cumsum(count)]
    found = {}
    for g in np.nonzero(count > 1)[0]:
        m = order[starts[g]:starts[g + 1]]
        if len(set(color[part[idx[m]]])) < 2: continue
        nn = n[m[0]]; u = np.cross(nn, [0, 1, 0] if abs(nn[1]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(nn, u)
        p = np.stack([t[m] @ u, t[m] @ v], -1); lo = p.min(1); hi = p.max(1); c = color[part[idx[m]]]
        o = np.argsort(lo[:, 0]); p, lo, hi, c, mm = p[o], lo[o], hi[o], c[o], m[o]
        for i in range(len(mm)):
            j = np.arange(i + 1, np.searchsorted(lo[:, 0], hi[i, 0] - .01))
            if len(j) == 0: continue
            j = j[(c[j] != c[i]) & (np.minimum(hi[j], hi[i]) - np.maximum(lo[j], lo[i]) > .012).all(1)]
            for k in j[:40]:
                area2 = overlap(p[i], p[k])
                if area2 > 4e-4:
                    x, y = sorted((part[idx[mm[i]]], part[idx[mm[k]]])); e = found.setdefault((x, y), [0, t[mm[k]].mean(0)]); e[0] += area2
    return [('FLICKER', f'{names[x]} + {names[y]}', f'{e[0]*1e4:.0f} cm2', e[1]) for (x, y), e in found.items() if e[0] > 6e-3]


def overlap(a, b):
    """Area two triangles share."""
    def turn(p): return p if (p[1, 0]-p[0, 0])*(p[2, 1]-p[0, 1]) - (p[1, 1]-p[0, 1])*(p[2, 0]-p[0, 0]) > 0 else p[::-1]
    out = [tuple(q) for q in turn(a)]; b = turn(b)
    for i in range(3):
        p, q = b[i], b[(i + 1) % 3]; side = lambda r: (q[0]-p[0])*(r[1]-p[1]) - (q[1]-p[1])*(r[0]-p[0]); new = []
        for k in range(len(out)):
            r, s = out[k], out[(k + 1) % len(out)]; x, y = side(r), side(s)
            if x >= 0: new.append(r)
            if (x > 0) != (y > 0) and x != y: f = x / (x - y); new.append((r[0]+(s[0]-r[0])*f, r[1]+(s[1]-r[1])*f))
        out = new
        if len(out) < 3: return 0.
    q = np.array(out); return abs(np.dot(q[:, 0], np.roll(q[:, 1], 1)) - np.dot(q[:, 1], np.roll(q[:, 0], 1))) / 2


def pieces(tri, part):
    """Which triangles hang together by their corners."""
    _, inv = np.unique(np.concatenate([np.round(tri.reshape(-1, 3) * 500), np.repeat(part, 3)[:, None]], 1).astype(np.int64), axis=0, return_inverse=True)
    v = inv.reshape(-1, 3); label = np.arange(v.max() + 1)
    while True:
        low = label[v].min(1); new = label.copy(); np.minimum.at(new, v.ravel(), np.repeat(low, 3)); new = new[new]
        if (new == label).all(): break
        label = new
    _, comp = np.unique(label[v[:, 0]], return_inverse=True)
    return comp, v


def sample(tri, gap):
    """Points all over each triangle, no further apart than this."""
    long = np.max([np.linalg.norm(tri[:, i] - tri[:, i - 1], axis=1) for i in range(3)], 0); steps = np.clip(np.ceil(long / gap), 1, 60).astype(int)
    points, owner = [], []
    for s in np.unique(steps):
        who = np.nonzero(steps == s)[0]; g = [(i / s, j / s) for i in range(s + 1) for j in range(s + 1 - i)]; w = np.array([[1 - a - b, a, b] for a, b in g])
        for part in np.array_split(who, max(1, len(who) * len(w) // 2000000)):
            points.append((w[None, :, :, None] * tri[part][:, None]).sum(2).reshape(-1, 3).astype(np.float32)); owner.append(np.repeat(part, len(w)))
    return np.concatenate(points), np.concatenate(owner)


BIG = 6.


def longest(tri):
    return np.max([np.linalg.norm(tri[:, i] - tri[:, i - 1], axis=1) for i in range(3)], 0)


def against(tri, p, gap):
    """For each big triangle, which points lie on it."""
    order = np.argsort(p[:, 0]); q = p[order]
    for i in np.nonzero(longest(tri) > BIG)[0]:
        t = tri[i]; lo, hi = t.min(0) - gap, t.max(0) + gap; f, e = np.searchsorted(q[:, 0], [lo[0], hi[0]]); m = q[f:e]
        near = np.nonzero(((m > lo) & (m < hi)).all(1))[0]
        if len(near) == 0: continue
        n = np.cross(t[1] - t[0], t[2] - t[0]); size = np.linalg.norm(n)
        if size < 1e-6: continue
        n /= size; w = m[near]; ok = abs((w - t[0]) @ n) < gap
        for k in range(3):
            side = np.cross(n, t[(k + 1) % 3] - t[k]); side /= np.linalg.norm(side) + 1e-9; ok &= (w - t[k]) @ side > -gap
        yield i, order[f + near[ok]]


def cells(p, size):
    q = np.floor(p / size).astype(np.int64) + 100000
    return (q[:, 0] << 40) | (q[:, 1] << 20) | q[:, 2]


def floating(tri, part, comp, names):
    gap = .12; small = longest(tri) <= BIG; p, owner = sample(tri[small], gap); owner = np.nonzero(small)[0][owner]; c = comp[owner]; parent = np.arange(comp.max() + 1)
    def top(x):
        while parent[x] != x: parent[x] = parent[parent[x]]; x = parent[x]
        return x
    for shift in (0., gap / 2):
        pairs = np.unique(np.stack([cells(p + shift, gap), c], 1), axis=0); same = pairs[1:, 0] == pairs[:-1, 0]
        for x, y in np.unique(np.stack([pairs[:-1, 1], pairs[1:, 1]], 1)[same], axis=0):
            x, y = top(x), top(y)
            if x != y: parent[x] = y
    corners = np.nonzero(~small)[0]
    for i, on in against(tri, np.concatenate([p, tri[corners].reshape(-1, 3)]), .06):
        for x in np.unique(np.concatenate([c, np.repeat(comp[corners], 3)])[on]):
            x, y = top(x), top(comp[i])
            if x != y: parent[x] = y
    # What goes right through a big face touches it, wherever its corners are.
    group = np.array([top(i) for i in range(len(parent))])[comp]; ids, first, count = np.unique(group, return_index=True, return_counts=True)
    area = np.bincount(np.unique(group, return_inverse=True)[1], np.linalg.norm(np.cross(tri[:, 1]-tri[:, 0], tri[:, 2]-tri[:, 0]), axis=1)); main = ids[area.argmax()]
    out = []
    for g, f in zip(ids, first):
        if g == main: continue
        t = tri[group == g].reshape(-1, 3); size = t.max(0) - t.min(0)
        if size.max() > .08: out.append(('FLOATING', names[part[f]], 'size %.1f %.1f %.1f' % tuple(size), t.mean(0)))
    return out


def holes(tri, part, comp, v, names, two):
    ok = ~two[part]; t, vv, cc, pp = tri[ok], v[ok], comp[ok], part[ok]
    e = np.stack([vv, np.roll(vv, -1, 1)], -1).reshape(-1, 2); e.sort(1); keep = e[:, 0] != e[:, 1]
    mid = ((t + np.roll(t, -1, 1)) / 2).reshape(-1, 3); long = np.linalg.norm(t - np.roll(t, -1, 1), axis=2).ravel(); who = np.repeat(cc, 3)
    _, inv, count = np.unique(e, axis=0, return_inverse=True, return_counts=True); alone = keep & (count[inv.ravel()] == 1) & (long > .05)
    if not alone.any(): return []
    gap = .1; small = longest(tri) <= BIG; p, owner = sample(tri[small], gap); owner = np.nonzero(small)[0][owner]; near = np.unique(np.stack([cells(p, gap), comp[owner]], 1), axis=0); bare = np.nonzero(alone)[0]
    touched = np.zeros(len(bare), bool)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                q = cells(mid[bare] + np.array([dx, dy, dz]) * gap, gap); at = np.searchsorted(near[:, 0], q); end = np.searchsorted(near[:, 0], q, 'right')
                touched |= (end - at > 1) | ((end - at == 1) & (near[np.minimum(at, len(near) - 1), 1] != who[bare]))
    for i, on in against(tri, mid[bare], .12): touched[on[who[bare[on]] != comp[i]]] = True
    out = []; bare = bare[~touched]
    for c in np.unique(who[bare]):
        mine = bare[who[bare] == c]; b = t[cc == c].reshape(-1, 3); size = b.max(0) - b.min(0)
        # A flat sheet, such as a sign or the ground, has no sides.
        n = np.cross(t[cc == c][:, 1]-t[cc == c][:, 0], t[cc == c][:, 2]-t[cc == c][:, 0]); n = n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)
        if np.sort(size)[1] < .15 or (n @ n[0]).min() > .5: continue
        if long[mine].sum() < .5: continue
        out.append(('HOLE', names[pp[mine[0] // 3]], 'open for %.1f m, size %.1f %.1f %.1f' % (long[mine].sum(), *size), mid[mine].mean(0)))
    return out


def in_road(tri, part, roads, names):
    out = {}
    lo, hi = tri.min(1), tri.max(1)
    for road, line in roads:
        line = np.array(line)
        if len(line) < 2: continue
        for q in line[::max(1, len(line) // 700)]:
            # What a line from just above the road to a driver's head goes through.
            near = np.nonzero((lo[:, 0] <= q[0]) & (hi[:, 0] >= q[0]) & (lo[:, 2] <= q[2]) & (hi[:, 2] >= q[2]) & (hi[:, 1] > q[1] + .25) & (lo[:, 1] < q[1] + 1.7))[0]
            for i in near:
                a, b, c = tri[i]; d = (b[2]-c[2])*(a[0]-c[0]) + (c[0]-b[0])*(a[2]-c[2])
                if abs(d) < 1e-9: continue
                u = ((b[2]-c[2])*(q[0]-c[0]) + (c[0]-b[0])*(q[2]-c[2])) / d; w = ((c[2]-a[2])*(q[0]-c[0]) + (a[0]-c[0])*(q[2]-c[2])) / d
                if u < 0 or w < 0 or u + w > 1: continue
                y = u*a[1] + w*b[1] + (1-u-w)*c[1] - q[1]
                if .25 < y < 1.7: out.setdefault((road, part[i]), [y, q])
    return [('IN ROAD', f'{names[p]} in {r}', '%.2f above it' % y, q) for (r, p), (y, q) in out.items()]


bad = 0
for name in sys.argv[2:]:
    info = json.load(open(f'{folder}/{name}.json')); tri = np.fromfile(f'{folder}/{name}.bin', np.float32).reshape(-1, 3, 3).astype(np.float64)
    part = np.repeat(np.arange(len(info['counts'])), info['counts']); names = [x[0] for x in info['names']]; color = np.array([x[1] for x in info['names']]); clear = np.array([bool(x[2]) for x in info['names']]); two = np.array([bool(x[3]) for x in info['names']])
    
    comp, v = pieces(tri, part); see = ~clear[part]; faults = flicker(tri[see], part[see], names, color) + floating(tri, part, comp, names) + holes(tri, part, comp, v, names, two | clear) + in_road(tri[see], part[see], info['roads'], names)
    shown = {}
    for kind, who, what, at in faults:
        key = f'{name} {kind} {tidy(who)}'
        if any(re.search(k, key) for k in KNOWN): continue
        shown.setdefault(key, []).append((who, what, at))
    print(f'== {name}: {len(tri)} triangles, {len(shown)} kinds of faults'); bad += len(shown)
    for key, list_ in sorted(shown.items()):
        who, what, at = list_[0]; print(f'  {len(list_):4d}x {key[len(name)+1:]}  | {what} at {at[0]:.1f} {at[1]:.1f} {at[2]:.1f}')
sys.exit(1 if bad else 0)
