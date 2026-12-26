extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_capture")

func _snap(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png("res://docs/%s-preview.png" % name)
	print(name, " preview saved ", result)
	failed = failed or result != OK

func _capture() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.state = game._default_state()
	game._refresh_ui()
	game._switch_tab("circuit")
	await create_timer(1.2).timeout
	var lab = game._desk_panel.circuit_view
	var buttons: Dictionary = lab.buttons
	buttons.overdrive.pressed.emit()
	var screen = lab.canvas.arena
	screen.set_process(false)
	for key in ["add0","add1","add3","cpu_push"]:
		buttons[key].pressed.emit()
	screen._process(0.01)
	await _snap("overdrive-build")
	for i in 4:
		game.state.circuit["od%d"%i] = 106
	game._refresh_ui()
	for i in 4:
		buttons.od_next.pressed.emit()
	for key in ["add0","add1","add2","add3","add4","add0","add1","add3","add4","cpu_push","launch"]:
		buttons[key].pressed.emit()
	screen.tick(2)
	buttons.gpu_push.pressed.emit()
	screen.tick(3)
	buttons.chill.pressed.emit()
	screen.tick(1)
	buttons.cpu_push.pressed.emit()
	screen.tick(4)
	buttons.gpu_push.pressed.emit()
	screen.tick(4)
	buttons.cpu_push.pressed.emit()
	screen._process(2.3)
	await _snap("overdrive")
	var result = screen.display.get_texture().get_image().save_png("res://docs/overdrive-rig-preview.png")
	failed = failed or result != OK
	screen.tick(1.7)
	buttons.gpu_push.pressed.emit()
	buttons.chill.pressed.emit()
	screen.tick(2)
	buttons.cpu_push.pressed.emit()
	screen.tick(3)
	buttons.gpu_push.pressed.emit()
	screen.tick(4)
	buttons.cpu_push.pressed.emit()
	screen.tick(3)
	screen._process(0.27)
	failed = failed or screen.race.score < 106
	await _snap("overdrive-gold")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
