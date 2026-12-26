extends "res://circuit_canvas.gd"

signal finished(id: int, score: int)
signal controls_changed

const Race := preload("res://overdrive.gd")
const Rig := preload("res://overdrive_rig.gd")
const WINDOW := Rect2(326,159,628,362)
const KEYS := ["cpu_push","gpu_push","chill","launch"]
const TONES := [CYAN,GREEN,VIOLET,AMBER,BLUE]
const PIN_LABELS := ["CPU DIE","GPU","RAM","POWER IN","COOLING"]
const LESSONS := [
	"The CPU simulates the world. If its frame time is longer, a faster GPU alone won’t raise FPS.",
	"The GPU draws the scene. More pixels, reflections and lighting can make it the slower part.",
	"RAM keeps game data close. Going over capacity adds storage waits to each frame.",
	"The PSU supplies power. More watts let you run upgrades safely without adding speed on their own.",
	"Cooling slows the rise in heat. Save your two fan bursts for when you need them most."
]
const PART_TIPS := [
	"Shorter CPU time helps physics, AI and crowds. Adds 32 W.",
	"Shorter GPU time helps lighting and pixels. Adds 42 W.",
	"Each missing GB adds 0.65 ms of storage waits. Adds 5 W per upgrade.",
	"A larger supply gives 80 W of headroom per tier. It cannot raise FPS.",
	"Each tier removes another 1.8 heat points per second."
]
const TIPS := {
	"od_prev":"Previous stage", "od_next":"Clear this stage to advance.",
	"cpu_push":"1  /  Toggle CPU boost. +40% processing for 48 W. Only one boost can run.",
	"gpu_push":"2  /  Toggle GPU boost. +40% rendering for 62 W. Only one boost can run.",
	"chill":"3  /  Remove 6 heat per second for 4 seconds. Two uses, 10 seconds apart.",
	"launch":"Start a 30 second test. You can stop to refit for free."
}
var areas := {"od_prev":Rect2(24,89,38,60), "od_next":Rect2(284,89,38,60)}
var race := Race.new()
var display: SubViewport
var rig: Node3D
var initialized := false
var prize := 0
var flash := 0.0
var highlight := -1
var finish_time := 0.0

func _init() -> void:
	for i in 5:
		areas["sub%d"%i] = Rect2(216,225+i*58,39,38)
		areas["add%d"%i] = Rect2(265,225+i*58,39,38)
	for i in 4:
		areas[KEYS[i]] = Rect2(24+i*311,588,299,110)

func open() -> void:
	if not initialized:
		race.select(Race.unlocked(telemetry))
		initialized = true
		if DisplayServer.get_name() != "headless":
			display = SubViewport.new()
			display.size = Vector2i(WINDOW.size*2)
			display.msaa_3d = Viewport.MSAA_2X
			display.transparent_bg = true
			display.own_world_3d = true
			add_child(display)
			rig = Rig.new()
			display.add_child(rig)
			rig.update_rig(race.parts,race.heat,false,Vector2.ZERO,0.0)
	show()
	if display:
		display.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	queue_redraw()

func close() -> void:
	hide()
	if display:
		display.render_target_update_mode = SubViewport.UPDATE_DISABLED

func can_act(key: String) -> bool:
	if key.begins_with("add") or key.begins_with("sub"):
		var i := int(key.right(1))
		if race.running or not race.reason.is_empty():
			return false
		if key.begins_with("add"):
			return race.parts[i] < 2 and race.left() >= Race.COST[i]
		return race.parts[i] > 0
	match key:
		"od_prev":
			return not race.running and race.stage > 0
		"od_next":
			return not race.running and race.stage < Race.unlocked(telemetry)
		"chill":
			return race.running and race.charges > 0 and race.cooldown == 0
		"cpu_push","gpu_push":
			return race.reason.is_empty()
	return true

func tip(key: String) -> String:
	if key.begins_with("sub") or key.begins_with("add"):
		return PART_TIPS[int(key.right(1))]
	if key == "od_next" and can_act(key):
		return "Next stage"
	if key == "launch" and (race.running or not race.reason.is_empty()):
		return "Keep this build and return to setup."
	return TIPS.get(key,"")

func act(key: String) -> void:
	if not can_act(key):
		return
	match key:
		"od_prev","od_next":
			race.select(race.stage + (1 if key == "od_next" else -1))
		"launch":
			if race.running or not race.reason.is_empty():
				race.edit()
			else:
				race.start()
		"cpu_push","gpu_push":
			var mode := 1 if key == "cpu_push" else 2
			race.focus = 0 if mode == race.focus else mode
		"chill":
			race.pulse()
			flash = 0.42
		_:
			race.fit(int(key.right(1)),1 if key.begins_with("add") else -1)
	prize = 0
	controls_changed.emit()
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and event.keycode in [KEY_1,KEY_2,KEY_3]:
		act(KEYS[event.keycode-KEY_1])
		get_viewport().set_input_as_handled()

func tick(delta: float) -> void:
	var ready := can_act("chill")
	var was_running := race.running
	race.advance(delta)
	if was_running and not race.running:
		finish_time = 0.0
		if race.score >= 100:
			var old := int(telemetry.get(Race.RECORDS[race.stage],0))
			prize = maxi(0,Race.medal(race.score)-Race.medal(old))*50*(race.stage+1)
			finished.emit(race.stage,race.score)
		controls_changed.emit()
	elif ready != can_act("chill"):
		controls_changed.emit()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	super(delta)
	tick(delta)
	flash = maxf(0.0, flash-delta)
	if not race.reason.is_empty():
		finish_time = minf(2.0,finish_time+delta)
	highlight = -1
	if rig:
		var mouse := get_local_mouse_position()
		var offset := (mouse-WINDOW.get_center())/(WINDOW.size*0.5) if WINDOW.has_point(mouse) else Vector2.ZERO
		rig.update_rig(race.parts,race.heat,race.cool_ticks>0,offset,delta,race.focus)
		if not race.running and race.reason.is_empty():
			var closest := 50.0
			for i in 5:
				if Rect2(25,215+i*58,295,58).has_point(mouse):
					highlight = i
					break
				var distance := mouse.distance_to(_pin(i))
				if distance < closest:
					closest = distance
					highlight = i

func _meter(x: float,y: float,w: float,fraction: float,tone: Color) -> void:
	draw_rect(Rect2(x,y,w,6),EDGE)
	draw_rect(Rect2(x,y,w*clampf(fraction,0,1),6),tone)

func _stage() -> void:
	var stage: Dictionary = Race.STAGES[race.stage]
	for key in ["od_prev","od_next"]:
		var rect: Rect2 = areas[key]
		var center := rect.get_center()
		var dx := -4 if key == "od_prev" else 4
		var tone := CYAN if can_act(key) else EDGE
		_box(rect,PANEL,tone,6)
		for s in [-1,1]:
			_line(center.x+dx,center.y,center.x-dx,center.y+s*8,tone,2)
	_text(173,106,"STAGE  %02d  /  05" % (race.stage+1),14,AMBER,1,true)
	_text(173,136,stage.name,24,INK,1)
	for i in 3:
		var x := 337+i*206
		var current := i==race.wave
		var goal: Array = stage.waves[i]
		var tone := CYAN if current else MUTED
		var label := "%d FPS   %d GB" % [goal[4], goal[3]]
		if i < race.waves.size():
			tone = GREEN if race.waves[i]>=100 else RED
			label = "%d%%  /  %d FPS" % [race.waves[i],goal[4]]
		_box(Rect2(x,88,194,62),Color("102932") if current else PANEL, tone if current else EDGE,6)
		_text(x+12,111,"%02d" % (i+1),15,tone,0,true)
		_text(x+42,111,str(goal[0]).to_upper(),16,INK if current else MUTED)
		_text(x+12,135,label,15,tone,0,true)
		if current:
			_meter(x+4,145,186,race.ticks/100.0,tone)
		var spike: Dictionary = Race.SURGES.get(race.stage,{}).get(i,{})
		if not spike.is_empty() and i>=race.waves.size():
			var start: float = x+4+1.86*spike.at
			draw_rect(Rect2(start,142,1.86*Race.SURGE_TICKS,3),AMBER)
	var best := int(telemetry.get(Race.RECORDS[race.stage],0))
	_box(Rect2(958,88,298,62),PANEL,EDGE)
	_text(975,112,"PERSONAL BEST",14,MUTED)
	_text(975,136,"%d%%" % best if best else "UNRANKED",18,INK)
	for i in 3:
		var x := 1151+i*33
		var tone := [Color("d58a5b"),Color("b2d6e4"),AMBER][i] as Color
		var p := PackedVector2Array([Vector2(x,106),Vector2(x+10,119),Vector2(x,132),Vector2(x-10,119),Vector2(x,106)])
		if Race.medal(best)>i:
			draw_colored_polygon(p,tone)
			_glow(Vector2(x,119),3,tone)
		draw_polyline(p,tone,1.7,true)

func _build_panel() -> void:
	_box(Rect2(24,166,298,350),PANEL,EDGE)
	_text(42,196,"POINTS LEFT",16,INK)
	_text(304,196,"%d / %d" % [race.left(),Race.STAGES[race.stage].budget],20,AMBER,2,true)
	_line(42,211,304,211,EDGE)
	var units := ["T%d" % (race.parts[0]+1), "T%d" % (race.parts[1]+1),
		"%d GB" % (8+race.parts[2]*8), "%d W" % (300+race.parts[3]*80), "T%d" % (race.parts[4]+1)]
	for i in 5:
		var y := 244+i*58
		var tone: Color = TONES[i]
		_text(42,y-3,Race.PARTS[i],17,tone)
		_text(199,y-3,units[i],16,INK,2,true)
		for j in 3:
			draw_rect(Rect2(42+j*19,y+10,16,6),tone if j<=race.parts[i] else EDGE)
		_text(199,y+17,"%d PTS" % Race.COST[i],13,MUTED,2,true)
		for action in ["add","sub"]:
			var key: String = action+str(i)
			var rect: Rect2 = areas[key]
			var active := can_act(key)
			var ink := tone if active else Color("425966")
			_box(rect,Color(tone,0.09) if active else BASE,Color(tone,0.42) if active else EDGE,6)
			var x := rect.get_center().x
			_line(x-7,y,x+7,y,ink,2)
			if action=="add":
				_line(x,y-7,x,y+7,ink,2)

func _sensors(d: Dictionary) -> void:
	var target := race.target()
	var current: float = race.frames*10/race.ticks if race.ticks else d.fps
	var hot := race.heat>72
	var danger: bool = d.watts>d.cap
	_box(Rect2(958,166,298,350), PANEL,EDGE)
	var done := not race.reason.is_empty()
	var value: float = current if done else d.fps
	_text(975,195,"WAVE AVG" if done else "LIVE FPS" if race.running else "TEST FPS",15,MUTED)
	_text(1239,195,"GOAL  %d" % target,16,CYAN,2,true)
	_text(975,238,"%.1f" % value,39,GREEN if value>=target else AMBER,0,true)
	_text(1239,234,"FPS" if done else "AVG %.1f" % current if race.running else "PREVIEW",16,MUTED,2,true)
	_meter(975,249,264,current/target,GREEN if current>=target else AMBER)
	for i in 3:
		var y := 282 + 26*i
		_text(975,y,["CPU time","GPU time","RAM wait"][i],16,INK)
		var amount: float = [d.cpu,d.gpu,d.stall][i]
		_text(1239,y,"%.1f ms"%amount,17,RED if i==2 and amount>0 else TONES[i],2,true)
	_line(975,347,1239,347,EDGE)
	var power_tone := RED if danger else AMBER
	_text(975,373,"POWER",15,power_tone)
	_text(1239,373,"%d / %d W"%[d.watts,d.cap],17,power_tone,2,true)
	_meter(975,386,264,float(d.watts)/d.cap,power_tone)
	var tone := RED if hot else CYAN
	_text(975,423,"HEAT",15,tone)
	_text(1239,423,"%d%%  %+.1f/s" % [floori(race.heat),d.rise],17,tone,2,true)
	_meter(975,435,264,race.heat/100.0,tone)
	_line(1165,431,1165,446,AMBER,2)
	_text(975,467,"THROTTLE AT 72%",13,MUTED)
	_text(1239,467,"TRIP AT 100%",13,MUTED,2)
	var status := "FANS  /  NORMAL"
	if race.cool_ticks>0:
		status = "FAN BURST  /  %.1f s" % (race.cool_ticks/10.0)
	if hot:
		status = "THROTTLED  /  -30%"
	if danger:
		status = "TRIP IN %.1f s" % (2-race.overload/10.0) if race.running else "OVER CAPACITY"
	if done:
		status = "END OF RUN"
	_text(1107,499,status,17,MUTED if done else RED if danger or hot else GREEN,1,true)

func _pin(id: int) -> Vector2:
	return WINDOW.position + rig.pin(id)*WINDOW.size

func _callout(id: int, label: String, tone: Color) -> void:
	var point := _pin(id)
	var left := id in [0,1,3]
	var x := 337 if left else 837
	var y := clampf(point.y-51 if id==1 else point.y,225,443)
	var edge := Vector2(x+102 if left else x,y)
	draw_line(edge,point,tone,1.5,true)
	draw_arc(point,12+2*sin(phase*5),0,TAU,40,tone,2,true)
	_glow(point,3,tone)
	_box(Rect2(x,y-15,102,30),BASE,tone,4)
	_text(x+51,y+5,label,14,tone,1,true)

func _result() -> void:
	var rank := Race.medal(race.score)
	var tone: Color = [RED,Color("ec9861"),Color("c0e3ff"),AMBER][rank]
	var p := WINDOW.get_center()
	var progress := minf(1,finish_time*1.5)
	if rank>0:
		for i in 38:
			var dir := Vector2.from_angle(i*TAU/38.0)
			var start := p+dir*(50+progress*(80+i%6*13))
			draw_line(start,start+dir*11,Color(tone,1-progress),2,true)
	draw_circle(p,62,Color(BASE,0.95),true,-1,true)
	draw_arc(p,59,0,TAU,72,tone,2.5,true)
	draw_arc(p,54,0,TAU,72,Color(tone,0.4),1,true)
	_text(p.x,p.y-7,["FAILED","BRONZE","SILVER","GOLD"][rank],17,tone,1)
	_text(p.x,p.y+24,"%d%%"%race.score if race.score else "TRIP",25,INK,1,true)

func _board_view(d: Dictionary) -> void:
	for side in [-1,1]:
		for i in 6:
			var x: int = 640+side*310
			var y := 251+i*36
			var line := PackedVector2Array([Vector2(x,y),Vector2(x-side*52,y),
				Vector2(x-side*86,y+(i-2.5)*17),Vector2(640,y+(i-2.5)*17)])
			var c := CYAN if side<0 else GREEN
			draw_polyline(line,Color(c,0.25),1.4,true)
			_glow(Vector2(x-side*fmod(phase*(55+d.fps*0.25)+i*19,52),y),2.2,c)
	for i in 12:
		draw_circle(WINDOW.get_center(),252.0-14*i,Color(CYAN,0.009),true,-1,true)
	if display:
		draw_texture_rect(display.get_texture(),WINDOW,false)
		if highlight>=0:
			_callout(highlight,PIN_LABELS[highlight],TONES[highlight])
		elif race.running:
			var slow := 0 if d.cpu>=d.gpu else 1
			_callout(slow, "CPU LOAD" if slow==0 else "GPU LOAD",TONES[slow])
	if flash > 0 and race.running:
		draw_arc(WINDOW.get_center(),130.0+(0.42-flash)*300.0,0,TAU,90,Color(CYAN,flash),3,true)
	var status := "RIG PREVIEW"
	var tone := CYAN
	if race.running:
		status = "WAVE %d    %.1f s" % [race.wave+1,10-race.ticks/10.0]
		tone = AMBER if race.ticks>=80 else CYAN
	elif not race.reason.is_empty():
		status = race.reason
		tone = GREEN if race.score>=100 else RED
	_box(Rect2(771,169,170,32),Color("091821"),Color(tone,0.5),5)
	_text(856,191,status,16,tone,1,true)
	var message := "3 WAVES  /  10 s EACH"
	if race.running:
		message = "WAVE AVG   %.1f / %d" % [race.frames*10/race.ticks if race.ticks else d.fps,race.target()]
		var spike := race.surge()
		if not spike.is_empty() and race.ticks>=spike.at-20 and race.ticks<spike.at+Race.SURGE_TICKS:
			tone = AMBER
			var time: float = (spike.at-race.ticks)/10.0
			message = "%s IN %.1fs" % [spike.name,time] if time>0 else "%s  /  %.1fs" % [spike.name,time+4]
	if not race.reason.is_empty():
		_result()
		message = "%d%%  /  +%d CR" % [race.score,prize] if race.score>=100 else "REFIT TO RETRY"
	_box(Rect2(337,479,221,35),Color("091821"),Color(tone,0.55),5)
	_text(447,502,message,16,tone,1,true)

func _prompt(d: Dictionary) -> void:
	var tone := CYAN
	var title := "BUILD & RACE"
	var text := "Spend points with +. Boost the slower part. Match the FPS goal on average in every wave."
	if not race.reason.is_empty():
		title = "STAGE CLEAR" if race.score>=100 else "RUN FAILED"
		if race.score>=100 and race.stage == 4:
			title = "SERIES CLEAR"
		tone = GREEN if race.score>=100 else RED
		text = race.advice
		if race.score>=106 and race.stage==4:
			var medals := 0
			for key in Race.RECORDS:
				medals += Race.medal(int(telemetry.get(key,0)))
			if medals==15:
				text = "15 / 15 medals earned. You mastered every workload. Replay a stage to raise your personal best."
	elif d.watts>d.cap:
		title = "OVERLOAD"
		tone = RED
		text = "Power exceeds the PSU rating. Increase capacity or switch off boost before the 2s trip."
	elif race.running:
		if race.in_surge():
			var spike := race.surge()
			var name_text := str(spike.name).capitalize()
			var on_target := race.focus == (1 if spike.cpu > spike.gpu else 2)
			title = "ON TARGET" if on_target else "LOAD SHIFT"
			tone = GREEN if on_target else AMBER
			if on_target:
				text = "Boost active for %s. Watch the timer and switch back when the load returns." % name_text.to_lower()
			else:
				text = "%s changed the workload. Check the frame times and switch boost until the timer ends." % name_text
		elif race.heat>65 and d.rise>0:
			title = "HEAT RISING"
			tone = AMBER
			text = "Burst the fans or switch off boost. Above 72% heat you lose 30% of your frame rate."
		elif d.stall>0:
			title = "MEMORY FULL"
			tone = VIOLET
			text = "A shortage of RAM is adding %.1f ms of waiting to every frame." % d.stall
		else:
			title = "ON PACE" if d.fps >= race.target() else "BEHIND PACE"
			tone = GREEN if d.fps >= race.target() else AMBER
			text = "Compare CPU and GPU times. Boost the slower part and adjust as the workload changes."
	elif highlight>=0:
		title = PIN_LABELS[highlight]
		tone = TONES[highlight]
		text = LESSONS[highlight]
	elif race.stage>=2:
		title = "LOAD SHIFTS"
		tone = AMBER
		text = "Orange marks show four-second changes in workload. Watch the countdown and time your boost."
	elif race.stage>0:
		title = "NEW BUILD"
		text = "Check all three RAM targets. Leave power for boost and keep heat below 72%."
	_box(Rect2(24,532,1232,42),Color("0c1e27"),Color(tone,0.4),6)
	_text(42,559,title,16,tone)
	_line(198,542,198,564,EDGE)
	_text(217,559,text,17,INK)

func _actions() -> void:
	var label := "START RUN"
	if race.running:
		label = "ABORT RUN"
	elif not race.reason.is_empty():
		label = "REFIT RIG"
	var burst := "%d LEFT" % race.charges
	if race.cooldown>0 and race.charges>0:
		burst = "%.1fs" % (race.cooldown/10.0)
	var names := ["CPU BOOST","GPU BOOST","FAN BURST",label]
	var values := ["+40%   +48 W","+40%   +62 W","−6%/s   4s","3 × 10s"]
	var buttons := ["ON" if race.focus==1 else "OFF","ON" if race.focus==2 else "OFF",burst,"GO"]
	for i in 4:
		var rect: Rect2 = areas[KEYS[i]]
		var x := rect.position.x
		var selected := race.focus==i+1 or (i==2 and race.cool_ticks>0)
		var tone: Color = [CYAN,GREEN,BLUE,RED if race.running else GREEN][i]
		var active := can_act(KEYS[i])
		_box(rect,Color("113436") if selected else PANEL,tone if selected or i==3 else EDGE)
		if i<3:
			_box(Rect2(x+16,604,26,26),BASE,Color(tone,0.5),4)
			_text(x+29,623,str(i+1),16,tone,1,true)
			_text(x+54,623,names[i],18,INK)
			_text(x+16,670,values[i],17,MUTED,0,true)
			var color := tone if selected or (i==2 and active) else Color("19313a")
			_box(Rect2(x+182,645,101,38),color,tone if active or selected else EDGE,6)
			_text(x+232,670,buttons[i],17,BASE if color==tone else INK if active else MUTED,1,true)
		else:
			var reward := 150*(race.stage+1)
			_text(x+149,618,"GOLD  ·  %d CR TOTAL"%reward,15,AMBER,1)
			_box(Rect2(x+16,633,267,49),tone,tone,6)
			_text(x+150,665,names[i],21,BASE,1)

func _draw() -> void:
	var d := race.readings()
	_stage()
	_build_panel()
	_board_view(d)
	_sensors(d)
	_prompt(d)
	_actions()
