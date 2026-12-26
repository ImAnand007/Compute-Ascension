# Compute ASCENSION — UI design prompts

## Where to use these

Try **Figma Make** for prompt-driven interactive UI prototypes. Start with the [Figma Make guide](https://help.figma.com/hc/en-us/articles/31304485164695-Create-a-Figma-Make-file). Paste the master prompt first, then paste the smaller prompts into the same project to refine it.

Figma Make prototypes can help you explore the layout and interactions. The playable Godot interface lives in this project. Recreate approved visual decisions in Godot using its Control nodes and themes. A prototype's 3D scene can be a visual reference for the Godot desk.

## 1. Master prompt

Design an interactive desktop game interface called Compute ASCENSION, an incremental game about building increasingly powerful computers. Create a polished, playable-feeling desktop prototype at 1440 × 900. Use a restrained dark navy palette, warm wood, cool cyan selection accents, readable off-white text, subtle borders and clear spacing. Use a compact header showing credits, compute per second, research and current era. Include navigation for Workshop, Compute, Projects, Research, Specialists, Expeditions, Challenges, Prestige, Computer Lab and Settings.

Make the Workshop the default screen. Show a large, angled 3D workbench with a monitor, keyboard, mouse and an open PC tower with visible motherboard, CPU socket, RAM, graphics card, storage, cooler and power supply. Include historical equipment and a small future server rack at the edges. Place a compact device inspector beside the scene. Clicking a device selects it, smoothly moves the camera toward it and opens relevant upgrade cards. A Desk overview button returns the camera. Include an accessible device selector for parts that are hard to click.

Use realistic product examples such as AMD Ryzen 9 9950X, Intel Core i5-12400, Kingston FURY Beast memory and ASUS motherboards. Show installed parts, price, requirements, compatibility and Buy or Install actions. Use clearly labeled fictional values for simulated economics. Make the prototype interactive with sample state, visible locked states and working navigation. Keep the scene central and make all text readable.

## 2. Refine the desk

Improve the Workshop scene. Compose the monitor on the left, keyboard and mouse in front, and open tower on the right. Make the internal components recognizable through distinct shapes, sockets, slots and restrained material detail. Add soft shadows, warm desk lighting and subtle status lights. Show hover outlines and device names only when useful. Keep the camera motion short and smooth, with a reduced-motion alternative. Clicking empty space should leave selection unchanged. Add orbit, zoom and overview controls with clear hints. Preserve the inspector layout.

## 3. Upgrade inspector

Design the device inspector for CPU, motherboard, RAM, GPU and monitor. Show the selected slot, installed part, available alternatives, price, performance change and requirements. Display socket and memory-generation mismatches in plain language. Explain why a button is disabled and show the needed next step. Buying an item for an occupied slot should leave it in inventory until Install is pressed. Include examples of an affordable upgrade, a locked upgrade and an incompatible upgrade. Use text and icons alongside color for status.

## 4. Compatibility and inventory

Create a Computer Lab screen that lists the installed CPU, motherboard, RAM, GPU, power, cooling and storage. Include a concise compatibility summary and individual explanations for mismatched sockets, memory generations, power budget and cooling. Add an inventory panel with clear installed and owned states. Clicking a slot should return to its device in the Workshop. Use sample data consistently across both screens.

## 5. Progression and projects

Design the first ten minutes of Compute ASCENSION. Guide the player from a starter contract to passive compute, research and the first PC upgrade. Show project requirements, expected rewards and progress. Create a readable era timeline from early computing to high-end systems and later clusters. Reveal future equipment gradually. Include a clear next action, a completed state and a prestige explanation. Keep the Workshop available throughout.

## 6. Responsive and accessible layouts

Adapt the desktop interface to 1024 × 768 and 800 × 600. Stack the inspector below the scene when space is limited. Keep navigation reachable, allow scrolling inside long upgrade lists and avoid clipped labels. Add visible keyboard focus, meaningful button labels, strong text contrast, large click targets and a reduced-motion mode. Ensure every device can be selected without pointing at the 3D scene. Demonstrate keyboard navigation through the main workflow.

## 7. Review the prototype

Review the current prototype as a game UI designer. Walk through starting a contract, selecting the monitor, buying a compatible CPU and attempting an incompatible RAM upgrade. Fix clipped text, overlapping controls, confusing disabled states and inconsistent prices. Verify overview returns the camera, navigation preserves state and the same item appears consistently in inventory and installed slots. Show the corrected interactive screens.
