import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "_lib"))
from common import *
reset(); names = []
E = lambda *a: Euler(a).to_matrix().to_4x4()
def put(k, name, **kw): k.done(name, **kw); names.append(name)

# ---------------- coop: 2.8 x 2.2 m, big enough for our big chicken, front on -Y
K = Kit(9); R = K.r; TR = PAL["trim"]; Y = "f0c768"
for x in (-1, 1):
    for y in (-.75, .75): K.box((x * 1.12, y, .3), (.2, .2, .62), PAL["wood_dark"], bevel=.04)
K.box((0, 0, .58), (2.7, 2.1, .16), PAL["wood_dark"], bevel=.04)
def gable(x): return 2.62 - abs(x) * .72
pts = [(x, y, z) for y in (-.9, .9) for x, z in ((-1.2, .6), (1.2, .6), (1.2, gable(1.2) - .06), (0, gable(0) - .06), (-1.2, gable(1.2) - .06))]
K.poly(pts, Y, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [((i + 1) % 5, i, i + 5, (i + 1) % 5 + 5) for i in range(5)])
for i in range(6):
    c = -1.0 + i * .4; K.plank(Matrix.Translation((c, -.9, .64)), .385, min(gable(c - .2), gable(c + .2)) - .70, .07, Y, bevel=.025, vary=.07)
for s in (-1, 1):
    for i in range(4): K.plank(Matrix.Translation((s * 1.2, -.68 + i * .45, .64)) @ E(0, 0, s * math.pi / 2), .435, 1.0, .07, Y, bevel=.025, vary=.07)
    K.box((s * 1.2, -.94, 1.15), (.17, .17, 1.1), TR, bevel=.035, vary=.03)
loop = [(-.40, .68), (.40, .68), (.40, 1.45), (.28, 1.74), (0, 1.86), (-.28, 1.74), (-.40, 1.45)]                                    # arched door
K.poly([(x, -.985, z) for x, z in loop], PAL["inside"], [tuple(range(7))])
for (x0, z0), (x1, z1) in zip(loop[1:], loop[2:] + loop[:1]):
    a = math.atan2(z1 - z0, x1 - x0); K.box(((x0 + x1) / 2, -1.0, (z0 + z1) / 2), (math.hypot(x1 - x0, z1 - z0) + .09, .12, .13), TR, rot=(0, -a, 0), bevel=.03, vary=.02)
for s in (-1, 1):                                                                                                                    # roof
    for r in range(4):
        y = -1.25 - (.2 if r % 2 else 0)
        while y < 1.2:
            w = R.uniform(.44, .56); y0, y1 = max(y, -1.26), min(y + w, 1.26); y += w
            if y1 - y0 < .1: continue
            d = Vector((-1.62, 1.166)); f = r / 4; a = math.atan2(d.y, -d.x)
            m = Matrix.Translation((s * (1.62 + d.x * f), (y0 + y1) / 2, 1.50 + d.y * f)) @ Matrix.Diagonal((s, 1, 1, 1)) @ E(0, a - math.pi / 2 - .09, 0) @ E(0, 0, math.pi / 2) @ Matrix.Translation((0, 0, R.uniform(-.03, .03)))
            K.plank(m, y1 - y0 - .02, .60, .09, PAL["teal"] if R.random() < .7 else PAL["teal_dark"], bevel=.028, vary=.10)
K.box((0, 0, 2.74), (.26, 2.62, .15), PAL["teal_dark"], bevel=.05)
for s in (-1, 1): K.box((s * .82, -1.2, 2.08), (2.0, .11, .17), TR, rot=(0, s * .624, 0), bevel=.03, vary=.02)
K.box((0, -1.62, .32), (.82, 1.45, .08), PAL["wood"], rot=(.44, 0, 0), bevel=.025)                                                 # ramp
for i in range(5): K.box((0, -1.08 - i * .265, .60 - i * .125), (.74, .07, .07), PAL["wood_dark"], rot=(.44, 0, 0), bevel=.02)
K.box((1.52, .1, .98), (.62, 1.3, .55), Y, bevel=.04); K.box((1.56, .1, 1.32), (.80, 1.46, .10), PAL["teal"], rot=(0, .22, 0), bevel=.03)   # nest box
for i in range(16): K.box((R.uniform(-.34, .34), -1.0 - R.uniform(0, .16), .70 + R.uniform(0, .07)), (.34, .045, .045), PAL["straw"], rot=(R.uniform(-.3, .3), R.uniform(-.3, .3), R.uniform(-1.2, 1.2)), bevel=.012, vary=.15)
put(K, "SM_Coop", ao=.6, dist=.7)

# ---------------- fence, 2 m per piece: post at the left end (x = 0), rails reach the next post
for v, name in enumerate(("SM_Fence_A", "SM_Fence_B")):
    K = Kit(20 + v)
    K.box((0, 0, .46), (.19, .19, 1.04), TR, bevel=.045, vary=.04, wonk=.03); K.box((0, 0, 1.0), (.25, .25, .09), TR, bevel=.03, vary=.02)
    for z, t in ((.36, .02), (.72, -.02)):
        K.box((1.0, -.10, z), (2.06, .08, .17), TR, rot=(0, t * (1 if v else -1), 0), bevel=.03, vary=.05, wonk=.01)
    put(K, name, ao=.45, dist=.4)
K = Kit(23); K.box((0, 0, .46), (.19, .19, 1.04), TR, bevel=.045, vary=.04); K.box((0, 0, 1.0), (.25, .25, .09), TR, bevel=.03); put(K, "SM_FencePost", ao=.45, dist=.4)

# ---------------- hay bale
K = Kit(31); R = K.r
K.box((0, 0, .38), (1.25, .8, .76), PAL["straw"], bevel=.09, vary=0)
for i in range(22):
    f = R.choice("tffs"); a = R.uniform(-.5, .5)
    at, rot = {"t": ((R.uniform(-.5, .5), R.uniform(-.32, .32), .765), (0, 0, a)), "f": ((R.uniform(-.5, .5), -.405, R.uniform(.1, .66)), (0, a, 0)), "s": ((R.choice((-.63, .63)), R.uniform(-.3, .3), R.uniform(.1, .66)), (a, 0, math.pi / 2))}[f]
    K.box(at, (R.uniform(.25, .45), .035, .035), PAL["straw"], rot=rot, bevel=.01, vary=.22)
for x in (-.32, .32): K.box((x, 0, .38), (.055, .84, .80), PAL["rope"], bevel=.02)
put(K, "SM_HayBale", ao=.55, dist=.5)

# ---------------- crate, barrel, trough
K = Kit(41)
K.box((0, 0, .36), (.66, .66, .62), PAL["wood_dark"], bevel=.01, vary=0)
for s in (-1, 1):
    for z in (.13, .36, .59):
        K.box((0, s * .35, z), (.70, .05, .20), PAL["wood"], bevel=.02, vary=.12); K.box((s * .35, 0, z), (.05, .70, .20), PAL["wood"], bevel=.02, vary=.12)
    for t in (-1, 1): K.box((s * .345, t * .345, .36), (.12, .12, .74), PAL["wood_dark"], bevel=.025)
for i in range(3): K.box((0, -.24 + .24 * i, .705), (.70, .22, .05), PAL["wood"], bevel=.018, vary=.12)
put(K, "SM_Crate", ao=.55, dist=.4)
K = Kit(43)
for i in range(12):
    a = math.tau * i / 12; prev = None
    for z0, z1, r0, r1 in ((0, .28, .29, .355), (.28, .60, .355, .355), (.60, .88, .355, .29)):
        w0, w1 = 2 * r0 * math.tan(math.pi / 12) * .97, 2 * r1 * math.tan(math.pi / 12) * .97
        K.r.seed(i); K.poly([(-w0 / 2, -r0, z0), (w0 / 2, -r0, z0), (w1 / 2, -r1, z1), (-w1 / 2, -r1, z1)], PAL["wood"], [(0, 1, 2, 3)], E(0, 0, a), .13)
def disc(r, z, col): K.poly([(r * math.cos(math.tau * i / 12), r * math.sin(math.tau * i / 12), z) for i in range(12)], col, [tuple(range(12))])
disc(.275, .84, PAL["wood_dark"])
for z, r in ((.14, .335), (.44, .372), (.74, .335)):
    n = 12; v = [(q * math.cos(math.tau * (i + .5) / n), q * math.sin(math.tau * (i + .5) / n), h) for h in (z - .035, z + .035) for q in (r * 1.035,) for i in range(n)]
    K.poly(v, PAL["metal"], [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)])
put(K, "SM_Barrel", ao=.5, dist=.4)
K = Kit(47)
for s in (-1, 1): K.box((0, s * .33, .34), (1.7, .09, .42), PAL["wood"], rot=(s * -.14, 0, 0), bevel=.03, vary=.08); K.box((s * .80, 0, .34), (.10, .66, .42), PAL["wood_dark"], bevel=.03); K.box((s * .55, 0, .09), (.14, .8, .18), PAL["wood_dark"], bevel=.03)
K.box((0, 0, .15), (1.6, .6, .06), PAL["wood_dark"], bevel=.01); K.poly([(-.76, -.30, .46), (.76, -.30, .46), (.76, .30, .46), (-.76, .30, .46)], PAL["water"], [(0, 1, 2, 3)])
put(K, "SM_Trough", ao=.5, dist=.4)

# ---------------- plants: blades get darker toward the root, no baked shadow needed
def blades(name, seed, n, h, spread, tips, flowers=0):
    r = random.Random(seed); bm = bmesh.new(); col = bm.verts.layers.float_color.new("Col")
    def v(p, c): q = bm.verts.new(p); q[col] = (*c, 1); return q
    for i in range(n):
        a = i * 2.39996 + r.uniform(-.3, .3); d = Vector((math.cos(a), math.sin(a), 0)); s = Vector((-d.y, d.x, 0)); at = d * spread * math.sqrt(i / n); H = h * r.uniform(.7, 1.1); lean = r.uniform(.25, .6) * H
        root, tip = lin(PAL["leaf_dark"]) * .8, lin(tips) * r.uniform(.9, 1.1); mid = root.lerp(tip, .55); w = .035 * r.uniform(.85, 1.3)
        q = [v(at - s * w, root), v(at + s * w, root), v(at + d * lean * .35 + s * w * .8 + Vector((0, 0, H * .55)), mid), v(at + d * lean * .35 - s * w * .8 + Vector((0, 0, H * .55)), mid), v(at + d * lean + Vector((0, 0, H)), tip)]
        bm.faces.new((q[0], q[1], q[2], q[3])); bm.faces.new((q[3], q[2], q[4]))
    for i in range(flowers):
        a = i * 2.4 + .5; at = Vector((math.cos(a), math.sin(a), 0)) * spread * r.uniform(.4, 1.1); z = h * r.uniform(1.0, 1.35); c = at + Vector((0, 0, z)); tilt = E(r.uniform(-.5, .1), r.uniform(-.3, .3), a)
        st = [v(at + Vector((q * .012, 0, 0)), lin(PAL["leaf_dark"])) for q in (-1, 1)] + [v(c, lin(PAL["leaf"]))]; bm.faces.new(st)
        for k in range(6):
            b = math.tau * k / 6; e = [(0, 0), (.085, -.045), (.115, 0), (.085, .045)]
            bm.faces.new([v(c + (tilt @ Vector((x * math.cos(b) - y * math.sin(b), x * math.sin(b) + y * math.cos(b), .01))), lin("fffaf0")) for x, y in e])
        bm.faces.new([v(c + (tilt @ Vector((.04 * math.cos(math.tau * k / 6), .04 * math.sin(math.tau * k / 6), .03))), lin("f6bd2b")) for k in range(6)])
    o = obj(name, bm); m = material("M_Foliage"); m.use_backface_culling = False; o.data.materials.append(m); names.append(name)
blades("SM_Grass", 3, 11, .34, .20, "a9d04f"); blades("SM_Daisies", 5, 7, .24, .22, "93c24a", 5)
for i, n in enumerate(names): bpy.data.objects[n].location = (0, 0, 0)
export_each("assets/models/buildings", names)
for i, n in enumerate(names): bpy.data.objects[n].location = (i * 3.0, 0, 0)       # laid out in a row in the .blend for editing
save("art_src/buildings/yard_kit.blend")
