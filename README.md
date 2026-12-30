# Pixel Parlour 3D

Build a neighbourhood gaming café into the home of the Grand Finals. Walk the floor, talk to guests, keep the machines running, and win three tournament cups. The first-person game runs offline and saves separately from the 2D edition.

**Windows** — Run the packaging command below, then open the generated folder in playtest and double-click **Pixel Parlour 3D.exe**. Keep its folder together. The game includes Godot 4.4.1. Choose **Fast** in the pause menu for lighter graphics.

![The first-person café](docs/lounge-first.png)

### Your first morning

1. Press **O** to open. Walk with **WASD**, run with **Shift**, and look around with the mouse.
2. Face Riya and press **E** to hear what she wants. In conversation, press **1** to take her order, **2** to ask about the game, or **E** to seat her. You can also answer waiting guests from anywhere with **1–4**.
3. Listen for order callouts, cheers, and groans as you walk the café. Each guest has their own English voice, with captions and audio positioned in the room. **M** toggles voices and sound effects. Check in with seated guests to deliver orders and see their scores. Guests pay at the end of their sessions. Use **E** or click to clean and repair stations. Serve five guests for the first $60 bonus.
4. Press **Tab** to check supplies, business upgrades and tournament goals. **F** changes time speed, **H** opens help and **Esc** pauses. See the [controls and save location](lounge/START%20HERE.txt).

### Make the room yours

Press **B** to pause the shift and edit the 16 × 12 m room. Choose **+ Game setup**, point at an open spot, press **R** to rotate and click to install. You pay when you place it. Keep the entrance and paths to stations clear.

Click furniture or the counter to move it. Right-click cancels. **Delete** removes a decoration. **Clear décor** asks for confirmation and keeps the counter and stations. Change the sign, floor, walls and lighting to give your café a new look.

![Overhead room designer](docs/lounge-plan.png)

### Play at your own stations

Aim at a working station and press **P**, then **Enter**. The café clock pauses during your round. **Esc** opens the pause menu. Choose **Back to café** to get back on the floor. Reach a score target to earn $40 and four fans once per day.

| Station | Game |
| --- | --- |
| Gaming PC | **Target Blitz**. Click moving targets in a 3D shooting gallery. |
| Console | **Sky Sprint**. Jump rooftop vents with **Space**. |
| Arcade | **Star Patrol**. Steer with the mouse and hold **Space** to fire. |
| Racing sim | **Rush Lane**. Use **Left** and **Right** to overtake traffic. |
| VR arena | **Echo Grid**. Click pairs of matching holographic tiles. Use the mouse and monitor. |
| Pool | **Pocket Trio**. Aim and shoot the cue ball on the café table. |
| Air hockey | **Ice Duel**. Move the mouse to control your paddle. |
| Dance | **Beat Steps**. Tap **A S D F** as notes cross the line. |
| Pinball | **Orbit Pop**. Use **Left** and **Right** to work the flippers. |

![A customer playing Rush Lane](docs/lounge-driver.png)

Customers walk around the café, settle at their stations and play live rounds. Their rigs move their feet, hands and heads for each activity. The room and games use stylized 3D meshes with [original face and environment textures](lounge/ART.md).

### Run and test in Godot

Open [project.godot](project.godot) and press **F5** to run [the 3D café](lounge/lounge.tscn). The editor and the Windows package each keep their own `user://pixel_parlour_3d_v1.json`. Open shifts resume paused.

Run these commands from the project root using Godot 4.4.1. The last command builds the portable folder using the Windows editor executable.

```sh
godot --headless --script res://lounge/tests/check.gd
godot --script res://lounge/tests/capture.gd
godot --headless --script res://lounge/tests/pack.gd
```
