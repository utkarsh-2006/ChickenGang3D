extends CharacterBody3D
## The chicken. Touch and hold anywhere: the chicken runs toward your finger.

signal caught(from_pos: Vector3)

const SPEED_BASE := 5.5
const SPEED_UPGRADED_MAX := 7.5  # top speed with all speed upgrades (GDD 3); the Hunter chases slower than this
const STUN_TIME := 2.2
const INVULN_TIME := 2.0
const SLIDE_SPEED := 4.0
const TURN_SPEED := 12.0
const STOP_DIST := 0.4
const BODY_HEIGHT := 0.9
const TARGET_HEIGHT := 1.4  # visual height of the chicken in metres (auto-fitted)
const MODEL_PATH := "res://assets/chicken/chickensoft_mascot.glb"
const MODEL_YAW_OFFSET := 0.0  # change to PI if the chicken runs backwards

var camera: Camera3D
var touching := false
var _touch_index := -1
var _touch_pos := Vector2.ZERO
var _anim: AnimationPlayer
var _model: Node3D
var _current_anim := ""
var speed_bonus := 0.0       # filled by upgrades later (M4)
var stunned := false
var _stun_t := 0.0
var _invuln_t := 0.0
var _slide_dir := Vector3.ZERO
var _stars: Node3D

func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0  # the default (15 degrees) stops dead on a nearly head-on wall instead of sliding along it
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = BODY_HEIGHT
	cs.shape = cap
	cs.position.y = 0.06  # clear of the ground: scraping it used up the slide steps and could wedge the body at a corner
	add_child(cs)
	_load_model()
	_build_stars()
	_play("idle")

func speed() -> float:
	return minf(SPEED_BASE + speed_bonus, SPEED_UPGRADED_MAX)

func is_catchable() -> bool:
	return not stunned and _invuln_t <= 0.0

func _build_stars() -> void:
	_stars = Node3D.new()
	_stars.visible = false
	_stars.position.y = 1.0
	add_child(_stars)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffe14a")
	for i in 3:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.18
		sm.radial_segments = 10
		sm.rings = 5
		m.mesh = sm
		m.material_override = mat
		var a := TAU * float(i) / 3.0
		m.position = Vector3(cos(a) * 0.5, 0.0, sin(a) * 0.5)
		_stars.add_child(m)

## Called by the Hunter. Returns true if the catch happened.
## No game over: the chicken just slides on its butt, dizzy, and Main drops the carried worms.
func get_caught(from_pos: Vector3) -> bool:
	if not is_catchable():
		return false
	stunned = true
	_stun_t = STUN_TIME
	# The touch is deliberately NOT released here: a finger that stays down must steer again after the dizzy spell.
	var away := global_position - from_pos
	away.y = 0.0
	_slide_dir = away.normalized() if away.length() > 0.01 else Vector3.BACK
	_model.rotation.y = atan2(-_slide_dir.x, -_slide_dir.z)  # slide facing the Hunter
	_stars.visible = true
	_current_anim = ""
	_play("butt_slide")
	caught.emit(from_pos)
	return true

## How far the dizzy slide will carry the chicken (speed fades evenly to zero).
func slide_vector() -> Vector3:
	return _slide_dir * SLIDE_SPEED * STUN_TIME * 0.5

func _load_model() -> void:
	_model = Node3D.new()
	add_child(_model)
	var scene := load(MODEL_PATH) as PackedScene
	if scene == null:
		push_warning("Chicken model not found, using placeholder sphere.")
		var mi := MeshInstance3D.new()
		mi.mesh = SphereMesh.new()
		_model.add_child(mi)
		return
	var inst := scene.instantiate() as Node3D
	_model.add_child(inst)

	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/chicken/chicken.gdshader") as Shader
	var mesh_inst := _find_mesh(inst)
	if mesh_inst != null:
		mesh_inst.material_override = mat
		var t: Transform3D = inst.global_transform.affine_inverse() * mesh_inst.global_transform
		var box: AABB = t * mesh_inst.get_aabb()
		if box.size.y > 0.001:
			var s := TARGET_HEIGHT / box.size.y
			inst.scale = Vector3.ONE * s
			inst.position.y = -BODY_HEIGHT * 0.5 - box.position.y * s

	var players := inst.find_children("*", "AnimationPlayer", true, false)
	if players.size() > 0:
		_anim = players[0] as AnimationPlayer
		for n in ["idle", "run", "walk", "butt_slide"]:
			if _anim.has_animation(n):
				_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR

func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n as MeshInstance3D
	var found := n.find_children("*", "MeshInstance3D", true, false)
	if found.size() > 0:
		return found[0] as MeshInstance3D
	return null

func _play(anim_name: String) -> void:
	if _anim != null and anim_name != _current_anim and _anim.has_animation(anim_name):
		_anim.play(anim_name, 0.15)
		_current_anim = anim_name

func release() -> void:
	touching = false
	_touch_index = -1

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			touching = true
			_touch_pos = event.position
		elif not event.pressed and event.index == _touch_index:
			release()
	elif event is InputEventScreenDrag:
		# A drag means that finger is down. Pick it up again if its press was forgotten (e.g. by a pause).
		if _touch_index == -1:
			_touch_index = event.index
			touching = true
		if event.index == _touch_index:
			_touch_pos = event.position

## The finger can lift while the window is in the background, where the event never reaches us.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		release()

func _ground_point(screen_pos: Vector2) -> Variant:
	var o := camera.project_ray_origin(screen_pos)
	var d := camera.project_ray_normal(screen_pos)
	return Plane(Vector3.UP, 0.0).intersects_ray(o, d)

func _physics_process(delta: float) -> void:
	if _invuln_t > 0.0:
		_invuln_t -= delta
		_model.visible = _invuln_t <= 0.0 or int(_invuln_t * 10.0) % 2 == 0  # blink while safe
	if stunned:
		_stun_t -= delta
		velocity = _slide_dir * SLIDE_SPEED * clampf(_stun_t / STUN_TIME, 0.0, 1.0)
		_stars.rotation.y += delta * 6.0
		move_and_slide()
		global_position.y = BODY_HEIGHT * 0.5
		if _stun_t <= 0.0:
			stunned = false
			_stars.visible = false
			_invuln_t = INVULN_TIME
			_current_anim = ""
			_play("idle")
		return
	var dir := Vector3.ZERO
	var speed_scale := 1.0
	if touching and camera != null:
		var target: Variant = _ground_point(_touch_pos)
		if target != null:
			var to: Vector3 = (target as Vector3) - global_position
			to.y = 0.0
			var dist := to.length()
			if dist > STOP_DIST:
				dir = to / dist
				speed_scale = clampf(dist / 1.5, 0.4, 1.0)
	if dir != Vector3.ZERO:
		velocity = dir * speed() * speed_scale
		var want := atan2(dir.x, dir.z) + MODEL_YAW_OFFSET
		_model.rotation.y = lerp_angle(_model.rotation.y, want, 1.0 - exp(-TURN_SPEED * delta))
		_play("run")
	else:
		velocity = Vector3.ZERO
		_play("idle")
	move_and_slide()
	global_position.y = BODY_HEIGHT * 0.5
