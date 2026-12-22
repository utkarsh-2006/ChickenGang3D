extends Control
## Little gold coin drawn in code, used as the HUD icon for banked worms.

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.45
	draw_circle(c, r, Color("d9a000"))
	draw_circle(c, r * 0.84, Color("ffcf33"))
	draw_arc(c, r * 0.55, 0.0, TAU, 28, Color("d9a000"), 4.0, true)
	draw_circle(c + Vector2(-r * 0.3, -r * 0.35), r * 0.12, Color(1, 1, 1, 0.7))
