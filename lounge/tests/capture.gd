extends SceneTree

func _initialize():
	start.call_deferred()

func snap(st):
	for i in 9:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/lounge-"+st+".png")

func start():
	var g=load("res://lounge/lounge.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	await snap("first")
	g.act("open")
	for i in 120:
		g.visitors(.02)
	await snap("customer")
	g.interact()
	await snap("talk")
	g.act("match")
	for i in 205:
		g.visitors(.02)
	g.act("plan")
	await snap("plan")
	g.act("close")
	g.eye=Vector2(-1.03,2.89)
	g.yaw=.483
	g.pitch=-.245
	await snap("pc")
	g.eye=Vector2(2.,3.5)
	g.yaw=-.97
	g.pitch=-.083
	await snap("bar")
	g.act("desk")
	await snap("desk")
	g.act("plan")
	g.act("finish1")
	g.act("finish2")
	g.act("close")
	g.eye=Vector2(.5,.75)
	g.yaw=.2
	g.pitch=-.058
	await snap("racing")
	quit()
