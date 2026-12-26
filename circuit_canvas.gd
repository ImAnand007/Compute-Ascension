extends Control

# Coordinates are shared between the full-screen lab and the monitor SubViewport.
const Model := preload("res://circuit_model.gd")
const BLUE := Color("61b0ff")
const CYAN := Color("56e6ef")
const GREEN := Color("54e8a0")
const AMBER := Color("ffbf62")
const RED := Color("ff6575")
const VIOLET := Color("b197ff")
const MUTED := Color("8ba6b1")
const INK := Color("eaf6fa")
const EDGE := Color("263e48")
const PANEL := Color("0c1921")
const BASE := Color("060e14")
const HUES := [GREEN, CYAN, VIOLET, AMBER, Color("78e2ff")]
const MODULES := [Rect2(24,90,232,151), Rect2(24,253,232,151), Rect2(24,416,232,151),
	Rect2(1024,90,232,314), Rect2(1024,416,232,151)]
const FAN := Rect2(1040,348,200,40)
var telemetry := Model.initial_state()
var phase := 0.0
var flow := 0.0
var redraw_time := 0.0
var fan_angle := 0.0
var heading := SystemFont.new()
var mono := SystemFont.new()
var styles := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.font_names = PackedStringArray(["Bahnschrift","Segoe UI","DejaVu Sans"])
	heading.font_weight = 650
	mono.font_names = PackedStringArray(["Consolas","DejaVu Sans Mono","monospace"])
	mono.font_weight = 600
	resized.connect(queue_redraw)

func set_telemetry(data: Dictionary) -> void:
	if not data.is_empty():
		telemetry = data.duplicate()
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	phase = fmod(phase + delta, 10000.0)
	var speed := 2.0 + float(telemetry.cooling_lvl) * 0.8 + (7.0 if float(telemetry.fan_boost) > 0 else 0.0)
	fan_angle = fmod(fan_angle + delta * speed, TAU)
	flow = fmod(flow + delta * Model.clock_ghz(telemetry) * 0.092, 1.0)
	redraw_time += delta
	if redraw_time >= 1.0 / 30.0:
		redraw_time = 0.0
		queue_redraw()

func _text(x: float, y: float, value: String, px: int, color: Color = INK, align: int = 0, numeric: bool = false) -> void:
	var face := mono if numeric else heading
	if align != 0:
		x -= face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * align * 0.5
	draw_string(face, Vector2(roundf(x), roundf(y)), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _box(rect: Rect2, fill: Color, edge: Color, radius: int = 8) -> void:
	var key := Vector3i(fill.to_rgba32(), edge.to_rgba32(), radius)
	if not styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.border_color = edge
		style.set_border_width_all(1)
		style.set_corner_radius_all(radius)
		styles[key] = style
	draw_style_box(styles[key], rect)

func _line(x1: float, y1: float, x2: float, y2: float, tone: Color, width: float = 1) -> void:
	draw_line(Vector2(x1,y1), Vector2(x2,y2), tone, width, true)

func _glow(at: Vector2, r: float, color: Color) -> void:
	draw_circle(at, r * 3.8, Color(color,0.04))
	draw_circle(at, r * 2.5, Color(color,0.11))
	draw_circle(at, r * 1.65, Color(color,0.27))
	draw_circle(at, r, color, true, -1, true)
	draw_circle(at, r * 0.55, color.lightened(0.65))

func _trace(points: PackedVector2Array, tone: Color, t: float = -1, radius: float = 3) -> void:
	draw_polyline(points, Color(tone,0.32), 1.5, true)
	if t < 0 or telemetry.shutdown_timer > 0:
		return
	var distance := 0.0
	for i in range(1, points.size()):
		distance += points[i-1].distance_to(points[i])
	var remaining := distance * fposmod(t, 1)
	for i in range(1, points.size()):
		var length := points[i-1].distance_to(points[i])
		if remaining <= length:
			var direction := points[i-1].direction_to(points[i])
			var p := points[i-1] + direction * remaining
			draw_line(p - direction * minf(remaining, 10.0), p, Color(tone,0.52), radius, true)
			_glow(p,radius,tone)
			break
		remaining -= length

func _grid(rect: Rect2) -> void:
	for x in range(int(rect.position.x), int(rect.end.x)+1, 24):
		_line(x,rect.position.y,x,rect.end.y,Color("0d1b22"))
	for y in range(int(rect.position.y), int(rect.end.y)+1, 24):
		_line(rect.position.x,y,rect.end.x,y,Color("0d1b22"))
	for x in range(int(rect.position.x),int(rect.end.x),96):
		for y in range(int(rect.position.y),int(rect.end.y),96):
			draw_circle(Vector2(x,y),1.6,Color("28404a"))

func _fan(p: Vector2, r: float, tone: Color, angle: float) -> void:
	draw_circle(p,r,Color("071216"),true,-1,true)
	draw_arc(p,r,0,TAU,64,Color(tone,0.44),2,true)
	draw_arc(p,r-4,0,TAU,64,Color(tone,0.18),1,true)
	for i in 7:
		var a := angle + TAU * i / 7.0
		var blade := PackedVector2Array([p + Vector2.from_angle(a)*r*0.17,
			p + Vector2.from_angle(a+0.42)*r*0.59, p + Vector2.from_angle(a+0.34)*r*0.81,
			p + Vector2.from_angle(a+0.02)*r*0.83, p + Vector2.from_angle(a-0.28)*r*0.72,
			p + Vector2.from_angle(a-0.43)*r*0.32])
		draw_colored_polygon(blade, Color(tone,0.58))
		draw_line(blade[2],blade[3],tone,1.6,true)
	draw_circle(p,r*0.25,PANEL,true,-1,true)
	draw_arc(p,r*0.22,0,TAU,24,tone,1,true)
	draw_circle(p,r*0.092,tone)

func _heat_color() -> Color:
	return RED if telemetry.shutdown_timer > 0 or telemetry.heat >= 95 else AMBER if telemetry.heat > 72 else GREEN

func _draw_modules() -> void:
	var heat := _heat_color()
	var tones := [AMBER,VIOLET,Color("f6d57b"),heat,CYAN]
	var titles := ["CLOCK","MEMORY","POWER","HEAT OUT","COOLING"]
	var values := ["%.2f GHz" % Model.clock_ghz(telemetry), "L%02d" % telemetry.mem_lvl,
		"%d W" % Model.watts(telemetry), "%d%%" % roundi(telemetry.heat), "L%02d" % telemetry.cooling_lvl]
	for i in MODULES.size():
		var rect: Rect2 = MODULES[i]
		var tone: Color = tones[i]
		var x := rect.position.x + 16
		var y := rect.position.y
		_box(rect,PANEL,Color(tone,0.36),10)
		_line(x,y+43,x+200,y+43,Color(tone,0.18))
		_text(x,y+29,titles[i],16,tone)
		_text(x+200,y+30,values[i],20,INK,2,true)
	for x in range(40,241,20):
		_line(x,145,x,202,Color("2d2b26"))
	for y in range(149,205,13):
		_line(40,y,240,y,Color("2d2b26"))
	var wave := PackedVector2Array()
	var clock := Model.clock_ghz(telemetry)
	for x in 201:
		wave.append(Vector2(40+x,175 + sin(x*0.027*clock - phase*clock*1.8) * 21))
	draw_polyline(wave,Color(AMBER,0.12),7,true)
	draw_polyline(wave,AMBER,2,true)
	_glow(wave[196],2.6,AMBER)
	_text(40,226,"OSCILLATOR",13,MUTED)
	_text(240,226,"L%02d" % telemetry.clock_lvl,14,AMBER,2,true)
	for i in 8:
		var x := 41 + i*25
		var filled: bool = i < telemetry.mem_lvl
		var tone := VIOLET if filled else Color("3b4059")
		_box(Rect2(x,309,21,39),Color(tone,0.12),Color(tone,0.66),3)
		for j in 4:
			draw_rect(Rect2(x+4,314+j*8,13,5),Color(tone,0.83 if filled else 0.45))
			draw_rect(Rect2(x+2+j*5,349,2,5),Color("b89756"))
		_box(Rect2(x,472,21,40),Color("09151a"),Color("544a33"),3)
		for j in 4:
			draw_rect(Rect2(x+3,476+j*9,15,6),Color("ffd36c") if i < telemetry.power_lvl else Color("383629"))
	# A segmented thermometer and a serpentine liquid loop.
	_box(Rect2(1040,146,198,107),Color("071518"),Color("22473f"),6)
	for i in 20:
		var c := RED if i >= 18 else AMBER if i >= 14 else GREEN
		draw_rect(Rect2(1052,242-i*4.45,16,3),c if float(telemetry.heat) > i*5 else Color(c,0.17))
	for i in 10:
		var x := 1087 + i*15
		var y := 161 if i % 2 else 237
		_line(x,161,x,237,Color(heat,0.17),9)
		_line(x,161,x,237,Color(heat,0.62),2.2)
		if i < 9:
			_line(x,y,x+15,y,Color(heat,0.62),2.2)
		var pulse := fmod(phase * 0.55 + i*0.19,1.0)
		_glow(Vector2(x,lerpf(y,398-y,pulse)),1.9,heat)
	for i in 2:
		_fan(Vector2(1088+i*105,300),38,heat,fan_angle + i*0.4)
	for i in 8:
		var x := 1041 + i*25
		var tone := CYAN if i < telemetry.cooling_lvl else Color("29444e")
		for j in 6:
			draw_rect(Rect2(x,473+j*7,20,4),Color(tone,0.88))
		_line(x+10,469,x+10,516,Color(tone,0.46),2)

func _core(rect: Rect2, tone: Color, index: int, cluster: int) -> void:
	var center := rect.get_center()
	if index >= int(telemetry.cores):
		_box(rect,Color("0b191f"),Color("243a42"),4)
		var plus := Color("526973") if index == telemetry.cores else Color("2c414b")
		_line(center.x-6,center.y,center.x+6,center.y,plus,1.5)
		_line(center.x,center.y-6,center.x,center.y+6,plus,1.5)
		return
	var lit: bool = telemetry.shutdown_timer <= 0
	if not lit:
		tone = RED.darkened(0.42)
	var pulse := 0.5 + 0.5 * sin(flow*TAU*2.0 + index * 2.4 + cluster)
	_box(rect.grow(2),Color(tone,0.08),Color(tone,0.17),6)
	_box(rect,Color(tone,0.19),Color(tone,0.94),4)
	var tile := (rect.size - Vector2(10,16)) / 3.0
	for j in 9:
		var p := rect.position + Vector2(6,6) + Vector2(j%3,floori(j/3.0))*tile
		var alpha := 0.26 + 0.2*sin(j*1.63+index+pulse*3.0) if lit else 0.06
		if telemetry.chip_gen == 4:
			draw_circle(p+tile*0.4,minf(tile.x,tile.y)*0.32,Color(tone,alpha+0.28),true,-1,true)
		else:
			draw_rect(Rect2(p,tile-Vector2(2,2)),Color(tone,alpha+0.15))
	var bar := Rect2(rect.position.x+5,rect.end.y-7,rect.size.x-10,3)
	draw_rect(bar,Color("10292b"))
	if lit:
		bar.size.x *= 0.25 + pulse*0.75
		draw_rect(bar,tone)

func _die(cx: float, width: float, cluster: int, tone: Color) -> void:
	var left := cx - width*0.5
	var frame := Rect2(left,178,width,224)
	for i in 26:
		for x in [left-5,frame.end.x]:
			draw_rect(Rect2(x,188+i*8,5,4),Color("87704c"))
	for i in range(10,int(width)-6,8):
		for y in [173,402]:
			draw_rect(Rect2(left+i,y,4,5),Color("87704c"))
	_box(frame.grow(3),Color("07131b"),Color(tone,0.33),10)
	_box(frame,Color("14262e"),Color(tone,0.75),8)
	_box(frame.grow(-6),Color("071115"),Color("37505a"),5)
	_text(left+10,163,"C%d" % (cluster+1),15,tone,0,true)
	var core_count := "%d CORES" if width < 180 else "%d / 9 CORES"
	_text(frame.end.x-10,163,core_count % telemetry.cores,13,MUTED,2,true)
	var pitch := Vector2((width-22)/3,202.0/3)
	for i in 9:
		var p := Vector2(left+14,192) + Vector2(i%3,2-floori(i/3.0))*pitch
		_core(Rect2(p,pitch-Vector2(6,6)),tone,i,cluster)
	for lane in 3:
		var x := left + 11 + (lane+0.5)*pitch.x
		var rows := ceili((float(telemetry.cores) - lane) / 3.0)
		var y := 391 - (rows-0.5)*pitch.y
		var t := fmod(flow + lane*0.31 + cluster*0.19,1.0)
		var branch := Vector2(x,415)
		_trace(PackedVector2Array([Vector2(cx,428),Vector2(lerpf(cx,x,0.65),428),branch,Vector2(x,y)]),BLUE,t,2.8)
		_trace(PackedVector2Array([Vector2(x,y),Vector2(x,179),Vector2(lerpf(x,cx,0.35),169),Vector2(cx,169)]),GREEN,t,3.0)

func _board() -> void:
	var count := int(telemetry.clusters)
	var width: float = [232,222,194,150][count-1]
	var space: float = [0,274,236,181][count-1]
	var hue: Color = HUES[telemetry.chip_gen]
	var gap := 368.0 - (width + (count-1)*space)*0.5
	for side in [-1,1]:
		for i in 15:
			var x: float = 640 + side*376
			var y := 156.0 + i*19
			var end: float = x - side*gap
			var bend: float = x - side*(0.28 + absf(7.0-i)*0.055)*gap
			var dy := (7-i)*minf(9.0,gap*0.05)
			var points := PackedVector2Array([Vector2(x,y),Vector2(bend,y),Vector2(bend-side*absf(dy),y+dy),Vector2(end,y+dy)])
			draw_polyline(points,Color("1c3943"),1.4,true)
			draw_circle(points[1],2.3,Color("2d5360"))
			if i%3 == 1:
				draw_circle(points[1],1.2,BASE)
	# Shared input and output buses split into three lanes at each chip.
	for i in count:
		var cx := 640 + (i-(count-1)*0.5)*space
		var shift := clampf(cx-640,-21,21)
		_trace(PackedVector2Array([Vector2(cx,169),Vector2(cx,148),Vector2(cx-shift,131),Vector2(640,131),Vector2(640,120)]), GREEN,flow+i*0.27,3.3)
		_trace(PackedVector2Array([Vector2(640,474),Vector2(640,453),Vector2(cx-shift,453),Vector2(cx,436),Vector2(cx,428)]),BLUE,flow+i*0.27,3.2)
		_die(cx,width,i,hue)
	_box(Rect2(509,89,262,38),Color("0b221e"),Color("2c765e"),7)
	_glow(Vector2(528,108),3.6,GREEN)
	_text(542,114,"BILLING",15,GREEN)
	_text(756,115,"+%.2f CR/s" % Model.billing_rate(telemetry),18,GREEN,2,true)
	_text(284,109,Model.GENERATIONS[telemetry.chip_gen],18,hue)
	_text(284,129,"BOARD  01",13,MUTED,0,true)
	_text(996,109,"%d" % telemetry.submissions,18,INK,2,true)
	_text(996,129,"SUBMISSIONS",12,MUTED,2)
	_trace(PackedVector2Array([Vector2(640,530),Vector2(640,480)]),BLUE,flow*2.0,4)
	_box(Rect2(566,466,148,26),Color("1c1c18"),Color("896433"),5)
	for i in 16:
		var lit := fmod(flow*2 + (16-i)*0.0625,1.0)
		draw_rect(Rect2(574+i*8.4,473,5,12),Color(AMBER,0.2 + 0.8 * lit))
	_text(550,484,"TOKENIZER",14,AMBER,2)
	_text(730,485,"1 req  →  %d tok" % Model.token_yield(telemetry),16,AMBER,0,true)
	_box(Rect2(484,519,312,44),Color("0c1b31"),Color("346fac"),8)
	for i in 3:
		var x := 505+i*9
		var y := 539+absi(i-1)*3
		draw_circle(Vector2(x,y-5),3.2,BLUE)
		_line(x-3,y+3,x+3,y+3,BLUE,5)
	_text(540,547,"USERS",17,BLUE)
	_text(780,548,"%.2f REQ/s" % Model.request_rate(telemetry),20,BLUE,2,true)

func _alert() -> void:
	var down: bool = telemetry.shutdown_timer > 0
	if not down and telemetry.heat <= 72:
		return
	var tone := RED if down else AMBER
	var msg := "SHUTDOWN  ·  %dS" % ceili(telemetry.shutdown_timer) if down else "THROTTLED  ·  CLOCK -30%"
	_box(Rect2(505,87,270,42),Color("2f1917"),tone,6)
	_text(640,114,msg,16,tone,1)
	if down:
		for i in 16:
			draw_rect(Rect2(0,0,1280,720).grow(-i*2),Color(RED,(16-i)*0.009),false,3)

func _draw() -> void:
	# The 3D screen shows a compact crop of the same live die.
	draw_rect(Rect2(Vector2.ZERO,size),BASE)
	var scale_factor := minf(size.x/1280,size.y/530)
	draw_set_transform(size*0.5-Vector2(640,329)*scale_factor,0,Vector2.ONE*scale_factor)
	_grid(Rect2(0,65,1280,530))
	_board()
	_draw_modules()
	_alert()
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
