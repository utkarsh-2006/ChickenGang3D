extends Node3D
## Placeholder animal for the gang experiment: wild -> following -> home, or scattered -> wild again.

enum Mode { WILD, FOLLOW, SCATTER, HOME }

const KINDS := {
	"chick": {"cost": 1, "gap": 0.75, "size": 0.55, "color": "ffd84a", "beak": "f08a24"},
	"duck": {"cost": 2, "gap": 1.0, "size": 0.8, "color": "f7f3e6", "beak": "f0a020"},
	"sheep": {"cost": 3, "gap": 1.45, "size": 1.15, "color": "f4efe4", "beak": "5a4a48"},
}
const MAX_SPEED := 8.5
static var _balls := {}

var main
var kind := ""
var cost := 1
var gap := 1.0
var mode := Mode.WILD
var follow := Vector2.ZERO
var _home := Vector2.ZERO
var _to := Vector2.ZERO
var _t := 0.0
var _wait := 0.0
var _body: Node3D
var _label: Label3D

func setup(m, k: String, at: Vector2) -> void:
	main = m
	kind = k
	cost = KINDS[k].cost
	gap = KINDS[k].gap
	position = Vector3(at.x, 0.0, at.y)
	_home = at
	_to = at
	_t = randf() * 9.0

func _ball(color: Color, at: Vector3, size: Vector3) -> void:
	if not _balls.has(color):
		var m := SphereMesh.new()
		m.radial_segments = 14
		m.rings = 7
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		m.material = mat
		_balls[color] = m
	var mi := MeshInstance3D.new()
	mi.mesh = _balls[color]
	mi.position = at
	mi.scale = size
	_body.add_child(mi)

func _ready() -> void:
	var k: Dictionary = KINDS[kind]
	_body = Node3D.new()
	_body.scale = Vector3.ONE * float(k.size)
	add_child(_body)
	var dark := Color(k.beak) if kind == "sheep" else Color(k.color)
	_ball(Color(k.color), Vector3(0, 0.45, 0), Vector3(0.75, 0.7, 1.0))
	_ball(dark, Vector3(0, 0.85, 0.42), Vector3.ONE * 0.45)
	_ball(Color(k.beak), Vector3(0, 0.8, 0.66), Vector3(0.22, 0.1, 0.24))
	for s in [-1.0, 1.0]:
		_ball(Color.BLACK, Vector3(0.13 * s, 0.93, 0.6), Vector3.ONE * 0.08)
		_ball(Color(k.beak), Vector3(0.18 * s, 0.08, 0.05), Vector3(0.14, 0.2, 0.2))
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.009
	_label.font_size = 80
	_label.outline_size = 20
	_label.position.y = 1.35 * float(k.size) + 0.3
	add_child(_label)

func scatter(to: Vector2) -> void:
	mode = Mode.SCATTER
	_to = to
	_home = to
	cost = 1

func go_home(delay: float) -> void:
	mode = Mode.HOME
	_label.visible = false
	var door := Vector3(main.BARN_CENTER.x, 0.0, main.BARN_CENTER.y + main.BARN_HALF.y + 0.3)
	_body.look_at_from_position(global_position, door + Vector3(0, 0, -0.01), Vector3.UP, true)
	_body.position = Vector3.ZERO
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(self, "position", door, 0.9)
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.15)
	tw.tween_callback(queue_free)

## When the line doubles back on itself, animals going opposite ways step aside instead of walking through each other.
func _sidestep(at: Vector2) -> Vector2:
	var push := Vector2.ZERO
	for other in main.gang:
		if other == self:
			continue
		var away := at - Vector2(other.position.x, other.position.z)
		var room: float = 0.55 * (gap + other.gap)
		var d := away.length()
		if d < room:
			var ahead := follow - at
			var side := ahead.orthogonal().normalized() if ahead.length() > 0.05 else Vector2.RIGHT
			push += (away / maxf(d, 0.05) + side) * (room - d)
	return push.limit_length(0.9)

func _physics_process(delta: float) -> void:
	_t += delta
	if mode == Mode.HOME:
		_body.position.y = absf(sin(_t * 14.0)) * 0.15
		return
	var at := Vector2(position.x, position.z)
	var goal := _to
	var speed := 0.8
	match mode:
		Mode.FOLLOW:
			goal = follow + _sidestep(at)
			# Catch up smoothly: faster the further behind, never snapping.
			speed = minf(MAX_SPEED, at.distance_to(goal) * 7.0)
		Mode.SCATTER:
			speed = 7.0
			if at.distance_to(_to) < 0.3:
				mode = Mode.WILD
		Mode.WILD:
			_wait -= delta
			if _wait <= 0.0:
				_wait = randf_range(2.0, 5.0)
				var q := _home + Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.2)
				if not main._is_blocked(q, 0.6):
					_to = q
			var pp := Vector2(main.player.global_position.x, main.player.global_position.z)
			if at.distance_to(pp) < 1.4 and main.try_recruit(self):
				mode = Mode.FOLLOW
				follow = at
	var before := at
	at = at.move_toward(goal, speed * delta)
	position = Vector3(at.x, 0.0, at.y)
	var moved := at.distance_to(before) / delta
	if moved > 0.15:
		var d := at - before
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.y), 1.0 - exp(-10.0 * delta))
		_body.position.y = absf(sin(_t * 13.0)) * 0.12
		_body.rotation.z = sin(_t * 13.0) * 0.1
	else:
		_body.position.y = 0.0
		_body.rotation.z = 0.0
	_label.visible = mode == Mode.WILD
	if _label.visible:
		_label.text = "%d" % cost
		_label.modulate = Color("7dff8a") if main.carried >= cost else Color("ff9db0")
