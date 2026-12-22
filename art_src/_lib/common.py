"""Shared helpers for the asset build scripts. Run with:  blender -b --python art_src/<folder>/build_<asset>.py
Blender axes: +Z up, the model faces -Y. The glTF exporter turns that into Godot's +Y up, facing +Z."""
import bpy, bmesh, math, os, random
from mathutils import Vector, Matrix, Euler, noise
from mathutils.bvhtree import BVHTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
# One palette for every asset (sRGB hex).
PAL = dict(wool="f6eedd", wool_dark="dccbb4", skin="6b5048", skin_light="8d6c60", hoof="3a2c2a", ear_in="d99a94",
    white="ffffff", black="17120f", barn="b8402f", barn_dark="8f2f26", trim="f2e8d5", roof="6d5a55", roof_light="85706a",
    wood="b98a57", wood_dark="8a6240", stone="a59c90", stone_dark="857c72", straw="e8c35a", metal="8b949c", inside="3b2a26",
    leaf="6fae3e", leaf_dark="4c8a36", water="59b6e0", glass="7fb0c4", rope="d8b98a", teal="4f9a94", teal_dark="3b7a76")

def lin(hexs):
    c = [int(hexs[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return Vector([x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c])

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(7)

def obj(name, bm):
    me = bpy.data.meshes.new(name)
    bm.normal_update(); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o

def active(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True); bpy.context.view_layer.objects.active = o

def modify(o, kind, **kw):
    active(o)
    m = o.modifiers.new(kind, kind)
    for k, v in kw.items(): setattr(m, k, v)
    bpy.ops.object.modifier_apply(modifier=m.name)
    return o

def join(objs, name):
    active(objs[0])
    for o in objs: o.select_set(True)
    bpy.ops.object.join()
    objs[0].name = name; objs[0].data.name = name
    return objs[0]

def ball(bm, at, size, sub=2, rot=(0, 0, 0)):
    size = (size,) * 3 if isinstance(size, (int, float)) else size
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1))
    return bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0, matrix=m)["verts"]

def loft(bm, rings, seg=14):
    """rings: (centre, half width, half height[, squareness]). Closed tube through them, always facing outward."""
    made = []
    for i, r in enumerate(rings):
        c = Vector(r[0]); a = Vector(rings[max(i - 1, 0)][0]); b = Vector(rings[min(i + 1, len(rings) - 1)][0])
        t = (b - a).normalized(); side = Vector((1, 0, 0)); side = (side - t * side.dot(t)).normalized(); up = side.cross(t)
        p = 2 / (r[3] if len(r) > 3 else 2.0); loop = []
        for k in range(seg):
            ang = math.tau * k / seg; x, y = math.cos(ang), math.sin(ang)
            loop.append(bm.verts.new(c + side * (math.copysign(abs(x) ** p, x) * r[1]) + up * (math.copysign(abs(y) ** p, y) * r[2])))
        made.append(loop)
    faces = []
    for a, b in zip(made, made[1:]):
        for k in range(seg): faces.append(bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k])))
    faces += [bm.faces.new(made[0][::-1]), bm.faces.new(made[-1])]
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return [v for l in made for v in l]

def fuse(o, voxel, smooth, tris):
    """Merge overlapping shapes into ONE continuous skin, soften the joins, then reduce to a triangle budget."""
    modify(o, "REMESH", mode="VOXEL", voxel_size=voxel)
    if smooth: modify(o, "SMOOTH", factor=0.5, iterations=smooth)
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    modify(o, "DECIMATE", ratio=min(1.0, tris / n))
    return o

def paint(o, fn, ao=0.55, dist=0.5, ground=True, rays=40, others=()):
    """Vertex colours = fn(position, normal) -> linear colour, darkened by baked ambient occlusion."""
    me = o.data; dg = bpy.context.evaluated_depsgraph_get(); trees = [BVHTree.FromObject(x, dg) for x in (o, *others)]
    rnd = random.Random(3); dirs = []
    for i in range(rays):
        z = 1 - (i + 0.5) / rays; r = math.sqrt(1 - z * z); a = i * 2.39996; dirs.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    if "Col" not in me.color_attributes: me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    col = me.color_attributes["Col"]
    for v in me.vertices:
        n = v.normal; q = Vector((0, 0, 1)).rotation_difference(n); hit = 0.0; start = v.co + n * 0.012
        for d in dirs:
            w = q @ d; best = dist
            for t in trees:
                h = t.ray_cast(start, w, dist)
                if h[0] is not None: best = min(best, h[3])
            if ground and w.z < 0 and start.z / -w.z < best: best = start.z / -w.z
            hit += 1 - best / dist
        k = 1 - ao * min(1.0, 1.6 * hit / rays); c = Vector(fn(v.co, n))
        warm = Vector((k ** 0.85, k, k ** 1.05))
        col.data[v.index].color = (*[min(1, max(0, a * b)) for a, b in zip(c, warm)], 1)

def flat_part(o, hexs):
    me = o.data; a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); c = lin(hexs)
    for d in a.data: d.color = (*c, 1)

def material(name="M_Painted", rough=0.85, spec=0.25):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    a = nt.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Col"; nt.links.new(a.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough; b.inputs["Specular IOR Level"].default_value = spec
    return m

def smooth(o, angle=None):
    active(o)
    if angle is None: bpy.ops.object.shade_smooth()
    else: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))
    if angle is not None:
        for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)

def tris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)

def finish(blend, glb, anim=False):
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, blend), check_existing=False)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, glb), export_format="GLB", export_yup=True, export_apply=not anim,
        export_animations=anim, export_animation_mode="ACTIONS", export_force_sampling=True, export_skins=anim, export_morph=False,
        export_vertex_color="MATERIAL", export_cameras=False, export_lights=False, export_extras=False)
    for o in bpy.data.objects:
        if o.type == "MESH":
            lo = [min((o.matrix_world @ v.co)[i] for v in o.data.vertices) for i in range(3)]; hi = [max((o.matrix_world @ v.co)[i] for v in o.data.vertices) for i in range(3)]
            print("ASSET", o.name, "tris", tris(o), "size", [round(b - a, 2) for a, b in zip(lo, hi)], "min", [round(a, 2) for a in lo], "loose faces", sum(p.area < 1e-9 for p in o.data.polygons))

class Kit:
    """Builds one mesh out of chamfered boards and blocks, each with its own colour. Used for everything carpentered."""
    def __init__(self, seed=1):
        self.bm = bmesh.new(); self.col = self.bm.verts.layers.float_color.new("Col"); self.r = random.Random(seed)
    def _paint(self, verts, hexs, vary):
        k = 1 + self.r.uniform(-vary, vary); c = lin(hexs) * k
        for v in verts: v[self.col] = (*[min(1, x) for x in c], 1)
    def add(self, verts, hexs, vary=.0): self._paint(verts, hexs, vary)
    def poly(self, pts, hexs, faces, m=Matrix(), vary=0.0):
        vs = [self.bm.verts.new(m @ Vector(p)) for p in pts]
        for f in faces: self.bm.faces.new([vs[i] for i in f])
        self._paint(vs, hexs, vary); return vs
    def box(self, at, size, hexs, rot=(0, 0, 0), bevel=.03, vary=.08, wonk=0.0):
        """Fully chamfered block: 44 triangles."""
        x, y, z = (s / 2 for s in size); b = min(bevel, x * .8, y * .8, z * .8); pts = []; idx = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for ax in range(3):
                        idx[(sx, sy, sz, ax)] = len(pts)
                        q = [sx * (x - b), sy * (y - b), sz * (z - b)]; q[ax] = (sx * x, sy * y, sz * z)[ax]; pts.append(q)
        F = []
        for ax in range(3):
            u, w = (ax + 1) % 3, (ax + 2) % 3
            for s in (-1, 1):
                def c(a, d):
                    k = [0, 0, 0]; k[ax], k[u], k[w] = s, a, d; return tuple(k)
                f = [idx[(*c(-1, -1), ax)], idx[(*c(1, -1), ax)], idx[(*c(1, 1), ax)], idx[(*c(-1, 1), ax)]]; F.append(f if s > 0 else f[::-1])
        for ax in range(3):
            u, w = (ax + 1) % 3, (ax + 2) % 3
            for su in (-1, 1):
                for sw in (-1, 1):
                    def c(a):
                        k = [0, 0, 0]; k[ax], k[u], k[w] = a, su, sw; return tuple(k)
                    f = [idx[(*c(-1), u)], idx[(*c(1), u)], idx[(*c(1), w)], idx[(*c(-1), w)]]; F.append(f if su * sw < 0 else f[::-1])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    f = [idx[(sx, sy, sz, a)] for a in range(3)]; F.append(f if sx * sy * sz > 0 else f[::-1])
        e = Euler([a + self.r.uniform(-wonk, wonk) for a in rot]); return self.poly(pts, hexs, F, Matrix.Translation(at) @ e.to_matrix().to_4x4(), vary)
    def plank(self, m, w, h, t, hexs, bevel=.03, vary=.08):
        """Board seen from one side only (18 triangles). Local: x = width, z = height from 0, front faces -y."""
        b = bevel; a = w / 2
        pts = [(-a, 0, 0), (a, 0, 0), (a, 0, h), (-a, 0, h), (-a, -t + b, 0), (a, -t + b, 0), (a, -t + b, h), (-a, -t + b, h), (-a + b, -t, b), (a - b, -t, b), (a - b, -t, h - b), (-a + b, -t, h - b)]
        return self.poly(pts, hexs, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 9, 8), (5, 6, 10, 9), (6, 7, 11, 10), (7, 4, 8, 11), (8, 9, 10, 11)], m, vary)
    def done(self, name, ao=.6, dist=.8, ground=True, smooth_angle=None):
        bmesh.ops.recalc_face_normals(self.bm, faces=[f for f in self.bm.faces if False])
        o = obj(name, self.bm); a = o.data.color_attributes["Col"]; base = [Vector(d.color[:3]) for d in a.data]; it = iter(base)
        paint(o, lambda p, n: next(it), ao, dist, ground); o.data.materials.append(material())
        if smooth_angle: smooth(o, smooth_angle)
        return o

def export_each(folder, names):
    for n in names:
        o = bpy.data.objects[n]; active(o)
        bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, folder, n + ".glb"), export_format="GLB", use_selection=True, export_yup=True, export_apply=True,
            export_animations=False, export_vertex_color="MATERIAL", export_extras=False)
        d = o.dimensions; print("ASSET", n, "tris", tris(o), "size", [round(x, 2) for x in d])
def save(blend): bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, blend), check_existing=False)
