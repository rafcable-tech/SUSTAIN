extends SceneTree
## From the project root, run godot --headless --script res://tests/campaign.gd
## No player saves, preferences, display or imported art required.

const LEGACY = "res://data/legacy.json"
const Game = preload("res://sim/game.gd")
const LoadPlan = preload("res://ui/load_plan.gd")

# Reproduce the one-off orders in the field manual at 14:00 on each listed day.
const RESERVES = {
	1: [
		["glasgow", "plock", {"ammo": 3, "spares": 1}],
		["gdansk", "suwalki", {"ammo": 4, "fuel": 3, "troops": 2, "spares": 1, "scout": 1}]
	],
	2: [
		["bristol", "wroclaw", {"troops": 3}],
		["plock", "siedlce", {"ammo": 5, "spares": 3, "fuel": 5, "ifv": 1}]
	],
	3: [
		["glasgow", "plock", {"fuel": 2, "troops": 2}],
		["wroclaw", "rzeszow", {"food": 2, "troops": 5, "spares": 1}]
	],
	4: [
		["glasgow", "plock", {"ammo": 3, "spares": 1}],
		["plock", "suwalki", {"fuel": 2, "troops": 2}]
	],
	5: [["glasgow", "plock", {"ammo": 3, "spares": 1}]],
	6: [["glasgow", "plock", {"ifv": 1, "spares": 1}]],
	8: [["plock", "siedlce", {"ammo": 9, "spares": 3, "ifv": 1}]]
}

var failures := 0
var checks := 0


func _initialize() -> void:
	# Godot can continue after a runtime script error. Require a clean return
	# from every test as well as successful assertions for a zero exit status.
	for test in [test_refusals, test_round_trip, test_airlift, test_waiting_order,
			test_day_boundary, test_campaign.bind("idle"), test_campaign.bind("daily"),
			test_campaign.bind("reserves")]:
		check(test.call() == true, "%s did not finish" % test.get_method())
	print("Campaign checks: %d passed, %d failed" % [checks - failures, failures])
	quit(1 if failures else 0)


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func advance(game, hours: int) -> void:
	for _hour in hours:
		game.tick()


func test_refusals() -> bool:
	var game = Game.new(LEGACY)
	var edge: Dictionary = game.link("plock", "siedlce")
	var before: Dictionary = game.snapshot()
	for invalid in [{}, {"ammo": 0}, {"food": -1}, {"food": 1.5}, {"unknown": 1}, {"ammo": 9999}]:
		check(game.dispatch(edge.a, edge.b, invalid, false) != "", "Reject %s" % invalid)
	check(game.dispatch(edge.b, edge.a, {"food": 1}, false) != "", "No reverse link")
	check(game.dispatch("missing", edge.b, {"food": 1}, true) != "", "Invalid origin")
	check(game.snapshot() == before, "Refusals leave simulation untouched")
	check(not game.restore({}), "Reject missing save fields")
	var corrupt: Dictionary = game.snapshot()
	corrupt.version = true
	check(not game.restore(corrupt), "Reject wrong version type")
	corrupt = game.snapshot()
	corrupt.stock[edge.a].food = -1
	check(not game.restore(corrupt), "Reject negative stock")
	corrupt = game.snapshot()
	corrupt.result = "victory"
	check(not game.restore(corrupt), "Reject premature victory")
	check(game.snapshot() == before, "Invalid save leaves simulation untouched")
	return true


func test_round_trip() -> bool:
	var game = Game.new(LEGACY)
	var edge: Dictionary = game.link("plock", "siedlce")
	var duration := int(edge.hours)
	var fleet: int = game.available(edge.mode)
	var origin: int = game.stock[edge.a].food
	var front: int = game.stock[edge.b].food
	var manifest := {"food": 1}
	check(game.dispatch(edge.a, edge.b, manifest, false) == "", "Send single load")
	manifest.food = 9  # A subsequent edit must not change cargo already in transit.
	check(game.stock[edge.a].food == origin - 1, "Withdraw cargo immediately")
	check(game.available(edge.mode) == fleet - 1, "Deduct vehicle")
	check(game.next_free(edge.mode) == duration * 2, "Round trip ETA")
	advance(game, duration - 1)
	check(game.stock[edge.b].food == front, "No early arrivals")
	game.tick()
	check(game.stock[edge.b].food == front + 1, "Cargo arrives exactly once")
	check(game.delivered == game.weight({"food": 1}), "Only count delivery at the front")
	check(game.shipments.is_empty(), "Remove unloaded convoy")
	check(game.returning(edge.mode) == 1, "Vehicle must return")
	advance(game, duration)
	check(game.available(edge.mode) == fleet, "Release vehicle")
	check(game.next_free(edge.mode) == -1, "No returns pending")
	return true


func test_airlift() -> bool:
	var game = Game.new(LEGACY)
	var cargo := {"tank": 1}
	var initial: int = game.stock.plock.tank
	check(game.weight(cargo) == game.data.modes.air.capacity, "Tank fills an aircraft")
	check(game.dispatch("glasgow", "plock", {"tank": 1, "food": 1}, true) != "", "Overweight")
	check(game.dispatch("glasgow", "plock", cargo, false) == "", "Exact capacity")
	check(game.dispatch("bristol", "wroclaw", {"food": 1}, false) != "", "Shared air fleet")
	var corrupt: Dictionary = game.snapshot()
	corrupt.shipments[0].arrival += 1
	check(not game.restore(corrupt), "Reject incorrect arrival")
	corrupt = game.snapshot()
	corrupt.shipments.append(corrupt.shipments[0].duplicate(true))
	check(not game.restore(corrupt), "Reject fleet overcommitment")
	advance(game, game.link("glasgow", "plock").hours)
	check(game.stock.plock.tank == initial + 1, "Deliver armour to depot")
	check(game.delivered == 0, "Intermediate transfers do not count twice")
	return true


func test_waiting_order() -> bool:
	var game = Game.new(LEGACY)
	var edge: Dictionary = game.link("plock", "siedlce")
	game.stock[edge.a].food = 0
	var load := {"food": 1, "ammo": 1}
	check(game.dispatch(edge.a, edge.b, load, false) != "", "Refuse missing stock")
	check(game.dispatch(edge.a, edge.b, load, true) == "", "Queue a standing order")
	check(game.shipments.is_empty(), "Missing cargo blocks the whole order")
	game.stock[edge.a].food = 2
	game.tick()
	check(game.shipments.size() == 1, "Retry when stocked")
	check(game.orders[0].next == 25, "Repeat 24 hours after departure")
	var id: int = game.orders[0].id
	check(game.dispatch(edge.a, edge.b, {"food": 999}, true, id) != "", "Reject overweight revision")
	check(game.orders[0].manifest == load, "Failed revision is atomic")
	check(game.dispatch(edge.a, edge.b, {"ammo": 2}, true, id) == "", "Edit future manifest")
	check(game.orders.size() == 1 and game.orders[0].next == 25, "Keep priority and clock")
	check(game.shipments[0].manifest == load, "Current shipment untouched")
	advance(game, 23)
	check(game.shipments.is_empty(), "Do not depart at midnight if previous departure was late")
	game.tick()
	check(game.shipments.size() == 1, "Second load dispatched")
	check(game.shipments[0].manifest == {"ammo": 2}, "Revised cargo on second trip")
	game.cancel_order(game.orders[0].id)
	check(game.orders.is_empty(), "Remove standing order")
	check(game.shipments.size() == 1, "Preserve in-flight cargo on cancellation")
	return true


func test_day_boundary() -> bool:
	var game = Game.new(LEGACY)
	var edge: Dictionary = game.link("plock", "siedlce")
	var daily: Dictionary = game.demand(edge.b)
	game.stock[edge.a].food = daily.food
	game.stock[edge.b].food = 0
	for cargo in daily:
		if cargo != "food":
			game.stock[edge.b][cargo] = daily[cargo]
	var initial: float = game.health[edge.b]
	advance(game, 24 - int(edge.hours))
	var manifest := {"food": daily.food}
	check(game.dispatch(edge.a, edge.b, manifest, false) == "", "Send timed resupply")
	advance(game, int(edge.hours))
	check(game.health[edge.b] > initial, "Midnight arrivals count towards the previous day")
	check(game.stock[edge.b].food == 0, "Daily consumption removes rations")
	var factory: Dictionary = game.data.nodes.glasgow
	for item in factory.production:
		var total: int = factory.stock[item] + factory.production[item]
		check(game.stock.glasgow[item] == total, "Produce %s" % item)
	return true


func test_campaign(plan: String) -> bool:
	var game = Game.new(LEGACY)
	if plan != "idle":
		for edge in game.data.links:
			if edge.get("alternate", false):
				continue
			var manifest: Dictionary = LoadPlan.suggest(game, edge.a, edge.b, true)
			var error: String = game.dispatch(edge.a, edge.b, manifest, true)
			check(error.is_empty(), "%s → %s: %s" % [edge.a, edge.b, error])
	advance(game, 7)
	var resumed = Game.new(LEGACY)
	check(resumed.restore(json_snapshot(game)), "Load a JSON snapshot")
	var deadline := int(game.data.days) * 24
	for _hour in range(7, deadline):
		if not game.result.is_empty():
			break
		if plan == "reserves" and game.hour % 24 == 14:
			var day := 1 + floori(float(game.hour) / 24)
			for move in RESERVES.get(day, []):
				for instance in [game, resumed]:
					var error: String = instance.dispatch(move[0], move[1], move[2], false)
					check(error.is_empty(), "D%d %s → %s: %s" % [day, move[0], move[1], error])
		game.tick()
		resumed.tick()
		if game.hour % 24 == 0:
			check(json_snapshot(game) == json_snapshot(resumed), "Save parity at hour %s" % game.hour)
			check_event_demand(game)
		for mode in game.data.modes:
			check(game.available(mode) >= 0, "Fleet overbooking at hour %s" % game.hour)
	check(json_snapshot(game) == json_snapshot(resumed), "Save parity at debrief")
	if plan != "idle":
		check(game.result == "victory" and game.hour == deadline, "Hold all three fronts")
		if plan == "reserves":
			check(game.health.values().min() == 100.0, "All sectors at full readiness")
			check(game.delivered == 867, "Match field manual deliveries")
	else:
		check(game.result == "defeat" and game.hour < deadline, "Inaction leads to defeat")
	var final: Dictionary = game.snapshot()
	game.tick()
	check(game.dispatch("plock", "siedlce", {"food": 1}, true) != "", "No post-game orders")
	check(game.snapshot() == final, "Campaign ends permanently")
	print("%s • %s at hour %d • %d delivered • %s" % [
		plan, game.result, game.hour, game.delivered, game.health
	])
	return true


func check_event_demand(game) -> void:
	for event in game.data.events:
		if (event.day - 1) * 24 != game.hour:
			continue
		var baseline: Dictionary = game.data.nodes[event.front].demand
		var demand: Dictionary = game.demand(event.front)
		for item in event.extra:
			var expected: int = baseline.get(item, 0) + event.extra[item]
			check(demand[item] == expected, "%s demand for %s" % [event.title, item])


func json_snapshot(game) -> Dictionary:
	# Reparse both sides so JSON's conversion of integer fields to floats is consistent.
	return JSON.parse_string(JSON.stringify(game.snapshot(), "", true, true))
