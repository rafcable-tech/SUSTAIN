## Run godot --headless --script res://tests/eastward.gd
## Campaign runs use the same dispatch and battle commands as a player.
extends SceneTree

const Game = preload("res://sim/game.gd")
const Plan = preload("res://ui/load_plan.gd")

# The worked example in the field manual. Each Portsmouth load supports two
# pushes by Kestrel. Air deliveries to Anvil and Lantern bypass the railheads.
const SUPPLEMENT = [
	["bristol", "brize", {"ammo": 3, "fuel": 2}],
	["bristol", "portsmouth", {"ammo": 3, "fuel": 3, "troops": 2, "spares": 1, "food": 1}],
	["brize", "siedlce", {"ammo": 3, "fuel": 2, "spares": 1}],
	["brize", "rzeszow", {"ammo": 2, "fuel": 2, "troops": 1, "food": 1}],
]
const SHIP = {"ammo": 14, "fuel": 12, "troops": 8, "spares": 2, "food": 4}
const TRUCK = {"ammo": 7, "fuel": 6, "troops": 4, "spares": 1, "food": 2}
const SHIP_DAYS = [1, 8, 16]
const TRUCK_DAYS = [3, 7, 11, 15, 19, 23]
const ATTACK_DAYS = {
	"suwalki": [4, 8, 12, 16, 20, 24],
	"siedlce": [4, 8, 12, 16, 20, 26],
	"rzeszow": [4, 8, 12, 16, 20, 24]
}

var failures := 0


func _initialize() -> void:
	for test in [test_legacy, test_commands, test_closures, run_plan.bind("hold"),
			run_plan.bind("rush"), run_plan.bind("sustain")]:
		check(test.call() == true, "%s did not complete" % test.get_method())
	print("Eastward failures: ", failures)
	quit(0 if failures == 0 else 1)


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)


func snapshot(game) -> Dictionary:
	return JSON.parse_string(JSON.stringify(game.snapshot(), "", true, true))


func test_legacy() -> bool:
	var old = Game.new("res://data/legacy.json")
	old.dispatch("plock", "siedlce", {"ammo": 2}, true)
	old.tick()
	var current = Game.new()
	check(current.restore(snapshot(old)), "Load a Long Reach save from the new default")
	check(current.battles.is_empty() and current.data.days == 14, "Restore original rules")
	for hour in 24:
		current.tick()
		old.tick()
	check(snapshot(current) == snapshot(old), "Legacy dispatch times survive conversion")
	return true


func test_commands() -> bool:
	var game = Game.new()
	var id := "siedlce"
	var base: Dictionary = game.demand(id)
	var before_preview := snapshot(game)
	var forecast := Game.Battle.advantage(game, id, true)
	check(snapshot(game) == before_preview, "Preview leaves the simulation untouched")
	check(game.offensive(id).is_empty(), "Launch an offensive")
	check(game.battles[id].advantage == forecast, "Preview matches actual launch advantage")
	check(not game.offensive(id).is_empty(), "Prevent overlapping offensives")
	var active: Dictionary = game.demand(id)
	var assault: Dictionary = game.data.nodes[id].assault
	for cargo in assault:
		check(active[cargo] == base.get(cargo, 0) + assault[cargo], "Assault consumes " + cargo)
	var before := snapshot(game)
	var invalid := {"stage": game.data.nodes[id].track.size(), "advantage": "high",
		"progress": -100, "attacking": 1, "committed": false, "until": -1}
	for field in invalid:
		var corrupt := before.duplicate(true)
		corrupt.battles[id][field] = invalid[field]
		check(not game.restore(corrupt), "Reject invalid battle field " + field)
	check(snapshot(game) == before, "Rejected load leaves offensive intact")
	game.halt(id)
	check(game.demand(id) == active, "Halting retains today's commitment")
	check(not game.attack_blocker(id).is_empty(), "Enforce recovery period")
	for hour in 24:
		game.tick()
	check(game.demand(id) == base, "Holding demand resumes the following day")
	return true


func schedule_network(game) -> void:
	# Recreate successive Plan suggestions from the front back to Britain.
	var routes: Array = game.data.links.filter(func(link): return not link.get("alternate", false))
	while not routes.is_empty():
		routes.sort_custom(func(a, b): return game.data.nodes[a.b].lon > game.data.nodes[b.b].lon)
		var leg: Dictionary = routes.pop_front()
		var manifest: Dictionary = Plan.suggest(game, leg.a, leg.b, true)
		var error: String = game.dispatch(leg.a, leg.b, manifest, true)
		check(error.is_empty(), "%s → %s: %s" % [leg.a, leg.b, error])


func run_plan(plan: String) -> bool:
	var game = Game.new()
	schedule_network(game)
	var resumed
	var fell_back := false
	var initial_hours: int = game.link("plock", "siedlce").hours
	var deadline: int = game.data.days * 24
	for hour in deadline:
		if not game.result.is_empty():
			break
		var stage: int = game.battles.siedlce.stage
		if plan == "rush":
			for id in game.battles:
				if game.attack_blocker(id).is_empty():
					game.offensive(id)
		elif plan == "sustain":
			execute_plan(game)
			if resumed:
				execute_plan(resumed)
				resumed.tick()
		game.tick()
		fell_back = fell_back or game.battles.siedlce.stage < stage
		if plan == "sustain" and game.hour == 11 * 24 + 1:
			resumed = Game.new()
			check(resumed.restore(snapshot(game)), "Resume attacks after taking ground")
			check(resumed.link("plock", "siedlce") == game.link("plock", "siedlce"), "Rebuild route times")
		if game.hour % 24 == 0:
			if resumed:
				check(snapshot(resumed) == snapshot(game), "Resume parity at hour %d" % hour)
			for id in game.battles:
				var node: Dictionary = game.data.nodes[id]
				var battle: Dictionary = game.battles[id]
				check(node.name == node.track[battle.stage].name, "Front follows campaign track")
				check(battle.advantage >= 0 and battle.advantage <= 100, "Battle advantage within bounds")
	if plan == "sustain":
		check(game.result == "victory" and game.hour <= deadline, "Active resupply wins")
		check(resumed != null and snapshot(resumed) == snapshot(game), "Resume parity at victory")
		check(game.link("plock", "siedlce").hours > initial_hours, "Extended haul to the objective")
		for id in game.battles:
			check(game.battles[id].stage == game.data.nodes[id].track.size() - 1, "Reach " + id)
	else:
		check(game.result == "defeat", "Unsupported plan must lose: " + plan)
		if plan == "rush":
			check(fell_back, "Overextended armour retreats")
	var finished = Game.new()
	check(finished.restore(snapshot(game)), "Reload final state of " + plan)
	print("%s • %s at hour %d • %d delivered • %s" % [
		plan, game.result, game.hour, game.delivered, game.health
	])
	return true


func execute_plan(game) -> void:
	if game.hour % 24 != 0:
		return
	var day := 1 + floori(float(game.hour) / 24)
	if day == 1:
		for order in SUPPLEMENT:
			var error: String = game.dispatch(order[0], order[1], order[2], true)
			check(error.is_empty(), "Schedule " + order[1] + ": " + error)
	if day in SHIP_DAYS:
		check(game.dispatch("portsmouth", "gdansk", SHIP, false).is_empty(), "Ship on day %d" % day)
	if day in TRUCK_DAYS:
		check(game.dispatch("gdansk", "suwalki", TRUCK, false).is_empty(), "Truck on day %d" % day)
	for id in game.battles:
		if day in ATTACK_DAYS[id]:
			check(game.offensive(id).is_empty(), "%s attack on day %d" % [id, day])


func test_closures() -> bool:
	for event in Game.new().data.disruptions:
		var game = Game.new()
		var origin: String = event.origin
		var destination: String = event.get("destination", "siedlce")
		var route: Dictionary = game.link(origin, destination)
		game.hour = (event.day - 1) * 24 - 1
		check(game.closed_hours(route) == 0, "Not closed early")
		game.tick()
		check(game.closed_hours(route) == event.hours, "Correct closure window")
		var manifest := {"ammo": 1}
		var before: int = game.stock[origin].ammo
		check(game.dispatch(origin, destination, manifest, false).contains("closed"), "Blocked one-off")
		check(game.dispatch(origin, destination, manifest, true) == "", "Daily can wait")
		check(game.stock[origin].ammo == before and game.shipments.is_empty(), "No cargo or fleet reserved")
		var resumed = Game.new()
		check(resumed.restore(snapshot(game)), "Restore closure")
		for i in event.hours:
			resumed.tick()
		check(resumed.shipments.size() == 1 and resumed.shipments[0].start == resumed.hour, "Retry on reopening")
		check(resumed.stock[origin].ammo == before - 1, "Withdraw exactly once")
	return true
