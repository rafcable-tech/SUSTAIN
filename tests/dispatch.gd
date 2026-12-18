extends SceneTree
## Run godot --headless --import once, then godot --headless --script res://tests/dispatch.gd
## Exercise the real sidebar at laptop size with the field manual's full-readiness plan.

const Game = preload("res://sim/game.gd")
const UI = preload("res://ui/kit.gd")
const Dispatch = preload("res://ui/dispatch.gd")
const Campaign = preload("res://tests/campaign.gd")

var game = Game.new()
var panel = Dispatch.new()
var sent := 0


func _initialize() -> void:
	# Interrupt stalled test coroutines if a signal or UI interaction fails.
	create_timer(30.0).timeout.connect(func(): quit(1))
	run.call_deferred()


func run() -> void:
	panel.game = game
	panel.theme = UI.theme()
	panel.size = Vector2(338, 615)
	root.add_child(panel)
	panel.sent.connect(func(): sent += 1)
	await process_frame
	for edge in game.data.links:
		if not edge.get("alternate", false):
			if not await dispatch(edge.a, edge.b):
				quit(1)
				return
	for day in range(1, game.data.days + 1):
		for hour in 24:
			if hour == 14:
				for move in Campaign.RESERVES.get(day, []):
					if not await dispatch(move[0], move[1], move[2]):
						quit(1)
						return
			game.tick()
			panel.refresh()
	print("Sidebar: %d orders, %d delivered, %s, %s" % [
		sent, game.delivered, game.health, game.result
	])
	var complete: bool = sent == 23 and game.delivered == 867 and game.result == "victory"
	quit(0 if complete and game.health.values().min() == 100.0 else 1)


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
