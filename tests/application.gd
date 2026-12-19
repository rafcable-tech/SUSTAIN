## Exercises the assembled main scene through real Control events. Uses a
## unique temporary save under user:// and never advances to the autosave hour.
extends SceneTree

const Storage = preload("res://ui/storage.gd")
var app
var failures := 0


func _initialize() -> void:
	create_timer(30.0).timeout.connect(func(): quit(1))
	_run.call_deferred()


func _button(root_node: Node, caption: String) -> Button:
	for node in root_node.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and node.text.begins_with(caption):
			return node
	return null


func _check(ok: bool, description: String) -> void:
	if not ok:
		printerr("FAIL ", description)
		failures += 1


func _click(at: Vector2) -> void:
	var pointer := InputEventMouseMotion.new()
	pointer.position = at
	pointer.global_position = at
	root.push_input(pointer, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _press(caption: String) -> void:
	for i in 3:
		await process_frame
	var b := _button(app, caption)
	_check(b != null, "button " + caption)
	if b != null:
		_click(b.get_global_rect().get_center())
	await process_frame


func _run() -> void:
	app = preload("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await _press("Field manual")
	_check(app.current_dialog == "guide", "Menu guide")
	await _press("Understood")
	await _press("New campaign")
	await _press("Plan my own network")
	_check(app.desk != null, "Campaign launch")
	if not app.desk:
		quit(1)
		return
	var desk = app.desk
	var side = desk.side
	await process_frame
	_click(desk.map.global_position + desk.map.points.plock)
	_check(side.dispatch.visible and side.selected == "plock", "Map dispatch")
	await _press("Fronts")
	for i in 18:
		await _press("Plan   ")
		await _press("Schedule daily order")
		_check(desk.game.orders.size() == i + 1, "Daily route %d" % i)
		if failures:
			quit(1)
			return
	_check(side.reports.recommend().is_empty(), "Network complete")
	var opening: Dictionary = desk.game.snapshot()
	await _press("Intelligence brief")
	_check(desk.blocked, "Intelligence pauses the clock")
	app._back()
	await _press("Orders")
	_check(side.page == side.ORDERS, "Orders tab")
	await _press("Edit")
	_check(side.dispatch.revision != 0, "Focus daily manifest")
	await _press("Update daily order")
	_check(desk.game.orders.size() == 18 and desk.game.shipments.size() == 18, "No duplicate on edit")
	await _press("Orders")
	await _press("In transit")
	_check(side.reports.section == 1, "Transit list")
	await _press("Log")
	_check(side.reports.section == 2, "Signals log")
	for i in 12:
		desk.advance()
		await process_frame
	var snapshot: Dictionary = desk.game.snapshot()
	_check(snapshot.delivered == 58, "First wave")
	var path := "user://probe-%d.json" % Time.get_ticks_usec()
	_check(Storage.save(desk.game, path), "Write save")
	desk.advance()
	_check(Storage.save(desk.game, path), "Overwrite save")
	desk.advance()
	app._play(path)
	_check(app.desk.game.hour == 13 and app.desk.game.orders.size() == 18, "Resume saved game")
	DirAccess.remove_absolute(path)
	await process_frame
	app._action("pause")
	await _press("Settings")
	_check(app.current_dialog == "settings", "Settings shown")
	await _press("Done")
	_check(app.current_dialog == "pause" and app.desk.blocked, "Return to pause")
	await _press("Resume campaign")
	_check(not app.desk.blocked, "Resume")
	app._action("new")
	await _press("Take command with daily routes")
	desk = app.desk
	_check(desk.game.snapshot() == opening, "Both openings schedule identical loads")
	await _press("Britain")
	_check(desk.map.expanded and desk.map.points.has("cardiff"), "British feeder view")
	await _press("Front")
	_click(desk.map.global_position + desk.map.battles.bubbles.siedlce)
	await _press("Launch offensive")
	_check(desk.game.battles.siedlce.attacking, "Offensive starts from battle marker")
	await _press("Halt offensive")
	_check(not desk.game.battles.siedlce.attacking and desk.game.battles.siedlce.committed, "Halt retains commitment")
	app._action("new")
	await _press("Defend the line")
	_check(app.desk.game.battles.is_empty() and app.desk.game.data.days == 14, "Classic campaign launch")
	print("Application checks finished with %d failures" % failures)
	quit(1 if failures else 0)
