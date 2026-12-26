# gdlint: disable=max-file-lines,max-line-length
extends Control

const Circuit := preload("res://circuit_model.gd")
const Bench := preload("res://pc_bench.gd")
const UI := preload("res://ui_theme.gd")
const SectionMenu := preload("res://section_menu.gd")
const DashboardSidebar := preload("res://dashboard_sidebar.gd")
const AscensionTitle := preload("res://ascension_title.gd")

const SAVE_PATH = "user://compute_ascension_save.json"
const BACKUP_PATH = "user://compute_ascension_save.bak"
const MAX_OFFLINE_SECONDS = 43200.0
const PANEL = UI.SURFACE
const CYAN = UI.ACCENT
const MUTED = UI.MUTED
const TEXT = UI.TEXT
const GREEN = UI.GREEN
const RED = Color("#ff7885")

const ERAS = [
	{
		"name": "Mechanical Calculators",
		"threshold": 0.0,
		"power": 80.0,
		"cooling": 80.0,
		"voltage": 1.0
	},
	{
		"name": "Transistors & ICs",
		"threshold": 25000.0,
		"power": 1200.0,
		"cooling": 900.0,
		"voltage": 1.1
	},
	{
		"name": "Microcomputers",
		"threshold": 2.5e6,
		"power": 3200.0,
		"cooling": 1800.0,
		"voltage": 1.2
	},
	{
		"name": "Desktop PCs",
		"threshold": 5.0e7,
		"power": 24000.0,
		"cooling": 14000.0,
		"voltage": 1.45
	},
	{
		"name": "High-End Systems",
		"threshold": 5.0e9,
		"power": 60000.0,
		"cooling": 35000.0,
		"voltage": 1.65
	},
	{
		"name": "Workstations",
		"threshold": 5.0e11,
		"power": 180000.0,
		"cooling": 100000.0,
		"voltage": 1.8
	},
	{
		"name": "AI Infrastructure",
		"threshold": 2.0e13,
		"power": 400000.0,
		"cooling": 250000.0,
		"voltage": 2.0
	},
	{
		"name": "Supercomputer Clusters",
		"threshold": 1.0e15,
		"power": 1200000.0,
		"cooling": 1000000.0,
		"voltage": 2.3
	},
	{
		"name": "Experimental Quantum",
		"threshold": 5.0e17,
		"power": 2500000.0,
		"cooling": 2200000.0,
		"voltage": 2.7
	}
]

# id, base cost, geometric growth, production/s, power draw, heat.
const HARDWARE = [
	{
		"id": "relay",
		"name": "Relay Bank",
		"era": 0,
		"cost": 10.0,
		"growth": 1.12,
		"production": 1.2,
		"power": 1.0,
		"heat": 0.6
	},
	{
		"id": "tube",
		"name": "Vacuum Tube Rack",
		"era": 0,
		"cost": 85.0,
		"growth": 1.13,
		"production": 8.5,
		"power": 4.0,
		"heat": 3.0
	},
	{
		"id": "eniac",
		"name": "Room-Sized ENIAC",
		"era": 0,
		"cost": 900.0,
		"growth": 1.14,
		"production": 68.0,
		"power": 22.0,
		"heat": 14.0
	},
	{
		"id": "transistor",
		"name": "Transistor Array",
		"era": 1,
		"cost": 12000.0,
		"growth": 1.13,
		"production": 650.0,
		"power": 12.0,
		"heat": 8.0
	},
	{
		"id": "cpu",
		"name": "Silicon CPU",
		"era": 2,
		"cost": 140000.0,
		"growth": 1.14,
		"production": 5400.0,
		"power": 45.0,
		"heat": 28.0
	},
	{
		"id": "fab",
		"name": "Nanometer Fab",
		"era": 3,
		"cost": 2.2e6,
		"growth": 1.15,
		"production": 48000.0,
		"power": 180.0,
		"heat": 95.0
	},
	{
		"id": "rack",
		"name": "Exascale Rack",
		"era": 7,
		"cost": 4.0e7,
		"growth": 1.14,
		"production": 5.2e5,
		"power": 400.0,
		"heat": 210.0
	},
	{
		"id": "gpu",
		"name": "GPU Supercluster",
		"era": 7,
		"cost": 8.0e8,
		"growth": 1.15,
		"production": 6.8e6,
		"power": 1800.0,
		"heat": 900.0
	},
	{
		"id": "dc",
		"name": "Hyperscale Data Center",
		"era": 7,
		"cost": 2.0e10,
		"growth": 1.15,
		"production": 9.5e7,
		"power": 8500.0,
		"heat": 3800.0
	},
	{
		"id": "qbit",
		"name": "Logical Qubit Lattice",
		"era": 8,
		"cost": 5.0e11,
		"growth": 1.15,
		"production": 1.8e9,
		"power": 15000.0,
		"heat": 2200.0
	},
	{
		"id": "cryo",
		"name": "Dilution Cryostat",
		"era": 8,
		"cost": 1.4e13,
		"growth": 1.15,
		"production": 3.4e10,
		"power": 42000.0,
		"heat": 6000.0
	},
	{
		"id": "ascender",
		"name": "Ascension Engine",
		"era": 8,
		"cost": 4.0e14,
		"growth": 1.16,
		"production": 7.5e11,
		"power": 120000.0,
		"heat": 14000.0
	}
]

const COMPUTER_PARTS = [
	{
		"id": "mech_calc",
		"name": "Mechanical Calculator",
		"era": 0,
		"slot": "calculator",
		"cost": 0.0,
		"description":
		"A hand-cranked stepped-drum calculator performs decimal arithmetic without electricity.",
		"power": 0.0,
		"heat": 0.0,
		"reliability": 0.99,
		"skills": {"arithmetic": 5.0}
	},
	{
		"id": "relay_logic",
		"name": "Relay Logic Board",
		"era": 0,
		"slot": "logic",
		"cost": 140.0,
		"description":
		"Electromechanical relays switch circuits; contacts are slow but visibly demonstrate Boolean logic.",
		"power": 1.0,
		"heat": 0.5,
		"reliability": 0.91,
		"skills": {"logic": 4.0, "programming": 2.0}
	},
	{
		"id": "tube_logic",
		"name": "Vacuum-Tube Logic",
		"era": 0,
		"slot": "logic",
		"cost": 900.0,
		"description":
		"Hot, power-hungry tubes amplify and switch signals. Failed tubes reduce reliability.",
		"power": 35.0,
		"heat": 26.0,
		"reliability": 0.82,
		"skills": {"logic": 14.0, "programming": 4.0}
	},
	{
		"id": "tube_blower",
		"name": "Tube-Bank Cooling Blower",
		"era": 0,
		"slot": "cooler",
		"cost": 600.0,
		"description":
		"A high-volume blower moves heat out of a tube cabinet; it is noisy and less efficient than a heatsink.",
		"cooling": 45.0,
		"power": 5.0,
		"heat": 2.0,
		"reliability": 0.90,
		"skills": {}
	},
	{
		"id": "transistor_gate",
		"name": "Transistor Gate Array",
		"era": 1,
		"slot": "logic",
		"cost": 6000.0,
		"description":
		"Solid-state switches replace fragile tubes, reducing heat while enabling denser logic gates.",
		"power": 2.0,
		"heat": 0.4,
		"reliability": 0.97,
		"skills": {"logic": 24.0, "programming": 8.0}
	},
	{
		"id": "proto_board",
		"name": "Early Circuit Board",
		"era": 1,
		"slot": "board",
		"cost": 12000.0,
		"description":
		"A printed circuit board connects the EC-1 controller and SRAM into a programmable system.",
		"socket": "EC-1",
		"memory_standard": "SRAM",
		"pcie": 0.0,
		"gpu_slots": 0,
		"power": 3.0,
		"heat": 1.0,
		"reliability": 0.96,
		"skills": {"logic": 4.0, "programming": 6.0}
	},
	{
		"id": "sram_pack",
		"name": "Early SRAM Bank",
		"era": 1,
		"slot": "memory",
		"cost": 2500.0,
		"description":
		"Static RAM stores working data close to the logic; capacity and bandwidth are limited.",
		"standard": "SRAM",
		"capacity_gb": 0.004,
		"bandwidth": 0.2,
		"ecc": false,
		"power": 1.0,
		"heat": 0.3,
		"reliability": 0.98,
		"skills": {"programming": 4.0}
	},
	{
		"id": "circuit_psu",
		"name": "80 W Regulated Supply",
		"era": 1,
		"slot": "power",
		"cost": 4000.0,
		"description": "A regulated supply prevents voltage droop as transistor logic switches.",
		"capacity": 80.0,
		"efficiency": 0.78,
		"reliability": 0.95,
		"skills": {}
	},
	{
		"id": "board_fan",
		"name": "Circuit-Board Cooling Fan",
		"era": 1,
		"slot": "cooler",
		"cost": 2500.0,
		"description": "A small fan dissipates up to 25 W from early transistor and IC assemblies.",
		"cooling": 25.0,
		"power": 2.0,
		"heat": 1.0,
		"reliability": 0.95,
		"skills": {}
	},
	{
		"id": "ic_controller",
		"name": "Integrated-Circuit Controller",
		"era": 1,
		"slot": "processor",
		"cost": 15000.0,
		"description":
		"A small 8-bit controller executes stored instructions using a matched EC-1 board.",
		"socket": "EC-1",
		"memory_standard": "SRAM",
		"cores": 1,
		"threads": 1,
		"clock": 0.4,
		"architecture": "8-bit IC",
		"cache_mb": 0.01,
		"power": 8.0,
		"heat": 3.0,
		"reliability": 0.95,
		"skills": {"logic": 12.0, "programming": 25.0, "single": 5.0}
	},
	{
		"id": "micro_cpu",
		"name": "Microprocessor CPU",
		"era": 2,
		"slot": "processor",
		"cost": 25000.0,
		"research_cost": 2,
		"description":
		"An 8-bit single-core CPU fetches instructions from memory; clock speed and cache affect response time.",
		"socket": "M1",
		"memory_standard": "DRAM-1",
		"cores": 1,
		"threads": 1,
		"clock": 0.8,
		"architecture": "8-bit x86",
		"cache_mb": 0.064,
		"power": 18.0,
		"heat": 14.0,
		"reliability": 0.96,
		"skills": {"programming": 55.0, "single": 12.0, "logic": 14.0}
	},
	{
		"id": "micro_board",
		"name": "Microcomputer Motherboard",
		"era": 2,
		"slot": "board",
		"cost": 15000.0,
		"description":
		"The M1 socket, memory controller, ROM and expansion bus let the CPU communicate with peripherals.",
		"socket": "M1",
		"memory_standard": "DRAM-1",
		"pcie": 1.0,
		"gpu_slots": 0,
		"power": 8.0,
		"heat": 4.0,
		"reliability": 0.97,
		"skills": {"programming": 8.0}
	},
	{
		"id": "dram_early",
		"name": "DRAM Module",
		"era": 2,
		"slot": "memory",
		"cost": 8000.0,
		"description":
		"Dynamic RAM holds programs while they run; it must match the motherboard generation.",
		"standard": "DRAM-1",
		"capacity_gb": 0.016,
		"bandwidth": 0.8,
		"ecc": false,
		"power": 2.0,
		"heat": 1.0,
		"reliability": 0.95,
		"skills": {"programming": 12.0, "single": 2.0}
	},
	{
		"id": "rom_storage",
		"name": "ROM Firmware",
		"era": 2,
		"slot": "storage",
		"cost": 1500.0,
		"description":
		"Read-only memory stores firmware and boot instructions; it is not fast working RAM.",
		"bandwidth": 0.3,
		"capacity_gb": 0.001,
		"power": 0.2,
		"heat": 0.1,
		"reliability": 0.99,
		"skills": {"programming": 4.0}
	},
	{
		"id": "floppy_storage",
		"name": "Floppy Disk Drive",
		"era": 2,
		"slot": "storage",
		"cost": 3000.0,
		"description":
		"Removable magnetic disks provide persistent files, far slower than later hard drives.",
		"bandwidth": 0.6,
		"capacity_gb": 0.0014,
		"power": 3.0,
		"heat": 1.0,
		"reliability": 0.92,
		"skills": {"programming": 5.0}
	},
	{
		"id": "crt_display",
		"name": "CRT Display",
		"era": 2,
		"slot": "display",
		"cost": 5000.0,
		"description": "A cathode-ray tube converts video signals into a visible raster image.",
		"power": 45.0,
		"heat": 32.0,
		"reliability": 0.92,
		"skills": {"programming": 2.0}
	},
	{
		"id": "psu_150",
		"name": "150 W Power Supply",
		"era": 2,
		"slot": "power",
		"cost": 7000.0,
		"description":
		"Converts wall power into stable DC rails. The rating must cover the whole system's draw.",
		"capacity": 150.0,
		"efficiency": 0.72,
		"reliability": 0.94,
		"skills": {}
	},
	{
		"id": "fan_40",
		"name": "Basic CPU Fan",
		"era": 2,
		"slot": "cooler",
		"cost": 4000.0,
		"description": "A small heatsink and fan remove up to 40 W of heat from the CPU.",
		"cooling": 40.0,
		"power": 2.0,
		"heat": 1.0,
		"reliability": 0.93,
		"skills": {}
	},
	{
		"id": "desktop_cpu",
		"name": "AMD Ryzen 3 3100",
		"era": 3,
		"slot": "processor",
		"cost": 100000.0,
		"research_cost": 4,
		"description":
		"Four x86-64 cores run eight threads; cache and clock speed improve responsive desktop work.",
		"socket": "AM4",
		"memory_standard": "DDR4",
		"cores": 4,
		"threads": 8,
		"clock": 3.6,
		"architecture": "Zen 2",
		"cache_mb": 16.0,
		"power": 65.0,
		"heat": 65.0,
		"reliability": 0.97,
		"skills":
		{
			"programming": 130.0,
			"single": 45.0,
			"gaming": 38.0,
			"render": 35.0,
			"productivity": 65.0,
			"multitask": 55.0
		}
	},
	{
		"id": "desktop_board",
		"name": "ASUS TUF Gaming B550-PLUS",
		"era": 3,
		"slot": "board",
		"cost": 60000.0,
		"description":
		"AM4 socket and DDR4 memory channels connect the CPU, graphics card, storage and PSU.",
		"socket": "AM4",
		"memory_standard": "DDR4",
		"pcie": 4.0,
		"gpu_slots": 1,
		"power": 12.0,
		"heat": 8.0,
		"reliability": 0.98,
		"skills": {"programming": 10.0, "gaming": 4.0}
	},
	{
		"id": "ddr4_16",
		"name": "Kingston FURY Beast 16 GB DDR4 Kit",
		"era": 3,
		"slot": "memory",
		"cost": 20000.0,
		"description":
		"DDR4 provides a larger, faster working set; the generation must match the board.",
		"standard": "DDR4",
		"capacity_gb": 16.0,
		"bandwidth": 18.0,
		"ecc": false,
		"power": 4.0,
		"heat": 2.0,
		"reliability": 0.98,
		"skills":
		{
			"programming": 18.0,
			"gaming": 14.0,
			"render": 10.0,
			"productivity": 12.0,
			"multitask": 14.0
		}
	},
	{
		"id": "hdd_2tb",
		"name": "2 TB SATA Hard Drive",
		"era": 3,
		"slot": "storage",
		"cost": 10000.0,
		"description":
		"A spinning HDD stores large files cheaply, but seek latency slows project loads.",
		"bandwidth": 4.0,
		"capacity_gb": 2000.0,
		"power": 7.0,
		"heat": 4.0,
		"reliability": 0.94,
		"skills": {"programming": 4.0, "render": 5.0, "productivity": 4.0}
	},
	{
		"id": "sata_ssd",
		"name": "SATA SSD",
		"era": 3,
		"slot": "storage",
		"cost": 25000.0,
		"description":
		"Flash storage removes mechanical seek delays and speeds up boots and project assets.",
		"bandwidth": 22.0,
		"capacity_gb": 1000.0,
		"power": 4.0,
		"heat": 2.0,
		"reliability": 0.98,
		"skills":
		{
			"programming": 18.0,
			"gaming": 12.0,
			"render": 14.0,
			"productivity": 18.0,
			"multitask": 8.0
		}
	},
	{
		"id": "gpu_mid",
		"name": "NVIDIA GeForce RTX 3060 12 GB",
		"era": 3,
		"slot": "graphics",
		"cost": 100000.0,
		"description":
		"A discrete GPU accelerates graphics workloads; its PCIe generation and power draw matter.",
		"pcie": 4.0,
		"power": 170.0,
		"heat": 170.0,
		"reliability": 0.95,
		"skills": {"gaming": 190.0, "render": 95.0}
	},
	{
		"id": "psu_650",
		"name": "650 W ATX Power Supply",
		"era": 3,
		"slot": "power",
		"cost": 30000.0,
		"description":
		"A regulated ATX supply powers CPU and GPU transients; leave capacity headroom.",
		"capacity": 650.0,
		"efficiency": 0.86,
		"reliability": 0.97,
		"skills": {}
	},
	{
		"id": "tower_case",
		"name": "Ventilated ATX Case",
		"era": 3,
		"slot": "case",
		"cost": 12000.0,
		"description":
		"The chassis holds standard parts and adds modest airflow for easier thermal management.",
		"cooling": 30.0,
		"power": 0.0,
		"heat": 0.0,
		"reliability": 0.98,
		"skills": {}
	},
	{
		"id": "air_180",
		"name": "Tower Air Cooler",
		"era": 3,
		"slot": "cooler",
		"cost": 15000.0,
		"description":
		"A large fin stack and fan dissipate up to 180 W without liquid-loop maintenance.",
		"cooling": 180.0,
		"power": 4.0,
		"heat": 2.0,
		"reliability": 0.97,
		"skills": {}
	},
	{
		"id": "intel_12400",
		"name": "Intel Core i5-12400",
		"era": 3,
		"slot": "processor",
		"cost": 125000.0,
		"research_cost": 4,
		"description":
		"Six performance cores handle general computing. This version uses an LGA1700 board.",
		"socket": "LGA1700",
		"memory_standard": "DDR4",
		"cores": 6,
		"threads": 12,
		"clock": 2.5,
		"architecture": "Alder Lake",
		"cache_mb": 18.0,
		"power": 65.0,
		"heat": 65.0,
		"reliability": 0.97,
		"skills":
		{
			"programming": 145.0,
			"single": 55.0,
			"gaming": 45.0,
			"render": 45.0,
			"productivity": 70.0,
			"multitask": 65.0
		}
	},
	{
		"id": "intel_b760",
		"name": "ASUS TUF Gaming B760-PLUS WIFI D4",
		"era": 3,
		"slot": "board",
		"cost": 65000.0,
		"description":
		"An LGA1700 motherboard with DDR4 slots. Check the CPU support list for each processor.",
		"socket": "LGA1700",
		"memory_standard": "DDR4",
		"pcie": 5.0,
		"gpu_slots": 1,
		"power": 12.0,
		"heat": 8.0,
		"reliability": 0.98,
		"skills": {"programming": 10.0, "gaming": 4.0}
	},
	{
		"id": "desk_keyboard",
		"name": "Logitech K120 USB Keyboard",
		"era": 3,
		"slot": "keyboard",
		"cost": 5000.0,
		"description":
		"A USB keyboard sends key presses to the computer for text entry and commands.",
		"reliability": 0.99,
		"skills": {"productivity": 2.0}
	},
	{
		"id": "desk_mouse",
		"name": "Logitech M100 Optical Mouse",
		"era": 3,
		"slot": "mouse",
		"cost": 4000.0,
		"description": "An optical sensor tracks movement and sends pointer input over USB.",
		"reliability": 0.99,
		"skills": {"productivity": 2.0}
	},
	{
		"id": "enthusiast_cpu",
		"name": "AMD Ryzen 9 9950X",
		"era": 4,
		"slot": "processor",
		"cost": 2000000.0,
		"research_cost": 10,
		"description":
		"Sixteen Zen 5 cores and 32 threads balance high clock speed with parallel gaming and rendering.",
		"socket": "AM5",
		"memory_standard": "DDR5",
		"cores": 16,
		"threads": 32,
		"clock": 5.7,
		"architecture": "Zen 5",
		"cache_mb": 64.0,
		"power": 170.0,
		"heat": 170.0,
		"reliability": 0.98,
		"skills":
		{
			"programming": 420.0,
			"single": 260.0,
			"gaming": 340.0,
			"render": 280.0,
			"productivity": 210.0,
			"multitask": 260.0
		}
	},
	{
		"id": "enthusiast_board",
		"name": "ASUS ROG Crosshair X870E Hero",
		"era": 4,
		"slot": "board",
		"cost": 1000000.0,
		"description":
		"AM5, DDR5 and PCIe 5.0 provide high bandwidth; two physical GPU slots support multi-card jobs.",
		"socket": "AM5",
		"memory_standard": "DDR5",
		"pcie": 5.0,
		"gpu_slots": 2,
		"power": 20.0,
		"heat": 12.0,
		"reliability": 0.98,
		"skills": {"programming": 18.0, "gaming": 20.0, "render": 18.0}
	},
	{
		"id": "ddr5_32",
		"name": "Kingston FURY Beast 32 GB DDR5 Kit",
		"era": 4,
		"slot": "memory",
		"cost": 100000.0,
		"description":
		"DDR5 increases bandwidth for modern GPUs and larger projects; it cannot fit a DDR4 board.",
		"standard": "DDR5",
		"capacity_gb": 32.0,
		"bandwidth": 48.0,
		"ecc": false,
		"power": 5.0,
		"heat": 3.0,
		"reliability": 0.98,
		"skills":
		{
			"programming": 28.0,
			"gaming": 38.0,
			"render": 32.0,
			"productivity": 22.0,
			"multitask": 30.0
		}
	},
	{
		"id": "nvme_gen4",
		"name": "PCIe 4.0 NVMe SSD",
		"era": 4,
		"slot": "storage",
		"cost": 400000.0,
		"description":
		"NVMe uses PCIe lanes for high queue-depth throughput; the board must expose a compatible link.",
		"pcie": 4.0,
		"bandwidth": 130.0,
		"capacity_gb": 2000.0,
		"power": 8.0,
		"heat": 5.0,
		"reliability": 0.98,
		"skills":
		{
			"programming": 45.0,
			"gaming": 35.0,
			"render": 60.0,
			"productivity": 40.0,
			"multitask": 28.0
		}
	},
	{
		"id": "gpu_gaming",
		"name": "NVIDIA GeForce RTX 4090 24 GB",
		"era": 4,
		"slot": "graphics",
		"cost": 3000000.0,
		"description":
		"A large PCIe 4.0 GPU accelerates ray tracing and rendering; it is not an AI training accelerator.",
		"pcie": 4.0,
		"power": 450.0,
		"heat": 450.0,
		"reliability": 0.96,
		"skills": {"gaming": 720.0, "render": 480.0}
	},
	{
		"id": "psu_850",
		"name": "850 W 80-Plus PSU",
		"era": 4,
		"slot": "power",
		"cost": 250000.0,
		"description":
		"An efficient supply with transient headroom prevents high-end CPU/GPU brownouts.",
		"capacity": 850.0,
		"efficiency": 0.92,
		"reliability": 0.98,
		"skills": {}
	},
	{
		"id": "liquid_450",
		"name": "360 mm Liquid Cooler",
		"era": 4,
		"slot": "cooler",
		"cost": 350000.0,
		"description":
		"A pump and radiator move up to 450 W of heat away from high-power desktop parts.",
		"cooling": 450.0,
		"power": 8.0,
		"heat": 4.0,
		"reliability": 0.96,
		"skills": {}
	},
	{
		"id": "display_4k",
		"name": "ASUS ROG Swift PG32UQ",
		"era": 4,
		"slot": "display",
		"cost": 180000.0,
		"description":
		"A high-refresh 4K panel displays detailed game frames; resolution increases GPU rendering work.",
		"resolution": "4K HDR",
		"power": 55.0,
		"heat": 40.0,
		"reliability": 0.98,
		"skills": {"gaming": 30.0, "render": 5.0}
	},
	{
		"id": "npu_inference",
		"name": "Desktop NPU",
		"era": 4,
		"slot": "accelerator",
		"cost": 350000.0,
		"description":
		"A low-power neural processor excels at supported inference models, not graphics or training.",
		"ai_type": "inference",
		"power": 40.0,
		"heat": 35.0,
		"reliability": 0.98,
		"skills": {"infer": 500.0}
	},
	{
		"id": "workstation_cpu",
		"name": "64-Core Workstation CPU",
		"era": 5,
		"slot": "processor",
		"cost": 15000000.0,
		"research_cost": 18,
		"description":
		"A 64-core, 128-thread workstation CPU supports ECC memory for reliable long-running simulations.",
		"socket": "TRX",
		"memory_standard": "DDR5-ECC",
		"ecc_required": true,
		"cores": 64,
		"threads": 128,
		"clock": 4.2,
		"architecture": "Zen Threadripper",
		"cache_mb": 256.0,
		"power": 350.0,
		"heat": 350.0,
		"reliability": 0.99,
		"skills":
		{
			"programming": 900.0,
			"single": 300.0,
			"render": 760.0,
			"cluster": 120.0,
			"productivity": 500.0,
			"multitask": 850.0
		}
	},
	{
		"id": "workstation_board",
		"name": "TRX Workstation Board",
		"era": 5,
		"slot": "board",
		"cost": 5000000.0,
		"description":
		"The TRX socket exposes many PCIe lanes and supports DDR5-ECC and up to four accelerators.",
		"socket": "TRX",
		"memory_standard": "DDR5-ECC",
		"ecc": true,
		"pcie": 5.0,
		"gpu_slots": 4,
		"power": 45.0,
		"heat": 25.0,
		"reliability": 0.99,
		"skills": {"programming": 35.0, "render": 30.0}
	},
	{
		"id": "ecc_ddr5",
		"name": "256 GB DDR5 ECC Kit",
		"era": 5,
		"slot": "memory",
		"cost": 2000000.0,
		"description":
		"Error-correcting memory detects and fixes bit flips during long scientific and rendering jobs.",
		"standard": "DDR5-ECC",
		"capacity_gb": 256.0,
		"bandwidth": 90.0,
		"ecc": true,
		"power": 18.0,
		"heat": 12.0,
		"reliability": 0.999,
		"skills":
		{
			"programming": 120.0,
			"render": 160.0,
			"cluster": 50.0,
			"productivity": 55.0,
			"multitask": 80.0
		}
	},
	{
		"id": "pro_gpu",
		"name": "Professional GPU",
		"era": 5,
		"slot": "graphics",
		"cost": 12000000.0,
		"description":
		"A workstation GPU has validated drivers and large buffers for complex CAD and video-render workloads.",
		"pcie": 5.0,
		"power": 600.0,
		"heat": 600.0,
		"reliability": 0.99,
		"skills": {"gaming": 520.0, "render": 1100.0}
	},
	{
		"id": "psu_1600",
		"name": "1600 W Workstation PSU",
		"era": 5,
		"slot": "power",
		"cost": 800000.0,
		"description":
		"A high-capacity PSU supplies multiple GPUs and CPU loads with safe operating margin.",
		"capacity": 1600.0,
		"efficiency": 0.94,
		"reliability": 0.99,
		"skills": {}
	},
	{
		"id": "liquid_1200",
		"name": "Workstation Liquid Loop",
		"era": 5,
		"slot": "cooler",
		"cost": 1000000.0,
		"description":
		"A maintained multi-radiator loop removes up to 1,200 W from a workstation build.",
		"cooling": 1200.0,
		"power": 18.0,
		"heat": 8.0,
		"reliability": 0.98,
		"skills": {}
	},
	{
		"id": "server_cpu",
		"name": "96-Core Server CPU",
		"era": 6,
		"slot": "processor",
		"cost": 40000000.0,
		"research_cost": 35,
		"description":
		"A 96-core, 192-thread server processor provides many memory channels and supports ECC DDR5.",
		"socket": "SP5",
		"memory_standard": "DDR5-ECC",
		"ecc_required": true,
		"cores": 96,
		"threads": 192,
		"clock": 3.4,
		"architecture": "Zen server",
		"cache_mb": 384.0,
		"power": 400.0,
		"heat": 400.0,
		"reliability": 0.995,
		"skills":
		{
			"programming": 1100.0,
			"render": 900.0,
			"train": 80.0,
			"infer": 90.0,
			"cluster": 300.0,
			"productivity": 600.0,
			"multitask": 1200.0
		}
	},
	{
		"id": "server_board",
		"name": "SP5 Server Motherboard",
		"era": 6,
		"slot": "board",
		"cost": 20000000.0,
		"description":
		"The SP5 board supports DDR5-ECC, PCIe 5.0 accelerators and high-speed server interconnects.",
		"socket": "SP5",
		"memory_standard": "DDR5-ECC",
		"ecc": true,
		"pcie": 5.0,
		"gpu_slots": 4,
		"power": 60.0,
		"heat": 35.0,
		"reliability": 0.995,
		"skills": {"programming": 50.0, "cluster": 120.0}
	},
	{
		"id": "ml_gpu",
		"name": "HBM Machine-Learning GPU",
		"era": 6,
		"slot": "accelerator",
		"cost": 80000000.0,
		"research_cost": 45,
		"description":
		"This purpose-built GPU trains supported tensor models; it needs HBM and a PCIe 5.0 host.",
		"ai_type": "training",
		"requires_hbm": true,
		"pcie": 5.0,
		"power": 700.0,
		"heat": 700.0,
		"reliability": 0.99,
		"skills": {"train": 2600.0, "infer": 700.0}
	},
	{
		"id": "tpu_pod",
		"name": "Tensor Processing Unit Pod",
		"era": 6,
		"slot": "accelerator",
		"cost": 100000000.0,
		"description":
		"A matrix-specialized TPU trains compatible tensor graphs; it does not speed ordinary desktop games.",
		"ai_type": "training",
		"requires_hbm": true,
		"pcie": 5.0,
		"power": 900.0,
		"heat": 850.0,
		"reliability": 0.99,
		"skills": {"train": 3800.0, "infer": 250.0}
	},
	{
		"id": "server_npu",
		"name": "Server Inference NPU",
		"era": 6,
		"slot": "accelerator",
		"cost": 30000000.0,
		"description":
		"A low-latency NPU serves quantized inference models efficiently; it is not a training processor.",
		"ai_type": "inference",
		"power": 250.0,
		"heat": 200.0,
		"reliability": 0.995,
		"skills": {"infer": 2800.0}
	},
	{
		"id": "hbm_stack",
		"name": "HBM2e Memory Stack",
		"era": 6,
		"slot": "hbm",
		"cost": 70000000.0,
		"description":
		"High-bandwidth memory sits beside the accelerator die and feeds tensor processors quickly.",
		"capacity_gb": 64.0,
		"bandwidth": 1200.0,
		"power": 120.0,
		"heat": 100.0,
		"reliability": 0.99,
		"skills": {"train": 450.0, "infer": 280.0}
	},
	{
		"id": "server_fabric",
		"name": "Server Interconnect Adapter",
		"era": 6,
		"slot": "interconnect",
		"cost": 10000000.0,
		"description":
		"A low-latency fabric adapter connects accelerator and storage traffic between server nodes.",
		"bandwidth": 800.0,
		"power": 90.0,
		"heat": 55.0,
		"reliability": 0.99,
		"skills": {"cluster": 130.0}
	},
	{
		"id": "compute_node",
		"name": "Compute Node",
		"era": 7,
		"slot": "node",
		"cost": 500000000.0,
		"research_cost": 80,
		"description":
		"A rack-mount node combines CPUs and GPUs into a unit that can run parallel jobs.",
		"node_count": 8,
		"power": 2400.0,
		"heat": 1800.0,
		"reliability": 0.995,
		"skills": {"cluster": 1200.0, "render": 300.0, "train": 500.0}
	},
	{
		"id": "cluster_fabric",
		"name": "High-Speed Cluster Fabric",
		"era": 7,
		"slot": "interconnect",
		"cost": 100000000.0,
		"description":
		"A high-bandwidth, low-latency switch lets nodes exchange distributed simulation data.",
		"bandwidth": 3200.0,
		"power": 450.0,
		"heat": 300.0,
		"reliability": 0.995,
		"skills": {"cluster": 1800.0}
	},
	{
		"id": "server_rack",
		"name": "42U Compute Rack",
		"era": 7,
		"slot": "rack",
		"cost": 100000000.0,
		"description":
		"A rack organizes nodes, cabling and redundant power distribution for serviceability.",
		"power": 120.0,
		"heat": 60.0,
		"reliability": 0.99,
		"skills": {"cluster": 200.0}
	},
	{
		"id": "facility_power",
		"name": "Data-Center Power Plant",
		"era": 7,
		"slot": "facility",
		"cost": 200000000.0,
		"description":
		"Facility transformers and distribution raise the site's available power by 1 MW.",
		"facility_power": 1000000.0,
		"facility_cooling": 10000.0,
		"reliability": 0.99,
		"skills": {"cluster": 100.0}
	},
	{
		"id": "distributed_storage",
		"name": "Distributed Storage Array",
		"era": 7,
		"slot": "storage",
		"cost": 250000000.0,
		"description":
		"Replicated storage stripes data across nodes, increasing throughput and resilience.",
		"bandwidth": 1100.0,
		"capacity_gb": 1000000.0,
		"power": 800.0,
		"heat": 450.0,
		"reliability": 0.998,
		"skills": {"cluster": 420.0, "render": 100.0}
	},
	{
		"id": "facility_cooling",
		"name": "Liquid-Cooled Rack Loop",
		"era": 7,
		"slot": "cooler",
		"cost": 150000000.0,
		"description":
		"Direct-to-chip liquid cooling removes up to 25 kW from a dense compute rack.",
		"cooling": 25000.0,
		"power": 180.0,
		"heat": 80.0,
		"reliability": 0.99,
		"skills": {}
	},
	{
		"id": "hybrid_cpu",
		"name": "Hybrid Classical Controller",
		"era": 8,
		"slot": "processor",
		"cost": 80000000000.0,
		"description":
		"A classical CPU prepares inputs, checks results and orchestrates a narrow quantum subroutine.",
		"socket": "Q-H",
		"memory_standard": "DDR5",
		"cores": 32,
		"threads": 64,
		"clock": 4.0,
		"architecture": "Hybrid control CPU",
		"cache_mb": 128.0,
		"power": 220.0,
		"heat": 220.0,
		"reliability": 0.995,
		"skills": {"programming": 1800.0, "single": 600.0, "quantum": 100.0}
	},
	{
		"id": "hybrid_board",
		"name": "Quantum Control Motherboard",
		"era": 8,
		"slot": "board",
		"cost": 40000000000.0,
		"description":
		"The Q-H control board links classical memory and CPU to the quantum processor interface.",
		"socket": "Q-H",
		"memory_standard": "DDR5",
		"pcie": 5.0,
		"gpu_slots": 0,
		"power": 80.0,
		"heat": 45.0,
		"reliability": 0.995,
		"skills": {"programming": 120.0, "quantum": 80.0}
	},
	{
		"id": "qpu_early",
		"name": "Research Qubit Processor",
		"era": 8,
		"slot": "qpu",
		"cost": 500000000000.0,
		"research_cost": 120,
		"requires_cryo": true,
		"description":
		"A small experimental QPU solves only selected quantum kernels and requires cryogenic isolation.",
		"power": 8000.0,
		"heat": 6000.0,
		"reliability": 0.82,
		"skills": {"quantum": 1800.0}
	},
	{
		"id": "quantum_psu",
		"name": "500 kW Quantum Facility Feed",
		"era": 8,
		"slot": "power",
		"cost": 200000000000.0,
		"description":
		"A dedicated facility feed supplies the cryostat and qubit control electronics.",
		"capacity": 500000.0,
		"efficiency": 0.96,
		"reliability": 0.99,
		"skills": {}
	},
	{
		"id": "cryostat",
		"name": "Dilution Refrigerator",
		"era": 8,
		"slot": "cooler",
		"cost": 200000000000.0,
		"description":
		"A cryostat keeps qubits near millikelvin temperatures; vibration and heat leaks hurt coherence.",
		"cooling": 300000.0,
		"power": 180000.0,
		"heat": 5000.0,
		"reliability": 0.94,
		"skills": {"quantum": 450.0}
	},
	{
		"id": "qec_stack",
		"name": "Quantum Error-Correction Stack",
		"era": 8,
		"slot": "error_correction",
		"cost": 300000000000.0,
		"description":
		"Redundant physical qubits and classical decoding detect errors before a result is trusted.",
		"power": 30000.0,
		"heat": 16000.0,
		"reliability": 0.97,
		"skills": {"quantum": 2600.0}
	}
]

const COMPUTER_WORKLOADS = [
	{
		"id": "manual_arithmetic",
		"name": "Manual Arithmetic Contract",
		"era": 0,
		"focus": "arithmetic",
		"base_reward": 35.0,
		"research": 1,
		"required_slots": ["calculator"],
		"description":
		"Solve a batch of decimal calculations. A mechanical calculator helps, but no powered system is required."
	},
	{
		"id": "logic_circuit",
		"name": "Logic-Gate Design",
		"era": 1,
		"focus": "logic",
		"base_reward": 450.0,
		"research": 2,
		"required_slots": ["logic", "board", "memory", "power", "cooler"],
		"description":
		"Test a Boolean circuit. Relays are slow; transistor gates switch faster and fail less often."
	},
	{
		"id": "micro_program",
		"name": "Microcomputer Program",
		"era": 2,
		"focus": "programming",
		"base_reward": 3200.0,
		"research": 3,
		"required_slots": ["processor", "board", "memory", "storage", "power", "cooler"],
		"description":
		"Compile and run a stored program. Socket, RAM generation, PSU and cooling must all match."
	},
	{
		"id": "desktop_gaming",
		"name": "Desktop Gaming Benchmark",
		"era": 3,
		"focus": "gaming",
		"base_reward": 18000.0,
		"research": 4,
		"required_slots":
		[
			"processor",
			"board",
			"memory",
			"storage",
			"display",
			"case",
			"graphics",
			"power",
			"cooler"
		],
		"description":
		"Measure frame throughput. GPU compute, CPU single-thread speed, memory and storage all affect the result."
	},
	{
		"id": "productivity_suite",
		"name": "Desktop Productivity Suite",
		"era": 3,
		"focus": "productivity",
		"base_reward": 15000.0,
		"research": 4,
		"required_slots":
		["processor", "board", "memory", "storage", "display", "case", "power", "cooler"],
		"description":
		"Compile code and process office workloads; CPU responsiveness, memory and storage latency matter."
	},
	{
		"id": "multitask_stress",
		"name": "High-End Multitasking Stress Test",
		"era": 4,
		"focus": "multitask",
		"base_reward": 52000.0,
		"research": 5,
		"required_slots":
		["processor", "board", "memory", "storage", "display", "case", "power", "cooler"],
		"description":
		"Run several large workloads at once. Thread count and memory capacity keep parallel jobs responsive."
	},
	{
		"id": "high_end_render",
		"name": "High-End Rendering Job",
		"era": 4,
		"focus": "render",
		"base_reward": 90000.0,
		"research": 6,
		"required_slots":
		[
			"processor",
			"board",
			"memory",
			"storage",
			"display",
			"case",
			"graphics",
			"power",
			"cooler"
		],
		"description":
		"Render a complex scene; fast NVMe and a well-cooled GPU sustain the full workload."
	},
	{
		"id": "workstation_sim",
		"name": "Scientific Workstation Simulation",
		"era": 5,
		"focus": "render",
		"base_reward": 450000.0,
		"research": 10,
		"required_slots":
		["processor", "board", "memory", "storage", "graphics", "graphics2", "power", "cooler"],
		"requires_ecc": true,
		"description":
		"Run a long numerical simulation. ECC RAM reduces silent errors; two compatible pro GPUs and many CPU threads accelerate it."
	},
	{
		"id": "ai_training",
		"name": "AI Model Training",
		"era": 6,
		"focus": "train",
		"base_reward": 1800000.0,
		"research": 14,
		"required_slots":
		["processor", "board", "memory", "storage", "accelerator", "hbm", "power", "cooler"],
		"specialized": "training",
		"description":
		"Train a tensor model. Only a training-class ML GPU or TPU with HBM earns the accelerator bonus."
	},
	{
		"id": "ai_inference",
		"name": "AI Inference Service",
		"era": 6,
		"focus": "infer",
		"base_reward": 850000.0,
		"research": 12,
		"required_slots": ["processor", "board", "memory", "accelerator", "power", "cooler"],
		"specialized": "inference",
		"description":
		"Serve a trained model. NPUs optimize supported inference; a training-only TPU is not rewarded here."
	},
	{
		"id": "cluster_sim",
		"name": "Distributed Supercomputer Run",
		"era": 7,
		"focus": "cluster",
		"base_reward": 8000000.0,
		"research": 22,
		"required_slots":
		[
			"processor",
			"board",
			"node",
			"interconnect",
			"rack",
			"facility",
			"storage",
			"power",
			"cooler"
		],
		"description":
		"Scale a parallel physics model across nodes; fabric bandwidth, storage, rack and facility power are bottlenecks."
	},
	{
		"id": "quantum_kernel",
		"name": "Hybrid Quantum Chemistry Kernel",
		"era": 8,
		"focus": "quantum",
		"base_reward": 50000000.0,
		"research": 35,
		"required_slots":
		["processor", "board", "memory", "qpu", "cooler", "error_correction", "power"],
		"description":
		"Test a narrow hybrid chemistry kernel. Qubits need cryogenics and error correction; classical CPUs still orchestrate the job."
	}
]

const MILESTONES = [10, 25, 50, 100, 200]

const RESEARCH = [
	{
		"id": "cp1",
		"name": "Parallel Pipelines",
		"branch": "Compute",
		"cost": 60.0,
		"requires": "",
		"description": "Increase compute output by 50%."
	},
	{
		"id": "cp2",
		"name": "Vector Processing",
		"branch": "Compute",
		"cost": 4000.0,
		"requires": "cp1",
		"description": "Double compute output."
	},
	{
		"id": "cp3",
		"name": "Self-Optimizing Kernels",
		"branch": "Compute",
		"cost": 2.5e6,
		"requires": "cp2",
		"description": "Triple compute output."
	},
	{
		"id": "pc1",
		"name": "Liquid Cooling",
		"branch": "Power & Cooling",
		"cost": 90.0,
		"requires": "",
		"description": "Increase power and cooling capacity by 50%."
	},
	{
		"id": "pc2",
		"name": "High-Voltage Bus",
		"branch": "Power & Cooling",
		"cost": 8000.0,
		"requires": "pc1",
		"description": "Double grid capacity and improve voltage."
	},
	{
		"id": "pc3",
		"name": "Superconducting Grid",
		"branch": "Power & Cooling",
		"cost": 1.5e7,
		"requires": "pc2",
		"description": "Triple grid capacity; reduce heat penalties."
	},
	{
		"id": "au1",
		"name": "Scheduler Daemon",
		"branch": "Automation",
		"cost": 250.0,
		"requires": "",
		"description": "Unlock automatic single-unit purchasing."
	},
	{
		"id": "au2",
		"name": "Predictive Allocator",
		"branch": "Automation",
		"cost": 2200.0,
		"requires": "au1",
		"description": "Automatic purchasing can buy ten units at a time."
	},
	{
		"id": "au3",
		"name": "Autonomous Fabrication",
		"branch": "Automation",
		"cost": 9.0e5,
		"requires": "au2",
		"description": "Automatic purchasing buys the maximum affordable batch."
	},
	{
		"id": "ar1",
		"name": "Signal Cartography",
		"branch": "Artifacts",
		"cost": 1.0e5,
		"requires": "cp2",
		"description": "Find artifacts 25% more often."
	},
	{
		"id": "ar2",
		"name": "Resonance Mapping",
		"branch": "Artifacts",
		"cost": 3.0e6,
		"requires": "pc2",
		"description": "Improve artifact bonuses by 25%."
	},
	{
		"id": "ar3",
		"name": "Relic Synthesis",
		"branch": "Artifacts",
		"cost": 1.0e13,
		"requires": "ar1",
		"description": "Improve artifact bonuses by another 50%."
	}
]

const SPECIALISTS = [
	{
		"id": "scientist",
		"name": "Dr. Ada",
		"role": "Research scientist",
		"cost": 1200.0,
		"passive": 0.08,
		"active_name": "Insight Burst",
		"active": "surge",
		"duration": 30.0,
		"cooldown": 180.0,
		"description": "+8% compute per specialist; doubles output briefly."
	},
	{
		"id": "engineer",
		"name": "Morgan Volt",
		"role": "Power engineer",
		"cost": 6500.0,
		"passive": 0.12,
		"active_name": "Emergency Cooling",
		"active": "cooling",
		"duration": 25.0,
		"cooldown": 150.0,
		"description": "+12% cooling per specialist; sharply reduces heat briefly."
	},
	{
		"id": "analyst",
		"name": "Lin Qubit",
		"role": "Quantum analyst",
		"cost": 45000.0,
		"passive": 0.10,
		"active_name": "Core Forecast",
		"active": "cores",
		"duration": 35.0,
		"cooldown": 210.0,
		"description": "+10% compute per specialist; boosts prestige gain briefly."
	}
]

const EXPEDITIONS = [
	{
		"id": "survey",
		"name": "Signal Survey",
		"duration": 20.0,
		"reward": 45.0,
		"artifact_chance": 0.45,
		"cost": 0.0
	},
	{
		"id": "deep_scan",
		"name": "Deep-Space Scan",
		"duration": 60.0,
		"reward": 180.0,
		"artifact_chance": 0.75,
		"cost": 2500.0
	},
	{
		"id": "rift",
		"name": "Quantum Rift Dive",
		"duration": 180.0,
		"reward": 650.0,
		"artifact_chance": 1.0,
		"cost": 250000.0
	}
]

const ARTIFACTS = [
	{
		"id": "compute",
		"name": "Mnemonic Shard",
		"description": "+35% compute production.",
		"bonus": 0.35
	},
	{
		"id": "cooling",
		"name": "Frosted Singularity",
		"description": "+40% cooling capacity.",
		"bonus": 0.40
	},
	{"id": "power", "name": "Voltaic Relic", "description": "+40% power capacity.", "bonus": 0.40},
	{"id": "cores", "name": "Core Prism", "description": "+25% Quantum Core gain.", "bonus": 0.25}
]

const CHALLENGES = [
	{
		"id": "boot",
		"name": "Cold Boot",
		"goal": 1000.0,
		"reward": 1.0,
		"description": "Earn 1,000 compute in one run. Production is reduced by 25%."
	},
	{
		"id": "thermal",
		"name": "Thermal Throttle",
		"goal": 1.0e6,
		"reward": 8.0,
		"description": "Earn 1 million compute in one run. Cooling is reduced by 40%."
	},
	{
		"id": "quantum",
		"name": "Coherence Window",
		"goal": 1.0e9,
		"reward": 40.0,
		"description": "Earn 1 billion compute in one run. Turbo mode is disabled."
	}
]

const PRESTIGE_UPGRADES = [
	{
		"id": "core_compute",
		"name": "Entangled Instructions",
		"cost": 2.0,
		"description": "+25% compute per level."
	},
	{
		"id": "core_grid",
		"name": "Zero-Point Grid",
		"cost": 3.0,
		"description": "+30% power and cooling per level."
	},
	{
		"id": "core_start",
		"name": "Warm Start",
		"cost": 5.0,
		"description": "Start each reboot with 25% more compute per level."
	}
]

const DESK_ROLES = {
	"calculator":
	[
		"Mechanical calculator",
		"A hand-operated mechanism performs arithmetic. Run a starter contract to earn credits and engineering research."
	],
	"logic":
	[
		"Logic unit",
		"Relays, tubes and transistors implement the switching operations behind digital logic."
	],
	"processor":
	[
		"CPU / processor",
		"The CPU executes instructions. Match its socket and memory controller to the motherboard."
	],
	"board":
	[
		"Motherboard",
		"The main circuit board connects the CPU, RAM, storage and expansion devices. Check the socket and memory standard."
	],
	"memory":
	[
		"RAM / memory",
		"RAM holds the working data programs use. DDR generations have different slots and must match the board."
	],
	"storage":
	[
		"Storage",
		"Storage retains files without power. HDDs, SATA SSDs and NVMe drives offer different capacity and latency."
	],
	"graphics":
	[
		"Graphics card / GPU",
		"A GPU runs many parallel operations for graphics and rendering. Check the expansion slot, power and cooling."
	],
	"graphics2":
	[
		"Second graphics slot",
		"A second card needs an available board slot, enough power and adequate cooling."
	],
	"power":
	[
		"Power supply / PSU",
		"The power supply converts wall power into regulated DC. Its capacity must cover the installed system."
	],
	"cooler":
	[
		"Cooling",
		"Fans, heatsinks and liquid loops move heat away from components. Compare cooling capacity with the heat load."
	],
	"display":
	[
		"Monitor",
		"The monitor displays the computer's output. Resolution and refresh rate affect the viewing experience."
	],
	"keyboard": ["Keyboard", "A keyboard sends keystrokes to the computer for text and commands."],
	"mouse": ["Mouse", "A mouse measures movement and sends pointer input to the computer."],
	"case":
	["Computer case", "The case protects components and provides mounting space and airflow."],
	"accelerator":
	[
		"AI accelerator / NPU",
		"Specialized accelerators perform supported machine-learning operations efficiently. A TPU is a tensor-focused accelerator."
	],
	"accelerator2":
	["Second accelerator", "Install a second accelerator for supported parallel workloads."],
	"hbm":
	[
		"High-bandwidth memory",
		"HBM sits close to an accelerator and supplies a wide, high-throughput memory interface."
	],
	"interconnect":
	["Interconnect", "The interconnect moves data between compute nodes in a cluster."],
	"node": ["Compute node", "A node is an individual computer in a larger compute cluster."],
	"rack": ["Compute rack", "Racks hold servers and supporting equipment in a shared enclosure."],
	"facility":
	[
		"Facility infrastructure",
		"Large installations need dedicated electrical and cooling infrastructure."
	],
	"qpu":
	[
		"Quantum processor",
		"A QPU operates on qubits and needs specialized control and environmental support."
	],
	"error_correction":
	[
		"Quantum error correction",
		"Error correction uses redundant physical qubits and decoding to protect logical information."
	]
}


var state = {}
var current_tab = "workshop"
var _desk_panel
var _tab_buttons = {}
var _tick_accumulator = 0.0
var _save_accumulator = 0.0
var _pulse = 0.0
var _notice = ""
var _last_saved_unix = 0
var _last_rate = {"m": 0.0, "e": 0}
var _power_draw = 0.0
var _heat_load = 0.0
var _power_capacity = 80.0
var _cooling_capacity = 80.0
var _grid_factor = 1.0
var _thermal_throttle_factor = 1.0
var _coherence = 1.0
var _dynamic_labels = {}
var _hardware_labels = {}
var _hardware_buttons = {}
var _research_labels = {}
var _research_buttons = {}
var _specialist_labels = {}
var _specialist_buttons = {}
var _expedition_labels = {}
var _expedition_buttons = {}
var _challenge_labels = {}
var _challenge_buttons = {}
var _prestige_labels = {}
var _prestige_buttons = {}
var _mode_buttons = {}
var _left_sidebar
var _right_sidebar
var _section_menu
var _fallback_row
var _fallback_resources
var _fallback_missions
var _dashboard_drawer
var _drawer_sidebar
var _title_display
var _header_lifetime
var _fallback_menu
var _dashboard_row
var _root_column
var _header_era
var _header_wallet
var _header_rate
var _header_cores
var _notice_label
var _page_body
var _page_stack
var _settings_buttons = {}
var _telemetry_bars = []
var _component_labels = {}
var _component_buttons = {}
var _project_labels = {}
var _project_buttons = {}
var _assembly_status_label
var _assembly_rating_label
var _assembly_health_label
var _computer_research_label
var _lab_automation_button
var _computer_auto_elapsed = 0.0
var _test_summary = "Self-tests pending"
var _test_passed = 0
var _test_total = 0


func _ready():
	randomize()
	theme = UI.create_theme()
	state = _default_state()
	_load_game()
	_recalculate_grid()
	_run_self_tests()
	_build_ui()
	_refresh_ui()
	set_process(true)


func _draw() -> void:
	# A restrained backdrop keeps the workspace distinct from the surrounding chrome.
	draw_rect(Rect2(Vector2.ZERO, size), UI.BACKGROUND)
	for x in range(0, int(size.x), 32):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.45, 0.57, 0.76, 0.035))
	for y in range(0, int(size.y), 32):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.45, 0.57, 0.76, 0.035))


func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_game()


func _process(delta):
	_pulse += delta
	_tick_accumulator += delta
	_save_accumulator += delta
	if _tick_accumulator >= 1.0:
		var elapsed = min(_tick_accumulator, 5.0)
		_tick_accumulator = 0.0
		_tick(elapsed)
		_refresh_ui()
	if state.get("settings", {}).get("autosave", true) and _save_accumulator >= 30.0:
		_save_accumulator = 0.0
		_save_game()
	if is_instance_valid(_header_era):
		var pulse_strength = 0.88 + 0.12 * sin(_pulse * 2.2)
		_header_era.modulate = Color(0.75 + 0.25 * pulse_strength, 0.92, 1.0, 1.0)
		_update_telemetry_animation()


func _default_state():
	return {
		"version": 1,
		"credits": _bn_from_number(10.0),
		"lifetime": _bn_zero(),
		"run_compute": _bn_zero(),
		"qcores": _bn_zero(),
		"ascension_level": 0,
		"endless_mode": false,
		"buildings": {},
		"research": {},
		"specialists": {},
		"cooldowns": {},
		"active_buffs": {},
		"artifacts": [],
		"completed_challenges": [],
		"active_challenge": "",
		"challenge_start": _bn_zero(),
		"prestige_upgrades": {},
		"expedition": {"id": "", "remaining": 0.0},
		"mode": "balanced",
		"computer_parts": {"mech_calc": 1},
		"computer_equipped": {"calculator": "mech_calc"},
		"computer_research": 0,
		"completed_projects": {},
		"computer_project_runs": 0,
		"lab_automation": false,
		"circuit": Circuit.initial_state(),
		"settings": {"autosave": true, "offline": true, "auto_buy": false},
		"last_saved_unix": 0
	}


func _tick(delta):
	_recalculate_grid()
	_last_rate = _production_rate()
	var earned = _bn_mul_float(_last_rate, delta)
	if _bn_cmp(earned, _bn_zero()) > 0:
		state["credits"] = _bn_add(state["credits"], earned)
		state["lifetime"] = _bn_add(state["lifetime"], earned)
		state["run_compute"] = _bn_add(state["run_compute"], earned)
	var external_heat = maxf(0.0, _heat_load / maxf(1.0, _cooling_capacity) - 0.7) * 30.0
	var billed = Circuit.step(state["circuit"], delta, external_heat, str(state.get("mode", "")) == "turbo")
	if billed > 0:
		var tokens = _bn_from_number(float(billed))
		state["credits"] = _bn_add(state["credits"], tokens)
		state["lifetime"] = _bn_add(state["lifetime"], tokens)
		state["run_compute"] = _bn_add(state["run_compute"], tokens)
	_tick_buffs(delta)
	_tick_cooldowns(delta)
	_tick_expedition(delta)
	_check_challenge_completion()
	if _has_research("au1") and state["settings"].get("auto_buy", false):
		_run_auto_buy()
	_tick_lab_automation(delta)


func _tick_buffs(delta):
	for key in state["active_buffs"].keys():
		state["active_buffs"][key] = max(0.0, float(state["active_buffs"][key]) - delta)


func _tick_cooldowns(delta):
	for key in state["cooldowns"].keys():
		state["cooldowns"][key] = max(0.0, float(state["cooldowns"][key]) - delta)


func _tick_expedition(delta):
	var expedition = state.get("expedition", {})
	if str(expedition.get("id", "")) == "":
		return
	expedition["remaining"] = max(0.0, float(expedition.get("remaining", 0.0)) - delta)
	state["expedition"] = expedition
	if expedition["remaining"] <= 0.0:
		_complete_expedition(str(expedition["id"]))


func _check_challenge_completion():
	var challenge_id = str(state.get("active_challenge", ""))
	if challenge_id == "":
		return
	var challenge = _find_by_id(CHALLENGES, challenge_id)
	if challenge.is_empty():
		state["active_challenge"] = ""
		return
	var progress = _bn_sub(state["run_compute"], state["challenge_start"])
	if _bn_cmp(progress, _bn_from_number(challenge["goal"])) >= 0:
		state["qcores"] = _bn_add(state["qcores"], _bn_from_number(challenge["reward"]))
		state["completed_challenges"].append(challenge_id)
		state["active_challenge"] = ""
		_notice = (
			"Challenge complete: %s  •  +%s Quantum Cores"
			% [challenge["name"], _format_number(challenge["reward"])]
		)


func _run_auto_buy():
	var available = []
	for item in HARDWARE:
		if _is_hardware_unlocked(item):
			available.append(item)
	if available.is_empty():
		return
	for i in range(available.size() - 1, -1, -1):
		var target = available[i]
		var amount = 1
		if _has_research("au2"):
			amount = min(
				10,
				_max_buy_count(
					state["credits"],
					float(target["cost"]),
					float(target["growth"]),
					_hardware_owned(str(target["id"]))
				)
			)
		if _has_research("au3"):
			amount = _max_buy_count(
				state["credits"],
				float(target["cost"]),
				float(target["growth"]),
				_hardware_owned(str(target["id"]))
			)
		if amount <= 0:
			continue
		if _bn_cmp(_hardware_price(str(target["id"]), amount), state["credits"]) <= 0:
			_buy_hardware(str(target["id"]), amount)
			return


func _era_index():
	var lifetime = state.get("lifetime", _bn_zero())
	var index = 0
	for i in range(ERAS.size()):
		if _bn_cmp(lifetime, _bn_from_number(float(ERAS[i]["threshold"]))) >= 0:
			index = i
	return index


func _computer_part(part_id):
	return _find_by_id(COMPUTER_PARTS, part_id)


func _computer_part_unlocked(part):
	return (
		int(part.get("era", 0)) <= _era_index()
		and int(state.get("computer_research", 0)) >= int(part.get("research_cost", 0))
	)


func _computer_component_owned(part_id):
	return int(state.get("computer_parts", {}).get(part_id, 0))


func _computer_equipment_part(slot):
	return _computer_part(str(state.get("computer_equipped", {}).get(slot, "")))


func _computer_installed_count(part_id):
	var installed = 0
	for slot in state.get("computer_equipped", {}):
		if str(state["computer_equipped"][slot]) == part_id:
			installed += 1
	return installed


func _computer_part_targets(part):
	match str(part.get("slot", "")):
		"graphics":
			return ["graphics", "graphics2"]
		"accelerator":
			return ["accelerator", "accelerator2"]
		_:
			return [str(part.get("slot", ""))]


func _computer_slot_accepts(part, target_slot):
	if str(part.get("slot", "")) == target_slot:
		return true
	return (
		(str(part.get("slot", "")) == "graphics" and target_slot == "graphics2")
		or (str(part.get("slot", "")) == "accelerator" and target_slot == "accelerator2")
	)


func _computer_can_equip(part_id, target_slot):
	var part = _computer_part(part_id)
	if part.is_empty() or not _computer_slot_accepts(part, target_slot):
		return false
	var owned = _computer_component_owned(part_id)
	var installed = _computer_installed_count(part_id)
	var current_in_target = str(state["computer_equipped"].get(target_slot, ""))
	var needed_after = installed + (0 if current_in_target == part_id else 1)
	if current_in_target != "" and current_in_target != part_id:
		needed_after -= 0
	return needed_after <= owned and current_in_target != part_id


func _buy_computer_part(part_id, target_slot = ""):
	var part = _computer_part(part_id)
	if part.is_empty() or not _computer_part_unlocked(part):
		_notice = "This component requires a later era or more engineering research."
		_refresh_ui()
		return
	var price = _bn_from_number(float(part.get("cost", 0.0)))
	if _bn_cmp(state["credits"], price) < 0:
		_notice = "Not enough compute credits for this component."
		_refresh_ui()
		return
	state["credits"] = _bn_sub(state["credits"], price)
	state["computer_parts"][part_id] = _computer_component_owned(part_id) + 1
	var slot = str(part["slot"])
	if target_slot != "" and _computer_slot_accepts(part, str(target_slot)):
		slot = str(target_slot)
	if str(state["computer_equipped"].get(slot, "")) == "":
		state["computer_equipped"][slot] = part_id
	_notice = "Purchased %s. Select Install to replace an existing component." % part["name"]
	_refresh_ui()


func _equip_computer_part(part_id, target_slot):
	var part = _computer_part(part_id)
	if part.is_empty() or not _computer_part_unlocked(part):
		_notice = "This component is not unlocked yet."
		_refresh_ui()
		return
	if not _computer_can_equip(part_id, target_slot):
		_notice = "You need an uninstalled copy of this component for that slot."
		_refresh_ui()
		return
	state["computer_equipped"][target_slot] = part_id
	_notice = "%s installed in %s." % [part["name"], _computer_slot_name(target_slot)]
	_refresh_ui()


func _computer_slot_name(slot):
	var names = {
		"calculator": "calculator",
		"logic": "logic unit",
		"processor": "CPU socket",
		"board": "motherboard",
		"memory": "memory",
		"storage": "storage",
		"display": "display",
		"graphics": "primary PCIe graphics slot",
		"graphics2": "secondary PCIe graphics slot",
		"cooler": "cooling",
		"power": "power supply",
		"case": "case",
		"accelerator": "primary accelerator slot",
		"accelerator2": "secondary accelerator slot",
		"hbm": "HBM stack",
		"interconnect": "network interconnect",
		"rack": "rack",
		"node": "compute node",
		"facility": "facility infrastructure",
		"qpu": "quantum processor",
		"error_correction": "quantum error-correction"
	}
	return str(names.get(slot, slot))


func _computer_compatibility_errors():
	var errors = []
	var equipment = state.get("computer_equipped", {})
	var cpu = _computer_equipment_part("processor")
	var board = _computer_equipment_part("board")
	var memory = _computer_equipment_part("memory")

	if not cpu.is_empty() and not str(cpu.get("socket", "")).is_empty():
		if board.is_empty():
			errors.append("The CPU needs a motherboard with socket %s." % cpu["socket"])
		elif str(board.get("socket", "")) != str(cpu["socket"]):
			errors.append(
				(
					"CPU socket %s does not match board socket %s."
					% [cpu["socket"], board.get("socket", "unknown")]
				)
			)
	if not board.is_empty() and not str(board.get("memory_standard", "")).is_empty():
		if memory.is_empty():
			errors.append("The motherboard needs %s memory." % board["memory_standard"])
		elif str(memory.get("standard", "")) != str(board["memory_standard"]):
			errors.append(
				(
					"Memory generation %s does not match board requirement %s."
					% [memory.get("standard", "unknown"), board["memory_standard"]]
				)
			)
	if (
		not cpu.is_empty()
		and not str(cpu.get("memory_standard", "")).is_empty()
		and not board.is_empty()
	):
		if str(board.get("memory_standard", "")) != str(cpu["memory_standard"]):
			errors.append(
				(
					"The CPU memory controller expects %s, not %s."
					% [cpu["memory_standard"], board.get("memory_standard", "none")]
				)
			)
	if not cpu.is_empty() and bool(cpu.get("ecc_required", false)):
		if (
			memory.is_empty()
			or not bool(memory.get("ecc", false))
			or not bool(board.get("ecc", false))
		):
			errors.append("This processor requires ECC memory and an ECC-capable motherboard.")
	elif not board.is_empty() and bool(board.get("ecc", false)) and not memory.is_empty():
		if not bool(memory.get("ecc", false)):
			errors.append("The workstation board is configured for ECC DIMMs; install ECC memory.")

	var gpu_count = 0
	for slot in ["graphics", "graphics2"]:
		var graphics = _computer_equipment_part(slot)
		if graphics.is_empty():
			continue
		gpu_count += 1
		if board.is_empty():
			errors.append("%s needs a motherboard PCIe slot." % graphics["name"])
	if gpu_count > 0 and not board.is_empty() and gpu_count > int(board.get("gpu_slots", 0)):
		errors.append(
			(
				"The board has %s usable GPU slot(s), but %s GPUs are installed."
				% [str(board.get("gpu_slots", 0)), str(gpu_count)]
			)
		)
	for slot in ["storage", "accelerator", "accelerator2"]:
		var device = _computer_equipment_part(slot)
		if device.is_empty():
			continue
		if float(device.get("pcie", 0.0)) > 0.0:
			if board.is_empty():
				errors.append(
					(
						"%s needs a motherboard with a compatible expansion connection."
						% device["name"]
					)
				)
	var accelerator = _computer_equipment_part("accelerator")
	if accelerator.is_empty():
		accelerator = _computer_equipment_part("accelerator2")
	if not accelerator.is_empty() and bool(accelerator.get("requires_hbm", false)):
		if _computer_equipment_part("hbm").is_empty():
			errors.append("%s requires a matching HBM memory stack." % accelerator["name"])
	var qpu = _computer_equipment_part("qpu")
	if not qpu.is_empty() and bool(qpu.get("requires_cryo", false)):
		if str(_computer_equipment_part("cooler").get("id", "")) != "cryostat":
			errors.append(
				"The research QPU requires a dilution refrigerator, not a room-temperature cooler."
			)

	var total_power = 0.0
	var total_heat = 0.0
	var cooling_capacity = 0.0
	var supply_capacity = 0.0
	var facility_power = 0.0
	var facility_cooling = 0.0
	for slot in equipment:
		var part = _computer_part(str(equipment[slot]))
		if part.is_empty():
			continue
		total_power += float(part.get("power", 0.0))
		total_heat += float(part.get("heat", 0.0))
		cooling_capacity += float(part.get("cooling", 0.0))
		supply_capacity += float(part.get("capacity", 0.0))
		facility_power += float(part.get("facility_power", 0.0))
		facility_cooling += float(part.get("facility_cooling", 0.0))
	if total_power > supply_capacity + facility_power:
		errors.append(
			(
				"System draw %s W exceeds PSU and facility capacity %s W."
				% [_format_number(total_power), _format_number(supply_capacity + facility_power)]
			)
		)
	if total_heat > cooling_capacity + facility_cooling:
		errors.append(
			(
				"System heat %s W exceeds installed cooling capacity %s W."
				% [_format_number(total_heat), _format_number(cooling_capacity + facility_cooling)]
			)
		)
	return errors


func _computer_blocking_compatibility_errors():
	var blocking_errors = []
	for error_message in _computer_compatibility_errors():
		if (
			not str(error_message).begins_with("System draw")
			and not str(error_message).begins_with("System heat")
		):
			blocking_errors.append(error_message)
	return blocking_errors


func _computer_assembly_thermal_factor():
	var draw = 0.0
	var heat = 0.0
	var supply = 0.0
	var cooling = 0.0
	for slot in state.get("computer_equipped", {}):
		var part = _computer_part(str(state["computer_equipped"][slot]))
		if part.is_empty():
			continue
		draw += float(part.get("power", 0.0))
		heat += float(part.get("heat", 0.0))
		supply += float(part.get("capacity", 0.0))
		supply += float(part.get("facility_power", 0.0))
		cooling += float(part.get("cooling", 0.0))
		cooling += float(part.get("facility_cooling", 0.0))
	var power_ratio = 1.0 if draw <= 0.0 else min(1.0, supply / draw)
	var heat_ratio = 1.0 if heat <= 0.0 else min(1.0, cooling / heat)
	return clamp(min(power_ratio, heat_ratio), 0.35, 1.0)


func _computer_workload_errors(workload):
	var errors = []
	if int(workload.get("era", 0)) > _era_index():
		errors.append("This workload unlocks in the %s era." % ERAS[int(workload["era"])]["name"])
	for slot in workload.get("required_slots", []):
		if str(state["computer_equipped"].get(slot, "")) == "":
			errors.append("Install a %s to run this project." % _computer_slot_name(str(slot)))
	if int(workload.get("era", 0)) >= 1:
		errors.append_array(_computer_blocking_compatibility_errors())
	if bool(workload.get("requires_ecc", false)):
		var mem = _computer_equipment_part("memory")
		if mem.is_empty() or not bool(mem.get("ecc", false)):
			errors.append(
				"This long-running simulation requires ECC memory to detect and correct bit errors."
			)
	var required_specialization = str(workload.get("specialized", ""))
	if required_specialization != "":
		var supported = false
		for slot in ["accelerator", "accelerator2"]:
			var accelerator = _computer_equipment_part(slot)
			if accelerator.is_empty():
				continue
			var kind = str(accelerator.get("ai_type", ""))
			if required_specialization == "training" and kind == "training":
				supported = true
			if required_specialization == "inference" and kind == "inference":
				supported = true
		if not supported:
			(
				errors
				. append(
					(
						"This project needs a compatible %s accelerator; general-purpose GPUs do not earn this workload bonus."
						% required_specialization
					)
				)
			)
	if str(workload["focus"]) == "quantum":
		var qpu = _computer_equipment_part("qpu")
		if qpu.is_empty() or _computer_equipment_part("error_correction").is_empty():
			errors.append("Quantum workloads need both a QPU and an error-correction stack.")
	return errors


func _computer_workload_score(workload):
	var focus = str(workload.get("focus", ""))
	var score = 0.0
	for slot in state.get("computer_equipped", {}):
		var part = _computer_part(str(state["computer_equipped"][slot]))
		if part.is_empty():
			continue
		score += float(part.get("skills", {}).get(focus, 0.0))
	# PCIe links negotiate the lower supported generation.
	var board = _computer_equipment_part("board")
	if not board.is_empty():
		for slot in ["graphics", "graphics2", "storage", "accelerator", "accelerator2"]:
			var device = _computer_equipment_part(slot)
			var gap = max(0.0, float(device.get("pcie", 0.0)) - float(board.get("pcie", 0.0)))
			score *= pow(0.85, gap)
	if focus in ["gaming", "render", "productivity", "multitask"]:
		var memory = _computer_equipment_part("memory")
		if not memory.is_empty():
			score *= 1.0 + min(0.5, float(memory.get("capacity_gb", 0.0)) / 512.0)
		var storage = _computer_equipment_part("storage")
		if not storage.is_empty():
			score *= 1.0 + min(0.35, float(storage.get("bandwidth", 0.0)) / 500.0)
	if focus == "multitask":
		var cpu = _computer_equipment_part("processor")
		if not cpu.is_empty():
			score *= 1.0 + min(1.0, float(cpu.get("threads", 1)) / 128.0)
	if focus == "train":
		var hbm = _computer_equipment_part("hbm")
		if not hbm.is_empty():
			score *= 1.0 + min(1.0, float(hbm.get("bandwidth", 0.0)) / 1200.0)
	if focus == "cluster":
		var network = _computer_equipment_part("interconnect")
		if not network.is_empty():
			score *= 1.0 + min(1.0, float(network.get("bandwidth", 0.0)) / 3200.0)
	if focus == "quantum":
		score *= _computer_quantum_coherence()
	return score


func _computer_quantum_coherence():
	if str(_computer_equipment_part("cooler").get("id", "")) != "cryostat":
		return 0.0
	var qpu = _computer_equipment_part("qpu")
	if qpu.is_empty():
		return 0.0
	var correction = _computer_equipment_part("error_correction")
	var base = float(qpu.get("reliability", 0.8))
	if not correction.is_empty():
		base += 0.12
	return clamp(base, 0.0, 0.99)


func _computer_system_reliability():
	var product = 1.0
	var count = 0
	for slot in state.get("computer_equipped", {}):
		var part = _computer_part(str(state["computer_equipped"][slot]))
		if part.is_empty():
			continue
		product *= clamp(float(part.get("reliability", 0.95)), 0.1, 1.0)
		count += 1
	return pow(product, 1.0 / float(count)) if count > 0 else 1.0


func _computer_workshop_rating():
	var rating = 0.0
	for slot in state.get("computer_equipped", {}):
		var part = _computer_part(str(state["computer_equipped"][slot]))
		if part.is_empty():
			continue
		for skill in part.get("skills", {}).values():
			rating += float(skill)
	return rating


func _computer_business_multiplier():
	var rating = _computer_workshop_rating()
	var project_bonus = min(0.5, float(state.get("completed_projects", {}).size()) * 0.03)
	var build_bonus = min(0.75, log(1.0 + rating) / log(10.0) * 0.04)
	return 1.0 + project_bonus + build_bonus


func _run_computer_project(workload_id, announce = true):
	var workload = _find_by_id(COMPUTER_WORKLOADS, workload_id)
	if workload.is_empty():
		return false
	var errors = _computer_workload_errors(workload)
	var score = _computer_workload_score(workload)
	if not errors.is_empty():
		if announce:
			_notice = "Project blocked: %s" % errors[0]
			_refresh_ui()
		return false
	if score <= 0.0:
		if announce:
			_notice = "Project stalled: installed components cannot perform this workload."
			_refresh_ui()
		return false
	var performance = 0.65 + log(1.0 + score) / log(10.0) * 0.22
	performance = clamp(performance, 0.65, 2.8)
	performance *= _computer_assembly_thermal_factor()
	if str(workload["focus"]) == "quantum":
		performance *= 0.5 + _computer_quantum_coherence() * 0.5
	var reliability = _computer_system_reliability()
	var reward = float(workload["base_reward"]) * performance * reliability
	var earned = _bn_from_number(reward)
	state["credits"] = _bn_add(state["credits"], earned)
	state["lifetime"] = _bn_add(state["lifetime"], earned)
	state["run_compute"] = _bn_add(state["run_compute"], earned)
	var research_gain = (
		int(workload["research"]) + int(min(8.0, floor(log(1.0 + score) / log(10.0))))
	)
	state["computer_research"] = int(state.get("computer_research", 0)) + research_gain
	state["completed_projects"][workload_id] = true
	state["computer_project_runs"] = int(state.get("computer_project_runs", 0)) + 1
	_recalculate_grid()
	if announce:
		_notice = (
			"%s completed: +%s credits, +%s Engineering Research. Score %.1f · reliability %.0f%%."
			% [workload["name"], _format_bn(earned), str(research_gain), score, reliability * 100.0]
		)
		_refresh_ui()
	return true


func _best_automated_workload():
	for index in range(COMPUTER_WORKLOADS.size() - 1, -1, -1):
		var workload = COMPUTER_WORKLOADS[index]
		if int(workload["era"]) > _era_index():
			continue
		if (
			_computer_workload_errors(workload).is_empty()
			and _computer_workload_score(workload) > 0.0
		):
			return str(workload["id"])
	return ""


func _tick_lab_automation(delta):
	if not bool(state.get("lab_automation", false)):
		return
	if not _has_research("au1"):
		state["lab_automation"] = false
		return
	_computer_auto_elapsed += delta
	if _computer_auto_elapsed >= 10.0:
		_computer_auto_elapsed = 0.0
		var workload_id = _best_automated_workload()
		if workload_id != "":
			_run_computer_project(workload_id, false)


func _toggle_lab_automation():
	if not _has_research("au1"):
		_notice = "Research Scheduler Daemon first to unlock automated project contracts."
		_refresh_ui()
		return
	state["lab_automation"] = not bool(state.get("lab_automation", false))
	_computer_auto_elapsed = 0.0
	_notice = "Automated lab contracts %s." % ("started" if state["lab_automation"] else "paused")
	_refresh_ui()


func _clear_computer_assembly():
	state["computer_equipped"] = {"calculator": "mech_calc"}
	_notice = "Assembly cleared. Purchased parts remain in inventory."
	_refresh_ui()


func _recalculate_grid():
	var era = ERAS[_era_index()]
	var power_mult = (
		1.0
		+ float(_research_level("pc1")) * 0.5
		+ float(_research_level("pc2")) * 1.0
		+ float(_research_level("pc3")) * 2.0
	)
	var prestige_level = int(state.get("prestige_upgrades", {}).get("core_grid", 0))
	_power_capacity = (
		float(era["power"])
		* (1.0 + _artifact_value("power"))
		* power_mult
		* (1.0 + float(prestige_level) * 0.30)
	)
	_cooling_capacity = (
		float(era["cooling"])
		* (1.0 + _artifact_value("cooling"))
		* power_mult
		* (1.0 + float(prestige_level) * 0.30)
	)
	if _has_research("pc3"):
		_cooling_capacity *= 1.25
	if str(state.get("active_challenge", "")) == "thermal":
		_cooling_capacity *= 0.60
	if float(state.get("active_buffs", {}).get("cooling", 0.0)) > 0.0:
		_cooling_capacity *= 3.0
	var mode = str(state.get("mode", "balanced"))
	var mode_power = 1.0
	var mode_heat = 1.0
	if mode == "eco":
		mode_power = 0.68
		mode_heat = 0.62
	elif mode == "turbo":
		mode_power = 1.75
		mode_heat = 1.85
	var raw_power = 0.0
	var raw_heat = 0.0
	for item in HARDWARE:
		var count = float(state["buildings"].get(item["id"], 0))
		raw_power += count * float(item["power"])
		raw_heat += count * float(item["heat"])
	_power_draw = raw_power * mode_power
	_heat_load = raw_heat * mode_heat
	var power_ratio = 1.0 if _power_draw <= 0.0 else min(1.0, _power_capacity / _power_draw)
	var heat_ratio = 1.0 if _heat_load <= 0.0 else min(1.0, _cooling_capacity / _heat_load)
	_thermal_throttle_factor = heat_ratio
	_grid_factor = min(power_ratio, heat_ratio)
	if _has_research("pc3"):
		_grid_factor = lerp(_grid_factor, 1.0, 0.15)
	var cryogenic_stabilization = min(0.9, float(_hardware_owned("cryo")) * 0.05)
	_coherence = clamp(
		(
			1.0
			- max(0.0, _heat_load - _cooling_capacity) / max(1.0, _cooling_capacity * 2.0)
			+ cryogenic_stabilization
		),
		0.0,
		1.0
	)


func _production_rate():
	var result = _bn_zero()
	for item in HARDWARE:
		var count = int(state["buildings"].get(item["id"], 0))
		if count > 0:
			var milestone_bonus = _milestone_multiplier(count)
			result = _bn_add(
				result, _bn_from_number(float(item["production"]) * float(count) * milestone_bonus)
			)
	var multiplier = 1.0
	multiplier *= _compute_research_multiplier()
	multiplier *= _mode_production_multiplier()
	multiplier *= 1.0 + _specialist_passive_total()
	multiplier *= 1.0 + _artifact_value("compute")
	multiplier *= _computer_business_multiplier()
	multiplier *= 1.0 + float(state.get("ascension_level", 0)) * 0.50
	multiplier *= 1.0 + float(state.get("prestige_upgrades", {}).get("core_compute", 0)) * 0.25
	var era = ERAS[_era_index()]
	multiplier *= float(era["voltage"])
	if float(state.get("active_buffs", {}).get("surge", 0.0)) > 0.0:
		multiplier *= 2.0
	if float(state.get("active_buffs", {}).get("cores", 0.0)) > 0.0:
		multiplier *= 1.25
	multiplier *= _challenge_production_multiplier()
	if _era_index() >= 8:
		multiplier *= 0.6 + 0.4 * _coherence
	multiplier *= _grid_factor
	return _bn_mul_float(result, multiplier)


func _compute_research_multiplier():
	var multiplier = 1.0
	if _has_research("cp1"):
		multiplier *= 1.5
	if _has_research("cp2"):
		multiplier *= 2.0
	if _has_research("cp3"):
		multiplier *= 3.0
	return multiplier


func _mode_production_multiplier():
	var mode = str(state.get("mode", "balanced"))
	if mode == "eco":
		return 0.75
	if mode == "turbo":
		if str(state.get("active_challenge", "")) == "quantum":
			return 1.0
		return 1.65
	return 1.0


func _challenge_production_multiplier():
	match str(state.get("active_challenge", "")):
		"boot":
			return 0.75
		"thermal":
			return 0.85
		"quantum":
			return 0.9
		_:
			return 1.0


func _specialist_passive_total():
	var total = 0.0
	for specialist in SPECIALISTS:
		total += float(state["specialists"].get(specialist["id"], 0)) * float(specialist["passive"])
	return total


func _artifact_counts():
	var counts = {"compute": 0, "cooling": 0, "power": 0, "cores": 0}
	for artifact_id in state.get("artifacts", []):
		if counts.has(str(artifact_id)):
			counts[str(artifact_id)] += 1
	return counts


func _artifact_value(kind):
	var count = int(_artifact_counts().get(kind, 0))
	var item = _find_by_id(ARTIFACTS, kind)
	if item.is_empty():
		return 0.0
	var research_bonus = 1.0
	if _has_research("ar2"):
		research_bonus += 0.25
	if _has_research("ar3"):
		research_bonus += 0.50
	return float(count) * float(item["bonus"]) * research_bonus


func _find_by_id(items, wanted_id):
	for item in items:
		if str(item.get("id", "")) == wanted_id:
			return item
	return {}


func _has_research(research_id):
	return bool(state.get("research", {}).get(research_id, false))


func _research_level(research_id):
	return 1 if _has_research(research_id) else 0


func _hardware_data(hardware_id):
	return _find_by_id(HARDWARE, hardware_id)


func _is_hardware_unlocked(item):
	return int(item.get("era", 0)) <= _era_index()


func _hardware_owned(hardware_id):
	return int(state.get("buildings", {}).get(hardware_id, 0))


func _hardware_price(hardware_id, count):
	var item = _hardware_data(hardware_id)
	if item.is_empty() or count <= 0:
		return _bn_zero()
	return _hardware_price_from(
		float(item["cost"]), float(item["growth"]), _hardware_owned(hardware_id), count
	)


func _max_buy_count(funds, base_cost, growth, owned):
	var first_log = log(base_cost) / log(10.0) + float(owned) * log(growth) / log(10.0)
	var ratio_log = _bn_log10(funds) + log(growth - 1.0) / log(10.0) - first_log
	if ratio_log < log(growth - 1.0) / log(10.0):
		return 0
	var count = 0
	if ratio_log > 250.0:
		count = int(min(100000000.0, floor(ratio_log / (log(growth) / log(10.0)))))
	else:
		var ratio = pow(10.0, ratio_log)
		count = int(max(0.0, floor(log(1.0 + ratio) / log(growth))))
	count = min(count, 100000000)
	for _i in range(4):
		if count <= 0 or _bn_cmp(_hardware_price_from(base_cost, growth, owned, count), funds) <= 0:
			break
		count -= 1
	for _i in range(4):
		var next_cost = _hardware_price_from(base_cost, growth, owned, count + 1)
		if count >= 100000000 or _bn_cmp(next_cost, funds) > 0:
			break
		count += 1
	return count


func _hardware_price_from(base_cost, growth, owned, count):
	if count <= 0:
		return _bn_zero()
	var first_log = log(base_cost) / log(10.0) + float(owned) * log(growth) / log(10.0)
	var geometric_log = float(count) * log(growth) / log(10.0)
	if geometric_log > 250.0:
		return _bn_from_log10(first_log + geometric_log - log(growth - 1.0) / log(10.0))
	var geometric_sum = (pow(growth, count) - 1.0) / (growth - 1.0)
	return _bn_from_log10(first_log + log(geometric_sum) / log(10.0))


func _buy_hardware(hardware_id, amount):
	var item = _hardware_data(hardware_id)
	if item.is_empty() or not _is_hardware_unlocked(item):
		return
	var count = int(amount)
	if count < 0:
		count = _max_buy_count(
			state["credits"],
			float(item["cost"]),
			float(item["growth"]),
			_hardware_owned(hardware_id)
		)
	if count <= 0:
		_notice = "Not enough compute for that purchase."
		_refresh_ui()
		return
	count = min(count, 100000000 - _hardware_owned(hardware_id))
	var price = _hardware_price(hardware_id, count)
	if count <= 0 or _bn_cmp(price, state["credits"]) > 0:
		_notice = "Not enough compute for that purchase."
		_refresh_ui()
		return
	state["credits"] = _bn_sub(state["credits"], price)
	state["buildings"][hardware_id] = _hardware_owned(hardware_id) + count
	_notice = "Purchased %s × %s." % [_format_number(count), item["name"]]
	_recalculate_grid()
	_refresh_ui()


func _buy_research(research_id):
	var item = _find_by_id(RESEARCH, research_id)
	if item.is_empty() or _has_research(research_id):
		return
	if not _research_unlocked(item):
		_notice = "Complete the prerequisite research first."
		_refresh_ui()
		return
	var cost = _bn_from_number(float(item["cost"]))
	if _bn_cmp(state["credits"], cost) < 0:
		_notice = "Not enough compute for this research."
		_refresh_ui()
		return
	state["credits"] = _bn_sub(state["credits"], cost)
	state["research"][research_id] = true
	_notice = "Research complete: %s." % item["name"]
	_refresh_ui()


func _research_unlocked(item):
	var required = str(item.get("requires", ""))
	return required == "" or _has_research(required)


func _hire_specialist(specialist_id):
	var item = _find_by_id(SPECIALISTS, specialist_id)
	if item.is_empty():
		return
	var cost = _bn_from_number(
		float(item["cost"]) * pow(2.0, int(state["specialists"].get(specialist_id, 0)))
	)
	if _bn_cmp(state["credits"], cost) < 0:
		_notice = "Not enough compute to hire this specialist."
		_refresh_ui()
		return
	state["credits"] = _bn_sub(state["credits"], cost)
	state["specialists"][specialist_id] = int(state["specialists"].get(specialist_id, 0)) + 1
	_notice = "%s joined the team." % item["name"]
	_refresh_ui()


func _activate_specialist(specialist_id):
	var item = _find_by_id(SPECIALISTS, specialist_id)
	if item.is_empty() or int(state["specialists"].get(specialist_id, 0)) <= 0:
		return
	if float(state["cooldowns"].get(specialist_id, 0.0)) > 0.0:
		return
	var buff_id = str(item["active"])
	state["active_buffs"][buff_id] = float(item["duration"])
	state["cooldowns"][specialist_id] = float(item["cooldown"])
	_notice = "%s activated: %s." % [item["name"], item["active_name"]]
	_recalculate_grid()
	_refresh_ui()


func _start_expedition(expedition_id):
	var active = state.get("expedition", {})
	if str(active.get("id", "")) != "":
		return
	var item = _find_by_id(EXPEDITIONS, expedition_id)
	if item.is_empty():
		return
	var cost = _bn_from_number(float(item["cost"]))
	if _bn_cmp(state["credits"], cost) < 0:
		_notice = "Not enough compute to launch this expedition."
		_refresh_ui()
		return
	state["credits"] = _bn_sub(state["credits"], cost)
	state["expedition"] = {"id": expedition_id, "remaining": float(item["duration"])}
	_notice = "%s launched." % item["name"]
	_refresh_ui()


func _complete_expedition(expedition_id):
	var item = _find_by_id(EXPEDITIONS, expedition_id)
	if item.is_empty():
		state["expedition"] = {"id": "", "remaining": 0.0}
		return
	var reward_base = _bn_from_number(25.0)
	var rate = _production_rate()
	if _bn_cmp(rate, reward_base) > 0:
		reward_base = rate
	var reward = _bn_mul_float(reward_base, float(item["reward"]))
	state["credits"] = _bn_add(state["credits"], reward)
	state["lifetime"] = _bn_add(state["lifetime"], reward)
	state["run_compute"] = _bn_add(state["run_compute"], reward)
	var artifact_found = (
		randf()
		< min(1.0, float(item["artifact_chance"]) * (1.0 + (0.25 if _has_research("ar1") else 0.0)))
	)
	var message = "%s returned with %s compute." % [item["name"], _format_bn(reward)]
	if artifact_found:
		var artifact = ARTIFACTS[randi_range(0, ARTIFACTS.size() - 1)]
		state["artifacts"].append(str(artifact["id"]))
		message += " Recovered %s!" % artifact["name"]
	state["expedition"] = {"id": "", "remaining": 0.0}
	_notice = message
	_recalculate_grid()


func _start_challenge(challenge_id):
	if str(state.get("active_challenge", "")) != "":
		_notice = "Finish or abandon the active challenge first."
		_refresh_ui()
		return
	if state["completed_challenges"].has(challenge_id):
		return
	var challenge = _find_by_id(CHALLENGES, challenge_id)
	if challenge.is_empty():
		return
	state["active_challenge"] = challenge_id
	state["challenge_start"] = state["run_compute"]
	if challenge_id == "quantum":
		state["mode"] = "balanced"
	_notice = "Challenge started: %s." % challenge["name"]
	_refresh_ui()


func _abandon_challenge():
	state["active_challenge"] = ""
	_notice = "Challenge abandoned. No reward was earned."
	_refresh_ui()


func _prestige_core_gain():
	var run = state.get("run_compute", _bn_zero())
	if _bn_cmp(run, _bn_from_number(1.0e7)) < 0:
		return _bn_zero()
	var gain_log = (_bn_log10(run) - 7.0) / 2.0
	var gain = _bn_floor(_bn_from_log10(gain_log))
	var multiplier = 1.0 + _artifact_value("cores")
	if float(state.get("active_buffs", {}).get("cores", 0.0)) > 0.0:
		multiplier *= 1.25
	return _bn_mul_float(gain, multiplier)


func _reboot():
	var gain = _prestige_core_gain()
	if _bn_cmp(gain, _bn_zero()) <= 0:
		_notice = "Earn at least 10 million compute this run to reboot for Quantum Cores."
		_refresh_ui()
		return
	state["qcores"] = _bn_add(state["qcores"], gain)
	var warm_start = int(state["prestige_upgrades"].get("core_start", 0))
	state["credits"] = _bn_from_number(10.0 * pow(1.25, warm_start))
	state["run_compute"] = _bn_zero()
	state["buildings"] = {}
	state["research"] = {}
	state["mode"] = "balanced"
	state["active_challenge"] = ""
	state["challenge_start"] = _bn_zero()
	state["active_buffs"] = {}
	state["cooldowns"] = {}
	_recalculate_grid()
	_notice = (
		"Reboot complete. Gained %s Quantum Cores; lifetime progress is preserved."
		% _format_bn(gain)
	)
	_refresh_ui()


func _buy_prestige_upgrade(upgrade_id):
	var item = _find_by_id(PRESTIGE_UPGRADES, upgrade_id)
	if item.is_empty():
		return
	var level = int(state["prestige_upgrades"].get(upgrade_id, 0))
	var cost = _bn_from_number(float(item["cost"]) * pow(2.0, level))
	if _bn_cmp(state["qcores"], cost) < 0:
		_notice = "Not enough Quantum Cores for this upgrade."
		_refresh_ui()
		return
	state["qcores"] = _bn_sub(state["qcores"], cost)
	state["prestige_upgrades"][upgrade_id] = level + 1
	_notice = "%s upgraded to level %s." % [item["name"], str(level + 1)]
	_recalculate_grid()
	_refresh_ui()


func _ascend():
	if _bn_cmp(state["lifetime"], _bn_from_number(1.0e14)) < 0:
		_notice = "Ascension unlocks at 100 trillion lifetime compute."
		_refresh_ui()
		return
	state["ascension_level"] = int(state.get("ascension_level", 0)) + 1
	state["endless_mode"] = true
	state["credits"] = _bn_from_number(10.0)
	state["run_compute"] = _bn_zero()
	state["buildings"] = {}
	state["research"] = {}
	state["mode"] = "balanced"
	state["active_challenge"] = ""
	state["challenge_start"] = _bn_zero()
	state["active_buffs"] = {}
	state["cooldowns"] = {}
	_recalculate_grid()
	_notice = "Ascended. Permanent output bonus increased; endless mode is active."
	_refresh_ui()


func _set_mode(mode):
	if str(state.get("active_challenge", "")) == "quantum" and mode == "turbo":
		_notice = "Turbo mode is disabled during the Coherence Window challenge."
		_refresh_ui()
		return
	state["mode"] = mode
	_recalculate_grid()
	_refresh_ui()


func _toggle_setting(setting_id):
	_set_setting(setting_id, not bool(state["settings"].get(setting_id, false)))


func _set_setting(setting_id, enabled):
	state["settings"][setting_id] = enabled
	_notice = (
		"%s %s." % [setting_id.replace("_", " ").capitalize(), "enabled" if enabled else "disabled"]
	)
	_save_game()
	_refresh_ui()


func _reset_settings():
	state["settings"] = {"autosave": true, "offline": true, "auto_buy": false}
	_notice = "Settings restored to defaults."
	_save_game()
	_refresh_ui()


func _confirm_reset_game():
	var dialog = ConfirmationDialog.new()
	dialog.title = "Reset Compute Ascension?"
	dialog.dialog_text = "This deletes the local save and all progress. This cannot be undone."
	dialog.ok_button_text = "Reset Game"
	add_child(dialog)
	dialog.confirmed.connect(_reset_game)
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(430, 180))


func _reset_game():
	state = _default_state()
	_last_rate = _bn_zero()
	_notice = "New compute cycle initialized."
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if FileAccess.file_exists(BACKUP_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BACKUP_PATH))
	_recalculate_grid()
	_build_tab(current_tab)
	_refresh_ui()


func _save_game():
	if state.is_empty():
		return false
	if FileAccess.file_exists(SAVE_PATH):
		var old_file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if old_file:
			var old_text = old_file.get_as_text()
			old_file.close()
			var backup_file = FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
			if backup_file:
				backup_file.store_string(old_text)
				backup_file.close()
			else:
				push_warning("Could not update the rolling Compute Ascension backup.")
		else:
			push_warning("Could not read the previous Compute Ascension save for backup.")
	state["last_saved_unix"] = int(Time.get_unix_time_from_system())
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error(
			"Could not write Compute Ascension save: %s" % error_string(FileAccess.get_open_error())
		)
		_notice = "Save failed: unable to write the local save file."
		return false
	file.store_string(JSON.stringify({"version": 1, "state": state}))
	var save_error = file.get_error()
	file.close()
	if save_error != OK:
		push_error("Could not finish writing Compute Ascension save: %s" % error_string(save_error))
		_notice = "Save failed while writing the local save file."
		return false
	return true


func _load_game():
	var loaded = _read_save(SAVE_PATH)
	if loaded.is_empty():
		loaded = _read_save(BACKUP_PATH)
		if not loaded.is_empty():
			_notice = "Recovered progress from the rolling backup."
			push_warning("Main save was missing or invalid; restored backup.")
		elif FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_PATH):
			_notice = "Save and backup were unreadable; starting a fresh cycle."
			push_warning("Compute Ascension save recovery failed; using a fresh state.")
	if not loaded.is_empty():
		var loaded_state = loaded.get("state", {})
		if loaded_state is Dictionary:
			var legacy_computer_save = not loaded_state.has("computer_parts")
			for key in state.keys():
				if loaded_state.has(key):
					state[key] = loaded_state[key]
			_normalize_loaded_state()
			if legacy_computer_save:
				state["computer_research"] = max(
					int(state.get("computer_research", 0)), _era_index() * 20
				)
			_last_saved_unix = int(state.get("last_saved_unix", 0))
			_apply_offline_earnings()


func _read_save(path):
	if not FileAccess.file_exists(path):
		return {}
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary and parsed.get("state", {}) is Dictionary:
		return parsed
	return {}


func _normalize_loaded_state():
	state["circuit"] = Circuit.normalize(state.get("circuit", {}))
	for key in ["credits", "lifetime", "run_compute", "qcores", "challenge_start"]:
		state[key] = _bn_from_variant(state.get(key, 0.0))
	if not state.get("buildings", {}) is Dictionary:
		state["buildings"] = {}
	if not state.get("research", {}) is Dictionary:
		state["research"] = {}
	if not state.get("specialists", {}) is Dictionary:
		state["specialists"] = {}
	if not state.get("cooldowns", {}) is Dictionary:
		state["cooldowns"] = {}
	if not state.get("active_buffs", {}) is Dictionary:
		state["active_buffs"] = {}
	if not state.get("settings", {}) is Dictionary:
		state["settings"] = {"autosave": true, "offline": true, "auto_buy": false}
	else:
		var setting_defaults = {"autosave": true, "offline": true, "auto_buy": false}
		for key in setting_defaults:
			if not state["settings"].has(key):
				state["settings"][key] = setting_defaults[key]
	if not state.get("artifacts", []) is Array:
		state["artifacts"] = []
	if not state.get("completed_challenges", []) is Array:
		state["completed_challenges"] = []
	if not state.get("prestige_upgrades", {}) is Dictionary:
		state["prestige_upgrades"] = {}
	if not state.get("expedition", {}) is Dictionary:
		state["expedition"] = {"id": "", "remaining": 0.0}
	if not ["eco", "balanced", "turbo"].has(str(state.get("mode", "balanced"))):
		state["mode"] = "balanced"
	if (
		str(state.get("active_challenge", "")) != ""
		and _find_by_id(CHALLENGES, str(state["active_challenge"])).is_empty()
	):
		state["active_challenge"] = ""
	if not state.get("computer_parts", {}) is Dictionary:
		state["computer_parts"] = {}
	var normalized_parts = {}
	for part_id in state["computer_parts"]:
		normalized_parts[str(part_id)] = max(0, int(state["computer_parts"][part_id]))
	state["computer_parts"] = normalized_parts
	if int(state["computer_parts"].get("mech_calc", 0)) <= 0:
		state["computer_parts"]["mech_calc"] = 1
	if not state.get("computer_equipped", {}) is Dictionary:
		state["computer_equipped"] = {}
	var normalized_equipment = {}
	var normalized_installed = {}
	for slot in state["computer_equipped"]:
		var part_id = str(state["computer_equipped"][slot])
		var part = _computer_part(part_id)
		if (
			not part.is_empty()
			and (
				int(normalized_installed.get(part_id, 0))
				< int(state["computer_parts"].get(part_id, 0))
			)
			and _computer_slot_accepts(part, str(slot))
		):
			normalized_equipment[str(slot)] = part_id
			normalized_installed[part_id] = int(normalized_installed.get(part_id, 0)) + 1
	if not normalized_equipment.has("calculator"):
		normalized_equipment["calculator"] = "mech_calc"
	state["computer_equipped"] = normalized_equipment
	if not state.get("completed_projects", {}) is Dictionary:
		state["completed_projects"] = {}
	state["computer_research"] = max(0, int(state.get("computer_research", 0)))
	state["computer_project_runs"] = max(0, int(state.get("computer_project_runs", 0)))
	state["lab_automation"] = bool(state.get("lab_automation", false))


func _apply_offline_earnings():
	if not bool(state.get("settings", {}).get("offline", true)):
		return
	var now = int(Time.get_unix_time_from_system())
	var elapsed = clamp(float(now - _last_saved_unix), 0.0, MAX_OFFLINE_SECONDS)
	if _last_saved_unix <= 0 or elapsed < 5.0:
		return
	_recalculate_grid()
	var reward = _bn_mul_float(_production_rate(), elapsed * 0.75)
	if _bn_cmp(reward, _bn_zero()) > 0:
		state["credits"] = _bn_add(state["credits"], reward)
		state["lifetime"] = _bn_add(state["lifetime"], reward)
		state["run_compute"] = _bn_add(state["run_compute"], reward)
		_notice = "Welcome back. Offline systems generated %s compute." % _format_bn(reward)


func _run_self_tests():
	_test_total = 0
	_test_passed = 0
	var sum = _bn_add(_bn_from_number(9.0e120), _bn_from_number(1.0e120))
	_record_test("BigNum addition", abs(_bn_log10(sum) - 121.0) < 0.000001)
	var normalized = _bn(1200.0, 3)
	_record_test(
		"BigNum normalization",
		abs(float(normalized["m"]) - 1.2) < 0.000001 and int(normalized["e"]) == 6
	)
	var geometric = _hardware_price_from(10.0, 1.1, 0, 3)
	_record_test("Geometric bulk cost", abs(_bn_to_float(geometric) - 33.1) < 0.001)
	var max_buy = _max_buy_count(_bn_from_number(33.2), 10.0, 1.1, 0)
	_record_test("Maximum affordable purchase", max_buy == 3)
	var exact_buy = _max_buy_count(_bn_from_number(10.0), 10.0, 1.12, 0)
	_record_test("Exact first-unit purchase", exact_buy == 1)
	var encoded = JSON.stringify({"credits": _bn_from_number(123456.0), "research": {"cp1": true}})
	var decoded = JSON.parse_string(encoded)
	var round_trip_ok = (
		decoded is Dictionary
		and decoded.get("research", {}).get("cp1", false)
		and abs(_bn_to_float(_bn_from_variant(decoded.get("credits", 0.0))) - 123456.0) < 0.01
	)
	_record_test("Save serialization round-trip", round_trip_ok)
	var arithmetic = _find_by_id(COMPUTER_WORKLOADS, "manual_arithmetic")
	_record_test("Mechanical contract available", _computer_workload_errors(arithmetic).is_empty())
	_record_test(
		"Tube logic does not count as cooling", not _computer_part("tube_logic").has("cooling")
	)
	var original_state = state
	state = _default_state()
	state["computer_parts"]["micro_cpu"] = 1
	state["computer_parts"]["desktop_board"] = 1
	state["computer_parts"]["ddr4_16"] = 1
	state["computer_parts"]["psu_650"] = 1
	state["computer_parts"]["air_180"] = 1
	state["computer_equipped"].merge(
		{
			"processor": "micro_cpu",
			"board": "desktop_board",
			"memory": "ddr4_16",
			"power": "psu_650",
			"cooler": "air_180"
		},
		true
	)
	var compatibility_errors = _computer_compatibility_errors()
	var detected_socket_mismatch = false
	for error_message in compatibility_errors:
		if str(error_message).contains("socket"):
			detected_socket_mismatch = true
			break
	state = original_state
	_record_test("CPU socket mismatch detected", detected_socket_mismatch)
	state = _default_state()
	state["lifetime"] = _bn_from_number(float(ERAS[6]["threshold"]))
	state["computer_parts"]["tpu_pod"] = 1
	state["computer_equipped"]["accelerator"] = "tpu_pod"
	var inference_errors = _computer_workload_errors(
		_find_by_id(COMPUTER_WORKLOADS, "ai_inference")
	)
	var training_accelerator_rejected = false
	for error_message in inference_errors:
		if str(error_message).contains("compatible inference accelerator"):
			training_accelerator_rejected = true
			break
	state = original_state
	_record_test("Training-only TPU rejected for inference", training_accelerator_rejected)
	state = _default_state()
	state["lifetime"] = _bn_from_number(float(ERAS[4]["threshold"]))
	state["computer_equipped"].merge(
		{
			"processor": "enthusiast_cpu",
			"board": "enthusiast_board",
			"memory": "ddr5_32",
			"storage": "nvme_gen4",
			"display": "display_4k",
			"case": "tower_case",
			"graphics": "gpu_gaming",
			"power": "psu_850",
			"cooler": "tube_blower"
		},
		true
	)
	var hot_project = _find_by_id(COMPUTER_WORKLOADS, "high_end_render")
	var hot_project_runs = _computer_workload_errors(hot_project).is_empty()
	var fan_limited_performance = _computer_assembly_thermal_factor()
	state["computer_equipped"]["cooler"] = "liquid_1200"
	var liquid_cooled_performance = _computer_assembly_thermal_factor()
	_record_test(
		"Overheated compatible builds run with reduced performance",
		hot_project_runs and fan_limited_performance < 1.0
	)
	_record_test(
		"Stronger cooling removes thermal throttling",
		liquid_cooled_performance > fan_limited_performance
	)
	state = original_state
	_test_summary = "%s/%s self-tests passed" % [str(_test_passed), str(_test_total)]


func _record_test(test_name, succeeded):
	_test_total += 1
	if succeeded:
		_test_passed += 1
	else:
		push_error("Compute Ascension self-test failed: %s" % test_name)


func _bn(mantissa, exponent = 0):
	var m = float(mantissa)
	var e = int(exponent)
	if is_nan(m) or is_inf(m) or m == 0.0:
		return _bn_zero()
	if m < 0.0:
		m = -m
	var adjust = int(floor(log(m) / log(10.0)))
	m /= pow(10.0, adjust)
	e += adjust
	return {"m": m, "e": e}


func _bn_zero():
	return {"m": 0.0, "e": 0}


func _bn_from_number(value):
	var number = float(value)
	if number <= 0.0 or is_nan(number):
		return _bn_zero()
	if is_inf(number):
		return {"m": 1.0, "e": 1000000000}
	return _bn(number, 0)


func _bn_from_variant(value):
	if value is Dictionary and value.has("m") and value.has("e"):
		return _bn(float(value["m"]), int(value["e"]))
	if value is float or value is int:
		return _bn_from_number(value)
	return _bn_zero()


func _bn_from_log10(log_value):
	if is_nan(log_value):
		return _bn_zero()
	if log_value < -300.0:
		return _bn_zero()
	var exponent = int(floor(log_value))
	return _bn(pow(10.0, log_value - float(exponent)), exponent)


func _bn_log10(value):
	var number = _bn_from_variant(value)
	if float(number["m"]) <= 0.0:
		return -INF
	return log(float(number["m"])) / log(10.0) + float(number["e"])


func _bn_add(left, right):
	var a = _bn_from_variant(left)
	var b = _bn_from_variant(right)
	if float(a["m"]) <= 0.0:
		return b
	if float(b["m"]) <= 0.0:
		return a
	if int(a["e"]) < int(b["e"]):
		var swap = a
		a = b
		b = swap
	var difference = int(a["e"]) - int(b["e"])
	if difference > 16:
		return a
	return _bn(float(a["m"]) + float(b["m"]) / pow(10.0, difference), int(a["e"]))


func _bn_sub(left, right):
	var a = _bn_from_variant(left)
	var b = _bn_from_variant(right)
	if _bn_cmp(a, b) <= 0:
		return _bn_zero()
	var difference = int(a["e"]) - int(b["e"])
	if difference > 16:
		return a
	return _bn(float(a["m"]) - float(b["m"]) / pow(10.0, difference), int(a["e"]))


func _bn_mul_float(value, factor):
	var number = _bn_from_variant(value)
	var scalar = float(factor)
	if float(number["m"]) <= 0.0 or scalar <= 0.0 or is_nan(scalar):
		return _bn_zero()
	if is_inf(scalar):
		return {"m": 1.0, "e": 1000000000}
	return _bn(float(number["m"]) * scalar, int(number["e"]))


func _bn_mul(left, right):
	var a = _bn_from_variant(left)
	var b = _bn_from_variant(right)
	if float(a["m"]) <= 0.0 or float(b["m"]) <= 0.0:
		return _bn_zero()
	return _bn(float(a["m"]) * float(b["m"]), int(a["e"]) + int(b["e"]))


func _bn_div_float(value, divisor):
	if float(divisor) <= 0.0:
		return _bn_zero()
	return _bn_mul_float(value, 1.0 / float(divisor))


func _bn_cmp(left, right):
	var a = _bn_from_variant(left)
	var b = _bn_from_variant(right)
	var result = 0
	if float(a["m"]) <= 0.0:
		if float(b["m"]) > 0.0:
			result = -1
	elif float(b["m"]) <= 0.0:
		result = 1
	elif int(a["e"]) > int(b["e"]):
		result = 1
	elif int(a["e"]) < int(b["e"]):
		result = -1
	elif float(a["m"]) > float(b["m"]):
		result = 1
	elif float(a["m"]) < float(b["m"]):
		result = -1
	return result


func _bn_floor(value):
	var number = _bn_from_variant(value)
	if float(number["m"]) <= 0.0 or int(number["e"]) < 0:
		return _bn_zero()
	if int(number["e"]) >= 15:
		return number
	return _bn_from_number(floor(_bn_to_float(number)))


func _bn_to_float(value):
	var number = _bn_from_variant(value)
	if float(number["m"]) <= 0.0:
		return 0.0
	if int(number["e"]) > 300:
		return INF
	if int(number["e"]) < -300:
		return 0.0
	return float(number["m"]) * pow(10.0, int(number["e"]))


func _format_bn(value):
	var number = _bn_from_variant(value)
	if float(number["m"]) <= 0.0:
		return "0"
	var exponent = int(number["e"])
	var mantissa = float(number["m"])
	if exponent < 3:
		return "%.2f" % _bn_to_float(number)
	var suffixes = ["K", "M", "B", "T", "Qa", "Qi"]
	var suffix_index = int(floor(float(exponent) / 3.0)) - 1
	if suffix_index >= 0 and suffix_index < suffixes.size():
		var scaled = mantissa * pow(10.0, exponent - (suffix_index + 1) * 3)
		return "%.2f %s" % [scaled, suffixes[suffix_index]]
	return "%.2fe%d" % [mantissa, exponent]


func _format_number(number):
	return _format_bn(_bn_from_number(float(number)))


func _build_ui():
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	_root_column = VBoxContainer.new()
	_root_column.add_theme_constant_override("separation", 10)
	margin.add_child(_root_column)

	var header = PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.surface(UI.SURFACE, UI.BORDER, 14, 12))
	_root_column.add_child(header)
	var header_row = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	header.add_child(header_row)
	var profile = VBoxContainer.new()
	profile.custom_minimum_size.x = 200
	profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile.add_theme_constant_override("separation", 1)
	header_row.add_child(profile)
	var profile_tag = _label("●  SYSTEM ONLINE", 11, GREEN)
	profile.add_child(profile_tag)
	_header_era = _label("", 15, TEXT)
	_header_era.clip_text = true
	profile.add_child(_header_era)
	_header_lifetime = _label("", 12, MUTED)
	_header_lifetime.clip_text = true
	profile.add_child(_header_lifetime)

	var identity = VBoxContainer.new()
	identity.custom_minimum_size.x = 300
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_theme_constant_override("separation", 0)
	header_row.add_child(identity)
	_title_display = AscensionTitle.new()
	_title_display.custom_minimum_size = Vector2(300, 38)
	identity.add_child(_title_display)
	var subtitle = _label("COMPUTING LAB  /  CONTROL ROOM", 11, MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity.add_child(subtitle)

	var numbers = VBoxContainer.new()
	numbers.custom_minimum_size.x = 200
	numbers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numbers.add_theme_constant_override("separation", 1)
	header_row.add_child(numbers)
	_header_wallet = _label("", 17, TEXT)
	_header_rate = _label("", 14, CYAN)
	_header_cores = _label("", 12, MUTED)
	for label in [_header_wallet, _header_rate, _header_cores]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.clip_text = true
		numbers.add_child(label)

	_fallback_row = HFlowContainer.new()
	_fallback_row.add_theme_constant_override("h_separation", 8)
	_root_column.add_child(_fallback_row)
	_fallback_menu = Button.new()
	_fallback_menu.text = "Sections  ▾"
	_fallback_menu.pressed.connect(_open_section_menu.bind(_fallback_menu))
	_style_button(_fallback_menu)
	_fallback_row.add_child(_fallback_menu)
	_fallback_missions = Button.new()
	_fallback_missions.text = "Missions"
	_style_button(_fallback_missions)
	_fallback_missions.pressed.connect(_open_dashboard_drawer.bind("left"))
	_fallback_row.add_child(_fallback_missions)
	_fallback_resources = Button.new()
	_fallback_resources.text = "Resources"
	_style_button(_fallback_resources)
	_fallback_resources.pressed.connect(_open_dashboard_drawer.bind("right"))
	_fallback_row.add_child(_fallback_resources)
	_notice_label = _label("", 13, GREEN)
	_notice_label.visible = false
	_root_column.add_child(_notice_label)

	_dashboard_row = HBoxContainer.new()
	_dashboard_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dashboard_row.add_theme_constant_override("separation", 10)
	_root_column.add_child(_dashboard_row)
	_left_sidebar = DashboardSidebar.new()
	_left_sidebar.side = "left"
	_left_sidebar.custom_minimum_size.x = 202
	_left_sidebar.open_menu.connect(_open_section_menu.bind(null))
	_left_sidebar.navigate.connect(_switch_tab)
	_left_sidebar.inspect_device.connect(_inspect_device)
	_left_sidebar.run_starter.connect(_run_computer_project.bind("manual_arithmetic"))
	_dashboard_row.add_child(_left_sidebar)

	var center = PanelContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_theme_stylebox_override("panel", UI.surface(UI.SURFACE, UI.BORDER, 14, 9))
	_dashboard_row.add_child(center)
	_page_body = ScrollContainer.new()
	_page_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(_page_body)
	_page_stack = VBoxContainer.new()
	_page_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_stack.add_theme_constant_override("separation", 10)
	_page_body.add_child(_page_stack)

	_right_sidebar = DashboardSidebar.new()
	_right_sidebar.side = "right"
	_right_sidebar.custom_minimum_size.x = 206
	_dashboard_row.add_child(_right_sidebar)
	resized.connect(_resize_dashboard)
	_resize_dashboard()
	_build_tab(current_tab)


func _resize_dashboard():
	if not is_instance_valid(_dashboard_row):
		return
	var narrow = size.x < 690
	_left_sidebar.visible = not narrow
	_right_sidebar.visible = size.x >= 980
	_fallback_row.visible = size.x < 980
	_fallback_menu.visible = narrow
	_fallback_missions.visible = narrow
	_fallback_resources.visible = size.x < 980
	_left_sidebar.custom_minimum_size.x = 180 if size.x < 980 else 202


func _open_dashboard_drawer(side: String) -> void:
	if is_instance_valid(_dashboard_drawer):
		_close_dashboard_drawer()
	_dashboard_drawer = Control.new()
	_dashboard_drawer.z_index = 95
	_dashboard_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dashboard_drawer)
	_dashboard_drawer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade = ColorRect.new()
	shade.color = Color(0.025, 0.035, 0.065, 0.65)
	_dashboard_drawer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			_close_dashboard_drawer()
	)
	var center = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dashboard_drawer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.surface(UI.SURFACE, UI.BORDER, 14, 12))
	panel.custom_minimum_size = Vector2(minf(380, maxf(220, size.x - 32)), minf(540, maxf(180, size.y - 32)))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var header = HBoxContainer.new()
	column.add_child(header)
	var title = _label("Missions" if side == "left" else "Resources", 20, TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button = Button.new()
	close_button.text = "×"
	close_button.tooltip_text = "Close (Esc)"
	_style_button(close_button)
	close_button.pressed.connect(_close_dashboard_drawer)
	header.add_child(close_button)
	_drawer_sidebar = DashboardSidebar.new()
	_drawer_sidebar.side = side
	_drawer_sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_drawer_sidebar.navigate.connect(_drawer_navigate)
	_drawer_sidebar.inspect_device.connect(_drawer_inspect)
	_drawer_sidebar.run_starter.connect(_drawer_run_starter)
	_drawer_sidebar.open_menu.connect(_drawer_open_sections)
	column.add_child(_drawer_sidebar)
	_drawer_sidebar.update_dashboard(_dashboard_snapshot())


func _close_dashboard_drawer() -> void:
	if is_instance_valid(_dashboard_drawer):
		_dashboard_drawer.queue_free()
	_dashboard_drawer = null
	_drawer_sidebar = null


func _drawer_navigate(section: String) -> void:
	_close_dashboard_drawer()
	_switch_tab(section)


func _drawer_inspect(slot: String) -> void:
	_close_dashboard_drawer()
	_inspect_device(slot)


func _drawer_run_starter() -> void:
	_close_dashboard_drawer()
	_run_computer_project("manual_arithmetic")


func _drawer_open_sections() -> void:
	_close_dashboard_drawer()
	_open_section_menu(_fallback_menu if _fallback_menu.visible else _left_sidebar.menu_button)


func _input(event: InputEvent) -> void:
	if is_instance_valid(_dashboard_drawer) and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close_dashboard_drawer()


func _open_section_menu(anchor = null):
	if is_instance_valid(_section_menu):
		_section_menu.queue_free()
		return
	var source = anchor if is_instance_valid(anchor) else _left_sidebar.menu_button
	_section_menu = SectionMenu.new()
	_section_menu.active = current_tab
	_section_menu.anchor_rect = Rect2(source.global_position - global_position, source.size)
	_section_menu.selected.connect(_switch_tab)
	_section_menu.z_index = 100
	add_child(_section_menu)
	_section_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _switch_tab(tab_name):
	if is_instance_valid(_section_menu):
		_section_menu.queue_free()
	_section_menu = null
	if tab_name in ["circuit", "overdrive"]:
		if current_tab != "workshop" or not is_instance_valid(_desk_panel):
			_switch_tab("workshop")
		if is_instance_valid(_desk_panel):
			_desk_panel.open_circuit()
			if tab_name == "overdrive":
				_desk_panel.circuit_view.select_page("overdrive")
		return
	current_tab = tab_name
	_notice = ""
	_build_tab(current_tab)
	_refresh_ui()


func _inspect_device(slot: String) -> void:
	if current_tab != "workshop" or not is_instance_valid(_desk_panel):
		_switch_tab("workshop")
	if is_instance_valid(_desk_panel):
		_desk_panel._select(slot)


func _build_tab(tab_name):
	if not is_instance_valid(_page_stack):
		return
	for child in _page_stack.get_children():
		child.queue_free()
	_desk_panel = null
	_page_body.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
		if tab_name == "workshop"
		else ScrollContainer.SCROLL_MODE_AUTO
	)
	_page_stack.size_flags_vertical = (
		Control.SIZE_EXPAND_FILL if tab_name == "workshop" else Control.SIZE_FILL
	)
	_dynamic_labels.clear()
	_hardware_labels.clear()
	_hardware_buttons.clear()
	_research_labels.clear()
	_research_buttons.clear()
	_specialist_labels.clear()
	_specialist_buttons.clear()
	_expedition_labels.clear()
	_expedition_buttons.clear()
	_challenge_labels.clear()
	_challenge_buttons.clear()
	_prestige_labels.clear()
	_prestige_buttons.clear()
	_mode_buttons.clear()
	_settings_buttons.clear()
	_component_labels.clear()
	_component_buttons.clear()
	_project_labels.clear()
	_project_buttons.clear()
	_assembly_status_label = null
	_assembly_rating_label = null
	_assembly_health_label = null
	_computer_research_label = null
	_lab_automation_button = null
	_telemetry_bars.clear()
	if tab_name != "workshop":
		var heading_row = HBoxContainer.new()
		heading_row.add_theme_constant_override("separation", 10)
		_page_stack.add_child(heading_row)
		heading_row.add_child(SectionMenu.make_icon(str(tab_name), CYAN, 28))
		var heading_stack = VBoxContainer.new()
		heading_stack.add_theme_constant_override("separation", 0)
		heading_row.add_child(heading_stack)
		heading_stack.add_child(_label("CONTROL ROOM  /  WORKSPACE", 11, MUTED))
		heading_stack.add_child(_label(SectionMenu.section_name(str(tab_name)), 23, TEXT))
	match tab_name:
		"workshop":
			_build_workshop_tab()
		"compute":
			_build_compute_tab()
		"research":
			_build_research_tab()
		"crew":
			_build_crew_tab()
		"expeditions":
			_build_expeditions_tab()
		"challenges":
			_build_challenges_tab()
		"prestige":
			_build_prestige_tab()
		"assembly":
			_build_assembly_tab()
		"projects":
			_build_projects_tab()
		"settings":
			_build_settings_tab()
		_:
			_build_compute_tab()
	_refresh_ui()




func _build_workshop_tab():
	_desk_panel = preload("res://desk_panel.gd").new()
	_page_stack.add_child(_desk_panel)
	_desk_panel.buy_requested.connect(_buy_computer_part)
	_desk_panel.equip_requested.connect(_equip_computer_part)
	_desk_panel.projects_requested.connect(_switch_tab.bind("projects"))
	_desk_panel.starter_requested.connect(_run_computer_project.bind("manual_arithmetic"))
	_desk_panel.circuit_upgrade_requested.connect(_upgrade_circuit)
	_desk_panel.circuit_fan_requested.connect(_spin_circuit_fan)
	_desk_panel.event_requested.connect(_start_circuit_event)
	_desk_panel.bench_requested.connect(_claim_bench)
	_desk_panel.overdrive_finished.connect(_claim_overdrive)

func _claim_overdrive(id: int, score: int) -> void:
	var reward := preload("res://overdrive.gd").claim(state["circuit"], id, score)
	if reward > 0:
		state["credits"] = _bn_add(state["credits"], _bn_from_number(float(reward)))
		_notice = "Overdrive stage %d cleared. +%d credits." % [id + 1, reward]
	_refresh_ui()

func _claim_bench(id: int, choice: int) -> void:
	var reward := Bench.claim(state["circuit"], id, choice)
	if reward > 0:
		state["credits"] = _bn_add(state["credits"], _bn_from_number(float(reward)))
		_notice = "PC Bench case solved. +%d credits." % reward
		_refresh_ui()

func _start_circuit_event() -> void:
	if Circuit.start_event(state["circuit"]):
		_refresh_ui()

func _upgrade_circuit(key: String) -> void:
	var cost = Circuit.upgrade_cost(state["circuit"], key)
	if cost < 0:
		return
	var price = _bn_from_number(float(cost))
	if not Circuit.affordable(_bn_to_float(state["credits"]), cost):
		_notice = "Insufficient compute credits for this circuit upgrade."
		_refresh_ui()
		return
	state["credits"] = _bn_sub(state["credits"], price)
	state["circuit"][key] = int(state["circuit"][key]) + 1
	_notice = "Circuit upgrade installed."
	_refresh_ui()

func _spin_circuit_fan() -> void:
	if Circuit.spin_fan(state["circuit"]):
		_notice = "Manual cooling boost active."
		_refresh_ui()


func _desk_part_warning(part, slot):
	var board = _computer_equipment_part("board")
	var cpu = _computer_equipment_part("processor")
	var memory = _computer_equipment_part("memory")
	if slot == "processor" and part.has("socket") and not board.is_empty():
		if str(part["socket"]) != str(board.get("socket", "")):
			return "Requires a motherboard with socket %s." % str(part["socket"])
	if slot == "memory" and part.has("memory_standard") and not board.is_empty():
		if str(part["memory_standard"]) != str(board.get("memory_standard", "")):
			return "Requires a %s motherboard." % str(part["memory_standard"])
	if slot == "board":
		if not cpu.is_empty() and str(cpu.get("socket", "")) != str(part.get("socket", "")):
			return "Installed CPU uses a different socket."
		if (
			not memory.is_empty()
			and str(memory.get("memory_standard", "")) != str(part.get("memory_standard", ""))
		):
			return "Installed RAM uses a different memory standard."
	return ""


func _refresh_desk():
	if not is_instance_valid(_desk_panel):
		return
	var slots = {}
	var ids = DESK_ROLES.keys()
	for slot in ids:
		var installed = _computer_equipment_part(slot)
		var options = []
		for part in COMPUTER_PARTS:
			if not _computer_slot_accepts(part, slot):
				continue
			var id = str(part["id"])
			var unlocked = _computer_part_unlocked(part)
			var equipped = str(state["computer_equipped"].get(slot, "")) == id
			var can_equip = _computer_can_equip(id, slot)
			var price = _bn_from_number(float(part.get("cost", 0)))
			var affordable = _bn_cmp(state["credits"], price) >= 0
			var action = (
				"Install"
				if can_equip
				else "Installed" if equipped else "Buy · %s" % _format_bn(price)
			)
			var detail = _computer_part_specs(part)
			var reason = _desk_part_warning(part, slot) if not equipped else ""
			var priority = (
				0
				if equipped
				else 1 if can_equip else 2 if unlocked and affordable else 3 if unlocked else 4
			)
			if not unlocked:
				action = (
					"Era %s required" % str(int(part["era"]) + 1)
					if int(part["era"]) > _era_index()
					else "Research required"
				)
				reason = (
					"Advance to the required era."
					if int(part["era"]) > _era_index()
					else "Earn more engineering research."
				)
			elif not can_equip and not equipped and not affordable:
				reason = (reason + " " if reason != "" else "") + "Insufficient compute credits."
			options.append(
				{
					"id": id,
					"name": part["name"],
					"description": part["description"],
					"detail": detail,
					"action": action,
					"reason": reason,
					"priority": priority,
					"cost": float(part.get("cost", 0)),
					"enabled": unlocked and (can_equip or (not equipped and affordable)),
					"equip": can_equip
				}
			)
		options.sort_custom(
			func(a, b):
				if a["priority"] != b["priority"]:
					return a["priority"] < b["priority"]
				return a["cost"] > b["cost"]
		)
		slots[slot] = {
			"name": DESK_ROLES[slot][0],
			"role": DESK_ROLES[slot][1],
			"installed": installed.get("name", "Empty"),
			"options": options
		}
	var errors = _computer_compatibility_errors()
	var status = (
		"Build warnings: %s" % errors[0] if not errors.is_empty() else "No compatibility warnings."
	)
	var overview = "Run the starter contract for credits and research. Buy compute hardware in Compute for passive income. New eras unlock as lifetime compute grows."
	var equipment_names = {}
	for slot in state["computer_equipped"]:
		var part = _computer_equipment_part(slot)
		if not part.is_empty():
			equipment_names[slot] = part["name"]
	var telemetry = state["circuit"].duplicate()
	telemetry["credits"] = _bn_to_float(state["credits"])
	telemetry["credit_text"] = _format_bn(state["credits"])
	_desk_panel.set_snapshot(
		{
			"slot_ids": ids,
			"slots": slots,
			"status": status,
			"overview": overview,
			"equipped": state["computer_equipped"].duplicate(),
			"equipment_names": equipment_names,
			"circuit": telemetry
		}
	)


func _build_compute_tab():
	var grid_panel = _new_panel(
		"GRID TELEMETRY",
		"Turbo boosts throughput but raises power draw and heat. If cooling cannot keep up, the grid throttles output; improve cooling or use Eco mode."
	)
	_page_stack.add_child(grid_panel)
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 8)
	grid_panel.get_child(0).add_child(grid)
	_add_dynamic_label(grid, "telemetry_power", "", TEXT, 13)
	_add_dynamic_label(grid, "telemetry_heat", "", TEXT, 13)
	_add_dynamic_label(grid, "telemetry_factor", "", TEXT, 13)
	_add_dynamic_label(grid, "telemetry_coherence", "", TEXT, 13)
	_add_dynamic_label(grid, "milestone_status", "", MUTED, 12)
	var mode_row = HFlowContainer.new()
	mode_row.add_theme_constant_override("h_separation", 8)
	grid_panel.get_child(0).add_child(mode_row)
	for mode in ["eco", "balanced", "turbo"]:
		var button = Button.new()
		button.text = mode.capitalize()
		_style_button(button)
		button.pressed.connect(_set_mode.bind(mode))
		mode_row.add_child(button)
		_mode_buttons[mode] = button
	var telemetry = HBoxContainer.new()
	telemetry.custom_minimum_size.y = 42
	telemetry.add_theme_constant_override("separation", 3)
	grid_panel.get_child(0).add_child(telemetry)
	for i in range(28):
		var bar = ColorRect.new()
		bar.color = Color("#164257")
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size = Vector2(4, 5)
		telemetry.add_child(bar)
		_telemetry_bars.append(bar)

	var hardware_panel = _new_panel(
		"COMPUTE HARDWARE",
		"Buy units to increase compute throughput. Bulk buys use exact geometric cost sums."
	)
	_page_stack.add_child(hardware_panel)
	for item in HARDWARE:
		var card = _item_card(hardware_panel.get_child(0), item["name"])
		var info = _label("", 14, MUTED)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(info)
		_hardware_labels[item["id"]] = info
		var row = _action_row(card)
		var buttons = []
		for amount in [1, 10, -1]:
			var button = Button.new()
			button.custom_minimum_size.y = 36
			_style_button(button)
			button.pressed.connect(_buy_hardware.bind(item["id"], amount))
			row.add_child(button)
			buttons.append(button)
		_hardware_buttons[item["id"]] = buttons


func _build_research_tab():
	var branches = ["Compute", "Power & Cooling", "Automation", "Artifacts"]
	for branch in branches:
		var panel = _new_panel(branch, "Permanent research upgrades for this compute cycle.")
		_page_stack.add_child(panel)
		for item in RESEARCH:
			if item["branch"] != branch:
				continue
			var card = _item_card(panel.get_child(0), item["name"], item["description"])
			var status = _label("", 14, CYAN)
			card.add_child(status)
			_research_labels[item["id"]] = status
			var row = _action_row(card)
			var button = Button.new()
			button.custom_minimum_size.y = 36
			_style_button(button)
			button.pressed.connect(_buy_research.bind(item["id"]))
			row.add_child(button)
			_research_buttons[item["id"]] = button


func _build_crew_tab():
	var panel = _new_panel(
		"SPECIALISTS", "Hire specialists for permanent bonuses and activate their timed abilities."
	)
	_page_stack.add_child(panel)
	for item in SPECIALISTS:
		var card = _item_card(
			panel.get_child(0), "%s  ·  %s" % [item["name"], item["role"]], item["description"]
		)
		var status = _label("", 14, CYAN)
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(status)
		_specialist_labels[item["id"]] = status
		var row = _action_row(card)
		var hire = Button.new()
		hire.custom_minimum_size.y = 36
		_style_button(hire)
		hire.pressed.connect(_hire_specialist.bind(item["id"]))
		row.add_child(hire)
		var active = Button.new()
		active.text = item["active_name"]
		active.custom_minimum_size.y = 36
		_style_button(active)
		active.pressed.connect(_activate_specialist.bind(item["id"]))
		row.add_child(active)
		_specialist_buttons[item["id"]] = [hire, active]


func _build_expeditions_tab():
	var panel = _new_panel(
		"EXPEDITIONS", "Launch a timed expedition for compute and a chance to recover an artifact."
	)
	_page_stack.add_child(panel)
	var active_label = _add_dynamic_label(
		panel.get_child(0), "expedition_active", "No expedition underway.", CYAN, 13
	)
	active_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for item in EXPEDITIONS:
		var card = _item_card(panel.get_child(0), item["name"])
		var desc = _label(
			(
				"%ss  ·  ×%s reward  ·  %s%% artifact chance"
				% [
					str(int(item["duration"])),
					str(int(item["reward"])),
					str(int(float(item["artifact_chance"]) * 100.0))
				]
			),
			14,
			MUTED
		)
		card.add_child(desc)
		var row = _action_row(card)
		var button = Button.new()
		button.custom_minimum_size.y = 36
		_style_button(button)
		button.pressed.connect(_start_expedition.bind(item["id"]))
		row.add_child(button)
		_expedition_buttons[item["id"]] = button
		_expedition_labels[item["id"]] = desc
	var artifact_panel = _new_panel(
		"RECOVERED ARTIFACTS", "Bonuses stack. Artifact research improves their effectiveness."
	)
	_page_stack.add_child(artifact_panel)
	var artifact_label = _add_dynamic_label(
		artifact_panel.get_child(0), "artifact_inventory", "", MUTED, 12
	)
	artifact_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_challenges_tab():
	var panel = _new_panel(
		"COMPUTE CHALLENGES",
		"Complete a challenge in one run to earn Quantum Cores. Rebooting resets run progress."
	)
	_page_stack.add_child(panel)
	var active_label = _add_dynamic_label(
		panel.get_child(0), "challenge_active", "No active challenge.", CYAN, 13
	)
	active_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for item in CHALLENGES:
		var card = _item_card(
			panel.get_child(0),
			item["name"],
			"%s  ·  Reward: %s Quantum Cores" % [item["description"], _format_number(item["reward"])]
		)
		var status = _label("", 14, CYAN)
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(status)
		_challenge_labels[item["id"]] = status
		var row = _action_row(card)
		var button = Button.new()
		button.custom_minimum_size.y = 36
		_style_button(button)
		button.pressed.connect(_start_challenge.bind(item["id"]))
		row.add_child(button)
		_challenge_buttons[item["id"]] = button
	var abandon = Button.new()
	abandon.text = "Abandon Active Challenge"
	abandon.custom_minimum_size.y = 38
	_style_button(abandon)
	abandon.pressed.connect(_abandon_challenge)
	panel.get_child(0).add_child(abandon)


func _build_prestige_tab():
	var overview = _new_panel(
		"QUANTUM REBOOT",
		"Reset current-cycle compute, hardware, and research in exchange for permanent Quantum Cores."
	)
	_page_stack.add_child(overview)
	_add_dynamic_label(overview.get_child(0), "prestige_gain", "", CYAN, 14)
	var reboot = Button.new()
	reboot.text = "Reboot for Quantum Cores"
	reboot.custom_minimum_size.y = 42
	_style_button(reboot)
	reboot.pressed.connect(_reboot)
	overview.get_child(0).add_child(reboot)
	for item in PRESTIGE_UPGRADES:
		var card = _item_card(overview.get_child(0), item["name"], item["description"])
		var status = _label("", 14, CYAN)
		card.add_child(status)
		_prestige_labels[item["id"]] = status
		var row = _action_row(card)
		var button = Button.new()
		button.custom_minimum_size.y = 36
		_style_button(button)
		button.pressed.connect(_buy_prestige_upgrade.bind(item["id"]))
		row.add_child(button)
		_prestige_buttons[item["id"]] = button
	var ascension = _new_panel(
		"ASCENSION",
		(
			"At 100 trillion lifetime compute, ascend for a permanent ×50% compute bonus "
			+ "and unlock endless mode."
		)
	)
	_page_stack.add_child(ascension)
	_add_dynamic_label(ascension.get_child(0), "ascension_status", "", MUTED, 12)
	var ascend_button = Button.new()
	ascend_button.text = "Ascend — reset current cycle"
	ascend_button.custom_minimum_size.y = 42
	_style_button(ascend_button)
	ascend_button.pressed.connect(_ascend)
	ascension.get_child(0).add_child(ascend_button)


func _build_settings_tab():
	var panel = _new_panel(
		"SETTINGS", "Local save file, offline progress, and automation controls."
	)
	_page_stack.add_child(panel)
	for setting_id in ["autosave", "offline", "auto_buy"]:
		var text = (
			{
				"autosave": "Autosave every 30 seconds",
				"offline": "Earn offline progress (up to 12 hours at 75% rate)",
				"auto_buy": "Automatically buy the most advanced affordable hardware"
			}
			. get(setting_id, setting_id)
		)
		var card = _item_card(panel.get_child(0), text)
		var row = _action_row(card)
		var button = Button.new()
		button.custom_minimum_size.y = 36
		_style_button(button)
		button.pressed.connect(_toggle_setting.bind(setting_id))
		row.add_child(button)
		_settings_buttons[setting_id] = button
	var actions = HFlowContainer.new()
	actions.add_theme_constant_override("separation", 8)
	panel.get_child(0).add_child(actions)
	var save = Button.new()
	save.text = "Save Now"
	save.custom_minimum_size.y = 38
	_style_button(save)
	save.pressed.connect(_save_now)
	actions.add_child(save)
	var reset_settings = Button.new()
	reset_settings.text = "Reset Settings"
	reset_settings.custom_minimum_size.y = 38
	_style_button(reset_settings)
	reset_settings.pressed.connect(_reset_settings)
	actions.add_child(reset_settings)
	var reset_game = Button.new()
	reset_game.text = "Reset Game"
	reset_game.custom_minimum_size.y = 38
	reset_game.add_theme_color_override("font_color", RED)
	_style_button(reset_game)
	reset_game.pressed.connect(_confirm_reset_game)
	actions.add_child(reset_game)
	_add_dynamic_label(panel.get_child(0), "save_status", "", MUTED, 11)
	_add_dynamic_label(panel.get_child(0), "self_test_status", _test_summary, CYAN, 12)
	var tests = Button.new()
	tests.text = "Run Self-Tests"
	tests.custom_minimum_size.y = 38
	_style_button(tests)
	tests.pressed.connect(_rerun_self_tests)
	panel.get_child(0).add_child(tests)
	var help = _new_panel(
		"ABOUT",
		(
			"Compute Ascension is a local single-player incremental game. "
			+ "Saves are stored in the Godot user data folder. "
			+ "The display uses an overflow-safe mantissa/exponent number model."
		)
	)
	_page_stack.add_child(help)


func _build_assembly_tab():
	var status_panel = _new_panel(
		"COMPUTER ASSEMBLY",
		"High-clock, many-core CPUs can boost benchmark speed but draw more power and make more heat. Install stronger fans or liquid cooling to prevent thermal throttling; overheated projects still run, but slower."
	)
	_page_stack.add_child(status_panel)
	_computer_research_label = _add_dynamic_label(
		status_panel.get_child(0), "computer_research", "", CYAN, 13
	)
	_assembly_rating_label = _add_dynamic_label(
		status_panel.get_child(0), "computer_rating", "", TEXT, 12
	)
	_assembly_health_label = _label("", 15, GREEN)
	_assembly_health_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_panel.get_child(0).add_child(_assembly_health_label)
	var actions = _action_row(status_panel.get_child(0))
	var details = Button.new()
	details.text = "Show build details"
	details.toggle_mode = true
	_style_button(details)
	details.toggled.connect(func(open: bool):
		if is_instance_valid(_assembly_status_label):
			_assembly_status_label.visible = open
		details.text = "Hide build details" if open else "Show build details"
	)
	actions.add_child(details)
	_assembly_status_label = _add_dynamic_label(
		status_panel.get_child(0), "computer_compatibility", "", MUTED, 12
	)
	_assembly_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_assembly_status_label.visible = false
	var reset = Button.new()
	reset.text = "Uninstall all (keep purchased parts)"
	reset.custom_minimum_size.y = 38
	_style_button(reset)
	reset.pressed.connect(_clear_computer_assembly)
	actions.add_child(reset)

	var catalog = _new_panel(
		"COMPONENT CATALOG",
		"Hover a part for its engineering role. Compatibility warnings explain why a build will not run."
	)
	_page_stack.add_child(catalog)
	var last_era = -1
	for part in COMPUTER_PARTS:
		var part_era = int(part["era"])
		if part_era != last_era:
			last_era = part_era
			catalog.get_child(0).add_child(
				_label("ERA %s  ·  %s" % [str(part_era + 1), ERAS[part_era]["name"]], 12, CYAN)
			)
		var card = _item_card(
			catalog.get_child(0),
			part["name"],
			"%s  ·  %s" % [part["description"], _computer_part_specs(part)]
		)
		var inventory_label = _label("", 14, CYAN)
		inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(inventory_label)
		_component_labels[str(part["id"])] = inventory_label
		var row = _action_row(card)
		var buy = Button.new()
		buy.custom_minimum_size.y = 36
		_style_button(buy)
		buy.tooltip_text = str(part["description"])
		buy.pressed.connect(_buy_computer_part.bind(str(part["id"])))
		row.add_child(buy)
		var equip_buttons = []
		var targets = _computer_part_targets(part)
		for target_slot in targets:
			var equip = Button.new()
			equip.custom_minimum_size.y = 36
			_style_button(equip)
			equip.tooltip_text = (
				"Install in the %s. Socket, memory, power and thermal compatibility are checked before projects run."
				% _computer_slot_name(target_slot)
			)
			equip.pressed.connect(_equip_computer_part.bind(str(part["id"]), target_slot))
			row.add_child(equip)
			equip_buttons.append(equip)
		_component_buttons[str(part["id"])] = {
			"buy": buy, "equip": equip_buttons, "targets": targets
		}


func _build_projects_tab():
	var overview = _new_panel(
		"ENGINEERING PROJECTS",
		"Benchmarks and client jobs earn compute credits and Engineering Research. A result depends on the parts actually installed."
	)
	_page_stack.add_child(overview)
	_computer_research_label = _add_dynamic_label(
		overview.get_child(0), "computer_research", "", CYAN, 13
	)
	var automation_help = _label(
		"Scheduler Daemon research runs your best compatible contract every 10 seconds.", 14, MUTED
	)
	automation_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overview.get_child(0).add_child(automation_help)
	var automation_row = _action_row(overview.get_child(0))
	_lab_automation_button = Button.new()
	_lab_automation_button.custom_minimum_size.y = 38
	_style_button(_lab_automation_button)
	_lab_automation_button.pressed.connect(_toggle_lab_automation)
	automation_row.add_child(_lab_automation_button)

	var jobs = _new_panel(
		"AVAILABLE WORKLOADS",
		"Specialized processors only score jobs they are designed to handle. Compatibility warnings are actionable build feedback."
	)
	_page_stack.add_child(jobs)
	for workload in COMPUTER_WORKLOADS:
		var card = _item_card(jobs.get_child(0), workload["name"], workload["description"])
		var feedback = _label("", 14, CYAN)
		feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(feedback)
		_project_labels[str(workload["id"])] = feedback
		var row = _action_row(card)
		var run_button = Button.new()
		run_button.custom_minimum_size.y = 38
		_style_button(run_button)
		run_button.pressed.connect(_run_computer_project.bind(str(workload["id"])))
		row.add_child(run_button)
		_project_buttons[str(workload["id"])] = run_button

	var learning = _new_panel(
		"WHAT THE BENCHMARKS TEACH",
		"Socket and RAM generations must match. A PCIe card cannot exceed the board link. PSU capacity and cooling must cover installed loads. ECC reduces memory errors in long jobs. AI training, inference, clusters and quantum kernels each need purpose-built hardware."
	)
	_page_stack.add_child(learning)


func _computer_part_specs(part):
	var details = []
	if part.has("socket"):
		details.append(
			(
				"Socket %s · %s · %s cores/%s threads · %s GHz · %s cache · %s"
				% [
					str(part.get("socket", "none")),
					str(part.get("architecture", "general")),
					str(part.get("cores", 0)),
					str(part.get("threads", 0)),
					str(part.get("clock", 0.0)),
					str(part.get("cache_mb", 0.0)),
					str(part.get("memory_standard", ""))
				]
			)
		)
	if part.has("standard"):
		details.append(
			(
				"%s · %s GB · %s GB/s · %s"
				% [
					str(part["standard"]),
					str(part.get("capacity_gb", 0.0)),
					str(part.get("bandwidth", 0.0)),
					"ECC" if bool(part.get("ecc", false)) else "non-ECC"
				]
			)
		)
	if part.has("memory_standard") and not part.has("socket"):
		details.append(
			(
				"Socket %s · %s memory · PCIe %s · %s GPU slot(s)"
				% [
					str(part.get("socket", "none")),
					str(part.get("memory_standard", "none")),
					str(part.get("pcie", 0.0)),
					str(part.get("gpu_slots", 0))
				]
			)
		)
	if part.has("capacity"):
		details.append(
			(
				"PSU capacity %s W · %s%% efficiency"
				% [str(part["capacity"]), str(int(float(part.get("efficiency", 0.0)) * 100.0))]
			)
		)
	if part.has("cooling"):
		details.append("Cooling %s W" % str(part["cooling"]))
	if part.has("pcie") and not part.has("memory_standard"):
		details.append("PCIe %s · " % str(part["pcie"]))
	if part.has("bandwidth"):
		details.append(
			(
				"%s GB/s bandwidth · %s GB capacity"
				% [str(part["bandwidth"]), str(part.get("capacity_gb", 0.0))]
			)
		)
	if part.has("ai_type"):
		details.append("AI workload: %s" % str(part["ai_type"]))
	if part.has("facility_power"):
		details.append("Facility power +%s W" % str(part["facility_power"]))
	if part.has("resolution"):
		details.append("%s panel" % str(part["resolution"]))
	if part.has("cores") or part.has("pcie") or part.has("power"):
		details.append(
			"%s W draw · %s W heat" % [str(part.get("power", 0.0)), str(part.get("heat", 0.0))]
		)
	if part.has("reliability"):
		details.append("Reliability %s%%" % str(int(float(part["reliability"]) * 100.0)))
	return "  ·  ".join(details)


func _computer_assembly_summary():
	var lines = []
	for slot in state.get("computer_equipped", {}):
		var part = _computer_part(str(state["computer_equipped"][slot]))
		if not part.is_empty():
			lines.append("%s: %s" % [_computer_slot_name(str(slot)), part["name"]])
	return "\n".join(lines) if not lines.is_empty() else "No components installed."


func _computer_power_summary():
	var draw = 0.0
	var heat = 0.0
	var psu_capacity = 0.0
	var facility_power = 0.0
	var cooling = 0.0
	var facility_cooling = 0.0
	for slot in state.get("computer_equipped", {}):
		var part = _computer_part(str(state["computer_equipped"][slot]))
		if part.is_empty():
			continue
		draw += float(part.get("power", 0.0))
		heat += float(part.get("heat", 0.0))
		psu_capacity += float(part.get("capacity", 0.0))
		facility_power += float(part.get("facility_power", 0.0))
		cooling += float(part.get("cooling", 0.0))
		facility_cooling += float(part.get("facility_cooling", 0.0))
	return (
		"Assembly: %s W draw / %s W available · %s W heat / %s W fan cooling"
		% [
			_format_number(draw),
			_format_number(psu_capacity + facility_power),
			_format_number(heat),
			_format_number(cooling + facility_cooling)
		]
	)


func _refresh_computer_ui():
	var research_total = int(state.get("computer_research", 0))
	if is_instance_valid(_computer_research_label):
		_computer_research_label.text = (
			"Engineering Research: %s points · Lifetime compute unlocks Era %s / 9"
			% [_format_number(research_total), str(_era_index() + 1)]
		)
	if _dynamic_labels.has("computer_research"):
		_dynamic_labels["computer_research"].text = (
			"Engineering Research: %s points · Lifetime compute unlocks Era %s / 9"
			% [_format_number(research_total), str(_era_index() + 1)]
		)
	if is_instance_valid(_assembly_rating_label):
		var thermal_percent = int(round(_computer_assembly_thermal_factor() * 100.0))
		_assembly_rating_label.text = (
			"%s · Build performance %s%% after thermal/power limits · Workshop production multiplier ×%.2f"
			% [_computer_power_summary(), str(thermal_percent), _computer_business_multiplier()]
		)
	if is_instance_valid(_assembly_status_label):
		var errors = _computer_compatibility_errors()
		if is_instance_valid(_assembly_health_label):
			_assembly_health_label.text = "●  Compatible build" if errors.is_empty() else "●  " + str(errors[0])
			_assembly_health_label.add_theme_color_override("font_color", GREEN if errors.is_empty() else RED)
		if errors.is_empty():
			_assembly_status_label.text = "COMPATIBLE BUILD\n%s" % _computer_assembly_summary()
			_assembly_status_label.add_theme_color_override("font_color", GREEN)
		else:
			_assembly_status_label.text = (
				"%s\n%s\n%s"
				% [
					(
						(
							"THERMAL / POWER THROTTLING · performance %s%%"
							% str(int(round(_computer_assembly_thermal_factor() * 100.0)))
						)
						if _computer_blocking_compatibility_errors().is_empty()
						else "BUILD WARNINGS"
					),
					"\n".join(errors),
					_computer_assembly_summary()
				]
			)
			_assembly_status_label.add_theme_color_override("font_color", RED)
	for part in COMPUTER_PARTS:
		var part_id = str(part["id"])
		if not _component_buttons.has(part_id):
			continue
		var owned = _computer_component_owned(part_id)
		var installed = _computer_installed_count(part_id)
		var unlocked = _computer_part_unlocked(part)
		if unlocked:
			_component_labels[part_id].text = (
				"Owned %s · Installed %s" % [str(owned), str(installed)]
			)
		elif int(part["era"]) > _era_index():
			_component_labels[part_id].text = "Unlocks in Era %s" % str(int(part["era"]) + 1)
		else:
			_component_labels[part_id].text = (
				"Needs %s research" % _format_number(part.get("research_cost", 0))
			)
		var buttons = _component_buttons[part_id]
		buttons["buy"].text = "Buy · %s" % _format_number(part.get("cost", 0.0))
		buttons["buy"].disabled = (
			not unlocked
			or _bn_cmp(state["credits"], _bn_from_number(float(part.get("cost", 0.0)))) < 0
		)
		for index in range(buttons["equip"].size()):
			var target_slot = str(buttons["targets"][index])
			var is_installed = str(state["computer_equipped"].get(target_slot, "")) == part_id
			buttons["equip"][index].text = (
				"Installed" if is_installed else "Equip %s" % str(index + 1)
			)
			buttons["equip"][index].disabled = (
				not unlocked or not _computer_can_equip(part_id, target_slot)
			)
	if is_instance_valid(_lab_automation_button):
		var unlocked = _has_research("au1")
		_lab_automation_button.text = (
			"Pause Auto Contracts"
			if bool(state.get("lab_automation", false))
			else "Start Auto Contracts"
		)
		_lab_automation_button.disabled = not unlocked
	for workload in COMPUTER_WORKLOADS:
		var workload_id = str(workload["id"])
		if not _project_buttons.has(workload_id):
			continue
		var errors = _computer_workload_errors(workload)
		var score = _computer_workload_score(workload)
		if errors.is_empty() and score > 0.0:
			_project_labels[workload_id].text = (
				"Score %.1f · %s%% reliable · Thermal %s%%"
				% [
					score,
					str(int(round(_computer_system_reliability() * 100.0))),
					str(int(round(_computer_assembly_thermal_factor() * 100.0)))
				]
			)
			_project_buttons[workload_id].text = (
				"Run · %s" % _format_number(workload["base_reward"])
			)
			_project_buttons[workload_id].disabled = false
		else:
			_project_labels[workload_id].text = (
				errors[0] if not errors.is_empty() else "No installed part supports this workload."
			)
			_project_buttons[workload_id].text = (
				"Project Locked" if int(workload["era"]) > _era_index() else "Build Required"
			)
			_project_buttons[workload_id].disabled = true


func _save_now():
	if _save_game():
		_notice = "Progress saved locally."
	_refresh_ui()


func _rerun_self_tests():
	_run_self_tests()
	_notice = _test_summary
	_refresh_ui()


func _new_panel(title, subtitle):
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.surface(UI.RAISED, UI.BORDER, 12, 16))
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.add_theme_constant_override("margin_left", 16)
	column.add_theme_constant_override("margin_right", 16)
	column.add_theme_constant_override("margin_top", 14)
	column.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(column)
	var heading = _label(title, 17, TEXT)
	column.add_child(heading)
	var detail = _label(subtitle, 14, MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(detail)
	return panel


func _item_card(parent: Container, title: String, subtitle: String = "") -> VBoxContainer:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.surface(UI.SURFACE, UI.BORDER, 10, 12))
	parent.add_child(panel)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	var heading = _label(title, 16, TEXT)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)
	if not subtitle.is_empty():
		var detail = _label(subtitle, 14, MUTED)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(detail)
	return column


func _action_row(parent: Container) -> HFlowContainer:
	var row = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	parent.add_child(row)
	return row


func _add_dynamic_label(parent, key, initial_text, color, size):
	var label = _label(initial_text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if parent is GridContainer:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	_dynamic_labels[key] = label
	return label


func _label(text, size, color):
	var label = Label.new()
	label.text = str(text)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _panel_style(color, border):
	return UI.surface(color, border)


func _style_button(button):
	button.add_theme_font_size_override("font_size", 14)
	UI.install_button(button)


func _dashboard_snapshot():
	var equipped = state.get("computer_equipped", {})
	var projects = state.get("completed_projects", {})
	var challenges = state.get("completed_challenges", [])
	var missions = [
		{
			"title": "First calculation",
			"detail": "Run the Manual Arithmetic Contract in the workshop.",
			"section": "workshop",
			"action": "starter",
			"done": projects.has("manual_arithmetic")
		},
		{
			"title": "Install a CPU",
			"detail": "Select the processor and install an available CPU.",
			"section": "workshop",
			"slot": "processor",
			"done": str(equipped.get("processor", "")) != ""
		},
		{
			"title": "Fit a motherboard",
			"detail": "Install a board with a matching CPU socket.",
			"section": "workshop",
			"slot": "board",
			"done": str(equipped.get("board", "")) != ""
		},
		{
			"title": "Add memory",
			"detail": "Install RAM that matches the motherboard.",
			"section": "workshop",
			"slot": "memory",
			"done": str(equipped.get("memory", "")) != ""
		},
		{
			"title": "Complete a project",
			"detail": "Run another available lab workload.",
			"section": "projects",
			"done": projects.size() > 1
		},
		{
			"title": "Finish a challenge",
			"detail": "Choose a challenge and reach its compute goal.",
			"section": "challenges",
			"done": challenges.size() > 0
		},
		{
			"title": "First ascension",
			"detail": "Earn enough run compute to reboot for Quantum Cores.",
			"section": "prestige",
			"done": int(state.get("ascension_level", 0)) > 0
		}
	]
	var pending = []
	var achieved = []
	for mission in missions:
		if mission["done"]:
			achieved.append(
				{"title": mission["title"], "detail": "Completed", "icon": "check", "done": true}
			)
		else:
			pending.append(mission)
	for project_id in projects:
		var project = _find_by_id(COMPUTER_WORKLOADS, project_id)
		if not project.is_empty():
			achieved.append(
				{
					"title": project["name"],
					"detail": "Lab project completed",
					"icon": "check",
					"done": true
				}
			)
	for challenge_id in challenges:
		var completed = _find_by_id(CHALLENGES, challenge_id)
		if not completed.is_empty():
			achieved.append(
				{
					"title": completed["name"],
					"detail": "Challenge completed",
					"icon": "challenges",
					"done": true
				}
			)
	var current = []
	var suggested = []
	if not pending.is_empty():
		current.append(pending[0])
		for i in range(1, min(3, pending.size())):
			suggested.append(pending[i])
	var specs = []
	var active_id = str(state.get("active_challenge", ""))
	if active_id != "":
		var challenge = _find_by_id(CHALLENGES, active_id)
		if not challenge.is_empty():
			var progress = _bn_sub(state["run_compute"], state["challenge_start"])
			specs.append(
				{
					"title": challenge["name"],
					"detail":
					"%s / %s compute" % [_format_bn(progress), _format_number(challenge["goal"])],
					"icon": "quest"
				}
			)
	if specs.is_empty():
		var next_workload = COMPUTER_WORKLOADS[0]
		for workload in COMPUTER_WORKLOADS:
			if not projects.has(str(workload["id"])) and int(workload["era"]) <= _era_index():
				next_workload = workload
				break
		var parts = PackedStringArray()
		for slot in next_workload["required_slots"]:
			parts.append(_computer_slot_name(slot))
		specs.append(
			{
				"title": next_workload["name"],
				"detail": "Requires " + ", ".join(parts),
				"icon": "quest"
			}
		)
	return {
		"section": current_tab,
		"wallet": _format_bn(state["credits"]),
		"cores": _format_bn(state["qcores"]),
		"lifetime": _format_bn(state["lifetime"]),
		"mission_progress": "%d / %d" % [missions.size() - pending.size(), missions.size()],
		"missions": [["Current mission", current], ["Suggested next", suggested]],
		"records": [["Achievements", achieved], ["Quest specifications", specs]]
	}


func _refresh_ui():
	if not state is Dictionary or state.is_empty():
		return
	_recalculate_grid()
	if current_tab == "workshop":
		_refresh_desk()
	_last_rate = _production_rate()
	if is_instance_valid(_header_era):
		var era = ERAS[_era_index()]
		var mode = str(state.get("mode", "balanced")).capitalize()
		var endless_text = "  ·  ENDLESS MODE" if bool(state.get("endless_mode", false)) else ""
		_header_era.text = "%s  ·  %s%s" % [era["name"], mode, endless_text]
		_header_lifetime.text = "Lifetime  %s" % _format_bn(state["lifetime"])
		_header_wallet.text = "Compute  %s" % _format_bn(state["credits"])
		var total_rate = _bn_add(_last_rate, _bn_from_number(Circuit.billing_rate(state["circuit"])))
		_header_rate.text = "%s / sec" % _format_bn(total_rate)
		_header_cores.text = (
			"Quantum Cores  %s   ·   Lifetime  %s"
			% [_format_bn(state["qcores"]), _format_bn(state["lifetime"])]
		)
	if is_instance_valid(_notice_label):
		_notice_label.text = _notice
		_notice_label.visible = _notice != ""
	if is_instance_valid(_left_sidebar) and is_instance_valid(_right_sidebar):
		var dashboard = _dashboard_snapshot()
		_left_sidebar.update_dashboard(dashboard)
		_right_sidebar.update_dashboard(dashboard)
		if is_instance_valid(_drawer_sidebar):
			_drawer_sidebar.update_dashboard(dashboard)
	if _dynamic_labels.has("telemetry_power"):
		var thermal_status = (
			(
				"OVERHEATING · thermal throttle %s%%"
				% str(int(round(_thermal_throttle_factor * 100.0)))
			)
			if _thermal_throttle_factor < 1.0
			else "Cooling adequate"
		)
		_dynamic_labels["telemetry_power"].text = (
			"Power  %s / %s" % [_format_number(_power_draw), _format_number(_power_capacity)]
		)
		_dynamic_labels["telemetry_heat"].text = (
			"Heat  %s / fan cooling %s · %s"
			% [_format_number(_heat_load), _format_number(_cooling_capacity), thermal_status]
		)
		_dynamic_labels["telemetry_factor"].text = (
			"Grid throughput  %s%%" % str(int(round(_grid_factor * 100.0)))
		)
		_dynamic_labels["telemetry_coherence"].text = (
			"Quantum coherence  %s%%" % str(int(round(_coherence * 100.0)))
		)
		_dynamic_labels["milestone_status"].text = _milestone_summary()
		for mode in _mode_buttons:
			_mode_buttons[mode].disabled = str(state["mode"]) == mode
		if _mode_buttons.has("turbo") and str(state.get("active_challenge", "")) == "quantum":
			_mode_buttons["turbo"].disabled = true
	for item in HARDWARE:
		var hardware_id = str(item["id"])
		if _hardware_labels.has(hardware_id):
			var owned = _hardware_owned(hardware_id)
			var production = float(item["production"]) * float(owned)
			var milestone = _milestone_multiplier(owned)
			var locked = not _is_hardware_unlocked(item)
			var unlock_text = (
				"Unlocks at %s compute" % _format_number(float(ERAS[int(item["era"])]["threshold"]))
				if locked
				else (
					"%s owned · %s /s"
					% [_format_number(owned), _format_number(production * milestone)]
				)
			)
			_hardware_labels[hardware_id].text = (
				"%s owned  ·  %s /s  ·  Power %s  ·  Heat %s"
				% [
					_format_number(owned),
					_format_number(production * milestone),
					_format_number(float(item["power"]) * owned),
					_format_number(float(item["heat"]) * owned)
				]
			)
			if locked:
				_hardware_labels[hardware_id].text = unlock_text
			var buttons = _hardware_buttons[hardware_id]
			var available = _is_hardware_unlocked(item)
			var costs = [
				1,
				10,
				_max_buy_count(state["credits"], float(item["cost"]), float(item["growth"]), owned)
			]
			for i in range(buttons.size()):
				var amount = int(costs[i])
				var batch = 1 if i == 0 else (10 if i == 1 else amount)
				var price = _hardware_price(hardware_id, batch)
				var purchase_name = (
					"Buy 1"
					if i == 0
					else ("Buy 10" if i == 1 else "Max ×%s" % _format_number(amount))
				)
				var text = "%s · %s" % [purchase_name, _format_bn(price)]
				buttons[i].text = text
				buttons[i].disabled = (
					not available or amount <= 0 or _bn_cmp(price, state["credits"]) > 0
				)
	for item in RESEARCH:
		var research_id = str(item["id"])
		if _research_labels.has(research_id):
			var complete = _has_research(research_id)
			var unlocked = _research_unlocked(item)
			_research_labels[research_id].text = (
				"Complete" if complete else ("Ready" if unlocked else "Locked")
			)
			var button = _research_buttons[research_id]
			button.text = (
				"Completed" if complete else ("Research • %s" % _format_number(item["cost"]))
			)
			button.disabled = (
				complete
				or not unlocked
				or _bn_cmp(state["credits"], _bn_from_number(float(item["cost"]))) < 0
			)
	for item in SPECIALISTS:
		var specialist_id = str(item["id"])
		if _specialist_labels.has(specialist_id):
			var count = int(state["specialists"].get(specialist_id, 0))
			var cooldown = float(state["cooldowns"].get(specialist_id, 0.0))
			_specialist_labels[specialist_id].text = (
				"Hired %s  ·  %s"
				% [str(count), "Ready" if cooldown <= 0.0 else "%ss" % str(int(ceil(cooldown)))]
			)
			var hire_cost = float(item["cost"]) * pow(2.0, count)
			var pair = _specialist_buttons[specialist_id]
			pair[0].text = "Hire • %s" % _format_number(hire_cost)
			pair[0].disabled = _bn_cmp(state["credits"], _bn_from_number(hire_cost)) < 0
			pair[1].disabled = count <= 0 or cooldown > 0.0
	for item in EXPEDITIONS:
		var expedition_id = str(item["id"])
		if _expedition_buttons.has(expedition_id):
			var busy = str(state["expedition"].get("id", "")) != ""
			var fee = _bn_from_number(float(item["cost"]))
			_expedition_buttons[expedition_id].text = (
				"Launch"
				if float(item["cost"]) == 0.0
				else "Launch • %s" % _format_number(item["cost"])
			)
			_expedition_buttons[expedition_id].disabled = busy or _bn_cmp(state["credits"], fee) < 0
	if _dynamic_labels.has("expedition_active"):
		var expedition = state.get("expedition", {})
		var expedition_id = str(expedition.get("id", ""))
		if expedition_id == "":
			_dynamic_labels["expedition_active"].text = "No expedition underway."
		else:
			var expedition_data = _find_by_id(EXPEDITIONS, expedition_id)
			_dynamic_labels["expedition_active"].text = (
				"%s in progress — %s seconds remaining."
				% [
					expedition_data.get("name", expedition_id),
					str(int(ceil(float(expedition.get("remaining", 0.0)))))
				]
			)
	if _dynamic_labels.has("artifact_inventory"):
		_dynamic_labels["artifact_inventory"].text = _artifact_inventory_text()
	for item in CHALLENGES:
		var challenge_id = str(item["id"])
		if _challenge_labels.has(challenge_id):
			var complete = state["completed_challenges"].has(challenge_id)
			var active = str(state.get("active_challenge", "")) == challenge_id
			_challenge_labels[challenge_id].text = (
				"Complete" if complete else ("Active" if active else "")
			)
			_challenge_buttons[challenge_id].text = (
				"Complete" if complete else ("Active" if active else "Start")
			)
			_challenge_buttons[challenge_id].disabled = (
				complete or str(state.get("active_challenge", "")) != ""
			)
	if _dynamic_labels.has("challenge_active"):
		var active_challenge = str(state.get("active_challenge", ""))
		if active_challenge == "":
			_dynamic_labels["challenge_active"].text = "No active challenge."
		else:
			var challenge = _find_by_id(CHALLENGES, active_challenge)
			var progress = _bn_sub(state["run_compute"], state["challenge_start"])
			_dynamic_labels["challenge_active"].text = (
				"%s  ·  %s / %s compute"
				% [
					challenge.get("name", active_challenge),
					_format_bn(progress),
					_format_number(challenge.get("goal", 0.0))
				]
			)
	for item in PRESTIGE_UPGRADES:
		var upgrade_id = str(item["id"])
		if _prestige_labels.has(upgrade_id):
			var level = int(state["prestige_upgrades"].get(upgrade_id, 0))
			var cost = float(item["cost"]) * pow(2.0, level)
			_prestige_labels[upgrade_id].text = "Level %s" % str(level)
			_prestige_buttons[upgrade_id].text = "Upgrade • %s QC" % _format_number(cost)
			_prestige_buttons[upgrade_id].disabled = (
				_bn_cmp(state["qcores"], _bn_from_number(cost)) < 0
			)
	if _dynamic_labels.has("prestige_gain"):
		_dynamic_labels["prestige_gain"].text = (
			"Current run: %s  ·  Reboot gain: %s Quantum Cores"
			% [_format_bn(state["run_compute"]), _format_bn(_prestige_core_gain())]
		)
	if _dynamic_labels.has("ascension_status"):
		_dynamic_labels["ascension_status"].text = (
			"Ascension level %s  ·  Lifetime %s / 100T"
			% [str(state.get("ascension_level", 0)), _format_bn(state["lifetime"])]
		)
	for setting_id in _settings_buttons:
		_settings_buttons[setting_id].text = (
			"ON" if bool(state["settings"].get(setting_id, false)) else "OFF"
		)
	if _dynamic_labels.has("save_status"):
		_dynamic_labels["save_status"].text = "Save: %s  ·  Backup: %s" % [SAVE_PATH, BACKUP_PATH]
	if _dynamic_labels.has("self_test_status"):
		_dynamic_labels["self_test_status"].text = _test_summary
	_refresh_computer_ui()


func _milestone_multiplier(owned):
	var multiplier = 1.0
	for milestone in MILESTONES:
		if owned >= milestone:
			multiplier += 0.10
	return multiplier


func _milestone_summary():
	var closest = MILESTONES[0]
	for milestone in MILESTONES:
		if milestone > _max_owned_hardware():
			closest = milestone
			break
		else:
			closest = milestone
	return "Milestones: %s owned adds +10%% output per step." % str(closest)


func _max_owned_hardware():
	var total = 0
	for item in HARDWARE:
		total = max(total, _hardware_owned(str(item["id"])))
	return total


func _artifact_inventory_text():
	var inventory = state.get("artifacts", [])
	if inventory.is_empty():
		return (
			"No artifacts recovered yet. Expeditions can find compute, cooling, "
			+ "power, and Quantum Core relics."
		)
	var lines = []
	for artifact in ARTIFACTS:
		var count = int(_artifact_counts().get(str(artifact["id"]), 0))
		if count > 0:
			lines.append("%s ×%s  —  %s" % [artifact["name"], str(count), artifact["description"]])
	return "\n".join(lines)


func _update_telemetry_animation():
	if _telemetry_bars.is_empty():
		return
	var strength = clamp(_grid_factor, 0.0, 1.0)
	for i in range(_telemetry_bars.size()):
		var wave = 0.18 + 0.82 * abs(sin(_pulse * 1.7 + float(i) * 0.38))
		var height = 5.0 + 30.0 * wave * strength
		_telemetry_bars[i].custom_minimum_size.y = height
		_telemetry_bars[i].color = CYAN.lerp(
			Color("#31556c"), float(i) / float(_telemetry_bars.size())
		)
