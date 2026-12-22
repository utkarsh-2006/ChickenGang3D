extends SceneTree
## QA driver. Not headless (needs a window):
##   Godot_console.exe --path . --resolution 1280x720 --script res://tools/qa.gd -- res://.tmp/qa-out [gameplay|hunter|all]
## Runs the real main scene, injects mouse input, saves screenshots and prints PASS/FAIL checks.
## Exit code 1 if any check fails.

const YARD := Vector3(0.0, 0.45, 6.0)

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
			if h.world_los(cv):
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
	var ws := worms()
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
	place_player(pair[0])
	h.catch_enabled = false  # keep the chicken still and uncaught so we can time the states
	h.teleport(pair[1], pair[0])
	await frames(3)
	check("Hunter notices the chicken in view", h.state == h.State.NOTICE, str(h.state))
	check("visible '!' warning icon while noticing", h.icon_visible() and h.icon_text() == "!")
	await seconds(0.5)
	await shot("11_hunter_notice")
	var t0 := Time.get_ticks_msec()
	var max_speed := 0.0
	while h.state == h.State.NOTICE and Time.get_ticks_msec() - t0 < 3000:
		await physics_frame
	var notice_s := (Time.get_ticks_msec() - t0) / 1000.0 + 0.5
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
	var t0 := Time.get_ticks_msec()
	while h.state == h.State.CHASE and Time.get_ticks_msec() - t0 < 5000:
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
	var ws := worms()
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
	var t0 := Time.get_ticks_msec()
	while not p.stunned and Time.get_ticks_msec() - t0 < 6000:
		await physics_frame
	check("Hunter catches the chicken", p.stunned)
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
