# SUSTAIN
Modern logi sim

## Quartermaster

Command the supply network of three fictional British battlegroups. Eight types of cargo travel through ports, railheads and forward depots. Launch offensives when the stores are ready, watch the front move and adapt as each round trip gets longer.

| Campaign | Objective |
|---|---|
| **Operation Eastward** · 42 days | Advance from Poland and hold Tver, Moscow and Bryansk simultaneously. Start with a working supply chain or plan your own. |
| **Operation Long Reach** · 14 days | Keep all three original sectors in Poland above zero readiness until relief arrives. Includes support for v0.1 saves. |

Eastward has 22 supply locations and battlegroups, 34 directed transport links and six advances per group. Battles follow authored corridors. The map uses real geography and the campaign uses fictional forces, facilities, rates and events.

## Play on Windows

Extract the Windows release ZIP and run **Quartermaster.exe**. The 64-bit executable contains its game data. It is unsigned and needs a graphics driver supporting OpenGL 3.3. The game works offline. The default window is 1280 × 720. The frame limit defaults to 30 FPS and can be increased to 60 in Settings.

## Open the source in Godot

1. Extract the source archive or clone the repository. Install [Godot 4.8 Stable, standard edition](https://godotengine.org/download/archive/4.8-stable/).
2. Open Godot's Project Manager, select **Import**, and choose the root [project.godot](project.godot). Wait for the first asset import.
3. Press **F5**. The main scene opens the title menu. Choose **New campaign**.

The project uses GDScript and the Compatibility renderer. No plug-ins, remote services, .NET runtime or external data downloads are needed to play.

## First five minutes

1. Select **New campaign → Take command with daily routes** to start Eastward with 18 baseline orders. To set up the routes manually, choose **Plan my own network** and follow the **Plan** suggestions in Fronts.
2. Press **B** to see the specialist producers supplying Glasgow and Bristol. Click a city to send cargo one leg at a time. Use **Orders** to inspect and edit the daily manifests. Vehicles remain busy through the return trip.
3. Press **F** to see the front. Select a battle circle or a card in **Fronts**. Check the projected advantage on **Launch offensive**. Prepare reserves or send an urgent flight from RAF Brize Norton before committing a weak force.
4. Press **Space** to run. An attack with advantage over 50 gains ground. A red circle means the enemy has the upper hand. The outer arc tracks progress towards a capture or a retreat. A red **!** means the group is short of supplies for midnight, counting inbound deliveries.
5. Check the radio banner for extra demand and service closures. Keep supplying captured ground while the other groups advance. Victory requires holding all three objectives at once.

| Control | Action |
|---|---|
| Drag, wheel or pinch | Pan or zoom the map |
| B, F, Home | Jump to Britain, the front or the complete network |
| Space, 1, 2, 3 | Pause or resume, 1×, 4× or 12× |
| Shift or Ctrl with + / − | Change quantities by five or by the maximum possible |
| F1, Esc | Field manual, campaign menu or back |
| Ctrl+S | Save to the manual slot |

See the [field manual](docs/FIELD_MANUAL.md) for cargo weights, battle rules and tested strategies. The walkthroughs contain spoilers.

## Saves and settings

Godot stores the manual save in `user://campaign.json`, the autosave in `user://dawn.json` and settings in `user://settings.cfg`. The normal Windows location is `%APPDATA%\Godot\app_userdata\Quartermaster\`. Autosaves occur at each new day and when leaving a live campaign. A new campaign uses the same autosave slot. Keep a manual save before starting over. Choose **Load campaign** to pick either slot. A loaded campaign opens paused.

## Export a Windows executable

Install matching **4.8 Stable** templates using **Editor → Manage Export Templates**. Choose **Project → Export → Windows Desktop → Export Project**. Create the `build` directory if necessary, select `build/Quartermaster.exe` and disable **Export With Debug** for a release.

For command-line use, put the Godot 4.8 executable on PATH as `godot` or substitute its actual name. Run these commands from the repository root with an existing `build` directory.

```text
godot --headless --import
godot --headless --export-release "Windows Desktop" build/Quartermaster.exe
```

The preset embeds the PCK and includes the campaign JSON, map data and third-party licence notices. Release binaries and generated engine caches stay out of Git. When distributing, keep [the notices](docs/CREDITS.md) and applicable licence files with the executable.

## Validate

Run these from the project root. Import once before loading scenes or UI scripts.

```text
godot --headless --import
godot --headless --quit-after 5
godot --headless --script res://tests/campaign.gd
godot --headless --script res://tests/eastward.gd
godot --headless --script res://tests/map.gd
godot --headless --script res://tests/dispatch.gd
godot --headless --script res://tests/application.gd
```

[Architecture](docs/ARCHITECTURE.md) · [Equipment and formation references](docs/RESEARCH.md) · [Offline atlas](docs/GEOGRAPHY.md) · [Credits](docs/CREDITS.md) · [Changelog](CHANGELOG.md)
