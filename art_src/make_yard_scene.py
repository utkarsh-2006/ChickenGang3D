"""Writes the FIRST version of scenes/barn_yard.tscn. After that, edit the scene in Godot; running this again overwrites your edits."""
import math, os, sys
OUT = os.path.join(os.path.dirname(__file__), "..", "scenes", "barn_yard.tscn")
if os.path.exists(OUT) and "--force" not in sys.argv: sys.exit("barn_yard.tscn exists; use --force to overwrite")
M = "res://assets/models/"
items = []   # name, model, x, y, z, yaw degrees, scale, collision box (w, h, d) and its local offset (x, z)
def add(name, model, x, z, yaw=0, y=0, s=1.0, box=None, off=(0, 0)): items.append((name, model, x, y, z, yaw, s, box, off))
add("Barn", "buildings/SM_Barn", 0, -12.8, box=(10, 5, 9), off=(0, -1))
add("Coop", "buildings/SM_Coop", -7.3, -7.6, 32, box=(2.9, 3, 2.3))
add("BarrelA", "buildings/SM_Barrel", -4.1, -8.55, 20, box=(.8, .95, .8)); add("BarrelB", "buildings/SM_Barrel", -4.95, -8.35, 80, box=(.8, .95, .8))
add("CrateA", "buildings/SM_Crate", -4.6, -7.65, 14, box=(.8, .75, .8))
add("BaleA", "buildings/SM_HayBale", 3.5, -8.5, 4, box=(1.3, .8, .9)); add("BaleB", "buildings/SM_HayBale", 4.75, -8.35, -12, box=(1.3, .8, .9)); add("BaleC", "buildings/SM_HayBale", 4.1, -8.45, 8, y=.76)
n = 0
def fence(x, z, yaw, count):
    global n
    for i in range(count):
        a = math.radians(yaw); add(f"Fence{n}", "buildings/SM_Fence_" + "AB"[n % 2], x + 2 * i * math.cos(a), z - 2 * i * math.sin(a), yaw); n += 1
    a = math.radians(yaw); items.append((f"FenceBody{n}", None, x + count * math.cos(a), 0, z - count * math.sin(a), yaw, 1, (2 * count + .2, .95, .3), (0, 0)))
fence(5.55, -4.7, 0, 2); fence(5.55, -10.7, -90, 3); fence(9.55, -10.7, -90, 3); fence(5.55, -10.7, 0, 2); add("PenPost", "buildings/SM_FencePost", 9.55, -4.7)
fence(-9.6, -10.6, 0, 2); add("BackPost", "buildings/SM_FencePost", -5.6, -10.6)
add("Trough", "buildings/SM_Trough", 6.8, -5.5, 6); add("PenBale", "buildings/SM_HayBale", 8.5, -9.6, 70)
add("Sheep", "characters/SK_Sheep", 7.7, -7.2, -38); add("Lamb", "characters/SK_Sheep", 6.7, -9.2, 50, s=.72)
items.append(("PenInside", None, 7.55, 0, -7.7, 0, 1, (3.8, .5, 5.8), (0, 0)))
models = sorted({i[1] for i in items if i[1]}); boxes = sorted({i[7] for i in items if i[7]})
L = [f'[gd_scene load_steps={len(models) + len(boxes) + 2} format=3]\n', '[ext_resource type="Script" path="res://scripts/barn_yard.gd" id="s"]']
L += [f'[ext_resource type="PackedScene" path="{M}{m}.glb" id="m{i}"]' for i, m in enumerate(models)] + [""]
for i, b in enumerate(boxes): L += [f'[sub_resource type="BoxShape3D" id="b{i}"]', f"size = Vector3({b[0]}, {b[1]}, {b[2]})\n"]
def xf(x, y, z, yaw=0, s=1): c, d = math.cos(math.radians(yaw)) * s, math.sin(math.radians(yaw)) * s; return f"transform = Transform3D({c:.5f}, 0, {d:.5f}, 0, {s}, 0, {-d:.5f}, 0, {c:.5f}, {x:.3f}, {y}, {z:.3f})"
L += ['[node name="BarnYard" type="Node3D"]', 'script = ExtResource("s")\n']
for name, model, x, y, z, yaw, s, box, off in items:
    if model: L += [f'[node name="{name}" parent="." instance=ExtResource("m{models.index(model)}")]', xf(x, y, z, yaw, s) + "\n"]
    if box:
        b = name if not model else name + "Body"
        L += [f'[node name="{b}" type="StaticBody3D" parent="."]', xf(x, 0, z, yaw) + "\n", f'[node name="Shape" type="CollisionShape3D" parent="{b}"]', xf(off[0], box[1] / 2, off[1]), f'shape = SubResource("b{boxes.index(box)}")\n']
open(OUT, "w", newline="\n").write("\n".join(L)); print("wrote", len(items), "items")
