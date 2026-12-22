extends SceneTree
## Measures what the renderer really draws, and which objects cause it. Needs a window:
##   Godot_console.exe --path . --resolution 1280x720 [--gpu-index 1] --script res://tools/perf.gd
## "drawn" counts come from the renderer after culling and include shadow passes. "source" is every mesh once per instance.

func _initialize() -> void:
	_run.call_deferred()

func tris(mi: MeshInstance3D) -> int:
	var n := 0
	for i in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(i)
		n += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
	return n

func draws() -> Vector2i:
	for i in 5:
		await process_frame
	return Vector2i(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))

func _run() -> void:
	seed(1)
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.hunter.enabled = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var groups := {}
	var total := 0
	var sun: DirectionalLight3D = m.find_children("*", "DirectionalLight3D", true, false)[0]
	for n in m.find_children("*", "GeometryInstance3D", true, false):
		var t := 0
		if n is MeshInstance3D and n.mesh != null:
			t = tris(n)
		elif n is MultiMeshInstance3D and n.multimesh != null:
			for i in n.multimesh.mesh.get_surface_count():
				t += n.multimesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size() / 3
			t *= n.multimesh.instance_count
		var top: Node = n
		while top.get_parent() != m:
			top = top.get_parent()
		var key := "ground, discs, barn"
		if top.get_script() != null:
			key = top.get_script().resource_path.get_file().get_basename()
		elif top.scene_file_path != "":
			key = top.scene_file_path.get_file().get_basename().split("_")[0]
		elif n is MultiMeshInstance3D:
			key = "multimesh"
		if not groups.has(key):
			groups[key] = {"nodes": [], "tris": 0}
		groups[key].nodes.append(n)
		groups[key].tris += t
		total += t
	print("GPU  ", RenderingServer.get_video_adapter_name(), "  size ", root.size, "  nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	print("SOURCE triangles in the whole scene: ", total)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for v in [["yard", m.SPAWN], ["garden", Vector3(-13, 0.45, -6)], ["orchard", Vector3(11, 0.45, -6)], ["south", Vector3(3, 0.45, 9)]]:
		m.player.global_position = v[1]
		for i in 60:
			await physics_frame
		var g := 0.0
		var f := 0.0
		for i in 100:
			await process_frame
			g += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			f += Performance.get_monitor(Performance.TIME_PROCESS)
		var all := await draws()
		sun.shadow_enabled = false
		var ns := await draws()
		sun.shadow_enabled = true
		print("VIEW %-8s drawn tris %8d (main pass %7d, shadow passes %7d)  draw calls %4d (main %d)  gpu %.2f ms" % [v[0], all.x, ns.x, all.x - ns.x, all.y, ns.y, g / 100.0])
		if v[0] == "yard":
			var keys := groups.keys()
			keys.sort_custom(func(a, b): return groups[a].tris > groups[b].tris)
			for k in keys.slice(0, 9):
				for n in groups[k].nodes:
					n.layers = 0
				var without := await draws()
				for n in groups[k].nodes:
					n.layers = 1
				print("  GROUP %-20s meshes %4d  source %7d  drawn %7d  draw calls %4d" % [k, groups[k].nodes.size(), groups[k].tris, all.x - without.x, all.y - without.y])
	print("VIDEO MEMORY %.0f MB" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6))
	quit()
