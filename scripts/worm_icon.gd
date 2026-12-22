extends Control
## Little pink worm drawn in code, used as the HUD icon.

func _draw() -> void:
	var col := Color("ff7d96")
	var pts := PackedVector2Array()
	for i in 20:
		var f := float(i) / 19.0
		pts.append(Vector2(10.0 + f * (size.x - 20.0), size.y * 0.5 + sin(f * TAU) * size.y * 0.2))
	draw_polyline(pts, col, 14.0, true)
	var head: Vector2 = pts[pts.size() - 1]
	draw_circle(head, 10.0, col)
	draw_circle(head + Vector2(3, -3), 2.5, Color.BLACK)
