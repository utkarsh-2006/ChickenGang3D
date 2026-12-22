extends CharacterBody3D
## Placeholder Hunter (GDD section 4): a clumsy farmer, funny not scary.
## patrol -> notice (1 s "!" warning) -> chase -> give up after 6 s.
## Fairness rule: the warning only starts when the player can see him. If he spots the chicken from outside
## the camera view he turns SUSPICIOUS and walks over; the HUD marker shows where he is coming from.
## Hiding patches break line of sight, and the Hunter cannot walk into them.
## A catch never ends the game: the chicken drops carried worms and gets dizzy.

signal state_changed(new_state: int)

enum State { PATROL, NOTICE, CHASE, GAVE_UP, LAUGH, SUSPICIOUS }

const PATROL_SPEED := 2.4
const SUSPICIOUS_SPEED := 3.4
const SUSPICIOUS_TIME := 5.0         # stops looking after this long
## Must stay > player SPEED_BASE (5.5) and < player SPEED_UPGRADED_MAX (7.5).
const CHASE_SPEED := 6.3
const VIEW_RANGE := 9.0              # how far it can first NOTICE the chicken
const VIEW_HALF_ANGLE := 1.22        # ~70 deg each side of facing
const CHASE_VIEW_RANGE := 14.0       # while chasing it tracks from further away
const NOTICE_TIME := 1.0             # the "!" warning, chicken can still run
const GIVE_UP_TIME := 6.0            # chase length before it gives up
const LOST_SIGHT_TIME := 1.5         # gives up early if it cannot see the chicken
const CATCH_DIST := 1.05
const GAVE_UP_PAUSE := 1.5
const LAUGH_TIME := 2.0
const NOTICE_COOLDOWN := 3.0         # breathing room after a chase before it can notice again
const TURN_SPEED := 8.0
const HEIGHT := 1.8
const ICON_HEIGHT := 2.7

var main
var player
var enabled := true
var catch_enabled := true            # QA / accessibility switch
var state := State.PATROL
var last_chase_duration := -1.0      # how long the last chase lasted (for QA)

var _t := 0.0
var _cooldown := 0.0
var _waypoint := Vector3.ZERO
var _wait := 0.5
var _stuck_t := 0.0
var _last_pos := Vector3.ZERO
var _last_seen := Vector3.ZERO
var _lost_t := 0.0
var _yaw := 0.0
var _moving := false
var _bob := 0.0
var _body: Node3D
var _icon: Label3D
var _icon_tween: Tween

func _ready() -> void:
	collision_layer = 2              # not seen by the chicken or worms (they mask layer 1)
	collision_mask = 3               # world (1) + hiding-patch blockers (2)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0  # the default (15 degrees) stops dead on a nearly head-on wall instead of sliding along it
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = HEIGHT
	cs.shape = cap
	cs.position.y = 0.06  # clear of the ground: scraping it used up the slide steps and could wedge the body at a corner
	add_child(cs)
	_build_visual()
	_waypoint = global_position
	_last_pos = global_position

# ---------------------------------------------------------------- visuals

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m

func _add_mesh(mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	# The defaults (64 segments, 32 rings) are far too fine for a figure this size on screen.
	if mesh is SphereMesh or mesh is CapsuleMesh:
		mesh.radial_segments = 20
		mesh.rings = 8
	elif mesh is CylinderMesh:
		mesh.radial_segments = 28
		mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position = pos
	_body.add_child(mi)
	return mi

func _build_visual() -> void:
	_body = Node3D.new()
	add_child(_body)
	var cap := CapsuleMesh.new()
	cap.radius = 0.45
	cap.height = HEIGHT
	_add_mesh(cap, Color("8a5a2b"), Vector3.ZERO)
	# Oversized goofy hat.
	var crown := CylinderMesh.new()
	crown.top_radius = 0.34
	crown.bottom_radius = 0.42
	crown.height = 0.6
	_add_mesh(crown, Color("e0a31e"), Vector3(0, 1.15, 0))
	var brim := CylinderMesh.new()
	brim.top_radius = 0.85
	brim.bottom_radius = 0.85
	brim.height = 0.07
	_add_mesh(brim, Color("e0a31e"), Vector3(0, 0.86, 0))
	# Face (front is +Z): eyes and a big red nose.
	for side in [-1.0, 1.0]:
		var eye := SphereMesh.new()
		eye.radius = 0.1
		eye.height = 0.2
		_add_mesh(eye, Color.WHITE, Vector3(0.17 * side, 0.5, 0.36))
		var pupil := SphereMesh.new()
		pupil.radius = 0.045
		pupil.height = 0.09
		_add_mesh(pupil, Color.BLACK, Vector3(0.17 * side, 0.5, 0.45))
	var nose := SphereMesh.new()
	nose.radius = 0.12
	nose.height = 0.24
	_add_mesh(nose, Color("e8452c"), Vector3(0, 0.3, 0.46))
	# Warning icon (billboard, always readable).
	_icon = Label3D.new()
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.no_depth_test = true
	_icon.shaded = false
	_icon.pixel_size = 0.012
	_icon.font_size = 110
	_icon.outline_size = 22
	_icon.outline_modulate = Color("5a1a00")
	_icon.position = Vector3(0, ICON_HEIGHT, 0)
	_icon.visible = false
	add_child(_icon)

func icon_visible() -> bool:
	return _icon.visible

func icon_text() -> String:
	return _icon.text if _icon.visible else ""

func _show_icon(text: String, color: Color, size: float) -> void:
	_icon.text = text
	_icon.modulate = color
	_icon.visible = true
	if _icon_tween != null and _icon_tween.is_valid():
		_icon_tween.kill()
	_icon.scale = Vector3.ZERO
	_icon_tween = create_tween()
	_icon_tween.tween_property(_icon, "scale", Vector3.ONE * size, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## The icon floats above his hat, but near the top of the screen it would be cut off: then it sits on his chest.
func _place_icon() -> void:
	var above := global_position + Vector3(0.0, ICON_HEIGHT + 0.6, 0.0)
	var cut: bool = main.camera.is_position_behind(above) or main.camera.unproject_position(above).y < 0.0
	_icon.position.y = 0.3 if cut else ICON_HEIGHT

func _hide_icon() -> void:
	if _icon_tween != null and _icon_tween.is_valid():
		_icon_tween.kill()
	_icon.visible = false

# ---------------------------------------------------------------- state machine

func _set_state(s: State) -> void:
	if state == State.CHASE and s != State.CHASE:
		last_chase_duration = _t
	state = s
	_t = 0.0
	match s:
		State.PATROL:
			_hide_icon()
		State.NOTICE:
			_show_icon("!", Color("ffd400"), 1.0)
		State.CHASE:
			_lost_t = 0.0
			_show_icon("!", Color("ff5a3c"), 0.65)
		State.GAVE_UP:
			_show_icon("?", Color("8fd3ff"), 0.9)
		State.LAUGH:
			_show_icon("Ha!", Color("ffd400"), 0.8)
		State.SUSPICIOUS:
			_lost_t = 0.0
			_show_icon("?", Color("8fd3ff"), 0.7)
	state_changed.emit(s)

## QA / scripted placement: put the Hunter somewhere, facing a point, calm and patrolling.
func teleport(pos: Vector3, look_at_pos: Vector3) -> void:
	global_position = Vector3(pos.x, HEIGHT * 0.5, pos.z)
	_yaw = atan2(look_at_pos.x - pos.x, look_at_pos.z - pos.z)
	_body.rotation.y = _yaw
	velocity = Vector3.ZERO
	_cooldown = 0.0
	_wait = 0.5
	_last_pos = global_position
	_set_state(State.PATROL)

func force_chase() -> void:
	_last_seen = player.global_position
	_set_state(State.CHASE)

func set_cooldown(seconds: float) -> void:
	_cooldown = seconds

func _physics_process(delta: float) -> void:
	if not enabled or player == null:
		velocity = Vector3.ZERO
		return
	_t += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_moving = false
	match state:
		State.PATROL:
			_do_patrol(delta)
		State.NOTICE:
			_do_notice(delta)
		State.CHASE:
			_do_chase(delta)
		State.GAVE_UP:
			_do_gave_up()
		State.LAUGH:
			_do_laugh()
		State.SUSPICIOUS:
			_do_suspicious(delta)
	_animate(delta)
	_place_icon()

func _do_patrol(delta: float) -> void:
	if _cooldown <= 0.0 and can_notice():
		_last_seen = player.global_position
		_set_state(State.NOTICE if main.is_on_screen(global_position) else State.SUSPICIOUS)
		return
	if _wait > 0.0:
		_wait -= delta
		_stand()
		return
	var to := _waypoint - global_position
	to.y = 0.0
	if to.length() < 0.8:
		_wait = randf_range(0.8, 2.0)
		_waypoint = main.random_patrol_point()
		_stand()
		return
	_walk(_waypoint, PATROL_SPEED, delta)
	_stuck_t += delta
	if _stuck_t >= 1.0:
		if global_position.distance_to(_last_pos) < 0.5:
			_waypoint = main.random_patrol_point()
		_last_pos = global_position
		_stuck_t = 0.0

## He is a threat the player should know about, even when he is off-screen.
func is_threat() -> bool:
	return enabled and (state == State.NOTICE or state == State.CHASE or state == State.SUSPICIOUS)

func _do_suspicious(delta: float) -> void:
	if can_notice():
		_last_seen = player.global_position
		_lost_t = 0.0
		if main.is_on_screen(global_position):
			_set_state(State.NOTICE)
			return
	else:
		_lost_t += delta
	if _t >= SUSPICIOUS_TIME or _lost_t >= LOST_SIGHT_TIME:
		_set_state(State.PATROL)
		_cooldown = 1.0
		return
	_walk(_last_seen, SUSPICIOUS_SPEED, delta)

func _do_notice(delta: float) -> void:
	_stand()
	_face(player.global_position, delta)
	if _t >= NOTICE_TIME:
		if player.is_catchable() and can_see_player(CHASE_VIEW_RANGE):
			_last_seen = player.global_position
			_set_state(State.CHASE)
		else:
			_set_state(State.PATROL)
			_cooldown = 1.0

func _do_chase(delta: float) -> void:
	var seen: bool = can_see_player(CHASE_VIEW_RANGE)
	if seen:
		_last_seen = player.global_position
		_lost_t = 0.0
	else:
		_lost_t += delta
	if _t >= GIVE_UP_TIME or _lost_t >= LOST_SIGHT_TIME or not player.is_catchable():
		_set_state(State.GAVE_UP)
		return
	if seen and catch_enabled and _flat_dist(player.global_position) < CATCH_DIST:
		if player.get_caught(global_position):
			_set_state(State.LAUGH)
			return
	_walk(_last_seen, CHASE_SPEED, delta)

func _do_gave_up() -> void:
	_stand()
	if _t >= GAVE_UP_PAUSE:
		_set_state(State.PATROL)
		_cooldown = NOTICE_COOLDOWN
		_wait = 0.3

func _do_laugh() -> void:
	_stand()
	if _t >= LAUGH_TIME:
		_set_state(State.PATROL)
		_cooldown = NOTICE_COOLDOWN
		_wait = 0.3

# ---------------------------------------------------------------- senses

func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()

## Can it first notice the chicken? Range + facing cone + not hidden + nothing solid in the way.
func can_notice() -> bool:
	if not player.is_catchable():
		return false
	if _flat_dist(player.global_position) > VIEW_RANGE:
		return false
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	if to.length() > 0.01:
		var fwd := Vector3(sin(_yaw), 0.0, cos(_yaw))
		if fwd.dot(to.normalized()) < cos(VIEW_HALF_ANGLE):
			return false
	return can_see_player(VIEW_RANGE)

## Line of sight: hiding patches AND solid world objects (barn, trees, rocks) block it.
func can_see_player(max_range: float) -> bool:
	var pp: Vector3 = player.global_position
	if _flat_dist(pp) > max_range:
		return false
	var a := Vector2(global_position.x, global_position.z)
	var b := Vector2(pp.x, pp.z)
	if main.is_hidden_from(a, b):
		return false
	return world_los(pp)

func world_los(target: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(
		Vector3(global_position.x, 1.0, global_position.z), Vector3(target.x, 1.0, target.z), 1,
		[get_rid(), player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ---------------------------------------------------------------- movement

func _stand() -> void:
	velocity = Vector3.ZERO

func _face(p: Vector3, delta: float) -> void:
	var d := p - global_position
	_yaw = lerp_angle(_yaw, atan2(d.x, d.z), 1.0 - exp(-TURN_SPEED * delta))
	_body.rotation.y = _yaw

func _walk(target: Vector3, speed: float, delta: float) -> void:
	var to := target - global_position
	to.y = 0.0
	var d := to.length()
	if d < 0.3:
		_stand()
		return
	var dir := to / d
	velocity = dir * speed
	_yaw = lerp_angle(_yaw, atan2(dir.x, dir.z), 1.0 - exp(-TURN_SPEED * delta))
	_body.rotation.y = _yaw
	move_and_slide()
	global_position.y = HEIGHT * 0.5
	_moving = true

func _animate(delta: float) -> void:
	# Goofy waddle while moving, little hop while laughing.
	if state == State.LAUGH:
		_body.position.y = absf(sin(_t * 12.0)) * 0.25
	elif _moving:
		_bob += delta * (14.0 if state == State.CHASE else 8.0)
		_body.position.y = absf(sin(_bob)) * 0.1
		_body.rotation.z = sin(_bob) * 0.08
	else:
		_body.position.y = lerpf(_body.position.y, 0.0, 0.3)
		_body.rotation.z = lerpf(_body.rotation.z, 0.0, 0.3)
