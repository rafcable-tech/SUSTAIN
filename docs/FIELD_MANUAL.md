# Quartermaster field manual

## Operation Eastward · 42 days

Three British battlegroups start in Poland. Each must take six positions. Hold all three final objectives at the same time to win immediately. If time expires first or any battlegroup collapses at the starting line, the operation fails.

| Group | Starting position | Objective | Extra daily cargo on the attack |
|---|---|---|---|
| Kestrel · Light cavalry | Suwałki | Tver | 2 munitions, 2 fuel, 1 personnel |
| Anvil · Armour | Siedlce | Moscow | 3 munitions, 2 fuel, 1 spares |
| Lantern · Infantry | Rzeszów | Bryansk | 2 munitions, 2 fuel, 1 personnel |

### Start with a working network

Choose **Take command with daily routes** to issue 18 routine orders immediately. Each one draws actual stock and occupies transport. Use **Plan my own network** for a blank start. The gold suggested routes follow the same plan from the front back to Britain. Both starts are paused.

Press **B** or click a **+3** marker to inspect the producers. Aberdeen, Carlisle and Newcastle feed Glasgow. Cardiff, Plymouth and Birmingham feed Bristol. The hubs also release vehicles. Each feeder's suggested schedule carries its production. Confirm onward orders separately.

| Mode | Vehicles | Load points per run | Use |
|---|---:|---:|---|
| Rail | 15 | 46 | Feed the UK hubs and export points, then move bulk supplies across Europe |
| Sea | 5 | 46 | Use Hull and Dover for routine service. Portsmouth serves Hamburg and Gdańsk |
| Road | 8 | 26 | Send the last leg from Polish depots or transfer between depots |
| Air | 2 | 6 | Fly directly from RAF Brize Norton to any battlegroup, or from Glasgow and Bristol to forward depots |

Select an origin on the map, choose a destination, then use **+** and **−** or **Auto-load**. Hold Shift to change five units or Ctrl to fill to capacity. A Jackal 2 costs two points, a Warrior three and a Challenger 2 four. Other cargo costs one point per unit. A daily order repeats its fixed manifest. The one-off suggestion prioritises shortfalls and counts incoming shipments. Blocked orders retry each hour. Under **Orders → Daily**, edit a manifest without resetting its priority or next departure.

### How to read a battle

Press **F**. Click the unit, its battle circle or the corresponding card in **Fronts**. The number in the circle is current advantage. Before launching, check the estimate on the attack button. It includes the extra stores needed to attack. The group may be defending comfortably while lacking the reserves for an offensive.

- Above 50, an attacking unit gains ground. Below 50, any unit loses ground. The arc around the circle and the signed progress bar track cumulative gains or losses. Defending recovers lost ground towards zero but cannot capture a city.
- At +100 the battlegroup takes its next position. At −100 it retreats one stage or loses 12 readiness at its starting line. A readiness collapse away from the start forces a retreat. A group that reaches its final flag still has to hold it.
- An attack requires at least 35% readiness and lasts up to 72 hours. There is a 12-hour regrouping period after it ends. Halting preserves today's extra consumption commitment. Midnight deliveries count before supplies are consumed.
- A fully supplied day restores four readiness points. Shortages cost between two and twenty points based on the average missing fraction across cargo types. Advantage also responds to current stocks every hour, so a delivery can turn a battle before midnight.
- Every advance adds two hours each way by road and one by air. Standing orders follow their group. A departure already under way retains its scheduled arrival and return times.

The radio brief lists the fourteen surges and three disruptions. On day 12 Hull to Hamburg closes for 16 hours. On day 21 flights out of Brize Norton stop for 14 hours. On day 30 the Berlin to Płock line closes for 20 hours. Cargo already moving continues. New departures resume automatically for queued orders. In Settings you can turn off the automatic pause for reports.

### Tested Eastward opening and victory · spoilers

Start with the 18 daily routes and stay paused. Add these four **Repeat daily** orders by hand. Anvil and Lantern keep their names as their positions change.

| Origin | Destination | Daily load |
|---|---|---|
| Bristol | RAF Brize Norton | 3 munitions, 2 fuel |
| Bristol | Portsmouth | 3 munitions, 3 fuel, 2 personnel, 1 spares, 1 rations |
| RAF Brize Norton | Anvil | 3 munitions, 2 fuel, 1 spares |
| RAF Brize Norton | Lantern | 2 munitions, 2 fuel, 1 personnel, 1 rations |

The [campaign test](../tests/eastward.gd) uses the following actions at 00:00 on each listed day. Keep the daily orders running and use **Dispatch now** for these extra journeys.

1. Days 1, 8 and 16, send Portsmouth to Gdańsk with 14 munitions, 12 fuel, 8 personnel, 2 spares and 4 rations.
2. Days 3, 7, 11, 15, 19 and 23, send Gdańsk to Kestrel with 7 munitions, 6 fuel, 4 personnel, 1 spares and 2 rations.
3. Days 4, 8, 12, 16 and 20, start an offensive in each sector. Launch Kestrel and Lantern again on day 24 and Anvil on day 26.

This schedule takes all three objectives on day 27 at 20:00. If your timing differs, adapt to the live advantage, stock and route times.

## Operation Long Reach · Original 14-day campaign

Keep Kestrel, Anvil and Lantern above zero readiness through day 14. The weakest battlegroup determines your final rating. Start by moving cargo from Polish depots to the front. Then work back across the map to see which ports, trains and production centres must refill each depot.

## Send your first convoy

1. Pause and select **Płock**. In **Dispatch**, choose **Siedlce** as the destination.
2. Tick **Repeat daily** and press **Auto-load**. Check the 23-point manifest. Anvil needs 3 rations, 5 munitions, 5 fuel, 1 personnel, 2 spares, 1 Challenger 2 and 1 Warrior.
3. Press **Schedule daily order**. The first convoy takes five hours to reach Siedlce. Its vehicle becomes available after ten hours.
4. Look under **Orders** to check the next departure. Płock starts with two days of standard supplies. Connect Berlin to Płock before the depot runs dry.

Every order covers **one leg**. A delivery to a depot stays there until you dispatch it again. Only loads reaching a battlegroup contribute to the delivered total.

## Read the manifest

**Here** and **Dest** give current stocks. At a producer, **+/D** shows daily output. Elsewhere, **Need** shows daily demand along the destination’s main supply routes. Hover a row for inbound stock. Use **+** and **−** to change quantities. Hold **Shift** for five at a time or **Ctrl** for the maximum.

| Transport | Shared fleet | Load points per trip | Planning tip |
|---|---:|---:|---|
| Road | 3 | 24 | Allow time for the return before scheduling another trip. |
| Rail | 7 | 42 | Split northern freight at Hamburg between Berlin and Gdańsk. |
| Sea | 3 | 42 | Hull to Hamburg ties up a ship for 36 hours. Keep two ships available for daily service. |
| Air | 1 | 4 | Fly urgent cargo straight to Płock or Wrocław, then send it on by road. |

Each unit takes one point except a Jackal 2 (two), a Warrior (three) or a Challenger 2 (four). These are abstract game values.

**Auto-load** on a single trip gives priority to the cargo with the least time left before it runs out, including deliveries in transit. With **Repeat daily** selected, it aims for a day's demand. The saved manifest stays fixed as demand changes. Use **Dispatch now** for extra supplies.

If a daily order lacks a vehicle or even one item, it waits and retries hourly. Older orders take priority. Its following departure is due 24 hours after the actual dispatch. Use **Orders → Daily → Edit** to revise future loads without resetting the schedule, or press **×** to cancel the order. Convoys already travelling will finish their journeys.

## Make the midnight deadline

At midnight, arrivals unload first, then the battlegroups consume supplies. A fully supplied battlegroup recovers 1.5 readiness points, up to 100. A shortage costs 4 to 25 points, based on the average fraction missing across required cargo types. Excess fuel cannot cover a shortage of personnel. UK production refills stores before the next departures.

In **Fronts**, check each group's needs before advancing time. Save space for short surges in demand. For example, the northern cavalry needs extra fuel, personnel and spares on days 3 and 4. Sending those reserves early frees road transport for the armoured group on days 5 and 6.

## Worked campaign · spoilers

For a repeatable opening, stay paused at day 1, 00:00. For **each arrow**, select the origin and destination, enable **Repeat daily**, use **Auto-load**, then **Schedule daily order**. Set up all 12 legs in the order shown.

| Leg | Route | Load points |
|---:|---|---:|
| 1 | Glasgow → Hull | 39 |
| 2 | Bristol → Dover | 19 |
| 3 | Hull → Hamburg | 39 |
| 4 | Dover → Rotterdam | 19 |
| 5 | Rotterdam → Kassel | 19 |
| 6 | Hamburg → Berlin | 23 |
| 7 | Hamburg → Gdańsk | 16 |
| 8 | Kassel → Wrocław | 19 |
| 9 | Berlin → Płock | 23 |
| 10 | Gdańsk → Suwałki | 16 |
| 11 | Płock → Siedlce | 23 |
| 12 | Wrocław → Rzeszów | 19 |

This opening delivers 58 points a day. It wins with 812 points delivered and roughly 85% readiness at the weakest front. Early reserves can improve that result.

### Full readiness

Keep all 12 orders running. Pause at **14:00** on the days below. Use **Dispatch now** for each extra load with **Repeat daily** off. Enter the quantities manually. Air deliveries build reserves for later road trips.

| Day | Air | Road |
|---:|---|---|
| 1 | Glasgow → Płock · 3 munitions, 1 spares | Gdańsk → Suwałki · 4 munitions, 3 fuel, 2 personnel, 1 spares, 1 Jackal 2 |
| 2 | Bristol → Wrocław · 3 personnel | Płock → Siedlce · 5 munitions, 3 spares, 5 fuel, 1 Warrior |
| 3 | Glasgow → Płock · 2 fuel, 2 personnel | Wrocław → Rzeszów · 2 rations, 5 personnel, 1 spares |
| 4 | Glasgow → Płock · 3 munitions, 1 spares | Płock → Suwałki · 2 fuel, 2 personnel |
| 5 | Glasgow → Płock · 3 munitions, 1 spares | — |
| 6 | Glasgow → Płock · 1 Warrior, 1 spares | — |
| 8 | — | Płock → Siedlce · 9 munitions, 3 spares, 1 Warrior |

The [campaign test](../tests/campaign.gd) plays both plans from a fresh start and after a save and reload. With these 11 extra trips, all three battlegroups finish at 100% readiness and 867 points reach the front.
