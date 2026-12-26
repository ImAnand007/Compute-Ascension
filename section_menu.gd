extends Control

signal selected(section: String)

const Icon := preload("res://section_icon.gd")
const UI := preload("res://ui_theme.gd")
const SECTIONS := [
	["workshop", "Workshop", "3D workspace"],
	["compute", "Compute", "Production grid"],
	["research", "Research", "Permanent upgrades"],
	["crew", "Specialists", "Hire and activate"],
	["expeditions", "Expeditions", "Timed missions"],
	["challenges", "Challenges", "Special objectives"],
	["prestige", "Prestige", "Ascend and reset"],
	["circuit", "Computer lab", "Live circuit"],
	["overdrive", "Overdrive", "Timed PC builds"],
	["assembly", "Parts lab", "Assembly tools"],
	["projects", "Projects", "Lab workloads"],
	["settings", "Settings", "Game preferences"]
]
const INK := UI.TEXT
const ACCENT := UI.ACCENT

var active := "workshop"
var anchor_rect := Rect2()
var panel := PanelContainer.new()
var first_button: Button
var search := LineEdit.new()
var entries := GridContainer.new()
var buttons := {}


static func section_name(id: String) -> String:
	for entry in SECTIONS:
		if entry[0] == id:
			return entry[1]
	return id.capitalize()


static func make_icon(id: String, color: Color, extent: float = 22.0) -> Control:
	var icon := Icon.new()
	icon.kind = id
	icon.ink = color
	icon.custom_minimum_size = Vector2.ONE * extent
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


static func box(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	return UI.surface(bg, border, radius, 10)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.035, 0.065, 0.58)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(_backdrop_input)
	add_child(shade)
	panel.add_theme_stylebox_override("panel", UI.surface(UI.SURFACE, UI.BORDER, 16, 16))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var heading := Label.new()
	heading.text = "Control room"
	heading.add_theme_font_size_override("font_size", 21)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.tooltip_text = "Close menu (Esc)"
	close_button.custom_minimum_size = Vector2(36, 34)
	close_button.pressed.connect(close)
	header.add_child(close_button)
	var caption := Label.new()
	caption.text = "Choose a workspace or search sections."
	caption.add_theme_color_override("font_color", UI.MUTED)
	caption.add_theme_font_size_override("font_size", 14)
	column.add_child(caption)
	search.placeholder_text = "Search sections…"
	search.clear_button_enabled = true
	search.custom_minimum_size.y = 38
	search.add_theme_stylebox_override("normal", UI.surface(UI.BACKGROUND, UI.BORDER, 8, 8))
	search.add_theme_stylebox_override("focus", UI.button_focus())
	search.text_changed.connect(_filter)
	search.text_submitted.connect(_submit_search)
	column.add_child(search)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	entries.columns = 2
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("h_separation", 7)
	entries.add_theme_constant_override("v_separation", 7)
	scroll.add_child(entries)
	for entry in SECTIONS:
		var button := Button.new()
		button.custom_minimum_size.y = 54
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.install_button(button)
		if entry[0] == active:
			button.add_theme_stylebox_override("normal", UI.surface(Color("263b49"), ACCENT, 8, 8))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 9)
		button.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		row.add_child(make_icon(str(entry[0]), ACCENT, 22))
		var text := VBoxContainer.new()
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_theme_constant_override("separation", 0)
		row.add_child(text)
		var name_label := Label.new()
		name_label.text = str(entry[1])
		name_label.add_theme_font_size_override("font_size", 15)
		text.add_child(name_label)
		var sub := Label.new()
		sub.text = str(entry[2])
		sub.add_theme_color_override("font_color", UI.MUTED)
		sub.add_theme_font_size_override("font_size", 11)
		text.add_child(sub)
		button.pressed.connect(_choose.bind(str(entry[0])))
		entries.add_child(button)
		buttons[entry[0]] = button
		if entry[0] == active:
			first_button = button
	resized.connect(_position_panel)
	call_deferred("_position_panel")
	search.call_deferred("grab_focus")


func _position_panel() -> void:
	if not is_inside_tree():
		return
	var width := minf(480, maxf(240, size.x - 20))
	var height := minf(530, maxf(160, size.y - 20))
	panel.size = Vector2(width, height)
	panel.position = Vector2(
		clampf(anchor_rect.position.x, 10, maxf(10, size.x - width - 10)),
		clampf(anchor_rect.end.y + 6, 10, maxf(10, size.y - height - 10))
	)


func _filter(query: String) -> void:
	var term := query.strip_edges().to_lower()
	for entry in SECTIONS:
		var haystack := ("%s %s %s" % [entry[0], entry[1], entry[2]]).to_lower()
		buttons[entry[0]].visible = term.is_empty() or haystack.contains(term)


func _submit_search(_query: String) -> void:
	for entry in SECTIONS:
		if buttons[entry[0]].visible:
			_choose(str(entry[0]))
			return


func _choose(id: String) -> void:
	selected.emit(id)


func _backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()


func _input(event: InputEvent) -> void:
	if (
		visible
		and event is InputEventKey
		and event.pressed
		and not event.echo
		and event.keycode == KEY_ESCAPE
	):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	queue_free()
