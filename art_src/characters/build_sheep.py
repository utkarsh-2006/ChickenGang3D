import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "_lib"))
from common import *

reset()
R = random.Random(11)
# ------------------------------------------------ fleece: big soft tufts over a chunky body, fused into one surface
bm = bmesh.new()
C, S = Vector((0, 0.06, 0.74)), Vector((0.36, 0.50, 0.32))
ball(bm, C, S, 3)
n = 62
for i in range(n):
    z = 1 - 2 * (i + 0.5) / n; r = math.sqrt(1 - z * z); a = i * 2.39996
    d = Vector((r * math.cos(a), r * math.sin(a), z))
    if d.z < -0.55: continue
    p = C + Vector([d[k] * S[k] for k in range(3)]) * 1.0
    s = R.uniform(0.115, 0.155) * (1.0 if d.z > -0.2 else 0.8)
    ball(bm, p, (s, s, s * 0.95), 2)
for x, y, z, s in ((0, -.47, .90, .2), (.13, -.45, .82, .16), (-.13, -.45, .82, .16), (0, -.44, .74, .17), (0, -.36, 1.0, .17)): ball(bm, (x, y, z), s, 2)      # ruff
for x, y, z, s in ((0, .60, .84, .10), (0, .68, .78, .085), (0, .72, .70, .065)): ball(bm, (x, y, z), s, 2)                                                       # tail
for x, y, z, s in ((0, -.60, 1.20, .12), (.09, -.57, 1.17, .095), (-.09, -.57, 1.17, .095), (0, -.69, 1.165, .085), (.065, -.67, 1.155, .07), (-.065, -.67, 1.155, .07), (0, -.5, 1.13, .12)): ball(bm, (x, y, z), s, 2)  # topknot
wool = fuse(obj("wool", bm), 0.026, 1, 2500)

# ------------------------------------------------ skin: head, neck and legs, also fused into one surface
bm = bmesh.new()
loft(bm, [((0, -.30, .84), .15, .15), ((0, -.46, .98), .14, .14), ((0, -.56, 1.07), .135, .13)], 16)
loft(bm, [((0, -.47, 1.09), .07, .07), ((0, -.52, 1.09), .135, .125), ((0, -.60, 1.075), .158, .142), ((0, -.69, 1.035), .148, .130), ((0, -.78, .98), .118, .106),
          ((0, -.86, .93), .102, .092, 2.4), ((0, -.92, .895), .092, .078, 2.4), ((0, -.955, .875), .052, .042)], 18)
for s in (-1, 1):
    ball(bm, (s * .085, -.70, .985), (.07, .10, .065), 2)                                          # cheeks
    for y, back in ((-.24, 0), (.36, 1)):
        x = s * .185
        loft(bm, [((x, y + .02 * back, .60), .115, .13), ((x, y + .05 * back, .44), .088, .098), ((x, y + .055 * back, .30), .062, .066), ((x, y + .02 * back, .17), .056, .058),
                  ((x, y, .085), .058, .062), ((x, y - .008, .055), .075, .085), ((x, y - .012, .0), .083, .098)], 12)
skin = fuse(obj("skin", bm), 0.017, 3, 2100)

# ------------------------------------------------ ears: cupped leaves, held out and a little down
def ear(s):
    bm = bmesh.new(); rows = []
    prof = [(0, .030), (.05, .060), (.12, .074), (.19, .060), (.245, .028)]
    for d, w in prof:
        row = []
        for k in range(5):
            t = k / 4 * 2 - 1
            p = Vector((d, t * w, -.35 * d * d / .245 + (abs(t) ** 2) * w * .45))
            row.append(bm.verts.new(p))
        rows.append(row)
    f = [bm.faces.new((a[k], b[k], b[k + 1], a[k + 1])) for a, b in zip(rows, rows[1:]) for k in range(4)]
    geo = bmesh.ops.solidify(bm, geom=f, thickness=-.022)
    m = Matrix.Translation((s * .125, -.565, 1.115)) @ Euler((math.radians(25), math.radians(10), 0)).to_matrix().to_4x4()
    if s < 0: m = Matrix.Diagonal((-1, 1, 1, 1)) @ Matrix.Translation((.125, -.565, 1.115)) @ Euler((math.radians(25), math.radians(10), 0)).to_matrix().to_4x4()
    bm.transform(m); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj("ear", bm)
ears = [ear(1), ear(-1)]

# ------------------------------------------------ eyes, set into the face, looking forward and slightly up
def eye(s, size, out, hexs, dx=0, dz=0):
    bm = bmesh.new(); ball(bm, (0, 0, 0), size, 2)
    m = Matrix.Translation((s * .118 + dx, -.725, 1.065 + dz)) @ Euler((math.radians(-18), 0, s * math.radians(38))).to_matrix().to_4x4() @ Matrix.Translation((0, -out, 0))
    bm.transform(m); o = obj("eye", bm); flat_part(o, hexs); return o
eyes = []
for s in (-1, 1):
    eyes += [eye(s, (.056, .032, .066), 0, PAL["white"]), eye(s, (.036, .017, .046), .022, PAL["black"], -s * .004), eye(s, (.010, .006, .012), .036, PAL["white"], -.008, .016)]

# The gameplay camera is far away: a head 22% larger than life keeps the face readable.
PIVOT = Vector((0, -.52, 1.06))
def big(p):
    p = Vector(p); w = max(0, min(1, (-p.y - .50) / .10)) * max(0, min(1, (p.z - .72) / .10))
    return p + (p - PIVOT) * .22 * w
for o in [wool, skin, *ears, *eyes]:
    for v in o.data.vertices: v.co = big(v.co)
    o.data.update()

# ------------------------------------------------ colour with baked contact shading
W, WD, SK, SL, HO, EI, BK = (lin(PAL[k]) for k in ("wool", "wool_dark", "skin", "skin_light", "hoof", "ear_in", "black"))
def wool_col(p, n):
    k = max(0.0, min(1.0, (p.z - .42) / .45)); return WD.lerp(W, k)
def skin_col(p, n):
    c = SK.lerp(SL, max(0, min(1, (-p.y - .80) / .12)) if p.z > .7 else 0)
    if p.z < .075: c = HO
    if p.y < -.915 and p.z > .84:
        for s in (-1, 1):
            if (p - big((s * .037, -.945, .905))).length < .027: c = BK                  # nostrils
    return c
def ear_col(p, n): return EI if n.z > .15 and n.y < .35 else SK
paint(wool, wool_col, .62, .35, others=(skin,)); paint(skin, skin_col, .55, .3, others=(wool,))
for e in ears: paint(e, ear_col, .3, .2, False)

parts = {"wool": wool, "skin": skin, "ear": None}
groups = []
for o, tag in [(wool, "wool"), (skin, "skin"), (ears[0], "earL"), (ears[1], "earR")] + [(e, "head") for e in eyes]:
    g = o.vertex_groups.new(name="_" + tag); g.add(range(len(o.data.vertices)), 1, "ADD")
sheep = join([wool, skin, *ears, *eyes], "Sheep")
sheep.data.materials.clear(); sheep.data.materials.append(material()); smooth(sheep)
tag = {g.index: g.name[1:] for g in sheep.vertex_groups}
part = [tag[v.groups[0].group] for v in sheep.data.vertices]
sheep.vertex_groups.clear()

# ------------------------------------------------ skeleton
BONES = {"DEF-root": ((0, 0, 0), (0, 0, .2), None), "DEF-body": ((0, .5, .74), (0, -.2, .78), "DEF-root"), "DEF-neck": ((0, -.30, .82), (0, -.54, 1.06), "DEF-body"),
    "DEF-head": ((0, -.54, 1.06), (0, -.95, .88), "DEF-neck"), "DEF-ear.L": ((.12, -.565, 1.115), (.36, -.565, 1.05), "DEF-head"), "DEF-ear.R": ((-.12, -.565, 1.115), (-.36, -.565, 1.05), "DEF-head"),
    "DEF-tail": ((0, .54, .86), (0, .73, .70), "DEF-body")}
for s, l in ((1, "L"), (-1, "R")):
    for y, f in ((-.24, "front"), (.36, "back")):
        b = .05 if f == "back" else 0
        BONES[f"DEF-{f}_upper.{l}"] = ((s * .185, y, .62), (s * .185, y + b, .32), "DEF-body")
        BONES[f"DEF-{f}_lower.{l}"] = ((s * .185, y + b, .32), (s * .185, y, .02), f"DEF-{f}_upper.{l}")
arm = bpy.data.armatures.new("SheepRig"); rig = bpy.data.objects.new("SheepRig", arm); bpy.context.scene.collection.objects.link(rig)
active(rig); bpy.ops.object.mode_set(mode="EDIT")
for k, (h, t, p) in BONES.items():
    b = arm.edit_bones.new(k); b.head, b.tail = big(h), big(t)
    if p: b.parent = arm.edit_bones[p]
bpy.ops.object.mode_set(mode="OBJECT")

def seg(p, a, b):
    a, b = Vector(a), Vector(b); d = b - a; t = max(0, min(1, (p - a).dot(d) / d.length_squared)); return (p - a - d * t).length
def weights(p, tag):
    if tag == "head": return {"DEF-head": 1}
    if tag[:3] == "ear":
        k = min(1, max(0, (abs(p.x) - .10) / .06)); return {"DEF-ear." + tag[3]: k, "DEF-head": 1 - k}
    head = min(1, max(0, (-p.y - .46) / .12)) * min(1, max(0, (p.z - .82) / .12))              # smooth neck -> head
    neck = min(1, max(0, (-p.y - .24) / .20)) * min(1, max(0, (p.z - .66) / .16))
    if tag == "wool":
        tail = min(1, max(0, (p.y - .54) / .10)) if abs(p.x) < .13 else 0
        w = {"DEF-head": head, "DEF-neck": neck * (1 - head), "DEF-tail": tail}
        w["DEF-body"] = max(0, 1 - sum(w.values())); return w
    if p.z > .70 or (p.y < -.42 and p.z > .5): return {"DEF-head": head, "DEF-neck": max(neck, .3) * (1 - head), "DEF-body": (1 - max(neck, .3)) * (1 - head)}
    l = "L" if p.x > 0 else "R"; f = "front" if p.y < .06 else "back"
    low = min(1, max(0, (.37 - p.z) / .10)); body = min(1, max(0, (p.z - .50) / .16))
    return {f"DEF-{f}_lower.{l}": low, f"DEF-{f}_upper.{l}": (1 - low) * (1 - body), "DEF-body": body}
gs = {k: sheep.vertex_groups.new(name=k) for k in BONES}
for v in sheep.data.vertices:
    w = weights(v.co, part[v.index]); t = sum(w.values())
    for k, x in w.items():
        if x > .001: gs[k].add([v.index], x / t, "REPLACE")
sheep.parent = rig; m = sheep.modifiers.new("Armature", "ARMATURE"); m.object = rig

# ------------------------------------------------ animation. Angles are in world axes: x = nod, y = roll, z = turn (degrees)
bpy.context.scene.render.fps = 30
for pb in rig.pose.bones: pb.rotation_mode = "QUATERNION"
def key(frame, bone, x=0, y=0, z=0, loc=None):
    pb = rig.pose.bones["DEF-" + bone]; rest = pb.bone.matrix_local.to_quaternion()
    q = rest.inverted() @ Euler([math.radians(a) for a in (x, y, z)]).to_quaternion() @ rest
    pb.rotation_quaternion = q; pb.keyframe_insert("rotation_quaternion", frame=frame)
    if loc is not None: pb.location = rest.inverted() @ Vector(loc); pb.keyframe_insert("location", frame=frame)
def clip(name, last, tracks):
    act = bpy.data.actions.new(name); act.use_fake_user = True
    rig.animation_data_create(); rig.animation_data.action = act
    for pb in rig.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
    for b in BONES:
        b = b[4:]; ks = tracks.get(b, [(1, {})])
        for f, kw in ks: key(f, b, **kw)
        if ks[-1][0] != last: key(last, b, **ks[0][1])
    act.use_frame_range = True; act.frame_start, act.frame_end = 1, last
def ear_flick(at, s): return [(1, {}), (at, {}), (at + 3, dict(y=s * 28, z=s * 14)), (at + 6, dict(y=-s * 8)), (at + 9, dict(y=s * 16)), (at + 13, {})]
clip("idle", 121, {
    "body": [(1, dict(loc=(0, 0, 0))), (31, dict(loc=(0, 0, .012))), (61, dict(loc=(0, 0, 0))), (91, dict(loc=(0, 0, .012)))],
    "neck": [(1, {}), (30, dict(x=-3)), (62, dict(x=2, z=5)), (95, dict(z=-6))],
    "head": [(1, {}), (22, {}), (34, dict(z=26, y=6)), (58, dict(z=24, y=5)), (72, dict(z=-20, y=-5)), (98, dict(z=-18, y=-4)), (110, {})],
    "ear.L": ear_flick(40, 1), "ear.R": ear_flick(80, -1),
    "tail": [(1, {}), (50, {}), (54, dict(z=24)), (58, dict(z=-24)), (62, dict(z=20)), (66, dict(z=-14)), (71, {})]})
chew = [(f, dict(x=26 + (7 if i % 2 else 0), z=(-10 if f < 100 else 11), y=(3 if i % 2 else -3))) for i, f in enumerate(range(28, 158, 8)) if not 94 < f < 106]
clip("graze", 181, {
    "body": [(1, dict(loc=(0, 0, 0))), (24, dict(x=5, loc=(0, -.02, -.03))), (100, dict(x=5.5, loc=(0, -.03, -.035))), (156, dict(x=5, loc=(0, -.02, -.03))), (172, dict(loc=(0, 0, 0)))],
    "neck": [(1, {}), (8, dict(x=-4)), (26, dict(x=72)), (92, dict(x=70, z=-7)), (108, dict(x=71, z=8)), (154, dict(x=72, z=8)), (173, {})],
    "head": [(1, {}), (8, dict(x=-3)), *chew, (173, dict(x=-2))],
    "front_upper.L": [(1, {}), (26, dict(x=-9)), (154, dict(x=-9)), (173, {})], "front_lower.L": [(1, {}), (26, dict(x=4)), (154, dict(x=4)), (173, {})],
    "front_upper.R": [(1, {}), (26, dict(x=4)), (154, dict(x=4)), (173, {})], "front_lower.R": [(1, {}), (26, dict(x=-9)), (154, dict(x=-9)), (173, {})],
    "back_upper.L": [(1, {}), (26, dict(x=-5)), (154, dict(x=-5)), (173, {})], "back_upper.R": [(1, {}), (26, dict(x=-5)), (154, dict(x=-5)), (173, {})],
    "ear.L": ear_flick(66, 1), "ear.R": ear_flick(128, -1),
    "tail": [(1, {}), (80, {}), (84, dict(z=26)), (88, dict(z=-26)), (92, dict(z=22)), (96, dict(z=-16)), (102, {})]})
rig.animation_data.action = bpy.data.actions["idle"]
finish("art_src/characters/sheep.blend", "assets/models/characters/SK_Sheep.glb", anim=True)
print("ACTIONS", [a.name for a in bpy.data.actions])
