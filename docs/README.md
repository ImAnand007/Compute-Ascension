# Compute Ascension

An incremental computing game built with Godot 4. The Workshop opens on a clickable 3D desk and uses the same inventory, credits, research, and project rules as the rest of the game.

Open `project.godot` in Godot 4.4 or newer and press **F6** on `main.tscn` or **F5** to run the project. Godot 4.4.1 was used for the automated checks.

## Getting started

1. In Workshop, run the starter contract to earn credits and engineering research.
2. Open **Compute** and buy hardware for passive income. Use **Projects** to run contracts and earn research.
3. Click a device on the desk or choose it from the inspector list. The camera moves toward it. Buy a part, then select Install to replace an occupied slot. An empty slot is filled automatically.
4. Check compatibility warnings in **Computer Lab**. Match CPU socket and RAM generation to the motherboard, then check power and cooling.
5. Use **Desk** to return to the workbench or **Room** to see the whole studio. Advance through eras by earning lifetime compute. Open the searchable **Workshop** section menu to visit research, specialists, expeditions, challenges and prestige.
6. Use the mission cards on the left to jump to the next action. The right panel shows resources and achievements. Device selection is available through the 3D scene and the selector above it.

The desk is a schematic representation of the parts. Uninstalled devices are dimmed previews. Green indicators mark installed components. The miniature rack represents later cluster and quantum equipment. The inspector lists all slots, including secondary and infrastructure slots that share a model. The screenshot shows a sample assembled PC.

Saves are local to Godot's user-data folder. Autosave and offline earnings can be changed in Settings. Offline earnings are capped at 12 hours. A backup is kept alongside the save.

## Hardware references

The catalog includes real product examples alongside historical and fictional equipment. Prices, workload scores, power and thermal behavior are game values. Product specifications can depend on the exact configuration and firmware.

- [AMD Ryzen 3 3100 announcement](https://ir.amd.com/news-events/press-releases/detail/942/amd-expands-3rd-gen-amd-ryzen-desktop-processor-family-unleashing-powerful-zen-2-core-for-the-mainstream)
- [AMD Ryzen 9 9950X specifications](https://www.amd.com/en/products/processors/desktops/ryzen/9000-series/amd-ryzen-9-9950x.html)
- [Intel Core i5-12400 specifications](https://www.intel.com/content/www/us/en/products/sku/134586/intel-core-i512400-processor-18m-cache-up-to-4-40-ghz/specifications.html)
- [ASUS TUF Gaming B550-PLUS](https://www.asus.com/motherboards-components/motherboards/tuf-gaming/tuf-gaming-b550-plus/)
- [ASUS ROG Crosshair X870E Hero](https://rog.asus.com/motherboards/rog-crosshair/rog-crosshair-x870e-hero/spec/)
- [NVIDIA Ada GPU specifications](https://images.nvidia.com/aem-dam/Solutions/geforce/ada/nvidia-ada-gpu-architecture.pdf)
- [ASUS TUF Gaming B760-PLUS WIFI D4 specifications](https://www.asus.com/motherboards-components/motherboards/tuf-gaming/tuf-gaming-b760-plus-wifi-d4/techspec/)
- [Kingston FURY Beast DDR4](https://www.kingston.com/en/memory/gaming/kingston-fury-beast-ddr4-memory) and [DDR5](https://www.kingston.com/en/memory/gaming/kingston-fury-beast-ddr5-memory)
- [ASUS ROG Swift PG32UQ](https://rog.asus.com/monitors/32-to-34-inches/rog-swift-pg32uq-model/spec/)
- [Logitech K120](https://www.logitech.com/en-gb/shop/p/k120-usb-standard-computer.920-002504) and [M100](https://www.logitech.com/en-us/shop/p/m100-usb-mouse)

## Checks

From the project folder, run `godot --headless --path . --script res://tests/workshop_smoke.gd` with the Godot executable on your PATH. The test uses a temporary in-memory game state. It checks the existing self-tests, starter contract, 3D picking, camera focus, purchases, compatibility and navigation.

See [UI prompt library](UI_PROMPTS.md) for design prompts and tool suggestions.

## Studio decor

The workbench sits along the back wall with a monitor riser, tower platform and rolling chair. The lounge has a sofa facing the TV and media cabinet. Click a device to inspect it or select the sofa for a seated view. Left-drag to move the view up, down, left or right. Right-drag to rotate and scroll to zoom.
