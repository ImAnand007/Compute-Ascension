extends Control

const Shop=preload("res://parlour/shop.gd")
const Arcade=preload("res://parlour/arcade.gd")
const INK=Color("0d0e24")
const CARD=Color("1b1b39")
const LINE=Color("45456c")
const WHITE=Color("fff6e9")
const DIM=Color("babdda")
const AQUA=Color("52f4d5")
const GOLD=Color("ffbb52")
const PINK=Color("ff668b")
const BLUE=Color("6fc8ff")
const LILAC=Color("c69bff")
const COLORS=[AQUA,LILAC,PINK,GOLD,BLUE,Color("83f09e"),Color("ffa585"),Color("ff90eb"),Color("ff9149")]
var save_path="user://pixel_parlour_v1.json"
const FIELD=Vector2(200,176)
const LEVELS=[["8 GB / 1080p","16 GB / 144 Hz","32 GB / 4K"],["HD","OLED","Surround"],["Classic","Twin sticks","Deluxe"],["Wheel","Force feedback","Motion rig"],["Wired","Wireless","Full tracking"],["Standard","Pro felt","Match table"],["Standard","Boost fan","Pro table"],["Single pad","Dual pad","Stage kit"],["Classic","New bumpers","Multiball"]]
var model=Shop.new()
var s=model.s
var page=""
var ask=false
var slot=-1
var cabinet
var held=false
var muted=false
var testing=false
var speed=1
var elapsed=0.
var autosave=0.
var toast=""
var snack_help="Matching orders sell automatically when you seat guests. Each box contains four servings."
var timeout=0.
var floaters=[]
var areas={}
var mouse=Vector2(-200,-200)
var font=SystemFont.new()
var bold=SystemFont.new()
var mono=SystemFont.new()
var back
var team
var stations
var guests
var sfx=AudioStreamPlayer.new()

func texture(path):
	var file="res://"+path+".png"
	if FileAccess.file_exists(file+".import"):
		return load(file)
	return ImageTexture.create_from_image(Image.load_from_file(file))

func _ready():
	get_window().title="Pixel Parlour  /  Gaming Café"
	font.font_names=["Segoe UI","Arial"]
	bold.font_names=["Segoe UI","Arial"]
	bold.font_weight=900
	mono.font_names=["Consolas","Courier New"]
	mono.font_weight=700
	back=texture("reboot/art/rain")
	team=texture("reboot/art/team")
	stations=texture("parlour/stations")
	guests=texture("parlour/guests")
	add_child(sfx)
	if not testing and FileAccess.file_exists(save_path):
		var data=JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if data is Dictionary and not data.has("tier"):
			data.tier=0
			data.won=false
		if data is Dictionary and data.get("places",[]) is Array and data.get("places",[]).size()==10 and data.has_all(s.keys()) and valid_save(data):
			s.merge(integers(data),true)
			muted=s.get("muted",false)
			if s.phase=="open":
				page="pause"

func valid_save(_data):
	return true

# JSON loads numbers as floats, including indices, counts and random seeds.
func integers(x):
	if x is Dictionary:
		for key in x:
			x[key]=integers(x[key])
	elif x is Array:
		for i in x.size():
			x[i]=integers(x[i])
	elif x is float and floorf(x)==x:
		return int(x)
	return x

func save():
	if testing:
		return
	s.muted=muted
	var file=FileAccess.open(save_path,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(s))

func sound(hz,duration=.11):
	if muted or testing:
		return
	var audio=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_8_BITS
	audio.mix_rate=22050
	var bytes=PackedByteArray()
	var frames=int(22050*duration)
	for i in frames:
		var u=float(i)/frames
		bytes.append(int(38*sin(TAU*hz*duration*(u+.18*u*u))*pow(1.-u,2))&255)
	audio.data=bytes
	sfx.stream=audio
	sfx.play()

func message(st):
	toast=st
	timeout=2.4

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		save()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not testing:
		if page=="round":
			held=true
			cabinet.keys.clear()
		elif page=="" and s.phase=="open":
			page="pause"

func _process(dt):
	elapsed+=dt
	timeout=maxf(0.,timeout-dt)
	for f in floaters.duplicate():
		f.life-=dt
		if f.life<=0:
			floaters.erase(f)
	if page=="round" and not held and not cabinet.done:
		cabinet.tick(minf(dt,.04))
		update_game()
	if page=="" and s.phase=="open":
		model.tick(minf(dt,.1)*speed)
		for ev in model.events:
			if ev[0]>=0:
				floaters.append({"id":ev[0],"label":ev[1],"life":1.5})
				sound(880)
			elif ev[1]=="arrival":
				sound(560)
			else:
				message(ev[1])
				sound(780 if ev[1].contains("+") else 145)
		model.events.clear()
		autosave+=dt
		if autosave>2. or s.phase=="report":
			save()
			autosave=0.
		if s.phase=="report":
			timeout=0.
			sound(800 if s.earned else 240,.32)
	queue_redraw()

func update_game():
	if cabinet.signal_hz:
		sound(cabinet.signal_hz)
		cabinet.signal_hz=0
	if cabinet.done:
		cabinet.bonus=model.record(cabinet.k,cabinet.score,Arcade.GOAL[cabinet.k])
		save()

func game_pointer():
	return mouse-FIELD

func inside_game():
	return Rect2(FIELD,Vector2(880,380)).has_point(mouse)

func _input(e):
	var click=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
	var key=e is InputEventKey and not e.echo
	if e is InputEventMouseMotion or click:
		mouse=get_global_transform().affine_inverse()*e.position
		if page=="round":
			cabinet.pointer=game_pointer()
	if key and e.pressed:
		if e.keycode==KEY_F11:
			get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			return
		if e.keycode==KEY_M:
			act("mute")
			return
		if e.keycode==KEY_ESCAPE:
			if page=="round" and not cabinet.done:
				held=not held
				cabinet.keys.clear()
			elif page!="" or s.phase!="report":
				act("pause" if page=="" else "close")
			return
	if page=="round" and not cabinet.done and not held and (key or click):
		if key or not e.pressed or inside_game():
			cabinet.press(e.keycode if key else MOUSE_BUTTON_LEFT,e.pressed)
			update_game()
			return
	if click and e.pressed:
		for id in areas:
			if areas[id].has_point(mouse):
				act(id)
				return
	if key and e.pressed and page=="" and s.phase!="report":
		if e.keycode==KEY_SPACE:
			act("pause")
		elif e.keycode>=KEY_1 and e.keycode<=KEY_4 and s.queue.size()>e.keycode-KEY_1:
			act("guest"+str(e.keycode-KEY_1))

func play(i):
	if not i in model.kinds():
		return
	cabinet=Arcade.new(i)
	cabinet.pointer=game_pointer()
	page="round"
	held=false

func floor_action(i):
	slot=i
	var p=s.places[i]
	if p.kind==-2:
		page="manage"
	elif p.kind==-1:
		page="build"
	elif p.status!="":
		model.service(i)
		message(Shop.NAMES[p.kind]+" is ready")
	elif p.left>0:
		page="machine"
	elif model.guest()!=null:
		if model.seat(i):
			sound(720)
		else:
			page="offer"
	else:
		page="machine"

func act(id):
	var n=int(id.right(1)) if id.right(1).is_valid_int() else 0
	areas.clear()
	timeout=0.
	sound(385,.065)
	match id:
		"close":
			page="play" if page in ["round","brief"] else ""
			ask=false
		"mute":
			muted=not muted
		"speed":
			speed=3-speed
		"pause","manage","staff","food","play","guide","cup","booking":
			page=id
			ask=false
		"reset":
			if ask:
				model=Shop.new()
				s=model.s
				floaters.clear()
				page=""
				ask=false
				speed=1
			else:
				ask=true
		"open":
			model.open()
		"next":
			model.tomorrow()
		"build":
			slot=-1
			for i in 10:
				if s.places[i].kind==-1:
					slot=i
					break
			if slot==-1:
				page="manage" if s.places[8].kind==-2 else ""
				message("Expand or sell an idle station for more space")
			else:
				page="build"
		"expand":
			if model.expand():
				page=""
				message("Two new floor spaces unlocked")
		"upgrade":
			if model.upgrade(slot):
				page=""
				message("Upgraded! Higher prices and shorter sessions")
		"sell":
			if ask:
				if not model.sell(slot):
					message("Keep at least one station and your tutorial seat")
				page=""
				ask=false
			else:
				ask=true
		"offer":
			if model.seat(slot,true):
				page=""
		"details":
			page="machine"
			ask=false
		"start":
			play(cabinet.k)
		"hold":
			held=not held
			cabinet.keys.clear()
		"ad":
			if not s.ads and model.spend(35):
				s.ads=true
		_:
			if id.begins_with("seat"):
				ask=false
				floor_action(n)
			elif id.begins_with("buy"):
				if model.buy(slot,n):
					page=""
					message(Shop.NAMES[n]+" installed")
			elif id.begins_with("restock"):
				model.restock(n)
			elif id.begins_with("guest") and n<s.queue.size():
				s.pick=s.queue[n].id
			elif id.begins_with("price"):
				s.price=n
			elif id.begins_with("hire") and s.phase=="prep":
				s.team[n]=not s.team[n]
			elif id.begins_with("perk"):
				model.invest(n)
			elif id.begins_with("party") and model.book(n):
				page=""
				message("Booked for 17:00   /   Keep three stations free")
			elif id.begins_with("demo"):
				cabinet=Arcade.new(n)
				page="brief"
	save()
	queue_redraw()

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func line(x,y,x2,y2,c,w=2):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,w)

func pane(x,y,w,h,fill=INK,edge=LINE):
	box(x+4,y+5,w-8,h,Color(0.02,0.02,0.09,.7))
	box(x,y+5,w,h-10,edge)
	box(x+5,y,w-10,h,edge)
	box(x+2,y+6,w-4,h-12,fill)
	box(x+6,y+2,w-12,h-4,fill)

func txt(x,y,st,n=18,c=WHITE,f=null,w=-1,align=0):
	if not f:
		f=bold
	while w>0 and n>11 and f.get_string_size(st,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>w:
		n-=1
	draw_string(f,Vector2(x,y),st,align,w,n,c)

func center(x,y,w,st,n=18,c=WHITE,f=null):
	txt(x,y,st,n,c,f,w,HORIZONTAL_ALIGNMENT_CENTER)

func bar(x,y,w,r,c):
	box(x,y,w,7,LINE)
	box(x,y,w*clampf(r,0.,1.),7,c)

func hit(id,x,y,w,h):
	areas[id]=Rect2(x,y,w,h)
	return areas[id].has_point(mouse)

func button(id,x,y,w,h,st,c=AQUA,enabled=true,solid=true):
	var over=enabled and hit(id,x,y,w,h)
	var edge=(c.lightened(.23) if over else c) if enabled else LINE
	var bg=edge if enabled and solid else (edge.darkened(.65) if over else CARD)
	pane(x,y,w,h,bg,edge)
	if solid and enabled:
		box(x+5,y+h-5,w-10,5,edge.darkened(.36))
	center(x+7,y+h*.5+6,w-14,st,19 if h>40 else 16,(INK if solid else edge) if enabled else DIM)

func sprite(tex,i,x,y,d):
	var grid=Vector2(tex.get_size())/Vector2(3.,2. if tex==team else 3.)
	var rect=Rect2(Vector2(i%3,floori(i/3.))*grid,grid)
	if tex==stations:
		if i in [3,4,5]:
			rect.size.y-=grid.y*.08
		if i==7 or i==8:
			rect.position.y-=grid.y*.08
			rect.size.y+=grid.y*.08
	draw_texture_rect_region(tex,Rect2(x,y,d,d),rect)

func money(n):
	return ("-$" if n<0 else "$")+str(absi(n))

func header():
	box(0,0,1280,74,INK)
	box(0,71,1280,3,LINE)
	for i in 3:
		for j in 4:
			box(21+i*11+j*3,21+j*8,8,9,[GOLD,PINK,AQUA][i])
	txt(76,46,"PIXEL",28,WHITE)
	txt(159,46,"PARLOUR",28,GOLD)
	for i in [307,490,661,803,952]:
		box(i,17,2,38,LINE)
	var hour=mini(600,int(s.time/Shop.HOURS*600))
	txt(331,28,"DAY %02d"%s.day,16,AQUA,mono)
	txt(331,54,"%02d:%02d"%[12+floori(hour/60.),hour%60],23,WHITE,mono)
	draw_arc(Vector2(450,37),16,0,TAU,36,LINE,4)
	if hour>0:
		draw_arc(Vector2(450,37),16,-PI*.5,-PI*.5+TAU*hour/600.,36,AQUA,4)
	txt(512,27,"CASH",15,DIM,mono)
	txt(512,54,money(s.cash),24,GOLD if s.cash>=0 else PINK,bold,142)
	txt(683,27,"FANS",15,DIM,mono)
	txt(683,54,str(s.fans)+" / 100",21,PINK)
	txt(826,27,"SERVED",15,DIM,mono)
	txt(826,54,"%d / %d"%[s.served,model.target() if s.phase=="prep" else s.target],21,AQUA)
	button("guide",973,16,64,40,"Help",LILAC,true,false)
	button("speed",1048,16,57,40,str(speed)+"x",GOLD,true,false)
	button("pause",1116,16,142,40,"II   Pause",AQUA,true,false)

func spot(i):
	return Vector2(118+226*(i%4),180+153*floori(i/4.))

func label_at(x,y,st,c,accent=false):
	var w=clampf(bold.get_string_size(st,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+24,86,212)
	box(x-w*.5,y,w,25,c if accent else INK)
	box(x-w*.5,y,4,25,c)
	center(x-w*.5+5,y+18,w-10,st,15,INK if accent else c)

func floor_tile(i):
	var p=s.places[i]
	var pt=spot(i)
	var x=pt.x
	var y=pt.y
	var over=hit("seat"+str(i),x-106,y,212,151)
	if p.kind<0:
		if p.kind==-2:
			return
		for j in 4:
			var dx=1 if j%2==0 else -1
			var dy=1 if j<2 else -1
			var xx=x-78*dx
			var yy=y+74-50*dy
			line(xx,yy,xx+dx*26,yy,AQUA if over else LINE,3)
			line(xx,yy,xx,yy+dy*23,AQUA if over else LINE,3)
		center(x-80,y+77,160,"+",41,AQUA if over else DIM)
		center(x-80,y+104,160,"BUILD",16,AQUA if over else DIM,mono)
		return
	var c=COLORS[p.kind]
	var g=model.guest()
	var matchable=g!=null and p.kind==g.kind and p.left<=0 and p.status==""
	var active=p.left>0
	var shine=AQUA if matchable else (PINK if p.status!="" else c)
	for j in 4:
		draw_ellipse(x,y+108,94-j*8,25-j*3,Color(shine,.095 if active or matchable else .046))
	if matchable or over:
		pane(x-94,y+1,188,148,Color("22203c").lerp(shine,.17 if matchable else .09),shine)
	var lift=4. if over else 0.
	sprite(stations,p.kind,x-64,y-lift,128)
	if p.level>1:
		box(x+45,y+3,39,22,INK)
		center(x+45,y+20,39,"L"+str(p.level),16,GOLD,mono)
	if active:
		var r=clampf((p.span-p.left)/.7,0.,1.)
		var q=Vector2(805,548).lerp(Vector2(x+6,y+57),r)
		sprite(guests,3+p.guest,q.x,q.y+2*sin(elapsed*6),78)
		label_at(x,y+124,Shop.NAMES[p.kind]+"   "+str(ceili(p.left))+"s",AQUA)
		bar(x-60,y+146,120,p.left/p.span,AQUA)
	elif p.status!="":
		label_at(x,y+124,p.status.to_upper()+"  •  "+Shop.NAMES[p.kind],PINK,true)
	elif matchable:
		label_at(x,y+124,"SEAT  •  "+Shop.NAMES[p.kind],AQUA,true)
		var yy=y+28+5*sin(elapsed*6)
		draw_colored_polygon(PackedVector2Array([Vector2(x-91,yy),Vector2(x-67,yy),Vector2(x-79,yy+15)]),AQUA)
	else:
		label_at(x,y+124,Shop.NAMES[p.kind]+"   "+money(model.fee(p)),c)

func draw_ellipse(x,y,rx,ry,c):
	draw_set_transform(Vector2(x,y),0,Vector2(1,ry/float(rx)))
	draw_circle(Vector2.ZERO,rx,c)
	draw_set_transform(Vector2.ZERO)

func room():
	draw_texture_rect_region(back,Rect2(0,73,918,117),Rect2(0,back.get_height()*.27,back.get_width(),back.get_height()*.27))
	box(0,73,918,104,Color(.05,.04,.36,.43*minf(1.,s.time/Shop.HOURS)))
	for i in 85:
		var yy=74+int(i*i*7+elapsed*188)%99
		var xx=i*307%919
		line(xx,yy,xx-3,yy+10,Color(.68,.84,1.,.37),1)
	box(0,176,920,463,Color("292640"))
	for j in 15:
		var y=178+j*31
		for i in 9:
			var x=i*126-63*(j%2)
			box(x,y,124,29,[Color("272342"),Color("26233f"),Color("292644")][(j*7+i*2)%3])
			box(x,y,124,1,Color("3a3350"))
			for n in 3:
				var posmod_x=(j*43+i*31+n*13)%64
				box(x+posmod_x,y+6+(n*11+j*7)%18,10+posmod_x%41,2,Color(.44,.39,.66,.08))
	for j in 8:
		box(0,180+j*6,917,6,Color(.56,.41,1.,.18-j*.021))
	box(0,174,922,6,INK)
	box(0,175,918,2,LILAC)
	for x in [6,910]:
		box(x,178,4,460,Color("756392"))
	for x in [206,704]:
		box(x,74,6,102,INK)
	for x in [48,167]:
		line(x,74,x,108,INK,3)
	var facade="OPEN" if s.phase=="open" and s.time<Shop.HOURS else "CLOSED"
	var neon=AQUA if facade=="OPEN" else PINK
	pane(23,102,169,54,INK,neon)
	center(23,139,169,facade,29,neon,mono)
	sprite(guests,2,813,84,99)
	if s.day>1:
		var words="Party bookings  >"
		if s.booking!=-1:
			words={"booked":"Party at 17:00","here":"Party  %d / 3"%s.party_count,"won":"Party complete!","lost":"Party missed"}[s.party_status]
		button("booking",529,105,274,48,words,GOLD,true,false)
	if s.perks[1]:
		for j in 13:
			var xx=219+j*23
			var yy=84+int(17*sin(j*PI/12.))
			line(xx,74,xx,yy,INK,2)
			draw_circle(Vector2(xx,yy),10,Color(COLORS[j%5],.2))
			box(xx-5,yy-5,10,10,COLORS[j%5])
	if s.perks[0]:
		for j in 3:
			draw_arc(Vector2(745,163),6+5*j,PI*1.25,PI*1.75,15,AQUA,2)
	if s.perks[2]:
		label_at(570,490,"DELUXE",GOLD)
	for i in 10:
		floor_tile(i)
	if s.places[8].kind==-2:
		pane(16,505,426,112,CARD,GOLD)
		for j in 8:
			box(24,513+12*j,410,3,Color("2b2b4a"))
		center(20,545,420,"EXPAND THE FLOOR",20,GOLD)
		center(20,572,420,"2 more spaces    /    $320",17,WHITE,mono)
		center(20,597,420,"+$15 daily rent",15,DIM)
	sprite(guests,0,491,489,130)
	sprite(guests,1,719,489,132)
	var hot=hit("food",455,486,214,148)
	var count=s.stock[0]+s.stock[1]+s.stock[2]
	label_at(570,610,"Snack bar   "+str(count),GOLD if count>0 else PINK,hot)
	var reception=hit("staff",678,486,214,148)
	label_at(794,610,"Staff   "+str(s.team.count(true))+"/3",LILAC,reception)
	for j in s.queue.size():
		sprite(guests,3+s.queue[j].who,855-j*34,549+2*sin(elapsed*5+j),64)
	for f in floaters:
		var a=spot(f.id)
		label_at(a.x,a.y+f.life*24,f.label,GOLD,true)

func desk():
	box(918,74,362,565,INK)
	box(918,74,3,565,LINE)
	var prep=s.phase=="prep"
	var g=model.guest()
	var iscup=model.event()==6
	var cup=model.league()
	var goal=model.target() if prep else s.target
	var title=Shop.EVENTS[model.event()]
	if model.event()==0 and s.day>1:
		title="LAN party"
	if iscup:
		title=cup.name if (model.qualified() if prep else s.cup) else "Cup trials"
	txt(944,108,"TODAY  /  "+title.to_upper(),17,GOLD,mono,313)
	txt(944,142,"Serve %d guests"%goal,26)
	txt(944,169,("Max %d lost   •   %s prize"%[cup.lost,money(cup.prize)] if iscup and goal==cup.served else "$60 bonus   •   "+Shop.NAMES[model.trend()]+" in demand"),16,DIM,font,310)
	bar(944,185,310,float(s.served)/goal,AQUA)
	if prep:
		sprite(team,5,944,216,76)
		txt(1034,247,"Welcome, boss!" if s.day==1 else "Day "+str(s.day)+" briefing",21,AQUA)
		txt(1034,274,"12 PM – 10 PM",16,DIM,mono)
		var guide=["Open the doors, then click the","station your guest asks for.","Snacks sell automatically."]
		if s.day>1:
			guide=["Stock up and check your staff.","Click a station to upgrade it.","Set ticket prices in Manage."]
		if iscup:
			guide=["Host with %d types, %d fans and"%[cup.types,cup.fans],"%d upgraded stations. End with"%cup.pros,"no debt and lose at most %d."%cup.lost]
		for i in 3:
			txt(944,324+i*26,guide[i],18,WHITE,font,311)
		pane(944,407,310,123,CARD,LINE)
		txt(961,436,cup.name.to_upper()+"   /   DAY "+str(s.day+6-model.event()),16,LILAC,mono)
		txt(961,465,"%d/%d types    %d/%d upgraded    %d/%d fans"%[model.kinds().size(),cup.types,model.pros(),cup.pros,s.fans,cup.fans],16,WHITE,bold,280)
		txt(961,503,"Tonight's bills    "+money(model.fees()),17,GOLD)
		button("open",944,554,310,57,"OPEN CAFÉ   >",AQUA)
		return
	var finishing=s.time>=Shop.HOURS
	txt(944,227,"FRONT DESK   /   %d WAITING"%s.queue.size(),16,AQUA,mono)
	if g:
		for i in s.queue.size():
			var q=s.queue[i]
			var x=944+i*79
			var over=hit("guest"+str(i),x,242,72,82)
			pane(x,242,72,82,CARD,AQUA if q==g or over else LINE)
			sprite(team,q.who,x+6,247,60)
			bar(x+5,311,62,float(q.left)/q.limit,PINK if q.left<4 else GOLD)
			if q.get("party",false):
				box(x+2,244,19,20,GOLD)
				txt(x+6,260,"P",15,INK)
		txt(944,362,Shop.PERSON[g.who]+("    PARTY" if g.get("party",false) else "")+("    VIP  ×2" if g.vip else " wants"),21,GOLD if g.vip else WHITE,bold,218)
		txt(944,398,Shop.NAMES[g.kind],29,COLORS[g.kind],bold,216)
		sprite(stations,g.kind,1163,332,87)
		if g.food>=0:
			var ok=s.stock[g.food]>0
			txt(944,431,Shop.FOOD[g.food]+("   +"+money(Shop.RETAIL[g.food]+(4 if s.perks[2] else 0)) if ok else "   /   Out of stock"),16,GOLD if ok else PINK)
		else:
			txt(944,431,"No snack",16,DIM)
		var good=false
		for p in s.places:
			if p.kind==g.kind and p.status=="" and p.left<=0:
				good=true
		var hints=["Click the glowing station","to seat "+Shop.PERSON[g.who]+"."]
		if not good:
			hints=["Clean, wait or build a match.", "VIP needs an exact match." if g.vip else "Or offer another free game."]
		pane(944,453,310,80,CARD,AQUA if good else GOLD)
		for i in 2:
			txt(958,485+25*i,hints[i],17,WHITE,bold,283)
	else:
		sprite(guests,1,1020,247,160)
		center(937,441,320,"Finishing sessions" if finishing else "Next guest in %ds"%ceili(s.next-s.time),22,AQUA)
		center(937,478,320,"Click red labels to clean or repair.",17,DIM,font)
		center(937,504,320,"Click idle stations for upgrades.",17,DIM,font)
	txt(944,576,"Streak  ×%d"%s.streak,17,GOLD)
	txt(1112,576,"Lost   %d"%s.walked,17,PINK)
	txt(944,608,"3+ matches earn a $5 tip each",16,DIM,font)

func toolbar():
	box(0,639,1280,81,INK)
	box(0,639,1280,2,LINE)
	for i in 6:
		var x=19+i*209
		var color=[AQUA,GOLD,LILAC,BLUE,PINK,GOLD][i]
		var key=["build","food","staff","manage","play","guide"][i]
		var name_tag=["Build","Snack bar","Staff","Manage","Play games",model.league().name][i]
		if i==5:
			key="cup"
		var over=hit(key,x,656,196,48)
		pane(x,656,196,48,color.darkened(.74) if over else CARD,color if over else LINE)
		var cx=x+30
		var cy=680
		match i:
			0:
				box(cx-11,cy-3,22,6,color)
				box(cx-3,cy-11,6,22,color)
			1:
				draw_rect(Rect2(cx+3,cy-4,11,10),color,false,3)
				box(cx-11,cy-6,18,14,color)
				box(cx-14,cy+10,26,3,color)
				for j in 2: box(cx-8+7*j,cy-13,3,5,color)
			2:
				for j in 2:
					draw_circle(Vector2(cx-6+13*j,cy-5),5,color)
					box(cx-11+13*j,cy+2,11,9,color)
			3:
				for j in 3:
					box(cx-11+j*8,cy+1-6*j,5,10+6*j,color)
			4:
				box(cx-13,cy-7,26,15,color)
				for dx in [-13,6]: box(cx+dx,cy,7,11,color)
				box(cx-11,cy-1,8,2,INK)
				box(cx-8,cy-4,2,8,INK)
				box(cx+4,cy,3,3,INK)
				box(cx+8,cy-4,3,3,INK)
			5:
				draw_rect(Rect2(cx-12,cy-9,24,10),color,false,3)
				box(cx-8,cy-12,16,16,color)
				box(cx-2,cy,4,10,color)
				box(cx-9,cy+9,18,3,color)
		txt(x+55,687,name_tag,19,WHITE,bold,134)

func overlay(title,sub,can_close=true):
	areas.clear()
	box(0,0,1280,720,Color(.025,.024,.10,.82))
	pane(120,43,1040,634,INK,LINE)
	txt(156,99,title,32,WHITE)
	txt(156,133,sub,18,DIM,font,944)
	if can_close:
		button("close",1018,68,106,42,"Back",LILAC,true,false)
	line(156,151,1125,151,LINE)

func catalog():
	var build=page=="build"
	overlay("Build a station    /    "+money(s.cash) if build else "Play the house games","Choose a machine for space %02d. Prices show the standard ticket per session."%(slot+1) if build else ("Daily prize claimed. Beat your high scores!" if s.promo else "Beat any target for +$40 and 4 fans once a day. The café clock pauses while you play."))
	for i in 9:
		var x=155+327*(i%3)
		var y=174+157*floori(i/3.)
		var can=s.cash>=Shop.COST[i] if build else i in model.kinds()
		pane(x,y,312,141,CARD,COLORS[i] if can else LINE)
		sprite(stations,i,x+7,y+18,108)
		txt(x+125,y+36,Shop.NAMES[i] if build else Shop.GAMES[i],21,COLORS[i],bold,177)
		txt(x+125,y+64,money(Shop.FARE[i])+"   /   "+str(Shop.LENGTH[i])+" sec" if build else "Best  "+str(s.best[i])+"    Goal  "+str(Arcade.GOAL[i]),15,DIM,mono,173)
		if build:
			button("buy"+str(i),x+123,y+81,170,42,"Buy  "+money(Shop.COST[i]),COLORS[i],can)
		else:
			button("demo"+str(i),x+123,y+81,170,42,"Play" if can else "Build "+Shop.NAMES[i],COLORS[i],can)

func machine_page():
	var p=s.places[slot]
	var k=p.kind
	if page=="offer":
		var g=model.guest()
		overlay("Offer a different game?",Shop.PERSON[g.who]+" asked for "+Shop.NAMES[g.kind]+".")
		sprite(team,g.who,287,216,180)
		sprite(stations,k,794,205,202)
		center(471,327,314,"to  "+Shop.NAMES[k]+"  >",26,COLORS[k])
		center(158,466,964,"VIPs only accept their first choice." if g.vip else "A substitute earns half the lower fare, breaks your streak and brings no new fans.",20,WHITE)
		button("details",258,543,355,59,"Manage station",LILAC,true,false)
		button("offer",650,543,355,59,"Offer   "+money(int(mini(Shop.FARE[g.kind],model.fee(p))*.5)),GOLD,not g.vip)
		return
	overlay(Shop.NAMES[k]+"   /   Level "+str(p.level),"Space %02d    •    Cash %s    •    Every two sessions need a clean or repair."%[slot+1,money(s.cash)])
	sprite(stations,k,205,202,323)
	txt(589,223,LEVELS[k][p.level-1],28,COLORS[k])
	txt(589,265,"Ticket   "+money(model.fee(p))+"    /    "+str(p.uses)+" sessions since upgrade",18)
	txt(589,308,("Busy for %ds"%ceili(p.left)) if p.left>0 else "Ready for the next guest",18,AQUA)
	txt(589,362,"Next    "+LEVELS[k][p.level] if p.level<3 else "Fully upgraded",20,GOLD)
	txt(589,397,"+$12 base fare and 1.5s faster per level",18,DIM,font)
	button("upgrade",589,438,442,58,"Upgrade   "+money(model.upgrade_cost(p)) if p.level<3 else "Max level",GOLD,p.left<=0 and p.level<3 and s.cash>=model.upgrade_cost(p))
	button("sell",221,559,356,54,("Confirm sale   " if ask else "Sell   ")+money(model.sell_value(p)),PINK,p.left<=0,false)
	button("demo"+str(k),589,559,442,54,"Play "+Shop.GAMES[k],AQUA)

func vendors():
	var food=page=="food"
	overlay(("Snack bar" if food else "Staff rota")+"    /    "+money(s.cash),snack_help if food else "Hire or release staff before opening. Wages are included in tonight’s "+money(model.fees())+" bill.")
	for i in 3:
		var x=155+327*i
		pane(x,180,312,443,CARD,LINE)
		if food:
			sprite(guests,0,x+79,201,154)
			center(x,393,312,Shop.FOOD[i],27,GOLD)
			center(x,434,312,str(s.stock[i])+" in stock   /   20 max",19)
			center(x,469,312,"Sell for "+money(Shop.RETAIL[i]+(4 if s.perks[2] else 0))+" each",18,AQUA,font)
			button("restock"+str(i),x+23,528,266,59,"Buy 4   "+money(Shop.WHOLE[i]),GOLD,s.stock[i]<=16 and s.cash>=Shop.WHOLE[i])
		else:
			sprite(team,[3,4,1][i],x+82,210,148)
			center(x,394,312,Shop.STAFF[i],26,LILAC)
			center(x,434,312,["Cleans stations for you","Repairs broken machines","Guests wait 6s longer"][i],18)
			center(x,469,312,money(Shop.WAGES[i])+" per day",18,GOLD,font)
			button("hire"+str(i),x+23,528,266,59,("Release" if s.team[i] else "Hire") if s.phase=="prep" else ("On duty" if s.team[i] else "Off duty"),PINK if s.team[i] else AQUA,s.phase=="prep")

func management():
	overlay("Manage    /    "+money(s.cash),"Tonight’s bills   "+money(model.fees())+"     •     Includes rent, power and wages. New prices apply to the next seated guest.")
	for i in 3:
		button("price"+str(i),158+325*i,174,311,51,["Value   −20%   /   +4s wait","Standard fare","Premium   +35%   /   −3s wait"][i],AQUA,true,i==s.price)
	for i in 5:
		var y=258+i*76
		var names=["Fiber line","Lounge lights","Cold brew bar","Flyer campaign","Annex"]
		var desc=["PC, console, racing and VR sessions finish 2s faster","All guests wait 3s longer","Every snack sells for $4 more","More arrivals today only","Two extra spaces for $15 more rent per day"]
		var cost=[180,140,220,35,320][i]
		var active=[s.perks[0],s.perks[1],s.perks[2],s.ads,s.places[8].kind!=-2][i]
		txt(168,y+19,names[i],19,WHITE)
		txt(168,y+45,desc[i],17,DIM,font)
		button(["perk0","perk1","perk2","ad","expand"][i],865,y,245,51,"Active" if active else "Buy   "+money(cost),GOLD,not active and s.cash>=cost)

func cup_page():
	var cup=model.league()
	overlay(cup.name+"    /    Day "+str(s.day+6-model.event()),"Win the City Cup, Regional Cup and Grand Finals. Your next tournament is on day "+str(s.day+6-model.event())+".")
	for i in 3:
		var x=158+i*325
		var v=[model.kinds().size(),model.pros(),s.fans][i]
		var cap=[cup.types,cup.pros,cup.fans][i]
		pane(x,185,307,176,CARD,AQUA if v>=cap else LINE)
		center(x,231,307,["Station types","Upgraded stations","Fans"][i],21)
		center(x,289,307,str(v)+" / "+str(cap),32,AQUA if v>=cap else GOLD)
		bar(x+25,321,257,float(v)/cap,AQUA)
	txt(165,412,"Qualify before opening",22,GOLD)
	txt(165,447,"Install different games, upgrade %d stations and match guests to grow your fan base."%cup.pros,19,WHITE,font)
	txt(165,498,"Win the tournament contract    /    "+money(cup.prize),22,AQUA)
	txt(165,533,"Serve at least %d and lose at most %d. Finish at $0 or more after the prize and bills."%[cup.served,cup.lost],19,WHITE,font)
	txt(165,588,"Lifetime guests   %d     /     Trophies   %d of 3     /     "%[s.total,3 if s.won else s.tier]+("Defend your title!" if s.won else "Missed your chance? Try again next week."),18,LILAC)

func bookings():
	overlay("Party bookings   /   "+money(s.cash),"Choose one before opening. At 17:00, seat all 3 VIPs within 12 seconds. You keep ticket sales even if you miss.")
	for i in 3:
		var x=155+327*i
		var c=[AQUA,GOLD,PINK][i]
		pane(x,180,312,442,CARD,c if s.booking==i else LINE)
		center(x,223,312,Shop.PARTY_NAMES[i],24,c)
		for j in 3:
			var k=Shop.PARTIES[i][j]
			sprite(stations,k,x+32,246+72*j,65)
			txt(x+114,284+72*j,Shop.NAMES[k],18)
		center(x,495,312,"Payout   +"+money(Shop.REWARD[i]),19,GOLD)
		var open_slot=s.booking==-1 and s.phase=="prep"
		var label="Book   "+money(Shop.RISK[i]) if open_slot else ("Your booking" if s.booking==i else "Closed")
		button("party"+str(i),x+22,530,268,56,label,c,open_slot and s.cash>=Shop.RISK[i])
	center(156,655,965,"Booking fees are nonrefundable. One party can fill the queue.    /    Parties hosted   "+str(s.party_success),16,DIM,font)

func report():
	overlay(model.league().name+" champions!" if s.cup_win else "Day %02d    /    Closing time"%s.day,"%d served   •   %d left   •   %d snacks sold   •   %d lifetime guests"%[s.served,s.walked,s.orders,s.total],false)
	var nums=[s.opening,s.tickets,s.sales,s.tips,s.bonus,-s.expenses,-s.bills,s.cash]
	for i in 8:
		var y=207+i*53
		var c=GOLD if i==7 else (PINK if nums[i]<0 else WHITE)
		txt(170,y,["Starting cash","Tickets","Snack sales","Tips & loyalty","Rewards","Purchases less sales","Rent, power & wages","Closing cash"][i],20,c)
		txt(485,y,money(nums[i]),21,c,mono,135,HORIZONTAL_ALIGNMENT_RIGHT)
		line(169,y+15,620,y+15,LINE,1)
	pane(670,181,448,342,CARD,LINE)
	sprite(team,5,828,198,124)
	center(684,366,420,("Cup prize  +"+money(model.league().prize) if s.cup else "Daily goal  +$60") if s.earned else "Goal missed",24,AQUA if s.earned else GOLD)
	var copy=["New fans come for variety.","Reinvest in a new station."]
	if s.walked>2:
		copy=["The line got too long.","Hire a host or lower prices."]
	if s.cash<0:
		copy=["You're in debt. Cut your staff","or sell a spare station."]
	if s.cup_win:
		copy=["All three trophies are yours!","Defend the title in endless mode."] if s.won else ["You've earned a bigger event.","Next up, the "+Shop.LEAGUES[s.tier+1].name+"!"]
	for i in 2:
		center(689,420+i*30,410,copy[i],20,WHITE,font)
	button("next",670,564,448,60,"Continue   /   Day "+str(s.day+1),AQUA)
	if s.cup_win:
		for i in 90:
			var xx=(i*217)%1280
			if xx<155 or xx>1125 or (xx>637 and xx<664):
				box(xx,int(elapsed*120+i*77)%720,6,10,COLORS[i%9])

func guide():
	overlay("How to run your café","Match guests, reinvest profits and win three tournaments. Management screens freeze time.")
	var tips=[
		["01   Open","Click Open Café. Pick a portrait, then click the matching glowing station."],
		["02   Serve","The first guest waits. Later guests leave if their patience bar runs out."],
		["03   Improvise","Offer another free station for half fare. VIP guests need an exact match."],
		["04   Maintain","Click red labels to clean or repair. Hire staff before opening to automate."],
		["05   Earn","Sell snacks on seating, get paid at checkout and earn $20 every fifth visit."],
		["06   Grow","Click idle machines to upgrade or sell. Build new types to qualify for the Cup."],
		["07   Play","Try the games yourself. Win a $40 promotion and 4 fans once per day."],
		["Controls","1–4 choose guest     Esc back / pause     M sound     F11 fullscreen"]]
	for i in tips.size():
		txt(165,201+i*59,tips[i][0],19,AQUA)
		txt(363,201+i*59,tips[i][1],18,WHITE,font,745)

func pause_page():
	overlay("Café paused","Day "+str(s.day)+"     /     Progress saves automatically. Press F11 to switch fullscreen.")
	sprite(guests,1,199,233,311)
	button("close",584,213,477,60,"Resume",AQUA)
	button("mute",584,303,477,60,"Sound   "+("Off" if muted else "On"),GOLD,true,false)
	button("reset",584,393,477,60,"Confirm new café" if ask else "Start over",PINK,true,false)
	if ask:
		center(585,501,475,"This erases the café and all high scores.",18,PINK)
	else:
		center(585,501,475,"Press Esc to resume.",18,DIM,font)

func game_view():
	var k=cabinet.k
	overlay(Shop.GAMES[k],Arcade.HELP[k])
	if page=="brief":
		sprite(stations,k,249,230,300)
		txt(650,283,"Target   "+str(Arcade.GOAL[k]),28,GOLD)
		txt(650,333,"Time   "+str(int(cabinet.remaining))+" seconds",21)
		txt(650,378,"Your best   "+str(s.best[k]),21,AQUA)
		button("start",646,446,365,62,"Start game",COLORS[k])
		return
	draw_set_transform(FIELD)
	cabinet.paint(self)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(FIELD,Vector2(880,380)),LINE,false,3)
	txt(202,612,"Score  %d  /  %d"%[cabinet.score,Arcade.GOAL[k]],21,AQUA,mono)
	txt(531,612,"Time  %ds"%ceili(cabinet.remaining),21,GOLD,mono)
	if cabinet.done or held:
		pane(320,262,640,202,INK,COLORS[k])
		var win=cabinet.score>=Arcade.GOAL[k]
		center(330,319,620,("Target beaten!" if win else "Round over") if not held else "Paused",32,COLORS[k])
		center(330,364,620,"+$40 and 4 new fans!" if cabinet.bonus else ("Best score   "+str(s.best[k]) if not held else "The café clock is paused too."),21)
		button("close",395,386,230,52,"Games",LILAC,true,false)
		button("hold" if held else "start",654,386,230,52,"Resume" if held else "Play again",AQUA)
	else:
		button("hold",868,581,210,47,"II   Pause",LILAC,true,false)

func _draw():
	areas.clear()
	box(0,0,1280,720,INK)
	room()
	header()
	desk()
	toolbar()
	match page:
		"build","play": catalog()
		"brief","round": game_view()
		"offer","machine": machine_page()
		"food","staff": vendors()
		"manage": management()
		"cup": cup_page()
		"booking": bookings()
		"pause": pause_page()
		"guide": guide()
		_:
			if s.phase=="report":
				report()
	if timeout>0:
		pane(200,90,520,51,INK,GOLD)
		center(209,122,502,toast,18,GOLD)
