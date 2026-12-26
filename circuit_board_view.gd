extends PanelContainer

signal back_requested
signal upgrade_requested(key: String)
signal fan_requested
signal event_requested
signal bench_requested(id: int, choice: int)
signal overdrive_finished(id: int, score: int)

const Model := preload("res://circuit_model.gd")
const Lab := preload("res://circuit_lab.gd")
const UI := preload("res://ui_theme.gd")
const TIPS := {
	"overdrive": "Build a test PC and beat five timed challenges. Earn credits for new medals.",
	"cores": "Install one more core on every chip. Each chip holds nine cores.",
	"clock_lvl": "Increase the base clock by 0.20 GHz. Faster clocks produce more heat.",
	"clusters":
	"Add a chip with the same cores, memory and clock. " + "Each chip processes its own requests.",
	"chip_gen":
	"Keep upgrades. Each generation adds two tokens per request and improves clock and heat.",
	"mem_lvl": "Generate one more billing token for every request.",
	"power_lvl": "Supply another 35 W for 0.35 GHz more base clock.",
	"cooling_lvl": "Speed up the fans and lower target heat by 12 percentage points.",
	"fan": "Lower target heat by 20 points for five seconds. Recharges in twelve seconds.",
	"nodes": "Add a GPU rack to the weekly event.",
	"boost": "Improve each GPU's base processing speed by 20%.",
	"gpus": "Add one GPU to each active node.",
	"bench": "Fix eight practice PCs. Each first solution pays 25 credits.",
	"baseline": "Go back to the PC as it was.",
	"prev_case": "Open the previous case.",
	"next_case": "Open the next case.",
	"event": "Run this week's contract. The event continues while you play in the workshop."
}
var canvas := Lab.new()
var buttons := {}
var mount := Control.new()
var telemetry := Model.initial_state()


func _ready() -> void:
	add_theme_stylebox_override("panel", UI.surface(Lab.BASE, UI.BORDER, 12, 6))
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(mount)
	mount.add_child(canvas)
	canvas.arena.finished.connect(overdrive_finished.emit)
	canvas.arena.controls_changed.connect(func(): set_telemetry(telemetry))
	canvas.size = Lab.SIZE
	mount.resized.connect(_layout)
	_layout()
	for key in canvas.areas:
		var button := Button.new()
		var rect: Rect2 = canvas.areas[key]
		button.position = rect.position
		button.size = rect.size
		button.name = key
		button.tooltip_text = TIPS.get(key, "")
		if key in Model.BOARDS:
			button.tooltip_text = "Fill a quadrant for +25% base throughput across all clusters."
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		button.focus_mode = Control.FOCUS_ALL
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style := StyleBoxFlat.new()
			style.set_corner_radius_all(7)
			style.bg_color = Color.TRANSPARENT
			if state == "hover" or state == "pressed":
				style.bg_color = Color(1, 1, 1, 0.1 if state == "hover" else 0.2)
			if state == "focus":
				style.border_color = Lab.CYAN
				style.set_border_width_all(2)
			button.add_theme_stylebox_override(state, style)
		button.pressed.connect(_act.bind(key))
		canvas.add_child(button)
		buttons[key] = button
	set_telemetry(telemetry)


func _layout() -> void:
	var factor := minf(mount.size.x / Lab.SIZE.x, mount.size.y / Lab.SIZE.y)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (mount.size - Lab.SIZE * factor) * 0.5


func select_page(key: String) -> void:
	if key in Lab.TABS:
		canvas.page = Lab.TABS.find(key)
		if key == "overdrive":
			canvas.arena.open()
		else:
			canvas.arena.close()
		if key == "bench" and canvas.trial.is_empty():
			canvas.show_case(Lab.Bench.first_unsolved(int(telemetry.get("bench_mask", 0))))
		set_telemetry(telemetry)

func _act(key: String) -> void:
	if key in Lab.TABS:
		select_page(key)
	elif key in canvas.arena.areas:
		canvas.arena.act(key)
	elif key in Lab.BENCH_KEYS:
		match key:
			"prev_case":
				canvas.show_case(canvas.case_id - 1)
			"next_case":
				canvas.show_case(canvas.case_id + 1)
			"baseline":
				canvas.show_case(canvas.case_id)
			_:
				canvas.show_case(canvas.case_id, Lab.TESTS.find(key))
				bench_requested.emit(canvas.case_id, canvas.choice)
		set_telemetry(telemetry)
	elif key == "back":
		back_requested.emit()
	elif key == "fan":
		fan_requested.emit()
	elif key == "event":
		event_requested.emit()
	else:
		upgrade_requested.emit(key)


func set_telemetry(data: Dictionary) -> void:
	if not data.is_empty():
		telemetry = data.duplicate()
	canvas.set_telemetry(telemetry)
	canvas.arena.set_telemetry(telemetry)
	for key in buttons:
		var button: Button = buttons[key]
		button.visible = canvas.on_page(key)
		if not button.visible or key in Lab.TABS or key == "back":
			continue
		if key in canvas.arena.areas:
			button.disabled = not canvas.arena.can_act(key)
			button.tooltip_text = canvas.arena.tip(key)
			button.mouse_default_cursor_shape = CURSOR_ARROW if button.disabled else CURSOR_POINTING_HAND
			continue
		if key in Lab.BENCH_KEYS:
			if key in Lab.TESTS:
				var task: Dictionary = Lab.Bench.CASES[canvas.case_id]
				var part: Array = Lab.Bench.PARTS[task.parts[Lab.TESTS.find(key)]]
				button.tooltip_text = "Try a %s in the practice PC." % str(part[0]).to_lower()
			continue
		if key == "fan":
			button.disabled = float(telemetry.fan_cooldown) > 0
		elif key == "event":
			button.disabled = telemetry.chip_gen == 0 or telemetry.event_time > 0 or telemetry.won
		else:
			var cost := Model.upgrade_cost(telemetry, key)
			button.disabled = cost < 0 or not canvas.affordable(cost)
		button.mouse_default_cursor_shape = (
			CURSOR_ARROW if button.disabled else CURSOR_POINTING_HAND
		)
