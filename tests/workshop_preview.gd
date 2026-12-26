extends SceneTree


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	# Display a sample assembled PC without modifying the player's save.
	game.state["computer_equipped"].merge(
		{
			"processor": "desktop_cpu",
			"board": "desktop_board",
			"memory": "ddr4_16",
			"graphics": "gpu_mid",
			"storage": "sata_ssd",
			"power": "psu_650",
			"case": "tower_case",
			"cooler": "liquid_450",
			"keyboard": "desk_keyboard",
			"mouse": "desk_mouse",
			"display": "display_4k"
		},
		true
	)
	game.state["lifetime"] = game._bn_from_number(5000000000.0)
	game.state["credits"] = game._bn_from_number(850000.0)
	game.state["computer_research"] = 30
	game._refresh_ui()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0] == "menu":
		game._open_section_menu()
	elif args.size() > 1 and args[0] == "section":
		game._switch_tab(args[1])
	elif not args.is_empty():
		game._desk_panel._select(args[0])
	for i in range(90):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var filename := (
		"res://docs/workshop-preview.png"
		if args.is_empty()
		else "res://docs/workshop-focus-preview.png"
	)
	if not args.is_empty() and args[0] == "menu":
		filename = "res://docs/menu-preview.png"
	elif args.size() > 1 and args[0] == "section":
		filename = "res://docs/section-preview.png"
	var output_override := OS.get_environment("COMPUTE_PREVIEW_PATH")
	if not output_override.is_empty():
		filename = output_override
	var result := image.save_png(filename)
	print("Preview saved: ", result)
	game.queue_free()
	quit(result)
