# SUSTAIN
Modern logi sim

## Quartermaster

Run the supply chain for three fictional British battlegroups defending eastern Poland. **Operation Long Reach** lasts 14 simulated days. You decide what leaves Britain, how it crosses the North Sea and which depot has a convoy available for the last mile. Fronts consume supplies at midnight. If one falls to zero readiness, the operation ends.

This first release has a single authored campaign with 14 locations, 21 directed links, four transport pools, eight cargo types and five demand surges. Playable routes run from the UK to Poland. Zoom out to see the rest of the world. Combat is resolved through supply and readiness at sector level. Individual combat units and road construction are outside the scope of this build.

## Play on Windows

Extract the Windows release ZIP and run **Quartermaster.exe**. The 64-bit executable contains its game data. It is unsigned and needs a graphics driver supporting OpenGL 3.3. The game works offline. The default window is 1280 × 720. The frame limit defaults to 30 FPS and can be increased to 60 in Settings.

## Open the source in Godot

1. Extract the source archive or clone the repository. Install [Godot 4.8 Stable, standard edition](https://godotengine.org/download/archive/4.8-stable/).
2. Open Godot's Project Manager, select **Import**, and choose the root [project.godot](project.godot). Wait for the first asset import.
3. Press **F5**. The main scene opens the title menu. Choose **New campaign**.

The project uses GDScript and the Compatibility renderer. No plug-ins, remote services, .NET runtime or external data downloads are needed to play.

## First five minutes

1. Leave the clock paused. Click **Plan** under **Fronts**. Review the proposed cargo and select **Schedule daily order**. Each order runs one leg. Repeat for the other fronts and work back towards Britain to refill the depots.
2. To plan independently, click a city, then choose a destination from the list or click a connected destination on the map. Pack the load by hand or use **Auto-load**. A daily order repeats the same cargo every 24 hours, subject to stock and vehicle availability.
3. Open **Orders** to review daily manifests, edit future loads, cancel departures, track moving cargo or read the log. Blocked orders sort first and retry every hour. A vehicle becomes available again after its return trip.
4. Press **Space** to run. Look for a red **!** on a battlegroup if stock and inbound cargo will fall short at midnight. The radio banner shows current or upcoming pressure. Click it for the full schedule. The game pauses at each surge by default.
5. Aim for 98% readiness or better in the weakest sector by the end of day 14. Send extra one-off loads to cover surges.

| Control | Action |
|---|---|
| Drag, wheel or pinch | Pan or zoom the map |
| Home | Fit the network |
| Space, 1, 2, 3 | Pause or resume, 1×, 4× or 12× |
| Shift or Ctrl with + / − | Change quantities by five or by the maximum possible |
| F1, Esc | Field manual, campaign menu or back |
| Ctrl+S | Save to the manual slot |

See the [field manual](docs/FIELD_MANUAL.md) for cargo weights and two tested strategies. The final section contains spoilers.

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
godot --headless --script res://tests/map.gd
godot --headless --script res://tests/dispatch.gd
godot --headless --script res://tests/application.gd
```

[Architecture](docs/ARCHITECTURE.md) · [Equipment and formation references](docs/RESEARCH.md) · [Offline atlas](docs/GEOGRAPHY.md) · [Credits](docs/CREDITS.md) · [Changelog](CHANGELOG.md)
