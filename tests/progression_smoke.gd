extends SceneTree

const Model := preload("res://circuit_model.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ",message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = point
	root.push_input(move,true)
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		root.push_input(click,true)
	await process_frame

func _model_checks() -> void:
	var s := Model.normalize({"cores":6,"submissions":123,"cooling_lvl":4})
	check(s.cores == 6 and s.submissions == 123 and s.clusters == 1 and s.clock_lvl == 1, "Legacy saves keep progress and gain defaults")
	check(Model.upgrade_cost(s,"atom") < 0 and Model.upgrade_cost(s,"nodes") < 0 and not Model.start_event(s), "New hardware is locked at 17nm")
	var base := Model.billing_rate(s)
	s.clusters = 4
	check(is_equal_approx(Model.billing_rate(s),base*4.0), "Every cluster processes requests")
	s.clock_lvl = 2
	s.mem_lvl = 2
	check(is_equal_approx(Model.clock_ghz(s),3.4) and Model.token_yield(s) == 6 and Model.billing_rate(s) > base*4, "Clock and memory increase output")
	s.chip_gen = 1
	check(Model.start_event(s) and not Model.start_event(s) and Model.job_rate(s) == 4.0, "One event at a time with independent GPU capacity")
	s.shutdown_timer = 4.0
	Model.step(s,1.0)
	check(s.jobs == 0 and s.event_time == 59 and Model.job_rate(s) == 0, "Shutdown stalls jobs while the deadline advances")
	for i in 59:
		Model.step(s,1.0)
	check(not s.won and s.event_time == 0 and s.jobs > 0, "An underpowered rack runs out of time")
	check(Model.start_event(s) and s.jobs == 0 and s.attempts == 2, "Retry clears the job counter")
	s.nodes = 3
	s.gpus = 12
	s.boost = 2
	s.heat = 85.0
	check(is_equal_approx(Model.job_rate(s),43.2*0.7), "Throttling slows GPU work")
	s.heat = 30.0
	var bonus := 0
	for i in 65:
		var before := int(s.submissions)
		var earned := Model.step(s,1.0)
		bonus += earned - (int(s.submissions)-before)*Model.token_yield(s)
	check(s.won and bonus == Model.contract(s).reward and not Model.start_event(s), "Successful contract pays exactly once")
	var reload_state := Model.normalize(JSON.parse_string(JSON.stringify(s)))
	check(reload_state.won and not Model.start_event(reload_state), "Claim persists through a save round trip")
	reload_state.week -= 1
	var fresh := Model.normalize(reload_state)
	check(not fresh.won and fresh.jobs == 0 and fresh.nodes == 3 and fresh.gpus == 12 and Model.start_event(fresh), "Weekly reset retains the GPU upgrades")
	for key in Model.LIMITS:
		s[key] = Model.LIMITS[key]
	s.chip_gen = 4
	Model.step(s,20.0)
	check(s.heat <= 72.0 and s.shutdown_timer == 0.0, "Maximum cooling supports a fully upgraded idle rack")

func _run() -> void:
	_model_checks()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.state = game._default_state()
	game.state.credits = game._bn_zero()
	game._refresh_ui()
	game._switch_tab("circuit")
	await create_timer(1.0).timeout
	var desk = game._desk_panel
	var lab = desk.circuit_view
	var b: Dictionary = lab.buttons
	var s: Dictionary = game.state.circuit
	await _click(b.clusters)
	check(b.clusters.disabled and s.clusters == 1, "Insufficient funds block purchases")
	game.state.credits = game._bn_from_number(160)
	game._refresh_ui()
	await _click(b.clusters)
	check(s.clusters == 2 and game._bn_to_float(game.state.credits) == 0, "Pointer purchase spends exact shared balance")
	game.state.credits = game._bn_from_number(500000)
	game._refresh_ui()
	await _click(b.clusters)
	await _click(b.clusters)
	check(b.clusters.disabled and s.clusters == 4 and desk.world.circuit_data.clusters == 4, "Four-cluster cap and live monitor sync")
	await _click(b.boards)
	check(lab.canvas.page == 1 and b.atom.disabled and not b.clusters.visible, "Boards tab and locked quantum designs")
	for i in 4:
		await _click(b.chip_gen)
	check(s.chip_gen == 4 and b.chip_gen.disabled and not b.atom.disabled, "Ascension unlocks Quantum")
	var base := Model.request_rate(s)
	for key in Model.BOARDS:
		for q in 4:
			await _click(b[key])
		check(s[key] == 4 and b[key].disabled, "Four quadrants of " + key)
	check(is_equal_approx(Model.request_rate(s),base*5.0), "All sixteen quadrants apply to all chips")
	await _click(b.datacenter)
	check(lab.canvas.page == 2 and b.event.visible and not b.chip_gen.visible, "Datacenter tab input")
	await _click(b.nodes)
	await _click(b.boost)
	await _click(b.gpus)
	check(s.nodes == 2 and s.boost == 2 and s.gpus == 5, "Rack purchases use the shared circuit")
	await _click(b.event)
	check(s.event_time == Model.DURATION and b.event.disabled, "Start event once through the UI")
	await _click(b.back)
	check(desk.circuit_view == null, "Back button returns to the workshop")
	game._tick(1.0)
	check(s.jobs == 12.0 and s.event_time == 59.0, "Event continues in the workshop")
	game.state = JSON.parse_string(JSON.stringify(game.state))
	game._normalize_loaded_state()
	s = game.state.circuit
	check(s.event_time == 59.0 and s.jobs == 12.0 and s.majorana == 4 and s.clusters == 4, "Game save restores active event and quantum chip")
	s.jobs = Model.contract(s).jobs - 1
	var before := float(game._bn_to_float(game.state.credits))
	var submissions := int(s.submissions)
	game._tick(1.0)
	var gain := float(game._bn_to_float(game.state.credits)) - before
	var tokens := (int(s.submissions)-submissions)*Model.token_yield(s)
	var expected := float(Model.contract(s).reward) + tokens + float(game._bn_to_float(game._last_rate))
	check(s.won and absf(gain-expected) < 0.00001, "Workshop receives exactly one reward plus normal earnings")
	game.queue_free()
	await process_frame
	print("Progression smoke test failures: ",failures)
	quit(1 if failures else 0)
