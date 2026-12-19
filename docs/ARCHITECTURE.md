# Architecture

## Ownership and event flow

Godot starts [scenes/main.tscn](../scenes/main.tscn). Its root [ui/main.gd](../ui/main.gd) owns the active screen, modal dialogs, settings and radio audio. It swaps [Menu](../ui/menu.gd) and [Desk](../ui/desk.gd) in the same window. Screens and panels are ordinary GDScript Controls built from shared factories in [kit.gd](../ui/kit.gd). There are no global autoloads or plug-ins.

- **Simulation** lives in [sim/game.gd](../sim/game.gd), a plain RefCounted object. The constructor accepts a campaign path. Only the simulation commits movements, inventory changes and daily results. It has no dependency on the frame rate, UI or renderer.
- **Time** belongs to Desk. It converts wall time into discrete hourly ticks at 1, 4 or 12 hours per second. Dialogs block simulation time. The current speed, selection and map viewport are presentation state. A restored campaign opens paused.
- **Selection** begins with a map pick or sidebar action. [Sidebar](../ui/sidebar.gd) routes this to a front report or the dispatch form. Origin and destination are signalled back to [Theatre](../map/theatre.gd), which highlights the link.
- **Dispatch** keeps a local manifest until the player confirms it. [LoadPlan](../ui/load_plan.gd) follows primary links, counts each reachable front once and builds a suggested weighted manifest. The player can override it. One-off departures check stock and fleet availability immediately. Daily orders can wait for resupply.
- **Reports** show the shipping queue, forecasts, logs and front summaries. These read the same game object as the map. [Storage](../ui/storage.gd) serialises a snapshot through a temporary file and rename. [SaveCodec](../sim/save_codec.gd) validates the entire incoming record before any live field changes.
- **Graphics** use CanvasItem drawing with two local mipmapped maps. The atlas owns regional geography and front lines. The network caches projected curves, draws facilities and links, and animates tokens on a separate canvas between ticks. Routes use authored waypoints and do not require pathfinding services. See [Geography](GEOGRAPHY.md) for coordinates.

## Hourly rules

1. Advance the hour. Release transport whose return journey has finished, unload arrivals and start their empty return trips. Only arrivals at a front add to the delivered score.
2. In Eastward, [Battle](../sim/battle.gd) evaluates each battlegroup after arrivals using readiness, current demand coverage, the offensive reserve and enemy pressure. Every hour uses the outgoing day's demand, including the final hour. Advantage above 50 favours the player. During attacks, signed progress changes by (advantage − 50) / 16 each hour. Defending can recover lost progress towards zero. A completed advance or retreat updates the node's label and position and recalculates the next journey time for each incoming link.
3. At midnight, consume the outgoing day's demand including surges and committed offensive stores. For each category compute the unmet fraction and average those fractions. Eastward charges two to twenty readiness points for a shortage and restores four for full supply. Long Reach charges four to twenty-five and restores 1.5.
4. If a group collapses on the starting line, end the game. In Eastward, win as soon as all groups occupy their final objectives. The deadline is a loss if objectives are incomplete. In Long Reach, surviving the deadline wins and the weakest rounded readiness determines the grade.
5. If play continues, add midnight production and announce events. Attempt due standing orders in creation order. A successful run withdraws the full load, reserves a vehicle and sets the next departure to 24 hours later. Blocked orders retry each hour. Closures delay departures only. Editing preserves priority and due time.

## Mobile fronts and presentation

The stable ID of each battlegroup is its starting node. A movement changes the live node and link dictionaries without changing their keys. An in-flight shipment records the stage at departure. This preserves the scheduled arrival and return while its destination moves. [Battle overlays](../map/battles.gd) interpolate the counter position and rebuild the route geometry during the transition. Only the simulation can change a stage.

[Operations](../ui/operations.gd) displays current advantage alongside a projected score from the same calculation, with hypothetical offensive demand. The forecast never changes stock or readiness. [Opening](../ui/opening.gd) sets up the optional daily network using the same suggestions and dispatch validation as the manual planner.

## Data contract and extension

[Campaign JSON](../data/campaign.json) uses stable IDs as keys. Keep the title unique across scenarios. Quantities, hours and capacities are non-negative integers. Each mode has a positive capacity, each cargo type has a positive weight, and all link travel times must be positive.

| Field | Role |
|---|---|
| `cargo` | Name, weight in load points and tooltip description |
| `modes` | Name, shared fleet count and capacity per run |
| `nodes` | City label, longitude, latitude, kind, initial stock, production or demand, optional unit, symbol and initial health. Specialist nodes use `detail` and `feed` for zoom and hub grouping |
| `nodes[id].track` and `assault` | Ordered positions, including the starting city, and extra daily offensive demand |
| `links` | Directed origin `a`, destination `b`, mode and hours. Keep each ordered pair unique. Mark optional paths with `alternate`. Use `manifest` for fixed feeder loads and `stage_hours` to override the travel increment |
| `events` | Chronologically ordered start day, duration in days, front, extra daily cargo, pressure and title |
| `disruptions` | Day, closure hours, origin, optional destination, title and message. Pair each with a same-day pressure event for the radio brief |

Add a cargo icon at `assets/icons/<id>.svg` for each new ID. Ensure there is sufficient space in the manifest when expanding beyond eight types. Add colours and drawing rules for additional transport modes. For a new link add optional bend points in [routes.json](../data/routes.json) under `origin:destination`. [places.json](../data/places.json) supplies decorative country and sea labels. The overlay assumes east-facing fronts, and recommendations work backwards by destination longitude. Revisit those display choices for other theatres.

Changes to the saved state require a version decision in SaveCodec. The reader maps v1 to [Long Reach](../data/legacy.json) and v2 to [Eastward](../data/campaign.json). Version 2 adds battle state, regrouping and offensive timers and departure stages. It validates against the selected scenario before restoring the active graph. Existing saves use stable cargo and node IDs, and carry in-flight loads, returning vehicles, scheduled orders and reasons for delays. JSON export filters in [export_presets.cfg](../export_presets.cfg) must include any new data directories.

## Verification

The [README](../README.md) lists exact headless commands. The simulation suite checks invalid input, stock conservation, return timings, blocked runs, manifest edits, save recovery, consumption boundaries and complete outcomes. The dispatch test drives real controls and emits the picker's selection signal because a headless run lacks a native popup. Map tests cover projection, hits and interaction. The application test starts the configured scene, clicks through all eighteen scheduled routes, revises an order and verifies disk persistence using a temporary save. It also compares both openings, issues and halts an offensive and starts Long Reach. The Eastward test checks three strategies, closures, retreats and save continuity through victory.
