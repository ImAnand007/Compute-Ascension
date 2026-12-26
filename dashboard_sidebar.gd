extends PanelContainer

signal open_menu
signal navigate(section: String)
signal inspect_device(slot: String)
signal run_starter

const Menu := preload("res://section_menu.gd")
const UI := preload("res://ui_theme.gd")

var side := "left"
var menu_button: Button
var menu_label: Label
var menu_icon: Control
var mission_count: Label
var mission_bar: ProgressBar
var content := VBoxContainer.new()
var wallet_label: Label
var core_label: Label
var lifetime_label: Label
var details := VBoxContainer.new()
var signature := ""


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _ready() -> void:
	add_theme_stylebox_override("panel", UI.surface(UI.SURFACE, UI.BORDER, 14, 12))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	scroll.add_child(content)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	if side == "left":
		content.add_child(_label("WORKSPACE", 11, UI.ACCENT))
		menu_button = Button.new()
		menu_button.custom_minimum_size.y = 44
		UI.install_button(menu_button)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		menu_button.add_child(row)
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 9
		row.offset_right = -9
		row.offset_top = 6
		row.offset_bottom = -6
		menu_icon = Menu.make_icon("workshop", UI.ACCENT, 21)
		row.add_child(menu_icon)
		menu_label = _label("Workshop  ▾", 15, UI.TEXT)
		menu_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		menu_label.clip_text = true
		menu_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		menu_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(menu_label)
		menu_button.tooltip_text = "Browse all workspaces"
		menu_button.pressed.connect(func(): open_menu.emit())
		content.add_child(menu_button)
		mission_count = _label("", 13, UI.MUTED)
		content.add_child(mission_count)
		mission_bar = ProgressBar.new()
		mission_bar.show_percentage = false
		mission_bar.custom_minimum_size.y = 5
		mission_bar.add_theme_stylebox_override(
			"background", UI.surface(UI.RAISED, UI.BORDER, 3, 0)
		)
		mission_bar.add_theme_stylebox_override("fill", UI.surface(UI.ACCENT, UI.ACCENT, 3, 0))
		content.add_child(mission_bar)
	else:
		content.add_child(_label("RESOURCES", 11, UI.ACCENT))
		wallet_label = Label.new()
		core_label = Label.new()
		lifetime_label = Label.new()
		_add_currency("coin", "Compute", wallet_label, UI.GOLD)
		_add_currency("gem", "Quantum cores", core_label, UI.VIOLET)
		_add_currency("check", "Lifetime compute", lifetime_label, UI.GREEN)
	content.add_child(HSeparator.new())
	content.add_child(details)
	details.add_theme_constant_override("separation", 8)


func _add_currency(icon: String, caption: String, value: Label, color: Color) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.surface(UI.RAISED, UI.BORDER, 10, 9))
	content.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	row.add_child(Menu.make_icon(icon, color, 22))
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 0)
	row.add_child(stack)
	stack.add_child(_label(caption, 12, UI.MUTED))
	value.add_theme_font_size_override("font_size", 17)
	value.add_theme_color_override("font_color", color)
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stack.add_child(value)


func update_dashboard(data: Dictionary) -> void:
	if not is_node_ready():
		return
	if side == "left":
		menu_label.text = Menu.section_name(str(data["section"])) + "  ▾"
		mission_count.text = "Mission progress  %s" % str(data["mission_progress"])
		var parts := str(data["mission_progress"]).split("/")
		if parts.size() == 2:
			mission_bar.max_value = maxf(1, float(parts[1].strip_edges()))
			mission_bar.value = float(parts[0].strip_edges())
		menu_icon.kind = str(data["section"])
		menu_icon.queue_redraw()
	else:
		wallet_label.text = str(data["wallet"])
		core_label.text = str(data["cores"])
		lifetime_label.text = str(data["lifetime"])
	var groups: Array = data["missions"] if side == "left" else data["records"]
	var next_signature := JSON.stringify(groups)
	if next_signature == signature:
		return
	signature = next_signature
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	for group in groups:
		details.add_child(_label(str(group[0]).to_upper(), 11, UI.ACCENT))
		if group[1].is_empty():
			details.add_child(_label("Nothing here yet", 13, UI.MUTED))
		for item in group[1]:
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", UI.surface(UI.RAISED, UI.BORDER, 10, 9))
			details.add_child(card)
			var stack := VBoxContainer.new()
			stack.add_theme_constant_override("separation", 5)
			card.add_child(stack)
			var title_row := HBoxContainer.new()
			title_row.add_theme_constant_override("separation", 6)
			stack.add_child(title_row)
			title_row.add_child(
				Menu.make_icon(
					str(item.get("icon", "quest")),
					UI.GREEN if item.get("done", false) else UI.GOLD,
					17
				)
			)
			var title := _label(str(item["title"]), 15, UI.TEXT)
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title_row.add_child(title)
			stack.add_child(_label(str(item["detail"]), 13, UI.MUTED))
			if side == "left" and item.has("section"):
				var go := Button.new()
				go.text = (
					"Run contract"
					if item.get("action", "") == "starter"
					else (
						"Inspect device"
						if item.has("slot")
						else "Open " + Menu.section_name(str(item["section"]))
					)
				)
				go.add_theme_font_size_override("font_size", 13)
				UI.install_button(go)
				if item.get("action", "") == "starter":
					go.pressed.connect(func(): run_starter.emit())
				elif item.has("slot"):
					go.pressed.connect(func(): inspect_device.emit(str(item["slot"])))
				else:
					go.pressed.connect(func(): navigate.emit(str(item["section"])))
				stack.add_child(go)
