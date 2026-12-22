extends Node3D
## The dressed barn yard. Move things in scenes/barn_yard.tscn: every StaticBody3D child is solid,
## and worms, scenery and patrol points keep out of its box automatically.

const FOLIAGE := preload("res://assets/materials/foliage.gdshader")
const GRASS := preload("res://assets/models/buildings/SM_Grass.glb")
const DAISIES := preload("res://assets/models/buildings/SM_Daisies.glb")

var solids: Array[Rect2] = []

func _ready() -> void:
	for body in find_children("*", "StaticBody3D", true, false):
		for cs in body.get_children():
			if cs is CollisionShape3D and cs.shape is BoxShape3D:
				var half: Vector3 = cs.shape.size * 0.5
				var t: Transform3D = global_transform.affine_inverse() * cs.global_transform
				var ext := Vector2(absf(t.basis.x.x) * half.x + absf(t.basis.z.x) * half.z, absf(t.basis.x.z) * half.x + absf(t.basis.z.z) * half.z)
				solids.append(Rect2(Vector2(t.origin.x, t.origin.z) - ext, ext * 2.0))
	for ap: AnimationPlayer in find_children("*", "AnimationPlayer", true, false):
		if ap.has_animation("graze"):
			ap.animation_finished.connect(func(_n: StringName) -> void: _next_clip(ap))
			ap.play("graze")
			ap.seek(randf_range(0.0, 5.0))

## Mostly grazing, sometimes a look around, so two sheep never move in step.
func _next_clip(ap: AnimationPlayer) -> void:
	ap.play("graze" if randf() < 0.65 else "idle", 0.35, randf_range(0.9, 1.1))

func blocks(p: Vector2, margin: float) -> bool:
	for r in solids:
		if r.grow(margin).has_point(p):
			return true
	return false

## Grass and flowers over the whole farm. `free` says whether a plant may stand at a point; `edge` how
## strongly it is wanted there (0..1), so plants gather along walls and fences and leave running lanes open.
func plant(half: Vector2, free: Callable, edge: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	_scatter(GRASS, 620, rng, half, free, edge, 0.85, 1.5)
	_scatter(DAISIES, 70, rng, half, free, edge, 0.85, 1.25)

func _scatter(scene: PackedScene, count: int, rng: RandomNumberGenerator, half: Vector2, free: Callable, edge: Callable, lo: float, hi: float) -> void:
	var source := scene.instantiate()
	var mesh: Mesh = (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	source.free()
	var mat := ShaderMaterial.new()
	mat.shader = FOLIAGE
	# Six tiles instead of one big batch, so plants outside the view are skipped.
	var tiles := {}
	var made := 0
	for i in count * 30:
		if made >= count:
			break
		var p := Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
		if not free.call(p) or rng.randf() > lerpf(0.10, 1.0, edge.call(p)):
			continue
		var key := Vector2i(floori((p.x + half.x) / (half.x * 2.0) * 3.0), 0 if p.y < 0.0 else 1)
		if not tiles.has(key):
			tiles[key] = []
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(lo, hi))
		tiles[key].append(Transform3D(basis, Vector3(p.x, 0.0, p.y)))
		made += 1
	for key in tiles:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = tiles[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, tiles[key][i])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = mat
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)
