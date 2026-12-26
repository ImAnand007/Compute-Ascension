extends Control

var kind := "workshop"
var ink := Color("61e4ed")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var scale_factor := minf(size.x, size.y) / 24.0
	if scale_factor <= 0.0:
		return
	draw_set_transform((size - Vector2.ONE * 24.0 * scale_factor) * 0.5, 0.0, Vector2.ONE * scale_factor)
	var c := ink
	var line := func(a: Vector2, b: Vector2): draw_line(a, b, c, 1.7, true)
	var rect := func(x: float, y: float, w: float, h: float): draw_rect(Rect2(x, y, w, h), c, false, 1.7, true)
	match kind:
		"coin":
			draw_circle(Vector2(12, 12), 9, c, false, 1.7, true)
			line.call(Vector2(12, 5), Vector2(12, 19))
			line.call(Vector2(8, 9), Vector2(15, 9))
			line.call(Vector2(9, 15), Vector2(16, 15))
		"gem":
			var gem := PackedVector2Array([Vector2(7, 4), Vector2(17, 4), Vector2(21, 10), Vector2(12, 21), Vector2(3, 10), Vector2(7, 4)])
			draw_polyline(gem, c, 1.7, true)
			line.call(Vector2(3, 10), Vector2(21, 10))
			line.call(Vector2(8, 10), Vector2(12, 21))
		"check":
			draw_circle(Vector2(12, 12), 9, c, false, 1.7, true)
			line.call(Vector2(7, 12), Vector2(10, 15))
			line.call(Vector2(10, 15), Vector2(17, 8))
		"quest":
			rect.call(5, 5, 14, 16)
			rect.call(9, 3, 6, 4)
			line.call(Vector2(8, 11), Vector2(16, 11))
			line.call(Vector2(8, 15), Vector2(14, 15))
		"workshop":
			rect.call(3, 4, 18, 13)
			line.call(Vector2(12, 17), Vector2(12, 20))
			line.call(Vector2(8, 21), Vector2(16, 21))
		"compute":
			rect.call(6, 6, 12, 12)
			rect.call(9, 9, 6, 6)
			for n in [8, 12, 16]:
				line.call(Vector2(n, 3), Vector2(n, 6))
				line.call(Vector2(n, 18), Vector2(n, 21))
				line.call(Vector2(3, n), Vector2(6, n))
				line.call(Vector2(18, n), Vector2(21, n))
		"research":
			line.call(Vector2(9, 3), Vector2(15, 3))
			line.call(Vector2(10, 3), Vector2(10, 10))
			line.call(Vector2(14, 3), Vector2(14, 10))
			line.call(Vector2(10, 10), Vector2(4, 20))
			line.call(Vector2(14, 10), Vector2(20, 20))
			line.call(Vector2(4, 20), Vector2(20, 20))
			line.call(Vector2(7, 15), Vector2(17, 15))
		"crew":
			draw_circle(Vector2(9, 8), 3.5, c, false, 1.7, true)
			draw_arc(Vector2(9, 20), 6, PI, TAU, 20, c, 1.7, true)
			draw_arc(Vector2(16, 8), 3.5, -1.2, 1.2, 12, c, 1.7, true)
			draw_arc(Vector2(16, 20), 5, PI * 1.35, TAU, 12, c, 1.7, true)
		"expeditions":
			draw_circle(Vector2(12, 12), 9, c, false, 1.7, true)
			line.call(Vector2(8, 16), Vector2(11, 10))
			line.call(Vector2(11, 10), Vector2(16, 8))
			line.call(Vector2(16, 8), Vector2(13, 14))
			line.call(Vector2(13, 14), Vector2(8, 16))
		"overdrive":
			draw_arc(Vector2(12, 14), 9, PI * 0.85, PI * 2.15, 32, c, 1.7, true)
			draw_circle(Vector2(12, 14), 2, c)
			line.call(Vector2(12, 14), Vector2(17, 9))
			line.call(Vector2(6, 20), Vector2(18, 20))
		"challenges":
			line.call(Vector2(7, 4), Vector2(17, 4))
			line.call(Vector2(7, 4), Vector2(8, 12))
			line.call(Vector2(17, 4), Vector2(16, 12))
			line.call(Vector2(8, 12), Vector2(16, 12))
			line.call(Vector2(12, 12), Vector2(12, 19))
			line.call(Vector2(7, 20), Vector2(17, 20))
			draw_arc(Vector2(7, 7), 4, PI / 2, PI * 1.5, 12, c, 1.7, true)
			draw_arc(Vector2(17, 7), 4, -PI / 2, PI / 2, 12, c, 1.7, true)
		"prestige":
			var p := PackedVector2Array([Vector2(12, 3), Vector2(21, 11), Vector2(12, 21), Vector2(3, 11), Vector2(12, 3)])
			draw_polyline(p, c, 1.7, true)
			line.call(Vector2(7, 11), Vector2(17, 11))
			line.call(Vector2(12, 3), Vector2(12, 21))
		"assembly", "circuit":
			rect.call(3, 3, 18, 18)
			rect.call(6, 6, 8, 8)
			line.call(Vector2(17, 6), Vector2(17, 15))
			line.call(Vector2(7, 17), Vector2(14, 17))
		"projects":
			line.call(Vector2(3, 7), Vector2(10, 7))
			line.call(Vector2(10, 7), Vector2(12, 10))
			line.call(Vector2(12, 10), Vector2(21, 10))
			line.call(Vector2(21, 10), Vector2(21, 19))
			line.call(Vector2(21, 19), Vector2(3, 19))
			line.call(Vector2(3, 19), Vector2(3, 7))
		"settings":
			draw_circle(Vector2(12, 12), 6, c, false, 1.7, true)
			draw_circle(Vector2(12, 12), 2.5, c, false, 1.7, true)
			for i in range(8):
				var d := Vector2.RIGHT.rotated(TAU * i / 8.0)
				draw_line(Vector2(12, 12) + d * 6, Vector2(12, 12) + d * 9, c, 2, true)
		_:
			for y in [6, 12, 18]:
				line.call(Vector2(4, y), Vector2(20, y))
