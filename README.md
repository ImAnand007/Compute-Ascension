# Compute Ascension — Merge Work

This build of Compute Ascension combines the workshop and chip progression with two hands-on PC modes. **PC Bench** lets you diagnose a bottleneck one part at a time. **Overdrive** asks you to tune a rig and meet three frame-rate targets within a timed run.

## Run it

Open [project.godot](project.godot) in Godot 4.4 or newer, then press **F5** to play.
Godot 4.4.1 was used for the project checks.

- [Overdrive build](docs/overdrive-build-preview.png) · [Live challenge](docs/overdrive-preview.png) · [3D motherboard](docs/overdrive-rig-preview.png) · [Gold medal](docs/overdrive-gold-preview.png)
- [Play guide and hardware references](docs/README.md)
- [Copy-ready UI design prompts](docs/UI_PROMPTS.md)
- [Workshop](docs/workshop-preview.png) · [Device inspector](docs/workshop-focus-preview.png)
- [Section menu](docs/menu-preview.png) · [Compute](docs/compute-preview.png) · [Parts lab](docs/parts-lab-preview.png)
- [Starter chip](docs/starter-preview.png) · [Three clusters](docs/circuit-preview.png) · [Quantum chip](docs/quantum-preview.png)
- [Quantum boards](docs/boards-preview.png) · [Weekly datacenter event](docs/datacenter-preview.png) · [PC Bench](docs/bench-preview.png)

## Live circuit

Click the CPU in the workshop or choose **Computer lab** from Sections. The CPU
zooms into the live board. Use **Back to Workshop** or **Esc** to return. The existing
component assembly screen is available as **Parts lab**.

**Live Die** starts with four cores on one chip. Follow blue requests from
Users through the tokenizer and green tokens from the cores to Billing.
Completed requests earn shared compute credits. Upgrade the clock, power
and memory, add up to nine cores per chip and scale to four clusters.
Each cluster uses the same upgrades. The workshop monitor shows the live die.

Above 72% heat, clock speed and GPU capacity drop by 30%. At 100% the circuit
shuts down for four seconds. **Spin Fan** gives five seconds of extra cooling
and recharges in twelve seconds. Upgrade cooling for a permanent improvement.

**Boards** tracks your progress through CHIP-17NM → 7NM → 5NM → 3NM → QUANTUM.
Ascend keeps your installed upgrades. At Quantum, fill four quadrants each
on Atom Grid, Transmon, Ion Trap and Majorana. Each quadrant adds 25% of
base request throughput across all chips.

**Datacenter** unlocks at 7NM. Add GPUs, boost their speed and build up to
four nodes. A local weekly contract rotates between load, stress and spike
tests on Mondays at 00:00 UTC. Meet the job target in 60 seconds of play to
earn the reward once that week. A shutdown costs time. You can retry after
a timeout. Runs continue in the workshop and resume from your save within
the same week. Hardware upgrades carry over to the next week.

**PC Bench** has eight practice PCs with one problem each, such as slow loading,
stutter or overheating. Try three parts and compare the result before and after.
The first solution to each case pays 25 credits. Practice parts never change your
own chip.

## Overdrive

Choose **Sections → Overdrive** or **Computer lab → Overdrive**. You have 30 seconds to
pass three gaming workloads. Each one has its own ten-second average FPS target.
Clear **Neon Sprint** to unlock **After Hours**, then **Glass City**, **Heatwave**
and **Redline**. Start with PC Bench if you want to practise one part at a time.

1. Hover over a part on the test rig or its row to see what it does. Use **+** and
   **−** to allocate points. Read the RAM requirement for all three waves and leave
   power for boosting. These parts belong to the trial and cost no workshop credits.
2. Click **Start Run**. Compare CPU time and GPU time in milliseconds. The longer
   time limits the rate of completed frames. A shortage of RAM adds a wait.
3. Press **1** for CPU boost or **2** for GPU boost. Each raises its processor's
   speed by 40%. Only one runs at a time. Press the same key to turn it off.
   Two continuous seconds above the PSU rating ends the attempt.
4. Press **3** for a four-second fan burst. You get two per run, ten seconds apart.
   Above 72% heat you lose 30% of your FPS. At 100% heat the run ends.
5. Starting in Glass City, watch the orange time ranges. A four-second shift can
   move the work from CPU to GPU or back again. Look at the live times before
   switching. All three shortcuts also have clickable controls.

The lowest wave percentage sets the medal. **100%** wins bronze, **103%** silver
and **106%** gold. Each new medal pays 50 credits times the stage number once.
Use the arrows beside the stage name to advance or replay for a personal best.
**Refit Rig** keeps your parts for another attempt. Switching Lab tabs pauses a run.
Leaving the Lab ends the attempt. Personal bests and credits use the workshop save.

The workloads, temperatures, watts and FPS are game simulations. They do not
measure or change the player's actual PC.

## Checks

Run the checks with Godot 4.4 or newer from the project directory.

```text
godot --headless --path . --script res://tests/workshop_smoke.gd
godot --headless --path . --script res://tests/ui_smoke.gd
godot --headless --path . --script res://tests/circuit_smoke.gd
godot --headless --path . --script res://tests/pc_smoke.gd
godot --headless --path . --script res://tests/overdrive_smoke.gd
godot --headless --path . --script res://tests/progression_smoke.gd
```
