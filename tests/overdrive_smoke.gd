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

func _key(code: Key) -> void:
	for down in [true,false]:
		var input := InputEventKey.new()
		input.keycode = code
		input.pressed = down
		root.push_input(input,true)
	await process_frame

func build(race, levels: Array) -> void:
	for part in 5:
		for n in levels[part]:
			race.fit(part, 1)

func pilot(race, modes: Array, step: float, react := true) -> void:
	race.start()
	for i in 30:
		race.focus = modes[floori(i/10.0)]
		if react and race.in_surge():
			var spike: Dictionary = race.surge()
			race.focus = 1 if spike.cpu > spike.gpu else 2
		if i in [5, 18]:
			race.pulse()
		for j in roundi(1.0/step):
			race.advance(step)

func _idle_check(id: int) -> void:
	var race := preload("res://overdrive.gd").new()
	race.select(id)
	var tested := 0
	# Three tiers per part and three possible boost settings at launch.
	for index in 243:
		var digits := index
		for part in 5:
			race.parts[part] = digits % 3
			digits = floori(digits/3.0)
		if race.left() < 0:
			continue
		for boost in 3:
			race.focus = boost
			race.start()
			race.advance(30.0)
			tested += 1
			if race.score >= 100:
				check(false,"Stage %d can be cleared idle with %s and boost %d" % [id+1,race.parts,boost])
				return
	check(tested > 0, "Stage %d blocks all %d unattended builds and boost settings" % [id+1,tested])

func _rules() -> void:
	var Race = load("res://overdrive.gd")
	var rig = Race.new()
	build(rig, [1,1,0,1,0])
	rig.fit(2,1)
	check(rig.left() == 0 and rig.parts == [1,1,0,1,0], "A full budget blocks extra RAM")
	rig.fit(3,-1)
	rig.fit(3,-1)
	check(rig.left() == 2 and rig.parts[3] == 0, "Refunds stop at stock level")
	rig.start()
	rig.fit(3,1)
	rig.focus = 1
	rig.advance(1.9)
	check(rig.running and rig.parts[3] == 0, "A run locks the build and gives a two-second power warning")
	rig.advance(0.1)
	check(not rig.running and rig.reason == "POWER TRIP", "Sustained excess wattage trips the PSU")
	rig.edit()
	rig.fit(3,1)
	rig.start()
	rig.heat = 73.0
	check(rig.readings().fps < 50, "A hot CPU loses throughput above the heat limit")
	rig.pulse()
	rig.pulse()
	check(rig.charges == 1, "Fan burst has a cooldown")
	rig.heat = 99.95
	rig.cool_ticks = 0
	rig.advance(0.1)
	check(rig.reason == "OVERHEAT", "100 percent heat shuts the rig down")
	var builds := [[1,1,0,1,0], [0,2,1,1,1], [1,1,1,1,2], [1,1,2,1,2], [2,2,1,2,2]]
	var modes := [[1,2,1], [2,1,2], [1,2,2], [2,1,1], [1,2,1]]
	var state := Model.initial_state()
	for i in 5:
		_idle_check(i)
		var race = Race.new()
		race.select(i)
		build(race, builds[i])
		race.start()
		race.advance(30.0)
		check(race.score < 100 and not race.running, "Stage %d needs active play" % (i+1))
		race.edit()
		if i >= 2:
			pilot(race, modes[i], 1.0, false)
			check(race.score < 100, "Stage %d punishes ignoring live load shifts" % (i+1))
			race.edit()
		pilot(race, modes[i], 1.0)
		check(race.score >= 106 and race.waves.size() == 3, "Stage %d can earn gold" % (i+1))
		var repeat = Race.new()
		repeat.select(i)
		build(repeat, builds[i])
		pilot(repeat, modes[i], 1.0/60.0)
		check(repeat.score == race.score and repeat.waves == race.waves, "Stage %d is independent of frame rate" % (i+1))
		check(Race.claim(state, i, 100) > 0 and Race.claim(state, i, race.score) > 0 and
			Race.claim(state, i, race.score) == 0, "Stage %d pays only new medals" % (i+1))
	check(Race.unlocked(Model.normalize(JSON.parse_string(JSON.stringify(state)))) == 4, "All stages survive save normalization")
	check(Race.claim(Model.initial_state(), 4, 110) == 0, "Locked stages cannot pay out")
	var test = Race.new()
	test.select(4)
	build(test, builds[4])
	test.start()
	test.advance(1.9)
	check(not test.in_surge() and test.readings().cpu > test.readings().gpu, "Simulation starts CPU bound")
	test.advance(0.1)
	check(test.in_surge() and test.readings().cpu < test.readings().gpu, "Sparks change the bottleneck to graphics")
	test.advance(4.0)
	check(not test.in_surge() and test.readings().cpu > test.readings().gpu, "The spike clears after four seconds")

func _run() -> void:
	_rules()
	check(Model.normalize({"bench_mask": 7}).get("od0", -1) == 0, "Existing players start with a clean Overdrive record")
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	check(game._test_passed == game._test_total and game._test_total >= 12, "Built-in checks passed %d/%d" % [game._test_passed,game._test_total])
	game.state = game._default_state()
	game.state.credits = game._bn_zero()
	game._refresh_ui()
	game._switch_tab("circuit")
	await create_timer(1.0).timeout
	var lab = game._desk_panel.circuit_view
	var b: Dictionary = lab.buttons
	check(b.has("overdrive"), "Computer Lab exposes Overdrive")
	if b.has("overdrive"):
		await _click(b.overdrive)
		var screen = lab.canvas.arena
		screen.set_process(false)
		check(b.launch.visible and b.od_next.disabled and not b.cores.visible, "Stage one is playable with zero credits")
		await _click(b.add0)
		await _click(b.add1)
		await _click(b.add3)
		await _click(b.launch)
		await _click(b.cpu_push)
		check(screen.race.running and screen.race.focus == 1 and b.add0.disabled, "Pointer controls start and boost the fitted rig")
		screen.tick(5.0)
		await _click(b.chill)
		screen.tick(5.0)
		await _click(b.gpu_push)
		screen.tick(8.0)
		await _click(b.chill)
		screen.tick(2.0)
		await _click(b.cpu_push)
		screen.tick(10.0)
		var earned := float(game._bn_to_float(game.state.credits))
		check(game.state.circuit.od0 >= 106 and earned > 0 and not b.od_next.disabled, "Finishing pays shared credits and unlocks the next stage")
		screen.tick(1.0)
		check(game._bn_to_float(game.state.credits) == earned and game.state.circuit.cores == 4, "Finished trials pay once and keep live equipment intact")
		await _click(b.od_next)
		check(screen.race.stage == 1 and screen.race.left() == 12, "Stage selection resets temporary equipment")
		await _key(KEY_2)
		check(screen.race.focus == 2, "2 selects graphics boost before a run")
		await _click(b.launch)
		await _key(KEY_1)
		await _key(KEY_3)
		check(screen.race.focus == 1 and screen.race.charges==1, "Keyboard switches boost and runs a fan burst")
		await _key(KEY_1)
		check(screen.race.focus == 0, "Pressing an active boost again saves power")
		await _click(b.die)
		check(not screen.visible and not b.launch.visible and b.cores.visible, "Returning to Live Die hides the trial model and controls")
		screen.set_process(true)
		await _key(KEY_2)
		await create_timer(0.15).timeout
		check(screen.race.ticks == 0 and screen.race.focus == 0, "Hidden trials pause and ignore keys")
		await _click(b.overdrive)
		check(screen.race.running and screen.race.charges == 1, "Returning resumes the trial")
		await _click(b.launch)
		check(not screen.race.running and screen.race.charges == 2 and game._bn_to_float(game.state.credits)==earned, "Aborting resets cooling without paying credits")
		await _click(b.back)
		game.state = JSON.parse_string(JSON.stringify(game.state))
		game._normalize_loaded_state()
		check(game.state.circuit.od0 >= 106 and game.state.circuit.od1 == 0, "Main save round trip retains only cleared trial records")
		game._open_section_menu()
		await process_frame
		var menu = game._section_menu
		check(menu.buttons.has("overdrive"), "The workshop menu offers a direct Overdrive shortcut")
		if menu.buttons.has("overdrive"):
			await _click(menu.buttons.overdrive)
			await create_timer(0.95).timeout
			var reopened = game._desk_panel.circuit_view
			check(is_instance_valid(reopened) and reopened.canvas.arena.is_visible_in_tree() and reopened.canvas.arena.race.stage == 1, "The shortcut opens at the next unlocked stage")
	game.queue_free()
	await process_frame
	print("Overdrive failures: ", failures)
	quit(1 if failures else 0)
