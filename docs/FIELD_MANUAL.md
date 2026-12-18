# Operation Long Reach · Field manual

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
