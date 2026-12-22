extends "res://scripts/main.gd"
## EXPERIMENT, not part of the game. Open this scene and press F6 to play it.
## Same farm, chicken and controls. Worms are bait: they tempt animals into a line behind the chicken.
## Bringing n animals home together scores 1+2+...+n, so a long line is worth far more than several short ones,
## but it slows the chicken, is spotted from further away, and the Hunter can grab its tail.

const GOAL := 60
const WORMS_ON_FARM := 8
const POINT_GAP := 0.12              # metres between remembered trail points
const SLOW_PER_ANIMAL := 0.13
const MAX_SLOW := 0.9
const WILD := ["chick", "chick", "chick", "chick", "duck", "duck", "duck", "sheep", "sheep"]

const AnimalScript := preload("res://experiments/gang/gang_animal.gd")
const GangHunterScript := preload("res://experiments/gang/gang_hunter.gd")

signal delivered(count: int, points: int)
signal scattered(count: int)

var gang: Array = []                 # animals in line order
var animals: Array = []
var trail := PackedVector2Array()    # newest first
var gang_label: Label
var hint: Label
var _refill := 0.0

func _ready() -> void:
	super()
	for kind in WILD:
		_add_wild(kind)
	for i in 80:
		trail.append(Vector2(player.position.x, player.position.z + POINT_GAP * i * 0.5))
	var parts := _make_counter(null, "")
	hud.get_child(0).add_child(parts[0])
	gang_label = parts[1]
	hint = Label.new()
	_style_label(hint, 40)
	hint.text = "Worms tempt animals. Lead them home to the yard!"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.offset_top = -80.0
	hud.add_child(hint)
	hud.move_child(hint, 0)
	_update_counters()

func value(n: int) -> int:
	return n * (n + 1) / 2

func _process(delta: float) -> void:
	super(delta)
	if not gang.is_empty() and not player.stunned and _in_yard(player.position):
		_deliver()
	_refill -= delta
	if _refill <= 0.0:
		_refill = 1.0
		var n := 0
		for c in get_children():
			if c.get_script() == WormScript and not c._done:
				n += 1
		if n < WORMS_ON_FARM:
			_add_worm(_random_free_point(1.2))

func _physics_process(_delta: float) -> void:
	var p := Vector2(player.global_position.x, player.global_position.z)
	if p.distance_to(trail[0]) >= POINT_GAP:
		trail.insert(0, p)
		if trail.size() > 300:
			trail.resize(300)
	var along := 0.75
	for a in gang:
		along += a.gap * 0.5
		a.follow = trail_point(along)
		along += a.gap * 0.5
	player.speed_bonus = -minf(MAX_SLOW, SLOW_PER_ANIMAL * gang.size())

func trail_point(dist: float) -> Vector2:
	return trail[mini(int(dist / POINT_GAP), trail.size() - 1)]

# ---------------------------------------------------------------- animals and worms

func _add_worm(p: Vector2) -> void:
	var w = WormScript.new()
	w.position = Vector3(p.x, 0.0, p.y)
	w.collected.connect(_on_worm_collected)
	add_child(w)

func _spawn_worms() -> void:
	for i in WORMS_ON_FARM:
		_add_worm(_random_free_point(1.2))

func _add_wild(kind: String) -> void:
	var p := _random_free_point(1.5)
	for i in 60:
		var ok := not is_in_patch(p, 0.8) and p.distance_to(Vector2(SPAWN.x, SPAWN.z)) > 7.0
		for a in animals:
			ok = ok and p.distance_to(Vector2(a.position.x, a.position.z)) > 3.0
		if ok:
			break
		p = _random_free_point(1.5)
	var a = AnimalScript.new()
	a.setup(self, kind, p)
	animals.append(a)
	add_child(a)

func try_recruit(a) -> bool:
	if carried < a.cost or player.stunned:
		return false
	carried -= a.cost
	gang.append(a)
	_update_counters()
	hint.visible = false
	return true

func _deliver() -> void:
	var n := gang.size()
	var points := value(n)
	banked += points
	_float_text("+%d" % points)
	var going := gang.duplicate()
	gang.clear()
	for i in n:
		going[i].go_home(i * 0.12)
		animals.erase(going[i])
		_add_wild(going[i].kind)
	_update_counters()
	delivered.emit(n, points)
	if banked >= GOAL:
		_show_win()

## The animal at `index` and everyone behind it run off. They can be tempted back for one worm each.
func scatter_from(index: int) -> void:
	var lost := gang.slice(index)
	gang.resize(index)
	for a in lost:
		var at := Vector2(a.position.x, a.position.z)
		var to := _random_free_point(1.2)
		for i in 60:
			var q := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5.0, 8.0)
			if absf(q.x) < 20.0 and absf(q.y) < 14.0 and not _is_blocked(q, 1.0) and not is_in_patch(q, 0.5):
				to = q
				break
		a.scatter(to)
	_update_counters()
	if not lost.is_empty():
		scattered.emit(lost.size())

# ---------------------------------------------------------------- replaced rules

func _bank() -> void:
	pass  # worms are bait here, they are never banked

func _on_player_caught(from: Vector3) -> void:
	scatter_from(0)
	super(from)

func _update_counters() -> void:
	carried_label.text = "%d" % carried
	coin_label.text = "%d / %d" % [banked, GOAL]
	if gang_label != null:
		gang_label.text = "Gang %d = %d" % [gang.size(), value(gang.size())]

func _spawn_hunter() -> void:
	super()
	var old = hunter
	hunter = GangHunterScript.new()
	hunter.main = self
	hunter.player = player
	hunter.position = old.position
	old.free()
	add_child(hunter)
