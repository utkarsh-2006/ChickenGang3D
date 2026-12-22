extends SceneTree
## Puts two animal GLBs side by side in the real game: same height, light and camera.
##   Godot_console.exe --path . --resolution 1280x720 --script res://tools/compare_sheep.gd -- <left.glb> <right.glb> <output folder>

func _initialize() -> void:
	_run.call_deferred()

func load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(path, st)
	return doc.generate_scene(st)

func box_of(n: Node3D) -> AABB:
	var b := AABB()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		b = b.merge(mi.get_aabb()) if b.size != Vector3.ZERO else mi.get_aabb()
	return b

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	m.hunter.enabled = false
	m.hunter.visible = false
	m.hud.visible = false
	m.player.set_physics_process(false)
	m.player.position = m.SPAWN + Vector3(0, 0, 1.6)
	var pair: Array[Node3D] = []
	for i in 2:
		var s := load_glb(a[i])
		m.add_child(s)
		var b := box_of(s)
		s.scale = Vector3.ONE * 1.3 / b.size.y
		s.position = Vector3(-1.5 + 3.0 * i, 0, m.SPAWN.z - 0.6)
		s.rotation.y = 0.5 - 1.0 * i
		pair.append(s)
	for i in 60:
		await process_frame
	var cam: Camera3D = m.camera
	var shots := {"game": [cam.global_transform, 45.0], "close": [Transform3D(Basis.IDENTITY, Vector3(0, 1.7, m.SPAWN.z + 3.4)).looking_at(Vector3(0, 0.6, m.SPAWN.z - 0.6)), 45.0],
		"side": [Transform3D(Basis.IDENTITY, Vector3(0, 1.2, m.SPAWN.z + 3.2)).looking_at(Vector3(0, 0.6, m.SPAWN.z - 0.6)), 45.0]}
	m.set_process(false)
	for clip in ["rest", "graze"]:
		for s in pair:
			for ap in s.find_children("*", "AnimationPlayer", true, false):
				if clip == "graze" and ap.has_animation("graze"):
					ap.play("graze")
					ap.seek(1.5, true)
					ap.speed_scale = 0.0
		for k in shots:
			if k == "side":
				for i in 2: pair[i].rotation.y = PI * 0.5 * (1 if i == 0 else -1)
			cam.global_transform = shots[k][0]
			cam.fov = shots[k][1]
			m.player.visible = k == "game"
			for i in 4:
				await process_frame
			root.get_texture().get_image().save_png(a[2].path_join("%s_%s.png" % [clip, k]))
			for i in 2: pair[i].rotation.y = 0.5 - 1.0 * i
	quit()
