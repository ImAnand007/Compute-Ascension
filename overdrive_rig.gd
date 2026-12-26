extends Node3D

# The board faces +Z. All lights, traces and fan rotors are local to the assembly.
const Bevel := preload("res://rounded_mesh.gd")
const BLACK := "070e19"
const PCB := "0b2533"
const STEEL := "42546b"
const ALLOY := "91a4b7"
const COPPER := "c07541"
const AQUA := "32edff"
const LIME := "6dfbb5"
const GOLD := "ffb34d"
const PURPLE := "bb92ff"
var rotors: Array[Node3D] = []
var materials := {}
var tiers := [[],[],[],[],[]]
var alerts: StandardMaterial3D
var assembly := Node3D.new()
var camera := Camera3D.new()
var boost_light := OmniLight3D.new()
const PINS := [
	Vector3(-0.55,0.79,0.81),Vector3(-1.86,-1.19,1.16),Vector3(1.12,0.79,0.76),
	Vector3(-2.55,0.81,0.59),Vector3(2.56,0.82,0.64)
]

# Project the component markers through the same moving camera as the mesh.
func pin(id: int) -> Vector2:
	return camera.unproject_position(assembly.to_global(PINS[id])) / Vector2(get_viewport().size)

func _paint(tone: String, glow := false) -> StandardMaterial3D:
	var key := tone + ("+" if glow else "")
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tone)
		mat.metallic = 0.32 if not glow else 0.0
		mat.roughness = 0.39
		if glow:
			mat.emission_enabled = true
			mat.emission = Color(tone)
			mat.emission_energy_multiplier = 1.1
		materials[key] = mat
	return materials[key]

func _item(shape: Mesh, at: Vector3, tone: String, glow := false, parent: Node3D = assembly) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = _paint(tone,glow)
	parent.add_child(piece)
	piece.position = at
	return piece

func _plate(x: float, y: float, z: float, w: float, h: float, d: float,
		tone: String, glow := false, radius := 0.045) -> MeshInstance3D:
	return _item(Bevel.make(Vector3(w,h,d),radius),Vector3(x,y,z),tone,glow)

func _disc(x: float, y: float, z: float, radius: float, depth: float, tone: String, glow := false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = depth
	mesh.radial_segments = 40 if radius > 0.15 else 12
	var piece := _item(mesh,Vector3(x,y,z),tone,glow)
	piece.rotation.x = PI/2
	return piece

func _pipe(a: Vector3, b: Vector3, radius: float, tone: String, glow := false) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)+0.01
	mesh.radial_segments = 12
	var tube := _item(mesh,(a+b)*0.5,tone,glow)
	tube.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func _fan(x: float, y: float, radius: float, z: float, tone: String) -> void:
	_disc(x,y,z,radius,0.15,BLACK)
	_disc(x,y,z+0.08,radius*0.95,0.023,tone,true)
	_disc(x,y,z+0.106,radius*0.9,0.046,PCB)
	var rotor := Node3D.new()
	assembly.add_child(rotor)
	rotor.position = Vector3(x,y,z+0.15)
	rotors.append(rotor)
	var blade := Bevel.make(Vector3(radius*0.62,radius*0.23,0.065),0.028)
	for j in 11:
		var a := TAU * j/11.0
		var p := Vector3(cos(a),sin(a),0)*radius*0.55
		var fin := _item(blade,p,STEEL,false,rotor)
		fin.rotation = Vector3(0.45,0,a+0.44)
	_disc(x,y,z+0.18,radius*0.29,0.17,BLACK)
	_disc(x,y,z+0.272,radius*0.18,0.025,tone,true)
	_disc(x,y,z+0.29,radius*0.115,0.025,STEEL)

func _processor() -> void:
	var x := -0.55
	var y := 0.79
	_plate(x,y,0.2,2.03,2.03,0.19,BLACK)
	_plate(x,y,0.31,1.93,1.93,0.10,ALLOY)
	for i in 16:
		var dx := -0.81+i*0.108
		for side in [-1,1]:
			_plate(x+dx,y+side*0.94,0.39,0.042,0.22,0.055,COPPER)
			_plate(x+side*0.94,y+dx,0.39,0.22,0.042,0.055,COPPER)
	_plate(x,y,0.48,1.79,1.79,0.26,BLACK)
	alerts = _paint("22f3df",true)
	_plate(x,y,0.62,1.64,1.64,0.045,"22f3df",true)
	_plate(x,y,0.665,1.55,1.55,0.065,"163247")
	for i in 3:
		for j in 3:
			var dx := x+0.47*(i-1)
			var dy := y+0.47*(j-1)
			_plate(dx,dy,0.72,0.429,0.429,0.06,BLACK)
			var tile := _plate(dx,dy,0.757,0.37,0.37,0.045,"146963" if i!=1 or j!=1 else "22f3df",true)
			if i == 2:
				tiers[0].append([tile, 1 if j < 2 else 2])
			for k in 2:
				_plate(dx,dy-0.115+k*0.078,0.782,0.305,0.023,0.015,PCB)

func _graphics() -> void:
	_plate(-0.03,-1.19,0.36,5.86,1.65,0.44,BLACK)
	for j in 32:
		_plate(-2.8+0.18*j,-1.19,0.64,0.08,1.52,0.17,STEEL)
	_plate(-0.03,-1.19,0.77,5.77,1.37,0.13,"172638")
	for i in [-1,1]:
		_plate(-0.03,-1.19+i*0.72,0.82,5.67,0.06,0.065,ALLOY)
		_plate(-0.03,-1.19+i*0.62,0.85,2.1,0.036,0.045,LIME,true)
	for i in 2:
		_fan(-1.86+i*1.93,-1.19,0.79,0.845,AQUA)
	for i in 8:
		var bar := _plate(1.24+i*0.17,-1.19,0.9,0.072,0.81,0.11,LIME if i%2 else STEEL,i%2==1)
		bar.rotation.z = -0.32
		if i >= 4:
			tiers[1].append([bar,1 if i < 6 else 2])
	for side in [-1,1]:
		_disc(-0.03+side*2.74,-1.19,0.9,0.063,0.09,ALLOY)

func _board() -> void:
	_plate(0,0,-0.09,6.42,4.4,0.19,BLACK)
	_plate(0,0,0.024,6.29,4.29,0.052,PCB)
	for x in [-3.0,3.0]:
		for y in [-1.98,1.98]:
			_disc(x,y,0.067,0.094,0.048,COPPER)
			_disc(x,y,0.1,0.064,0.024,STEEL)
			_plate(x,y,0.116,0.10,0.02,0.01,BLACK).rotation.z = 0.7
	# Top-edge bus and plated contacts.
	for i in 3:
		var y := 1.94 + i*0.055
		_plate(-0.42,y,0.065,3.72,0.018,0.012,"46727d")
		for x in [-2.28,1.44]:
			_disc(x,y,0.075,0.023,0.02,COPPER)
	for i in 8:
		var x := 1.66+i*0.156
		_plate(x,2.0,0.083,0.099,0.172,0.052,BLACK)
		_plate(x,2.0,0.114,0.065,0.122,0.018,COPPER)
	for i in 8:
		var y := 0.24 + i*0.185
		var tone := AQUA if i%3==1 else COPPER
		_pipe(Vector3(0.3,y,0.061),Vector3(0.59,y,0.061),0.013,tone,i%3==1)
		_pipe(Vector3(0.59,y,0.061),Vector3(0.9,y+0.28,0.061),0.013,tone,i%3==1)
		_pipe(Vector3(0.9,y+0.28,0.061),Vector3(2.7,y+0.28,0.061),0.013,tone,i%3==1)
	# Power stages, chokes and a finned VRM heatsink.
	_plate(-2.56,0.8,0.26,0.79,2.06,0.39,BLACK)
	for i in 13:
		_plate(-2.56,-0.06+i*0.145,0.48,0.72,0.075,0.16,STEEL)
	_plate(-2.72,0.81,0.575,0.048,1.91,0.049,GOLD,true)
	for i in 6:
		var y := 0.02+i*0.33
		_disc(-1.92,y,0.22,0.118,0.32,BLACK)
		_disc(-1.92,y,0.39,0.11,0.036,ALLOY)
		if i > 1:
			tiers[3].append([_disc(-1.92,y,0.415,0.078,0.024,GOLD,true),1 if i<4 else 2])
	# Populated DIMMs stand clear of the empty sockets.
	for i in 3:
		var x := 1.12+i*0.37
		_plate(x,0.79,0.16,0.305,2.23,0.2,BLACK)
		var module := _plate(x,0.79,0.45,0.156,2.12,0.52,STEEL)
		var light := _plate(x,0.79,0.73,0.099,1.94,0.07,PURPLE,true)
		tiers[2].append([module,i])
		tiers[2].append([light,i])
		for s in [-1,1]:
			_plate(x,0.79+s*1.05,0.33,0.27,0.14,0.27,ALLOY)
	_plate(2.56,0.82,0.27,0.61,2.13,0.35,BLACK)
	for i in 12:
		_plate(2.56,-0.09+i*0.16,0.5,0.59,0.086,0.17,STEEL)
	for i in 2:
		tiers[4].append([_plate(2.48+i*0.17,0.8,0.596,0.074,1.89,0.03,AQUA,true),i+1])
	_processor()
	_graphics()

func _ready() -> void:
	add_child(assembly)
	_board()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 5.82
	camera.position = Vector3(3.65,4.3,10.7)
	camera.look_at(Vector3(0,0,0.36))
	camera.current = true
	assembly.add_child(boost_light)
	boost_light.omni_range = 2.8
	boost_light.omni_attenuation = 1.2
	for spec in [[Vector3(-4,6,5),"cfeeff",2.1],[Vector3(4,-2,3),"6abeff",1.35],[Vector3(-5,-3,2),"ffb666",0.76]]:
		var light := DirectionalLight3D.new()
		add_child(light)
		light.position = spec[0]
		light.look_at(Vector3.ZERO)
		light.light_color = Color(spec[1])
		light.light_energy = spec[2]
		if spec[1] == "cfeeff":
			light.shadow_enabled = true
			light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			light.directional_shadow_max_distance = 17.0
			light.shadow_opacity = 0.68

func update_rig(parts: Array, heat: float, burst: bool, pointer: Vector2, delta: float, focus := 0) -> void:
	for i in 5:
		for item in tiers[i]:
			item[0].visible = parts[i] >= item[1]
	var tone := Color("ff334b") if heat>72 else Color("ffab40") if heat>58 else Color("22f3df")
	alerts.emission = tone
	alerts.albedo_color = tone
	boost_light.visible = focus != 0 or burst
	boost_light.light_color = Color(AQUA if burst or focus == 1 else LIME)
	boost_light.position = Vector3(-0.55,0.79,1.68) if focus == 1 else Vector3(-0.62,-1.18,1.96)
	boost_light.light_energy = 2.7 if burst else 1.65
	for rotor in rotors:
		rotor.rotate_z(-delta*(3.0+parts[4]*2.0+(13.0 if burst else 0.0)))
	assembly.rotation.y = lerpf(assembly.rotation.y, -pointer.x*0.37, 1-exp(-6.0*delta))
	assembly.rotation.x = lerpf(assembly.rotation.x, pointer.y*0.26, 1-exp(-6.0*delta))
