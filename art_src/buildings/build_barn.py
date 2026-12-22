import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "_lib"))
from common import *
reset(); K = Kit(4); R = K.r
# Footprint 10 x 7 m, front on -Y. Squat and wide on purpose: the top must fit in the yard camera.
W, D, EAVE, RIDGE = 5.0, 3.5, 2.55, 4.75
PROF = [(5.45, 2.30), (3.55, 4.00), (0, RIDGE)]                               # gambrel roof line, right half
def top(x):                                                                   # roof height above x (inside face)
    x = abs(x); (x0, z0), (x1, z1), (x2, z2) = PROF
    return z0 + (x0 - x) / (x0 - x1) * (z1 - z0) if x > x1 else z1 + (x1 - x) / (x1 - x2) * (z2 - z1)
T = lambda x, y, z, rz=0.0, ry=0.0: Matrix.Translation((x, y, z)) @ Euler((0, 0, rz)).to_matrix().to_4x4() @ Euler((0, ry, 0)).to_matrix().to_4x4()
# solid core, so no gap between boards ever shows daylight
core = [(-W + .05, 0), (W - .05, 0), (W - .05, top(W) - .15), (3.5, top(3.5) - .15), (0, RIDGE - .15), (-3.5, top(3.5) - .15), (-W + .05, top(W) - .15)]
pts = [(x, y, z) for y in (-D + .06, D) for x, z in core]; n = len(core)
K.poly(pts, PAL["barn_dark"], [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [((i + 1) % n, i, i + n, (i + 1) % n + n) for i in range(n)])
# front boards, cut to the roof line, leaving the loft opening
x = -W + .02
while x < W - .1:
    w = min(R.uniform(.38, .52), W - x); c = x + w / 2; z1 = min(top(x), top(x + w)) - .10
    if abs(c) < .78:
        K.plank(T(c, -D + .06, .25), w - .02, 2.45, .09, PAL["barn"], vary=.12); K.plank(T(c, -D + .06, 3.78), w - .02, z1 - 3.78, .09, PAL["barn"], vary=.12)
    else: K.plank(T(c, -D + .06, .25), w - .02, z1 - .25, .09, PAL["barn"], vary=.12)
    x += w
for s in (-1, 1):                                                             # side boards
    y = -D
    while y < D - .1:
        w = min(R.uniform(.5, .68), D - y); K.plank(T(s * (W - .05), y + w / 2, .25, s * math.pi / 2), w - .02, 2.25, .09, PAL["barn"], vary=.12); y += w
# stone footing
for s in (-1, 1):
    y = -D
    while y < D - .1:
        w = min(R.uniform(.5, .8), D - y); K.box((s * (W + .02), y + w / 2, .15), (.34, w - .03, R.uniform(.32, .4)), PAL["stone"], bevel=.07, vary=.14, wonk=.03); y += w
x = -W - .1
while x < W + .05:
    w = min(R.uniform(.45, .8), W + .1 - x)
    if abs(x + w / 2) > 1.95: K.box((x + w / 2, -D - .04, .15), (w - .03, .34, R.uniform(.32, .4)), PAL["stone"], bevel=.07, vary=.14, wonk=.03)
    x += w
# cream trim: corners, gable edge, loft frame, band
TR = PAL["trim"]
for s in (-1, 1): K.box((s * (W - .02), -D - .03, 1.42), (.30, .24, 2.3), TR, bevel=.04, vary=.03)
for s in (-1, 1):
    for (x0, z0), (x1, z1) in zip(PROF, PROF[1:]):
        d = Vector((x1 - x0, z1 - z0)); L = d.length + .12; a = math.atan2(d.y, d.x)
        K.box((s * (x0 + x1) / 2, -D - .28, (z0 + z1) / 2 - .06), (L, .16, .26), TR, rot=(0, -a if s > 0 else a, 0), bevel=.04, vary=.03)
K.box((0, -D - .06, 2.62), (9.6, .14, .17), TR, bevel=.035, vary=.02)
# loft: dark inside, straw spilling out, frame, hoist beam and rope
K.box((0, -D + .02, 3.24), (1.5, .1, 1.1), PAL["inside"], bevel=.01, vary=0)
for i in range(26): K.box((R.uniform(-.6, .6), -D - R.uniform(.02, .2), 2.80 + R.uniform(0, .34) * (1 - i / 60)), (R.uniform(.35, .6), .07, .07), PAL["straw"], rot=(R.uniform(-.4, .4), R.uniform(-.6, .6), R.uniform(-.5, .5)), bevel=.02, vary=.16)
for s in (-1, 1): K.box((s * .80, -D - .07, 3.24), (.16, .16, 1.26), TR, bevel=.035, vary=.03)
K.box((0, -D - .07, 3.86), (1.86, .18, .16), TR, bevel=.035, vary=.03)
K.box((0, -D - .42, 4.22), (.17, 1.0, .17), PAL["wood_dark"], bevel=.035)
K.box((0, -D - .80, 3.92), (.045, .045, .46), PAL["rope"], bevel=.01); K.box((0, -D - .80, 3.64), (.15, .10, .15), PAL["metal"], bevel=.04)
# double doors with X bracing, one left ajar so the farm feels lived in
K.box((0, -D + .01, 1.22), (3.3, .1, 2.4), PAL["inside"], bevel=.01, vary=0)
def door(hx, s, ang):
    m = Matrix.Translation((hx, -D - .10, .10)) @ Euler((0, 0, ang)).to_matrix().to_4x4(); w, h = 1.6, 2.3
    def part(c, size, col, rot=(0, 0, 0), **k):
        vs = K.box((0, 0, 0), size, col, rot=rot, **k)
        for v in vs: v.co = m @ (v.co + Vector((s * c[0], c[1], c[2])))
    for i in range(4): part((.2 + i * .4, 0, h / 2), (.385, .09, h), PAL["wood"], bevel=.025, vary=.10)
    for z in (.12, h - .12): part((w / 2, -.08, z), (w, .09, .22), TR, bevel=.03, vary=.02)
    for x in (.10, w - .10): part((x, -.085, h / 2), (.2, .09, h - .1), TR, bevel=.03, vary=.02)
    a = math.atan2(h - .4, w - .3); L = math.hypot(h - .4, w - .3)
    for q in (-1, 1): part((w / 2, -.07 - .012 * q, h / 2), (L, .07, .17), TR, rot=(0, q * a, 0), bevel=.025, vary=.02)
    part((w - .10, -.16, h / 2), (.07, .09, .34), PAL["metal"], bevel=.02)
door(-1.62, 1, -.42); door(1.62, -1, 0.0)
K.box((0, -D - .12, 2.48), (3.7, .20, .16), PAL["metal"], bevel=.04, vary=.03)
# windows with flower boxes
for s in (-1, 1):
    x, z = s * 3.35, 1.55
    K.box((x, -D - .02, z), (1.0, .08, 1.0), PAL["glass"], bevel=.01, vary=.02)
    for q in (-1, 1): K.box((x + q * .53, -D - .08, z), (.16, .15, 1.24), TR, bevel=.035, vary=.03); K.box((x, -D - .08, z + q * .54), (1.24, .17, .16), TR, bevel=.035, vary=.03)
    K.box((x, -D - .06, z), (.07, .09, 1.0), TR, bevel=.02); K.box((x, -D - .06, z), (1.0, .09, .07), TR, bevel=.02)
    K.box((x, -D - .24, z - .72), (1.2, .30, .24), PAL["wood_dark"], bevel=.04)
    for i in range(9): K.add(ball(K.bm, (x - .5 + i * .125, -D - .26 + R.uniform(-.06, .06), z - .56 + R.uniform(0, .07)), R.uniform(.075, .10), 1), [PAL["leaf"], "f2c230", "e8604c"][i % 3], .08)
# roof: overlapping rows of thick shingles, a few slipped
for s in (-1, 1):
    for (x0, z0), (x1, z1), rows in ((PROF[0], PROF[1], 4), (PROF[1], PROF[2], 5)):
        d = Vector((x1 - x0, z1 - z0)); L = d.length; a = math.atan2(d.y, -d.x)
        for r in range(rows):
            y = -D - .32 - (.3 if r % 2 else 0)
            while y < D + .3:
                w = R.uniform(.62, .84); y0, y1 = max(y, -D - .34), min(y + w, D + .32); y += w
                if y1 - y0 < .12: continue
                f = r / rows; px, pz = x0 + d.x * f, z0 + d.y * f
                slip = R.uniform(-.05, .05)
                m = Matrix.Translation((s * px, (y0 + y1) / 2, pz)) @ Matrix.Diagonal((s, 1, 1, 1)) @ Euler((0, a - math.pi / 2 - .07 + R.uniform(-.015, .015), 0)).to_matrix().to_4x4() @ Euler((0, 0, math.pi / 2)).to_matrix().to_4x4() @ Matrix.Translation((0, 0, slip - .06))
                K.plank(m, y1 - y0 - .025, L / rows + .16, .10, PAL["roof_light"] if R.random() < .25 else PAL["roof"], bevel=.03, vary=.13)
K.box((0, 0, RIDGE + .10), (.34, 2 * D + .72, .16), PAL["roof"], bevel=.05)
# little cupola and a rooster weathervane
K.box((0, .6, RIDGE + .42), (.95, .95, .62), TR, bevel=.04, vary=.02)
for q in (-1, 1): K.box((0, .6 - .49, RIDGE + .42 + q * .12), (.6, .05, .10), PAL["inside"], bevel=.01)
K.poly([(-.68, -.08, RIDGE + .72), (.68, -.08, RIDGE + .72), (.68, 1.28, RIDGE + .72), (-.68, 1.28, RIDGE + .72), (0, .6, RIDGE + 1.22)], PAL["roof"], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (3, 2, 1, 0)])
for f in K.bm.faces: pass
o = K.done("SM_Barn", ao=.62, dist=1.1)
save("art_src/buildings/barn.blend"); export_each("assets/models/buildings", ["SM_Barn"])
