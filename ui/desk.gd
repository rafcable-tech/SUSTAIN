## Campaign clock, selection and the fixed controls around the map.
extends Control

signal action(command: String)

const UI = preload("res://ui/kit.gd")
const Theatre = preload("res://map/theatre.gd")
const Sidebar = preload("res://ui/sidebar.gd")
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
	side.selection.connect(map.refresh)
	side.sent.connect(_dispatched)
	side.show_intel.connect(func(): action.emit("intel"))
	middle.add_child(UI.panel(side, UI.PANEL, 0))
	map.picked.connect(side.pick)
	layout.add_child(_footer())
	set_speed(0)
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
	game.tick()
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
	body.add_child(UI.wrap("Expected increases in daily demand. Get extra loads to the front before midnight on each affected day.", 17))
	for event in game.data.events:
		var text := PackedStringArray()
		for id in event.extra:
			text.append("+%d %s" % [event.extra[id], game.data.cargo[id].name])
		var first: int = event.day
		var last: int = first + event.days - 1
		var active: bool = game.hour >= 24 * (first - 1) and game.hour < 24 * last
		var label := "DAYS %02d–%02d     %s   /   %s" % [first, last, game.data.nodes[event.front].name, event.title]
		body.add_child(UI.label(label, 17, UI.RED if active else UI.GOLD, true))
		body.add_child(UI.label("     ".join(text), 17))


func debrief(body: VBoxContainer) -> void:
	var worst := roundi(game.health.values().min())
	var verdict := "Exemplary" if worst >= 98 else "Effective" if worst >= 75 else "Costly"
	body.add_child(UI.title(verdict + " victory" if game.result == "victory" else "A battlegroup collapsed", 24, UI.GOLD))
	body.add_child(UI.label("%d hours on duty   •   %d load points delivered" % [game.hour, game.delivered], 18))
	for id in game.health:
		body.add_child(UI.label("%s    /    %d%% readiness" % [game.data.nodes[id].unit, roundi(game.health[id])], 17))
		body.add_child(UI.bar(game.health[id], UI.GREEN if game.health[id] >= 75 else UI.RED))
	body.add_child(UI.wrap("The weakest sector sets your rating. Finish at 75% for Effective or 98% for Exemplary. Use the intelligence brief to anticipate surges.", 16, UI.MUTED))
