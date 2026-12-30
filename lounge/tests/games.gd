extends SceneTree

func _initialize():
	start.call_deferred()

func snap(name):
	for j in 5: await process_frame
	await RenderingServer.frame_post_draw
	var picture=root.get_texture().get_image()
	picture.save_png("res://docs/lounge-"+name+".png")
	picture.resize(544,306,Image.INTERPOLATE_LANCZOS)
	picture.save_png("user://"+name+".png")

func start():
	var g=load("res://lounge/lounge.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.set_process(false)
	print(OS.get_user_data_dir())
	for k in 9:
		g.slot=k if k<4 else 4
		if k>=4:
			g.s.places[4].kind=k
			g.s.layout[4][3]=k
			g.refresh()
		g.act("demo"+str(k))
		g.act("start")
		g.cabinet.pointer=Vector2(180,147)
		if k==2: g.cabinet.press(KEY_SPACE,true)
		if k==4:
			g.cabinet.pointer=g.cabinet.card(6).get_center()
			g.cabinet.press(MOUSE_BUTTON_LEFT,true)
		for j in 82: g._process(.02)
		g.queue_redraw()
		await snap("game"+str(k))
		g.act("leave_game")
	quit()
