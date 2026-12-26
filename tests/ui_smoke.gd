extends SceneTree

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
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for section in [
		"compute",
		"research",
		"crew",
		"expeditions",
		"challenges",
		"prestige",
		"assembly",
		"projects",
		"settings",
		"workshop"
	]:
		game._switch_tab(section)
		await process_frame
		check(
			game.current_tab == section and game._page_stack.get_child_count() > 0,
			"Section opens: " + section
		)
	game._open_section_menu()
	await process_frame
	var menu = game._section_menu
	check(is_instance_valid(menu), "Section search opens")
	menu._filter("research")
	check(menu.buttons["research"].visible, "Search shows matching section")
	check(not menu.buttons["workshop"].visible, "Search hides other sections")
	menu._submit_search("research")
	await process_frame
	check(game.current_tab == "research", "Search navigates to section")
	game._inspect_device("display")
	await process_frame
	check(game.current_tab == "workshop", "Device action returns to workshop")
	game._open_dashboard_drawer("left")
	await process_frame
	check(
		is_instance_valid(game._drawer_sidebar) and game._drawer_sidebar.side == "left",
		"Compact mission drawer opens"
	)
	game._drawer_navigate("projects")
	await process_frame
	check(game.current_tab == "projects", "Mission drawer navigates")
	game._open_dashboard_drawer("right")
	await process_frame
	check(
		is_instance_valid(game._drawer_sidebar) and game._drawer_sidebar.side == "right",
		"Compact resource drawer opens"
	)
	game._close_dashboard_drawer()
	await process_frame
	check(not is_instance_valid(game._dashboard_drawer), "Dashboard drawer closes")
	print("UI smoke test failures: ", failures)
	quit(1 if failures else 0)
