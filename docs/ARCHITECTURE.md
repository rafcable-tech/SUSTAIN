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
2. At a day boundary, consume the outgoing day's demand including active surges. Same-hour arrivals count. For each required category compute the unmet fraction and average those fractions. Any shortage costs the larger of four points or 25 times that average. Complete supply recovers 1.5 points. Readiness stays between 0 and 100.
3. End immediately if any front has fallen, or award victory after the final consumption. Otherwise add daily production and record the new day's events.
4. Attempt due standing orders in creation order. A successful run withdraws the full load, reserves a vehicle and sets the next departure to 24 hours later. A blocked order retries each hour. Editing an order preserves its priority and due time. Already dispatched loads belong to their shipments.

The debrief uses the weakest sector's rounded readiness. A surviving force scores Costly below 75, Effective from 75 and Exemplary from 98.

## Data contract and extension

[Campaign JSON](../data/campaign.json) uses stable IDs as keys. Keep the title unique across scenarios. Quantities, hours and capacities are non-negative integers. Each mode has a positive capacity, each cargo type has a positive weight, and all link travel times must be positive.

| Field | Role |
|---|---|
| `cargo` | Name, weight in load points and tooltip description |
| `modes` | Name, shared fleet count and capacity per run |
| `nodes` | City label, longitude, latitude, kind, initial stock, production or demand, optional unit, symbol and initial health |
| `links` | Directed origin `a`, destination `b`, mode and hours. Keep each ordered pair unique. Mark optional paths with `alternate` |
| `events` | Chronologically ordered start day, duration in days, front, extra daily cargo and title |

Add a cargo icon at `assets/icons/<id>.svg` for each new ID. Ensure there is sufficient space in the manifest when expanding beyond eight types. Add colours and drawing rules for additional transport modes. For a new link add optional bend points in [routes.json](../data/routes.json) under `origin:destination`. [places.json](../data/places.json) supplies decorative country and sea labels. The overlay assumes east-facing fronts, and recommendations work backwards by destination longitude. Revisit those display choices for other theatres.

Changes to the saved state require a version decision in SaveCodec. The current reader accepts version 1 of this campaign. Existing saves use stable cargo and node IDs, and carry in-flight loads, returning vehicles, scheduled orders and reasons for delays. JSON export filters in [export_presets.cfg](../export_presets.cfg) must include any new data directories.

## Verification

The [README](../README.md) lists exact headless commands. The simulation suite checks invalid input, stock conservation, return timings, blocked runs, manifest edits, save recovery, consumption boundaries and complete outcomes. The dispatch test drives real controls and emits the picker's selection signal because a headless run lacks a native popup. Map tests cover projection, hits and interaction. The application test starts the configured scene, clicks through twelve routes, revises an order and verifies disk persistence using a separate temporary save.
