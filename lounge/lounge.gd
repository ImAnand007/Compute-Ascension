extends "res://parlour/cafe.gd"

const Models=preload("res://lounge/models.gd")
const Arena=preload("res://lounge/arena.gd")
const Voices=preload("res://lounge/voices.gd")
var voice=Voices.new()
var arena
var exhibits={}
var active=-1
const Layout=preload("res://lounge/layout.gd")
const GLASS=Color(.026,.037,.063,.88)
const ORIGIN=Vector2(640,360)
const SCALE=49.
const SPAWN=[.75,4.75,.276,-.097]
const FOOD_REQUESTS=["Hey, could I get a coffee?","Hey, could I get a soda?","Hey, could I get a slice of pizza?"]
const ARRIVAL_LINES=["Hey! Can I grab a spot? I want to beat my last score.","What's up! Got room for one more?","Hey. I'm back for another crack at it.","Hi. Got a spot free?","Hi! Could I get a turn? I've got a little time."]
const PLAYING_LINES=["Give me a second, I'm mid-round.","Hang on, I'm in the middle of a run.","One sec. I'm in the middle of a round.","Almost done with this round.","I've got a round going, just a sec."]
const WINS=["Yes! Got it.","That was a good run!","Let's go!","There it is!","Oh! I did it!"]
const LOSSES=["Ah, I rushed the last part.","Ah, I can do better.","Ugh. Well, that fell apart.","Ah. I'll get it next time.","Oh, that one got away from me."]
const ORDER_LINES=["Perfect, thanks.","That's great, thanks!","Sounds good!","Thanks for that.","Lovely, thank you."]
const SERVED_LINES=["Just what I needed.","Thanks!","Nice, cheers.","That'll help.","Thank you!"]
const GAME_TIPS=[
	"I wait for the target to settle. Chasing it wastes shots.",
	"Once I get the jump timing, the whole run clicks.",
	"Moving the ship is harder than remembering to fire.",
	"I watch two lanes ahead so I don't have to swerve.",
	"I remember where the symbols landed, then go back for the pairs.",
	"I try to leave the white ball somewhere useful.",
	"I aim away from the keeper. Straight shots just come back.",
	"I keep my eyes on the hit line. Looking up throws me off.",
	"I flip late so the ball goes back up the table."
]
var world=Models.new()
var cam=Camera3D.new()
var nav=Layout.new()
var tester=Layout.new()
var objects={}
var people={}
var eye=Vector2.ZERO
var yaw=0.
var pitch=0.
var stride=0.
var bob=0.
var focus_id=-1
var speaking=-1
var edit=-1
var held_item=[]
var preview
var blocked=""
var highlighted=-1
var from_plan=false
var scene_ready=false
var name_input=LineEdit.new()
var shift_started=false
var chat_id=-1
var chat_station=-1
var chat_topic=""

func _ready():
	if save_path=="user://pixel_parlour_v1.json":
		save_path="user://pixel_parlour_3d_v1.json"
	snack_help="Take orders when guests check in, or deliver to their stations. Each box contains four servings."
	super._ready()
	get_window().title="Pixel Parlour 3D   /   Gaming Café"
	add_child(world)
	world.configure(texture("lounge/views"))
	world.faces=texture("lounge/faces")
	add_child(cam)
	cam.near=.036
	cam.far=50.
	cam.current=true
	name_input.position=Vector2(397,491)
	name_input.size=Vector2(486,54)
	name_input.alignment=HORIZONTAL_ALIGNMENT_CENTER
	name_input.max_length=18
	name_input.add_theme_font_size_override("font_size",24)
	name_input.add_theme_font_override("font",bold)
	name_input.text_submitted.connect(func(_text): act("name_ok"))
	add_child(name_input)
	name_input.hide()
	get_viewport().msaa_3d=Viewport.MSAA_2X
	scene_ready=true
	setup()
	cursor()

func valid_save(data):
	if not data.has_all(["layout","style","view"]) or data.layout.size()<11 or data.view.size()!=4 or data.style.size()!=3:
		return false
	for i in data.layout.size():
		var item=data.layout[i]
		if i<10 and data.places[i].kind<0:
			if item: return false
			continue
		if item.size()!=4 or item[3]<0 or item[3]>=Models.NAMES.size():
			return false
		if i<10 and item[3]!=data.places[i].kind:
			return false
		if i<10 and data.places[i].left>0 and not data.places[i].has("visitor"):
			return false
	return true

func setup():
	if not s.has("layout"):
		s.layout=Layout.INITIAL.duplicate(true)
		s.style=[0,0,0]
		s.view=SPAWN.duplicate()
	eye=Vector2(s.view[0],s.view[1])
	yaw=s.view[2]
	pitch=s.view[3]
	if not s.has("brand"):
		s.brand="PIXEL  PARLOUR"
	if not s.has("quality"):
		s.quality=true
	for v in people.values():
		v.node.free()
	people.clear()
	from_plan=false
	cancel_placement()
	refinish()
	if not nav.walkable(eye):
		eye=Layout.DOOR
	camera_view()
	visitors(0.,true)

func refinish():
	for a in objects.values():
		a.free()
	objects.clear()
	world.architecture(s.style,s.brand)
	quality()
	refresh()

func quality():
	var high=s.quality
	world.environment.ssr_enabled=high
	world.environment.ssao_enabled=high
	get_viewport().msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale=1. if high else .77

func refresh():
	nav.bake(s.layout)
	for i in objects.keys():
		if i>=s.layout.size() or s.layout[i].is_empty():
			stop_demo(i)
			objects[i].free()
			objects.erase(i)
	for station in exhibits.keys():
		if not objects.has(station): stop_demo(station)
	for i in s.layout.size():
		var item=s.layout[i]
		if item.is_empty():
			continue
		var level=s.places[i].level if i<10 else 1
		var tag=Vector2i(item[3],level)
		if objects.has(i) and objects[i].get_meta("tag")!=tag:
			stop_demo(i)
			objects[i].free()
			objects.erase(i)
		if not objects.has(i):
			objects[i]=world.station(item[3],level)
			objects[i].set_meta("tag",tag)
		transform_item(objects[i],item)
	for person in people.values():
		if person.station<0 or not person.path.is_empty():
			person.target=""

func transform_item(a,item):
	a.position=Vector3(item[0],0.,item[1])
	a.rotation.y=item[2]*PI/2.

func save():
	if scene_ready and s.has("layout"):
		s.view=[eye.x,eye.y,yaw,pitch]
		super.save()

func walking():
	return page=="" and s.phase!="report"

func cursor():
	var mode=Input.MOUSE_MODE_CAPTURED if walking() else Input.MOUSE_MODE_VISIBLE
	if not testing and Input.mouse_mode!=mode:
		Input.mouse_mode=mode
		if mode==Input.MOUSE_MODE_VISIBLE:
			mouse=Vector2(-1,-1)
			Input.warp_mouse(get_viewport_rect().get_center())

func camera_view():
	var plan=page=="plan"
	world.roof.visible=not plan
	if arena:
		cam.projection=Camera3D.PROJECTION_PERSPECTIVE
		arena.camera(cam)
		return
	if plan:
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=720./SCALE
		cam.position=Vector3(0.,14.,0.)
		cam.rotation=Vector3(-PI/2,0,0)
	else:
		cam.projection=Camera3D.PROJECTION_PERSPECTIVE
		cam.fov=69
		cam.position=Vector3(eye.x,1.62+bob,eye.y)
		cam.rotation=Vector3(pitch,yaw,0)

func move_player(axis,dt,run):
	var step=axis.limit_length().rotated(-yaw)*dt*(4.9 if run else 2.9)
	var start=eye
	for offset in [Vector2(step.x,0),Vector2(0,step.y)]:
		if offset!=Vector2.ZERO and clear_path(eye+offset):
			eye+=offset
	stride+=eye.distance_to(start)*8.
	bob=lerpf(bob,.024*sin(stride) if eye!=start else 0.,minf(1.,dt*13.))

func clear_path(point):
	if not nav.walkable(point):
		return false
	for v in people.values():
		var p=v.node.position
		var pos=Vector2(p.x,p.z)
		# Allow stepping away when a customer walks into the player's path.
		if point.distance_to(pos)<minf(.42,eye.distance_to(pos)):
			return false
	return true

func _process(dt):
	var delta=minf(dt,.07)
	if walking() and (testing or get_window().has_focus()):
		var axis=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		move_player(axis,delta,Input.is_key_pressed(KEY_SHIFT))
	super._process(delta*.55 if walking() else dt)
	if arena and not held:
		arena.update()
	voice.update(delta,not muted and (walking() or page=="talk"),page=="talk")
	if page!="plan":
		visitors(delta if walking() else 0.,false,delta if page=="talk" else 0.)
	camera_view()
	if walking():
		aim()
	shift_started=shift_started or get_window().has_focus()
	if shift_started and not testing and not get_window().has_focus() and walking():
		act("pause")
	cursor()

func _input(e):
	if not scene_ready:
		return
	var key=e is InputEventKey and e.pressed and not e.echo
	var press=e is InputEventMouseButton and e.pressed
	if page=="name" and e is InputEventKey:
		if key and e.keycode==KEY_ESCAPE:
			act("plan")
		return
	if key and e.keycode in [KEY_F11,KEY_M]:
		super._input(e)
		return
	if key and page=="brief" and e.keycode==KEY_ENTER:
		act("start")
		return
	if walking():
		if e is InputEventMouseMotion and (testing or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED):
			yaw-=e.relative.x*.0025
			pitch=clampf(pitch-e.relative.y*.0025,-1.38,1.31)
			camera_view()
		if key:
			match e.keycode:
				KEY_ESCAPE: act("pause")
				KEY_TAB: act("desk")
				KEY_B: act("plan")
				KEY_H: act("guide")
				KEY_E: interact()
				KEY_P:
					aim()
					if speaking<0 and focus_id>=0 and focus_id<10:
						slot=focus_id
						if s.places[slot].left>0:
							message("This guest is playing. Try a free setup.")
						elif s.places[slot].status=="":
							act("demo"+str(s.places[slot].kind))
						else: message("Press E to service this station first")
					else: message("Aim at a gaming station to play")
				KEY_O,KEY_ENTER:
					if s.phase=="prep": act("open")
				KEY_F: act("speed")
				KEY_1,KEY_2,KEY_3,KEY_4:
					var idx=e.keycode-KEY_1
					if idx<s.queue.size(): talk(s.queue[idx])
		if press and e.button_index==MOUSE_BUTTON_LEFT:
			interact()
		return
	if page=="plan":
		if e is InputEventMouseMotion or press:
			mouse=get_global_transform().affine_inverse()*e.position
			move_preview()
		if (key and e.keycode in [KEY_ESCAPE,KEY_B]) or (press and e.button_index==MOUSE_BUTTON_RIGHT):
			act("cancel" if edit>=0 else "close")
			return
		if key and edit>=0 and e.keycode==KEY_R:
			act("rotate")
			return
		if key and edit>10 and e.keycode in [KEY_DELETE,KEY_BACKSPACE]:
			act("remove")
			return
		if press and e.button_index==MOUSE_BUTTON_LEFT:
			for id in areas:
				if areas[id].has_point(mouse):
					act(id)
					return
			plan_click()
			return
	if key and page=="talk" and e.keycode in [KEY_E,KEY_1,KEY_2]:
		if e.keycode==KEY_1:
			act("serve_order" if chat_station>=0 else "take_order")
		elif e.keycode==KEY_2:
			act("ask_game")
		else:
			act("close" if chat_station>=0 else "match")
		return
	if key and page=="desk" and e.keycode==KEY_TAB:
		act("close")
		return
	super._input(e)

func interact():
	aim()
	if speaking>=0:
		for g in s.queue:
			if g.id==speaking:
				talk(g)
				return
		var station=people[speaking].station
		if station>=0 and s.places[station].left>0:
			talk({"id":speaking,"who":s.places[station].guest},station)
	elif focus_id==10:
		act("desk")
	elif focus_id>=0 and focus_id<10:
		slot=focus_id
		if s.places[slot].status!="":
			act("seat"+str(slot))
		else:
			act("details")
	elif focus_id>10:
		var idx=focus_id
		act("plan")
		select_item(idx,s.layout[idx].duplicate())
	elif s.phase=="prep":
		message("Press O to open the doors, or B to design your café")
	elif not s.queue.is_empty():
		message("Face a guest near the entrance or press 1 to answer")
	else:
		message("Walk up to a machine and aim at it")

func talk(g,station=-1):
	if station<0:
		s.pick=g.id
	chat_id=g.id
	chat_station=station
	chat_topic=""
	page="talk"
	areas.clear()
	timeout=0.
	if people.has(chat_id):
		var visitor=people[chat_id]
		var rig=visitor.node.get_meta("rig")
		rig.react("greet")
		visitor.bubble_time=0.
		if not muted:
			var result={} if station<0 else s.places[station].get("result",{})
			var key="arrival" if station<0 else "playing"
			if not result.is_empty():
				key="win" if result.won else "loss"
			var food=requested_food()
			var waiting_for_food=not g.get("order_taken",false) if station<0 else s.places[station].food<0
			voice.speak(rig,key,"food"+str(food) if food>=0 and waiting_for_food else "")
	cursor()
	sound(520,.07)

func requested_food():
	if chat_station>=0:
		var session=s.places[chat_station]
		return session.get("food_request",session.food) if session.left>0 and session.visitor==chat_id else -1
	var g=model.guest()
	return g.food if g!=null and g.id==chat_id else -1

func respond_to_player(key):
	if people.has(chat_id):
		var rig=people[chat_id].node.get_meta("rig")
		rig.react("nod")
		if not muted:
			voice.speak(rig,key)

func best_seat(g):
	var found=-1
	for i in s.places.size():
		var p=s.places[i]
		if p.kind==g.kind and p.left<=0 and p.status=="":
			if found==-1 or s.places[found].level<p.level:
				found=i
	return found

func act(id):
	var previous=page
	var n=int(id.right(1)) if id.right(1).is_valid_int() else 0
	areas.clear()
	timeout=0.
	if id=="close" and previous=="build" and from_plan:
		id="plan"
	if previous=="name":
		name_input.hide()
		if id=="close":
			id="plan"
	if id=="quit_game":
		save()
		get_tree().quit()
		return
	if id=="name":
		page="name"
		name_input.text=s.brand
		name_input.show()
		name_input.grab_focus()
		name_input.select_all()
	elif id=="leave_game":
		page=""
	elif id=="name_ok":
		var value=name_input.text.strip_edges().to_upper()
		if value:
			s.brand=value
			world.set_sign(value)
		page="plan"
	elif id=="quality":
		s.quality=not s.quality
		quality()
	elif id=="desk" or id=="plan":
		page=id
		from_plan=id=="plan"
		ask=false
	elif id=="open":
		if s.phase=="prep":
			page=""
			super.act(id)
			visitors(0.)
	elif id=="match":
		var g=model.guest()
		if page!="talk" or chat_station>=0 or g==null or g.id!=chat_id:
			return
		var seat=best_seat(g)
		if seat>=0:
			act("assign"+str(seat))
			return
		message("No match free. Choose a substitute or let them wait.")
	elif id.begins_with("assign"):
		var g=model.guest()
		if page=="talk" and chat_station<0 and g!=null and g.id==chat_id and model.seat(n,true,g.get("order_taken",false)):
			var p=s.places[n]
			var order="   •   "+Shop.FOOD[p.food]+" served" if p.food>=0 else ""
			message(Shop.PERSON[g.who]+"  →  "+Shop.NAMES[p.kind]+"  %02d"%(n+1)+order)
			page=""
			sound(720)
	elif id in ["take_order","serve_order","stock_order","ask_game"] and page=="talk":
		var food=requested_food()
		if id=="ask_game":
			var g=model.guest() if chat_station<0 else s.places[chat_station]
			if g!=null and (g.id if chat_station<0 else g.visitor)==chat_id:
				chat_topic="game"
				respond_to_player("tip"+str(g.kind))
		elif food>=0 and id=="stock_order":
			if s.stock[food]==0 and model.restock(food):
				sound(608)
		elif food>=0 and s.stock[food]>0:
			if id=="take_order" and chat_station<0 and not model.guest().get("order_taken",false):
				model.guest().order_taken=true
				chat_topic="order"
				respond_to_player("order")
			elif id=="serve_order" and chat_station>=0 and model.serve_food(chat_station):
				var p=s.places[chat_station]
				if p.kind==p.get("requested_kind",-1):
					s.fans=mini(100,s.fans+1)
				chat_topic="served"
				respond_to_player("served")
				sound(720)
	elif id=="move":
		page="plan"
		select_item(slot,s.layout[slot].duplicate())
	elif id=="cancel":
		cancel_placement()
	elif id=="rotate":
		held_item[2]=(held_item[2]+1)%4
		move_preview()
	elif id=="remove":
		if edit>10 and edit<s.layout.size():
			var idx=edit
			cancel_placement()
			s.layout.remove_at(idx)
			refresh()
	elif id=="clear_decor":
		if ask:
			s.layout.resize(11)
			refresh()
			ask=false
			message("Décor cleared. Add new furnishings for free.")
		else:
			ask=true
			message("Remove all furnishings? Stations and the bar will stay.")
	elif id.begins_with("finish"):
		var limits=[Models.PAINT.size(),Models.FLOORS.size(),Models.TRIM.size()]
		s.style[n]=(s.style[n]+1)%limits[n]
		refinish()
	elif id.begins_with("decor"):
		if s.layout.size()>=64:
			message("Remove a furnishing first (54 maximum)")
		else:
			select_item(s.layout.size(),[0,0,0,10+n])
	elif id.begins_with("buy"):
		page="plan"
		select_item(slot,[0,0,0,n])
	elif id.begins_with("talk"):
		if n<s.queue.size():
			talk(s.queue[n])
	else:
		if id.begins_with("demo"):
			var free=-1
			for i in 10:
				var p=s.places[i]
				if p.kind==n and p.status=="" and p.left<=0:
					if free<0 or i==slot: free=i
			if free<0:
				message("No free setup for "+Shop.GAMES[n])
				return
			slot=free
		if id=="build":
			from_plan=previous=="plan"
		if id=="close" and previous=="plan":
			cancel_placement()
		super.act(id)
		if id=="reset" and not s.has("layout"):
			setup()
		if id=="sell" and s.places[slot].kind<0:
			s.layout[slot]=[]
			refresh()
		if id=="upgrade":
			refresh()
		if id=="next":
			visitors(0.)
	if arena and (page not in ["round","brief"] or id=="start"):
		arena.dispose()
		arena=null
		active=-1
	if not arena and page in ["round","brief"]:
		for i in 10:
			if s.places[i].kind==cabinet.k:
				if active==-1 or i==slot: active=i
		stop_demo(active)
		arena=Arena.new(world,objects[active],cabinet)
		camera_view()
		cabinet.pointer=game_pointer()
	if previous!=page:
		camera_view()
	cursor()
	save()
	queue_redraw()

func plan_click():
	if edit<0:
		if highlighted>=0:
			if highlighted<10 and s.places[highlighted].left>0:
				message("This guest is still playing")
				return
			select_item(highlighted,s.layout[highlighted].duplicate())
		return
	if blocked!="":
		sound(147)
		return
	if edit<10 and s.layout[edit].is_empty():
		if not model.buy(edit,held_item[3]):
			message("This station is out of budget")
			return
	if edit==s.layout.size():
		s.layout.append(held_item)
	else:
		s.layout[edit]=held_item
	var title=Models.NAMES[held_item[3]]
	cancel_placement()
	refresh()
	save()
	sound(608)
	message(title+" placed")

func select_item(idx,item):
	ask=false
	edit=idx
	held_item=item
	timeout=0.
	if objects.has(idx):
		objects[idx].hide()
	preview=world.station(item[3],s.places[idx].level if idx<10 else 1)
	move_preview()

func cancel_placement():
	if is_instance_valid(preview):
		preview.free()
	if objects.has(edit):
		objects[edit].show()
	edit=-1
	held_item=[]
	highlighted=-1

func move_preview():
	var point=(mouse-ORIGIN)/SCALE
	if edit<0:
		highlighted=-1
		for i in s.layout.size():
			if s.layout[i] and Layout.rect(s.layout[i]).grow(.04).has_point(point):
				highlighted=i
				break
		return
	var snapped=(point*4).round()*.25
	held_item[0]=snapped.x
	held_item[1]=snapped.y
	preview.visible=Layout.ROOM.has_point(point)
	transform_item(preview,held_item)
	blocked=tester.check(s.layout,edit,held_item,eye)

func game_pointer():
	return arena.pointer(cam,mouse) if arena else Vector2(440,190)

func inside_game():
	return cabinet.k==5 or Rect2(-1,-1,882,382).has_point(cabinet.pointer)

func stop_demo(i):
	if exhibits.has(i):
		exhibits[i].dispose()
		exhibits.erase(i)

# Approach a seat beside its backrest, then turn to face the screen.
func aisle(item):
	var k=item[3]
	var dir=Layout.direction(item)
	var side=Vector2(dir.y,-dir.x)
	var c=Layout.center(item)
	var path=PackedVector2Array()
	if k in [0,1,3]:
		var offset=[.527,.973,0.,.586][k]
		path.append(Layout.approach(item)+side*offset)
		path.append(c+dir*[.275,.612,0.,.379][k]+side*offset)
	return path

# Remove intermediate grid points only when the shortcut still clears the
# room's inflated furniture footprints. Chair access uses its own waypoints.
func patron_route(start,target):
	var grid_path=nav.route(start,target)
	if grid_path.is_empty():
		return nav.route(Layout.DOOR,target)
	var path=PackedVector2Array([grid_path[0]])
	var anchor=0
	for i in range(2,grid_path.size()):
		var from=grid_path[anchor]
		var to=grid_path[i]
		var slices=ceili(from.distance_to(to)*10.)
		for j in range(1,slices):
			if not nav.walkable(from.lerp(to,float(j)/slices)):
				anchor=i-1
				path.append(grid_path[anchor])
				break
	if path[-1]!=grid_path[-1]:
		path.append(grid_path[-1])
	var rounded=PackedVector2Array([path[0]])
	for i in range(1,path.size()-1):
		var corner=path[i]
		var radius=minf(.29,minf(corner.distance_to(path[i-1]),corner.distance_to(path[i+1]))*.36)
		var entry=corner.move_toward(path[i-1],radius)
		var exit=corner.move_toward(path[i+1],radius)
		var arc=PackedVector2Array()
		for j in 5:
			var amount=j*.25
			var point=entry.lerp(corner,amount).lerp(corner.lerp(exit,amount),amount)
			if not nav.walkable(point):
				arc.clear()
				break
			arc.append(point)
		if arc.is_empty(): rounded.append(corner)
		else: rounded.append_array(arc)
	if path.size()>1: rounded.append(path[-1])
	return rounded

func station_pose(item):
	var k=item[3]
	var dir=Layout.direction(item)
	var center=Layout.center(item)+dir*[.316,.65,.442,.389,.144,1.12,.92,.382,1.025][k]
	var side=Vector2(-dir.y,dir.x)
	if k==0: center+=side*.117
	if k==6: center+=side*.5
	return center

func advance_patron(v,pos,dt):
	var waypoint=v.path[0]
	var distance=pos.distance_to(waypoint)
	var heading=pos.direction_to(waypoint)
	var limit=v.cruise
	if v.path.size()==1:
		limit=minf(limit,sqrt(2.*5.6*distance))
	else:
		var after=waypoint.direction_to(v.path[1])
		var corner_speed=v.cruise*lerpf(.18,1.,smoothstep(-.2,1.,heading.dot(after)))
		limit=minf(limit,sqrt(corner_speed*corner_speed+2.*5.6*distance))
	v.pace=move_toward(v.pace,limit,dt*(4.7 if limit>v.pace else 5.6))
	var budget=v.pace*dt
	var next=pos
	while not v.path.is_empty():
		var hop=next.distance_to(v.path[0])
		if hop>budget:
			return next.move_toward(v.path[0],budget)
		next=v.path[0]
		budget-=hop
		v.path.remove_at(0)
	return next

func visitors(dt,restoring=false,chat_dt=0.):
	var occupied={}
	var goals={}
	var nearby=false
	for i in s.queue.size():
		var g=s.queue[i]
		goals[g.id]=[g.who,Layout.LINEUP[i],-1,g]
	for i in 10:
		var p=s.places[i]
		if p.kind==4 and i!=active:
			objects[i].get_node("Visor").visible=true
		if p.left>0:
			goals[p.visitor]=[p.guest,Layout.approach(s.layout[i]),i,p]
	for id in goals:
		if not people.has(id):
			var who=goals[id][0]
			var a=world.visitor(who)
			a.position=Vector3(0,0,6.98)
			a.rotation.y=PI
			people[id]={"node":a,"target":"","path":PackedVector2Array(),"phase":0.,"station":-1,
				"pace":0.,"cruise":[1.71,1.76,1.65,1.72,1.69][who],"docked":false,"seat_item":[],
				"bubble":"","bubble_time":0.,"bubble_order":false,"called_stage":-2,"order_wait":0.}
	var step_time=dt*speed
	for id in people.keys():
		var v=people[id]
		var a=v.node
		var rig=a.get_meta("rig")
		var chatting=page=="talk" and id==chat_id
		v.bubble_time=maxf(0.,v.bubble_time-dt)
		var info=goals.get(id,[-1,Layout.DOOR,-2,{}])
		var target=info[1]
		var station=info[2]
		var item=s.layout[station] if station>=0 else []
		var pos=Vector2(a.position.x,a.position.z)
		var tag=str(target)+"/"+str(station)+"/"+str(item)
		if restoring:
			v.target=tag
			v.station=station
			v.path.clear()
			v.pace=0.
			v.docked=station>=0
			v.seat_item=item.duplicate()
			pos=station_pose(item) if station>=0 else target
		elif v.target!=tag:
			if v.station!=station:
				v.order_wait=0.
			var start=Layout.DOOR if pos.y>5.5 else pos
			var path=PackedVector2Array()
			if v.docked and not v.seat_item.is_empty():
				start=Layout.approach(v.seat_item)
				path=aisle(v.seat_item)
				path.reverse()
				path.append(start)
			var route=patron_route(start,target)
			if not route.is_empty() and route[0].distance_to(start)<.03:
				if not path.is_empty() or pos.distance_to(start)<.03: route.remove_at(0)
			path.append_array(route)
			if station>=0:
				path.append_array(aisle(item))
				path.append(station_pose(item))
			if station==-2:
				path.append(Vector2(0.,7.2))
			v.path=path
			v.target=tag
			v.station=station
			v.docked=false
			v.seat_item=item.duplicate()
		var game=-1
		var before=pos
		var direction=Vector2.ZERO
		if not v.path.is_empty() and rig.blend>.035:
			# Finish getting out of the chair before taking the first step.
			v.pace=0.
		elif not v.path.is_empty():
			pos=advance_patron(v,pos,step_time)
			direction=pos-before
			if not v.path.is_empty() and direction.length_squared()<.000001:
				direction=v.path[0]-pos
		elif station>=0:
			v.pace=0.
			direction=-Layout.direction(item)
			var facing=atan2(direction.x,direction.y)
			if restoring or absf(angle_difference(a.rotation.y,facing))<.105:
				v.docked=true
				game=item[3]
		elif station==-2:
			a.queue_free()
			people.erase(id)
			continue
		else:
			v.pace=0.
			direction=eye-pos
		var turn=0.
		if direction.length_squared()>.000001:
			var angle=atan2(direction.x,direction.y)
			turn=angle_difference(a.rotation.y,angle)
			var turn_delta=maxf(step_time,chat_dt) if chatting and station<0 and v.path.is_empty() else step_time
			var limit=turn_delta*(6.7 if not v.path.is_empty() else 4.7)
			a.rotation.y=angle if restoring else a.rotation.y+clampf(turn,-limit,limit)
		if game>=0 and station!=active:
			occupied[station]=true
			var p=s.places[station]
			if not exhibits.has(station):
				var round_state=Arcade.new(game)
				var previous_result=p.get("result",{})
				if not previous_result.is_empty():
					round_state.score=previous_result.score
					round_state.done=true
				exhibits[station]=Arena.new(world,objects[station],round_state,true)
			var live=restoring or rig.blend>.76
			var exhibit=exhibits[station]
			if live and not exhibit.game.done:
				if exhibit.guest_goal==0 and p.left>3.:
					exhibit.start_guest_round(p.left-2.1,p.guest,p.level,id)
				var result=exhibit.demo(step_time*.55)
				if not result.is_empty():
					p.result=result
					var outcome="win" if result.won else "loss"
					rig.react(outcome)
					v.bubble=(WINS if result.won else LOSSES)[p.guest]
					v.bubble_time=2.7 if result.won else 3.6
					v.bubble_order=false
					if not muted and a.position.distance_to(cam.position)<8.:
						voice.react(rig,outcome)
			if game==4 and (restoring or rig.visor.visible): objects[station].get_node("Visor").hide()
		a.position=Vector3(pos.x,0.,pos.y)
		if dt>0. and not restoring and station>=-1 and v.path.is_empty() and (station==-1 or (v.docked and rig.blend>.76)):
			maybe_call_order(v,rig,info[3],station,dt)
		a.visible=active<0 or (station!=active and a.position.distance_to(cam.position)>.91)
		nearby=nearby or (pos.y>4.38 and absf(pos.x)<1.5)
		var pivot=0. if game>=0 or rig.blend>.035 else smoothstep(.09,.77,absf(turn))
		var travel=pos.distance_to(before)
		var pace=maxf(v.pace/v.cruise,pivot*.33)
		v.phase=fposmod(v.phase+travel*TAU/rig.STRIDE_LENGTH+pivot*step_time*4.,TAU)
		var partner=Vector2.ZERO
		if chatting:
			var local=a.to_local(cam.position)-Vector3.UP*(rig.body.position.y+.635)
			partner=Vector2(clampf(atan2(local.x,local.z),-.92,.92),-clampf(atan2(local.y,Vector2(local.x,local.z).length()),-.36,.36))
		rig.animate(v.phase,pace>.01,game,station==-1,step_time+chat_dt if chatting else step_time,
			restoring,exhibits.get(station),pace,chatting,partner,voice.articulation(rig))
	for i in exhibits.keys():
		if not occupied.has(i): stop_demo(i)
	world.automatic_door(nearby,dt)

func maybe_call_order(visitor,rig,guest,station,dt):
	if visitor.called_stage==station or visitor.node.position.distance_to(cam.position)>7.5:
		return
	var food=guest.food if station<0 else guest.get("food_request",-1)
	var handled=guest.get("order_taken",false) if station<0 else guest.food>=0
	if food<0 or handled:
		return
	visitor.order_wait+=dt
	if visitor.order_wait<(1.15 if station<0 else 2.8) or visitor.bubble_time>0. or voice.background_busy():
		return
	visitor.called_stage=station
	visitor.bubble=FOOD_REQUESTS[food]
	visitor.bubble_time=4.05 if food==2 else 3.2
	visitor.bubble_order=true
	rig.react("call")
	if not muted:
		voice.play(rig,"food"+str(food),false)

func aim():
	var forward=-cam.global_basis.z
	var nearest=3.05
	speaking=-1
	focus_id=-1
	for i in objects:
		var item=s.layout[i]
		var rect=Layout.rect(item)
		var max_h=[1.6,1.69,2.1,1.75,2.28,1.29,1.25,2.1,2.1,1.92,1.22,1.95,2.5,2.04,1.06,2.,.84,1.53,2.5][item[3]]
		var bounds=AABB(Vector3(rect.position.x,0,rect.position.y),Vector3(rect.size.x,max_h,rect.size.y))
		var hit=bounds.intersects_ray(cam.position,forward)
		if hit!=null:
			var d=cam.position.distance_to(hit)
			if d<nearest:
				nearest=d
				focus_id=i
	var score=0.
	for id in people:
		var v=people[id]
		if v.station==-2 or (v.station>=0 and not v.docked):
			continue
		var a=v.node
		if a.position.z>5.95:
			continue
		var head_height=a.get_meta("rig").body.position.y+.55
		var diff=a.position+Vector3.UP*head_height-cam.position
		var dot=forward.dot(diff.normalized())
		var rank=dot-diff.length()*.042
		var on_guest=dot>.95 if v.station>=0 else (dot>.8 or diff.length()<.7)
		# The station bounds also enclose the seat. Let a direct aim at its
		# occupant take priority over the station's larger interaction area.
		var reach=2.25 if v.station>=0 and v.station==focus_id else minf(3.3,nearest+.37)
		if on_guest and rank>score and diff.length()<reach:
			speaking=id
			score=rank

func glass(x,y,w,h,c=GLASS,r=10):
	var surface=StyleBoxFlat.new()
	surface.bg_color=c
	surface.set_corner_radius_all(r)
	draw_style_box(surface,Rect2(x,y,w,h))

func pane(x,y,w,h,fill=INK,edge=LINE):
	var radius=mini(15,int(h*.24))
	glass(x,y,w,h,edge,radius)
	glass(x+1,y+1,w-2,h-2,fill,maxi(0,radius-1))

func button(id,x,y,w,h,st,c=AQUA,enabled=true,solid=true):
	var over=enabled and hit(id,x,y,w,h)
	var color=c.lightened(.22) if over else c
	var fill=Color("191d2e")
	var ink=DIM
	if enabled:
		fill=color if solid else fill.lerp(c,.21 if over else .045)
		ink=INK if solid else color
	pane(x,y,w,h,fill,color if over or (solid and enabled) else LINE)
	center(x+7,y+h*.5+6,w-14,st,18 if h>40 else 16,ink)

func hint(x,y,key,st,w):
	glass(x,y,w,37)
	glass(x+6,y+6,44,25,Color(.98,.97,.94,.92),5)
	center(x+6,y+24,44,key,14,INK,mono)
	txt(x+59,y+24,st,15,WHITE,bold,w-68)

func marker(pos,st,c):
	if cam.is_position_behind(pos):
		return
	var pix=cam.unproject_position(pos)
	if pix.x<72 or pix.x>1208 or pix.y<104 or pix.y>576:
		return
	var w=bold.get_string_size(st,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+26
	glass(pix.x-w/2,pix.y-29,w,29)
	center(pix.x-w/2,pix.y-9,w,st,15,c)
	draw_colored_polygon([pix+Vector2(-5,4),pix+Vector2(5,4),pix+Vector2(0,10)],c)

func hud():
	var prep=s.phase=="prep"
	var mins=720+mini(int(s.time/Shop.HOURS*600),600)
	var clock="%02d:%02d"%[mins/60,mins%60]
	glass(23,22,268,72)
	box(38,38,4,40,AQUA)
	txt(55,51,"DAY %02d"%s.day,19,WHITE)
	txt(148,51,"BEFORE OPEN" if prep else clock+"    "+str(speed)+"×",16,AQUA,mono)
	txt(55,77,Shop.EVENTS[model.event()]+"    /    "+model.league().name,15,DIM,font,221)
	glass(956,22,301,72)
	txt(975,52,money(s.cash),23,AQUA)
	txt(1112,52,str(s.fans)+" fans",18,WHITE)
	txt(975,77,"Serve %d / %d"%( [s.served,model.target() if prep else s.target]),15,WHITE,font)
	txt(1112,77,"Bills  "+money(model.fees()),15,GOLD,font)
	for i in 10:
		var p=s.places[i]
		if p.kind<0:
			continue
		var pos=objects[i].position+Vector3.UP*(2.08 if p.kind in [2,7,8] else 1.68)
		if p.status!="":
			marker(pos,p.status+" • %02d"%(i+1),PINK)
		elif p.left>0:
			var result=p.get("result",{})
			if not result.is_empty():
				marker(pos,Shop.PERSON[p.guest]+"  /  "+("Won" if result.won else "Missed target")+" · %d pts"%result.score,AQUA if result.won else PINK)
			else:
				marker(pos,Shop.PERSON[p.guest]+"  /  %ds"%ceili(p.left),AQUA)
	for v in people.values():
		if v.bubble_time>0. and v.node.position.distance_to(cam.position)<7.5:
			var elevation=1.24 if v.bubble_order and v.station==-1 else .94
			marker(v.node.position+Vector3.UP*(v.node.get_meta("rig").body.position.y+elevation),v.bubble,GOLD if v.bubble_order else WHITE)
	for f in floaters:
		if objects.has(f.id):
			marker(objects[f.id].position+Vector3.UP*(2.4-.31*f.life),f.label,GOLD)
	for i in s.queue.size():
		var g=s.queue[i]
		marker(people[g.id].node.position+Vector3.UP*1.96,Shop.PERSON[g.who]+" • "+Shop.NAMES[g.kind],GOLD if g.vip else WHITE)
		var y=108+i*56
		glass(1009,y,248,50)
		txt(1022,y+22,"[%d]  "%(i+1)+Shop.PERSON[g.who]+("   VIP" if g.vip else ""),16,GOLD if g.vip else AQUA)
		txt(1143,y+22,Shop.NAMES[g.kind],15,WHITE,bold,103)
		bar(1023,y+33,220,g.left/g.limit,AQUA if g.left/g.limit>.3 else PINK)
	var context=""
	if speaking!=-1:
		context="Talk to "+Shop.PERSON[people[speaking].node.get_meta("rig").who]
	elif focus_id==10:
		context="Manage café"
	elif focus_id>=0:
		context="Move  "+Models.NAMES[s.layout[focus_id][3]]
		if focus_id<10:
			var p=s.places[focus_id]
			context=(p.status+"  " if p.status else "")+Shop.NAMES[p.kind]+"  •  %02d"%(focus_id+1)
	draw_circle(ORIGIN,4,Color(0,0,0,.48),true,-1,true)
	draw_circle(ORIGIN,2.3,AQUA if context else WHITE,true,-1,true)
	if context:
		hint(515,405,"E",context,250)
		if speaking<0 and focus_id>=0 and focus_id<10 and not s.places[focus_id].status and s.places[focus_id].left<=0:
			hint(515,447,"P","Play "+Shop.GAMES[s.places[focus_id].kind],250)
	var action=""
	if prep:
		action="Press  O  to open   •   Serve %d guests today for a $60 bonus"%model.target()
		if model.event()==6 and model.qualified(): action="Press  O  to start the "+model.league().name+"   •   Serve "+str(model.target())+" guests"
	elif s.queue.size():
		action="Walk up to a guest and press E   •   Press 1–4 to answer from anywhere"
	elif s.time>=Shop.HOURS:
		action="Closing time   •   Waiting for the last sessions to finish"
	elif s.serial==1:
		action="Your guest pays after playing   •   Get ready for the next arrival"
	if action:
		glass(340,591,600,45)
		center(350,620,580,action,17,AQUA)
	hint(24,658,"WASD","Walk",118)
	hint(151,658,"Shift","Run",107)
	hint(267,658,"E","Interact",136)
	hint(820,658,"B","Design",132)
	hint(961,658,"Tab","Manager",147)
	hint(1117,658,"H","Help",140)

func _draw():
	if not scene_ready:
		return
	areas.clear()
	match page:
		"name":
			glass(337,399,606,261)
			center(355,463,570,"Name your café",26)
			button("name_ok",397,571,236,53,"Apply sign",AQUA)
			button("close",648,571,235,53,"Cancel",DIM,true,false)
		"plan": plan_view()
		"talk": dialogue()
		"desk": manager()
		"guide": guide()
		"build","play": catalog()
		"brief","round": game_view()
		"offer","machine":
			machine_page()
			if page=="machine":
				button("move",221,499,356,44,"Move in designer",BLUE,s.places[slot].left<=0,false)
		"food","staff": vendors()
		"manage": management()
		"cup": cup_page()
		"booking": bookings()
		"pause":
			pause_page()
			button("guide",584,547,229,51,"How to play",AQUA,true,false)
			button("quality",826,547,235,51,"Graphics   /   "+("High" if s.quality else "Fast"),BLUE,true,false)
			button("quit_game",584,608,477,45,"Save & quit",WHITE,true,false)
		_:
			if s.phase=="report": report()
			else: hud()
	if timeout>0:
		glass(374,31,532,46)
		center(385,61,510,toast,18,GOLD)

func game_view():
	var k=cabinet.k
	var ready_to_play=page=="brief"
	var tint=COLORS[k]
	glass(20,16,300,57)
	box(33,29,4,31,tint)
	txt(51,52,Shop.GAMES[k],23,WHITE)
	txt(245,51,"#%02d"%(active+1),18,tint,mono)
	glass(426,16,428,57)
	center(426,52,249,"SCORE   %02d / %02d"%[cabinet.score,Arcade.GOAL[k]],20,AQUA,mono)
	center(677,52,165,"%02ds"%ceili(cabinet.remaining),24,PINK if cabinet.remaining<6 else GOLD,mono)
	if ready_to_play:
		button("leave_game",1078,18,182,50,"Back to café",WHITE,true,false)
	elif not held and not cabinet.done:
		hint(1128,24,"Esc","Pause",131)
	var help=Arcade.HELP[k]
	if k==6 and not cabinet.served: help="Move your mouse onto the left half of the table to serve."
	glass(80,644,1120,56)
	center(90,679,1100,help,18,WHITE)
	if ready_to_play:
		glass(365,554,550,78)
		center(371,586,221,"Reach %d for $40"%Arcade.GOAL[k] if not s.promo else "Day bonus earned",18,GOLD)
		center(371,613,221,"Personal best   %d"%s.best[k],16,WHITE)
		button("start",601,566,301,54,"Enter   /   Start game",tint)
	elif held or cabinet.done:
		pane(320,249,640,222,INK,tint)
		var win=cabinet.score>=Arcade.GOAL[k]
		center(330,310,620,"Paused" if held else ("Target reached!" if win else "Round over"),32,tint)
		var result="+$40 and 4 new fans!" if cabinet.bonus else "Personal best   "+str(s.best[k])
		center(330,356,620,"The café clock is paused too." if held else result,20)
		button("leave_game",390,389,238,54,"Back to café",WHITE,true,false)
		button("hold" if held else "start",652,389,238,54,"Resume" if held else "Play again",tint)

func plan_view():
	glass(14,15,212,690,GLASS,15)
	glass(1054,15,212,690,GLASS,15)
	txt(30,56,"Floor designer",22)
	txt(30,86,money(s.cash)+" available",16,AQUA)
	txt(30,127,"INSTALL",15,DIM,mono)
	button("build",29,143,182,47,"+ Game setup",AQUA,edit<0)
	txt(30,229,"FINISHES   /   FREE",15,DIM,mono)
	for i in 3:
		var y=246+57*i
		button("finish"+str(i),29,y,181,46,["Walls","Floor","Lighting"][i],WHITE,edit<0,false)
		var tint=[Models.PAINT,Models.FLOORS,Models.TRIM][i][s.style[i]]
		glass(44,y+12,22,22,Color(tint),6)
	button("name",29,417,181,46,"Café name",AQUA,edit<0,false)
	var help=["","Click an object to move","R    Rotate 90°","Click to place","Right click to cancel","Del   Remove décor"]
	for j in help.size():
		txt(30,484+21*j,help[j],16,WHITE,font)
	button("close",29,642,182,46,"Walk inside",AQUA)
	txt(1071,56,"Furnishings",22)
	txt(1071,86,"Included in your lease",15,DIM,font)
	for j in 9:
		button("decor"+str(j),1070,109+j*51,180,42,Models.NAMES[10+j],WHITE,edit<0,false)
	if edit>=0:
		button("rotate",1070,580,180,47,"Rotate  /  R",BLUE)
		button("remove" if edit>10 and edit<s.layout.size() else "cancel",1070,642,180,46,"Remove" if edit>10 and edit<s.layout.size() else "Cancel",PINK,true,false)
	else:
		txt(1070,607,"Keep the striped",16,GOLD,font)
		txt(1070,629,"entrance clear.",16,GOLD,font)
		button("clear_decor",1070,642,180,46,"Confirm clear" if ask else "Clear décor",PINK,s.layout.size()>11,false)
	var entry=Rect2(ORIGIN+Layout.FOYER.position*SCALE,Layout.FOYER.size*SCALE)
	draw_rect(entry,Color(1.,.68,.27,.135))
	draw_rect(entry,GOLD,false,1.)
	for i in 11:
		line(entry.position.x+3,entry.position.y+12+i*16,entry.end.x-3,entry.position.y+2+i*16,Color(1.,.78,.36,.46),2)
	for i in s.layout.size():
		if s.layout[i].is_empty() or i==edit:
			continue
		var item=s.layout[i]
		var b=Layout.rect(item)
		var r=Rect2(ORIGIN+b.position*SCALE,b.size*SCALE)
		if i==highlighted:
			draw_rect(r,AQUA,false,2)
		if i<=10:
			var mid=r.get_center()
			glass(mid.x-19,mid.y-12,38,24)
			center(mid.x-18,mid.y+5,36,"%02d"%(i+1) if i<10 else "Bar",14,AQUA)
			draw_circle(ORIGIN+SCALE*Layout.approach(item),3.5,AQUA)
	var tip="Time paused   •   Pick a setup or furnishing, then click the floor to place it."
	var color=WHITE
	if edit>=0:
		var b=Layout.rect(held_item)
		var r=Rect2(ORIGIN+b.position*SCALE,b.size*SCALE)
		color=AQUA if blocked=="" else PINK
		if preview.visible:
			draw_rect(r,Color(color,.22))
			draw_rect(r,color,false,3)
			var direction=Layout.direction(held_item)
			var point=ORIGIN+Layout.approach(held_item)*SCALE
			var perp=Vector2(direction.y,-direction.x)
			draw_colored_polygon([point+direction*6.,point-direction*6.+perp*7.,point-direction*6.-perp*7.],color)
		tip=Models.NAMES[held_item[3]]+"    /    "+("Click to place" if blocked=="" else blocked)
	elif highlighted>=0:
		tip=Models.NAMES[s.layout[highlighted][3]]+"    /    Click to move"
	var player=ORIGIN+eye*SCALE
	draw_circle(player,10,INK)
	draw_circle(player,7,WHITE)
	var arrow=Vector2.UP.rotated(-yaw)
	draw_line(player,player+arrow*18,WHITE,3.)
	glass(252,665,776,42)
	center(262,692,756,tip,17,color)
	if timeout<=0:
		center(240,44,800,"16 m  ×  12 m      /      Dots mark the aisle each station needs",16,DIM)

func manager():
	overlay("Café manager   /   "+money(s.cash),"Day "+str(s.day)+"     •     "+Shop.EVENTS[model.event()]+"     •     Serve "+str(model.target())+" guests and cover "+money(model.fees())+" in bills.")
	var ids=["plan","build","manage","staff","food","booking","cup","play","guide"]
	var names=["Design room","Install setup","Prices & upgrades","Hire staff","Stock snacks","Book a party","Tournament","Play games","How to play"]
	for i in 9:
		button(ids[i],158+(i%3)*327,180+int(i/3)*77,311,60,names[i],COLORS[i],true,i==0)
	txt(160,442,"Customer queue",22)
	if s.queue.is_empty():
		txt(160,490,"Open for business when you’re ready." if s.phase=="prep" else "Nobody is waiting.",19,DIM,font)
	for i in s.queue.size():
		var g=s.queue[i]
		button("talk"+str(i),157+243*i,463,231,52,Shop.PERSON[g.who]+"  /  "+Shop.NAMES[g.kind],GOLD if g.vip else AQUA,true,false)
	button("open" if s.phase=="prep" else "speed",158,558,474,65,"Open for business" if s.phase=="prep" else "Change speed    /    "+str(speed)+"×",AQUA)
	button("pause",647,558,474,65,"Pause & settings",LILAC,true,false)

func dialogue():
	var checking_in=chat_station<0
	var g=model.guest() if checking_in else null
	var session={} if checking_in else s.places[chat_station]
	if (checking_in and (g==null or g.id!=chat_id)) or (not checking_in and (session.left<=0 or session.visitor!=chat_id)):
		glass(350,476,580,133,GLASS,19)
		center(362,518,556,"The guest has moved on.",22)
		button("close",486,538,307,53,"Back to the floor")
		return
	var two_rows=checking_in and s.places.slice(5).any(func(p):return p.kind>=0)
	var top=(350 if two_rows else 398) if checking_in else 405
	glass(92,top,1096,697-top,GLASS,19)
	var who=g.who if checking_in else session.guest
	var k=g.kind if checking_in else session.kind
	var tint=GOLD if checking_in and g.vip else AQUA
	var portrait_size=88 if checking_in else 120
	var text_x=229 if checking_in else 262
	draw_texture_rect_region(world.faces,Rect2(118,top+19,portrait_size,portrait_size),Rect2(who%3*512,floori(who/3.)*512,512,512))
	var context=Shop.NAMES[k]+" request" if checking_in else "Station %02d  /  "%(chat_station+1)+Shop.GAMES[k]
	if checking_in and g.vip: context="VIP  /  "+context
	txt(text_x,top+(38 if checking_in else 52),Shop.PERSON[who]+"     ·     "+context,24,tint)
	var result=session.get("result",{})
	var line=PLAYING_LINES[who]
	if checking_in:
		line=ARRIVAL_LINES[who]
	elif not result.is_empty():
		line=(WINS if result.won else LOSSES)[who]
	if chat_topic=="game": line=GAME_TIPS[k]
	if chat_topic=="order": line=ORDER_LINES[who]
	if chat_topic=="served": line=SERVED_LINES[who]
	txt(text_x,top+(70 if checking_in else 90),"“"+line+"”",22,WHITE,font,890)
	var food=requested_food()
	var ordered=checking_in and g.get("order_taken",false)
	var served=not checking_in and session.food>=0
	if food>=0:
		var price=money(model.snack_price(food))
		var food_line="“"+FOOD_REQUESTS[food]+"”   "+price+" · "+str(s.stock[food])+" in stock"
		if ordered: food_line=Shop.FOOD[food]+" ordered. Serve when seated."
		if served: food_line=Shop.FOOD[food]+" delivered · "+price+" added to the bill"
		txt(text_x,top+(96 if checking_in else 125),food_line,17,DIM,font,886)
	if not checking_in:
		if not result.is_empty():
			var outcome="Target met" if result.won else "Target missed"
			txt(127,top+167,"%s   ·   %d pts   /   Target %d"%[outcome,result.score,result.goal],17,AQUA if result.won else GOLD)
		elif exhibits.has(chat_station) and exhibits[chat_station].guest_goal>0:
			var exhibit=exhibits[chat_station]
			txt(127,top+167,"Round in progress   ·   %d / %d points"%[exhibit.game.score,exhibit.guest_goal],17,DIM)
	var action_y=top+(117 if checking_in else 190)
	if food>=0 and not ordered and not served:
		if s.stock[food]>0:
			button("take_order" if checking_in else "serve_order",127,action_y,349,51,("1  /  Take order · " if checking_in else "1  /  Deliver ")+Shop.FOOD[food],GOLD)
		else:
			button("stock_order",127,action_y,349,51,"Restock "+Shop.FOOD[food]+" ×4  /  "+money(Shop.WHOLE[food]),GOLD,s.cash>=Shop.WHOLE[food])
	button("ask_game",493,action_y,278,51,"2  /  Ask about the game",AQUA,true,false)
	if not checking_in:
		button("close",788,action_y,358,51,"E  /  Back to the floor",LILAC,true,false)
		return
	txt(129,top+193,"Choose a station",20)
	txt(369,top+193,"VIP guests only accept their requested game." if g.vip else "Other games earn half the lower fare and break your streak.",16,DIM,font)
	for i in 10:
		var p=s.places[i]
		if p.kind<0: continue
		var match_kind=p.kind==g.kind
		var available=p.left<=0 and p.status=="" and (match_kind or not g.vip)
		var price=model.fee(p)*(2 if g.vip else 1) if match_kind else int(mini(Shop.FARE[g.kind],model.fee(p))*.5)
		var info=("Playing" if p.left>0 else p.status) if p.left>0 or p.status else (money(price) if available else "VIP")
		var x=127+(i%5)*207
		var y=top+207+int(i/5)*48
		button("assign"+str(i),x,y,192,42,"%02d  "%(i+1)+Shop.NAMES[p.kind]+"  "+info,tint if match_kind else WHITE,available,match_kind)
	var exact=best_seat(g)
	button("match",128,654,499,36,"E    /    Seat at "+Shop.NAMES[g.kind] if exact>=0 else "No matching station ready",tint,exact>=0)
	button("close",646,654,245,36,"Ask to wait",LILAC,true,false)

func guide():
	overlay("From first guest to Grand Finals","Run a profitable game parlour and win all three cups. A new tournament opens every seventh day.")
	var tips=[
		["01     Walk the floor","WASD to walk, mouse to look, Shift to run. Aim at a station. P plays, E inspects or upgrades."],
		["02     Design your café","B opens the designer. Choose a setup, point at the floor, rotate with R and click to install."],
		["03     Talk to guests","Press E to talk. Press 1 to take an order, 2 to ask about the game, and E to seat a waiting guest."],
		["04     Earn your rent","Tickets and snacks pay out when sessions end. Aim at a dirty or broken station and press E."],
		["05     Grow the business","Tab opens your office. Hire staff, set fares and book parties. Visit Tournament for cup goals."],
		["06     Play on your terms","F changes speed, M toggles sound, F11 switches fullscreen. Esc pauses. Progress saves locally."]]
	for i in tips.size():
		var y=198+i*79
		txt(157,y,tips[i][0],20,AQUA)
		txt(157,y+29,tips[i][1],18,WHITE,font,955)
