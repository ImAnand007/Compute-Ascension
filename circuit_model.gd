extends RefCounted

const GENERATIONS := ["CHIP-17NM", "7NM", "5NM", "3NM", "QUANTUM"]
const DESIGNS := ["Atom grid", "Transmon", "Ion trap", "Majorana"]
const BOARDS := ["atom", "transmon", "ion", "majorana"]
const RACK := ["gpus", "boost", "nodes"]
const LIMITS := {"cores": 9, "power_lvl": 8, "cooling_lvl": 8, "mem_lvl": 8,
	"clock_lvl": 10, "clusters": 4, "gpus": 16, "boost": 6, "nodes": 4}
const COSTS := {"cores": 45, "power_lvl": 30, "cooling_lvl": 25, "mem_lvl": 35,
	"clock_lvl": 10, "clusters": 160, "gpus": 50, "boost": 110, "nodes": 300}
const EVENTS := [
	{"name": "Load test", "jobs": 900, "heat": 8, "reward": 1500},
	{"name": "Stress test", "jobs": 1200, "heat": 15, "reward": 2400},
	{"name": "Spike test", "jobs": 1500, "heat": 22, "reward": 3600}
]
const DURATION := 60.0

# The Unix epoch was a Thursday. Weeks roll over on Monday at 00:00 UTC.
static func week_id() -> int:
	return floori((Time.get_unix_time_from_system() + 259200.0) / 604800.0)

static func initial_state() -> Dictionary:
	return {"cores": 4, "power_lvl": 1, "cooling_lvl": 1, "mem_lvl": 1,
		"chip_gen": 0, "heat": 24.0, "shutdown_timer": 0.0, "submissions": 0,
		"request_fraction": 0.0, "fan_boost": 0.0, "fan_cooldown": 0.0,
		"clock_lvl": 1, "clusters": 1, "atom": 0, "transmon": 0, "ion": 0, "majorana": 0,
		"gpus": 4, "boost": 1, "nodes": 1, "week": week_id(), "event_time": 0.0,
		"jobs": 0.0, "won": false, "attempts": 0, "bench_mask": 0,
		"od0": 0, "od1": 0, "od2": 0, "od3": 0, "od4": 0}

static func minimum(key: String) -> int:
	return 4 if key in ["cores", "gpus"] else 1

static func normalize(value: Variant) -> Dictionary:
	var result := initial_state()
	if value is Dictionary:
		for key in result:
			if value.has(key) and (value[key] is float or value[key] is int or value[key] is bool):
				result[key] = value[key]
	for key in LIMITS:
		result[key] = clampi(int(result[key]), minimum(key), int(LIMITS[key]))
	result.chip_gen = clampi(int(result.chip_gen), 0, GENERATIONS.size() - 1)
	result.heat = clampf(float(result.heat), 0.0, 100.0)
	result.shutdown_timer = clampf(float(result.shutdown_timer), 0.0, 4.0)
	result.submissions = maxi(0, int(result.submissions))
	result.request_fraction = clampf(float(result.request_fraction), 0.0, 0.999999)
	result.fan_boost = clampf(float(result.fan_boost), 0.0, 5.0)
	result.fan_cooldown = clampf(float(result.fan_cooldown), 0.0, 12.0)
	for key in BOARDS:
		result[key] = clampi(int(result[key]), 0, 4) if result.chip_gen == 4 else 0
	result.week = int(result.week)
	reset_week(result, week_id())
	result.attempts = maxi(0, int(result.attempts))
	# One bit per solved PC Bench case.
	result.bench_mask = maxi(0, int(result.bench_mask)) & 255
	for key in preload("res://overdrive.gd").RECORDS:
		result[key] = clampi(int(result[key]), 0, 300)
	result.won = bool(result.won)
	result.event_time = clampf(float(result.event_time), 0.0, DURATION) if not result.won and result.chip_gen > 0 else 0.0
	result.jobs = clampf(float(result.jobs), 0.0, float(contract(result).jobs))
	return result

static func watts(s: Dictionary) -> float:
	return 100.0 + 35.0 * (int(s.power_lvl) - 1)

static func clock_ghz(s: Dictionary) -> float:
	var clock := 3.2 + 0.35 * (int(s.power_lvl) - 1) + 0.2 * (int(s.clock_lvl) - 1)
	clock *= 1.0 + 0.08 * int(s.chip_gen)
	return 0.0 if float(s.shutdown_timer) > 0.0 else clock * (0.7 if float(s.heat) > 72.0 else 1.0)

static func board_bonus(s: Dictionary) -> float:
	var bonus := 0.0
	for key in BOARDS:
		bonus += int(s[key]) * 0.25
	return bonus

static func request_rate(s: Dictionary) -> float:
	return int(s.cores) * int(s.clusters) * clock_ghz(s) * 0.0375 * (1.0 + board_bonus(s))

static func token_yield(s: Dictionary) -> int:
	return 4 + int(s.mem_lvl) + 2 * int(s.chip_gen)

static func billing_rate(s: Dictionary) -> float:
	return request_rate(s) * token_yield(s)

static func affordable(credits: float, cost: int) -> bool:
	# Allow for floating point roundoff in the workshop's credit balance.
	return cost >= 0 and credits + 0.000001 >= cost

static func upgrade_cost(s: Dictionary, key: String) -> int:
	if key == "chip_gen":
		return -1 if int(s.chip_gen) >= GENERATIONS.size() - 1 else 250 * int(pow(4, int(s.chip_gen)))
	if key in BOARDS:
		return -1 if int(s.chip_gen) < 4 or int(s[key]) >= 4 else 2500 * int(pow(2, int(s[key])))
	if not LIMITS.has(key) or int(s[key]) >= int(LIMITS[key]):
		return -1
	if key in RACK and int(s.chip_gen) == 0:
		return -1
	var growth := 6.0 if key == "clusters" else 1.35 if key == "gpus" else 1.65
	return roundi(float(COSTS[key]) * pow(growth, int(s[key]) - minimum(key)))

static func contract(s: Dictionary) -> Dictionary:
	return EVENTS[int(s.week) % EVENTS.size()]

static func reset_week(s: Dictionary, week: int) -> void:
	if int(s.week) == week:
		return
	s.week = week
	s.event_time = 0.0
	s.attempts = 0
	s.jobs = 0.0
	s.won = false

static func start_event(s: Dictionary) -> bool:
	reset_week(s, week_id())
	if int(s.chip_gen) < 1 or float(s.event_time) > 0.0 or s.won:
		return false
	s.event_time = DURATION
	s.attempts += 1
	s.jobs = 0.0
	return true

static func job_rate(s: Dictionary) -> float:
	if s.chip_gen == 0 or s.shutdown_timer > 0:
		return 0.0
	# GPU racks share the thermal limit, but have their own clock and nodes.
	var capacity := int(s.nodes) * int(s.gpus) * (1.0 + 0.2 * (int(s.boost) - 1))
	return capacity * (0.7 if s.heat > 72.0 else 1.0)

static func _advance_event(s: Dictionary, dt: float) -> int:
	if float(s.event_time) <= 0.0:
		return 0
	var event := contract(s)
	s.jobs = minf(float(event.jobs), float(s.jobs) + job_rate(s) * minf(dt, float(s.event_time)))
	s.event_time = maxf(0.0, float(s.event_time) - dt)
	if float(s.jobs) >= float(event.jobs):
		s.won = true
		s.event_time = 0.0
		return int(event.reward)
	return 0

static func step(s: Dictionary, delta: float, external_heat: float = 0.0, turbo: bool = false) -> int:
	var dt := maxf(0.0, delta)
	reset_week(s, week_id())
	var boosted := float(s.fan_boost) > 0.0
	s.fan_boost = maxf(0.0, float(s.fan_boost) - dt)
	s.fan_cooldown = maxf(0.0, float(s.fan_cooldown) - dt)
	if float(s.shutdown_timer) > 0.0:
		# The event timer keeps running while the GPU queue is stalled.
		s.event_time = maxf(0.0, float(s.event_time) - dt)
		s.shutdown_timer = maxf(0.0, float(s.shutdown_timer) - dt)
		s.heat = move_toward(float(s.heat), 35.0, 18.0 * dt)
		if float(s.shutdown_timer) == 0.0:
			s.heat = minf(float(s.heat), 55.0)
		return 0
	var target := 24.0 + (int(s.cores) - 4) * 8.0 + (int(s.power_lvl) - 1) * 9.0
	target += (int(s.mem_lvl) - 1) * 1.5 - (int(s.cooling_lvl) - 1) * 12.0
	target += (int(s.clock_lvl) - 1) * 2.0 + (int(s.clusters) - 1) * 4.0
	if float(s.event_time) > 0.0:
		target += float(contract(s).heat)
	target += minf(30.0, maxf(0.0, external_heat)) + (18.0 if turbo else 0.0)
	target -= int(s.chip_gen) * 4.0 + (20.0 if boosted else 0.0)
	s.heat = move_toward(float(s.heat), clampf(target, 12.0, 100.0), (5.0 if target > float(s.heat) else 7.0) * dt)
	if float(s.heat) >= 100.0:
		s.shutdown_timer = 4.0
		return _advance_event(s, dt)
	var requests := float(s.request_fraction) + request_rate(s) * dt
	var completed := floori(requests)
	s.request_fraction = requests - completed
	s.submissions = int(s.submissions) + completed
	return completed * token_yield(s) + _advance_event(s, dt)

static func spin_fan(s: Dictionary) -> bool:
	if float(s.fan_cooldown) > 0.0:
		return false
	s.fan_boost = 5.0
	s.fan_cooldown = 12.0
	return true
