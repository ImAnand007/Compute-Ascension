extends RefCounted

# Each stage has a fixed bill of materials and three 10 s gaming workloads.
# Columns are the scene name, CPU and GPU work, memory demand and FPS goal.
const STAGES := [
	{"name":"NEON SPRINT", "budget":8, "ambient":-1.2, "waves":[
		["Traffic",1.7,1.0,8,85], ["Reflections",1.0,1.65,8,85], ["Rivals",1.55,1.2,8,76]]},
	{"name":"AFTER HOURS", "budget":12, "ambient":-0.8, "waves":[
		["4K lights",1.0,2.1,12,81], ["Crowds",1.5,1.0,16,76], ["Ray tracing",1.1,2.15,16,76]]},
	{"name":"GLASS CITY", "budget":14, "ambient":1.25, "waves":[
		["Physics",1.85,1.0,16,83], ["Glass",1.1,1.85,16,85], ["Rain",1.2,1.85,16,84]]},
	{"name":"HEATWAVE", "budget":16, "ambient":2.17, "waves":[
		["Shadows",1.1,1.9,16,80], ["Encoding",1.7,1.0,24,88], ["AI swarm",1.8,1.15,24,84]]},
	{"name":"REDLINE", "budget":22, "ambient":0.1, "waves":[
		["Simulation",1.8,1.0,16,104], ["4K fog",1.1,1.9,16,101], ["Final lap",1.95,1.3,16,91]]}
]
# A short mid-wave change shifts work to the other processor.
# Keys are zero-based stage and wave numbers. Times are in simulation ticks.
const SURGES := {
	2: {1: {"at":30, "name":"CROWD AI", "cpu":1.82, "gpu":1.0}},
	3: {0: {"at":40, "name":"PATHFINDING", "cpu":1.82, "gpu":1.0},
		2: {"at":30, "name":"PARTICLES", "cpu":1.17, "gpu":1.7}},
	4: {0: {"at":20, "name":"SPARKS", "cpu":1.0, "gpu":1.85},
		1: {"at":40, "name":"COLLISIONS", "cpu":1.82, "gpu":1.0},
		2: {"at":30, "name":"SMOKE", "cpu":1.06, "gpu":1.85}}
}
const SURGE_TICKS := 40
const COST := [3,3,2,2,2]
const PARTS := ["CPU","GPU","RAM","PSU","COOLER"]
const RECORDS := ["od0","od1","od2","od3","od4"]
const WAVE_TICKS := 100
const BURST_TICKS := 40
const RECHARGE := 100
var stage := 0
var parts := [0,0,0,0,0]
var running := false
var focus := 0
var heat := 30.0
var charges := 2
var cool_ticks := 0
var cooldown := 0
var overload := 0
var wave := 0
var ticks := 0
var frames := 0.0
var waves: Array[int] = []
var score := 0
var reason := ""
var advice := ""
var _elapsed := 0.0
var _throttled := 0

static func unlocked(state: Dictionary) -> int:
	for i in STAGES.size() - 1:
		if state.get(RECORDS[i], 0) < 100:
			return i
	return STAGES.size() - 1

static func medal(value: int) -> int:
	return 3 if value >= 106 else 2 if value >= 103 else 1 if value >= 100 else 0

static func claim(state: Dictionary, id: int, record: int) -> int:
	if id < 0 or id > unlocked(state) or record < 100:
		return 0
	var key: String = RECORDS[id]
	var old := int(state.get(key, 0))
	if old >= record:
		return 0
	state[key] = record
	return (medal(record) - medal(old)) * 50 * (id + 1)

func select(id: int) -> void:
	if running:
		return
	stage = clampi(id, 0, STAGES.size()-1)
	parts.fill(0)
	edit()

func left() -> int:
	var budget: int = STAGES[stage].budget
	for i in parts.size():
		budget -= parts[i] * COST[i]
	return budget

func fit(id: int, amount: int) -> void:
	if running or not reason.is_empty() or abs(amount) != 1:
		return
	if amount * COST[id] <= left():
		parts[id] = clampi(parts[id]+amount,0,2)

func edit() -> void:
	running = false
	focus = 0
	heat = 30.0
	charges = 2
	cool_ticks = 0
	cooldown = 0
	overload = 0
	wave = 0
	ticks = 0
	frames = 0.0
	_elapsed = 0.0
	_throttled = 0
	waves.clear()
	reason = ""
	advice = ""
	score = 0

func start() -> void:
	if running:
		return
	var selected := focus
	edit()
	focus = selected
	running = true

func pulse() -> void:
	if running and charges > 0 and cooldown == 0:
		charges -= 1
		cool_ticks = BURST_TICKS
		cooldown = RECHARGE

func target() -> int:
	return STAGES[stage].waves[wave][4]

func surge() -> Dictionary:
	return SURGES.get(stage, {}).get(wave, {})

func in_surge() -> bool:
	var spike := surge()
	return not spike.is_empty() and ticks >= spike.at and ticks < spike.at + SURGE_TICKS

func readings() -> Dictionary:
	var task: Array = STAGES[stage].waves[wave]
	var spike := surge() if in_surge() else {}
	var watts: int = 210 + 32*parts[0] + 42*parts[1] + 5*parts[2] + [0,48,62][focus]
	var cpu: float = 1000.0*spike.get("cpu",task[1]) / ((92+parts[0]*28) * (1.4 if focus==1 else 1.0))
	var gpu: float = 1000.0*spike.get("gpu",task[2]) / ((92+parts[1]*30) * (1.4 if focus==2 else 1.0))
	var stall := maxi(0,task[3] - 8 - 8*parts[2]) * 0.65
	var fps := 1000.0 / (maxf(cpu,gpu) + stall)
	var rise: float = (watts - 200)/32.0 + STAGES[stage].ambient - parts[4]*1.8
	return {"watts":watts, "cap":300 + parts[3]*80, "cpu":cpu, "gpu":gpu,
		"stall":stall, "fps":fps*(0.7 if heat>72 else 1.0),
		"rise":rise - (6.0 if cool_ticks > 0 else 0.0)}

func _end(label: String, tip: String) -> void:
	reason = label
	advice = tip
	running = false

func _finish_wave(data: Dictionary) -> void:
	var result := floori(100.0 * frames / (target() * 10.0))
	waves.append(result)
	score = waves.min()
	if result < 100:
		if _throttled > 0:
			_end("THROTTLED", "Start a fan burst earlier. Above 72% heat, throughput falls by 30%.")
		elif data.stall > 0.0:
			_end("RAM STALL", "The game waits for data. Fit enough RAM for the largest scene.")
		elif not surge().is_empty():
			_end("MISSED TARGET", "Watch the frame times during %s. Switch boost for four seconds, then switch back." % str(surge().name).to_lower())
		else:
			var slow := "CPU" if data.cpu >= data.gpu else "GPU"
			_end("MISSED TARGET", "Your %s took longer per frame. Upgrade it or boost it earlier." % slow)
	elif wave == 2:
		var hint := "Your lowest wave sets the medal. Reach 103% for silver or 106% for gold."
		if medal(score) == 3:
			hint = "All three waves reached 106%. Use the right arrow beside the stage name to advance."
			if stage == STAGES.size()-1:
				hint = "Redline mastered. Revisit earlier stages to collect all 15 medals."
		_end(["","BRONZE","SILVER","GOLD"][medal(score)], hint)
	else:
		wave += 1
		ticks = 0
		_throttled = 0
		frames = 0.0

# Fixed 100 ms simulation ticks preserve timing across different rendering rates.
func advance(delta: float) -> void:
	if not running:
		return
	_elapsed += delta
	while running and _elapsed >= 0.1 - 0.0000001:
		_elapsed -= 0.1
		var data := readings()
		overload = overload + 1 if data.watts > data.cap else 0
		if overload >= 20:
			score = 0
			_end("POWER TRIP", "Two seconds over capacity tripped the supply. Fit a bigger PSU or cut boost.")
			break
		if heat > 72.0:
			_throttled += 1
		frames += data.fps * 0.1
		heat = clampf(heat + data.rise * 0.1, 24.0, 100.0)
		cool_ticks = maxi(0, cool_ticks - 1)
		cooldown = maxi(0, cooldown - 1)
		ticks += 1
		if heat >= 100.0:
			score = 0
			_end("OVERHEAT", "Heat hit 100%. Use the cooler and time your two fan bursts before throttling.")
		elif ticks == WAVE_TICKS:
			_finish_wave(data)
