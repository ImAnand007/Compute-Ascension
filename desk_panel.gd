extends Control

signal buy_requested(part_id: String, slot: String)
signal equip_requested(part_id: String, slot: String)
signal projects_requested
signal starter_requested
signal circuit_upgrade_requested(key: String)
signal circuit_fan_requested
signal bench_requested(id: int, choice: int)
signal overdrive_finished(id: int, score: int)
signal event_requested

const World := preload("res://desk_world.gd")
const CircuitView := preload("res://circuit_board_view.gd")
const UI := preload("res://ui_theme.gd")
const INK := UI.TEXT
const MUTED := UI.MUTED
const CYAN := UI.ACCENT
const PANEL := UI.SURFACE
const BORDER := UI.BORDER

var world
var body := BoxContainer.new()
var dock := VBoxContainer.new()
var selector := OptionButton.new()
var title := Label.new()
var status := Label.new()
var hint: Label
var hover_label: Label
var room_button: Button
var desk_button: Button
var scroller := ScrollContainer.new()
var cards := VBoxContainer.new()
var rail: PanelContainer
var selected := ""
var snapshot := {}
var slot_ids := []
var row_signature := ""
var circuit_view: PanelContainer
var circuit_layer: CanvasLayer
var circuit_transition: Tween


func _style(bg: Color, border: Color, radius := 8) -> StyleBoxFlat:
	return UI.surface(bg, border, radius, 10)


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 36
	UI.install_button(button)
	return button


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 10)
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 8)
	column.add_child(toolbar)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_constant_override("separation", 0)
	toolbar.add_child(heading)
	heading.add_child(_label("WORKSPACE  /  01", 11, CYAN))
	heading.add_child(_label("Workshop", 21, INK))
	room_button = _button("Room")
	room_button.toggle_mode = true
	room_button.tooltip_text = "Show the full room"
	room_button.pressed.connect(_room_action.bind("overview"))
	toolbar.add_child(room_button)
	desk_button = _button("Desk")
	desk_button.toggle_mode = true
	desk_button.tooltip_text = "Focus the computing desk"
	desk_button.pressed.connect(_desk_view)
	toolbar.add_child(desk_button)
	selector.item_selected.connect(_on_item_selected)
	selector.custom_minimum_size = Vector2(132, 36)
	selector.tooltip_text = "Select a device to inspect"
	toolbar.add_child(selector)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(stage)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size = Vector2(240, 160)
	stage.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	frame.add_child(viewport)
	world = World.new()
	viewport.add_child(world)
	world.device_chosen.connect(_device_chosen)
	world.device_hovered.connect(_device_hovered)
	world.room_action_chosen.connect(_room_action)
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", UI.surface(Color("1a202deb"), UI.BORDER, 9, 7))
	stage.add_child(badge)
	badge.position = Vector2(10, 10)
	badge.size = Vector2(205, 32)
	hover_label = _label("●  LIVE 3D  ·  Select a device", 12, INK)
	hover_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	hover_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(hover_label)
	rail = PanelContainer.new()
	rail.add_theme_stylebox_override("panel", _style(PANEL, UI.BORDER, 12))
	stage.add_child(rail)
	rail.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	rail.offset_left = -280
	rail.visible = false
	rail.add_child(dock)
	dock.add_theme_constant_override("separation", 8)
	var rail_header := HBoxContainer.new()
	dock.add_child(rail_header)
	var rail_title := _label("DEVICE INSPECTOR", 12, CYAN)
	rail_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail_header.add_child(rail_title)
	var close := _button("×")
	close.tooltip_text = "Close inspector"
	close.pressed.connect(_desk_view)
	rail_header.add_child(close)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock.add_child(title)
	status.add_theme_font_size_override("font_size", 13)
	status.add_theme_color_override("font_color", MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock.add_child(status)
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock.add_child(scroller)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 8)
	scroller.add_child(cards)
	var projects := _button("Open projects")
	projects.pressed.connect(func(): projects_requested.emit())
	dock.add_child(projects)
	hint = _label(
		"Click to inspect   ·   Left-drag to pan   ·   Right-drag to orbit   ·   Scroll to zoom",
		13,
		MUTED
	)
	column.add_child(hint)
	resized.connect(_resize_layout)
	_resize_layout()
	_render()
	_update_view_buttons()


func _resize_layout() -> void:
	if is_instance_valid(rail):
		rail.offset_left = -minf(280, maxf(150, size.x * 0.45))


func _desk_view() -> void:
	_select("")
	if is_instance_valid(world):
		world.set_focus("")
	_update_view_buttons()


func _device_hovered(slot: String) -> void:
	if not is_instance_valid(hover_label):
		return
	var info: Dictionary = snapshot.get("slots", {}).get(slot, {})
	hover_label.text = (
		"●  Inspect " + str(info.get("name", slot).to_lower()).left(22)
		if not slot.is_empty()
		else "●  LIVE 3D  ·  Select a device"
	)


func _update_view_buttons() -> void:
	if not is_instance_valid(room_button) or not is_instance_valid(desk_button):
		return
	var room_active: bool = (
		selected.is_empty() and is_instance_valid(world) and world.room_view == "overview"
	)
	room_button.set_pressed_no_signal(room_active)
	desk_button.set_pressed_no_signal(not room_active)


func _device_chosen(slot: String) -> void:
	if slot == "processor":
		open_circuit()
	else:
		_select(slot)


func open_circuit() -> void:
	if is_instance_valid(circuit_view):
		return
	if is_instance_valid(world):
		world.set_focus("processor")
	# Escape the clipping of the workshop scroll container during the zoom.
	circuit_layer = CanvasLayer.new()
	circuit_layer.layer = 10
	add_child(circuit_layer)
	circuit_view = CircuitView.new()
	circuit_view.visible = false
	circuit_layer.add_child(circuit_view)
	circuit_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	circuit_view.back_requested.connect(close_circuit)
	circuit_view.upgrade_requested.connect(func(key: String): circuit_upgrade_requested.emit(key))
	circuit_view.fan_requested.connect(func(): circuit_fan_requested.emit())
	circuit_view.event_requested.connect(func(): event_requested.emit())
	circuit_view.bench_requested.connect(
		func(id: int, choice: int): bench_requested.emit(id, choice)
	)
	circuit_view.overdrive_finished.connect(overdrive_finished.emit)
	circuit_view.set_telemetry(snapshot.get("circuit", {}))
	circuit_transition = create_tween()
	circuit_transition.tween_interval(0.55)
	circuit_transition.tween_callback(_show_circuit)


func _show_circuit() -> void:
	if not is_instance_valid(circuit_view):
		return
	circuit_view.modulate.a = 0.0
	circuit_view.visible = true
	var fade := create_tween()
	fade.tween_property(circuit_view, "modulate:a", 1.0, 0.25)


func close_circuit() -> void:
	if is_instance_valid(circuit_transition):
		circuit_transition.kill()
	if is_instance_valid(circuit_layer):
		circuit_layer.queue_free()
	circuit_layer = null
	circuit_view = null
	_select("")
	if is_instance_valid(world):
		world.set_focus("")


func _unhandled_input(event: InputEvent) -> void:
	if (
		is_instance_valid(circuit_view)
		and event is InputEventKey
		and event.pressed
		and not event.echo
		and event.keycode == KEY_ESCAPE
	):
		get_viewport().set_input_as_handled()
		close_circuit()


func _room_action(action: String) -> void:
	_select("")
	if is_instance_valid(world):
		world.set_room_view(action)
	_update_view_buttons()


func set_snapshot(data: Dictionary) -> void:
	snapshot = data
	if not is_node_ready():
		return
	if is_instance_valid(world):
		world.set_configuration(data.get("equipped", {}), data.get("equipment_names", {}))
		world.set_circuit_telemetry(data.get("circuit", {}))
	if is_instance_valid(circuit_view):
		circuit_view.set_telemetry(data.get("circuit", {}))
	var new_ids: Array = data.get("slot_ids", [])
	if slot_ids != new_ids:
		slot_ids = new_ids.duplicate()
		selector.clear()
		selector.add_item("Desk overview")
		for slot in slot_ids:
			selector.add_item(str(data["slots"][slot]["name"]))
		_select(selected if selected in slot_ids else "")
	else:
		_render()


func _on_item_selected(index: int) -> void:
	_select(str(slot_ids[index - 1]) if index > 0 and index <= slot_ids.size() else "")


func _select(slot: String) -> void:
	selected = slot
	if is_instance_valid(rail):
		rail.visible = slot != ""
	if is_instance_valid(world) and (slot != "" or world.room_view != "overview"):
		world.set_focus(slot)
	if slot_ids.has(slot):
		selector.select(slot_ids.find(slot) + 1)
	else:
		selector.select(0)
	row_signature = ""
	_render()
	_update_view_buttons()
	if is_instance_valid(scroller):
		scroller.scroll_vertical = 0


func _render() -> void:
	if not is_node_ready() or snapshot.is_empty():
		return
	var info: Dictionary = snapshot.get("slots", {}).get(selected, {})
	title.text = str(info.get("name", "Your computing desk"))
	status.text = str(info.get("role", "Select a device in the scene or choose one from the list."))
	if not info.is_empty():
		status.text += "\nInstalled: " + str(info.get("installed", "Empty"))
		if str(snapshot.get("status", "")).begins_with("Build warnings:"):
			status.text += "\n" + str(snapshot["status"])
	else:
		status.text += "\n" + str(snapshot.get("status", ""))
	var rows: Array = info.get("options", [])
	var signature := JSON.stringify(
		[selected, rows, snapshot.get("overview", "") if selected == "" else ""]
	)
	if signature == row_signature:
		return
	row_signature = signature
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	if selected == "":
		cards.add_child(_label("FIRST STEPS", 12, CYAN))
		(
			cards
			. add_child(
				_label(
					str(
						(
							snapshot
							. get(
								"overview",
								"Start with the calculator, then unlock components as your computing era advances."
							)
						)
					),
					14,
					INK
				)
			)
		)
		var inspect := _button("Inspect processor")
		inspect.pressed.connect(_select.bind("processor"))
		cards.add_child(inspect)
		var starter := _button("Run starter contract")
		starter.pressed.connect(func(): starter_requested.emit())
		cards.add_child(starter)
		return
	if selected == "processor":
		var lab := _button("Open live circuit")
		lab.add_theme_stylebox_override("normal", UI.surface(Color("284553"), UI.ACCENT, 8, 10))
		lab.pressed.connect(open_circuit)
		cards.add_child(lab)
	for option in rows:
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _style(UI.RAISED, BORDER, 10))
		cards.add_child(panel)
		var stack := VBoxContainer.new()
		panel.add_child(stack)
		stack.add_child(_label(str(option["name"]), 15, INK))
		stack.add_child(_label(str(option["description"]), 12, MUTED))
		stack.add_child(_label(str(option["detail"]), 13, CYAN))
		if not str(option.get("reason", "")).is_empty():
			stack.add_child(_label(str(option["reason"]), 12, MUTED))
		var action := _button(str(option["action"]))
		action.disabled = not bool(option["enabled"])
		var id := str(option["id"])
		if bool(option["equip"]):
			action.pressed.connect(func(): equip_requested.emit(id, selected))
		else:
			action.pressed.connect(func(): buy_requested.emit(id, selected))
		stack.add_child(action)
