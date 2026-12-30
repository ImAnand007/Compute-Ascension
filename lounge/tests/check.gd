extends SceneTree

const Scene=preload("res://lounge/lounge.tscn")
const Layout=preload("res://lounge/layout.gd")
const TEST_SAVE="user://lounge_test_only.json"
var g
var checks=0
var errors=0

func _initialize():
	run.call_deferred()

func check(ok,desc):
	checks+=1
	if not ok:
		push_error(desc)
		errors+=1

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func click(pos):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=pos
	g._input(e)

func visit(i):
	var item=g.s.layout[i]
	g.eye=Layout.approach(item)
	g.yaw=item[2]*PI/2
	g.pitch=-.55
	g.camera_view()
	g.aim()

func face_guest(id):
	var node=g.people[id].node
	var target=node.position+Vector3.UP*(node.get_meta("rig").body.position.y+.55)
	var origin=Vector2(target.x,target.z)
	for offset in [Vector2(1.55,.8),Vector2(1.55,-.6),Vector2(-1.55,.8),Vector2(0,1.65)]:
		g.eye=origin+offset
		if not g.nav.walkable(g.eye): continue
		g.yaw=atan2(offset.x,offset.y)
		g.pitch=atan2(target.y-g.cam.position.y,offset.length())
		g.camera_view()
		g.aim()
		if g.speaking==id: return

func place(at):
	click(g.ORIGIN+at*g.SCALE)

func step(ticks):
	for i in ticks:
		g._process(.05)

func click_screen(scene,local):
	var uv=scene.lens.unproject_position(local)/Vector2(scene.viewport.size)
	var p=(uv-Vector2(.5,.5))*scene.size2
	click(g.cam.unproject_position(scene.surface.to_global(Vector3(p.x,-p.y,0))))

func controls(i):
	var scene=g.arena
	var game=g.cabinet
	check(scene.machine==g.objects[g.active] and scene.stage.is_inside_tree(),"3D play area "+str(i))
	match i:
		0:
			click_screen(scene,Vector3(game.pos.x-440,190-game.pos.y,0)*.01)
			check(game.score==1,"shoot through two camera projections")
		1:
			key(KEY_SPACE)
			check(game.v.y<0,"jump on console")
		2:
			key(KEY_SPACE)
			step(1)
			check(game.shots.size()>0,"fire on arcade")
		3:
			key(KEY_RIGHT)
			step(4)
			check(game.lane==2 and scene.hero.position.x>0,"steer car")
		4:
			click(g.cam.unproject_position(scene.mobiles[5].global_position))
			step(4)
			check(game.chosen==5 and scene.mobiles[5].rotation.y>2.,"select and flip VR tile")
		5:
			click(g.cam.unproject_position(scene.mobiles[1].global_position))
			check(not game.still(),"shoot pool")
		6:
			var aim=Vector2(130,120)
			click(g.cam.unproject_position(scene.surface.to_global(scene.ground(aim))))
			step(1)
			check(game.served and game.pointer.distance_to(aim)<.1,"serve hockey at projected position")
		7:
			game.items=[Vector2(2,302)]
			click_screen(scene,Vector3(.7,0,1.54))
			check(game.score==1,"select dance lane")
		8:
			key(KEY_RIGHT)
			check(game.flipping(1),"right flipper")

func run():
	seed(6127)
	g=Scene.instantiate()
	g.testing=true
	root.add_child(g)
	g.set_process(false)
	await process_frame
	check(g.walking(),"open at floor level")
	for i in 11:
		var item=g.s.layout[i]
		if not item: continue
		var reason=g.tester.check(g.s.layout,i,item,g.eye)
		check(reason=="","starter layout %d  "%i+reason)
		visit(i)
		check(g.focus_id==i,"station recognition %d"%i)
	visit(0)
	key(KEY_P)
	check(g.page=="brief" and g.active==0,"play at the PC")
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	check(g.page=="round" and g.held,"pause at the station")
	key(KEY_ESCAPE)
	check(not g.held,"unpause")
	g.act("leave_game")
	check(g.walking() and g.arena==null and g.active==-1,"leave the game")
	g.s.view=g.SPAWN.duplicate()
	g.setup()
	var pos=g.eye
	g.move_player(Vector2.UP,.1,false)
	check(pos.distance_to(g.eye)>.25,"movement")
	g.eye=Vector2(-2,3)
	g.yaw=0
	for i in 120:
		g.move_player(Vector2.UP,.016,true)
	check(g.eye.y>=2.35 and g.eye.y<=2.6,"collision")
	g.setup()
	key(KEY_B)
	check(g.page=="plan","design hotkey")
	await process_frame
	await process_frame
	click(Vector2(116,161))
	check(g.page=="build","open station store")
	await process_frame
	await process_frame
	click(Vector2(341,276))
	check(g.page=="plan" and g.edit==5,"choose PC")
	place(Vector2(0,3))
	check(g.edit==5 and g.s.cash==240,"reserved aisle")
	place(Vector2(2.75,-.5))
	check(g.edit==5 and g.s.cash==240,"overlap")
	key(KEY_R)
	place(Vector2(-3.25,-1.25))
	check(g.s.places[5].kind==0 and g.s.cash==60 and g.edit==-1,"install PC "+g.blocked)
	if g.edit>-1:
		quit(1)
		return
	check(g.s.layout[5][2]==1,"rotation")
	place(Vector2(-3.25,-1.25))
	key(KEY_R)
	place(Vector2(-3.75,-1.5))
	check(g.s.layout[5][0]==-3.75,"move item "+g.blocked)
	g.cancel_placement()
	var count=g.s.layout.size()
	g.act("decor2")
	place(Vector2(4.75,3.25))
	check(g.s.layout.size()==count+1,"build partition "+g.blocked)
	place(Vector2(4.75,3.25))
	key(KEY_DELETE)
	check(g.s.layout.size()==count,"remove décor")
	g.act("finish0")
	g.act("finish1")
	g.act("finish2")
	check(g.s.style==[1,1,1],"finishes")
	g.act("name")
	g.name_input.text="Nova Lounge"
	g.act("name_ok")
	check(g.world.marquee.text=="NOVA LOUNGE" and g.page=="plan","custom café sign")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	g.act("quality")
	check(g.page=="pause" and not g.s.quality and not g.world.environment.ssr_enabled,"fast rendering")
	key(KEY_ESCAPE)
	key(KEY_O)
	step(75)
	check(g.s.phase=="open" and g.s.queue.size()==1 and g.s.time==0.,"opening")
	var walk=g.people[0].node.get_meta("rig")
	walk.animate(PI*.5,true,-1,false,0.,true,null)
	var lift=walk.shoes[1].position.y-walk.shoes[0].position.y
	walk.animate(PI*1.5,true,-1,false,0.,true,null)
	check(lift>.12 and walk.shoes[0].position.y-walk.shoes[1].position.y>.12,"alternating planted feet")
	walk.animate(.1*TAU,true,-1,false,0.,true,null)
	var planted=walk.shoes[0].position+walk.body.position
	walk.animate(.3*TAU,true,-1,false,0.,true,null)
	var contact=walk.shoes[0].position+walk.body.position
	check(absf(contact.z-planted.z+.2*walk.STRIDE_LENGTH)<.001 and is_equal_approx(contact.y,planted.y),"stance leg stays planted as the actor advances")
	for who in 5:
		for clip_key in g.Voices.KEYS:
			var clip=g.voice.clip(who,clip_key)
			check(clip!=null and not clip.stereo and clip.get_length()>.45,"load positional line %d/%s"%[who,clip_key])
	step(60)
	check(g.people[0].called_stage==-1 and g.people[0].bubble==g.FOOD_REQUESTS[1] and g.voice.line=="food1","waiting guest calls for their actual order")
	check(g.voice.speaker.get_parent()==walk.head and g.voice.speaker.max_distance==10.,"callout comes from the guest and fades across the room")
	g.voice.stop()
	step(60)
	check(g.voice.line=="","waiting guest calls only once")
	key(KEY_E)
	check(g.page=="talk","speak to Riya")
	check(g.voice.line=="arrival" and g.voice.pending.get("key")=="food1","greeting queues the guest's order in conversation")
	g.voice.speaker.stop()
	step(1)
	check(g.voice.line=="food1","guest asks for the order after the greeting ends")
	key(KEY_2)
	check(g.chat_topic=="game","ask Riya about her game")
	check(g.voice.line=="tip0","game tip interrupts the previous reply")
	key(KEY_1)
	check(g.chat_topic=="order" and g.s.queue[0].order_taken and g.s.stock[1]==4,"take soda order without using stock before seating")
	check(g.voice.line=="order","guest acknowledges taking the order")
	key(KEY_M)
	step(1)
	check(not g.voice.busy() and g.voice.pending.is_empty(),"mute stops a voice and clears queued speech")
	key(KEY_M)
	key(KEY_E)
	check(g.s.places[0].guest==0 and g.s.stock[1]==3,"seat and sell soda")
	var riya=g.people[0].node
	var intermediate_seat=false
	var smooth_descent=true
	for i in 140:
		var last_y=walk.body.position.y
		step(1)
		if walk.blend>0. and walk.blend<1.:
			intermediate_seat=true
			smooth_descent=smooth_descent and absf(walk.body.position.y-last_y)<.062
	check(intermediate_seat and smooth_descent,"hips lower through a continuous chair transition")
	check(riya.position.distance_to(Vector3(-2.117,0.,1.59))<.1,"Riya reaches PC "+str(riya.position))
	var hand=walk.hands[0].position
	var elapsed=g.exhibits[0].game.t
	step(4)
	check(walk.hands[0].position.distance_to(hand)>.002 and g.exhibits[0].game.t>elapsed,"customer controls live PC")
	face_guest(0)
	key(KEY_E)
	check(g.chat_station==0 and g.page=="talk","walk up and talk to a seated player (%s, %s, %s, %s)"%[g.speaking,g.focus_id,g.people[0].docked,g.eye])
	check(g.voice.line=="playing","guest responds mid-round")
	step(10)
	check(walk.attention.length()>.5,"seated guest looks up in conversation")
	key(KEY_1)
	check(g.s.stock[1]==3,"check-in cannot bill an already delivered soda twice")
	key(KEY_E)
	check(g.walking(),"return to the floor after a seated conversation")
	g.voice.stop()
	var began_rising=false
	var stayed_at_chair=true
	var result_spoken=false
	var cheer_played=false
	for i in 416:
		step(1)
		var result=g.s.places[0].result
		if not result.is_empty() and is_instance_valid(riya):
			var expected="win" if result.score>=result.goal else "loss"
			result_spoken=result_spoken or (walk.emote==expected and g.people[0].bubble_time>0.)
			cheer_played=cheer_played or g.voice.reaction_line=="win"
		if is_instance_valid(riya) and walk.blend<.99 and g.s.places[0].left<=0. and walk.blend>.07:
			began_rising=true
			stayed_at_chair=stayed_at_chair and riya.position.distance_to(Vector3(-2.117,0.,1.566))<.035
	check(g.s.cash==97 and g.s.served==1 and g.s.orders==1,"payout")
	check(result_spoken and g.s.places[0].result.won,"Riya clears the real cabinet target and celebrates")
	check(cheer_played,"real win triggers the guest's voiced cheer")
	check(began_rising and stayed_at_chair,"customer rises at the chair before walking away")
	g.save_path=TEST_SAVE
	g.testing=false
	g.save()
	g.testing=true
	var data=JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE))
	check(data.layout[5][0]==-3.75 and data.style[0]==1 and data.cash==97,"persistent layout and profit")
	var again=Scene.instantiate()
	again.save_path=TEST_SAVE
	root.add_child(again)
	again.set_process(false)
	again.testing=true
	check(again.page=="pause" and again.s.cash==97 and again.s.served==1,"open shift reloads paused")
	check(again.world.marquee.text=="NOVA LOUNGE" and not again.s.quality and again.eye.is_equal_approx(g.eye),"sign, graphics and location restored")
	again.act("close")
	again._process(.016)
	check(again.walking() and again.objects[5].position.x==-3.75 and again.s.phase=="open","resume with installed machine")
	again.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	for turns in 900:
		if g.s.phase=="report": break
		for i in 10:
			if g.s.places[i].status!="":
				visit(i)
				g.interact()
		for guest in g.s.queue.duplicate():
			if g.best_seat(guest)>=0:
				g.talk(guest)
				key(KEY_E)
		step(6)
	check(g.s.phase=="report" and g.s.served>=5 and g.s.earned,"full shift")
	g.act("next")
	g.s.cash=5000
	for kind in [4,6,7,8]:
		g.act("build")
		g.act("buy"+str(kind))
		var found=false
		for j in 40:
			for i in 56:
				var at=Vector2(-6.75+i*.25,-4.75+j*.25)
				g.mouse=g.ORIGIN+at*g.SCALE
				g.move_preview()
				if g.blocked=="":
					g.plan_click()
					found=true
					break
			if found: break
		check(found,"additional station "+str(kind))
		g.act("close")
		if kind==6: g.act("expand")
	check(g.model.kinds().size()==9,"nine playable types")
	for i in 10:
		var p=g.s.places[i]
		if p.kind<0: continue
		p.visitor=1000+i
		p.guest=i%5
		p.left=10.
	g.visitors(0.,true)
	for i in 10:
		var p=g.s.places[i]
		if p.kind<0: continue
		var actor=g.people[p.visitor].node
		var rig=actor.get_meta("rig")
		check(rig.visor.visible==(p.kind==4) and rig.pad.visible==(p.kind==1) and is_equal_approx(rig.body.position.y,.59)==(p.kind in [0,1,3]),"playing pose "+str(i))
		if p.kind==4: check(not g.objects[i].get_node("Visor").visible,"visor taken off stand")
	g.act("demo0")
	check(g.walking(),"cannot start a game while all setups of that kind are occupied")
	for p in g.s.places:
		p.left=0.
		p.status=""
	for i in 9:
		g.act("demo"+str(i))
		g.act("start")
		step(5)
		check(g.page=="round" and g.cabinet.k==i,"minigame "+str(i))
		controls(i)
		var scene=g.arena
		g.act("close")
		check(not is_instance_valid(scene.stage) and g.arena==null,"release station "+str(i))
		g.act("close")
	g.act("pause")
	g.act("reset")
	g.act("reset")
	check(g.walking() and g.s.cash==240 and g.s.layout==Layout.INITIAL,"reset")
	key(KEY_B)
	g.act("clear_decor")
	check(g.s.layout.size()>11,"confirm before clearing decor")
	g.act("clear_decor")
	check(g.s.layout.size()==11 and g.objects.has(10) and g.objects.has(0),"clear decor keeps bar and stations")
	await delivery_and_loss()
	print("3D checks ",checks,"  failures ",errors)
	quit(errors)

func delivery_and_loss():
	key(KEY_ESCAPE)
	g.model.open()
	g.s.queue[0].who=3
	g.s.stock[1]=0
	g.visitors(0.)
	key(KEY_1)
	key(KEY_1)
	check(not g.s.queue[0].get("order_taken",false),"sold-out item cannot be added to the order")
	await process_frame
	await process_frame
	click(Vector2(265,540))
	check(g.s.cash==232 and g.s.stock[1]==4,"restock the requested item from the conversation")
	key(KEY_E)
	var session=g.s.places[0]
	check(session.food==-1 and session.food_request==1,"seat first and keep request for later")
	step(164)
	face_guest(0)
	g.voice.stop()
	step(60)
	check(g.people[0].called_stage==0 and g.voice.line=="food1","seated guest calls out for the outstanding order")
	face_guest(0)
	key(KEY_E)
	check(g.chat_station==0 and g.page=="talk","return to the seated guest for their order")
	key(KEY_1)
	key(KEY_1)
	check(g.chat_topic=="served" and session.food==1 and g.s.stock[1]==3,"deliver one soda during the session")
	check(g.voice.line=="served","guest thanks you for delivery")
	key(KEY_E)
	g.voice.stop()
	for i in 380:
		step(1)
		if not session.result.is_empty(): break
	var result=session.result
	check(not result.is_empty() and not result.won and result.score==g.exhibits[0].game.score,"record the real missed target")
	if not result.is_empty() and not result.won:
		var rig=g.people[0].node.get_meta("rig")
		step(5)
		check(rig.emote=="loss" and g.people[0].bubble==g.LOSSES[3],"missed target triggers the guest's loss reaction")
		check(g.voice.reaction_line=="loss","missed target plays the guest's loss voice")
		g.save_path=TEST_SAVE
		g.testing=false
		g.save()
		g.testing=true
		var again=Scene.instantiate()
		again.save_path=TEST_SAVE
		root.add_child(again)
		again.set_process(false)
		again.testing=true
		check(again.exhibits[0].game.done and again.s.places[0].result==result,"keep the completed result when resuming a save")
		check(again.voice.line=="" and again.voice.reactions.is_empty(),"loading a finished round stays quiet")
		again.free()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	for i in 130:
		step(1)
		if session.left<=0.: break
	check(g.s.orders==1 and g.s.cash==269,"late order billed once when the guest leaves")
