extends SceneTree

const Model := preload("res://circuit_model.gd")
var failed := false


func _initialize() -> void:
	call_deferred("_capture")


func _snap(name: String) -> void:
	var filename := OS.get_environment("COMPUTE_PREVIEW_PATH")
	var output_dir := OS.get_environment("COMPUTE_PREVIEW_DIR")
	if not output_dir.is_empty():
		filename = output_dir.path_join("%s-preview.png" % name)
	elif filename.is_empty():
		filename = "res://docs/%s-preview.png" % name
	elif name != "circuit":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png(filename)
	print(name, " preview saved ", result)
	failed = failed or result != OK


func _capture() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.state = game._default_state()
	game._refresh_ui()
	game._switch_tab("circuit")
	await create_timer(1.25).timeout
	var lab = game._desk_panel.circuit_view
	await _snap("starter")
	game.state.credits = game._bn_from_number(12500)
	var s: Dictionary = game.state.circuit
	s.cores = 7
	s.clusters = 3
	s.power_lvl = 4
	s.cooling_lvl = 5
	s.clock_lvl = 4
	s.mem_lvl = 6
	s.chip_gen = 1
	s.submissions = 1356
	s.heat = 63
	game._refresh_ui()
	await _snap("circuit")
	s.clusters = 4
	s.chip_gen = 4
	s.atom = 4
	s.ion = 1
	s.transmon = 2
	s.majorana = 3
	game._refresh_ui()
	await _snap("quantum")
	lab.buttons.boards.pressed.emit()
	await _snap("boards")
	s.nodes = 3
	s.gpus = 12
	s.boost = 2
	Model.start_event(s)
	for tick in 12:
		Model.step(s, 1.0)
	game._refresh_ui()
	lab.buttons.datacenter.pressed.emit()
	await _snap("datacenter")
	lab.buttons.bench.pressed.emit()
	await _snap("bench")
	lab.buttons.test1.pressed.emit()
	await _snap("bench-solved")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
