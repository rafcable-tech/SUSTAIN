extends RefCounted

const UI = preload("res://ui/kit.gd")
const Ops = preload("res://ui/operations.gd")
var game
var host
var section := 0


func _route_name(route: Dictionary) -> String:
	return "%s → %s" % [game.data.nodes[route.a].name, game.data.nodes[route.b].name]


func _manifest(cargo: Dictionary) -> String:
	var summary := PackedStringArray()
	for id in cargo:
		summary.append("%d %s" % [cargo[id], game.data.cargo[id].name])
	return "  ·  ".join(summary)


## Work from last mile back to the producers. A standing order covers one leg.
func recommend() -> Dictionary:
	var candidates := []
	for link in game.data.links:
		if link.get("alternate", false):
			continue
		var exists := false
		for order in game.orders:
			if link.a == order.a and link.b == order.b:
				exists = true
				break
		if not exists:
			candidates.append(link)
	candidates.sort_custom(func(a, b): return game.data.nodes[a.b].lon > game.data.nodes[b.b].lon)
	return {} if candidates.is_empty() else candidates.front()


func _incoming(id: String, item: String) -> int:
	var total := 0
	for trip in game.shipments:
		if trip.b == id and trip.arrival <= 24 * (1 + int(game.hour / 24)):
			total += trip.manifest.get(item, 0)
	return total


func _status(id: String) -> String:
	var demand: Dictionary = game.demand(id)
	var shortfall := 0
	for item in demand:
		if demand[item] > game.stock[id][item] + _incoming(id, item):
			shortfall += 1
	return "%d shortages" % shortfall if shortfall > 1 else "1 shortage" if shortfall else "Supplied"


func overview(body: VBoxContainer) -> void:
	if game.battles.is_empty():
		_legacy_fronts(body)
	else:
		var heading := UI.row()
		heading.add_child(UI.title("OBJECTIVES", 21))
		heading.add_child(UI.spacer())
		heading.add_child(UI.label("%d / %d HELD" % [Ops.secured(game), game.battles.size()], 15, UI.GOLD, true))
		body.add_child(heading)
		body.add_child(UI.label(Ops.objectives(game), 16, UI.TEXT, true))
		for id in game.battles:
			body.add_child(Ops.card(game, id, _status(id), host.pick.bind(id)))
	body.add_child(UI.line())
	var next := recommend()
	var waiting: int = game.orders.filter(func(o): return o.reason != "").size()
	var order_row := UI.row()
	order_row.add_child(UI.glyph("route", UI.GOLD, 18))
	order_row.add_child(UI.label("SUPPLY NETWORK", 15, UI.GOLD, true))
	order_row.add_child(UI.spacer())
	order_row.add_child(UI.label("%d in transit" % game.shipments.size(), 16))
	body.add_child(order_row)
	if next:
		var hint := "Set up a daily supply chain, or pick a city to dispatch your own load."
		if game.data.nodes[next.a].get("detail", false):
			hint = "Use Britain to see which producers feed your supply hubs."
		body.add_child(UI.wrap(hint, 16))
		var go := UI.button("Plan   " + _route_name(next), next.mode, true)
		go.custom_minimum_size.y = 36
		go.pressed.connect(host.plan.bind(next.a, next.b, true))
		body.add_child(go)
	else:
		var hint := "Select a battlegroup to launch an offensive. Press Space to run or pause."
		if game.battles.is_empty():
			hint = "Daily routes are set. Press Space to run or pause. Send extra loads before demand surges."
		body.add_child(UI.wrap(hint, 16))
		var intel := UI.button("Intelligence brief", "radio", true)
		intel.custom_minimum_size.y = 36
		intel.pressed.connect(host.show_intel.emit)
		body.add_child(intel)
	var info := UI.button("%d daily orders     •     %d waiting" % [game.orders.size(), waiting], "repeat")
	info.pressed.connect(_section.bind(0))
	if waiting:
		info.add_theme_color_override("font_color", UI.GOLD)
	body.add_child(info)


func _legacy_fronts(body: VBoxContainer) -> void:
	var title := UI.row()
	title.add_child(UI.title("BATTLEGROUPS", 24))
	title.add_child(UI.spacer())
	title.add_child(UI.label("READINESS", 13, UI.MUTED, true))
	body.add_child(title)
	for id in game.health:
		var node: Dictionary = game.data.nodes[id]
		var health: float = game.health[id]
		var severity := UI.GREEN if health >= 75 else UI.GOLD if health >= 40 else UI.RED
		var card := UI.column(6)
		var top := UI.row(8)
		top.add_child(UI.glyph("flag", UI.GOLD, 17))
		top.add_child(UI.label(node.name, 20, UI.TEXT, true))
		top.add_child(UI.spacer())
		top.add_child(UI.label("%d%%" % roundi(health), 20, severity, true))
		card.add_child(top)
		card.add_child(UI.bar(health, severity, 5))
		var line := UI.row()
		line.add_child(UI.label(node.unit, 16, UI.MUTED))
		line.add_child(UI.spacer())
		var status := _status(id)
		line.add_child(UI.label(status, 15, UI.MUTED if status == "Supplied" else UI.RED, true))
		line.add_child(UI.glyph("chevron-right", UI.MUTED, 15))
		card.add_child(line)
		var tile := UI.panel(card, UI.RAISED, 11, UI.EDGE)
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.add_theme_stylebox_override("hover", UI.box(Color("f3d8a311"), UI.GOLD))
		hit.tooltip_text = node.description
		hit.pressed.connect(host.pick.bind(id))
		tile.add_child(hit)
		body.add_child(tile)


func detail(body: VBoxContainer, id: String) -> void:
	var node: Dictionary = game.data.nodes[id]
	var back := UI.button("All battlegroups", "arrow-left")
	back.pressed.connect(host.pick.bind(""))
	body.add_child(back)
	if game.battles.has(id):
		Ops.battle(body, game, id, host.issue.bind(id))
	else:
		body.add_child(UI.title("%s    /    %d%%" % [node.name, roundi(game.health[id])], 24))
		body.add_child(UI.label(node.unit, 18, UI.GOLD, true))
		body.add_child(UI.wrap(node.description))
	body.add_child(UI.line())
	body.add_child(UI.label("STOCK   +   INBOUND   /   MIDNIGHT NEED", 14, UI.MUTED, true))
	var needs: Dictionary = game.demand(id)
	var ledger := UI.column(1)
	body.add_child(ledger)
	for item in game.data.cargo:
		if not needs.has(item) and not game.stock[id][item]:
			continue
		var h := UI.row()
		var arriving := _incoming(id, item)
		var stored: int = game.stock[id][item]
		var need: int = needs.get(item, 0)
		var tint := UI.RED if stored + arriving < need else UI.TEXT
		h.add_child(UI.glyph(item, UI.GOLD, 17))
		h.add_child(UI.label(game.data.cargo[item].name, 16))
		h.add_child(UI.spacer())
		h.add_child(UI.label("%d   +   %d    /    %d" % [stored, arriving, need], 16, tint, true))
		ledger.add_child(h)
	body.add_child(UI.line())
	var supply := UI.column(3)
	body.add_child(supply)
	for link in game.data.links:
		if link.b == id:
			var b := UI.button("From %s   •   %dh" % [game.data.nodes[link.a].name, link.hours], link.mode, not link.get("alternate", false))
			b.pressed.connect(host.plan.bind(link.a, link.b))
			supply.add_child(b)


func orders(body: VBoxContainer) -> void:
	var navigation := UI.row(4)
	body.add_child(navigation)
	for i in 3:
		var tab := UI.button(["Daily", "In transit", "Log"][i])
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		tab.set_pressed_no_signal(i == section)
		tab.pressed.connect(_section.bind(i))
		navigation.add_child(tab)
	match section:
		0: _standing(body)
		1: _traffic(body)
		2: _log(body)


func _section(index: int) -> void:
	section = index
	host._change(host.ORDERS)


func _traffic(body: VBoxContainer) -> void:
	body.add_child(UI.title("IN TRANSIT   /   %d" % game.shipments.size(), 21))
	if game.shipments.is_empty():
		body.add_child(UI.wrap("No cargo in transit. Select a city on the map to dispatch a load.", 16, UI.MUTED))
	for trip in game.shipments:
		var v := UI.column()
		var h := UI.row()
		h.add_child(UI.glyph(trip.mode, UI.MODES[trip.mode], 17))
		h.add_child(UI.label(_route_name(trip), 16, UI.TEXT, true))
		h.add_child(UI.spacer())
		h.add_child(UI.label("%dh" % (trip.arrival - game.hour), 16, UI.GOLD))
		v.add_child(h)
		v.add_child(UI.bar(100.0 * (game.hour - trip.start) / (trip.arrival - trip.start), UI.MODES[trip.mode]))
		v.add_child(UI.wrap(_manifest(trip.manifest), 15, UI.MUTED))
		body.add_child(UI.panel(v, UI.RAISED, 9))


func _standing(body: VBoxContainer) -> void:
	body.add_child(UI.title("DAILY ORDERS   /   %d" % game.orders.size(), 21))
	if game.orders.is_empty():
		body.add_child(UI.wrap("Enable Repeat daily in Dispatch for scheduled departures.", 16, UI.MUTED))
	var sorted: Array = game.orders.duplicate()
	sorted.sort_custom(func(a, b):
		if a.reason.is_empty() != b.reason.is_empty():
			return not a.reason.is_empty()
		return a.id < b.id)
	for order in sorted:
		var h := UI.row()
		var v := UI.column(1)
		var route_label := UI.label(_route_name(order), 16, UI.TEXT, true)
		route_label.clip_text = true
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(route_label)
		v.tooltip_text = _route_name(order)
		var reason: String = order.reason
		v.add_child(UI.label(reason if reason else "Next in %dh" % (order.next - game.hour), 15, UI.RED if reason else UI.MUTED))
		h.add_child(v)
		h.add_child(UI.spacer())
		var edit := UI.button("Edit")
		edit.tooltip_text = "Change future loads"
		edit.pressed.connect(host.revise.bind(order))
		h.add_child(edit)
		var cancel := UI.button("", "x")
		cancel.tooltip_text = "Cancel future runs only"
		cancel.pressed.connect(_cancel.bind(order.id))
		h.add_child(cancel)
		body.add_child(h)
		body.add_child(UI.wrap(_manifest(order.manifest), 14, UI.MUTED))
		body.add_child(UI.line())


func _log(body: VBoxContainer) -> void:
	body.add_child(UI.title("SIGNALS LOG", 21))
	for i in range(game.log.size() - 1, -1, -1):
		body.add_child(UI.wrap(game.log[i], 15, UI.MUTED))


func _cancel(id: int) -> void:
	game.cancel_order(id)
	host.refresh()
