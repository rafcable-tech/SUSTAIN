extends SceneTree
## Run godot --headless --import once, then godot --headless --script res://tests/dispatch.gd
## Exercise the real sidebar at laptop size in both campaigns.

const Game = preload("res://sim/game.gd")
const UI = preload("res://ui/kit.gd")
const Dispatch = preload("res://ui/dispatch.gd")
const Campaign = preload("res://tests/campaign.gd")

var game
var panel
var failures := 0
var sent := 0


func _initialize() -> void:
	# Interrupt stalled test coroutines if a signal or UI interaction fails.
	create_timer(30.0).timeout.connect(func(): quit(1))
	run.call_deferred()


func run() -> void:
	await setup(Game.new())
	if not await mobile_campaign():
		quit(1)
		return
	panel.queue_free()
	await setup(Game.new(Campaign.LEGACY))
	var complete := await legacy_campaign()
	quit(0 if complete and not failures else 1)


func check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1


func setup(simulation) -> void:
	game = simulation
	sent = 0
	panel = Dispatch.new()
	panel.game = game
	panel.theme = UI.theme()
	panel.size = Vector2(338, 615)
	root.add_child(panel)
	panel.sent.connect(func(): sent += 1)
	await process_frame


func start_network() -> bool:
	for edge in game.data.links:
		if not edge.get("alternate", false):
			if not await dispatch(edge.a, edge.b):
				return false
	return true


func mobile_campaign() -> bool:
	for edge in game.data.links:
		panel.select(edge.a, edge.b)
		panel.prepare_daily()
		var weight: int = game.weight(panel.manifest)
		check(weight > 0 and weight <= game.data.modes[edge.mode].capacity,
			"Invalid daily load from %s to %s" % [edge.a, edge.b])
		if edge.has("manifest"):
			check(panel.manifest == edge.manifest, "Feeder load changed for %s" % edge.a)
		for item in game.data.nodes[edge.a].production:
			var rate: int = game.data.nodes[edge.a].production[item]
			check(panel._rows[item].rate.text == "+%d" % rate, "Wrong production display")
		check(panel.get_combined_minimum_size().x <= 338, "Panel width at %s" % edge.a)
		check(panel.get_combined_minimum_size().y <= 615, "Panel height at %s" % edge.a)
	if not await start_network():
		return false

	var id := "siedlce"
	var route: Dictionary = game.link("brize", id)
	var first_hours: int = route.hours
	check(game.offensive(id).is_empty(), "Start offensive")
	panel.select("brize", id)
	await process_frame
	check(panel._status.text == "ATTACKING", "Identify mobile target")
	check(panel._rows.ammo.need.text == str(game.demand(id).ammo), "Show offensive needs")
	click(panel._auto)
	check(game.weight(panel.manifest) == game.data.modes.air.capacity, "Fill relief flight")
	var before := sent
	click(panel._confirm)
	check(sent == before + 1, "Dispatch relief flight")
	check(game.shipments.back().b == id and game.shipments.back().mode == "air", "Direct RAF delivery")

	# Keep a draft open across the capture. The destination and ETAs must
	# follow the group without discarding the selected cargo.
	click(panel._rows.food.plus)
	var start_time: int = game.hour
	while game.battles[id].stage == 0 and game.hour - start_time < 72 and not game.result:
		game.tick()
		panel.refresh()
	var location: String = game.data.nodes[id].name
	check(route.hours > first_hours, "Flying time grows with the supply line")
	check(panel._picker.text.contains(location), "Location updated to %s" % location)
	check(panel._picker.text.contains("%dh" % route.hours), "Display new flight duration")
	check(panel._duration.text.contains("%02d:00" % ((game.hour + route.hours) % 24)), "Update ETA")
	check(panel.manifest == {"food": 1}, "Draft survives movement")
	click(panel._confirm)
	check(sent == before + 2, "Dispatch a new load to the moving group")
	check(game.shipments.back().arrival == game.hour + route.hours, "Use current position for flight")

	# Editing an existing order must retain priority and the original due time.
	for order in game.orders:
		if order.b == id:
			var next: int = order.next
			var count: int = game.orders.size()
			panel.revise(order)
			await process_frame
			var amount: int = order.manifest.ammo
			click(panel._rows.ammo.minus)
			click(panel._confirm)
			check(order.manifest.ammo == amount - 1, "Update the standing order")
			check(game.orders.size() == count and order.next == next, "Preserve the schedule")
			break
	print("Mobile sidebar: %d orders and edits, relief flight to %s, %d failures" % [
		sent, location, failures
	])
	return true


func legacy_campaign() -> bool:
	if not await start_network():
		return false
	for day in range(1, game.data.days + 1):
		for hour in 24:
			if hour == 14:
				for move in Campaign.RESERVES.get(day, []):
					if not await dispatch(move[0], move[1], move[2]):
						return false
			game.tick()
			panel.refresh()
	print("Sidebar: %d orders, %d delivered, %s, %s" % [
		sent, game.delivered, game.health, game.result
	])
	var complete: bool = sent == 23 and game.delivered == 867 and game.result == "victory"
	return complete and game.health.values().min() == 100.0


func dispatch(origin: String, destination: String, cargo: Dictionary = {}) -> bool:
	panel.select(origin)
	await process_frame
	# Native popup windows are unavailable headlessly. Simulate the selection
	# signal, then exercise the remaining controls with viewport mouse events.
	var index: int = panel._cities.find(destination)
	if index == -1:
		printerr("Missing destination: ", destination)
		return false
	panel._picker.select(index)
	panel._picker.item_selected.emit(index)
	await process_frame
	if cargo.is_empty():
		click(panel._daily)
		click(panel._auto)
	else:
		for item in cargo:
			for _count in cargo[item]:
				click(panel._rows[item].plus)
	var old := sent
	click(panel._confirm)
	await process_frame
	if sent != old + 1:
		printerr("Failed dispatch: %s → %s • %s" % [origin, destination, panel._note.text])
		return false
	return true


func click(control: BaseButton) -> void:
	var position := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.global_position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)
