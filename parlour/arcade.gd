extends RefCounted
# Every game shares an 880 x 380 cabinet and an independent clock.
const GOAL=[12,8,16,16,6,3,3,18,16]
const HELP=[
	"Click the moving bullseye before it jumps away.",
	"Press Space or click to jump the rooftop vents. Score for each one cleared.",
	"Move the ship with your mouse. Hold click or Space to fire.",
	"Use Left / Right or click a lane. Overtake the traffic without hitting it.",
	"Click two tiles to reveal a pair. Find all six matching symbols.",
	"Click toward a ball to shoot. Aim the white ball to sink all three colors.",
	"Move on the left to serve. Hit toward the right goal. Aim off-center to angle your shot.",
	"Press A S D F or click the lane as a note reaches the white stripe.",
	"Tap Left and Right or click either half to flip. Time your hits to light up the bumpers."
]
const LANES=[230,440,650]
const BUMP=[Vector2(329,120),Vector2(440,62),Vector2(551,120),Vector2(440,195)]
const POCKET=[Vector2(37,29),Vector2(440,29),Vector2(843,29),Vector2(37,351),Vector2(440,351),Vector2(843,351)]
var k
var t=0.
var remaining=25.
var score=0
var done=false
var bonus=false
var pos=Vector2(440,190)
var v=Vector2.ZERO
var foe=Vector2(770,190)
var puck=Vector2(440,190)
var last=0.
var next=0.
var items=[]
var shots=[]
var lane=1
var chosen=-1
var pick2=-1
var matched=[]
var hit=0.
var keys={}
var pointer=Vector2(440,190)
var signal_hz=0
var traffic=0
var served=false
var flips=[-1.,-1.]
var trail=[]

func _init(kind):
	k=kind
	match k:
		0: jump_target()
		1: pos=Vector2(125,288)
		4:
			items=[0,0,1,1,2,2,3,3,4,4,5,5]
			items.shuffle()
			remaining=40.
		5:
			remaining=55.
			for pt in [Vector2(200,190),Vector2(455,190),Vector2(615,97),Vector2(615,275)]:
				items.append({"p":pt,"v":Vector2.ZERO,"out":false})
		6:
			pos=Vector2(120,190)
			v=Vector2(-320,70)
		8: launch()

func launch():
	pos=Vector2(596,235)
	v=Vector2(-randf_range(110,280),-610)

func jump_target():
	pos=Vector2(randf_range(60,820),randf_range(50,330))
	v=Vector2.from_angle(randf()*TAU)*80.
	next=t+1.1

func point(n=1):
	score+=n
	signal_hz=840
	hit=.12

func fault():
	score=maxi(0,score-1)
	signal_hz=125
	hit=.2

func card(i):
	return Rect2(118+(i%4)*164,20+floori(i/4.)*116,150,107)

func still():
	return items.all(func(b):return b.v.length()<4.)

func press(key,down):
	if done:
		return
	keys[key]=down
	if not down:
		return
	var click=key==MOUSE_BUTTON_LEFT
	match k:
		8:
			if key==KEY_LEFT or (click and pointer.x<440):
				flips[0]=t+.18
			if key==KEY_RIGHT or (click and pointer.x>=440):
				flips[1]=t+.18
		0:
			if click and pos.distance_to(pointer)<32:
				point()
				jump_target()
		1:
			if (click or key==KEY_SPACE) and pos.y>=288:
				v.y=-590
		3:
			if click:
				lane=clampi(roundi((pointer.x-230)/210.),0,2)
			elif key==KEY_LEFT or key==KEY_A:
				lane=maxi(0,lane-1)
			elif key==KEY_RIGHT or key==KEY_D:
				lane=mini(2,lane+1)
		4:
			if not click or pick2!=-1:
				return
			for i in 12:
				if card(i).has_point(pointer) and i!=chosen and not i in matched:
					if chosen<0:
						chosen=i
					elif items[i]==items[chosen]:
						matched.append_array([i,chosen])
						point()
						chosen=-1
						done=score==6
					else:
						pick2=i
						next=t+.65
		5:
			if click and still():
				items[0].v=(pointer-items[0].p).normalized()*900.
		7:
			var l=floori((pointer.x-160)/140) if click else [KEY_A,KEY_S,KEY_D,KEY_F].find(key)
			if l<0 or l>=4:
				return
			for a in items:
				if a.x==l and absf(a.y-302)<41:
					point()
					items.erase(a)
					return
			fault()

func tick(dt):
	if done:
		return
	if k==6 and not served:
		served=pointer.x>0 and pointer.x<405 and pointer.y>0 and pointer.y<380
		if not served:
			return
	remaining=maxf(remaining-dt,0.)
	done=remaining<=0
	t+=dt
	hit=maxf(0.,hit-dt)
	if k in [6,8]:
		trail.append(pos if k==8 else puck)
		if trail.size()>10:
			trail.pop_front()
	match k:
		0:
			pos+=v*dt
			if t>=next or pos.x<30 or pos.x>850 or pos.y<30 or pos.y>350:
				jump_target()
		1:
			v.y+=1680*dt
			pos.y=minf(288,pos.y+v.y*dt)
			if t>=next:
				items.append(Vector2(900,randf_range(32,68)))
				next=t+randf_range(1.1,1.8)
			for i in range(items.size()-1,-1,-1):
				items[i].x-=dt*(330+6*t)
				if absf(items[i].x-125)<32 and pos.y>288-items[i].y:
					fault()
					items.remove_at(i)
				elif items[i].x<86:
					items.remove_at(i)
					point()
		2:
			pos=Vector2(clampf(pointer.x,22,858),346)
			if t>=next:
				items.append(Vector2(randf_range(36,844),-12))
				next=t+.66
			if (keys.get(KEY_SPACE,false) or keys.get(MOUSE_BUTTON_LEFT,false)) and t>=last:
				shots.append(pos)
				last=t+.14
			for i in range(shots.size()-1,-1,-1):
				shots[i].y-=dt*590
				if shots[i].y<0:
					shots.remove_at(i)
			for i in range(items.size()-1,-1,-1):
				items[i].y+=dt*(97+2*t)
				if items[i].y>353:
					items.remove_at(i)
					continue
				for j in shots.size():
					if shots[j].distance_to(items[i])<25:
						point()
						items.remove_at(i)
						shots.remove_at(j)
						break
		3,7:
			if t>=next:
				var x=lane if k==3 and traffic%3==0 else randi_range(0,2 if k==3 else 3)
				items.append(Vector2(x,-15))
				traffic+=1
				next=t+(maxf(.56,1.1-t*.022) if k==3 else .59)
			for i in range(items.size()-1,-1,-1):
				items[i].y+=dt*(220+t*7 if k==3 else 245)
				if k==3 and int(items[i].x)==lane and absf(items[i].y-298)<61:
					fault()
					items.remove_at(i)
				elif items[i].y>360:
					items.remove_at(i)
					if k==3:
						point()
		4:
			if pick2!=-1 and t>=next:
				chosen=-1
				pick2=-1
		5:
			for _n in 4:
				billiards(dt/4)
		6:
			for _n in 3:
				hockey(dt/3)
		8:
			for _n in 3:
				pinball(dt/3)

func billiards(dt):
	for i in 4:
		var b=items[i]
		if b.out:
			continue
		b.p+=b.v*dt
		b.v=b.v.move_toward(Vector2.ZERO,300.*dt)
		for hole in POCKET:
			if b.p.distance_to(hole)<32:
				b.v=Vector2.ZERO
				if i==0:
					b.p=Vector2(200,190)
				else:
					b.out=true
					point()
					done=score==3
				return
		if b.p.x<51 or b.p.x>829:
			b.v.x*=-.92
		if b.p.y<43 or b.p.y>337:
			b.v.y*=-.92
		b.p=b.p.clamp(Vector2(51,43),Vector2(829,337))
		for j in range(i):
			var a=items[j]
			if a.out or a.p.distance_to(b.p)>32:
				continue
			var n=(a.p-b.p).normalized()
			var force=maxf(0.,(b.v-a.v).dot(n))
			a.v+=n*force
			b.v-=n*force
			a.p=b.p+n*32.

func hockey(dt):
	pos=pos.move_toward(pointer.clamp(Vector2(40,40),Vector2(408,340)),1000*dt)
	# The keeper patrols until the puck enters its half, then commits to the block.
	var guarding=clampf(puck.y,100,280) if v.x>0 and puck.x>530 else 190.+sin(t*3.5)*56.
	foe.y=move_toward(foe.y,guarding,92*dt)
	puck+=v*dt
	for m in [pos,foe]:
		if puck.distance_to(m)<48:
			var n=(puck-m).normalized()
			puck=m+n*48.1
			if m==pos and n.x>=0:
				v=Vector2(1,n.y*.85).normalized()*660
				signal_hz=480
			else:
				v=Vector2(-1,n.y*.5).normalized()*525
	if puck.y<24 or puck.y>356:
		v.y*=-1
		puck.y=clampf(puck.y,24,356)
	if puck.x<24 or puck.x>856:
		if absf(puck.y-190)<90:
			if puck.x>440:
				point()
			else:
				signal_hz=125
			puck=Vector2(440,190)
			v=Vector2(-320,randf_range(-140,140))
			trail.clear()
		else:
			v.x*=-1
			puck.x=clampf(puck.x,24,856)
	if absf(v.x)<120:
		v.x=120 if v.x>=0 else -120

func flipping(i):
	return flips[i]>t

func ends(i):
	return Vector2(418 if i==0 else 462,260 if flipping(i) else 349)

func pinball(dt):
	v.y+=690*dt
	pos+=v*dt
	if pos.x<250 or pos.x>630:
		pos.x=clampf(pos.x,250,630)
		v.x*=-1
	if pos.y<18:
		pos.y=18
		v.y=absf(v.y)
	for b in BUMP:
		var n=(pos-b).normalized()
		if pos.distance_to(b)<38 and v.dot(n)<0:
			v=v.bounce(n).normalized()*460.
			pos=b+n*38.
			point()
	for i in 2:
		var start=Vector2(270 if i==0 else 610,300)
		var near=Geometry2D.get_closest_point_to_segment(pos,start,ends(i))
		if v.y>0 and (pos.distance_to(near)<18 or (flipping(i) and absf(pos.x-start.x)<145 and pos.y>=270 and pos.y<342)):
			if flipping(i):
				v=Vector2(randf_range(90,350)*(1 if i==0 else -1),-600)
			else:
				v=Vector2(165 if i==0 else -165,-90)
	if pos.y>=380:
		fault()
		launch()

func car(u,x,y,c):
	for dx in [-27,18]:
		for dy in [-26,12]:
			u.box(x+dx,y+dy,10,18,u.INK)
	u.box(x-21,y-33,42,66,c)
	u.box(x-16,y-20,32,17,u.INK)
	u.box(x-16,y+12,32,12,u.INK)
	for dx in [-18,8]:
		u.box(x+dx,y-32,10,5,u.WHITE)

func paint(u):
	u.box(0,0,880,380,u.INK)
	for i in 70:
		u.box(i*39%876,int(i*i*17+t*38)%378,2,2,u.LINE)
	var colors=[u.AQUA,u.GOLD,u.PINK,u.LILAC,u.BLUE,u.WHITE]
	match k:
		0:
			for r in [52,44,38]:
				u.draw_circle(pos,r,Color(u.PINK,.09))
			for i in 4:
				u.draw_circle(pos,32-i*8,u.PINK if i%2==0 else u.WHITE)
		1:
			for i in 18:
				var h=(i*31)%145+50
				u.box(i*50,310-h,45,h,u.CARD)
				for j in 4:
					u.box(i*50+10,324-h+j*12,6,6,u.LINE)
			u.box(0,310,880,70,u.LINE)
			u.box(0,310,880,5,u.AQUA)
			u.box(106,pos.y-20,38,42,u.GOLD)
			u.box(120,pos.y-11,26,12,u.INK)
			u.box(134,pos.y-9,8,8,u.AQUA)
			for a in items:
				u.box(a.x-15,310-a.y,30,a.y,u.PINK)
		2:
			for a in items:
				u.box(a.x-21,a.y-12,42,24,u.PINK)
				u.box(a.x-14,a.y-18,28,9,u.PINK)
				for j in [-12,5]:
					u.box(a.x+j,a.y-7,7,9,u.INK)
					u.box(a.x+j,a.y+12,7,6,u.LILAC)
			for a in shots:
				u.box(a.x-2,a.y,4,14,u.GOLD)
			u.draw_colored_polygon(PackedVector2Array([pos+Vector2(-23,16),pos+Vector2(0,-28),pos+Vector2(23,16),pos]),u.AQUA)
		3:
			u.box(125,0,630,380,u.CARD)
			for x in [125,335,545,755]:
				for i in 8:
					u.box(x-3,int(i*46+t*350)%360,6,20,u.LINE if x in [335,545] else u.PINK)
			car(u,LANES[lane],298,u.AQUA)
			for a in items:
				car(u,LANES[int(a.x)],clampf(a.y,34,345),u.GOLD)
		4:
			for i in 12:
				var r=card(i)
				var show=i in matched or i==chosen or i==pick2
				u.draw_rect(r,colors[items[i]] if show else u.LINE)
				u.center(r.position.x,r.position.y+68,150,str(items[i]+1) if show else "?",44,u.INK if show else u.WHITE)
		5:
			u.box(16,8,848,364,Color("754235"))
			u.box(36,28,808,324,Color("14785c"))
			for h in POCKET:
				u.draw_circle(h,24,u.INK)
			if still():
				var end=items[0].p.direction_to(pointer)*175+items[0].p
				u.draw_dashed_line(items[0].p,end.clamp(Vector2.ZERO,Vector2(880,380)),u.WHITE,2)
			for i in 4:
				if not items[i].out:
					u.draw_circle(items[i].p,16,[u.WHITE,u.PINK,u.GOLD,u.BLUE][i])
					u.draw_circle(items[i].p-Vector2(5,5),4,u.WHITE)
		6:
			u.draw_rect(Rect2(8,8,864,364),u.LINE,false,6)
			u.line(440,10,440,370,u.LINE,4)
			u.draw_arc(Vector2(440,190),85,0,TAU,60,u.LINE,4)
			u.box(4,100,10,180,u.AQUA)
			u.box(866,100,10,180,u.PINK)
			for i in trail.size():
				u.draw_circle(trail[i],i*.8+1,Color(u.AQUA,.04*i))
			for a in [pos,foe]:
				u.draw_circle(a,32,u.AQUA if a==pos else u.PINK)
				u.draw_circle(a,21,u.INK)
			u.draw_circle(puck,16,u.WHITE)
			if not served:
				u.center(0,116,880,"Move the mouse onto the left half to serve",22,u.WHITE)
		7:
			for i in 4:
				u.box(160+i*140,0,134,370,u.CARD)
				u.center(160+i*140,364,134,"ASDF"[i],28,colors[i])
			u.box(160,299,554,6,u.WHITE)
			for a in items:
				u.box(170+140*a.x,clampf(a.y-10,0,355),114,20,colors[int(a.x)])
		8:
			u.box(236,6,408,370,u.CARD)
			for x in [237,638]:
				u.box(x,6,5,370,u.LILAC)
			for b in BUMP:
				u.draw_circle(b,28,u.GOLD if hit>0 else u.PINK)
				u.draw_circle(b,19,u.INK)
				u.draw_circle(b,12,u.GOLD)
			for i in 2:
				u.draw_line(Vector2(270 if i==0 else 610,300),ends(i),u.AQUA,15)
			for i in trail.size():
				u.draw_circle(trail[i],i*.8+1,Color(u.AQUA,.04*i))
			u.draw_circle(pos,10,u.WHITE)
