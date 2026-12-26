extends SceneTree

const Model := preload("res://circuit_model.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _run() -> void:
	var s := Model.initial_state()
	check(Model.watts(s) == 100 and Model.upgrade_cost(s, "power_lvl") == 30, "Initial power and cost")
	check(Model.step(s, 10.0) > 0 and int(s.submissions) > 0, "Requests produce billing tokens")
	s.heat = 80.0
	check(is_equal_approx(Model.clock_ghz(s), 3.2 * 0.7), "Heat throttles clock by 30 percent")
	s.heat = 100.0
	s.shutdown_timer = 4.0
	check(Model.clock_ghz(s) == 0 and Model.step(s, 1.0) == 0, "Shutdown stops billing")
	Model.step(s, 3.0)
	check(float(s.shutdown_timer) == 0 and float(s.heat) <= 55, "Shutdown recovers")
	s = Model.initial_state()
	s.cores = 9
	s.power_lvl = 8
	var shutdown_seen := false
	for i in range(25):
		Model.step(s, 1.0)
		shutdown_seen = shutdown_seen or float(s.shutdown_timer) > 0
	check(shutdown_seen, "High load triggers shutdown")
	s = Model.initial_state()
	check(Model.spin_fan(s) and not Model.spin_fan(s), "Manual fan observes cooldown")
	check(Model.normalize({"cores": 100, "chip_gen": -2}).cores == 9, "Saved values are bounded")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	# Start from a new game so the result never depends on the player's own save.
	game.set_process(false)
	game.state = game._default_state()
	await process_frame
	game.state.credits = game._bn_from_number(1000)
	game._switch_tab("circuit")
	var desk = game._desk_panel
	check(game.current_tab == "workshop" and is_instance_valid(desk.circuit_view), "Computer Lab opens workshop overlay")
	await create_timer(1.0).timeout
	check(desk.circuit_view.visible, "Circuit appears after camera transition")
	game._upgrade_circuit("power_lvl")
	check(game.state.circuit.power_lvl == 2 and game._bn_cmp(game.state.credits, game._bn_from_number(970)) == 0, "Upgrade spends shared credits")
	game._spin_circuit_fan()
	check(float(game.state.circuit.fan_boost) > 0, "Fan action updates shared state")
	check(desk.world.circuit_data.power_lvl == 2, "3D workshop receives live telemetry")
	desk.close_circuit()
	check(desk.circuit_view == null, "Back closes circuit overlay")
	desk._device_chosen("processor")
	check(is_instance_valid(desk.circuit_view), "CPU click opens circuit")
	game.queue_free()
	await process_frame
	print("Circuit smoke test failures: ", failures)
	quit(1 if failures else 0)
