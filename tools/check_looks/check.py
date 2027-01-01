#!/usr/bin/env python3
"""Looks for things that look broken in the triangles dump.gd wrote.

FLICKER   two different surfaces in exactly the same place, facing the same way
FLOATING  a part that touches nothing
HOLE      a thing with a missing side that isn't pressed against anything
IN ROAD   something sticking into the road or the air right above it
GROUND    land or water that comes up through a floor
INSIDE OUT land that can only be seen from below, so that it looks as if the world ends there

python3 check.py folder map [map ...]   known.txt lists what is meant to be so. ALL=1 shows every one of them.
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


def alike(a, b):
    """Two paints nobody can tell apart."""
    try: return len(a) == len(b) == 8 and max(abs(int(a[i:i+2], 16) - int(b[i:i+2], 16)) for i in (0, 2, 4)) < 14
    except ValueError: return False


def p3(q, u, v, n, d):
    return q[0] * u + q[1] * v + d * n


def in_sight(tri, part, at, n, x, y):
    """Whether that spot can be seen from outside: nothing right on top of it, and not inside of something."""
    o = at - n * .004; near = (part != x) & (part != y); t = tri[near]; e1 = t[:, 1] - t[:, 0]; e2 = t[:, 2] - t[:, 0]; h = np.cross(n, e2); a = (e1 * h).sum(1); ok = abs(a) > 1e-9; f = np.where(ok, 1 / np.where(ok, a, 1), 0)
    s_ = o - t[:, 0]; u = f * (s_ * h).sum(1); q = np.cross(s_, e1); v = f * (q @ n); d = f * (e2 * q).sum(1); hit = ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (d > 0)
    if not hit.any(): return True
    k = np.nonzero(hit)[0][d[hit].argmin()]
    return d[k] > .06 and np.cross(e2[k], e1[k]) @ n < 0


def flicker(tri, part, names, color, shade):
    a = tri[:, 1] - tri[:, 0]; b = tri[:, 2] - tri[:, 0]; n = np.cross(b, a); area = np.linalg.norm(n, axis=1) / 2
    ok = area > 4e-4; idx = np.nonzero(ok)[0]; n = n[ok] / (2 * area[ok, None]); t = tri[ok]
    d = (n * t[:, 0]).sum(1)
    keys = np.concatenate([np.round(n * 200), np.round(d * 400)[:, None]], 1).astype(np.int64)
    _, inv, count = np.unique(keys, axis=0, return_inverse=True, return_counts=True); inv = inv.ravel()
    order = np.argsort(inv, kind='stable'); starts = np.r_[0, np.cumsum(count)]
    found = {}
    for g in np.nonzero(count > 1)[0]:
        m = order[starts[g]:starts[g + 1]]
        if (color[part[idx[m]]] == color[part[idx[m[0]]]]).all(): continue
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
                    x, y = sorted((part[idx[mm[i]]], part[idx[mm[k]]])); e = found.setdefault((x, y), [0, None, nn, 0])
                    e[0] += area2
                    if area2 > e[3]: e[1], e[2], e[3] = p3(meet(p[i], p[k]), u, v, nn, t[mm[i]][0] @ nn), nn, area2
    return [('FLICKER', f'{names[x]} + {names[y]}', f'{e[0]*1e4:.0f} cm2', e[1]) for (x, y), e in found.items() if e[0] > 6e-3 and not alike(shade[x], shade[y]) and in_sight(tri, part, e[1], e[2], x, y)]


def meet(a, b):
    """The middle of what two triangles share."""
    return np.mean(shared(a, b), 0)


def overlap(a, b):
    """Area two triangles share."""
    q = shared(a, b)
    return 0. if q is None else abs(np.dot(q[:, 0], np.roll(q[:, 1], 1)) - np.dot(q[:, 1], np.roll(q[:, 0], 1))) / 2


def shared(a, b):
    def turn(p): return p if (p[1, 0]-p[0, 0])*(p[2, 1]-p[0, 1]) - (p[1, 1]-p[0, 1])*(p[2, 0]-p[0, 0]) > 0 else p[::-1]
    out = [tuple(q) for q in turn(a)]; b = turn(b)
    for i in range(3):
        p, q = b[i], b[(i + 1) % 3]; side = lambda r: (q[0]-p[0])*(r[1]-p[1]) - (q[1]-p[1])*(r[0]-p[0]); new = []
        for k in range(len(out)):
            r, s = out[k], out[(k + 1) % len(out)]; x, y = side(r), side(s)
            if x >= 0: new.append(r)
            if (x > 0) != (y > 0) and x != y: f = x / (x - y); new.append((r[0]+(s[0]-r[0])*f, r[1]+(s[1]-r[1])*f))
        out = new
        if len(out) < 3: return None
    return np.array(out)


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


BIG = 9.


def longest(tri):
    return np.max([np.linalg.norm(tri[:, i] - tri[:, i - 1], axis=1) for i in range(3)], 0)


def against(tri, p, gap):
    """For each big triangle, which points lie on it."""
    order = np.argsort(p[:, 0]); q = p[order]
    # Many boxes in a row are the same few triangles over and over.
    big = np.nonzero(longest(tri) > BIG)[0]; _, one = np.unique(np.round(tri[big] * 50).reshape(-1, 9), axis=0, return_index=True)
    for i in big[one]:
        t = tri[i]; lo, hi = t.min(0) - gap, t.max(0) + gap; f, e = np.searchsorted(q[:, 0], [lo[0], hi[0]]); m = q[f:e]
        near = np.nonzero(((m > lo) & (m < hi)).all(1))[0]
        if len(near) == 0: continue
        n = np.cross(t[1] - t[0], t[2] - t[0]); size = np.linalg.norm(n)
        if size < 1e-6: continue
        n /= size; w = m[near]; ok = abs((w - t[0]) @ n) < gap
        for k in range(3):
            side = np.cross(n, t[(k + 1) % 3] - t[k]); side /= np.linalg.norm(side) + 1e-9; ok &= (w - t[k]) @ side > -gap
        yield i, order[f + near[ok]]


def fine_enough(tri, gap, most=5e6):
    """Big maps are looked at a little less closely, or it would take forever."""
    long = longest(tri)
    while (np.clip(np.ceil(long / gap), 1, 60) ** 2 / 2).sum() > most: gap *= 1.2
    return gap


def cells(p, size):
    q = np.floor(p / size).astype(np.int64) + 100000
    return (q[:, 0] << 40) | (q[:, 1] << 20) | q[:, 2]


# Closer than this looks attached.
NEAR = .07


def touch(a, b, gap=NEAR):
    """Which triangles of a may touch one of b. Never says no when they do."""
    na = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]); na /= np.linalg.norm(na, axis=1)[:, None] + 1e-12
    nb = np.cross(b[:, 1] - b[:, 0], b[:, 2] - b[:, 0]); nb /= np.linalg.norm(nb, axis=1)[:, None] + 1e-12
    hit = np.zeros(len(b), bool); step = max(1, 400000 // len(b))
    for i in range(0, len(a), step):
        x, nx = a[i:i + step], na[i:i + step]; ok = ((x.min(1)[:, None] - gap <= b.max(1)[None]) & (x.max(1)[:, None] + gap >= b.min(1)[None])).all(2); j, k = np.nonzero(ok)
        if len(j) == 0: continue
        d = ((b[k] - x[j][:, :1]) * nx[j][:, None]).sum(2); e = ((x[j] - b[k][:, :1]) * nb[k][:, None]).sum(2)
        good = (d.min(1) <= gap) & (d.max(1) >= -gap) & (e.min(1) <= gap) & (e.max(1) >= -gap); hit[k[good]] = True
        if hit.all(): break
    return hit


def away(a, b):
    """How far it is from one heap of triangles to the other, about."""
    if len(b) == 0: return 9.
    best = 9.
    for x, y in ((a, b), (b, a)):
        lo, hi = y.reshape(-1, 3).min(0) - best, y.reshape(-1, 3).max(0) + best
        p = np.concatenate([x.reshape(-1, 3), ((x + np.roll(x, 1, 1)) / 2).reshape(-1, 3), x.mean(1)]); p = np.unique(p.round(2), axis=0); p = p[((p >= lo) & (p <= hi)).all(1)]
        if len(p) > 300: p = p[np.linspace(0, len(p) - 1, 300).astype(int)]
        for q in p:
            t = y[((y.min(1) <= q + best) & (y.max(1) >= q - best)).all(1)]
            if len(t) == 0: continue
            n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12; h = ((q - t[:, 0]) * n).sum(1); foot = q - h[:, None] * n; inside = np.ones(len(t), bool); d = np.full(len(t), 9.)
            for i in range(3):
                e = t[:, (i + 1) % 3] - t[:, i]; r = q - t[:, i]; inside &= (np.cross(e, foot - t[:, i]) * n).sum(1) >= -1e-9; d = np.minimum(d, np.linalg.norm(r - np.clip((r * e).sum(1) / ((e * e).sum(1) + 1e-12), 0, 1)[:, None] * e, axis=1))
            best = min(best, np.where(inside, abs(h), d).min())
    return best


def floating(tri, part, comp, names):
    count = comp.max() + 1; order = np.argsort(comp, kind='stable'); starts = np.r_[0, np.cumsum(np.bincount(comp, minlength=count))]
    lo, hi = tri.min(1), tri.max(1); clo = np.minimum.reduceat(lo[order], starts[:-1]); chi = np.maximum.reduceat(hi[order], starts[:-1]); parent = np.arange(count)
    def top(x):
        while parent[x] != x: parent[x] = parent[parent[x]]; x = parent[x]
        return x
    for c in np.argsort(-(chi - clo).max(1)):
        other = np.nonzero(((clo <= chi[c] + NEAR) & (chi >= clo[c] - NEAR)).all(1))[0]; other = [o for o in other if o != c and top(o) != top(c)]
        if not other: continue
        mine = order[starts[c]:starts[c + 1]]
        for o in other:
            if top(o) == top(c): continue
            his = order[starts[o]:starts[o + 1]]; m = mine[((lo[mine] <= chi[o] + NEAR) & (hi[mine] >= clo[o] - NEAR)).all(1)]; h = his[((lo[his] <= chi[c] + NEAR) & (hi[his] >= clo[c] - NEAR)).all(1)]
            if len(m) and len(h) and touch(tri[m], tri[h]).any(): parent[top(o)] = top(c)
    group = np.array([top(i) for i in range(count)])[comp]; ids, first, inv = np.unique(group, return_index=True, return_inverse=True); main = ids[np.bincount(inv, ((hi - lo) ** 2).sum(1)).argmax()]
    out = []
    for g, f in zip(ids, first):
        if g == main: continue
        t = tri[group == g].reshape(-1, 3); size = t.max(0) - t.min(0)
        if size.max() <= .08: continue
        off = away(tri[group == g], tri[(group != g) & ((lo <= t.max(0) + 3) & (hi >= t.min(0) - 3)).all(1)])
        # In a big thing nobody sees a small gap.
        if off > max(NEAR, .006 * size.max()): out.append(('FLOATING', names[part[f]], '%.2f away, size %.1f %.1f %.1f' % (off, *size), t.mean(0)))
    return out


def holes(tri, part, comp, v, names, two):
    ok = ~two[part]; t, vv, cc, pp = tri[ok], v[ok], comp[ok], part[ok]
    e = np.stack([vv, np.roll(vv, -1, 1)], -1).reshape(-1, 2); e.sort(1); keep = e[:, 0] != e[:, 1]
    mid = ((t + np.roll(t, -1, 1)) / 2).reshape(-1, 3); long = np.linalg.norm(t - np.roll(t, -1, 1), axis=2).ravel(); who = np.repeat(cc, 3)
    _, inv, count = np.unique(e, axis=0, return_inverse=True, return_counts=True); alone = keep & (count[inv.ravel()] == 1) & (long > .05)
    if not alone.any(): return []
    small = longest(tri) <= BIG; gap = fine_enough(tri[small], .1); p, owner = sample(tri[small], gap); owner = np.nonzero(small)[0][owner]; near = np.unique(np.stack([cells(p, gap), comp[owner]], 1), axis=0); bare = np.nonzero(alone)[0]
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
        # Nobody looks at things from below.
        if (mid[mine][:, 1] < b[:, 1].min() + .06 * size[1] + .05).all(): continue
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


def heights(tri, x, z):
    """How high the topmost of these triangles is over each spot, or -inf."""
    out = np.full(len(x), -np.inf); lo, hi = tri.min(1), tri.max(1)
    near = ((lo[:, 0] <= x.max()) & (hi[:, 0] >= x.min()) & (lo[:, 2] <= z.max()) & (hi[:, 2] >= z.min()))
    for a, b, c in tri[near]:
        d = (b[2]-c[2])*(a[0]-c[0]) + (c[0]-b[0])*(a[2]-c[2])
        if abs(d) < 1e-9: continue
        u = ((b[2]-c[2])*(x-c[0]) + (c[0]-b[0])*(z-c[2])) / d; w = ((c[2]-a[2])*(x-c[0]) + (a[0]-c[0])*(z-c[2])) / d
        ok = (u >= 0) & (w >= 0) & (u + w <= 1); out[ok] = np.maximum(out[ok], (u*a[1] + w*b[1] + (1-u-w)*c[1])[ok])
    return out


# What people take for the ground: this wide both ways, and mostly facing up.
WIDE = 25.


def ground(tri, part, names):
    n = np.cross(tri[:, 2] - tri[:, 0], tri[:, 1] - tri[:, 0]); area = np.linalg.norm(n, axis=1) + 1e-12; up = n[:, 1] / area
    count = len(names); lo = np.full((count, 3), np.inf); hi = -lo; np.minimum.at(lo, part, tri.min(1)); np.maximum.at(hi, part, tri.max(1)); size = hi - lo
    flat = np.bincount(part, area * (abs(up) > .5), count) / np.maximum(np.bincount(part, area, count), 1e-9)
    land = (np.minimum(size[:, 0], size[:, 2]) > WIDE) & ((flat > .8) | (np.bincount(part, minlength=count) > 200) & (flat > .5)); road = np.array([bool(re.match(r'(Road|Climbs|Beyond)\b', x)) for x in names]); land &= ~road; earth = land[part] & (up > .3); e = tri[earth]; ep = part[earth]; out = []
    if not len(e): return out
    for p in np.nonzero(~land & ~road & (np.minimum(size[:, 0], size[:, 2]) > 1.2) & (size[:, [0, 2]].prod(1) > 3))[0]:
        t = tri[(part == p) & (up > .9995)]
        if len(t) == 0: continue
        # Each level by itself: a floor, not the roof above it.
        level = t[:, 0, 1].round(2)
        for y in np.unique(level):
            f = t[level == y]
            if np.linalg.norm(np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]), axis=1).sum() / 2 < 2.: continue
            q, _ = sample(f, .35); q = np.unique(q.round(2), axis=0); g = heights(e, q[:, 0], q[:, 2]) - q[:, 1]
            over = (g > .005) & (g < 1.); under = (g < -.005)
            # All of it under the ground is a foundation, and a corner is dug in.
            if over.mean() > .04 and under.mean() > .1:
                k = np.argmax(np.where(over, g, -9)); out.append(('GROUND', names[p], 'up to %.2f m through %.0f%% of a floor' % (g[k], over.mean() * 100), q[k]))
    return out


def inside_out(tri, part, names, two):
    n = np.cross(tri[:, 2] - tri[:, 0], tri[:, 1] - tri[:, 0]); area = np.linalg.norm(n, axis=1) + 1e-12; up = n[:, 1] / area; out = []
    count = len(names); lo = np.full((count, 3), np.inf); hi = -lo; np.minimum.at(lo, part, tri.min(1)); np.maximum.at(hi, part, tri.max(1)); size = hi - lo
    down = np.bincount(part, area * (up < -.3), count) / np.maximum(np.bincount(part, area, count), 1e-9); seen = up > .1
    for p in np.nonzero((np.minimum(size[:, 0], size[:, 2]) > WIDE) & (down > .5) & ~two)[0]:
        mid = tri[(part == p) & (up < -.3)].mean(1); mid = mid[np.linspace(0, len(mid) - 1, min(len(mid), 60)).astype(int)]; lost = 0
        for q in mid:
            # A ceiling has a floor below it, or a roof on top.
            y = heights(tri[seen & (tri[:, :, 1].min(1) > q[1] - 100)], q[None, 0], q[None, 2])[0]; lost += not np.isfinite(y)
        if lost > .5 * len(mid): out.append(('INSIDE OUT', names[p], 'size %.0f %.0f %.0f' % tuple(size[p]), mid[0]))
    return out


bad = 0
for name in sys.argv[2:]:
    info = json.load(open(f'{folder}/{name}.json')); tri = np.fromfile(f'{folder}/{name}.bin', np.float32).reshape(-1, 3, 3).astype(np.float64)
    part = np.repeat(np.arange(len(info['counts'])), info['counts']); names = [x[0] for x in info['names']]; color = np.unique([x[1] for x in info['names']], return_inverse=True)[1]; clear = np.array([bool(x[2]) for x in info['names']]); two = np.array([bool(x[3]) for x in info['names']])
    
    comp, v = pieces(tri, part); see = ~clear[part]; faults = flicker(tri[see], part[see], names, color, [x[1] for x in info['names']]) + floating(tri, part, comp, names) + holes(tri, part, comp, v, names, two | clear) + inside_out(tri[see], part[see], names, two) + in_road(tri[see], part[see], info['roads'], names) + ground(tri, part, names)
    shown = {}
    for kind, who, what, at in faults:
        key = f'{name} {kind} {tidy(who)}'
        if any(re.search(k, key) for k in KNOWN): continue
        shown.setdefault(key, []).append((who, what, at))
    print(f'== {name}: {len(tri)} triangles, {len(shown)} kinds of faults'); bad += len(shown)
    for key, list_ in sorted(shown.items()):
        for who, what, at in list_[:60 if os.environ.get('ALL') else 1]: print(f'  {len(list_):4d}x {key[len(name)+1:]}  | {what} at {at[0]:.1f} {at[1]:.1f} {at[2]:.1f}')
sys.exit(1 if bad else 0)
