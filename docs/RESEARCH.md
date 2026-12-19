# British logistics and equipment research

Operation Eastward imagines three British battlegroups advancing from Poland towards Tver, Moscow and Bryansk. The earlier Long Reach operation covers the defence of their starting sectors. The cities are real. The conflict, battlegroup names, warehouses, workshops, stock allocations, transit times and consumption rates were invented for the campaign. A marker represents a city region. The lines on the map represent transport services and have no navigational accuracy.

## Equipment in the game

The Ministry of Defence publishes [UK armed forces equipment and formations](https://www.gov.uk/government/statistics/uk-armed-forces-equipment-and-formations-2026). Worksheet 5 of the 2026 release reports these holdings across UK forces on **1 April 2026**. It excludes vehicles used exclusively for training or ceremonial duties. The figures describe inventory. They give no measure of serviceability, readiness or allocation to this operation.

| MOD platform | UK holdings | Role in this game |
| --- | ---: | --- |
| [Challenger 2 main battle tank][challenger-2] | 285 | Heavy replacement for Anvil |
| [Warrior][warrior] | 526 | Infantry fighting vehicle for Anvil and Lantern |
| Jackal family | 651 | The [Jackal 2][jackal-2] represents the family's reconnaissance role with Kestrel |
| [Wheeled support vehicles][logistic-support-vehicles-lsv] | 6,904 | General cargo in a road convoy |
| [Heavy equipment transporter][heavy-equipment-transporter-hets] | 161 | Heavy vehicle carriage in a road convoy |
| Wheeled tanker tractors | 354 | [Fuel delivery][close-support-tanker] in a road convoy |

The Jackal total includes multiple versions. The Army's [Challenger 2 profile][challenger-2] associates armoured regiments with south-west England. The campaign treats Glasgow as a fictional release point after overhaul. Bristol combines vehicle overhaul and supply. Daily production includes teams finishing training, vehicles returned from workshops and consignments assembled from national stocks.

A single road order can represent several different vehicles travelling together. A mixed load might include support lorries with [pallet handling systems][enhanced-pallet-loading-system], a tanker and a tank transporter. Load points abstract space, mass and handling time. They cannot be converted to tonnes or used to infer the payload of a particular aircraft, ship or lorry. Personnel units represent teams. Vehicle demand represents replacements and workshop rotations, so daily consumption does not imply the loss of a complete vehicle in combat.

## What the three battlegroups represent

In its [account of Exercise Iron Storm][1-royal-welsh-battlegroup-tackles-demands-of-training-areas-in-germany], the British Army describes a battlegroup built around a headquarters with capabilities selected for the task. The game gives each fictional group a different supply problem.

- **Kestrel, starting at Suwałki,** draws on the light cavalry and protected mobility roles in the [7th Light Mechanised Brigade Combat Team][7th-light-mechanised-brigade-combat-team]. Its patrols need Jackals, fuel and relief teams.
- **Anvil, starting at Siedlce,** draws on the deployable armoured formations of [3rd (UK) Division][12th-armoured-brigade]. Its Challenger and Warrior replacements leave almost no spare room in the daily convoy.
- **Lantern, starting at Rzeszów,** draws on the infantry-led group in the Iron Storm exercise. A rotation brings an increase in teams, rations, ammunition and workshop supplies.

## From Britain to the last mile

The Army's [104 Theatre Sustainment Brigade][104-theatre-sustainment-brigade] describes movement control, ports and fuel, ammunition and material distribution. [17 Port and Maritime Regiment][17-port-and-maritime-regiment-rlc] illustrates the specialist work at embarkation. [101 Operational Sustainment Brigade][101-operational-sustainment-brigade] describes the handover to divisional support. [1 Regiment RLC][1-regiment-rlc] provides an example of transport, supply and fuel support within that structure.

The campaign compresses these responsibilities into a chain the player can manage. A UK source releases stock, a port transfers it, a rail junction divides it, and a depot sends it forward. Every transfer spends transport capacity. A daily route can cover routine needs, while a surge may require a second convoy or reserves brought in from another line.

### Operation Eastward

| Assembly point | Supplier roles in the scenario | Export options |
| --- | --- | --- |
| Glasgow | Aberdeen sends fuel and rations, Newcastle sends munitions and spares, and Carlisle sends trained teams. Glasgow releases vehicles. | Hull |
| Bristol | Cardiff sends fuel, Plymouth sends rations and trained teams, and Birmingham sends munitions and spares. Bristol releases Warriors. | Dover, Hull, Portsmouth and RAF Brize Norton |

The [RAF station profile](https://www.raf.mod.uk/our-organisation/stations/raf-brize-norton/) identifies Brize Norton as the home of the Air Mobility Force. Its role inspired the three direct air links in Eastward. Each abstracts the entire transfer to the receiving battlegroup, including any final ground handling. Air orders trade small payloads for speed. The longer Portsmouth crossing lets the player send bulk reserves directly to Gdańsk, bypassing the Hamburg rail transfer.

The game assigns three sequences of objectives to create a growing transport challenge. Each advance lengthens the last road leg and direct flights. These abstract routes do not model terrain access, border permissions, real operational plans or landing sites.

## Sources and reuse

The source links below and the MOD workbook were checked during development. The game reads only [local campaign data](../data/campaign.json). There are no calls to external data services during play.

Contains public sector information licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). UK Ministry of Defence, *UK armed forces equipment and formations 2026*, worksheet 5, Army Equipment Department. No endorsement is implied.

[1-regiment-rlc]: https://www.army.mod.uk/learn-and-explore/about-the-army/corps-regiments-and-units/royal-logistic-corps/regular-units/1-regiment-rlc/
[1-royal-welsh-battlegroup-tackles-demands-of-training-areas-in-germany]: https://www.army.mod.uk/news/1-royal-welsh-battlegroup-tackles-demands-of-training-areas-in-germany/
[101-operational-sustainment-brigade]: https://www.army.mod.uk/learn-and-explore/about-the-army/formations-divisions-and-brigades/headquarters-allied-rapid-reaction-corps/3rd-united-kingdom-division/101-operational-sustainment-brigade/
[104-theatre-sustainment-brigade]: https://www.army.mod.uk/learn-and-explore/about-the-army/formations-divisions-and-brigades/headquarters-allied-rapid-reaction-corps/104-theatre-sustainment-brigade/
[12th-armoured-brigade]: https://www.army.mod.uk/learn-and-explore/about-the-army/formations-divisions-and-brigades/headquarters-allied-rapid-reaction-corps/3rd-united-kingdom-division/12th-armoured-brigade/
[17-port-and-maritime-regiment-rlc]: https://www.army.mod.uk/learn-and-explore/about-the-army/corps-regiments-and-units/royal-logistic-corps/regular-units/17-port-and-maritime-regiment-rlc/
[7th-light-mechanised-brigade-combat-team]: https://www.army.mod.uk/learn-and-explore/about-the-army/formations-divisions-and-brigades/headquarters-allied-rapid-reaction-corps/1st-united-kingdom-division/7th-light-mechanised-brigade-combat-team/
[challenger-2]: https://www.army.mod.uk/learn-and-explore/equipment/combat-vehicles/challenger-2/
[close-support-tanker]: https://www.army.mod.uk/learn-and-explore/equipment/logistic-vehicles/close-support-tanker/
[enhanced-pallet-loading-system]: https://www.army.mod.uk/learn-and-explore/equipment/logistic-vehicles/enhanced-pallet-loading-system/
[heavy-equipment-transporter-hets]: https://www.army.mod.uk/learn-and-explore/equipment/logistic-vehicles/heavy-equipment-transporter-hets/
[jackal-2]: https://www.army.mod.uk/learn-and-explore/equipment/reconnaissance-vehicles/jackal-2/
[logistic-support-vehicles-lsv]: https://www.army.mod.uk/learn-and-explore/equipment/logistic-vehicles/logistic-support-vehicles-lsv/
[warrior]: https://www.army.mod.uk/learn-and-explore/equipment/combat-vehicles/warrior/
