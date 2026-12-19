extends SceneTree
## Run after importing assets with godot --headless --import.
## Then run godot --headless --script res://tests/map.gd.

var failures := 0
var choices: Array = []
var view := preload("res://map/theatre.gd").new()
var game := preload("res://sim/game.gd").new("res://data/legacy.json")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	view.size = Vector2(1028, 662)
	view.game = game
	root.add_child(view)
	view.picked.connect(func(id): choices.append(id))
	for test in [test_view, test_interaction, test_supplies, test_mobile]:
		check(test.call() == true, "%s completed" % test.get_method())
	print("Map checks finished with %d failures" % failures)
	quit(1 if failures else 0)


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL: " + message)
		failures += 1


func test_view() -> bool:
	var frame := Rect2(Vector2.ZERO, view.size)
	for id in game.data.nodes:
		check(frame.encloses(view.regions[id]), "%s fits the initial view" % id)
		check(view._pick(view.points[id]) == id, "%s accepts clicks" % id)
		var label := view.network._name_rect(id)
		check(view._pick(label.get_center()) == id, "%s label accepts clicks" % id)
	check(view.network.paths.size() == game.data.links.size(), "All routes drawn")
	view.zoom_by(.001)
	for corner in [view.project(-180, 90), view.project(180, -90)]:
		check(frame.grow(.1).has_point(corner), "World fits screen")
	view.locate("plock")
	check(view.points.plock.is_equal_approx(view.size * .5), "Locate centres on station")
	view.fit()
	return true


func button(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	view._gui_input(event)


func test_interaction() -> bool:
	var pos: Vector2 = view.points.bristol
	view._zoom(1.2, pos)
	check(pos.is_equal_approx(view.points.bristol), "Zoom retains cursor position")
	button(pos, true)
	button(pos, false)
	check(choices == ["bristol"], "Pick signal")
	button(pos, true)
	var drag := InputEventMouseMotion.new()
	drag.position = pos + Vector2(90, 30)
	view._gui_input(drag)
	button(drag.position, false)
	check(choices == ["bristol"], "Panning does not dispatch clicks")
	check(drag.position.is_equal_approx(view.points.bristol), "Pan retains cursor position")
	view.hide()
	check(view.hover.is_empty(), "No stale highlight on return")
	view.show()
	view.fit()
	return true


func test_supplies() -> bool:
	var hours: int = game.link("gdansk", "suwalki").hours
	for i in 24 - hours:
		game.tick()
	game.stock.suwalki.food -= 1
	view.refresh("gdansk", "suwalki")
	check(not view.network.shortfall("suwalki").is_empty(), "Missing rations trigger warning")
	check(game.dispatch("gdansk", "suwalki", {"food": 1}, false) == "", "Dispatch")
	view.refresh("gdansk", "suwalki")
	check(view.network.shortfall("suwalki").is_empty(), "Midnight delivery covers shortage")
	var path: Curve2D = view.network.paths["gdansk:suwalki"]
	var token := view.network._token_position(path, game.shipments[0])
	check(view.network.traffic_tip(token).contains("Rations"), "Manifest tooltip")
	game.shipments[0].arrival += 1
	check(not view.network.shortfall("suwalki").is_empty(), "Late delivery excluded")
	return true


func test_mobile() -> bool:
	view.queue_free()
	view = preload("res://map/theatre.gd").new()
	game = preload("res://sim/game.gd").new()
	view.size = Vector2(942, 614)
	view.game = game
	root.add_child(view)
	check(not view.points.has("cardiff"), "Hide specialist producers in theatre view")
	var cluster: Vector2 = view.network.clusters.bristol.get_center()
	button(cluster, true)
	button(cluster, false)
	check(view.expanded, "Bristol cluster opens Britain")
	for id in game.data.nodes:
		if game.data.nodes[id].has("feed") or id in ["portsmouth", "brize"]:
			check(Rect2(Vector2.ZERO, view.size).has_point(view.points[id]), id + " visible in Britain")
			check(view._pick(view.points[id]) == id, id + " pickable")
	view.east()
	for id in game.battles:
		check(view._pick(view.battles.bubbles[id]) == id, id + " bubble")
		check(view._pick(view.battles.objectives[id]) == id, id + " objective flag")
	var before: Vector2 = view.points.siedlce
	var old_path: Curve2D = view.network.paths["plock:siedlce"]
	game.battles.siedlce.stage = 3
	game.Battle.position(game, "siedlce")
	view.refresh("siedlce", "")
	view.battles.transition.custom_step(1.1)
	check(view.points.siedlce.x > before.x, "Unit moves east")
	var new_path: Curve2D = view.network.paths["plock:siedlce"]
	check(new_path.get_baked_length() > old_path.get_baked_length(), "Road stretches with the front")
	check(view._pick(view.points.siedlce) == "siedlce", "Advance updates hit targets")
	game.Battle.retreat(game, "siedlce")
	view.refresh("siedlce", "")
	view.battles.transition.custom_step(1.1)
	check(view._pick(view.points.siedlce) == "siedlce", "Retreat updates hit targets")
	return true
