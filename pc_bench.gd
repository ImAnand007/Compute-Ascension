extends RefCounted

# Fixed teaching rigs keep a case reproducible at every stage of the idle game.
# Times and power budgets are for this simulator, not measured product specs.
const REWARD := 25
const RIG := {
	"ssd": 0.5, "ram": 16, "needed": 12, "cores": 4, "threads": 1, "clock": 3.0,
	"serial": 10.0, "parallel": 0.0, "gpu_ms": 12.0, "gpu": 1, "heat": 48,
	"psu": 450, "draw": 300, "display": 144, "map_gb": 8
}
# Name, rig field, test value, unit
const PARTS := {
	"ssd": ["FASTER SSD", "ssd", 2.0, "GB/s"],
	"ram": ["MORE RAM", "ram", 32, "GB"],
	"cores": ["MORE CORES", "cores", 8, "cores"],
	"clock": ["FASTER CPU", "clock", 5.0, "GHz"],
	"gpu": ["FASTER GPU", "gpu", 2, "x graphics"],
	"cooling": ["BETTER COOLER", "heat", 58, "% heat"],
	"psu": ["LARGER PSU", "psu", 650, "W"],
	"display": ["FASTER MONITOR", "display", 144, "Hz"]
}
const CASES := [
	{
		"title": "Slow level loads", "goal": "Load 8 GB of map files in 5 seconds or less.",
		"metric": "load_seconds", "target": 5, "rig": {},
		"parts": ["gpu", "ssd", "ram"],
		"hint": "The level needs to move from storage into memory before play starts.",
		"feedback": [
			"The GPU draws each frame. It still waits for the same 8 GB of map files.",
			"At 2 GB/s, the SSD reads 8 GB in 4 seconds. Once the map is loaded, FPS stays the same.",
			"The map already fits in memory. Adding space leaves the SSD reading at 0.5 GB/s."
		]
	},
	{
		"title": "Stutter in the open world", "goal": "Reach 75 FPS while the game needs 12 GB of memory.",
		"metric": "fps", "target": 75, "rig": {"ram": 8},
		"parts": ["ram", "clock", "ssd"],
		"hint": "When data spills out of RAM, the PC pauses to fetch it from the drive. Watch the wait time.",
		"feedback": [
			"All 12 GB now fit in RAM. Removing the storage waits saves 16 ms per frame.",
			"A faster CPU finishes its work sooner, but the PC still waits for missing data every frame.",
			"Faster storage cuts the wait to 4 ms. The game still needs 4 GB more than RAM can hold."
		]
	},
	{
		"title": "Crowded city streets", "goal": "Reach 60 FPS while one CPU thread runs the traffic simulation.",
		"metric": "fps", "target": 60, "rig": {"serial": 25.0},
		"parts": ["cores", "gpu", "clock"],
		"hint": "The CPU updates the world. The GPU draws it. The slower stage sets the frame rate.",
		"feedback": [
			"One thread runs on one core at a time. More idle cores leave traffic updates at 25 ms.",
			"The GPU finishes earlier, then waits for the CPU to calculate the next traffic update.",
			"At 5 GHz the same CPU design runs the traffic thread in 15 ms, fast enough for 60 FPS."
		]
	},
	{
		"title": "Boss fight in 4K", "goal": "Keep the high resolution and reach 60 FPS.",
		"metric": "fps", "target": 60, "rig": {"gpu_ms": 25.0},
		"parts": ["clock", "gpu", "ram"],
		"hint": "At 60 frames per second, each frame has about 16.7 ms. Which stage takes longer?",
		"feedback": [
			"The CPU is already fast enough. The graphics card still needs 25 ms for every frame.",
			"The GPU now draws the same scene in 12.5 ms. The 10 ms CPU stage keeps up.",
			"The game fits in RAM already. The GPU still has to shade all those pixels."
		]
	},
	{
		"title": "Slowdown after ten minutes", "goal": "Restore 60 FPS after the processor heats up.",
		"metric": "fps", "target": 60, "rig": {"serial": 14.0, "heat": 94},
		"parts": ["cooling", "psu", "gpu"],
		"hint": "Above 72% heat, this rig protects the CPU by cutting its clock speed by 30%.",
		"feedback": [
			"Heat falls below the limit. The CPU returns to 3 GHz and finishes its work in 14 ms.",
			"A larger power supply provides spare capacity. The hot CPU still slows itself down.",
			"Graphics finish sooner, but the CPU clock is still reduced to protect it from heat."
		]
	},
	{
		"title": "Power for a new build", "goal": "Leave at least 100 W spare for brief power spikes on this 440 W rig.",
		"metric": "margin", "target": 100, "rig": {"draw": 440},
		"parts": ["ram", "cores", "psu"],
		"hint": "The power supply (PSU) feeds the whole PC. Subtract the load from the rated capacity.",
		"feedback": [
			"RAM holds game data. It cannot raise the power supply's 450 W capacity.",
			"Extra cores can share work, but the power budget still has only 10 W to spare.",
			"The new supply leaves 650 W minus 440 W, or 210 W spare. The same GPU still draws frames at the same rate."
		]
	},
	{
		"title": "Play and stream", "goal": "Reach 60 FPS while eight CPU threads encode a live stream.",
		"metric": "fps", "target": 60, "rig": {"serial": 2.0, "parallel": 28.0, "threads": 8},
		"parts": ["gpu", "cores", "clock"],
		"hint": "The CPU takes 2 ms for game logic plus 28 ms for encoding. Only encoding can be split across cores.",
		"feedback": [
			"These video frames are encoded on the CPU. The graphics card is already keeping up.",
			"Eight cores halve encoding time to 14 ms. Add the 2 ms of game logic for a 16 ms CPU stage.",
			"The higher clock helps, but 18 ms per frame still misses the 16.7 ms budget. Try sharing the work."
		]
	},
	{
		"title": "High refresh racing", "goal": "Show at least 120 complete frames per second on the monitor.",
		"metric": "shown", "target": 120, "rig": {"serial": 7.0, "gpu_ms": 8.0, "display": 60},
		"parts": ["display", "gpu", "clock"],
		"hint": "Rendered FPS counts frames the PC makes. Hertz (Hz) counts how often the screen refreshes.",
		"feedback": [
			"The PC still makes 125 FPS. A 144 Hz display can now show all 125 complete frames each second.",
			"The GPU renders more frames, but a 60 Hz monitor still refreshes only 60 times a second.",
			"The CPU runs faster, but the monitor can still show only 60 complete frames per second."
		]
	}
]

static func run_case(id: int, choice: int = -1) -> Dictionary:
	var task: Dictionary = CASES[id]
	var rig := RIG.duplicate()
	rig.merge(task.rig, true)
	var explanation: String = task.hint
	if choice >= 0:
		var part: Array = PARTS[task.parts[choice]]
		rig[part[1]] = part[2]
		explanation = task.feedback[choice]

	# The parallel time is measured on the stock four cores. A faster clock
	# scales both portions. CPU and GPU work on consecutive frames in parallel.
	var speed: float = rig.clock * (0.7 if rig.heat > 72 else 1.0)
	var workers := mini(rig.cores, rig.threads)
	var cpu_ms: float = (rig.serial + rig.parallel * 4.0 / workers) * 3.0 / speed
	var gpu_ms: float = rig.gpu_ms / rig.gpu
	var stall_ms: float = maxi(0, rig.needed - rig.ram) * 2.0 / rig.ssd
	var fps := 1000.0 / (maxf(cpu_ms, gpu_ms) + stall_ms)
	var result := {
		"rig": rig, "speed": speed, "cpu_ms": snappedf(cpu_ms, 0.01), "gpu_ms": gpu_ms,
		"stall_ms": stall_ms, "load_seconds": rig.map_gb / rig.ssd, "fps": fps,
		"shown": minf(rig.display, fps), "margin": rig.psu - rig.draw, "explanation": explanation
	}
	var score: float = result[task.metric]
	result.passed = score <= task.target if task.metric == "load_seconds" else score >= task.target
	return result

static func first_unsolved(mask: int) -> int:
	for i in CASES.size():
		if not (mask & (1 << i)):
			return i
	return 0

static func claim(state: Dictionary, id: int, choice: int) -> int:
	if id < 0 or id >= CASES.size() or choice < 0 or choice >= 3:
		return 0
	var bit := 1 << id
	if int(state.bench_mask) & bit or not run_case(id, choice).passed:
		return 0
	state.bench_mask = int(state.bench_mask) | bit
	return REWARD
