extends Control
## Points at the Hunter from the edge of the screen whenever he is a threat the player cannot see.
## Blue "?" = he heard something and is coming to look. Yellow "!" = about to chase. Red "!" = chasing.

const EDGE := 64.0
const RADIUS := 38.0

var main
var avoid: Array[Control] = []       # HUD boxes the marker must not cover
var _t := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _process(delta: float) -> void:
	_t += delta
	var h = main.hunter
	visible = h != null and h.visible and h.is_threat() and not main.is_on_screen(h.global_position)
	if visible:
		queue_redraw()

## Where the marker sits, and the direction it points.
func placement() -> Array:
	var view := get_viewport_rect().size
	var cam: Camera3D = main.camera
	var from: Vector2 = cam.unproject_position(main.player.global_position)
	var rel: Vector3 = main.hunter.global_position - main.player.global_position
	# Work out the direction on the ground: projecting a point behind the camera would flip it.
	var step := Vector3(rel.x, 0.0, rel.z).normalized() * 0.5
	var dir: Vector2 = (cam.unproject_position(main.player.global_position + step) - from).normalized()
	var lo := Vector2.ONE * EDGE
	var hi := view - lo
	var p := from.clamp(lo, hi)
	var tx := INF if absf(dir.x) < 0.001 else ((hi.x if dir.x > 0.0 else lo.x) - p.x) / dir.x
	var ty := INF if absf(dir.y) < 0.001 else ((hi.y if dir.y > 0.0 else lo.y) - p.y) / dir.y
	p = (p + dir * maxf(0.0, minf(tx, ty))).clamp(lo, hi)
	for c in avoid:
		var r := c.get_global_rect().grow(RADIUS + 8.0)
		if r.has_point(p):
			p.y = r.end.y
	return [p, dir]

func _draw() -> void:
	var pl := placement()
	var p: Vector2 = pl[0]
	var d: Vector2 = pl[1]
	var s: int = main.hunter.state
	var col := Color("8fd3ff")
	if s == main.HunterScript.State.NOTICE:
		col = Color("ffd400")
	elif s == main.HunterScript.State.CHASE:
		col = Color("ff5a3c")
	var r := RADIUS * (1.0 + 0.08 * sin(_t * 10.0))
	var side := d.orthogonal()
	var ink := Color("2b3a55")
	draw_colored_polygon(PackedVector2Array([p + d * (r + 25.0), p + side * r * 0.85 + d * 8.0, p - side * r * 0.85 + d * 8.0]), ink)
	draw_circle(p, r + 5.0, ink)
	draw_colored_polygon(PackedVector2Array([p + d * (r + 17.0), p + side * r * 0.7 + d * 10.0, p - side * r * 0.7 + d * 10.0]), col)
	draw_circle(p, r, col)
	var text := "?" if s == main.HunterScript.State.SUSPICIOUS else "!"
	var font := get_theme_default_font()
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 52)
	draw_string(font, p + Vector2(-size.x * 0.5, 18.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, ink)
