extends SceneTree

func _initialize():
	start.call_deferred()

func snap(name):
	for j in 6: await process_frame
	await RenderingServer.frame_post_draw
	var picture=root.get_texture().get_image()
	picture.save_png("res://docs/lounge-"+name+".png")
	picture.resize(640,360,Image.INTERPOLATE_LANCZOS)
	picture.save_png("user://"+name+".png")

func start():
	var g=load("res://lounge/lounge.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.set_process(false)
	g.page="photo"
	g.modulate.a=0.
	g.queue_redraw()
	print(OS.get_user_data_dir())
	g.cam.fov=49
	for i in 5:
		var actor=g.world.visitor(i)
		actor.position=Vector3((i-2)*.754,0,1.7)
		actor.rotation.y=-.093*(i-2)
		actor.add_to_group("portrait")
		actor.get_meta("rig").animate(.63+i*.54,i>2,-1,false,0.,true,null)
	g.cam.position=Vector3(.3,1.54,4.34)
	g.cam.look_at(Vector3(0,1.03,1.7))
	await snap("guests")
	g.cam.position=Vector3(-.919,1.58,2.514)
	g.cam.look_at(Vector3(-1.126,1.515,1.72))
	await snap("portrait")
	for actor in get_nodes_in_group("portrait"): actor.free()
	for i in 5:
		var p=g.s.places[i]
		p.guest=i
		p.visitor=100+i
		p.left=30.
	g.visitors(0.,true)
	for j in 110: g.visitors(.02)
	g.cam.position=Vector3(-.87,1.5,2.166)
	g.cam.look_at(Vector3(-2.12,1.,1.15))
	await snap("gaming")
	g.cam.position=Vector3(2.54,1.59,-3.77)
	g.cam.look_at(Vector3(4.,1.06,-4.365))
	await snap("driver")
	g.cam.position=Vector3(1.,1.91,1.35)
	g.cam.look_at(Vector3(2.71,1.,.05))
	await snap("billiards")
	quit()
