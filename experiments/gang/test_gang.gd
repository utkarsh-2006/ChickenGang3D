extends SceneTree
## Checks and simulated players for the gang experiment (never touches the real game).
##   Godot_console.exe --headless --fixed-fps 60 --path . --script res://experiments/gang/test_gang.gd -- checks
##   ... -- bot <go home at this many animals> <runs> <flee|none>

var main
var bad := 0
var grid := AStarGrid2D.new()

func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	_run.call_deferred()

func check(name: String, ok: bool, detail := "") -> void:
	bad += 0 if ok else 1
	print("PASS  " if ok else "FAIL  ", name, "  (", detail, ")")

func new_game() -> void:
	if main != null:
		paused = false
		main.free()
	main = load("res://experiments/gang/gang.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await physics_frame

func steer(to: Vector2) -> void:
	var p := Vector2(main.player.global_position.x, main.player.global_position.z)
	var aim := p + (to - p).normalized() * 2.2
	main.player.touching = true
	main.player._touch_pos = main.camera.unproject_position(Vector3(aim.x, 0, aim.y))

func recruit(n: int) -> void:
	main.carried = 99
	for a in main.animals:
		if main.gang.size() >= n:
			break
		if a.mode == a.Mode.WILD and main.try_recruit(a):
			a.mode = a.Mode.FOLLOW
			a.position = main.player.position * Vector3(1, 0, 1)
	main.carried = 0

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "bot":
		await bots(int(args[1]), int(args[2]), args[3] == "flee")
	else:
		await checks()
	quit(1 if bad > 0 else 0)

func checks() -> void:
	await new_game()
	main.hunter.enabled = false
	var a = main.animals[0]
	main.player.global_position = Vector3(a.position.x, 0.45, a.position.z)
	await physics_frame
	await physics_frame
	check("no worms: animal refuses", main.gang.is_empty())
	main.carried = 3
	await physics_frame
	await physics_frame
	check("enough worms: animal joins and the worms are spent", main.gang.size() >= 1 and main.carried < 3, "gang %d worms %d" % [main.gang.size(), main.carried])
	# A line of 8 behind a chicken running loops and sharp turns.
	await new_game()
	main.hunter.enabled = false
	main.player.global_position = Vector3(0, 0.45, 2)
	recruit(8)
	var overlap := 0
	var samples := 0
	var jump := 0.0
	var stray := 0.0
	var last := {}
	var route := [Vector2(6, 2.5), Vector2(6, 5), Vector2(-4, 5), Vector2(-4, 2.5), Vector2(6, 3.2), Vector2(-4, 3.6), Vector2(4, 9.5), Vector2(-2, 9)]
	var goal := 0
	for i in 60 * 24:
		var p := Vector2(main.player.global_position.x, main.player.global_position.z)
		if p.distance_to(route[goal]) < 0.7:
			goal = (goal + 1) % route.size()
		steer(route[goal])
		await physics_frame
		main.player.speed_bonus = 0.0
		if i < 180:
			for g in main.gang: last[g] = g.position
			continue
		for x in main.gang.size():
			var g = main.gang[x]
			jump = maxf(jump, g.position.distance_to(last[g]) * 60.0)
			stray = maxf(stray, Vector2(g.position.x, g.position.z).distance_to(g.follow))
			last[g] = g.position
			if x > 0:
				samples += 1
				if g.position.distance_to(main.gang[x - 1].position) < 0.3 * (g.gap + main.gang[x - 1].gap):
					overlap += 1
	check("still 8 in line after 24 s of turns", main.gang.size() == 8 and samples > 8000, "%d samples" % samples)
	check("8 animals keep up", stray < 1.5, "worst distance from place in line %.2f m" % stray)
	check("no teleporting or jerks", jump < 9.0, "fastest %.1f m/s" % jump)
	check("neighbours rarely overlap, even in hairpin turns", overlap < samples * 0.03, "%.2f%% of samples" % (100.0 * overlap / samples))
	check("chicken slows with a long line", main.SLOW_PER_ANIMAL * 8 > 0.5)
	# Hunter.
	check("Hunter sees a line of 8 from further away", main.hunter.notice_range() > 13.0, "%.1f m vs 9.0 alone" % main.hunter.notice_range())
	main.player.global_position = Vector3(2.5, 0.45, 6.5)
	main.hunter.teleport(Vector3(2.5, 0, 12), Vector3(2.5, 0, 6))
	main.gang[-1].position = Vector3(2.5, 0, 9.5)
	check("a hidden chicken's gang gives it away", main.is_hidden_from(Vector2(2.5, 12), Vector2(2.5, 6.5)) and main.hunter.can_see_player(9.0))
	var before: int = main.gang.size()
	main.hunter.enabled = true
	main.hunter.force_chase()
	main.player.touching = false
	for i in 240:
		await physics_frame
		if main.gang.size() < before:
			break
	check("Hunter grabs the tail: only part of the gang is lost", main.gang.size() < before and not main.player.stunned, "%d -> %d" % [before, main.gang.size()])
	# Caught: everyone runs, nobody disappears.
	await new_game()
	main.hunter.enabled = false
	main.player.global_position = Vector3(0, 0.45, 2)
	recruit(5)
	main.player.get_caught(Vector3(0, 0, 3))
	check("caught: the whole gang scatters", main.gang.is_empty())
	for i in 150:
		await physics_frame
	var wild := 0
	for x in main.animals:
		wild += 1 if x.mode == x.Mode.WILD else 0
	check("scattered animals are all back on the farm", wild == main.WILD.size(), str(wild))
	recruit(4)
	main.player.stunned = false
	main.player.global_position = main.SPAWN
	await process_frame
	await process_frame
	check("4 home together score 10", main.banked == 10, str(main.banked))

func cell(v: Vector2) -> Vector2i:
	var c := Vector2i(clampi(roundi(v.x * 2), -46, 46), clampi(roundi(v.y * 2), -34, 34))
	for r in range(0, 7):
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var d := c + Vector2i(x, y)
				if grid.is_in_boundsv(d) and not grid.is_point_solid(d):
					return d
	return c

func bots(home_at: int, runs: int, flee: bool) -> void:
	for r in runs:
		await new_game()
		grid = AStarGrid2D.new()
		grid.region = Rect2i(-46, -34, 93, 69)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		var yard := Vector2(main.SPAWN.x, main.SPAWN.z)
		for x in range(-46, 47):
			for y in range(-34, 35):
				var q := Vector2(x, y) * 0.5
				if main._is_blocked(q, 0.55) and q.distance_to(yard) >= 3.0:
					grid.set_point_solid(Vector2i(x, y))
		var p = main.player
		var h = main.hunter
		var s := {"caught": 0, "lost": 0, "trips": 0, "chases": 0, "big": 0}
		p.caught.connect(func(_f): s.caught += 1)
		main.scattered.connect(func(n): s.lost += n)
		main.delivered.connect(func(n, _pts):
			s.trips += 1
			s.big = maxi(s.big, n))
		h.state_changed.connect(func(st):
			if st == 2: s.chases += 1)
		var t := 0
		while not main.win_layer.visible and t < 60 * 240:
			var pos := Vector2(p.global_position.x, p.global_position.z)
			var goal := yard
			if main.gang.size() < home_at:
				var best := INF
				var cheapest := INF
				for a in main.animals:
					if a.mode != a.Mode.WILD:
						continue
					var at := Vector2(a.position.x, a.position.z)
					cheapest = minf(cheapest, a.cost)
					if a.cost <= main.carried and at.distance_to(pos) < best:
						best = at.distance_to(pos)
						goal = at
				# Pick up a nearby worm first if it is closer, or if no animal is affordable.
				for c in main.get_children():
					if c.get_script() == main.WormScript and not c._done and not c._dropping and main.carried < 6:
						var at := Vector2(c.position.x, c.position.z)
						if at.distance_to(pos) < best:
							best = at.distance_to(pos)
							goal = at
			if flee and h.state == h.State.CHASE:
				var best := INF
				for q in main.hiding_patches + [Vector3(yard.x, yard.y, 0)]:
					var c := Vector2(q.x, q.y)
					var score: float = pos.distance_to(c) - 0.5 * h._flat_dist(Vector3(c.x, 0, c.y))
					if score < best:
						best = score
						goal = c
			var path := grid.get_id_path(cell(pos), cell(goal))
			steer(Vector2(path[4]) * 0.5 if path.size() > 4 else goal)
			await physics_frame
			t += 1
		print("GANG home_at=%d %s time=%.0f won=%s trips=%d biggest=%d caught=%d animals_lost=%d chases=%d" % [
			home_at, "flee" if flee else "none", t / 60.0, main.win_layer.visible, s.trips, s.big, s.caught, s.lost, s.chases])
