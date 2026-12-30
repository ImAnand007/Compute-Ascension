extends RefCounted

# A board lives on the chosen piece of furniture. Electronic machines have
# a second camera inside the monitor. The other four play directly in the room.
const Arcade=preload("res://parlour/arcade.gd")
const BLUE="35e5ff"
const PINK="ff386b"
const GOLD="ffbc3e"
const INK="151833"
const WHITE="fff4e5"
const COLORS=[BLUE,PINK,GOLD,"94fc67","ab78ff","ff8140"]
const GUEST_POINTS_PER_SECOND=[2.05,.54,.52,.87,.27,.21,.16,1.19,1.17]
var w
var machine
var game
var k
var stage
var display
var original
var viewport
var lens
var pieces
var surface
var size2
var units
var mobiles=[]
var bullets=[]
var details=[]
var hero
var action
var auto=false
var delay=0.
var wheel
var last_time=0.
var rng=RandomNumberGenerator.new()
var guest_goal=0
var guest_skill=0.
var guest_beat=0.
var remembered_tiles={}

func _init(models,station,round_state,customer=false):
	w=models
	machine=station
	game=round_state
	k=game.k
	auto=customer
	rng.seed=943+k
	if k in [0,1,2,3,7]:
		monitor()
	else:
		board()
	update()

func dispose():
	if is_instance_valid(machine) and machine.has_meta("playing"): machine.remove_meta("playing")
	if is_instance_valid(display): display.material_override=original
	if is_instance_valid(wheel): wheel.rotation.z=0
	if is_instance_valid(pieces): pieces.show()
	if is_instance_valid(viewport): viewport.free()
	elif is_instance_valid(stage): stage.free()

func camera(cam):
	var base=surface.global_transform
	var distance=0.
	var angle=0.
	var fov=51.
	if viewport:
		distance=maxf(size2.y/.75,size2.x/1.55)*.5/tan(deg_to_rad(fov*.5))
	elif k==4:
		distance=1.27
		fov=55.
	elif k==8:
		angle=-1.06
		distance=1.55
		fov=60.
	else:
		angle=-1.125
		distance=2.36 if k==5 else 2.12
		fov=45.
	cam.fov=fov
	var facing=base.basis*Basis(Vector3.RIGHT,angle)
	cam.global_transform=Transform3D(facing,base.origin+facing.z*distance)

func pointer(cam,pixel):
	# Project through the café camera first. A physical board can face any wall.
	var inv=surface.global_transform.affine_inverse()
	var ray=inv.basis*cam.project_ray_normal(pixel)
	var from=inv*cam.project_ray_origin(pixel)
	var screen=viewport!=null or k==4
	var normal=Vector3.BACK if screen else Vector3.UP
	var at=Plane(normal,0).intersects_ray(from,ray)
	if at==null: return Vector2(-1000,-1000)
	var xy=Vector2(at.x,-at.y if screen else at.z)
	if viewport:
		var uv=xy/size2+Vector2(.5,.5)
		if k==0:
			var local=lens.project_position(uv*Vector2(viewport.size),lens.position.z)
			return Vector2(local.x,-local.y)*100.+Vector2(440,190)
		if k in [3,7]:
			var pt=Plane(Vector3.UP,0).intersects_ray(lens.position,lens.project_ray_normal(uv*Vector2(viewport.size)))
			if pt!=null and k==3:
				return Vector2(440+pt.x*77.78,380*uv.y)
			if k==7:
				var marker=lens.unproject_position(Vector3(1.4,0,1.54))
				var spacing=marker.x-viewport.size.x*.5
				if pt!=null and pt.z<=1.54: return Vector2(440+pt.x*100,380*uv.y)
				return Vector2(440+(uv.x-.5)*viewport.size.x*140./spacing,380*uv.y)
		return uv*Vector2(880,380)
	return xy/units+Vector2(440,190)

func board():
	if not auto and k in [5,6]: machine.set_meta("playing",true)
	if k==4:
		pieces=machine.get_node("Visor")
		stage=w.group(machine,0,1.48,-.418)
		surface=stage
		units=Vector2(.00245,.00255)
		w.box(stage,0,0,-.066,1.71,1.005,.042,INK,.021)
		for i in 12:
			var pos=(game.card(i).get_center()-Vector2(440,190))*units
			var tile=w.group(stage,pos.x,-pos.y,0)
			mobiles.append(tile)
			w.box(tile,0,0,0,.365,.259,.054,"343d66",.023)
			w.box(tile,0,0,.022,.337,.232,.02,"222646",.009)
			w.label(tile,0,0,.035,"?",.105,BLUE)
			var token=w.group(tile)
			var n=game.items[i]
			w.box(token,0,0,-.026,.351,.246,.021,COLORS[n],.009,1.3)
			w.label(token,0,0,-.041,["A","B","C","D","E","F"][n],.154,INK).rotation.y=PI
			w.ring(token,0,0,-.046,.108,.008,INK)
	elif k==8:
		var deck=machine.find_child("Deck",true,false)
		pieces=deck.get_node("Pieces")
		stage=w.group(deck,0,.109,0)
		surface=stage
		units=Vector2(.00193,.00343)
		w.box(stage,0,0,0,.8,.007,1.32,INK)
		for i in 11:
			w.box(stage,0,.004,(i-5)*.123,.78,.002,.003,"484190")
		for side in [-1,1]:
			w.box(stage,side*.394,.021,0,.016,.041,1.32,BLUE,.007,2.)
			w.box(stage,side*.35,.028,.539,.017,.051,.219,PINK,.008,2.).rotation.y=-side*.31
		for i in 4:
			var p=ground(game.BUMP[i])
			var b=w.group(stage,p.x,0,p.z)
			details.append(b)
			w.drum(b,0,.029,0,.073,.05,WHITE,.061)
			w.drum(b,0,.061,0,.061,.027,COLORS[i],.047,2.)
			w.ring(b,0,.011,0,.092,.009,COLORS[i],2.).rotation.x=0
		for i in 2:
			var flipper=w.box(stage,0,.027,0,1.,.047,.054,GOLD,.022,1.)
			mobiles.append(flipper)
		hero=w.oval(stage,0,0,0,.051,.051,.051,WHITE,.52)
	else:
		pieces=machine.get_node("Pieces")
		stage=w.group(machine,0,.864,0)
		surface=stage
		if k==5:
			units=Vector2(2.31/810.,1.20/340.)
			for pt in game.POCKET:
				var loc=ground(pt)
				w.ring(stage,loc.x,.073,loc.z,.084,.015,GOLD,.65).rotation.x=0.
				w.drum(stage,loc.x,.07,loc.z,.069,.008,"030305")
			for i in 4:
				var b=w.group(stage)
				mobiles.append(b)
				w.oval(b,0,0,0,.094,.094,.094,[WHITE,GOLD,PINK,"48a8ff"][i])
				if i>0:
					w.drum(b,0,.043,0,.02,.007,WHITE)
					w.label(b,0,.048,0,str(i),.029,INK).rotation.x=-PI/2
			action=w.group(stage)
			w.drum(action,0,.061,.55,.017,.94,"c79151",.008).rotation.x=PI/2
			w.drum(action,0,.061,.074,.008,.022,BLUE).rotation.x=PI/2
			for i in 20: details.append(w.drum(action,0,.005,-.08-i*.078,.006,.002,WHITE,-1.,.86))
		else:
			units=Vector2(1.96/880.,.978/380.)
			for i in 2:
				var h=w.group(stage)
				mobiles.append(h)
				var c=BLUE if i==0 else PINK
				w.drum(h,0,.018,0,.072,.034,INK,.069)
				w.drum(h,0,.043,0,.067,.03,c,.033,1.3)
				w.drum(h,0,.083,0,.028,.054,INK,.037)
				w.box(stage,(-1 if i==0 else 1)*1.038,.075,0,.093,.026,.46,c,.012,1.5)
			hero=w.drum(stage,0,0,0,.044,.034,INK)
			w.drum(hero,0,.018,0,.021,.002,GOLD,-1.,1.)
	pieces.hide()

func ground(pt,h=0.):
	return Vector3((pt.x-440)*units.x,h,(pt.y-190)*units.y)

func update_table(dt):
	match k:
		4:
			for i in 12:
				var tile=mobiles[i]
				var up=i==game.chosen or i==game.pick2 or i in game.matched
				tile.rotation.y=move_toward(tile.rotation.y,PI if up else 0.,dt*19.)
				tile.position.z=sin(tile.rotation.y)*.21
				tile.scale=Vector3.ONE*(.71 if i in game.matched else 1.)
		5:
			for i in 4:
				var b=game.items[i]
				mobiles[i].visible=not b.out
				mobiles[i].position=ground(b.p,.047)
				if b.v.length()>1.:
					mobiles[i].rotate(Vector3(b.v.y,0,-b.v.x).normalized(),b.v.length()*dt*.059)
			action.visible=game.still() and not game.done
			if action.visible:
				action.position=ground(game.items[0].p)
				var aim=ground(game.pointer)-action.position
				action.rotation.y=atan2(-aim.x,-aim.z)
				for dot in details:
					var p=action.transform*dot.position
					dot.visible=absf(p.x)<1.14 and absf(p.z)<.59
		6:
			mobiles[0].position=ground(game.pos)
			mobiles[1].position=ground(game.foe)
			hero.position=ground(game.puck,.018)
		8:
			hero.position=ground(game.pos,.03)
			for i in 2:
				var start=ground(Vector2(270 if i==0 else 610,300),.029)
				var end=ground(game.ends(i),.029)
				var d=end-start
				mobiles[i].position=(start+end)*.5
				mobiles[i].rotation.y=atan2(-d.z,d.x)
				mobiles[i].scale.x=d.length()
			for i in 4:
				details[i].scale=Vector3.ONE*(1.19 if game.pos.distance_to(game.BUMP[i])<60 else 1.)


func monitor():
	display=machine.find_child("Display",true,false)
	surface=display
	size2=display.mesh.size
	var aspect=size2.x/size2.y
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	var width=384 if auto else 1280
	viewport.size=Vector2i(width,roundi(width/aspect))
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if not auto: viewport.msaa_3d=Viewport.MSAA_2X
	machine.add_child(viewport)
	stage=w.group(viewport)
	lens=Camera3D.new()
	stage.add_child(lens)
	lens.current=true
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e4e7ff")
	env.ambient_light_energy=.68
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(["10172b","b8659a","111133","48244a","000000","000000","000000","100e23"][k])
	lens.environment=env
	var sun=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation=Vector3(-.95,-.46,0)
	sun.shadow_enabled=not auto
	sun.light_energy=1.32
	original=display.material_override
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture=viewport.get_texture()
	display.material_override=m
	lens.position=Vector3(0,0,6.)
	lens.fov=rad_to_deg(2.*atan(4.4/(aspect*6.)))
	match k:
		0: gallery()
		1: rooftops()
		2: patrol()
		3: expressway()
		7: beats()

func gallery():
	# A recessed practice range, with targets moving in a plane in front of the rails.
	for side in [-1,1]:
		var deck=w.group(stage,0,side*2.53,-3.)
		w.box(deck,0,0,0,23,.1,15,"23334e")
		for i in range(-8,9):
			w.box(deck,i*1.45,0,0,.021,.119,15,"314d76",0.,.64)
		for i in 10:
			w.box(deck,0,0,i*1.5-7.,23,.119,.022,BLUE,0.,.43)
		for i in 6:
			var x=side*(4.65+.55*i)
			w.box(stage,x,0,-1.95*i,.48,5.1,.72,"3e4a69",.081)
			w.box(stage,x,0,.39-1.95*i,.092,4.7,.04,BLUE,0.,2.)
	for i in 5:
		w.ring(stage,0,0,-8,2.44-.42*i,.027,"274766",.5)
	w.label(stage,0,0,-7.9,"B L I T Z",.28,"80a2ca")
	hero=w.group(stage)
	for i in 5:
		w.drum(hero,0,0,i*.031-.126,.344-i*.069,.067,[INK,PINK,WHITE,PINK,GOLD][i],-1.,.76).rotation.x=PI/2
	action=w.group(stage)
	w.ring(action,0,0,0,.105,.014,BLUE,2.)
	for i in 4:
		var pivot=w.group(action)
		pivot.rotation.z=i*PI/2
		w.box(pivot,0,.124,0,.018,.078,.02,WHITE,0.,1.7)

func skyline():
	for i in 28:
		var h=rng.randf_range(2.,7.)
		var block=w.group(stage,i*1.26-17,-5.,-8-rng.randf_range(0,4))
		w.box(block,0,h*.5,0,1.2,h,1.1,["302853","453464","604178"][i%3])
		for j in 5:
			w.box(block,0,h-.4-.28*j,.56,.94,.094,.01,GOLD if i%3==0 else "967cc0",0.,.78)
		if i%3==0:
			w.drum(block,0,h,0,.041,1.7,INK)
			w.oval(block,0,h+.9,0,.101,.101,.101,PINK,1.)
	w.oval(stage,4.7,2.,-15.,6.,6.,1.,"ffd884",1.4)

func rooftops():
	skyline()
	w.box(stage,0,-1.88,0,15,1.8,1.39,"202644")
	w.box(stage,0,-1.,0,15,.054,1.41,BLUE,0.,1.4)
	for i in 11:
		var g=w.group(stage,0,-1.37,.71)
		details.append(g)
		w.box(g,0,0,0,.89,.47,.03,"36395a",.014)
		w.box(g,0,0,.023,.61,.05,.02,"8b90bd")
	for i in 4:
		var vent=w.group(stage)
		mobiles.append(vent)
		w.box(vent,0,.5,0,.31,1.,.65,"bd2355",.05)
		for j in 3: w.box(vent,0,.24+j*.24,.332,.24,.09,.018,GOLD,0.,1.3)
		w.box(vent,0,.93,0,.34,.14,.68,PINK,.038,1.)
	hero=w.group(stage,-3.15,0,0)
	w.box(hero,0,.34,0,.334,.311,.41,GOLD,.086)
	w.box(hero,.041,.536,0,.465,.315,.44,WHITE,.094)
	w.box(hero,.131,.55,.191,.332,.14,.081,INK,.033)
	w.box(hero,.165,.55,.236,.12,.061,.013,BLUE,0.,2.)
	for side in [-1,1]:
		var limb=w.group(hero,0,.177,side*.117)
		bullets.append(limb)
		w.box(limb,0,-.054,0,.117,.188,.14,INK,.04)
		w.box(limb,.038,-.129,0,.203,.105,.159,GOLD,.046)
		var arm=w.group(hero,0,.365,side*.228)
		bullets.append(arm)
		w.box(arm,0,-.098,0,.131,.218,.109,"e68234",.04)

func stars():
	for i in 110:
		var r=rng.randf_range(.013,.068)
		w.box(stage,rng.randf_range(-12,12),-2.8,rng.randf_range(-14,8),r,r,r,WHITE,0.,1.6)

func patrol():
	lens.position=Vector3(0,11,5.1)
	lens.look_at(Vector3.ZERO)
	lens.fov=32
	stars()
	w.oval(stage,-2.,-4.,-3.,4.7,4.7,4.7,"574aab")
	w.ring(stage,-2.,-4.,-3.,3.4,.103,"eb94e0",1.).rotation.x=.34
	hero=w.group(stage)
	for side in [-1,1]:
		w.box(hero,side*.168,0,.097,.182,.11,.474,BLUE,.045,.53).rotation.y=side*.52
		w.drum(hero,side*.12,0,.234,.052,.244,GOLD,.01,2.).rotation.x=PI/2
	w.drum(hero,0,0,-.099,.168,.58,WHITE,.009).rotation.x=-PI/2
	w.oval(hero,0,.105,0,.13,.09,.24,"275389")
	for i in 8:
		var rock=w.group(stage)
		mobiles.append(rock)
		w.box(rock,0,0,0,.417,.374,.4,"a15158",.117)
		for j in 3:
			w.ring(rock,0,0,0,.278,.021,PINK,1.6).rotation[j]=PI/2
	for i in 7:
		bullets.append(w.box(stage,0,0,0,.05,.06,.38,GOLD,.021,2.))

func car(c):
	var a=w.group(stage)
	for side in [-1,1]:
		for z in [-1.18,1.18]:
			w.drum(a,side*.854,.413,z,.404,.28,INK).rotation.z=PI/2
			w.drum(a,side*.999,.413,z,.223,.022,"afb8cc").rotation.z=PI/2
		w.box(a,side*.534,.684,1.918,.581,.142,.087,PINK,.038,3.)
		w.box(a,side*.633,.75,-1.91,.481,.11,.09,WHITE,.041,2.)
		w.box(a,side*.96,.206,0,.026,.059,3.52,c,0.,1.86)
	w.box(a,0,.51,0,1.89,.638,3.81,c,.186)
	w.box(a,0,.923,.1,1.58,.536,1.934,"1d1b39",.248)
	w.box(a,0,1.17,.09,1.361,.077,1.39,c,.037)
	w.box(a,0,.362,1.869,1.663,.199,.13,INK,.05)
	w.box(a,0,.96,1.585,1.856,.094,.298,INK,.042)
	w.box(a,0,.861,1.591,.772,.209,.131,INK)
	w.box(a,0,.41,1.95,.481,.168,.016,WHITE)
	return a

func expressway():
	lens.position=Vector3(0,3.55,6.5)
	lens.look_at(Vector3(0,.46,-4.6))
	lens.fov=49.
	wheel=machine.find_child("Wheel",true,false)
	w.box(stage,0,-.1,-17.,9.,.2,46.,"26243e")
	w.oval(stage,0,2.6,-39,13.,13.,2.,"ff8855",1.2)
	for side in [-1,1]:
		w.box(stage,side*4.24,.328,-17.,.292,.734,46.,INK)
		w.box(stage,side*4.24,.733,-17.,.31,.073,46.,PINK,0.,2.)
		for i in 17:
			var h=rng.randf_range(3.,16.)
			var a=w.group(stage,side*rng.randf_range(7.,12.),0,2.-i*2.6)
			w.box(a,0,h*.5,0,4.2,h,2.5,["211d39","352848","534365"][i%3])
			for j in 4:
				w.box(a,-side*2.11,h-1.-j*.58,0,.022,.158,2.,BLUE if i%2 else GOLD,0.,1.3)
	for i in 11:
		var a=w.group(stage)
		details.append(a)
		for side in [-1,1]:
			w.box(a,side*1.35,.013,0,.079,.025,1.87,WHITE,0.,.53)
			w.box(a,side*4.2,2.3,0,.109,4.6,.109,INK)
			w.box(a,side*3.6,4.6,0,1.37,.07,.141,BLUE,0.,2.)
	hero=car(BLUE)
	for i in 4: mobiles.append(car(COLORS[i+1]))

func beats():
	lens.position=Vector3(0,4.8,6.48)
	lens.look_at(Vector3(0,0,-1.27))
	lens.fov=47.
	stars()
	for i in 4:
		var x=(i-1.5)*1.4
		w.box(stage,x,-.05,-3.,1.376,.1,12.8,"252046")
		for side in [-1,1]:
			w.box(stage,x+.655*side,.01,-3.,.027,.02,12.8,COLORS[i],0.,1.2)
		w.label(stage,x,.32,2.62,"ASDF"[i],.43,COLORS[i]).rotation.x=-.58
		var pad=w.box(stage,x,.023,1.54,1.23,.042,.83,COLORS[i],.019,.47)
		details.append(pad)
		for j in 3:
			var marker=w.group(stage,x,.135,0)
			mobiles.append(marker)
			w.box(marker,0,0,0,1.12,.214,.395,COLORS[i],.094,1.6)
			w.box(marker,0,.115,0,.81,.021,.08,WHITE)
	w.box(stage,0,.067,1.54,5.6,.056,.088,WHITE,0.,2.)

func space(pt):
	# Keep the same collision scale for asteroids, shots and the ship.
	# The bottom strip is clear of the two joystick caps.
	var pixel=Vector2(viewport.size)*Vector2(pt.x/880.,pt.y/421.)
	return Plane(Vector3.UP,0).intersects_ray(lens.position,lens.project_ray_normal(pixel))

func update():
	var dt=maxf(0.,game.t-last_time)
	last_time=game.t
	if not viewport:
		update_table(dt)
		return
	var t=game.t
	for node in mobiles: node.hide()
	match k:
		0:
			hero.position=Vector3(game.pos.x-440,190-game.pos.y,0)*.01
			hero.rotation=Vector3(sin(t*3.)*.18,cos(t*4.)*.18,0)
			action.position=Vector3(game.pointer.x-440,190-game.pointer.y,12)*.0098
			action.scale=Vector3.ONE*(1.+game.hit*4.)
		1:
			hero.position.y=(190.-game.pos.y)*.01
			for i in 4:
				bullets[i].rotation.z=(1 if i in [0,3] else -1)*(.76 if game.pos.y<288 else sin(t*19)*.93)
			for i in details.size(): details[i].position.x=fposmod(i-3.3*t-.03*t*t,11.)-5.5
			for i in game.items.size():
				var pt=game.items[i]
				mobiles[i].show()
				mobiles[i].position=Vector3((pt.x-440)*.01,-.98,0)
				mobiles[i].scale.y=pt.y*.01
		2:
			hero.position=space(game.pos)
			for i in game.items.size():
				mobiles[i].show()
				mobiles[i].position=space(game.items[i])
				mobiles[i].rotation=Vector3(t,t*1.6,.8)
			for i in bullets.size():
				bullets[i].visible=i<game.shots.size()
				if bullets[i].visible: bullets[i].position=space(game.shots[i])
		3:
			var goal=2.7*(game.lane-1)
			var steer=clampf((goal-hero.position.x)*.19,-.34,.34)
			hero.rotation.y=-steer
			wheel.rotation.z=-steer*1.3
			hero.position.x=move_toward(hero.position.x,goal,dt*21.)
			for i in details.size():
				details[i].position.z=4.-fposmod(i*4.-(220.*t+3.5*t*t)*.065,44.)
			for i in game.items.size():
				var pt=game.items[i]
				mobiles[i].show()
				mobiles[i].position=Vector3((pt.x-1)*2.7,0,(pt.y-298)*.065)
		7:
			var count=[0,0,0,0]
			for pt in game.items:
				var i=int(pt.x)
				var note=mobiles[i*3+count[i]]
				count[i]+=1
				note.show()
				note.position.z=1.54+(pt.y-302)*.033
			for i in 4:
				details[i].scale.z=1.6 if game.keys.get([KEY_A,KEY_S,KEY_D,KEY_F][i],false) else 1.
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

# Use the time left on the ticket to set a shorter arcade challenge. Leave
# enough time on the ticket for the guest to react before clearing the seat.
func start_guest_round(seconds,who,level,visitor):
	guest_skill=clampf([.86,.66,.77,.59,.72][who]+.07*(int(level)-1),.48,.98)
	rng.seed=943+int(visitor)*467+k
	guest_goal=maxi(1,roundi(GUEST_POINTS_PER_SECOND[k]*seconds))
	if k in [4,5]: guest_goal=mini(guest_goal,Arcade.GOAL[k])
	game.remaining=seconds

# Return the real score once and leave the finished round on the cabinet.
func demo(dt):
	if game.done or guest_goal==0:
		return {}
	delay+=dt
	if delay<.05:
		return {}
	var result={}
	# Keep physics steps small even when the café is running at double speed.
	while delay>=.05 and not game.done:
		delay-=.05
		demo_step(.05)
	update()
	if game.done:
		result={"score":game.score,"goal":guest_goal,"won":game.score>=guest_goal}
	return result

func guest_tile():
	var unseen=[]
	var available=[]
	var seen={}
	for i in 12:
		if i==game.chosen or i in game.matched:
			continue
		available.append(i)
		if not remembered_tiles.has(i):
			unseen.append(i)
			continue
		var symbol=remembered_tiles[i]
		if game.chosen>=0 and remembered_tiles.get(game.chosen,-1)==symbol:
			return i
		if game.chosen==-1 and seen.has(symbol):
			return i
		seen[symbol]=i
	var options=unseen if not unseen.is_empty() else available
	return options[rng.randi_range(0,options.size()-1)]

func demo_step(dt):
	var t=game.t
	match k:
		0:
			var settling=clampf((game.next-t)/1.1,0.,1.)
			var wobble=Vector2(sin(t*8.3),cos(t*6.7))*settling*(1.-guest_skill)*155.
			game.pointer=game.pointer.move_toward(game.pos+wobble,dt*lerpf(375.,850.,guest_skill))
			if t>=guest_beat and game.pointer.distance_to(game.pos)<27.:
				game.press(MOUSE_BUTTON_LEFT,true)
				guest_beat=t+lerpf(.56,.15,guest_skill)
		1:
			var jump_at=lerpf(173.,252.,guest_skill)
			if game.items and game.items[0].x<jump_at: game.press(KEY_SPACE,true)
		2:
			game.pointer.x=440+sin(t*1.9)*360
			game.press(KEY_SPACE,true)
		3:
			for pt in game.items:
				if pt.y>lerpf(225.,130.,guest_skill) and pt.y<233 and pt.x==game.lane and t>=guest_beat:
					game.lane=(game.lane+1+int(rng.randf()<.28))%3
					guest_beat=t+lerpf(.5,.17,guest_skill)
		4:
			if game.pick2==-1 and t>=guest_beat:
				var idx=guest_tile()
				game.pointer=game.card(idx).get_center()
				game.press(MOUSE_BUTTON_LEFT,true)
				remembered_tiles[idx]=game.items[idx]
				guest_beat=t+lerpf(.86,.35,guest_skill)
		5:
			if game.still():
				for b in game.items.slice(1):
					if not b.out:
						var cue_ball=game.items[0].p
						var incoming=cue_ball.direction_to(b.p)
						var pocket=Arcade.POCKET[0]
						for candidate in Arcade.POCKET:
							if incoming.dot(b.p.direction_to(candidate))>incoming.dot(b.p.direction_to(pocket)):
								pocket=candidate
						var aim=b.p-b.p.direction_to(pocket)*30.
						game.pointer=cue_ball+(aim-cue_ball).rotated(rng.randf_range(-.12,.12)*(1.-guest_skill))
						game.press(MOUSE_BUTTON_LEFT,true)
						break
		6: game.pointer=Vector2(206+sin(t*4.)*82.,clampf(game.puck.y+sin(t*6.)*23.,182.,330.))
		7:
			if game.items and game.items[0].y>288 and t>=guest_beat:
				if rng.randf()<guest_skill:
					game.press([KEY_A,KEY_S,KEY_D,KEY_F][int(game.items[0].x)],true)
				guest_beat=t+.34
		8:
			if game.pos.y>257: game.press(KEY_LEFT if game.pos.x<440 else KEY_RIGHT,true)
	game.tick(dt)
