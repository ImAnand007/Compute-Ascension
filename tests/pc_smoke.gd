extends SceneTree

const Model := preload("res://circuit_model.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = point
	root.push_input(move, true)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		root.push_input(click, true)
	await process_frame

func _physics_checks() -> void:
	var bench = load("res://pc_bench.gd")
	var answers := [1, 0, 2, 1, 0, 2, 1, 0]
	for i in answers.size():
		var solutions := []
		for j in 3:
			var trial: Dictionary = bench.run_case(i, j)
			if trial.passed:
				solutions.append(j)
			if trial.explanation.is_empty():
				check(false, "Case %d needs feedback for option %d" % [i, j])
		check(not bench.run_case(i).passed and solutions == [answers[i]], "Case %d has one measurable fix" % (i+1))
	check(bench.run_case(0).load_seconds == 16.0 and bench.run_case(0, 1).load_seconds == 4.0 and
		bench.run_case(0, 1).fps == bench.run_case(0).fps, "SSD shortens reads without raising steady FPS")
	check(bench.run_case(1).stall_ms == 16 and bench.run_case(1, 0).stall_ms == 0 and
		bench.run_case(1, 2).stall_ms == 4, "RAM holds the working set and faster paging only partly helps")
	check(bench.run_case(2, 0).cpu_ms == 25.0 and bench.run_case(2, 2).cpu_ms == 15.0,
		"More cores cannot divide a single game thread")
	check(bench.run_case(3).fps == 40 and bench.run_case(3, 1).fps == 80, "GPU work sets the 4K frame time")
	check(bench.run_case(4).cpu_ms == 20.0 and bench.run_case(4, 0).cpu_ms == 14.0,
		"Cooling restores the clock lost to throttling")
	check(bench.run_case(5, 2).margin == 210 and bench.run_case(5, 2).fps == bench.run_case(5).fps,
		"A bigger PSU adds headroom without making frames faster")
	check(bench.run_case(6, 1).cpu_ms == 16.0, "Extra cores reduce only parallel work")
	check(bench.run_case(7, 0).shown == 125 and bench.run_case(7).shown == 60 and
		bench.run_case(7).fps == 125, "The display can limit complete frames shown independently of rendering")

func _run() -> void:
	check(Model.normalize({"cores": 7}).get("bench_mask", -1) == 0, "Old saves start with no bench rewards claimed")
	check(Model.normalize({"bench_mask": 256}).get("bench_mask", -1) == 0, "Unknown reward bits are discarded")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.state = game._default_state()
	game.state.credits = game._bn_zero()
	game._refresh_ui()
	game._switch_tab("circuit")
	await create_timer(1.0).timeout
	var lab = game._desk_panel.circuit_view
	var b: Dictionary = lab.buttons
	check(b.has("bench"), "PC Bench is available from the live chip")
	if b.has("bench"):
		_physics_checks()
		await _click(b.bench)
		check(b.test0.visible and not b.cores.visible and not b.chip_gen.visible, "Only bench options appear in training")
		await _click(b.test0)
		check(lab.canvas.trial.load_seconds == 16.0 and game.state.circuit.bench_mask == 0 and
			game._bn_to_float(game.state.credits) == 0.0, "A wrong part gives feedback without charging the player")
		await _click(b.test1)
		check(lab.canvas.trial.load_seconds == 4.0 and game.state.circuit.bench_mask == 1 and
			game._bn_to_float(game.state.credits) == 25.0, "A solved case earns 25 credits in the workshop")
		await _click(b.baseline)
		check(lab.canvas.trial.load_seconds == 16.0, "Restore the original comparison rig")
		await _click(b.test1)
		check(game._bn_to_float(game.state.credits) == 25.0, "Replaying a test cannot farm credits")
		await _click(b.next_case)
		check(lab.canvas.trial.stall_ms == 16 and lab.canvas.choice == -1, "Next case starts from stock settings")
		await _click(b.test0)
		await _click(b.prev_case)
		check(lab.canvas.case_id == 0 and game.state.circuit.bench_mask == 3, "Previous case preserves completion")
		await _click(b.die)
		check(not b.test0.visible and b.cores.visible and game.state.circuit.cores == 4 and
			game.state.circuit.mem_lvl == 1, "Practice parts never replace the player's live hardware")
		await _click(b.cores)
		check(game.state.circuit.cores == 5, "Bench earnings can buy a live core")
		await _click(b.back)
		game.state = JSON.parse_string(JSON.stringify(game.state))
		game._normalize_loaded_state()
		check(game.state.circuit.bench_mask == 3, "Bench completion survives a save round trip")
	game.queue_free()
	await process_frame
	print("PC Bench smoke test failures: ", failures)
	quit(1 if failures else 0)
