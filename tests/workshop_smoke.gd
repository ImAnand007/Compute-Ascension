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
    check(game.current_tab == "workshop", "Workshop opens by default")
    check(is_instance_valid(game._desk_panel), "Workshop panel exists")
    var desk = game._desk_panel
    var world = desk.world
    check(is_instance_valid(world), "3D desk exists")
    check(world.targets.has("processor") and world.targets.has("display"), "Device targets exist")
    var bounded: Vector3 = world._bounded_eye(Vector3(100, -100, -100))
    check(bounded == Vector3(world.CAMERA_MAX.x, world.CAMERA_MIN.y, world.CAMERA_MIN.z), "Camera stays inside the room")
    desk._room_action("sofa")
    check(world.room_view == "sofa", "Sofa opens seated view")
    desk._room_action("overview")
    check(world.room_view == "overview", "Room overview restores the room camera")
    check(game._test_passed == game._test_total and game._test_total > 0, "Existing self-tests pass")
    var before = game.state["credits"].duplicate()
    game._run_computer_project("manual_arithmetic")
    check(game._bn_cmp(game.state["credits"], before) > 0, "Starter contract earns credits")
    check(int(game.state["computer_research"]) > 0, "Starter contract earns research")
    desk._select("processor")
    check(desk.selected == "processor" and world.focused == "processor", "Inspector focuses CPU")
    for i in range(35):
        await physics_frame
    var point: Vector2 = world.camera.unproject_position(world.targets["processor"])
    check(world._pick(point) == "processor", "CPU can be picked in 3D")
    desk._select("")
    check(world.focused == "", "Overview returns camera to desk")
    for i in range(35):
        await physics_frame
    var click := InputEventMouseButton.new()
    click.button_index = MOUSE_BUTTON_LEFT
    click.pressed = true
    click.position = world.camera.unproject_position(world.targets["display"])
    world.get_viewport().push_input(click, true)
    click.pressed = false
    world.get_viewport().push_input(click, true)
    check(desk.selected == "display", "Viewport click opens monitor inspector")
    var initial_aim: Vector3 = world.desired_aim
    var press := InputEventMouseButton.new()
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = true
    press.position = Vector2(100, 100)
    world._unhandled_input(press)
    var motion := InputEventMouseMotion.new()
    motion.button_mask = MOUSE_BUTTON_MASK_LEFT
    motion.position = Vector2(130, 110)
    motion.relative = Vector2(30, 10)
    world._unhandled_input(motion)
    check(world.desired_aim != initial_aim, "Left drag translates the camera")
    var before_offset: Vector3 = world.desired_eye - world.desired_aim
    var before_vertical: Vector3 = world.desired_aim
    motion.position += Vector2(0, 20)
    motion.relative = Vector2(0, 20)
    world._unhandled_input(motion)
    var vertical_shift: Vector3 = world.desired_aim - before_vertical
    check(absf(vertical_shift.dot(world.camera.global_transform.basis.y)) > 0.001, "Left vertical drag moves the view up or down")
    check((world.desired_eye - world.desired_aim).is_equal_approx(before_offset), "Panning preserves the viewing direction")
    press.pressed = false
    press.position = motion.position
    world._unhandled_input(press)
    var initial_eye: Vector3 = world.desired_eye
    motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
    world._unhandled_input(motion)
    check(world.desired_eye != initial_eye, "Right drag rotates the camera")
    game.state["lifetime"] = game._bn_from_number(100000000.0)
    game.state["credits"] = game._bn_from_number(1000000.0)
    game.state["computer_research"] = 100
    game._buy_computer_part("desktop_cpu", "processor")
    check(game._computer_equipment_part("processor").get("id", "") == "desktop_cpu", "Purchase installs into empty CPU slot")
    game._buy_computer_part("intel_b760", "board")
    check(not game._computer_compatibility_errors().is_empty(), "Mismatched CPU and board produce warnings")
    game._buy_computer_part("desktop_board", "board")
    game._equip_computer_part("desktop_board", "board")
    game._buy_computer_part("ddr4_16", "memory")
    check(game._computer_equipment_part("board").get("id", "") == "desktop_board", "Owned motherboard can be installed")
    check(game._computer_equipment_part("memory").get("id", "") == "ddr4_16", "RAM installs into its slot")
    game._switch_tab("projects")
    await process_frame
    game._switch_tab("workshop")
    await process_frame
    check(game._desk_panel != null and game._desk_panel.snapshot["equipped"].get("processor", "") == "desktop_cpu", "Workshop reflects equipment after navigation")
    game._open_section_menu()
    await process_frame
    check(is_instance_valid(game._section_menu), "Section pop-up opens")
    game._section_menu._choose("research")
    await process_frame
    check(game.current_tab == "research", "Pop-up navigates to research")
    check(game._dashboard_snapshot()["mission_progress"] != "", "Dashboard reports mission progress")
    game.queue_free()
    await process_frame
    await process_frame
    print("Workshop smoke test failures: ", failures)
    quit(1 if failures else 0)
