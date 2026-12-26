# gdlint: disable=max-file-lines
extends Node3D

signal device_chosen(slot: String)
signal device_hovered(slot: String)
signal room_action_chosen(action: String)

const RoundedMesh := preload("res://rounded_mesh.gd")
const CircuitCanvas := preload("res://circuit_canvas.gd")
const CircuitModel := preload("res://circuit_model.gd")
const DESK_EYE := Vector3(7.9, 3.8, 2.3)
const DESK_AIM := Vector3(2.4, 0.65, -9.4)
const ROOM_EYE := Vector3(9.0, 7.0, 10.2)
const ROOM_AIM := Vector3(-3, -0.1, -4.1)
const CAMERA_MIN := Vector3(-12.35, -2.95, -12.35)
const CAMERA_MAX := Vector3(12.35, 9.65, 12.35)

var camera := Camera3D.new()
var targets := {}
var focused := ""
var hovered := ""
var aim := Vector3(0, 0.65, -0.5)
var eye := Vector3(9.0, 7.0, 10.2)
var desired_aim := Vector3(0, 0.65, -0.5)
var desired_eye := Vector3(9.0, 7.0, 10.2)
var installed := {}
var markers := {}
var indicators := {}
var modules := {}
var previous_configuration := {}
var cpu_stamp := Label3D.new()
var screen_lights := []
var down_at := Vector2.ZERO
var left_down := false
var dragging := false

var room_view := "overview"
var landscape_texture: ImageTexture
var wood_texture: ImageTexture
var display_texture: ImageTexture
var circuit_canvas: Control
var circuit_data := CircuitModel.initial_state()
var fan_blades := []
var fan_angle := 0.0
var cpu_light: MeshInstance3D
var monitor_material: StandardMaterial3D


func _display_texture() -> ImageTexture:
	if display_texture != null:
		return display_texture
	var image := Image.create(512, 272, false, Image.FORMAT_RGB8)
	for y in range(272):
		for x in range(512):
			var color := Color("102438").lerp(Color("183a4c"), float(y) / 272.0)
			if x % 24 == 0 or y % 24 == 0:
				color = color.lightened(0.035)
			image.set_pixel(x, y, color)
	image.fill_rect(Rect2i(0, 0, 512, 34), Color("183149"))
	image.fill_rect(Rect2i(0, 33, 512, 2), Color("56c9d5"))
	image.fill_rect(Rect2i(12, 47, 103, 210), Color("13293d"))
	for row in range(6):
		image.fill_rect(
			Rect2i(22, 61 + row * 28, 12, 12), Color("59b9c5") if row == 0 else Color("52788a")
		)
		image.fill_rect(Rect2i(42, 65 + row * 28, 55, 4), Color("6692a4"))
	image.fill_rect(Rect2i(128, 47, 370, 125), Color("12293b"))
	for x in range(136, 493, 24):
		image.fill_rect(Rect2i(x, 58, 1, 104), Color("274457"))
	for y in range(66, 165, 22):
		image.fill_rect(Rect2i(136, y, 354, 1), Color("274457"))
	for x in range(137, 490):
		var t := float(x - 137)
		var y := int(137.0 - t * 0.16 + sin(t * 0.065) * 8.0 + sin(t * 0.19) * 3.0)
		image.fill_rect(Rect2i(x, y, 1, 3), Color("68dfcf"))
	for i in range(3):
		var x := 128 + i * 125
		image.fill_rect(Rect2i(x, 184, 117, 73), Color("132a3e"))
		image.fill_rect(Rect2i(x + 9, 194, 48, 4), Color("7995a6"))
		image.fill_rect(Rect2i(x + 9, 218, 97, 7), Color("294558"))
		image.fill_rect(
			Rect2i(x + 9, 218, 36 + i * 21, 7),
			[Color("5bc8d1"), Color("d8aa69"), Color("a28ac8")][i]
		)
	display_texture = ImageTexture.create_from_image(image)
	return display_texture


func _display_face(pos: Vector3, dimensions: Vector2) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 320)
	viewport.disable_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	circuit_canvas = CircuitCanvas.new()
	viewport.add_child(circuit_canvas)
	circuit_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	circuit_canvas.set_telemetry(circuit_data)
	var item := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = viewport.get_texture()
	monitor_material = material
	item.material_override = material
	add_child(item)
	item.position = pos


func _wood_texture() -> ImageTexture:
	if wood_texture != null:
		return wood_texture
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	var image := Image.create(512, 256, false, Image.FORMAT_RGB8)
	for y in range(256):
		for x in range(512):
			var warp := noise.get_noise_2d(x * 0.12, y * 0.30)
			var grain := sin(y * 0.79 + warp * 8.0 + sin(x * 0.021) * 1.6)
			var fine := noise.get_noise_2d(x * 0.28, y * 2.8)
			var value := clampf(0.48 + grain * 0.12 + fine * 0.14 + warp * 0.13, 0, 1)
			image.set_pixel(x, y, Color("503323").lerp(Color("a2714b"), value))
	wood_texture = ImageTexture.create_from_image(image)
	return wood_texture


func _landscape() -> ImageTexture:
	if landscape_texture != null:
		return landscape_texture
	var image := Image.create(256, 144, false, Image.FORMAT_RGB8)
	for y in range(144):
		for x in range(256):
			var u := float(x) / 255.0
			var v := float(y) / 143.0
			var color := Color("223d70").lerp(Color("e99c87"), clampf(v * 1.6, 0, 1))
			var sun := Vector2((u - 0.70) * 1.78, v - 0.34).length()
			if sun < 0.115:
				color = Color("ffd292")
			elif v < 0.30 and (x * 71 + y * 137) % 347 == 0:
				color = Color("e5d7d0")
			for layer in range(3):
				var ridge := (
					0.52
					+ layer * 0.105
					+ 0.045 * sin(u * (15.0 + layer * 6.0) + layer * 2.0)
					+ 0.025 * sin(u * 34.0 + layer)
				)
				if v > ridge:
					color = [Color("675c89"), Color("3e547d"), Color("263d61")][layer]
			if v > 0.86 and y % 7 == 0:
				color = color.lightened(0.13)
			image.set_pixel(x, y, color)
	landscape_texture = ImageTexture.create_from_image(image)
	return landscape_texture


func _art_panel(parent: Node3D, pos: Vector3, dimensions: Vector2) -> void:
	var picture := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = dimensions
	picture.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _landscape()
	picture.material_override = material
	parent.add_child(picture)
	picture.position = pos


func _ready() -> void:
	var environment := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("101b2b")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("d4dff2")
	sky.ambient_light_energy = 0.8
	environment.environment = sky
	add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -30, 0)
	light.light_color = Color("fff0da")
	light.light_energy = 1.25
	light.shadow_enabled = true
	add_child(light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(1, 3, 2)
	fill.light_color = Color("61d9ff")
	fill.light_energy = 1.8
	fill.omni_range = 9
	add_child(fill)
	# Local light pools make the workbench and lounge legible from the overview.
	for setup in [
		[Vector3(2.0, 4.4, -8.4), Color("ffdfbd"), 2.2, 9.0],
		[Vector3(-10.2, 2.0, 1.0), Color("b7baff"), 1.5, 8.0]
	]:
		var pool := OmniLight3D.new()
		pool.position = setup[0]
		pool.light_color = setup[1]
		pool.light_energy = setup[2]
		pool.omni_range = setup[3]
		add_child(pool)
	add_child(camera)
	camera.fov = 60
	camera.current = true
	camera.position = eye
	aim = ROOM_AIM
	desired_aim = ROOM_AIM
	camera.look_at(aim)
	_build_desk()


func _box(
	pos: Vector3, size: Vector3, color: Color, parent: Node3D = self, glow := 0.0
) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.65
	if glow > 0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	item.material_override = material
	parent.add_child(item)
	item.position = pos
	return item


func _soft_box(
	pos: Vector3,
	size: Vector3,
	color: Color,
	radius: float,
	parent: Node3D = self,
	roughness := 0.65,
	metallic := 0.0
) -> MeshInstance3D:
	var item := _box(pos, size, color, parent)
	item.mesh = RoundedMesh.make(size, radius)
	var material := item.material_override as StandardMaterial3D
	material.roughness = roughness
	material.metallic = metallic
	return item


func _wood_surface(item: MeshInstance3D) -> void:
	var material := item.material_override as StandardMaterial3D
	material.albedo_color = Color.WHITE
	material.albedo_texture = _wood_texture()
	material.roughness = 0.52


func _disc(pos: Vector3, radius: float, depth: float, color: Color, upright := false) -> void:
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = depth
	mesh.radial_segments = 24
	item.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	item.material_override = material
	add_child(item)
	item.position = pos
	if upright:
		item.rotation.x = PI / 2


func _rounded_mouse(pos: Vector3) -> void:
	var item := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 32
	mesh.rings = 16
	item.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("253347")
	material.roughness = 0.43
	item.material_override = material
	add_child(item)
	item.position = pos
	item.scale = Vector3(0.62, 0.40, 0.96)


func _ellipsoid(pos: Vector3, size: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 8
	item.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.65
	if glow > 0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	item.material_override = material
	add_child(item)
	item.position = pos
	item.scale = size
	return item


func _cylinder(
	pos: Vector3, top: float, bottom: float, height: float, color: Color
) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 24
	item.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	item.material_override = material
	add_child(item)
	item.position = pos
	return item


func _plant(pos: Vector3, pot: Color, scale_factor := 1.0) -> void:
	var s := scale_factor
	_cylinder(pos + Vector3(0, 0.20 * s, 0), 0.24 * s, 0.17 * s, 0.4 * s, pot)
	_cylinder(pos + Vector3(0, 0.4 * s, 0), 0.25 * s, 0.25 * s, 0.055 * s, pot.lightened(0.12))
	_cylinder(pos + Vector3(0, 0.43 * s, 0), 0.20 * s, 0.20 * s, 0.025 * s, Color("49372c"))
	for i in range(7):
		var angle := TAU * float(i) / 7.0
		var leaf := _ellipsoid(
			(
				pos
				+ Vector3(cos(angle) * 0.17 * s, (0.65 + 0.10 * (i % 3)) * s, sin(angle) * 0.17 * s)
			),
			Vector3(0.17, 0.56, 0.19) * s,
			Color("539b72") if i % 2 else Color("80b980")
		)
		leaf.rotation = Vector3(sin(angle) * 0.55, 0, -cos(angle) * 0.55)


func _wall_print(
	x: float, y: float, width: float, height: float, paper: Color, ink: Color, design: int
) -> void:
	# Prints and frames face into the room.
	_box(Vector3(x, y, -12.83), Vector3(width + 0.16, height + 0.16, 0.13), Color("563b35"))
	_box(Vector3(x, y, -12.75), Vector3(width, height, 0.05), paper)
	if design == 0:
		for i in range(5):
			var line := _box(
				Vector3(x - width * 0.32 + i * width * 0.16, y, -12.71),
				Vector3(width * 0.075, height * (0.38 + i * 0.095), 0.025),
				ink
			)
			line.rotation.z = -0.20
	elif design == 1:
		_art_panel(self, Vector3(x, y, -12.66), Vector2(width * 0.94, height * 0.90))
	else:
		for row in range(3):
			for col in range(3):
				_box(
					Vector3(x + (col - 1) * width * 0.21, y + (row - 1) * height * 0.20, -12.71),
					Vector3(width * 0.13, height * 0.12, 0.025),
					ink
				)


func _wall_clock(pos: Vector3) -> void:
	_disc(pos, 0.76, 0.14, Color("b88252"), true)
	_disc(pos + Vector3(0, 0, 0.09), 0.67, 0.06, Color("e6ccaa"), true)
	for i in range(12):
		var angle := TAU * float(i) / 12.0
		var tick := _box(
			pos + Vector3(sin(angle) * 0.55, cos(angle) * 0.55, 0.13),
			Vector3(0.035, 0.11, 0.025),
			Color("655566")
		)
		tick.rotation.z = -angle
	var hour := _box(pos + Vector3(-0.13, 0.10, 0.15), Vector3(0.055, 0.37, 0.025), Color("554b65"))
	hour.rotation.z = 0.9
	var minute := _box(
		pos + Vector3(0.15, 0.18, 0.16), Vector3(0.035, 0.53, 0.025), Color("8b5661")
	)
	minute.rotation.z = -0.7
	_disc(pos + Vector3(0, 0, 0.18), 0.065, 0.035, Color("b88252"), true)


func _build_room() -> void:
	# A closed, square room. All four walls share the camera bounds.
	var wall := Color("445f69")
	var trim := Color("283b4a")
	_box(Vector3(0, -3.51, 0), Vector3(26.4, 0.18, 26.4), Color("59483e"))
	var floor_surface := _box(Vector3(0, -3.405, 0), Vector3(25.95, 0.035, 25.95), Color.WHITE)
	_wood_surface(floor_surface)
	for row in range(26):
		var z := -12.5 + row * 1.0
		_box(Vector3(0, -3.384, z), Vector3(25.9, 0.006, 0.018), Color("50382a"))
		for col in range(4):
			var x := -11.0 + col * 6.0 + (row % 3) * 1.1
			_box(Vector3(x, -3.383, z + 0.5), Vector3(0.018, 0.006, 0.98), Color("50382a"))
	_box(Vector3(0, 3.5, -13.12), Vector3(26.4, 14, 0.24), wall)
	_box(Vector3(0, 3.5, 13.12), Vector3(26.4, 14, 0.24), wall)
	_box(Vector3(-13.12, 3.5, 0), Vector3(0.24, 14, 26.4), Color("3d5363"))
	_box(Vector3(13.12, 3.5, 0), Vector3(0.24, 14, 26.4), Color("3d5363"))
	var ceiling := _box(Vector3(0, 10.52, 0), Vector3(26.4, 0.24, 26.4), trim)
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z in [-12.94, 12.94]:
		_box(Vector3(0, -3.15, z), Vector3(26, 0.46, 0.12), Color("88634c"))
		_box(Vector3(0, 9.83, z), Vector3(26, 0.20, 0.12), trim)
	for x in [-12.94, 12.94]:
		_box(Vector3(x, -3.15, 0), Vector3(0.12, 0.46, 26), Color("88634c"))
		_box(Vector3(x, 9.83, 0), Vector3(0.12, 0.20, 26), trim)
	# Back wall gallery and acoustic treatment.
	_box(Vector3(0, 3.1, -12.94), Vector3(19, 8.2, 0.08), Color("655b70"))
	for i in range(55):
		var x := -12.4 + i * 0.46
		if absf(x) > 9.5:
			_box(Vector3(x, 3.0, -12.86), Vector3(0.13, 8.0, 0.08), Color("54737a"))
	_wall_print(-6.5, 4.6, 2.2, 2.4, Color("e4b97f"), Color("486e75"), 0)
	_wall_print(-2.8, 4.6, 2.5, 2.2, Color("cc8b74"), Color("705775"), 1)
	_wall_print(1.2, 4.6, 2.1, 2.4, Color("a4b3cf"), Color("65577f"), 2)
	_wall_print(5.0, 4.6, 2.5, 2.2, Color("cfa47e"), Color("556a83"), 1)
	_box(Vector3(-0.5, 7.0, -12.73), Vector3(17.0, 0.18, 0.18), trim)
	_box(Vector3(-0.5, 6.98, -12.61), Vector3(16.7, 0.065, 0.04), Color("65dbe4"), self, 1.1)
	_box(Vector3(0, 1.25, -12.65), Vector3(15, 0.17, 0.75), Color("9a6a47"))
	_plant(Vector3(-5.8, 1.35, -12.5), Color("b97558"), 1.1)
	_plant(Vector3(5.8, 1.35, -12.5), Color("c29564"), 1.0)
	# TV and console on the left wall. Local +Z faces into the room.
	var tv_wall := Node3D.new()
	add_child(tv_wall)
	tv_wall.position = Vector3(-12.77, -0.4, 1.0)
	tv_wall.rotation.y = PI / 2
	_soft_box(
		Vector3(0, 0, 0), Vector3(6.3, 3.7, 0.20), Color("151e2c"), 0.065, tv_wall, 0.26, 0.25
	)
	_box(Vector3(0, 0, 0.12), Vector3(6.03, 3.42, 0.04), Color("173958"), tv_wall, 0.5)
	_art_panel(tv_wall, Vector3(0, 0, 0.155), Vector2(5.98, 3.36))
	_box(Vector3(0, -2.25, 0.50), Vector3(6.5, 0.18, 1.1), Color("996748"), tv_wall)
	_soft_box(Vector3(0, -2.64, 0.48), Vector3(6.26, 0.63, 0.98), Color("604235"), 0.08, tv_wall)
	for x in [-2.32, -0.78, 0.78, 2.32]:
		_soft_box(
			Vector3(x, -2.64, 0.99), Vector3(1.49, 0.52, 0.055), Color("906143"), 0.025, tv_wall
		)
		_box(Vector3(x, -2.49, 1.035), Vector3(0.42, 0.035, 0.045), Color("b89869"), tv_wall)
	_box(Vector3(-0.8, -2.02, 0.58), Vector3(1.35, 0.25, 0.72), Color("222a3b"), tv_wall)
	_box(Vector3(-0.8, -1.89, 0.60), Vector3(1.26, 0.035, 0.65), Color("729ad0"), tv_wall)
	_box(Vector3(-0.8, -2.02, 0.95), Vector3(0.75, 0.025, 0.02), Color("64dce5"), tv_wall, 0.7)
	_box(Vector3(0.55, -2.06, 0.64), Vector3(0.64, 0.18, 0.44), Color("42465b"), tv_wall)
	_box(Vector3(0.40, -1.96, 0.64), Vector3(0.15, 0.03, 0.055), Color("b0bfd1"), tv_wall)
	_box(Vector3(0.40, -1.96, 0.64), Vector3(0.055, 0.03, 0.15), Color("b0bfd1"), tv_wall)
	_box(Vector3(0, 2.13, 0.05), Vector3(6.4, 0.065, 0.07), Color("c785c5"), tv_wall, 0.9)
	_room_target("tv", Vector3(-12.53, -0.4, 1.0), Vector3(0.24, 3.7, 6.3))
	# Sofa faces the TV across the lounge area.
	var sofa := Node3D.new()
	add_child(sofa)
	sofa.position = Vector3(-6.1, -3.38, 1.0)
	sofa.rotation.y = -PI / 2
	sofa.scale = Vector3(1.42, 1.18, 1.38)
	_soft_box(Vector3(0, 0.37, 0), Vector3(4.6, 0.50, 1.65), Color("594251"), 0.14, sofa, 0.88)
	for x in [-1.95, 1.95]:
		for z in [-0.58, 0.58]:
			_box(Vector3(x, 0.13, z), Vector3(0.19, 0.25, 0.19), Color("b38b65"), sofa)
	_soft_box(Vector3(0, 1.04, -0.68), Vector3(4.6, 1.18, 0.33), Color("835869"), 0.14, sofa, 0.88)
	for x in [-1.38, 0, 1.38]:
		_soft_box(
			Vector3(x, 0.70, 0.08), Vector3(1.30, 0.26, 1.26), Color("ad7180"), 0.12, sofa, 0.92
		)
		_soft_box(
			Vector3(x, 0.67, 0.08), Vector3(1.31, 0.045, 1.27), Color("784d60"), 0.02, sofa, 0.9
		)
	for x in [-2.18, 2.18]:
		_soft_box(Vector3(x, 0.79, 0), Vector3(0.34, 0.62, 1.7), Color("925e72"), 0.15, sofa, 0.88)
	var pillow := _soft_box(
		Vector3(-1.45, 1.12, -0.25), Vector3(0.64, 0.62, 0.24), Color("d8a668"), 0.11, sofa, 0.95
	)
	pillow.rotation.z = 0.18
	var pillow2 := _soft_box(
		Vector3(1.45, 1.12, -0.25), Vector3(0.62, 0.60, 0.24), Color("8679a6"), 0.11, sofa, 0.95
	)
	pillow2.rotation.z = -0.16
	for x in [-1.38, 0, 1.38]:
		_soft_box(
			Vector3(x, 1.10, -0.49), Vector3(1.27, 0.82, 0.17), Color("a86b7a"), 0.08, sofa, 0.91
		)
		# Upholstered rear panels and a lower fabric seam remain visible from the desk.
		_soft_box(
			Vector3(x, 1.03, -0.86), Vector3(1.31, 0.94, 0.12), Color("8d6071"), 0.055, sofa, 0.93
		)
		_box(Vector3(x, 0.62, -0.925), Vector3(1.13, 0.015, 0.012), Color("b77b88"), sofa)
	_box(Vector3(-8.8, -3.37, 1.0), Vector3(7.5, 0.035, 8.0), Color("506277"))
	_room_target("sofa", Vector3(-6.1, -2.4, 1.0), Vector3(2.4, 2.0, 6.6))
	# A floor lamp and low side table illuminate the lounge.
	_cylinder(Vector3(-6.1, -3.25, -3.1), 0.45, 0.50, 0.18, Color("7d654b"))
	_cylinder(Vector3(-6.1, -1.45, -3.1), 0.055, 0.055, 3.5, Color("b29061"))
	_cylinder(Vector3(-6.1, 0.30, -3.1), 0.39, 0.69, 0.60, Color("d6a675"))
	_ellipsoid(Vector3(-6.1, 0.02, -3.1), Vector3(0.75, 0.20, 0.75), Color("ffd29b"), 1.0)
	var lounge_light := OmniLight3D.new()
	lounge_light.position = Vector3(-6.1, -0.15, -3.1)
	lounge_light.light_color = Color("ffc58b")
	lounge_light.light_energy = 2.0
	lounge_light.omni_range = 6.0
	add_child(lounge_light)
	# Right wall has framed prints and an accent light.
	var right_wall := Node3D.new()
	add_child(right_wall)
	right_wall.position = Vector3(12.8, 2.8, -3)
	right_wall.rotation.y = -PI / 2
	for x in [-2.0, 1.0]:
		_box(Vector3(x, 0, 0), Vector3(2.1, 2.5, 0.13), Color("785541"), right_wall)
		_box(Vector3(x, 0, 0.08), Vector3(1.85, 2.25, 0.04), Color("a4b3cf"), right_wall)
		_box(Vector3(x, -0.32, 0.11), Vector3(1.55, 0.42, 0.025), Color("6d7796"), right_wall)
	_box(Vector3(0, 1.75, 0), Vector3(6.5, 0.07, 0.10), Color("e6a96e"), right_wall, 1.0)
	_build_chair(Vector3(1.1, -3.38, -3.8))


func _build_chair(pos: Vector3) -> void:
	var chair := Node3D.new()
	add_child(chair)
	chair.position = pos
	var frame := Color("303b49")
	var fabric := Color("455d70")
	# Five-spoke rolling base and gas lift.
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		var spoke := _soft_box(
			Vector3(sin(angle) * 0.49, 0.22, cos(angle) * 0.49),
			Vector3(0.16, 0.12, 1.0),
			frame,
			0.055,
			chair,
			0.4,
			0.35
		)
		spoke.rotation.y = angle
		_soft_box(
			Vector3(sin(angle) * 0.94, 0.11, cos(angle) * 0.94),
			Vector3(0.23, 0.22, 0.20),
			Color("202731"),
			0.08,
			chair
		)
	_box(Vector3(0, 0.80, 0), Vector3(0.18, 1.15, 0.18), Color("82909b"), chair)
	_soft_box(Vector3(0, 1.42, -0.04), Vector3(1.55, 0.25, 1.35), frame, 0.11, chair)
	_soft_box(Vector3(0, 1.58, -0.08), Vector3(1.43, 0.25, 1.24), fabric, 0.12, chair, 0.9)
	var back := _soft_box(Vector3(0, 2.23, 0.52), Vector3(1.45, 1.35, 0.20), frame, 0.09, chair)
	back.rotation.x = 0.12
	var pad := _soft_box(
		Vector3(0, 2.25, 0.39), Vector3(1.24, 1.15, 0.16), fabric, 0.075, chair, 0.92
	)
	pad.rotation.x = 0.12
	for x in [-0.78, 0.78]:
		_box(Vector3(x, 1.72, 0.05), Vector3(0.10, 0.52, 0.12), frame, chair)
		_soft_box(Vector3(x, 1.99, -0.06), Vector3(0.20, 0.12, 0.75), frame, 0.055, chair)


func _room_target(action: String, pos: Vector3, extent: Vector3) -> void:
	var area := Area3D.new()
	area.position = pos
	area.set_meta("room_action", action)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = extent
	collider.shape = shape
	area.add_child(collider)
	add_child(area)


func _desk_decor() -> void:
	# Monitor riser and a tower platform stay in place as parts are upgraded.
	_box(Vector3(-1.0, 0.17, -1.72), Vector3(4.0, 0.12, 1.05), Color("a16b48"))
	for x in [-2.75, 0.75]:
		_box(Vector3(x, 0.065, -1.72), Vector3(0.18, 0.13, 0.82), Color("354653"))
	_box(Vector3(-1.0, 0.12, -1.19), Vector3(3.75, 0.025, 0.025), Color("edaa69"), self, 0.4)
	_box(Vector3(3.45, 0.025, -1.2), Vector3(2.34, 0.05, 1.82), Color("76523e"))
	# Small plant and an adjustable brass task light.
	_plant(Vector3(-3.35, 0.02, -2.55), Color("c57960"), 0.85)
	_cylinder(Vector3(1.55, 0.09, -2.55), 0.37, 0.42, 0.16, Color("6e5140"))
	_box(Vector3(1.55, 0.88, -2.55), Vector3(0.085, 1.45, 0.085), Color("bb8953"))
	var arm := _box(Vector3(1.22, 1.62, -2.55), Vector3(0.83, 0.08, 0.08), Color("bb8953"))
	arm.rotation.z = -0.22
	_ellipsoid(Vector3(1.55, 1.57, -2.55), Vector3(0.17, 0.17, 0.17), Color("e0af69"))
	_cylinder(Vector3(0.86, 1.59, -2.55), 0.12, 0.33, 0.28, Color("b87a43"))
	_ellipsoid(Vector3(0.86, 1.43, -2.55), Vector3(0.32, 0.12, 0.32), Color("ffd49a"), 1.2)
	# Compact desktop speakers flank the monitor.
	for x in [-3.15, 1.45]:
		_box(Vector3(x, 0.42, -1.45), Vector3(0.43, 0.78, 0.43), Color("68536f"))
		_box(Vector3(x, 0.42, -1.22), Vector3(0.34, 0.66, 0.035), Color("393749"))
		_disc(Vector3(x, 0.35, -1.19), 0.13, 0.025, Color("a48da9"), true)
		_disc(Vector3(x, 0.63, -1.19), 0.065, 0.025, Color("d0a47b"), true)


func _fan(pos: Vector3, radius: float) -> void:
	_disc(pos, radius, 0.045, Color("172333"), true)
	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = radius * 0.87
	ring.outer_radius = radius
	ring.rings = 32
	ring.ring_segments = 8
	rim.mesh = ring
	var rim_material := StandardMaterial3D.new()
	rim_material.albedo_color = Color("536577")
	rim_material.metallic = 0.55
	rim_material.roughness = 0.32
	rim.material_override = rim_material
	rim.rotation.x = PI / 2
	rim.position = pos + Vector3(0, 0, 0.025)
	add_child(rim)
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		var blade := _ellipsoid(
			pos + Vector3(cos(angle) * radius * 0.48, sin(angle) * radius * 0.48, 0.035),
			Vector3(radius * 0.78, radius * 0.29, 0.025),
			Color("52677a")
		)
		blade.rotation.z = angle + 0.55
		fan_blades.append(
			{
				"node": blade,
				"center": pos,
				"offset": blade.position - pos,
				"rotation": blade.rotation.z
			}
		)
	_disc(pos + Vector3(0, 0, 0.05), radius * 0.21, 0.04, Color("85a3b2"), true)


func _keycap(x: float, z: float, width: float, legend: String, tone: Color) -> void:
	_soft_box(Vector3(x, 0.30, z), Vector3(width - 0.018, 0.115, 0.16), tone, 0.035, self, 0.72)
	if legend.is_empty():
		return
	var label := Label3D.new()
	label.text = legend
	label.font_size = 20
	label.pixel_size = 0.0019
	label.modulate = Color("e0e4e7")
	label.outline_size = 0
	label.rotation.x = -PI / 2
	label.position = Vector3(x, 0.361, z)
	add_child(label)


func _target(slot: String, pos: Vector3, size: Vector3) -> void:
	var area := Area3D.new()
	area.position = pos
	area.set_meta("slot", slot)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	area.add_child(collider)
	add_child(area)
	targets[slot] = pos
	var marker := Label3D.new()
	marker.text = (
		"CPU"
		if slot == "processor"
		else "GPU" if slot == "graphics" else "RAM" if slot == "memory" else slot.to_upper()
	)
	marker.font_size = 28
	marker.pixel_size = 0.005
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.modulate = Color("8debf5")
	marker.outline_size = 8
	marker.position = pos + Vector3(0, size.y / 2 + 0.16, 0)
	marker.no_depth_test = true
	marker.visible = false
	add_child(marker)
	markers[slot] = marker
	var indicator := _box(
		pos + Vector3(size.x * 0.42, -size.y * 0.42, size.z / 2 + 0.012),
		Vector3(0.025, 0.018, 0.018),
		Color("40566a")
	)
	indicators[slot] = indicator


func _register_module(slot: String, first_child: int) -> void:
	var pieces := []
	for i in range(first_child, get_child_count()):
		var node := get_child(i)
		if node is MeshInstance3D and not indicators.values().has(node):
			var material := node.material_override as StandardMaterial3D
			if material:
				pieces.append(
					{
						"node": node,
						"color": material.albedo_color,
						"emission": material.emission_energy_multiplier,
						"glow": material.emission_enabled
					}
				)
		elif node is Label3D and not markers.values().has(node):
			pieces.append({"node": node, "color": node.modulate})
	modules[slot] = pieces


func _build_desk() -> void:
	var dark := Color("303749")
	var edge := Color("151e2c")
	var metal := Color("526679")
	var board := Color("287966")
	var accent := Color("54d6e5")
	_build_room()
	var desk_first := get_child_count()
	# Steel legs and cross braces support the workbench.
	for x in [-5.35, 5.35]:
		for z in [-2.75, 2.75]:
			_box(Vector3(x, -1.80, z), Vector3(0.24, 3.23, 0.24), Color("394753"))
			_box(Vector3(x, -3.34, z), Vector3(0.44, 0.13, 0.44), Color("282e37"))
		_box(Vector3(x, -2.35, 0), Vector3(0.16, 0.16, 5.5), Color("4e5b63"))
	_box(Vector3(0, -2.35, -2.75), Vector3(10.7, 0.14, 0.14), Color("4e5b63"))
	var desktop := _soft_box(Vector3(0, -0.15, 0), Vector3(12, 0.30, 7), Color.WHITE, 0.09)
	_wood_surface(desktop)
	_box(Vector3(0, -0.34, 3.43), Vector3(12, 0.15, 0.15), Color("473123"))
	_box(Vector3(0, -0.28, 3.51), Vector3(11.7, 0.035, 0.025), Color("e2a064"), self, 0.45)
	_box(Vector3(-0.65, 0.015, 1.1), Vector3(5.8, 0.025, 3.1), Color("34475e"))
	_box(Vector3(-0.65, 0.031, 2.60), Vector3(5.6, 0.008, 0.022), Color("9b7898"))
	_desk_decor()
	# Monitor, stand and a live-looking screen.
	var first := get_child_count()
	_soft_box(Vector3(-1.0, 0.31, -1.7), Vector3(1.55, 0.12, 0.8), edge, 0.055, self, 0.3, 0.3)
	_soft_box(Vector3(-1, 0.97, -1.85), Vector3(0.23, 1.35, 0.23), metal, 0.07, self, 0.3, 0.6)
	_soft_box(Vector3(-1, 2.22, -1.7), Vector3(3.65, 2.05, 0.22), dark, 0.075, self, 0.27, 0.25)
	_display_face(Vector3(-1, 2.26, -1.58), Vector2(3.39, 1.78))
	_box(Vector3(0.65, 1.27, -1.58), Vector3(0.055, 0.025, 0.015), accent, self, 0.7)
	_target("display", Vector3(-1, 2.22, -1.65), Vector3(3.7, 2.1, 0.3))
	_register_module("display", first)
	# Keyboard and mouse.
	first = get_child_count()
	_soft_box(Vector3(-1.25, 0.16, 1.05), Vector3(2.95, 0.22, 1.15), dark, 0.09, self, 0.35, 0.25)
	var key_rows := [
		["Esc", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "Del"],
		["Tab", "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "[", "]", "\\"],
		["Caps", "A", "S", "D", "F", "G", "H", "J", "K", "L", ";", "'", "Enter"],
		["Shift", "Z", "X", "C", "V", "B", "N", "M", ",", ".", "/", "Shift"],
		["Ctrl", "Alt", "", "Alt", "Fn", "Ctrl"]
	]
	for row in range(key_rows.size()):
		var keys: Array = key_rows[row]
		var widths: Array = []
		var total := 0.0
		for key in keys:
			var width := 0.19
			if str(key) == "":
				width = 1.55
			elif str(key).length() > 2:
				width = 0.29 if row < 4 else 0.26
			widths.append(width)
			total += width
		var cursor := -1.25 - total * 0.5
		for col in range(keys.size()):
			var width: float = widths[col]
			var tone := Color("405164") if str(keys[col]).length() == 1 else Color("59697a")
			if str(keys[col]) == "Esc" or str(keys[col]) == "Enter":
				tone = Color("a46e59")
			_keycap(cursor + width * 0.5, 0.63 + row * 0.20, width, str(keys[col]), tone)
			cursor += width
	_target("keyboard", Vector3(-1.25, 0.22, 1.05), Vector3(3.0, 0.3, 1.15))
	_register_module("keyboard", first)
	first = get_child_count()
	_rounded_mouse(Vector3(0.75, 0.2, 1.15))
	_soft_box(Vector3(0.75, 0.375, 1.00), Vector3(0.018, 0.018, 0.34), Color("172333"), 0.008)
	var wheel := _cylinder(Vector3(0.75, 0.402, 1.03), 0.065, 0.065, 0.065, Color("758394"))
	wheel.rotation.z = PI / 2
	_target("mouse", Vector3(0.75, 0.18, 1.15), Vector3(0.65, 0.32, 0.98))
	_register_module("mouse", first)
	# Earlier computing instruments remain available on the side of the desk.
	first = get_child_count()
	_box(Vector3(-4.35, 0.18, 0.8), Vector3(1.15, 0.3, 1.35), Color("574537"))
	for row in range(4):
		for col in range(3):
			_box(
				Vector3(-4.68 + col * 0.32, 0.36, 0.45 + row * 0.23),
				Vector3(0.22, 0.08, 0.17),
				Color("b6a58c")
			)
	_target("calculator", Vector3(-4.35, 0.22, 0.8), Vector3(1.2, 0.4, 1.4))
	_register_module("calculator", first)
	first = get_child_count()
	_box(Vector3(-4.3, 0.12, -1.4), Vector3(1.3, 0.2, 1.2), board)
	for i in range(4):
		_box(Vector3(-4.76 + i * 0.3, 0.28, -1.4), Vector3(0.16, 0.22, 0.85), metal)
	_target("logic", Vector3(-4.3, 0.22, -1.4), Vector3(1.35, 0.45, 1.25))
	_register_module("logic", first)
	# Open tower. The visible side faces the camera.
	first = get_child_count()
	_soft_box(Vector3(3.45, 0.14, -1.2), Vector3(2.1, 0.2, 1.55), edge, 0.08, self, 0.35, 0.35)
	_soft_box(Vector3(3.45, 2.85, -1.2), Vector3(2.1, 0.16, 1.55), dark, 0.07, self, 0.3, 0.4)
	_box(Vector3(3.45, 2.78, -0.415), Vector3(1.85, 0.032, 0.025), Color("b282c0"), self, 0.45)
	_box(Vector3(3.45, 1.48, -1.96), Vector3(2.1, 2.65, 0.12), dark)
	_soft_box(Vector3(4.48, 1.48, -1.2), Vector3(0.13, 2.7, 1.55), dark, 0.06, self, 0.35, 0.35)
	# Recessed intake grille and power switch on the tower's front edge.
	_box(Vector3(4.555, 1.48, -1.2), Vector3(0.025, 2.25, 1.27), Color("17212b"))
	for i in range(15):
		_box(Vector3(4.575, 0.47 + i * 0.145, -1.2), Vector3(0.025, 0.045, 1.20), Color("435264"))
	_ellipsoid(Vector3(4.58, 2.72, -0.83), Vector3(0.05, 0.12, 0.12), Color("66cbd7"), 0.5)
	for z in [-1.55, -1.30]:
		_box(Vector3(4.58, 2.72, z), Vector3(0.035, 0.055, 0.16), Color("101923"))
	_box(Vector3(2.41, 1.48, -1.2), Vector3(0.12, 2.7, 1.55), edge)
	_target("case", Vector3(4.48, 1.5, -0.5), Vector3(0.18, 2.7, 0.22))
	_register_module("case", first)
	first = get_child_count()
	_box(Vector3(3.42, 1.65, -1.78), Vector3(1.78, 2.14, 0.12), board)
	for i in range(8):
		_box(Vector3(2.68 + i * 0.21, 1.65, -1.712), Vector3(0.014, 1.95, 0.008), Color("438372"))
	for i in range(5):
		_box(Vector3(3.4, 0.73 + i * 0.42, -1.708), Vector3(1.55, 0.012, 0.008), Color("438372"))
	# Board controllers, capacitors, and expansion connectors.
	for i in range(6):
		_soft_box(
			Vector3(2.67 + (i % 3) * 0.18, 1.78 + floori(float(i) / 3.0) * 0.17, -1.665),
			Vector3(0.13, 0.12, 0.07),
			Color("293b45"),
			0.025,
			self,
			0.45,
			0.35
		)
	for y in [1.47, 0.92]:
		_box(Vector3(3.42, y, -1.67), Vector3(1.45, 0.075, 0.09), Color("273c49"))
		for i in range(9):
			_box(Vector3(2.80 + i * 0.15, y, -1.615), Vector3(0.055, 0.032, 0.025), Color("bd9b61"))
	_target("board", Vector3(3.45, 1.65, -1.69), Vector3(1.8, 2.15, 0.12))
	_register_module("board", first)
	first = get_child_count()
	_soft_box(Vector3(3.22, 2.08, -1.65), Vector3(0.67, 0.66, 0.16), metal, 0.035, self, 0.3, 0.65)
	_box(Vector3(3.22, 2.08, -1.565), Vector3(0.55, 0.55, 0.05), Color("b89956"))
	_soft_box(
		Vector3(3.22, 2.08, -1.54),
		Vector3(0.46, 0.45, 0.09),
		Color("b7c5cb"),
		0.03,
		self,
		0.25,
		0.7
	)
	_box(Vector3(3.55, 2.08, -1.55), Vector3(0.045, 0.51, 0.05), Color("c3c9cb"))
	cpu_light = _box(
		Vector3(3.22, 1.78, -1.48), Vector3(0.52, 0.035, 0.045), Color("58e6a1"), self, 0.8
	)
	cpu_stamp.text = "CPU"
	cpu_stamp.font_size = 26
	cpu_stamp.pixel_size = 0.0022
	cpu_stamp.modulate = Color("263747")
	cpu_stamp.position = Vector3(3.22, 2.08, -1.49)
	add_child(cpu_stamp)
	_target("processor", Vector3(3.22, 2.08, -1.48), Vector3(0.55, 0.55, 0.12))
	_register_module("processor", first)
	first = get_child_count()
	for i in range(2):
		_box(Vector3(3.76 + i * 0.22, 2.04, -1.55), Vector3(0.15, 0.83, 0.2), Color("315d78"))
	_target("memory", Vector3(3.87, 2.04, -1.42), Vector3(0.42, 0.88, 0.2))
	_register_module("memory", first)
	first = get_child_count()
	_box(Vector3(3.39, 1.23, -1.38), Vector3(1.62, 0.28, 0.48), metal)
	for i in range(2):
		_fan(Vector3(3.0 + i * 0.67, 1.23, -1.11), 0.2)
	_target("graphics", Vector3(3.39, 1.23, -1.1), Vector3(1.65, 0.36, 0.25))
	_register_module("graphics", first)
	first = get_child_count()
	_box(Vector3(3.02, 1.62, -1.53), Vector3(0.56, 0.12, 0.13), Color("c49d57"))
	_target("storage", Vector3(3.02, 1.62, -1.43), Vector3(0.6, 0.16, 0.15))
	_register_module("storage", first)
	first = get_child_count()
	_box(Vector3(3.44, 0.48, -1.15), Vector3(1.75, 0.48, 1.1), edge)
	_target("power", Vector3(3.45, 0.49, -0.58), Vector3(1.8, 0.5, 0.18))
	_register_module("power", first)
	first = get_child_count()
	_fan(Vector3(2.63, 2.35, -1.53), 0.24)
	_target("cooler", Vector3(2.63, 2.35, -1.42), Vector3(0.4, 0.48, 0.18))
	_register_module("cooler", first)
	# A separate accelerator bay for future systems.
	first = get_child_count()
	_box(Vector3(4.0, 0.85, -1.45), Vector3(0.55, 0.12, 0.35), Color("8b6cb0"))
	_target("accelerator", Vector3(4.0, 0.85, -1.23), Vector3(0.58, 0.16, 0.24))
	_register_module("accelerator", first)
	# A miniature rack represents later cluster and quantum infrastructure.
	first = get_child_count()
	_box(Vector3(-5.25, 1.15, -2.55), Vector3(1.1, 2.25, 0.85), edge)
	for i in range(7):
		_box(Vector3(-5.25, 0.28 + i * 0.28, -2.09), Vector3(0.92, 0.21, 0.07), metal)
		_box(Vector3(-4.92, 0.28 + i * 0.28, -2.04), Vector3(0.08, 0.06, 0.04), accent, self, 0.4)
	_target("rack", Vector3(-5.25, 1.15, -2.08), Vector3(1.1, 2.25, 0.15))
	_register_module("rack", first)
	# Separate the workstation from the lounge.
	var desk_offset := Vector3(2.4, 0, -8.5)
	for i in range(desk_first, get_child_count()):
		var node := get_child(i) as Node3D
		if node:
			node.position += desk_offset
	for slot in targets:
		targets[slot] += desk_offset
	for blade in fan_blades:
		blade.center += desk_offset


func set_circuit_telemetry(data: Dictionary) -> void:
	if data.is_empty():
		return
	circuit_data = data.duplicate()
	if is_instance_valid(monitor_material):
		var brightness := (
			0.42
			if float(circuit_data.shutdown_timer) > 0
			else 0.78 if float(circuit_data.heat) > 72 else 1.0
		)
		monitor_material.albedo_color = Color(brightness, brightness, brightness)
	if is_instance_valid(circuit_canvas):
		circuit_canvas.set_telemetry(circuit_data)
	if is_instance_valid(cpu_light):
		var heat := float(circuit_data.heat)
		var tone := (
			Color("ff5266")
			if float(circuit_data.shutdown_timer) > 0 or heat >= 95
			else Color("ffbc61") if heat > 72 else Color("58e6a1")
		)
		var material := cpu_light.material_override as StandardMaterial3D
		material.albedo_color = tone
		material.emission = tone
		material.emission_enabled = true
		material.emission_energy_multiplier = (
			0.25 if float(circuit_data.shutdown_timer) > 0 else 0.8
		)


func set_configuration(equipment: Dictionary, labels: Dictionary = {}) -> void:
	var cpu_name := str(labels.get("processor", "CPU"))
	cpu_stamp.text = cpu_name.replace("AMD ", "AMD\n").replace("Intel ", "Intel\n")
	for slot in modules:
		var active := str(equipment.get(slot, "")) != ""
		if previous_configuration.has(slot) and previous_configuration[slot] == active:
			continue
		previous_configuration[slot] = active
		for piece in modules[slot]:
			var node = piece["node"]
			if node is MeshInstance3D:
				var material := node.material_override as StandardMaterial3D
				material.albedo_color = (
					piece["color"]
					if active
					else (piece["color"] as Color).lerp(Color("34465b"), 0.65)
				)
				material.emission_enabled = active and bool(piece["glow"])
				material.emission_energy_multiplier = float(piece["emission"]) if active else 0.0
			elif node is Label3D:
				node.modulate = (
					piece["color"]
					if active
					else (piece["color"] as Color).lerp(Color("526579"), 0.65)
				)
	for slot in indicators:
		var material := indicators[slot].material_override as StandardMaterial3D
		var active := equipment.has(slot) and str(equipment[slot]) != ""
		material.albedo_color = Color("48e5c3") if active else Color("40566a")
		material.emission_enabled = active
		material.emission = Color("48e5c3")
		material.emission_energy_multiplier = 0.6 if active else 0.0


func set_focus(slot: String) -> void:
	focused = slot
	room_view = "desk"
	camera.fov = 45
	var location := slot
	if (
		slot
		in [
			"graphics2",
			"accelerator2",
			"hbm",
			"interconnect",
			"node",
			"facility",
			"qpu",
			"error_correction"
		]
	):
		location = "rack" if slot not in ["graphics2", "accelerator2"] else "accelerator"
	if targets.has(location):
		desired_aim = targets[location]
		var distance := (
			2.35 if slot in ["processor", "memory", "storage", "cooler", "accelerator"] else 5.1
		)
		if slot == "display":
			distance = 6.2
		desired_eye = desired_aim + Vector3(0.48, 0.44, 1.0).normalized() * distance
	else:
		desired_aim = DESK_AIM
		desired_eye = DESK_EYE
	_update_markers()


func set_room_view(view: String = "overview") -> void:
	focused = ""
	room_view = view
	_update_markers()
	match view:
		"sofa":
			desired_eye = Vector3(-6.1, -1.35, 1.0)
			desired_aim = Vector3(-12.5, -0.8, 1.0)
			camera.fov = 62
		"tv":
			desired_eye = Vector3(-6.4, -0.8, 1.0)
			desired_aim = Vector3(-12.5, -0.8, 1.0)
			camera.fov = 50
		_:
			desired_eye = ROOM_EYE
			desired_aim = ROOM_AIM
			camera.fov = 60


func _bounded_eye(value: Vector3) -> Vector3:
	return value.clamp(CAMERA_MIN, CAMERA_MAX)


func _update_markers() -> void:
	for slot in markers:
		markers[slot].visible = slot == hovered or slot == focused


func _process(delta: float) -> void:
	var speed := (
		2.0
		+ float(circuit_data.cooling_lvl) * 0.8
		+ (7.0 if float(circuit_data.fan_boost) > 0 else 0.0)
	)
	fan_angle = fmod(fan_angle + delta * speed, TAU)
	for blade in fan_blades:
		var node: MeshInstance3D = blade.node
		var offset: Vector3 = blade.offset
		var xy := Vector2(offset.x, offset.y).rotated(fan_angle)
		node.position = Vector3(blade.center) + Vector3(xy.x, xy.y, offset.z)
		node.rotation.z = float(blade.rotation) + fan_angle
	var weight := 1.0 - exp(-delta * 7.0)
	aim = aim.lerp(desired_aim, weight)
	desired_eye = _bounded_eye(desired_eye)
	eye = _bounded_eye(eye.lerp(desired_eye, weight))
	camera.position = eye
	camera.look_at(aim)


func _pick(point: Vector2) -> String:
	if not is_inside_tree():
		return ""
	var start := camera.project_ray_origin(point)
	var finish := start + camera.project_ray_normal(point) * 100.0
	var query := PhysicsRayQueryParameters3D.create(start, finish)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider.has_meta("slot"):
		return str(hit.collider.get_meta("slot"))
	if not hit.is_empty() and hit.collider.has_meta("room_action"):
		return "room:" + str(hit.collider.get_meta("room_action"))
	return ""


func _pan_view(screen_delta: Vector2) -> void:
	# Translate the eye and its target together in the camera's screen plane.
	var distance := desired_eye.distance_to(desired_aim)
	var viewport_height := maxf(get_viewport().get_visible_rect().size.y, 1.0)
	var units_per_pixel := 2.0 * tan(deg_to_rad(camera.fov) * 0.5) * distance / viewport_height
	var basis := camera.global_transform.basis
	var shift := (-basis.x * screen_delta.x + basis.y * screen_delta.y) * units_per_pixel
	var aim_min := Vector3(-12.35, -3.38, -12.35)
	var aim_max := Vector3(12.35, 10.3, 12.35)
	var minimum := (CAMERA_MIN - desired_eye).max(aim_min - desired_aim)
	var maximum := (CAMERA_MAX - desired_eye).min(aim_max - desired_aim)
	shift = shift.clamp(minimum, maximum)
	desired_eye += shift
	desired_aim += shift


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if left_down and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if event.position.distance_to(down_at) > 5.0:
				dragging = true
			if not dragging:
				return
			_pan_view(event.relative)
			return
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			var offset := desired_eye - desired_aim
			var radius := maxf(offset.length(), 0.01)
			var yaw: float = atan2(offset.x, offset.z) - event.relative.x * 0.008
			var pitch: float = clampf(
				asin(clampf(offset.y / radius, -1, 1)) + event.relative.y * 0.008, 0.12, 1.35
			)
			desired_eye = _bounded_eye(
				(
					desired_aim
					+ Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * radius
				)
			)
			return
		var next := _pick(event.position)
		if next != hovered:
			hovered = next
			_update_markers()
			device_hovered.emit(hovered)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			left_down = true
			dragging = false
			down_at = event.position
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			var should_pick: bool = (
				left_down and not dragging and event.position.distance_to(down_at) <= 5.0
			)
			left_down = false
			dragging = false
			if not should_pick:
				return
			var slot := _pick(event.position)
			if slot.begins_with("room:"):
				room_action_chosen.emit(slot.trim_prefix("room:"))
			elif slot != "":
				device_chosen.emit(slot)
		elif (
			event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
		):
			var offset := desired_eye - desired_aim
			var scale_factor := 0.88 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.14
			desired_eye = _bounded_eye(
				(
					desired_aim
					+ offset.normalized() * clampf(offset.length() * scale_factor, 1.8, 24.0)
				)
			)
