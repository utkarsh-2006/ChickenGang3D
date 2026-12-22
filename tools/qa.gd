extends SceneTree
## QA driver. Not headless (needs a window):
##   Godot_console.exe --path . --resolution 1280x720 --script res://tools/qa.gd -- res://.tmp/qa-out [controls|gameplay|hunter|fairness|all]
## Runs the real main scene, injects mouse input, saves screenshots and prints PASS/FAIL checks.
## Exit code 1 if any check fails.

const YARD := preload("res://scripts/main.gd").SPAWN

var out := ""
var main: Node
var passes := 0
var fails := 0

# ---------------------------------------------------------------- helpers

func check(name: String, cond: bool, detail: String = "") -> void:
	if cond:
		passes += 1
		print("PASS  ", name, ("  (" + detail + ")") if detail != "" else "")
	else:
		fails += 1
		print("FAIL  ", name, ("  (" + detail + ")") if detail != "" else "")

func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("SHOT  ", name)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func seconds(s: float) -> void:
	await frames(int(round(s * 60.0)))

func mouse(pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)

func drag(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)

## A real click: hover first (so GUI focus is set), then press and release a few frames apart.
func click(pos: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = pos
	m.global_position = pos
	Input.parse_input_event(m)
	await frames(3)
	mouse(pos, true)
	await frames(4)
	mouse(pos, false)
	await frames(4)

## reload_current_scene() is deferred: wait until the new scene is really current before touching it.
func wait_scene_change(old_id: int) -> void:
	for i in 180:
		if current_scene != null and current_scene.get_instance_id() != old_id:
			break
		await physics_frame
	await frames(5)
	main = current_scene

func new_game(hunter_on: bool) -> void:
	if main != null and is_instance_valid(main):
		main.queue_free()
		await process_frame
	paused = false
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await frames(20)
	main.hunter.enabled = hunter_on
	main.hunter.visible = hunter_on

func worms() -> Array:
	var r: Array = []
	for c in main.get_children():
		if c.get_script() == main.WormScript and is_instance_valid(c) and not c.is_queued_for_deletion() and not c._done:
			r.append(c)
	return r

## Worms that can be carried: one inside the yard is banked the moment it is picked up.
func field_worms() -> Array:
	return worms().filter(func(w): return p2(w.global_position).distance_to(p2(YARD)) > main.YARD_RADIUS + 1.5)

func place_player(p: Vector3) -> void:
	main.player.global_position = Vector3(p.x, main.player.global_position.y, p.z)

func p2(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

## Find a chicken spot outside the yard with a clear straight line of sight to a hunter spot `dist` away.
## Returns [chicken Vector3, hunter Vector3] or [] if none found.
func find_open_pair(dist: float) -> Array:
	var h = main.hunter
	for i in 300:
		var c: Vector2 = main._random_free_point(1.5)
		if c.distance_to(p2(YARD)) < 6.5 or main.is_in_patch(c, 3.0):
			continue
		for k in 12:
			var a := TAU * float(k) / 12.0
			var hp := c + Vector2(cos(a), sin(a)) * dist
			if absf(hp.x) > 20.0 or absf(hp.y) > 14.0 or main._is_blocked(hp, 1.0) or main.is_in_patch(hp, 1.5):
				continue
			var cv := Vector3(c.x, 0.45, c.y)
			h.global_position = Vector3(hp.x, 0.9, hp.y)
			# Hunter north of or level with the chicken: that side is well inside the camera view.
			# He can see over a low fence but not walk through it, so check the ground between them too.
			var walkable := true
			for t in 11:
				walkable = walkable and not main._is_blocked(c.lerp(hp, t / 10.0), 0.5) and not main.is_in_patch(c.lerp(hp, t / 10.0), 0.5)
			if walkable and hp.y <= c.y + 0.5 and h.world_los(cv):
				return [cv, Vector3(hp.x, 0.9, hp.y)]
	return []

## Find a hiding patch with open ground on one side: returns [patch center Vector2, unit dir Vector2 toward the open side].
func find_patch_with_open_side() -> Array:
	var h = main.hunter
	for pt in main.hiding_patches:
		var c := Vector2(pt.x, pt.y)
		for k in 16:
			var a := TAU * float(k) / 16.0
			var d := Vector2(cos(a), sin(a))
			var hp := c + d * 7.5
			if absf(hp.x) > 20.0 or absf(hp.y) > 14.0 or main._is_blocked(hp, 1.0) or main.is_in_patch(hp, 1.5):
				continue
			var near := c + d * 3.6
			if main._is_blocked(near, 0.6):
				continue
			h.global_position = Vector3(hp.x, 0.9, hp.y)
			if h.world_los(Vector3(c.x, 0.45, c.y)) and h.world_los(Vector3(near.x, 0.45, near.y)):
				return [c, d]
	return []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else "res://.tmp/qa"
	var mode := args[1] if args.size() > 1 else "all"
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred(mode)

func _run(mode: String) -> void:
	if mode == "all" or mode == "controls":
		await test_held_finger()
		await test_wall_slide()
		await test_no_wedging()
		await test_escape()
	if mode == "all" or mode == "fairness":
		await test_fairness()
		await test_patch_edges()
		await test_camera_composition()
		await test_reachable()
	if mode == "all" or mode == "gameplay":
		await test_gameplay()
	if mode == "ui":
		await test_ui_repeat()
	if mode == "all" or mode == "hunter":
		await test_constants()
		await test_carry_and_bank()
		await test_patrol()
		await test_notice_chase_give_up()
		await test_hiding()
		await test_catch()
	print("\nRESULT  %d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)

# ---------------------------------------------------------------- regression tests (2026-12-22)

func touch(pos: Vector2, pressed: bool, index: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)

func touch_drag(pos: Vector2, index: int = 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	Input.parse_input_event(e)

func press_escape() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)

func test_held_finger() -> void:
	print("\n== a finger held through a catch ==")
	for wiggle in [false, true]:
		await new_game(false)
		var p = main.player
		place_player(Vector3(9, 0, -1.2))  # on the east path: 15 m of open ground to the west
		await seconds(0.8)
		var at := Vector2(300, 400)
		touch(at, true)
		await frames(10)
		check("holding moves the chicken", p.velocity.length() > 1.0)
		p.get_caught(p.global_position + Vector3(-1, 0, 0))
		var i := 0
		while p.stunned:
			i += 1
			if wiggle:
				touch_drag(at + Vector2(i % 3, 0))
			await physics_frame
		var from: Vector3 = p.global_position
		await seconds(0.5)
		check("still held after the dizzy spell: chicken runs again (%s finger)" % ("moving" if wiggle else "still"),
			p.global_position.distance_to(from) > 1.0, "%.2f m" % p.global_position.distance_to(from))
		touch(at, false)
		await frames(5)
		check("lifting the finger stops it", p.velocity.length() < 0.1)
		# Lifted DURING the dizzy spell: must not run off by itself afterwards.
		p._invuln_t = 0.0
		touch(at, true)
		await frames(5)
		p.get_caught(p.global_position + Vector3(-1, 0, 0))
		await frames(20)
		touch(at, false)
		while p.stunned:
			await physics_frame
		from = p.global_position
		await seconds(0.4)
		check("lifted while dizzy: chicken stays put", p.global_position.distance_to(from) < 0.1)
	# A second finger never steals control.
	var pl = main.player
	touch(Vector2(300, 400), true, 0)
	touch(Vector2(1000, 400), true, 1)
	touch_drag(Vector2(1000, 400), 1)
	await frames(3)
	check("second finger is ignored", pl._touch_index == 0 and pl._touch_pos == Vector2(300, 400))
	touch(Vector2(300, 400), false, 0)
	touch(Vector2(1000, 400), false, 1)
	await frames(3)
	touch(Vector2(300, 400), true)
	await frames(3)
	pl.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("losing window focus releases the touch", not pl.touching)
	touch(Vector2(300, 400), false)
	await frames(3)

## Running almost straight at a wall must slide along it, not freeze.
func test_wall_slide() -> void:
	print("\n== walls do not trap the chicken ==")
	await new_game(false)
	var p = main.player
	for deg in [5.0, 10.0, 14.0, 30.0]:
		place_player(Vector3(2.4, 0, main.BARN_CENTER.y + main.BARN_HALF.y + 0.45))
		p.touching = true
		var from: Vector3 = p.global_position
		for i in 45:
			var aim: Vector3 = p.global_position + Vector3(-sin(deg_to_rad(deg)), 0, -cos(deg_to_rad(deg))) * 3.0
			p._touch_pos = main.camera.unproject_position(Vector3(aim.x, 0, aim.z))
			await physics_frame
		p.release()
		check("slides along the barn at %d degrees" % deg, from.x - p.global_position.x > 0.15, "%.2f m" % (from.x - p.global_position.x))

## Steer at every solid corner in the yard from many directions, as a careless finger would.
func test_no_wedging() -> void:
	await new_game(false)
	var p = main.player
	var wedged := 0
	var trapped := 0
	var n := 0
	var where := ""
	for r: Rect2 in main.yard.solids:
		for corner in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0 + 0.2)
				var from: Vector2 = corner - d * 0.75
				if main._is_blocked(from, 0.45) or absf(from.y) > 15.0:
					continue
				place_player(Vector3(from.x, 0, from.y))
				p.touching = true
				var a: Vector3 = p.global_position
				for i in 12:
					var aim: Vector3 = p.global_position + Vector3(d.x, 0, d.y) * 3.0
					p._touch_pos = main.camera.unproject_position(Vector3(aim.x, 0, aim.z))
					await physics_frame
				a = p.global_position
				for i in 12:
					var aim: Vector3 = p.global_position + Vector3(d.x, 0, d.y) * 3.0
					p._touch_pos = main.camera.unproject_position(Vector3(aim.x, 0, aim.z))
					await physics_frame
				n += 1
				if p.global_position.distance_to(a) < 0.02:
					# Stopping is right in a nook between two things, wrong against a single one.
					var touching := 0
					for q: Rect2 in main.yard.solids:
						if q.grow(0.45).has_point(p2(p.global_position)):
							touching += 1
					if touching < 2:
						wedged += 1
						where += " at %s heading %s;" % [p2(p.global_position), d]
					for i in 12:
						var back: Vector3 = p.global_position - Vector3(d.x, 0, d.y) * 3.0
						p._touch_pos = main.camera.unproject_position(Vector3(back.x, 0, back.z))
						await physics_frame
					if p.global_position.distance_to(a) < 0.5:
						trapped += 1
				p.release()
	check("can always back out of a nook", trapped == 0, str(trapped))
	check("never sticks to a single object", wedged == 0 and n > 50, "%d of %d%s" % [wedged, n, where])

func test_escape() -> void:
	print("\n== Esc and Back pause AND resume ==")
	await new_game(false)
	for i in 3:
		await press_escape()
		check("Esc pauses #%d" % i, paused and main.pause_layer.visible)
		await press_escape()
		check("Esc resumes #%d" % i, not paused and not main.pause_layer.visible)
	await click(Vector2(1208, 72))
	check("pause button still pauses", paused)
	await press_escape()
	check("Esc resumes after the pause button", not paused)
	await press_escape()
	await click(Vector2(640, 440))
	check("Keep playing resumes after Esc", not paused and not main.pause_layer.visible)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check("Android Back pauses", paused and main.pause_layer.visible)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check("Android Back resumes", not paused)
	# Held finger across a pause: steering returns as soon as the finger moves.
	touch(Vector2(300, 400), true)
	await frames(5)
	await press_escape()
	await press_escape()
	touch_drag(Vector2(302, 400))
	await frames(5)
	check("finger held across a pause steers again", main.player.touching and main.player.velocity.length() > 1.0)
	touch(Vector2(302, 400), false)
	# While dizzy.
	main.player.get_caught(main.player.global_position + Vector3(-1, 0, 0))
	await frames(10)
	await press_escape()
	var left: float = main.player._stun_t
	await frames(20)
	check("dizzy timer freezes while paused", paused and is_equal_approx(left, main.player._stun_t))
	await press_escape()
	await seconds(2.4)
	check("recovers after pausing while dizzy", not main.player.stunned and not paused)
	main._show_win()
	await press_escape()
	check("Esc cannot dismiss the win screen", paused and main.win_layer.visible and not main.pause_layer.visible)
	paused = false

## Put the Hunter all around the chicken, in many places, and watch how each encounter starts.
func test_fairness() -> void:
	print("\n== Hunter fairness: nothing starts unseen ==")
	await new_game(true)
	var h = main.hunter
	var p = main.player
	var starts := {"on": 0, "off": 0}
	h.state_changed.connect(func(s: int) -> void:
		if s == h.State.NOTICE:
			starts["on" if main.is_on_screen(h.global_position, 0.0) else "off"] += 1)
	var cone_bad := 0
	var cone_n := 0
	var suspicious := 0
	var unmarked := 0
	var threat_frames := 0
	var wrong_way := 0
	var shot_done := false
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180
	for spot in [Vector2(0, 2), Vector2(-3, 7.5), Vector2(6, 6), Vector2(15, 6.5), Vector2(-16, -1), Vector2(14, 0.5), Vector2(0, -3.8), Vector2(-9, -4)]:
		h.enabled = false
		p.stunned = false
		place_player(Vector3(spot.x, 0, spot.y))
		await seconds(2.0)
		for k in 8:
			var a := TAU * k / 8.0
			for dist in [5.0, 8.0, 10.0]:
				var hp: Vector2 = spot + Vector2(cos(a), sin(a)) * dist
				if absf(hp.x) > 21.0 or absf(hp.y) > 15.0 or main._is_blocked(hp, 0.6) or main.is_in_patch(hp, 0.6):
					continue
				place_player(Vector3(spot.x, 0, spot.y))
				var pv := Vector3(spot.x, 0, spot.y)
				var hv := Vector3(hp.x, 0, hp.y)
				# Range and cone, checked against the design numbers: 9 m, 70 degrees each side.
				for turn in [0.0, 60.0, 80.0, 180.0]:
					h.teleport(hv, hv + (pv - hv).rotated(Vector3.UP, deg_to_rad(turn)))
					var blocked: bool = main.is_hidden_from(hp, spot) or not h.world_los(p.global_position)
					cone_n += 1
					if h.can_notice() != (dist < 9.0 and turn < 70.0 and not blocked):
						cone_bad += 1
				h.teleport(hv, pv)
				h.catch_enabled = false
				h.enabled = true
				for i in 150:
					await physics_frame
					if h.state == h.State.SUSPICIOUS and i < 5:
						suspicious += 1
					if h.is_threat() and not main.is_on_screen(h.global_position):
						threat_frames += 1
						if threat_frames % 3 == 0:
							await process_frame
							if h.is_threat() and not main.is_on_screen(h.global_position):
								if not main.hunter_marker.visible:
									await process_frame  # one frame to appear is fine
									if h.is_threat() and not main.is_on_screen(h.global_position) and not main.hunter_marker.visible:
										unmarked += 1
								var south: bool = h.global_position.z > p.global_position.z + 2.0
								var dir: Vector2 = main.hunter_marker.placement()[1]
								if south and dir.y <= 0.0:
									wrong_way += 1
								if not shot_done and h.state == h.State.SUSPICIOUS:
									shot_done = true
									await shot("20_marker")
					if h.state == h.State.CHASE:
						break
				h.enabled = false
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	check("notice range and cone match the design (9 m, 70 deg)", cone_bad == 0 and cone_n > 200, "%d wrong of %d" % [cone_bad, cone_n])
	check("many encounters were tested", starts.on > 25, str(starts.on))
	check("the warning NEVER starts off-screen", starts.off == 0, "%d off, %d on" % [starts.off, starts.on])
	check("spotted from off-screen he comes to look instead", suspicious > 0)
	check("off-screen threat is always marked", threat_frames > 30 and unmarked == 0, "%d unmarked of %d frames" % [unmarked, threat_frames])
	check("marker points the right way", wrong_way == 0)
	var icon_cut := 0
	for d in [3.0, 4.0, 5.0]:
		h.enabled = false
		place_player(Vector3(14, 0, 0.5))
		await seconds(0.8)
		h.catch_enabled = false
		h.teleport(Vector3(14, 0, 0.5 - d), Vector3(14, 0, 0.5))
		h.enabled = true
		await frames(6)
		var y: float = main.camera.unproject_position(h._icon.global_position + Vector3(0, 0.4, 0)).y
		if h.state != h.State.NOTICE or y < 0.0:
			icon_cut += 1
	check("in view to the north: warns at once, with the icon on screen", icon_cut == 0, "%d of 3 wrong" % icon_cut)

## The Hunter really is driven at every patch; the chicken stands just inside, then just outside, the edge.
func test_patch_edges() -> void:
	print("\n== hiding patch edges ==")
	await new_game(true)
	var h = main.hunter
	var p = main.player
	var entered := 0
	var caught_in := 0
	var caught_out := 0
	var n := 0
	for pt in main.hiding_patches:
		var c := Vector2(pt.x, pt.y)
		var open := Vector2.ZERO
		for k in 16:
			var d := Vector2.from_angle(TAU * k / 16.0)
			var clear := true
			for r in [2.6, 3.5, 4.5]:
				var q: Vector2 = c + d * r
				clear = clear and not main._is_blocked(q, 0.6) and absf(q.x) < 21.5 and absf(q.y) < 15.5
			if clear:
				open = d
				break
		if open == Vector2.ZERO:
			continue
		n += 1
		var far := c + open * 4.5
		h.teleport(Vector3(far.x, 0, far.y), Vector3(c.x, 0, c.y))
		h.enabled = false
		for i in 70:
			await physics_frame
			h._walk(Vector3(c.x, 0, c.y), 6.3, 1.0 / 60.0)
			if p2(h.global_position).distance_to(c) < main.HIDE_RADIUS:
				entered += 1
				break
		for inside in [true, false]:
			var at: Vector2 = c + open * (1.7 if inside else 2.6)
			var hp: Vector2 = c + open * (2.3 if inside else 4.5)
			p.stunned = false
			p._stun_t = 0.0
			p._invuln_t = 0.0
			place_player(Vector3(at.x, 0, at.y))
			h.teleport(Vector3(hp.x, 0, hp.y), Vector3(at.x, 0, at.y))
			h.enabled = true
			h.force_chase()
			for i in 60:
				await physics_frame
				if p.stunned:
					if inside: caught_in += 1
					else: caught_out += 1
					break
			h.enabled = false
	check("all 8 patches can be approached", n == 8, str(n))
	check("Hunter never enters a patch", entered == 0)
	check("chicken just inside the edge is never caught", caught_in == 0, "%d of %d" % [caught_in, n])
	check("control: just outside it always is", caught_out == n, "%d of %d" % [caught_out, n])

## Buildings must read from the real gameplay camera, and must not hide playable ground.
func test_camera_composition() -> void:
	print("\n== camera composition ==")
	await new_game(false)
	var cam: Camera3D = main.camera
	var view := root.get_visible_rect()
	var worst := 1e9
	for off in [Vector3.ZERO, Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, -2.5), Vector3(0, 0, 2)]:
		place_player(YARD + off)
		await seconds(1.0)
		var ridge := cam.unproject_position(Vector3(main.BARN_CENTER.x, main.BARN_RIDGE, main.BARN_CENTER.y + main.BARN_HALF.y))
		worst = minf(worst, ridge.y)
	check("top of the barn front is on screen all over the yard", worst > 0.0, "worst y %.0f px" % worst)
	var hidden := 0
	var n := 0
	var where := ""
	for x in range(-19, 20, 2):
		for z in range(-14, 15, 2):
			if main._is_blocked(Vector2(x, z), 0.5):
				continue
			place_player(Vector3(x, 0, z))
			main.set_process(false)
			var f := Vector3(clampf(x, -16, 16), 0.45, clampf(z, -10, 10))
			cam.rotation_degrees.x = main.CAM_TILT
			cam.position = f + main.CAM_OFFSET
			await physics_frame
			n += 1
			# Buildings only: a box as tall as the barn. A ray from the camera to the chicken must not cross it.
			var b: Vector2 = main.BARN_CENTER
			var half: Vector2 = main.BARN_HALF
			var box := AABB(Vector3(b.x - half.x, 0, b.y - half.y), Vector3(half.x * 2, main.BARN_RIDGE, half.y * 2))
			if box.intersects_segment(cam.position, Vector3(x, 0.7, z)) or not view.has_point(cam.unproject_position(Vector3(x, 0.7, z))):
				hidden += 1
				where += " (%d,%d)" % [x, z]
	main.set_process(true)
	check("the barn hides the chicken nowhere", hidden == 0, "%d of %d spots%s" % [hidden, n, where])

## Every place a worm can appear must be walkable from the yard, with room to spare.
func test_reachable() -> void:
	print("\n== every worm can be reached ==")
	await new_game(false)
	const STEP := 0.25
	const CLEARANCE := 0.6             # the chicken's radius is 0.4
	var seen := {}
	var start := Vector2i(roundi(YARD.x / STEP), roundi(YARD.z / STEP))
	var open: Array[Vector2i] = [start]
	seen[start] = true
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			var at := Vector2(n) * STEP
			if seen.has(n) or absf(at.x) > 23.4 or absf(at.y) > 17.4:
				continue
			if main._is_blocked(at, CLEARANCE) and at.distance_to(p2(YARD)) >= 3.0:
				continue
			seen[n] = true
			open.append(n)
	var lost := 0
	var where := ""
	for i in 3000:
		var p: Vector2 = main._random_free_point(1.0)
		if not seen.has(Vector2i((p / STEP).round())):
			lost += 1
			if lost < 6:
				where += " " + str(p)
	check("3000 random worm places are all reachable", lost == 0, "%d not reachable%s" % [lost, where])

# ---------------------------------------------------------------- tests

func test_gameplay() -> void:
	print("\n== gameplay (Hunter off): facing, mouse-hold, worms, pause, win ==")
	await new_game(false)
	var p = main.player
	var cam: Camera3D = main.camera
	await shot("01_start")
	main.set_process(false)
	var keep_pos := cam.position
	var keep_rot := cam.rotation_degrees
	cam.position = Vector3(0, 52, 22)
	cam.rotation_degrees = Vector3(-68, 0, 0)
	await shot("00_overview")
	cam.position = keep_pos
	cam.rotation_degrees = keep_rot
	main.set_process(true)
	# Mouse hold toward world +X: chicken should move +X and face +X.
	var start: Vector3 = p.global_position
	var sp := cam.unproject_position(start + Vector3(6, 0, 0))
	mouse(sp, true)
	for i in 6:
		await frames(10)
		drag(sp)
	await frames(20)
	var moved: Vector3 = p.global_position - start
	var model: Node3D = p._model
	var fwd: Vector3 = (model.global_transform.basis * model.get_child(0).transform.basis * Vector3(0, 0, 1)).normalized()
	check("mouse hold moves chicken toward the cursor (+X)", moved.x > 4.0 and absf(moved.z) < 2.0, str(moved))
	check("chicken faces its movement direction", fwd.dot(Vector3.RIGHT) > 0.95, str(fwd))
	check("run animation while moving", p._current_anim == "run")
	await shot("02_moving_east")
	mouse(sp, false)
	await frames(10)
	check("idle animation after release", p._current_anim == "idle")
	# Collect worms. Carried worms are only coins once the chicken is in the barn yard.
	var all := worms()
	check("10 worms on the farm (some may already be carried)", all.size() + main.carried == 10, "%d on field + %d carried" % [all.size(), main.carried])
	var shot3 := false
	var paused_checked := false
	for w in all:
		if not is_instance_valid(w):
			continue
		place_player(w.global_position)
		await frames(6)
		if main.carried == 3 and not shot3:
			shot3 = true
			await shot("03_three_carried")
		if main.carried >= 4 and not paused_checked:
			paused_checked = true
			main._set_paused(true)
			await frames(5)
			check("pause overlay shows and freezes the tree", main.pause_layer.visible and paused)
			await shot("04_paused")
			main._set_paused(false)
		if main.carried >= 5:
			place_player(YARD)
			await frames(6)
	place_player(YARD)
	await frames(10)
	check("all worms banked -> win overlay", main.win_layer.visible and main.banked == 10, "banked %d" % main.banked)
	await frames(40)
	await shot("05_win")
	# Real clicks: Play again, pause button, Keep playing.
	var old_scene := main.get_instance_id()
	await click(Vector2(640, 440))
	await wait_scene_change(old_scene)
	check("Play again resets the run", main.banked == 0 and main.carried == 0 and not paused and not main.win_layer.visible,
		"banked %d carried %d paused %s win %s" % [main.banked, main.carried, paused, main.win_layer.visible])
	await click(Vector2(1208, 72))
	await frames(5)
	check("pause button click pauses", paused and main.pause_layer.visible, "paused %s overlay %s" % [paused, main.pause_layer.visible])
	await click(Vector2(640, 440))
	await frames(5)
	check("Keep playing resumes", not paused and not main.pause_layer.visible)

func test_constants() -> void:
	print("\n== speeds ==")
	await new_game(false)
	var base: float = main.PlayerScript.SPEED_BASE
	var up: float = main.PlayerScript.SPEED_UPGRADED_MAX
	var chase: float = main.HunterScript.CHASE_SPEED
	check("chase speed is above the chicken's base speed", chase > base, "%.1f > %.1f" % [chase, base])
	check("chase speed is below the chicken's upgraded speed", chase < up, "%.1f < %.1f" % [chase, up])
	check("give-up time is 6 s", main.HunterScript.GIVE_UP_TIME == 6.0)
	check("patrol is slower than the chicken", main.HunterScript.PATROL_SPEED < base)
	check("at least 6 hiding patches", main.hiding_patches.size() >= 6, str(main.hiding_patches.size()))

func test_carry_and_bank() -> void:
	print("\n== carried vs banked ==")
	await new_game(false)
	var ws := field_worms()
	place_player(ws[0].global_position)
	await frames(6)
	place_player(ws[1].global_position)
	await frames(6)
	check("collected worms are carried, not banked", main.carried == 2 and main.banked == 0, "carried %d banked %d" % [main.carried, main.banked])
	check("carried counter shows 2", main.carried_label.text == "2")
	await seconds(0.5)
	check("still carried away from the barn yard", main.carried == 2 and main.banked == 0)
	check("worms on farm = target - carried - banked", worms().size() == 8, str(worms().size()))
	place_player(YARD)
	await frames(6)
	check("reaching the barn yard banks them as coins", main.carried == 0 and main.banked == 2, "carried %d banked %d" % [main.carried, main.banked])
	check("coin counter shows 2 / 10", main.coin_label.text == "2 / 10", main.coin_label.text)

func test_patrol() -> void:
	print("\n== patrol ==")
	await new_game(true)
	var h = main.hunter
	h.set_cooldown(100.0)  # don't let it notice the chicken in this test
	var p0: Vector3 = h.global_position
	var travelled := 0.0
	var last: Vector3 = p0
	for i in 8:
		await seconds(0.75)
		travelled += h.global_position.distance_to(last)
		last = h.global_position
	check("Hunter walks around while patrolling", travelled > 3.0, "%.1f m in 6 s" % travelled)
	check("Hunter stays in PATROL with the chicken far away", h.state == h.State.PATROL)
	check("no warning icon while patrolling", not h.icon_visible())
	await shot("10_hunter_patrol")

func test_notice_chase_give_up() -> void:
	print("\n== notice -> chase -> give up ==")
	await new_game(true)
	var h = main.hunter
	var pair := find_open_pair(5.0)
	check("found an open spot for the test", pair.size() == 2)
	if pair.size() < 2:
		return
	h.enabled = false
	place_player(pair[0])
	await seconds(1.0)  # let the camera arrive: the warning only starts when the Hunter is on screen
	h.enabled = true
	h.catch_enabled = false  # keep the chicken still and uncaught so we can time the states
	h.teleport(pair[1], pair[0])
	await frames(3)
	check("Hunter notices the chicken in view", h.state == h.State.NOTICE, str(h.state))
	check("visible '!' warning icon while noticing", h.icon_visible() and h.icon_text() == "!")
	await seconds(0.5)
	await shot("11_hunter_notice")
	var t0 := Engine.get_physics_frames()
	var max_speed := 0.0
	while h.state == h.State.NOTICE and (Engine.get_physics_frames() - t0) * 1000 / 60 < 3000:
		await physics_frame
	var notice_s := (Engine.get_physics_frames() - t0) / 60.0 + 0.5
	check("warning lasts about 1 s before the chase", notice_s > 0.8 and notice_s < 1.3, "%.2f s" % notice_s)
	check("Hunter is now chasing", h.state == h.State.CHASE)
	var shot_done := false
	while h.state == h.State.CHASE:
		max_speed = maxf(max_speed, h.velocity.length())
		if not shot_done and max_speed > 5.0:
			shot_done = true
			await shot("12_hunter_chase")
		await physics_frame
	check("chase speed is faster than chicken base speed", max_speed > main.PlayerScript.SPEED_BASE, "%.2f" % max_speed)
	check("chase speed is slower than upgraded chicken speed", max_speed < main.PlayerScript.SPEED_UPGRADED_MAX, "%.2f" % max_speed)
	check("gives up after 6 s of chasing", absf(h.last_chase_duration - 6.0) < 0.15, "%.2f s" % h.last_chase_duration)
	check("gave up with a '?' icon", h.state == h.State.GAVE_UP and h.icon_text() == "?")
	await seconds(1.8)
	check("back to patrol, icon gone", h.state == h.State.PATROL and not h.icon_visible())
	await seconds(1.5)
	check("cool-down: does not instantly re-notice the chicken", h.state == h.State.PATROL, str(h.state))

func test_hiding() -> void:
	print("\n== hiding patches ==")
	await new_game(true)
	var h = main.hunter
	var found := find_patch_with_open_side()
	check("found a hiding patch with open ground", found.size() == 2)
	if found.size() < 2:
		return
	var c: Vector2 = found[0]
	var d: Vector2 = found[1]
	var hp := c + d * 7.5
	var hv := Vector3(hp.x, 0.9, hp.y)
	var center := Vector3(c.x, 0.45, c.y)
	# Control: chicken in the open in front of the Hunter -> noticed.
	var open_v := Vector3(c.x + d.x * 3.6, 0.45, c.y + d.y * 3.6)
	place_player(open_v)
	h.catch_enabled = true
	h.teleport(hv, open_v)
	check("control: chicken in the open IS noticeable", h.can_notice())
	# Chicken inside the patch: same Hunter, same facing -> not noticeable.
	place_player(center)
	h.teleport(hv, center)
	check("chicken inside a hiding patch is NOT noticeable", not h.can_notice())
	check("patch blocks line of sight", main.is_hidden_from(p2(hv), c))
	await seconds(2.0)
	check("Hunter does not start a chase on a hidden chicken", h.state == h.State.PATROL, str(h.state))
	await shot("13_hiding")
	# Mid-chase: chicken ducks into the patch edge right next to where the Hunter must stop.
	var edge := Vector3(c.x + d.x * 1.3, 0.45, c.y + d.y * 1.3)
	place_player(open_v)
	h.teleport(hv, open_v)
	h.set_cooldown(0.0)
	await frames(3)
	h.force_chase()
	await seconds(0.4)
	place_player(edge)
	var min_d := 99.0
	var caught := false
	var t0 := Engine.get_physics_frames()
	while h.state == h.State.CHASE and (Engine.get_physics_frames() - t0) * 1000 / 60 < 5000:
		await physics_frame
		min_d = minf(min_d, Vector2(h.global_position.x - c.x, h.global_position.z - c.y).length())
		if main.player.stunned:
			caught = true
	check("Hunter loses a chicken that hides and gives up early", h.state != h.State.CHASE and h.last_chase_duration < 3.5, "%.2f s" % h.last_chase_duration)
	check("a hidden chicken cannot be caught, even at the patch edge", not caught and not main.player.stunned)
	check("Hunter cannot walk into the hiding patch", min_d > main.HIDE_RADIUS, "closest %.2f vs radius %.1f" % [min_d, main.HIDE_RADIUS])

func test_catch() -> void:
	print("\n== caught: drop carried worms, dizzy butt_slide, no game over ==")
	await new_game(false)
	var h = main.hunter
	var p = main.player
	# Bank 1 worm, carry 3.
	var ws := field_worms()
	place_player(ws[0].global_position)
	await frames(6)
	place_player(YARD)
	await frames(6)
	check("setup: 1 banked", main.banked == 1)
	for i in 3:
		place_player(ws[1 + i].global_position)
		await frames(6)
	check("setup: 3 carried", main.carried == 3, str(main.carried))
	var field_before := worms().size()
	var pair := find_open_pair(5.0)
	check("found an open spot for the catch test", pair.size() == 2)
	if pair.size() < 2:
		return
	h.enabled = true
	h.visible = true
	h.catch_enabled = true
	place_player(pair[0])
	h.teleport(pair[1], pair[0])
	var t0 := Engine.get_physics_frames()
	while not p.stunned and (Engine.get_physics_frames() - t0) * 1000 / 60 < 6000:
		await physics_frame
	check("Hunter catches the chicken", p.stunned, "started %s vs %s, now Hunter %s state %d, chicken %s" % [p2(pair[1]), p2(pair[0]), p2(h.global_position), h.state, p2(p.global_position)])
	await frames(10)
	check("carried worms are dropped", main.carried == 0, str(main.carried))
	check("banked coins are safe", main.banked == 1, str(main.banked))
	check("dropped worms are back on the farm", worms().size() == field_before + 3, "%d -> %d" % [field_before, worms().size()])
	check("dizzy butt_slide animation plays", p._current_anim == "butt_slide")
	check("dizzy stars shown", p._stars.visible)
	check("no game over: no overlay, game not paused", not main.win_layer.visible and not main.pause_layer.visible and not paused)
	await seconds(0.8)
	check("dropped worms are not instantly re-collected", main.carried == 0)
	check("Hunter laughs (harmless)", h.state == h.State.LAUGH and h.icon_text() == "Ha!")
	await shot("14_dizzy")
	await seconds(2.0)
	check("chicken recovers", not p.stunned and p._current_anim == "idle")
	check("brief safe period after recovering", not p.is_catchable())
	# Controls work again.
	var cam: Camera3D = main.camera
	var s0: Vector3 = p.global_position
	var target := cam.unproject_position(s0 + Vector3(0, 0, -5))
	mouse(target, true)
	for i in 5:
		await frames(10)
		drag(target)
	mouse(target, false)
	check("chicken can move again after the catch", p.global_position.distance_to(s0) > 1.0 and not p.stunned, "%.1f m" % p.global_position.distance_to(s0))
	await shot("15_after_catch")

## Diagnostic: repeat pause/resume clicks (with and without a scene reload) to look for flaky UI input.
func test_ui_repeat() -> void:
	print("\n== ui repeat ==")
	await new_game(false)
	for i in 6:
		await click(Vector2(1208, 72))
		await frames(3)
		check("plain pause click #%d" % i, paused and main.pause_layer.visible)
		await click(Vector2(640, 440))
		await frames(3)
		check("plain resume click #%d" % i, not paused)
	for i in 4:
		main._show_win()
		await frames(40)
		var old_scene := main.get_instance_id()
		await click(Vector2(640, 440))
		await wait_scene_change(old_scene)
		await click(Vector2(1208, 72))
		await frames(3)
		check("pause click after reload #%d" % i, paused and main.pause_layer.visible, "paused %s hovered=%s" % [paused, root.gui_get_hovered_control()])
		await click(Vector2(640, 440))
		await frames(3)
