extends Node3D
## Chicken Gang 3D - M0 prototype.
## Greybox "Sunny Barn Farm": touch-move the chicken, collect worms, celebrate.

const ARENA := Vector2(48.0, 36.0)
const WORM_TARGET := 10
const PROP_DIR := "res://assets/kenney_nature/"
const PROP_SCALE := 2.0
const SPAWN := Vector3(0.0, 0.45, -3.8)
const CAM_OFFSET := Vector3(0.0, 9.0, 6.3)
const CAM_TILT := -55.0
# In the barn yard the camera eases back and looks up a little: at the normal tilt only the lowest
# 2 m of a building 5.5 m away fits in the view, so no barn roof could ever be seen.
const YARD_CAM_OFFSET := Vector3(0.0, 10.7, 9.0)
const YARD_CAM_TILT := -41.0
const YARD_CAM_FADE := 10.0         # metres from the yard centre where the normal camera is fully back
const POND_CENTER := Vector2(-13.0, 9.0)
const POND_RADIUS := 5.0
# The camera always looks north, so tall buildings stand on the north edge, where they hide no playable ground.
const BARN_CENTER := Vector2(0.0, -12.8)
const BARN_HALF := Vector2(5.0, 3.5)
const BARN_RIDGE := 4.9
const YARD_RADIUS := 4.5            # barn yard: carried worms become coins in here
const HIDE_RADIUS := 1.8            # hiding patch radius
const YARD_AREA := Rect2(-9.5, -16.0, 17.5, 16.0)   # dressed by hand, no random scenery
# Placed by hand so there is always cover within a short run, whichever way the chicken leaves the yard.
const PATCHES: Array[Vector2] = [
	Vector2(-19.5, -3.5), Vector2(-8.5, 2.0), Vector2(-5.5, 12.5), Vector2(2.5, 6.5),
	Vector2(8.5, 2.0), Vector2(11.0, 10.5), Vector2(19.5, 4.0), Vector2(20.0, -6.0)]

# Rows wide enough apart for the chicken to run between them, and past the sheep pen.
const ORCHARD: Array[Vector2] = [
	Vector2(13.0, -12.5), Vector2(13.0, -8.5), Vector2(13.0, -4.5), Vector2(16.4, -12.5),
	Vector2(16.4, -8.5), Vector2(16.4, -4.5), Vector2(19.7, -13.0), Vector2(19.7, -9.4)]
const GARDEN_RECT := Rect2(-19.0, -13.0, 8.6, 5.6)
# Dirt paths out of the yard: start x, z, end x, z (drawn by the ground shader).
const PATHS: Array[Vector4] = [
	Vector4(0, 0, -0.8, 7), Vector4(-0.8, 7, 0.6, 16), Vector4(3, -2, 11, -1), Vector4(11, -1, 21.5, 0.2),
	Vector4(-3, -2, -11, -1.2), Vector4(-11, -1.2, -21.5, 0.4)]

const WormScript := preload("res://scripts/worm.gd")
const PlayerScript := preload("res://scripts/player.gd")
const WormIconScript := preload("res://scripts/worm_icon.gd")
const CoinIconScript := preload("res://scripts/coin_icon.gd")
const BarnYardScene := preload("res://scenes/barn_yard.tscn")
const HunterMarkerScript := preload("res://scripts/hunter_marker.gd")
const PauseInputScript := preload("res://scripts/pause_input.gd")
const HunterScript := preload("res://scripts/hunter.gd")

const TREES := ["tree_default", "tree_oak", "tree_fat", "tree_detailed", "tree_default_fall", "tree_oak_fall"]
const ROCKS := ["rock_largeA", "rock_largeB", "rock_largeC", "rock_smallA", "rock_smallB", "rock_smallC"]
const BUSHES := ["plant_bush", "plant_bushLarge", "plant_bushSmall", "plant_bushDetailed"]
const FLOWERS := ["flower_redA", "flower_yellowA", "flower_purpleA"]
const CROPS := ["crop_carrot", "crop_pumpkin", "crop_turnip", "crop_melon"]

var player
var camera: Camera3D
var rng := RandomNumberGenerator.new()
var obstacles: Array[Vector3] = []  # x, z, radius
var carried := 0                    # worms on the chicken; lost if the Hunter catches it
var banked := 0                     # coins: worms safely delivered to the barn yard
var hunter
var hiding_patches: Array[Vector3] = []  # x, z, radius
var hud: CanvasLayer
var carried_label: Label
var coin_label: Label
var pause_layer: Control
var win_layer: Control
var hunter_marker: Control
var yard: Node3D                    # dressed barn yard, scenes/barn_yard.tscn
var _yard_view := 1.0               # 1 = yard camera, 0 = normal camera

func _ready() -> void:
	rng.seed = 7
	_build_environment()
	_build_ground()
	_build_landmarks()
	_build_props()
	camera = Camera3D.new()
	camera.fov = 45.0
	camera.rotation_degrees.x = YARD_CAM_TILT
	camera.position = SPAWN + YARD_CAM_OFFSET
	add_child(camera)
	camera.make_current()
	player = PlayerScript.new()
	player.camera = camera
	player.position = SPAWN
	add_child(player)
	rng.randomize()
	_spawn_worms()
	_spawn_hunter()
	_build_hud()

func _process(delta: float) -> void:
	if player == null:
		return
	var focus: Vector3 = player.position.clamp(Vector3(-16.0, 0.0, -10.0), Vector3(16.0, 0.0, 10.0))
	var yard_dist := Vector2(player.position.x - SPAWN.x, player.position.z - SPAWN.z).length()
	var want := 1.0 - smoothstep(YARD_RADIUS, YARD_CAM_FADE, yard_dist)
	_yard_view = lerpf(_yard_view, want, 1.0 - exp(-5.0 * delta))
	camera.rotation_degrees.x = lerpf(CAM_TILT, YARD_CAM_TILT, _yard_view)
	camera.position = camera.position.lerp(focus + CAM_OFFSET.lerp(YARD_CAM_OFFSET, _yard_view), 1.0 - exp(-8.0 * delta))
	if carried > 0 and not player.stunned and _in_yard(player.position):
		_bank()

func _in_yard(p: Vector3) -> bool:
	return Vector2(p.x - SPAWN.x, p.z - SPAWN.z).length() < YARD_RADIUS

func _toggle_pause() -> void:
	if not win_layer.visible:
		_set_paused(not pause_layer.visible)

## Can the player see someone standing here? Checks the body from the chest to the shoulders.
func is_on_screen(p: Vector3, margin: float = 24.0) -> bool:
	var view := get_viewport().get_visible_rect().grow(-margin)
	for height: float in [0.9, 1.5]:
		var at := Vector3(p.x, height, p.z)
		if camera.is_position_behind(at) or not view.has_point(camera.unproject_position(at)):
			return false
	return true

# ---------------------------------------------------------------- world

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("bfe3f2")
	# Cool, even fill light plus a warm sun. (The old sky light tinted everything mint and bleached the whites.)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4c4f0")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -42.0, 0.0)
	sun.light_color = Color("ffe6bf")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	# Every split redraws the whole farm. Two are enough for a camera that never looks to the horizon.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 36.0
	add_child(sun)

func _mat(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _box_body(pos: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	b.position = pos
	add_child(b)
	return b

func _build_ground() -> void:
	var ground := _box_body(Vector3(0, -0.5, 0), Vector3(ARENA.x, 1.0, ARENA.y))
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = ARENA
	mi.mesh = pm
	mi.material_override = _ground_material()
	mi.position.y = 0.5
	ground.add_child(mi)
	# Invisible boundary walls.
	var hx := ARENA.x * 0.5
	var hz := ARENA.y * 0.5
	_box_body(Vector3(0, 1.5, -hz - 0.5), Vector3(ARENA.x + 2.0, 3.0, 1.0))
	_box_body(Vector3(0, 1.5, hz + 0.5), Vector3(ARENA.x + 2.0, 3.0, 1.0))
	_box_body(Vector3(-hx - 0.5, 1.5, 0), Vector3(1.0, 3.0, ARENA.y + 2.0))
	_box_body(Vector3(hx + 0.5, 1.5, 0), Vector3(1.0, 3.0, ARENA.y + 2.0))

## Grass, the dirt yard and the paths out of it are all painted by one shader.
func _ground_material() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.02
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = noise
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/materials/ground.gdshader")
	mat.set_shader_parameter("noise_tex", tex)
	mat.set_shader_parameter("yard", Vector2(SPAWN.x, SPAWN.z))
	mat.set_shader_parameter("yard_radius", YARD_RADIUS)
	mat.set_shader_parameter("paths", PATHS)
	return mat

## Distance from a point to the edge of the dirt (negative = on it). Mirrors the shader, for placing plants.
func _dirt_distance(p: Vector2) -> float:
	var d := p.distance_to(Vector2(SPAWN.x, SPAWN.z)) - YARD_RADIUS
	for s in PATHS:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(s.x, s.y), Vector2(s.z, s.w))) - 0.85)
	return d

func _disc(pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.04
	mi.mesh = cm
	mi.material_override = _mat(color, 0.4 if color.b > 0.8 else 0.95)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # flat on the ground
	add_child(mi)
	return mi

func _build_landmarks() -> void:
	yard = BarnYardScene.instantiate()
	add_child(yard)
	# Pond.
	_disc(Vector3(POND_CENTER.x, 0.03, POND_CENTER.y), POND_RADIUS, Color("3fa7e8"))
	var pb := StaticBody3D.new()
	var pcs := CollisionShape3D.new()
	var psh := CylinderShape3D.new()
	psh.radius = POND_RADIUS
	psh.height = 2.0
	pcs.shape = psh
	pb.add_child(pcs)
	pb.position = Vector3(POND_CENTER.x, 1.0, POND_CENTER.y)
	add_child(pb)
	for i in 9:
		var a := TAU * float(i) / 9.0
		var p := Vector3(POND_CENTER.x + cos(a) * (POND_RADIUS + 0.5), 0.0, POND_CENTER.y + sin(a) * (POND_RADIUS + 0.5))
		_place_prop(ROCKS[i % ROCKS.size()], p, PROP_SCALE, 0.0)
	for i in 4:
		var a2 := TAU * float(i) / 4.0 + 0.5
		_place_prop("lily_large", Vector3(POND_CENTER.x + cos(a2) * 2.0, 0.05, POND_CENTER.y + sin(a2) * 2.0), PROP_SCALE, 0.0)
	# Vegetable garden (north-west).
	var dirt := MeshInstance3D.new()
	var dbm := BoxMesh.new()
	dbm.size = Vector3(8.4, 0.05, 5.4)
	dirt.mesh = dbm
	dirt.material_override = _mat(Color("8a5a3a"))
	dirt.position = Vector3(-14.8, 0.025, -10.2)
	add_child(dirt)
	for row in 3:
		for col in 5:
			var cp := Vector3(-17.6 + float(col) * 1.4, 0.05, -11.8 + float(row) * 1.6)
			_place_prop(CROPS[rng.randi() % CROPS.size()], cp, PROP_SCALE, 0.0, false)

var _fixed_mats := {}

## The converted Kenney props carry gamma-doubled colours and teal "leaves".
## Restore the intended palette (sRGB) and turn teal into leaf green.
func _fix_prop_materials(root: Node, gold: bool = false) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var inst := mi as MeshInstance3D
		if inst.mesh == null:
			continue
		for i in inst.mesh.get_surface_count():
			var m := inst.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			var key := [m, gold]
			if not _fixed_mats.has(key):
				var nm := m.duplicate() as BaseMaterial3D
				var c := m.albedo_color.srgb_to_linear()
				if c.s > 0.4 and c.h > 0.42 and c.h < 0.56:
					c = Color.from_hsv(0.29, 0.62, 0.74)
				if gold:
					c = Color("e0b94a")
				nm.albedo_color = c
				nm.metallic = 0.0  # they arrive as metal, which turns black without a sky to reflect
				nm.roughness = 0.9
				_fixed_mats[key] = nm
			inst.set_surface_override_material(i, _fixed_mats[key])

func _place_prop(file: String, pos: Vector3, s: float, radius: float, random_yaw: bool = true) -> void:
	var path := PROP_DIR + file + ".glb"
	if not ResourceLoader.exists(path):
		return
	var scene := load(path) as PackedScene
	if scene == null:
		return
	var inst := scene.instantiate() as Node3D
	_fix_prop_materials(inst, file.begins_with("crops_wheat"))
	inst.position = pos
	inst.scale = Vector3.ONE * s
	if random_yaw:
		inst.rotation.y = rng.randf() * TAU
	add_child(inst)
	if radius > 0.0:
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = radius
		sh.height = 3.0
		cs.shape = sh
		b.add_child(cs)
		b.position = pos + Vector3(0, 1.5, 0)
		add_child(b)
		obstacles.append(Vector3(pos.x, pos.z, radius))

func _is_blocked(p: Vector2, margin: float) -> bool:
	if p.distance_to(POND_CENTER) < POND_RADIUS + margin:
		return true
	if absf(p.x - BARN_CENTER.x) < BARN_HALF.x + margin and p.y < BARN_CENTER.y + BARN_HALF.y + margin:
		return true
	if yard.blocks(p, margin):
		return true
	if p.distance_to(Vector2(SPAWN.x, SPAWN.z)) < 3.0:
		return true
	for o in obstacles:
		if p.distance_to(Vector2(o.x, o.y)) < o.z + margin:
			return true
	return false

func _random_free_point(margin: float) -> Vector2:
	for i in 200:
		var p := Vector2(
			rng.randf_range(-ARENA.x * 0.5 + 3.0, ARENA.x * 0.5 - 3.0),
			rng.randf_range(-ARENA.y * 0.5 + 3.0, ARENA.y * 0.5 - 3.0))
		if not _is_blocked(p, margin):
			return p
	return Vector2(0.0, 10.0)

func _build_props() -> void:
	var hx := ARENA.x * 0.5 - 1.5
	var hz := ARENA.y * 0.5 - 1.5
	# Tree border.
	var x := -hx
	while x <= hx:
		for zz in [-hz, hz]:
			var behind_barn: bool = zz < 0.0 and absf(x - BARN_CENTER.x) < BARN_HALF.x + 1.5
			if rng.randf() > 0.12 and not behind_barn:
				_place_prop(TREES[rng.randi() % TREES.size()], Vector3(x + rng.randf_range(-0.4, 0.4), 0.0, zz), PROP_SCALE, 0.8)
		x += 3.4
	var z := -hz + 3.4
	while z < hz - 1.0:
		for xx in [-hx, hx]:
			if rng.randf() > 0.12:
				_place_prop(TREES[rng.randi() % TREES.size()], Vector3(xx, 0.0, z + rng.randf_range(-0.4, 0.4)), PROP_SCALE, 0.8)
		z += 3.4
	# Orchard (north-east).
	for at in ORCHARD:
		_place_prop(TREES[(rng.randi() % 3) + 1], Vector3(at.x, 0.0, at.y), PROP_SCALE, 0.9)
	_build_hiding_patches()
	# Scattered rocks and bushes.
	for i in 8:
		var p := _scatter_point(1.5)
		_place_prop(ROCKS[rng.randi() % ROCKS.size()], Vector3(p.x, 0.0, p.y), PROP_SCALE, 0.9)
	for i in 12:
		var p2 := _scatter_point(1.2)
		_place_prop(BUSHES[rng.randi() % BUSHES.size()], Vector3(p2.x, 0.0, p2.y), PROP_SCALE, 0.7)
	# Flowers (walkable decoration).
	for i in 30:
		var p3 := _scatter_point(0.6)
		_place_prop(FLOWERS[rng.randi() % FLOWERS.size()], Vector3(p3.x, 0.0, p3.y), PROP_SCALE, 0.0)
	yard.plant(ARENA * 0.5 - Vector2(0.5, 0.5), _plant_free, _plant_wanted)

func _plant_free(p: Vector2) -> bool:
	return _dirt_distance(p) > 0.35 and p.distance_to(POND_CENTER) > POND_RADIUS + 0.4 and not GARDEN_RECT.has_point(p) \
		and not is_in_patch(p) and not (absf(p.x - BARN_CENTER.x) < BARN_HALF.x + 0.3 and p.y < BARN_CENTER.y + BARN_HALF.y + 0.3)

## Plants gather beside walls, fences, rocks and the edge of the dirt.
func _plant_wanted(p: Vector2) -> float:
	if yard.blocks(p, 0.9) or _is_blocked(p, 0.7) or is_in_patch(p, 0.8):
		return 1.0
	return clampf(1.2 - _dirt_distance(p), 0.0, 0.5)

# ---------------------------------------------------------------- hiding patches

## Eight tall-wheat patches. The chicken walks in freely; inside one it is hidden from the Hunter,
## and the Hunter itself cannot enter (blocker on physics layer 2, which the chicken ignores).
func _build_hiding_patches() -> void:
	for p in PATCHES:
		hiding_patches.append(Vector3(p.x, p.y, HIDE_RADIUS))
		_make_patch(p)

## A free point for solid scenery: also keeps clear of the hiding patches and the barn yard.
func _scatter_point(margin: float) -> Vector2:
	for i in 100:
		var p := _random_free_point(margin)
		if not is_in_patch(p, margin + 0.8) and not YARD_AREA.grow(margin).has_point(p) and _dirt_distance(p) > margin:
			return p
	return Vector2(0.0, 14.0)

func _make_patch(p: Vector2) -> void:
	_disc(Vector3(p.x, 0.015, p.y), HIDE_RADIUS, Color("5fae3f"))
	var s := PROP_SCALE * 1.6
	_place_prop("crops_wheatStageB", Vector3(p.x, 0.0, p.y), s, 0.0)
	for i in 6:
		var a := TAU * float(i) / 6.0
		_place_prop("crops_wheatStageB", Vector3(p.x + cos(a) * 1.1, 0.0, p.y + sin(a) * 1.1), s, 0.0)
	var b := StaticBody3D.new()
	b.collision_layer = 2
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = HIDE_RADIUS
	sh.height = 3.0
	cs.shape = sh
	b.add_child(cs)
	b.position = Vector3(p.x, 1.5, p.y)
	add_child(b)

func is_in_patch(p: Vector2, margin: float = 0.0) -> bool:
	for pt in hiding_patches:
		if p.distance_to(Vector2(pt.x, pt.y)) < pt.z + margin:
			return true
	return false

## True if a hiding patch stops `a` (Hunter) seeing `b` (chicken).
func is_hidden_from(a: Vector2, b: Vector2) -> bool:
	for pt in hiding_patches:
		var c := Vector2(pt.x, pt.y)
		if b.distance_to(c) < pt.z:
			return true  # chicken is inside the patch
		if a.distance_to(c) >= pt.z:
			var ab := b - a
			var l2 := ab.length_squared()
			var t := clampf((c - a).dot(ab) / l2, 0.0, 1.0) if l2 > 0.0001 else 0.0
			if (a + ab * t).distance_to(c) < pt.z:
				return true  # patch is in the way
	return false

func random_patrol_point() -> Vector3:
	for i in 40:
		var p := _random_free_point(1.5)
		if not is_in_patch(p, 0.8):
			return Vector3(p.x, 0.0, p.y)
	return Vector3(0.0, 0.0, 10.0)

func _spawn_hunter() -> void:
	hunter = HunterScript.new()
	hunter.main = self
	hunter.player = player
	var pos := Vector2(14.0, 6.0)
	for i in 100:
		var p := _random_free_point(2.0)
		if p.distance_to(Vector2(SPAWN.x, SPAWN.z)) > 14.0 and not is_in_patch(p, 1.5):
			pos = p
			break
	hunter.position = Vector3(pos.x, 0.9, pos.y)
	add_child(hunter)

# ---------------------------------------------------------------- game

func _spawn_worms() -> void:
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < WORM_TARGET and tries < 500:
		tries += 1
		var p := _random_free_point(1.2)
		var ok := true
		for q in placed:
			if q.distance_to(p) < 5.0:
				ok = false
				break
		if ok:
			placed.append(p)
	for p2 in placed:
		var w = WormScript.new()
		w.position = Vector3(p2.x, 0.0, p2.y)
		w.collected.connect(_on_worm_collected)
		add_child(w)

func _on_worm_collected() -> void:
	carried += 1
	_update_counters()

func _update_counters() -> void:
	carried_label.text = "%d" % carried
	coin_label.text = "%d / %d" % [banked, WORM_TARGET]

## Chicken reached the barn yard: carried worms become coins (banked, safe from the Hunter).
func _bank() -> void:
	var n := carried
	banked += n
	carried = 0
	_update_counters()
	_float_text("+%d" % n)
	coin_label.pivot_offset = coin_label.size * 0.5
	var tw := create_tween()
	tw.tween_property(coin_label, "scale", Vector2.ONE * 1.35, 0.12)
	tw.tween_property(coin_label, "scale", Vector2.ONE, 0.15)
	if banked >= WORM_TARGET:
		_show_win()

## Hunter caught the chicken: carried worms pop out around it (banked coins are safe). No game over.
func _on_player_caught(_from: Vector3) -> void:
	var n := carried
	carried = 0
	_update_counters()
	var origin := Vector2(player.global_position.x, player.global_position.z)
	var slide: Vector3 = player.slide_vector()
	var slide_end := origin + Vector2(slide.x, slide.z)
	for i in n:
		var target := _drop_point(origin, slide_end)
		var w = WormScript.new()
		w.position = Vector3(origin.x, 0.0, origin.y)
		w.collected.connect(_on_worm_collected)
		add_child(w)
		w.drop_to(Vector3(target.x, 0.0, target.y))

## Not on the dizzy slide path: the chicken would pick its own worms straight back up.
func _drop_point(origin: Vector2, slide_end: Vector2) -> Vector2:
	var yard := Vector2(SPAWN.x, SPAWN.z)
	for i in 80:
		var a := rng.randf() * TAU
		var p := origin + Vector2(cos(a), sin(a)) * rng.randf_range(2.0, 4.5)
		if absf(p.x) < ARENA.x * 0.5 - 3.0 and absf(p.y) < ARENA.y * 0.5 - 3.0 \
				and not _is_blocked(p, 1.0) and p.distance_to(yard) > YARD_RADIUS + 0.5 \
				and p.distance_to(Geometry2D.get_closest_point_to_segment(p, origin, slide_end)) > 1.7:
			return p
	return _random_free_point(1.2)

func _float_text(text: String) -> void:
	var l := Label.new()
	l.text = text
	_style_label(l, 64)
	l.add_theme_color_override("font_color", Color("ffd84a"))
	l.position = camera.unproject_position(player.global_position + Vector3(0, 1.8, 0)) - Vector2(40, 0)
	hud.add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 90.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)

func _set_paused(on: bool) -> void:
	get_tree().paused = on
	pause_layer.visible = on
	if on and player != null:
		player.release()

func _show_win() -> void:
	player.release()
	get_tree().paused = true
	win_layer.visible = true
	win_layer.modulate.a = 0.0
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(win_layer, "modulate:a", 1.0, 0.5)

func _play_again() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

# ---------------------------------------------------------------- HUD

func _style_label(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color("2b3a55"))
	l.add_theme_constant_override("outline_size", maxi(8, size / 6))

func _style_button(b: Button, size: int) -> void:
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color("3a2a00"))
	b.add_theme_color_override("font_hover_color", Color("3a2a00"))
	b.add_theme_color_override("font_pressed_color", Color("3a2a00"))
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("ffc233") if state != "pressed" else Color("f0a800")
		sb.set_corner_radius_all(36)
		sb.set_border_width_all(0)
		b.add_theme_stylebox_override(state, sb)

func _make_overlay(title: String, button_text: String, on_press: Callable) -> Control:
	var root := ColorRect.new()
	root.color = Color(0.05, 0.1, 0.2, 0.55)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 32)
	center.add_child(box)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(label, 96)
	box.add_child(label)
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(420, 130)
	_style_button(button, 56)
	button.pressed.connect(on_press)
	box.add_child(button)
	return root

func _make_counter(icon_script: Script, text: String) -> Array:
	var panel := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.1, 0.15, 0.3, 0.55)
	psb.set_corner_radius_all(28)
	psb.content_margin_left = 22
	psb.content_margin_right = 28
	psb.content_margin_top = 10
	psb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", psb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var icon := Control.new()
	icon.set_script(icon_script)
	icon.custom_minimum_size = Vector2(84, 64)
	row.add_child(icon)
	var label := Label.new()
	label.text = text
	_style_label(label, 56)
	row.add_child(label)
	return [panel, label]

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var layer := hud
	# Counters (top-left): worms CARRIED, and coins BANKED / goal.
	var box := VBoxContainer.new()
	box.position = Vector2(28, 22)
	box.add_theme_constant_override("separation", 10)
	layer.add_child(box)
	var carried_parts := _make_counter(WormIconScript, "0")
	box.add_child(carried_parts[0])
	carried_label = carried_parts[1]
	var coin_parts := _make_counter(CoinIconScript, "0 / %d" % WORM_TARGET)
	box.add_child(coin_parts[0])
	coin_label = coin_parts[1]
	player.caught.connect(_on_player_caught)
	# Pause button (top-right).
	var pause_btn := Button.new()
	pause_btn.text = "II"
	pause_btn.custom_minimum_size = Vector2(96, 96)
	_style_button(pause_btn, 44)
	pause_btn.anchor_left = 1.0
	pause_btn.anchor_right = 1.0
	pause_btn.offset_left = -120.0
	pause_btn.offset_right = -24.0
	pause_btn.offset_top = 24.0
	pause_btn.offset_bottom = 120.0
	pause_btn.pressed.connect(func() -> void: _set_paused(true))
	layer.add_child(pause_btn)
	hunter_marker = HunterMarkerScript.new()
	hunter_marker.main = self
	hunter_marker.avoid.assign([box, pause_btn])
	layer.add_child(hunter_marker)
	var pause_input := PauseInputScript.new()
	pause_input.toggle_requested.connect(_toggle_pause)
	add_child(pause_input)
	# Overlays.
	pause_layer = _make_overlay("Paused", "Keep playing", func() -> void: _set_paused(false))
	win_layer = _make_overlay("Hooray!", "Play again", _play_again)
	layer.add_child(pause_layer)
	layer.add_child(win_layer)
