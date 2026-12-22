extends Area3D
## A friendly worm. Touch it with the chicken to collect it.

signal collected

var _t := 0.0
var _done := false
var _dropping := false
var _visual: Node3D
static var _body_mesh: ArrayMesh
static var _ring_mesh: TorusMesh

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.95
	cs.shape = sh
	cs.position.y = 0.4
	add_child(cs)

	_visual = Node3D.new()
	add_child(_visual)
	if _body_mesh == null:
		_build_meshes()
	var body := MeshInstance3D.new()
	body.mesh = _body_mesh
	_visual.add_child(body)
	# Glowing ring so worms stand out from the ground.
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.position.y = 0.04
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

	_t = randf() * TAU
	body_entered.connect(_on_body_entered)

## One body mesh and one ring mesh, shared by every worm. (Each worm used to own nine default
## primitives, about 37,900 triangles, for something roughly 80 pixels wide.)
static func _build_meshes() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ff7d96")
	mat.roughness = 0.4
	mat.emission_enabled = true
	mat.emission = Color("ff3d6a")
	mat.emission_energy_multiplier = 0.25
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color.BLACK
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var head_pos := Vector3.ZERO
	for i in 6:
		var f := float(i) / 5.0
		var pos := Vector3((f - 0.5) * 1.0, 0.3 + sin(f * PI) * 0.2, 0.0)
		if i == 0:
			head_pos = pos
		st.append_from(_ball(0.2 - 0.016 * float(i), 16, 8), 0, Transform3D(Basis.IDENTITY, pos))
	st.set_material(mat)
	var mesh := st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		st.append_from(_ball(0.045, 8, 4), 0, Transform3D(Basis.IDENTITY, head_pos + Vector3(-0.08, 0.1, 0.12 * side)))
	st.set_material(eye_mat)
	_body_mesh = st.commit(mesh)
	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.6
	_ring_mesh.outer_radius = 0.74
	_ring_mesh.rings = 32
	_ring_mesh.ring_segments = 6
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color(1.0, 0.95, 0.5)
	_ring_mesh.material = ring_mat

static func _ball(r: float, segments: int, rings: int) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = segments
	m.rings = rings
	return m

func _process(delta: float) -> void:
	_t += delta
	_visual.position.y = sin(_t * 3.0) * 0.08
	_visual.rotation.y += delta * 1.2

## Pops the worm from where it is to `target` in an arc; it can't be collected mid-air.
func drop_to(target: Vector3) -> void:
	_dropping = true
	set_deferred("monitoring", false)
	var from := position
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		position = from.lerp(target, t) + Vector3(0.0, sin(t * PI) * 1.6, 0.0), 0.0, 1.0, 0.55)
	tw.tween_callback(func() -> void:
		position = target
		_dropping = false
		set_deferred("monitoring", true))

func _on_body_entered(body: Node3D) -> void:
	if _done or _dropping or not body.is_in_group("player"):
		return
	_done = true
	set_deferred("monitoring", false)
	collected.emit()
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector3.ONE * 1.8, 0.12)
	tw.tween_property(_visual, "scale", Vector3.ZERO, 0.15)
	tw.tween_callback(queue_free)
