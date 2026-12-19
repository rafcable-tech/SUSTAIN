## Campaign clock, selection and the fixed controls around the map.
extends Control

signal action(command: String)

const UI = preload("res://ui/kit.gd")
const Theatre = preload("res://map/theatre.gd")
const Sidebar = preload("res://ui/sidebar.gd")
const Ops = preload("res://ui/operations.gd")
const Storage = preload("res://ui/storage.gd")
const SPEEDS = [0, 1, 4, 12]

var game
var radio
var map := Theatre.new()
var side := Sidebar.new()
var blocked := false
var pause_on_surge := true
var speed := 0
var _last_speed := 1
var _elapsed := 0.0
var _message_time := 0.0
var _date: Label
var _time: Label
var _ticker: Label
var _forecast: Button
var _fleet := {}
var _speed_buttons := []
var _loads: Label


func _ready() -> void:
	var layout := UI.column(0)
	add_child(layout)
	UI.full(layout)
	layout.add_child(_header())
	var middle := UI.row(0)
	middle.size_flags_vertical = SIZE_EXPAND_FILL
	layout.add_child(middle)
	map.game = game
	map.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.add_child(map)
	_map_tools()
	side.game = game
	side.custom_minimum_size.x = 338
	side.selection.connect(_selection)
	side.command.connect(_command)
	side.sent.connect(_dispatched)
	side.show_intel.connect(func(): action.emit("intel"))
	middle.add_child(UI.panel(side, UI.PANEL, 0))
	map.picked.connect(side.pick)
	layout.add_child(_footer())
	set_speed(0)
	_refresh()


func _selection(id: String, destination: String) -> void:
	if game.data.nodes.get(id, {}).get("detail", false) and not map.points.has(id):
		map.britain()
	elif game.battles.has(id) and (not map.points.has(id) or not Rect2(Vector2.ZERO, map.size).has_point(map.points[id])):
		map.east()
	map.refresh(id, destination)


func _command(id: String) -> void:
	var node: Dictionary = game.data.nodes[id]
	var fight: Dictionary = game.battles[id]
	if fight.attacking:
		game.halt(id)
		notice(Ops.callsign(node) + " halted. Today's extra stores remain committed.")
	else:
		var reason: String = game.offensive(id)
		if reason:
			notice(reason)
			return
		notice("%s attacks %s. Check the increased midnight demand." % [Ops.callsign(node), node.track[fight.stage + 1].name])
	radio.sound()
	_refresh()


func _header() -> Control:
	var h := UI.row(14)
	var flag := TextureRect.new()
	flag.texture = preload("res://assets/union.svg")
	flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flag.custom_minimum_size.x = 53
	h.add_child(flag)
	var title := UI.column(0)
	title.add_child(UI.title(game.data.title.to_upper(), 22))
	title.add_child(UI.label("BRITISH EXPEDITIONARY FORCE", 13, UI.MUTED, true))
	h.add_child(title)
	h.add_child(UI.spacer())
	for mode in game.data.modes:
		var pair := UI.row(8)
		pair.add_child(UI.glyph(mode, UI.MODES[mode], 24))
		var v := UI.column(0)
		v.add_child(UI.label(game.data.modes[mode].name.to_upper(), 13, UI.MUTED, true))
		_fleet[mode] = UI.label("", 19, UI.TEXT, true)
		v.add_child(_fleet[mode])
		pair.add_child(v)
		pair.custom_minimum_size.x = 82
		h.add_child(pair)
	h.add_child(UI.spacer())
	var calendar := UI.column(0)
	_date = UI.label("", 14, UI.GOLD, true)
	_time = UI.label("", 17, UI.TEXT, true)
	calendar.add_child(_date)
	calendar.add_child(_time)
	calendar.custom_minimum_size.x = 111
	h.add_child(calendar)
	var controls := UI.row(3)
	for index in SPEEDS.size():
		var b := UI.button(["", "", "4×", "12×"][index], ["pause", "play", "", ""][index])
		b.custom_minimum_size = Vector2(43, 38)
		b.tooltip_text = ["Pause  [Space]", "Run one hour per second  [1]", "Four hours per second  [2]", "Twelve hours per second  [3]"][index]
		b.toggle_mode = true
		b.pressed.connect(set_speed.bind(index))
		controls.add_child(b)
		_speed_buttons.append(b)
	h.add_child(controls)
	h.add_child(UI.spacer())
	h.add_child(_action_button("book-open", "Field manual  [F1]", "guide"))
	h.add_child(_action_button("menu", "Campaign menu  [Esc]", "pause"))
	var panel := UI.panel(h, UI.BG, 10)
	panel.custom_minimum_size.y = 70
	return panel


func _action_button(icon: String, tip: String, command: String) -> Button:
	var b := UI.button("", icon)
	b.custom_minimum_size = Vector2(40, 38)
	b.tooltip_text = tip
	b.pressed.connect(func(): action.emit(command))
	return b


func _map_tools() -> void:
	_forecast = UI.button("Intelligence", "radio")
	_forecast.add_theme_stylebox_override("normal", UI.box(Color("10191bef"), UI.EDGE, 11))
	_forecast.add_theme_color_override("icon_normal_color", UI.GOLD)
	_forecast.tooltip_text = "View the intelligence brief and future demand"
	_forecast.pressed.connect(func(): action.emit("intel"))
	map.add_child(_forecast)
	_forecast.position = Vector2(16, 16)
	var zoom := UI.row(3)
	map.add_child(zoom)
	zoom.anchor_top = 1
	zoom.anchor_bottom = 1
	zoom.offset_left = 16
	zoom.offset_top = -55
	zoom.offset_bottom = -16
	for item in [["minus", "Zoom out", map.zoom_by.bind(.8)], ["plus", "Zoom in", map.zoom_by.bind(1.25)], ["crosshair", "Fit network  [Home]", map.fit]]:
		var b := UI.button("", item[0])
		b.tooltip_text = item[1]
		b.custom_minimum_size.x = 39
		b.pressed.connect(item[2])
		zoom.add_child(b)
	if not game.battles.is_empty():
		for item in [["Britain", "factory", map.britain, "British producers and export terminals  [B]"], ["Front", "front", map.east, "Battlegroups and objectives  [F]"]]:
			var b := UI.button(item[0], item[1])
			b.tooltip_text = item[3]
			b.pressed.connect(item[2])
			zoom.add_child(b)


func _footer() -> Control:
	var h := UI.row(12)
	h.add_child(UI.glyph("clock", UI.MUTED, 17))
	_ticker = UI.label("", 16)
	_ticker.size_flags_horizontal = SIZE_EXPAND_FILL
	_ticker.clip_text = true
	h.add_child(_ticker)
	for mode in game.data.modes:
		h.add_child(UI.glyph(mode, UI.MODES[mode], 18))
		h.add_child(UI.label(game.data.modes[mode].name, 15, UI.MODES[mode]))
	var gap := Control.new()
	gap.custom_minimum_size.x = 24
	h.add_child(gap)
	h.add_child(UI.glyph("package-check", UI.GREEN, 18))
	_loads = UI.label("", 15, UI.TEXT, true)
	_loads.custom_minimum_size.x = 175
	h.add_child(_loads)
	var p := UI.panel(h, UI.BG, 7)
	p.custom_minimum_size.y = 36
	return p


func toggle_clock() -> void:
	set_speed(_last_speed if speed == 0 else 0)


func set_speed(index: int) -> void:
	speed = index
	if speed:
		_last_speed = speed
	for i in _speed_buttons.size():
		_speed_buttons[i].set_pressed_no_signal(i == speed)
	_update_clock()


func _update_clock() -> void:
	_date.text = "DAY %02d / %02d" % [mini(game.hour / 24 + 1, game.data.days), game.data.days]
	_time.text = "%02d:00" % (game.hour % 24) if speed else "%02d:00  •  PAUSED" % (game.hour % 24)


func _process(delta: float) -> void:
	if blocked or game.result or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	if _message_time > 0:
		_message_time -= delta
		if _message_time <= 0:
			_show_latest()
	_elapsed += delta * SPEEDS[speed]
	if speed and _elapsed >= 1.0:
		_elapsed -= 1.0
		advance()


func advance() -> void:
	var positions := {}
	var attacking := {}
	for id in game.battles:
		positions[id] = game.battles[id].stage
		attacking[id] = game.battles[id].attacking
	game.tick()
	var alerts := PackedStringArray()
	var danger := false
	for id in game.battles:
		var battle: Dictionary = game.battles[id]
		var node: Dictionary = game.data.nodes[id]
		if positions[id] != battle.stage:
			var advance_won: bool = positions[id] < battle.stage
			var verb := "captured" if advance_won else "fell back to"
			danger = danger or not advance_won
			alerts.append("%s %s %s" % [Ops.callsign(node), verb, node.name])
		elif attacking[id] and not battle.attacking:
			danger = true
			alerts.append(Ops.callsign(node) + " regrouping at " + node.name)
	if not alerts.is_empty():
		notice("   •   ".join(alerts))
		radio.sound(danger)
	_refresh()
	if game.result:
		set_speed(0)
		radio.sound(game.result == "defeat")
		action.emit("result")
	elif game.hour % 24 == 0:
		if not Storage.save(game, Storage.AUTO):
			notice("Autosave failed. Open the campaign menu to try a manual save.")
		for event in game.data.events:
			if game.hour == (event.day - 1) * 24:
				notice("New demand • " + game.forecast())
				radio.sound(true)
				if pause_on_surge:
					set_speed(0)
					action.emit("surge")


func notice(message: String) -> void:
	_message_time = 4.0
	_ticker.text = message
	_ticker.add_theme_color_override("font_color", UI.GOLD)


func _dispatched(a: String, b: String) -> void:
	radio.sound()
	notice("Order issued     %s → %s     •     Track departures in Orders" % [game.data.nodes[a].name, game.data.nodes[b].name])
	_refresh()


func _show_latest() -> void:
	_ticker.text = game.log.back()
	_ticker.add_theme_color_override("font_color", UI.TEXT)


func _refresh() -> void:
	_update_clock()
	_forecast.text = "  " + game.forecast() + "   ›"
	_loads.text = "%d LOAD POINTS DELIVERED" % game.delivered
	if _message_time <= 0:
		_show_latest()
	for mode in _fleet:
		var definition: Dictionary = game.data.modes[mode]
		_fleet[mode].text = "%d / %d" % [game.available(mode), definition.count]
		_fleet[mode].get_parent().get_parent().tooltip_text = "%s available / total   •   %d returning\nCapacity %d load points" % [definition.name, game.returning(mode), definition.capacity]
	side.refresh()
	map.refresh(side.selected, side.target)


func intel(body: VBoxContainer) -> void:
	if not game.battles.is_empty():
		body.add_child(UI.label("SECURE BY DAY %d     /     %s" % [game.data.days, Ops.objectives(game)], 18, UI.GOLD, true))
		for id in game.battles:
			var node: Dictionary = game.data.nodes[id]
			var path := PackedStringArray()
			for point in node.track:
				path.append(point.name)
			body.add_child(UI.wrap("%s    •    %s" % [Ops.callsign(node), " → ".join(path)], 16))
		body.add_child(UI.line())
	body.add_child(UI.wrap("Extra daily demand by battlegroup. Depart early enough for loads to arrive by midnight.", 17))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 302
	var list := UI.column(7)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(list)
	body.add_child(scroll)
	var today: int = game.hour / 24 + 1
	for event in game.data.events:
		var first: int = event.day
		var last: int = first + event.days - 1
		if last < today:
			continue
		var text := PackedStringArray()
		for id in event.extra:
			text.append("+%d %s" % [event.extra[id], game.data.cargo[id].name])
		var group := Ops.callsign(game.data.nodes[event.front])
		var label := "DAYS %02d–%02d     %s   /   %s" % [first, last, group, event.title]
		for disruption in game.data.get("disruptions", []):
			var end_hour: int = (disruption.day - 1) * 24 + disruption.hours
			if first == disruption.day and game.hour < end_hour:
				list.add_child(UI.label("DAY %02d    %s   /   %dh" % [first, disruption.title, disruption.hours], 17, UI.RED, true))
				list.add_child(UI.wrap(disruption.message, 16))
		list.add_child(UI.label(label, 17, UI.RED if today >= first else UI.GOLD, true))
		list.add_child(UI.wrap("     ".join(text), 16))
		list.add_child(UI.line())
	if not list.get_child_count():
		list.add_child(UI.label("No further demand surges expected.", 17))


func debrief(body: VBoxContainer) -> void:
	if not game.battles.is_empty():
		_operation_result(body)
		return
	var worst := roundi(game.health.values().min())
	var verdict := "Exemplary" if worst >= 98 else "Effective" if worst >= 75 else "Costly"
	body.add_child(UI.title(verdict + " victory" if game.result == "victory" else "A battlegroup collapsed", 24, UI.GOLD))
	body.add_child(UI.label("%d hours on duty   •   %d load points delivered" % [game.hour, game.delivered], 18))
	for id in game.health:
		body.add_child(UI.label("%s    /    %d%% readiness" % [game.data.nodes[id].unit, roundi(game.health[id])], 17))
		body.add_child(UI.bar(game.health[id], UI.GREEN if game.health[id] >= 75 else UI.RED))
	body.add_child(UI.wrap("The weakest sector sets your rating. Finish at 75% for Effective or 98% for Exemplary. Use the intelligence brief to anticipate surges.", 16, UI.MUTED))


func _operation_result(body: VBoxContainer) -> void:
	var outcome := "All objectives secured"
	if game.result != "victory":
		outcome = "Time expired" if game.hour >= game.data.days * 24 else "A sector collapsed"
	body.add_child(UI.title(outcome, 25, UI.GOLD))
	body.add_child(UI.label("%d hours    •    %d load points delivered" % [game.hour, game.delivered], 17))
	for id in game.battles:
		var node: Dictionary = game.data.nodes[id]
		var battle: Dictionary = game.battles[id]
		var goal: String = node.track.back().name
		var line := UI.row()
		line.add_child(UI.label("%s   /   %s" % [Ops.callsign(node), node.name], 18, UI.TEXT, true))
		line.add_child(UI.spacer())
		line.add_child(UI.label("%d of %d   •   %s" % [battle.stage, node.track.size() - 1, goal], 16, UI.GOLD))
		body.add_child(line)
		body.add_child(UI.bar(100.0 * battle.stage / (node.track.size() - 1), UI.GREEN))
	if game.result == "defeat":
		body.add_child(UI.wrap("All three objectives must be held together. Stockpile the extra supplies for each offensive and keep the longer return journeys in mind.", 16, UI.MUTED))
