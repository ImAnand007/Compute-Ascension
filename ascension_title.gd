extends Control

var face: Font
var elapsed := 0.0
var effects_enabled := true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face = SystemFont.new()
	(face as SystemFont).font_names = PackedStringArray(["Bahnschrift", "Arial", "DejaVu Sans"])
	set_process(true)

func _process(delta: float) -> void:
	elapsed = fmod(elapsed + delta, 5.8)
	if effects_enabled and (elapsed < 0.3 or elapsed > 5.5):
		queue_redraw()
	elif elapsed >= 0.3 and elapsed - delta < 0.3:
		queue_redraw()

func _draw() -> void:
	if face == null:
		return
	var font_size := mini(30, maxi(17, int(size.x / 12.0)))
	var baseline := (size.y - face.get_height(font_size)) * 0.5 + face.get_ascent(font_size)
	var title := "COMPUTE ASCENSION"
	var shift := 0.0
	if effects_enabled and elapsed < 0.18:
		shift = 2.0 if elapsed < 0.09 else -2.0
	draw_string(face, Vector2(1.5 + shift, baseline + 1), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color("e888ad80"))
	draw_string(face, Vector2(-1.5 - shift, baseline - 1), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color("52dceca0"))
	draw_string(face, Vector2(0, baseline), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color("e4f4f4"))
	if effects_enabled and elapsed < 0.18:
		draw_line(Vector2(size.x * 0.19, baseline - 7), Vector2(size.x * 0.39, baseline - 7), Color("62dce980"), 1)
		draw_line(Vector2(size.x * 0.65, baseline - 15), Vector2(size.x * 0.83, baseline - 15), Color("e888ad80"), 1)
