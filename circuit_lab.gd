extends "res://circuit_canvas.gd"

const SIZE := Vector2(1280,720)
const Bench := preload("res://pc_bench.gd")
const TABS := ["die","boards","datacenter","bench","overdrive"]
const TESTS := ["test0","test1","test2"]
const BENCH_KEYS := ["test0","test1","test2","baseline","prev_case","next_case"]
const PRIMARY := ["cores","clock_lvl","clusters","chip_gen"]
const LABELS := {"cores":"CORES", "clock_lvl":"CLOCK", "clusters":"+ CLUSTER", "chip_gen":"ASCEND",
	"gpus":"GPUs PER NODE", "boost":"BOOST", "nodes":"+ NODE"}
const BOARD_TONES := [AMBER,BLUE,GREEN,Color("f39ed0")]
const TAB_TEXT := ["LIVE DIE","BOARDS","DATACENTER","PC BENCH","OVERDRIVE"]
var arena := preload("res://overdrive_view.gd").new()
var page := 0
var case_id := 0
var choice := -1
var trial := {}
var areas := {"die":Rect2(279,12,108,46),"boards":Rect2(391,12,98,46),"datacenter":Rect2(493,12,142,46),"bench":Rect2(639,12,120,46),
	"overdrive":Rect2(763,12,133,46),
	"back":Rect2(1048,15,208,40),"fan":FAN,"mem_lvl":Rect2(40,362,200,30),
	"power_lvl":Rect2(40,525,200,30),"cooling_lvl":Rect2(1040,525,200,30),"event":Rect2(920,498,310,48),
	"baseline":Rect2(957,588,299,50),"prev_case":Rect2(957,648,144,50),"next_case":Rect2(1112,648,144,50)}

func _init() -> void:
	areas.merge(arena.areas)
	arena.size = SIZE
	arena.hide()
	add_child(arena)
	for i in PRIMARY.size():
		areas[PRIMARY[i]] = Rect2(24+i*311,588,299,110)
	for i in Model.BOARDS.size():
		areas[Model.BOARDS[i]] = Rect2(24+(i%2)*622,220+floori(i/2.0)*179,610,167)
	for i in TESTS.size():
		areas[TESTS[i]] = Rect2(24+i*311,588,299,110)
	for i in Model.RACK.size():
		areas[Model.RACK[i]] = Rect2(24+i*415,588,402,110)

func on_page(key: String) -> bool:
	if key in TABS or key == "back":
		return true
	if key in arena.areas:
		return page == 4
	if key in Model.BOARDS:
		return page == 1
	if key in Model.RACK or key == "event":
		return page == 2
	if key in BENCH_KEYS:
		return page == 3
	if key == "chip_gen":
		return page < 2
	return page == 0

# Show a teaching rig, either untouched (-1) or with one of its three parts fitted.
func show_case(id: int, part: int = -1) -> void:
	case_id = wrapi(id, 0, Bench.CASES.size())
	choice = part
	trial = Bench.run_case(case_id, part)
	queue_redraw()

func affordable(cost: int) -> bool:
	return Model.affordable(float(telemetry.get("credits",0)),cost)

func _price(cost: int) -> String:
	if cost < 0:
		return "MAX"
	return ("%d" % cost if cost < 1000 else "%.2fK" % (cost/1000.0)) + " CR"

func _chip_icon(p: Vector2, tone: Color, kind: int) -> void:
	if kind == 1:
		draw_arc(p,11,0,TAU,36,tone,2,true)
		draw_polyline(PackedVector2Array([p+Vector2(0,-7),p,p+Vector2(5,3)]),tone,2,true)
	elif kind == 2:
		for i in 3:
			draw_rect(Rect2(p+Vector2(-11,-11+i*8),Vector2(22,5)),tone,false,1.5,true)
			draw_circle(p+Vector2(7,-8.5+i*8),1,tone)
	elif kind == 3:
		for i in 2:
			draw_polyline(PackedVector2Array([p+Vector2(-10,i*8),p+Vector2(0,i*8-9),p+Vector2(10,i*8)]),tone,2.5,true)
	else:
		draw_rect(Rect2(p-Vector2(8,8),Vector2(16,16)),tone,false,2,true)
		draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),tone)
		for i in [-5,0,5]:
			for j in [-1,1]:
				draw_line(p+Vector2(i,j*9),p+Vector2(i,j*13),tone,2)
				draw_line(p+Vector2(j*9,i),p+Vector2(j*13,i),tone,2)

func _header() -> void:
	draw_rect(Rect2(0,0,1280,70),Color("0b161e"))
	_line(0,70,1280,70,EDGE)
	_box(Rect2(24,15,40,40),Color("0c3038"),Color("246a75"),9)
	_chip_icon(Vector2(44,35),CYAN,0)
	_text(78,42,"COMPUTER LAB",23,INK)
	_line(267,19,267,51,EDGE)
	for i in TABS.size():
		var rect: Rect2 = areas[TABS[i]]
		var x := rect.get_center().x
		if i == page:
			_box(rect,Color("0e2b35"),Color("194652"),7)
			_line(rect.position.x+16,69,rect.end.x-16,69,CYAN,3)
		_text(x,41,TAB_TEXT[i],16,CYAN if page==i else AMBER if TABS[i]=="overdrive" else MUTED,1)
		if i == 2 and telemetry.event_time > 0:
			_glow(Vector2(rect.end.x-15,22),2.5,AMBER)
	_text(1020,28,"COMPUTE CREDITS",12,MUTED,2)
	_text(1020,52,str(telemetry.get("credit_text","0")),23,GREEN,2,true)
	_box(areas.back,PANEL,Color("35505e"),7)
	_line(1065,35,1081,35,INK,1.7)
	_line(1065,35,1072,28,INK,1.7)
	_line(1065,35,1072,42,INK,1.7)
	_text(1095,41,"BACK TO WORKSHOP",15,INK)

func _buy_strip(rect: Rect2, key: String, label: String, tone: Color) -> void:
	var cost := Model.upgrade_cost(telemetry,key)
	var active := cost >= 0 and affordable(cost)
	var tint := tone if active else MUTED
	_box(rect,Color(tint,0.12),Color(tint,0.35),5)
	_text(rect.position.x+10,rect.get_center().y+5,label,13,tint)
	_text(rect.end.x-10,rect.get_center().y+5,_price(cost),15,tint,2,true)

func _module_buttons() -> void:
	_buy_strip(areas.mem_lvl,"mem_lvl","+1 TOK / REQ",VIOLET)
	_buy_strip(areas.power_lvl,"power_lvl","+35 W",AMBER)
	_buy_strip(areas.cooling_lvl,"cooling_lvl","+1 COOLING",CYAN)
	var fan_text := "SPIN FAN"
	if telemetry.fan_boost > 0:
		fan_text = "BOOSTED  ·  %ds" % ceili(telemetry.fan_boost)
	elif telemetry.fan_cooldown > 0:
		fan_text = "READY IN  %ds" % ceili(telemetry.fan_cooldown)
	var tone := CYAN if telemetry.fan_cooldown <= 0 or telemetry.fan_boost > 0 else MUTED
	_box(FAN,Color(tone,0.12),Color(tone,0.5),6)
	_text(1140,374,fan_text,16,tone,1)

func _value(s: Dictionary, key: String) -> String:
	match key:
		"clock_lvl":
			return "%.2f" % Model.clock_ghz(s)
		"chip_gen":
			return Model.GENERATIONS[s.chip_gen].trim_prefix("CHIP-")
		"boost":
			return "%.1fx" % (1.0+(int(s.boost)-1)*0.2)
	return str(s[key])

func _card(key: String, icon: int, tone: Color) -> void:
	var rect: Rect2 = areas[key]
	var x := rect.position.x
	var y := rect.position.y
	var cost := Model.upgrade_cost(telemetry,key)
	var active := cost >= 0 and affordable(cost)
	var locked: bool = key in Model.RACK and telemetry.chip_gen == 0
	_box(rect,Color("0e1b22").lerp(tone,0.045 if active else 0.0),Color(tone,0.45) if active else EDGE,10)
	_chip_icon(Vector2(x+30,y+30),tone,icon)
	_text(x+53,y+37,LABELS[key],18,INK)
	var buy := Rect2(rect.end.x-126,y+53,110,40)
	_box(buy,tone if active else Color("182b34"),tone if active else Color("34515d"),6)
	_text(buy.get_center().x,y+80,"7NM" if locked else _price(cost),18,BASE if active else MUTED,1,true)
	var current := _value(telemetry,key)
	var next := telemetry.duplicate()
	next[key] += 1
	var size_px := 18 if key == "chip_gen" else 22
	_text(x+18,y+81,current,size_px,MUTED,0,true)
	if cost >= 0:
		var arrow := x+28+mono.get_string_size(current,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
		_line(arrow,y+74,arrow+15,y+74,MUTED,1.8)
		_line(arrow+10,y+69,arrow+15,y+74,MUTED,1.8)
		_line(arrow+10,y+79,arrow+15,y+74,MUTED,1.8)
		_text(arrow+24,y+81,_value(next,key),size_px,tone,0,true)

func _design_pattern(rect: Rect2, id: int, level: int, tone: Color) -> void:
	var tile := (rect.size-Vector2(6,6))*0.5
	for q in 4:
		var p := rect.position + Vector2(q%2,floori(q/2.0))*(tile+Vector2(6,6))
		var active := q < level
		var color := tone if active else tone.darkened(0.55)
		_box(Rect2(p,tile),Color(color,0.09),Color(color,0.57),5)
		for row in 3:
			var y := p.y+13+row*17
			if id != 0:
				_line(p.x+10,y,p.x+tile.x-10,y,Color(color,0.57),1.5)
			for col in 6:
				var x := p.x + 15 + col*(tile.x-30)/5.0
				var pos := Vector2(x,y)
				match id:
					0:
						draw_circle(pos,5,Color(color,0.15))
						draw_circle(pos,3.2,color,true,-1,true)
					1:
						_line(x-5,y,x+5,y,color,2.6)
						_line(x,y-5,x,y+5,color,2.6)
					2:
						draw_circle(pos,2.8,color,true,-1,true)
						_line(x-4,y+5,x+4,y+5,Color(color,0.5))
					3:
						for side in [-1,1]:
							_line(x+side*5,y-4,x+side*5,y+4,color,2)
						_line(x-5,y-2,x+5,y-2,color,1.5)
						_line(x-5,y+2,x+5,y+2,color,1.5)
				if active and (floori(phase*6)+row+q)%6==col:
					_glow(pos,2.6,tone)

func _boards() -> void:
	_box(Rect2(24,90,1232,118),PANEL,EDGE,10)
	for i in 5:
		var x := 48+i*246
		var tone: Color = HUES[i] if i<=telemetry.chip_gen else MUTED
		_text(x,122,Model.GENERATIONS[i],17,tone)
		var status := "INSTALLED" if i == telemetry.chip_gen else "COMPLETE" if i < telemetry.chip_gen else "LOCKED"
		_text(x,189,status,13,tone if i == telemetry.chip_gen else MUTED)
		for k in 20:
			var lit: bool = i <= telemetry.chip_gen
			draw_rect(Rect2(x+9*k,135,7,28),Color(tone,0.28 if lit else 0.09))
			if lit:
				for j in 3:
					draw_rect(Rect2(x+9*k+1,136+j*9,5,7),Color(tone,0.7+0.25*sin(k+phase*2+j)))
		if i<4:
			draw_polyline(PackedVector2Array([Vector2(x+205,141),Vector2(x+213,149),Vector2(x+205,157)]),EDGE,2,true)
	for i in 4:
		var key: String = Model.BOARDS[i]
		var rect: Rect2 = areas[key]
		var x := rect.position.x
		var y := rect.position.y
		var level := int(telemetry[key])
		var tone: Color = BOARD_TONES[i]
		_box(rect,PANEL,Color(tone,0.48) if level>0 else EDGE,10)
		_design_pattern(Rect2(x+18,y+19,268,128),i,level,tone)
		_text(x+307,y+45,Model.DESIGNS[i].to_upper(),21,tone)
		_text(x+587,y+44,"%d / 4" % level,17,MUTED,2,true)
		_text(x+307,y+81,"+%d%% request throughput" % (25*level),16,INK)
		if telemetry.chip_gen == 4:
			_buy_strip(Rect2(x+306,y+105,283,42),key,"+1 QUADRANT",tone)
		else:
			_text(x+307,y+134,"UNLOCKS AT QUANTUM",14,MUTED)
	_box(Rect2(24,588,921,110),PANEL,EDGE,10)
	_text(47,627,"QUANTUM BOARDS",20,CYAN)
	_text(47,665,"Each filled quadrant adds 25% to base request throughput across all chips.",17,MUTED)
	_text(915,654,"+%d%%" % roundi(Model.board_bonus(telemetry)*100),32,GREEN,2,true)
	_card("chip_gen",3,CYAN)

func _racks() -> void:
	var active: bool = telemetry.event_time > 0 and telemetry.shutdown_timer <= 0
	var event := Model.contract(telemetry)
	var enabled: bool = telemetry.chip_gen >= 1
	_box(Rect2(24,90,850,477),Color("0a151b"),EDGE,10)
	_text(48,127,"GPU DATACENTER",21,INK)
	var hardware := "%d %s   /   %d GPUs" % [telemetry.nodes, "NODE" if telemetry.nodes == 1 else "NODES", telemetry.nodes*telemetry.gpus]
	_text(849,126,hardware if enabled else "OFFLINE",17,AMBER if enabled else MUTED,2,true)
	_line(48,145,850,145,EDGE)
	for i in 3:
		_fan(Vector2(104,215+i*114),46,CYAN,fan_angle+i)
	for i in 4:
		var x := 177+i*171
		var online: bool = i < telemetry.nodes and enabled
		var tone := AMBER if online else Color("4b5d67")
		var cx := x+77
		_box(Rect2(x,163,154,320),Color("091117"),Color(tone,0.73),8)
		_text(cx,191,"NODE   0%d" % (i+1),15,tone,1,true)
		for j in 16:
			var xx := x+12+(j%2)*68
			var yy := 204+floori(j/2.0)*31
			var live: bool = online and j < telemetry.gpus
			var c := tone if live else Color("27333a")
			_box(Rect2(xx,yy,62,26),Color(c,0.2),Color(c,0.78),3)
			_line(xx+8,yy+13,xx+38,yy+13,Color(c,0.77),3)
			if live and active:
				_glow(Vector2(xx+50,yy+13),2.3,GREEN if (floori(phase*6.0)+j+i)%4 != 0 else AMBER)
			else:
				draw_circle(Vector2(xx+50,yy+13),2.3,c)
		_text(cx,471,"%d / 16" % telemetry.gpus if online else "OFFLINE",14,tone,1,true)
		if online:
			_trace(PackedVector2Array([Vector2(104,527),Vector2(cx-14,527),Vector2(cx,513),Vector2(cx,483)]),BLUE,flow*2+i*0.25 if active else -1)
	_glow(Vector2(104,527),4,BLUE)
	_line(104,488,104,525,Color(BLUE,0.55),2)
	_box(Rect2(894,90,362,477),PANEL,EDGE,10)
	_text(920,126,"WEEKLY EVENT",15,AMBER)
	_text(1230,126,"MON 00:00 UTC",14,MUTED,2,true)
	_text(920,170,event.name.to_upper(),30,INK)
	var msg := "Finish %d jobs in 60 seconds." % event.jobs
	_text(920,200,msg,16,MUTED)
	_text(920,226,"+%d%% heat during the run" % event.heat,16,MUTED)
	var stats := [["REWARD","+%d CR" % event.reward,GREEN],["CAPACITY","%.1f jobs/s" % Model.job_rate(telemetry) if enabled else "OFFLINE",INK],
		["HEAT","%d%%" % roundi(telemetry.heat),_heat_color()]]
	for i in stats.size():
		var yy := 268+i*34
		_text(920,yy,stats[i][0],14,MUTED)
		_text(1230,yy,stats[i][1],18,stats[i][2],2,true)
	_line(920,355,1230,355,EDGE)
	_text(920,390,"%d / %d JOBS" % [floori(telemetry.jobs),event.jobs],17,INK,0,true)
	var clock: float = telemetry.event_time if telemetry.attempts > 0 else Model.DURATION
	_text(1230,390,"DONE" if telemetry.won else "%ds" % ceili(clock),17,AMBER,2,true)
	for i in 31:
		var filled: bool = float(telemetry.jobs)/event.jobs*31 >= i+1
		draw_rect(Rect2(920+i*10,405,8,14),GREEN if filled else EDGE)
	var label := "START EVENT"
	var info := "Target  ·  %.1f jobs/s" % (float(event.jobs) / Model.DURATION)
	if not enabled:
		label = "UNLOCKS AT 7NM"
		info = "Ascend your chip in Live Die"
	elif telemetry.won:
		label = "REWARD PAID"
		info = "Complete  ·  Resets Monday UTC"
	elif telemetry.event_time > 0:
		label = "EVENT RUNNING"
		info = "Offline  ·  Waiting for restart" if not active else "Processing jobs"
	elif telemetry.attempts > 0:
		label = "RETRY EVENT"
		info = "Time expired  ·  Upgrade your racks"
	_text(1075,464,info,16,MUTED,1)
	var can_run: bool = enabled and not telemetry.won and telemetry.event_time <= 0
	_box(areas.event,AMBER if can_run else Color("172934"),AMBER if can_run else EDGE,7)
	_text(1075,529,label,18,BASE if can_run else MUTED,1)
	for i in 3:
		_card(Model.RACK[i],i,AMBER)

func _amount(value: float, unit: String) -> String:
	var number := "%.1f" % value
	return number.trim_suffix(".0") + " " + unit

func _bench() -> void:
	var task: Dictionary = Bench.CASES[case_id]
	var stock: Dictionary = Bench.run_case(case_id)
	var mask := int(telemetry.get("bench_mask",0))
	var tested := choice >= 0
	var tone := AMBER if not tested else GREEN if trial.passed else RED
	_box(Rect2(24,90,760,477),PANEL,EDGE,10)
	_text(48,124,"CASE %d OF %d" % [case_id+1,Bench.CASES.size()],15,AMBER)
	for i in Bench.CASES.size():
		var at := Vector2(622+i*19,119)
		if mask & (1 << i):
			draw_circle(at,5,GREEN,true,-1,true)
		else:
			draw_arc(at,5,0,TAU,20,MUTED,1.5,true)
		if i == case_id:
			draw_arc(at,8.5,0,TAU,24,INK,1.2,true)
	_text(48,163,task.title,28,INK)
	_text(48,193,task.goal,16,MUTED)
	_line(48,212,760,212,EDGE)
	_text(450,235,"BEFORE",13,MUTED,2)
	_text(760,235,"WITH NEW PART" if tested else "PICK A PART BELOW",13,tone,2)
	# Label, result field, unit, full width of the bar
	var rows := [["Level load","load_seconds","s",16.0],["CPU time per frame","cpu_ms","ms",30.0],
		["GPU time per frame","gpu_ms","ms",30.0],["Waiting for storage","stall_ms","ms",30.0],
		["Frames made","fps","FPS",144.0],["Frames shown","shown","FPS",144.0],["Spare power","margin","W",250.0]]
	for i in rows.size():
		var row: Array = rows[i]
		var y := 268+i*43
		var goal: bool = row[1] == task.metric
		if goal:
			_box(Rect2(36,y-24,736,40),Color(AMBER,0.08),Color(AMBER,0.35),6)
		_text(48,y,row[0],16,INK if goal else MUTED)
		for side in 2:
			if side == 1 and not tested:
				continue
			var value := float(stock[row[1]] if side == 0 else trial[row[1]])
			var changed := side == 1 and not is_equal_approx(value,float(stock[row[1]]))
			var tint := BLUE if side == 0 else tone if goal else CYAN if changed else MUTED
			var x := 240+side*310
			_text(x+210,y,_amount(value,row[2]),17,INK if side == 0 else tint,2,true)
			draw_rect(Rect2(x,y+7,210,4),EDGE)
			draw_rect(Rect2(x,y+7,210*clampf(value/float(row[3]),0,1),4),tint)
	_box(Rect2(804,90,452,477),PANEL,EDGE,10)
	_text(828,124,"PRACTICE PC",15,AMBER)
	_text(1232,124,"Your own chip is not changed",13,MUTED,2)
	var specs := [["Storage","ssd","GB/s"],["Memory","ram","GB"],["CPU cores","cores","cores"],["CPU clock","clock","GHz"],
		["Graphics","gpu","x"],["Heat","heat","%"],["Power supply","psu","W"],["Monitor","display","Hz"]]
	for i in specs.size():
		var spec: Array = specs[i]
		var y := 160+i*27
		var now := float(trial.rig[spec[1]])
		var fitted: bool = tested and Bench.PARTS[task.parts[choice]][1] == spec[1]
		_text(828,y,spec[0],15,MUTED)
		_text(1232,y,_amount(now,spec[2]),16,CYAN if fitted else INK,2,true)
	_line(828,368,1232,368,EDGE)
	var status := "HINT"
	if tested:
		status = "GOAL MET" if trial.passed else "NOT ENOUGH"
	_text(828,398,status,17,tone)
	if mask & (1 << case_id):
		_text(1232,398,"SOLVED  ·  +%d CR PAID" % Bench.REWARD,13,GREEN,2)
	else:
		_text(1232,398,"REWARD  %d CR" % Bench.REWARD,13,MUTED,2)
	draw_multiline_string(heading,Vector2(828,428),trial.explanation,HORIZONTAL_ALIGNMENT_LEFT,404,17,5,INK)
	for i in TESTS.size():
		var part: Array = Bench.PARTS[task.parts[i]]
		var rect: Rect2 = areas[TESTS[i]]
		var picked := i == choice
		_box(rect,Color(tone,0.12) if picked else Color("0e1b22"),tone if picked else EDGE,10)
		_text(rect.position.x+20,rect.position.y+42,part[0],19,INK)
		var before: String = str(stock.rig[part[1]])
		var unit: String = part[3]
		_text(rect.position.x+20,rect.position.y+80,"%s to %s %s" % [before,str(part[2]),unit],16,tone if picked else MUTED,0,true)
		_text(rect.end.x-20,rect.position.y+80,"FITTED" if picked else "TRY",14,tone if picked else CYAN,2)
	for item in [["baseline","REMOVE PART",tested],["prev_case","PREVIOUS",true],["next_case","NEXT CASE",true]]:
		var rect: Rect2 = areas[item[0]]
		_box(rect,PANEL,Color("35505e") if item[2] else EDGE,7)
		_text(rect.get_center().x,rect.get_center().y+6,item[1],16,INK if item[2] else MUTED,1)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,SIZE),BASE)
	_grid(Rect2(0,72,1280,648))
	_header()
	match page:
		0:
			_board()
			_draw_modules()
			_module_buttons()
			for i in 4:
				_card(PRIMARY[i],i,GREEN if i<3 else CYAN)
		1:
			_boards()
		2:
			_racks()
		3:
			_bench()
	if page == 0:
		_alert()
	elif telemetry.shutdown_timer > 0 or telemetry.heat > 72:
		var down: bool = telemetry.shutdown_timer > 0
		_line(295,53,371,53,RED if down else AMBER,3)
		_glow(Vector2(293,27),3,RED if down else AMBER)
