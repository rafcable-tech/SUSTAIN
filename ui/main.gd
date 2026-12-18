extends Control

const UI = preload("res://ui/kit.gd")
const Game = preload("res://sim/game.gd")
const Menu = preload("res://ui/menu.gd")
const Desk = preload("res://ui/desk.gd")
const Storage = preload("res://ui/storage.gd")
const Radio = preload("res://ui/signals.gd")

var radio := Radio.new()
var preferences := ConfigFile.new()
var desk
var screen: Control
var overlay: Control
var dialog: VBoxContainer
var previous_dialog := ""
var current_dialog := ""


func _ready() -> void:
	theme = UI.theme()
	get_window().min_size = Vector2i(1024, 576)
	get_tree().auto_accept_quit = false
	add_child(radio)
	preferences.load(Storage.SETTINGS)
	_apply_settings()
	_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if desk and desk.game.result.is_empty():
			if not Storage.save(desk.game, Storage.AUTO):
				_error("Could not save before quitting. Check available disk space.")
				return
		get_tree().quit()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if overlay:
			_back()
		elif desk:
			_action("pause")
		get_viewport().set_input_as_handled()
	elif not overlay and desk:
		match event.keycode:
			KEY_SPACE:
				desk.toggle_clock()
			KEY_1, KEY_2, KEY_3:
				desk.set_speed(event.keycode - KEY_1 + 1)
			KEY_HOME:
				desk.map.fit()
			KEY_F5, KEY_S:
				if event.keycode == KEY_S and not event.ctrl_pressed:
					return
				_manual_save()
			KEY_F1:
				_action("guide")
			_:
				return
		get_viewport().set_input_as_handled()


func _switch(next: Control) -> void:
	_close()
	if screen:
		remove_child(screen)
		screen.queue_free()
	screen = next
	screen.action.connect(_action)
	add_child(screen)
	UI.full(screen)


func _menu() -> void:
	desk = null
	_switch(Menu.new())


func _play(path := "") -> void:
	var game = Game.new()
	if path and not Storage.load_into(game, path):
		_error("This file is damaged or belongs to another campaign version. Try the other save slot.")
		return
	desk = Desk.new()
	desk.game = game
	desk.radio = radio
	desk.pause_on_surge = preferences.get_value("game", "surge", true)
	_switch(desk)
	if game.result:
		_action("result")


func _manual_save() -> void:
	if Storage.save(desk.game, Storage.MANUAL):
		_close()
		desk.notice("Campaign saved to the manual slot.")
		radio.sound()
	else:
		_error("Save failed. Check that the user data folder is writable.")


func _action(command: String) -> void:
	match command:
		"continue":
			_play(Storage.last_save())
		"new":
			_play()
		"quit":
			get_tree().quit()
		"resume":
			_close()
		"save":
			_manual_save()
		"menu":
			if desk.game.result or Storage.save(desk.game, Storage.AUTO):
				_menu()
			else:
				_error("The game could not write an autosave. Your campaign is still open.")
		"pause":
			_open("Campaign paused", command)
			_option("Resume campaign", "play", _close, true)
			_option("Save campaign", "save", _manual_save)
			_option("Load campaign", "folder-open", _action.bind("load"))
			_option("Field manual", "book-open", _action.bind("guide"))
			_option("Settings", "settings", _action.bind("settings"))
			_option("Save and return to menu", "menu", _action.bind("menu"))
		"load":
			_open("Load campaign", command)
			for path in [Storage.MANUAL, Storage.AUTO]:
				var label := "Manual save" if path == Storage.MANUAL else "Autosave"
				var temp = Game.new()
				var valid := Storage.load_into(temp, path)
				if valid:
					label += "     •     Day %02d     %02d:00" % [temp.hour / 24 + 1, temp.hour % 24]
				else:
					label += "     •     Unavailable"
				_option(label, "folder-open", _play.bind(path)).disabled = not valid
			if desk:
				dialog.add_child(UI.wrap("Loading replaces the current session. Unsaved progress will be lost.", 16, UI.GOLD))
		"settings":
			_settings()
		"guide":
			_guide()
		"surge":
			_surge()
		"intel":
			_open("Intelligence brief", command, 580)
			desk.intel(dialog)
		"result":
			_open("Operation complete" if desk.game.result == "victory" else "Line broken", command, 510)
			desk.debrief(dialog)
			_option("New campaign", "refresh-cw", _play, true)
			_option("Return to menu", "menu", _menu)


func _error(message: String) -> void:
	_open("Storage error", "error")
	dialog.add_child(UI.wrap(message))
	_option("Back", "arrow-left", _back, true)


func _back() -> void:
	if current_dialog == "result":
		return
	var command := previous_dialog
	_close()
	if command:
		_action(command)


func _close() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
	if desk:
		desk.blocked = false
	current_dialog = ""
	previous_dialog = ""


func _open(caption: String, command: String, width := 390) -> void:
	var origin := current_dialog
	_close()
	if origin == "pause":
		previous_dialog = origin
	current_dialog = command
	if desk:
		desk.blocked = true
	overlay = ColorRect.new()
	overlay.color = Color("060d10b8")
	add_child(overlay)
	UI.full(overlay)
	var center := CenterContainer.new()
	overlay.add_child(center)
	UI.full(center)
	dialog = UI.column(12)
	dialog.custom_minimum_size.x = width
	center.add_child(UI.panel(dialog, UI.PANEL, 24, UI.EDGE))
	var head := UI.row()
	head.add_child(UI.title(caption.to_upper(), 28))
	head.add_child(UI.spacer())
	if command != "result":
		var x := UI.button("", "x")
		x.pressed.connect(_back)
		head.add_child(x)
	dialog.add_child(head)
	dialog.add_child(UI.line())


func _option(caption: String, icon: String, fn: Callable, primary := false) -> Button:
	var b := UI.button(caption, icon, primary)
	b.custom_minimum_size.y = 40
	b.pressed.connect(fn)
	dialog.add_child(b)
	return b


func _settings() -> void:
	_open("Settings", "settings")
	for entry in [["fullscreen", "Full screen", false], ["battery", "Limit to 30 FPS", true], ["surge", "Pause for new demand surges", true]]:
		var check := CheckBox.new()
		check.text = entry[1]
		check.button_pressed = preferences.get_value("game", entry[0], entry[2])
		check.toggled.connect(_preference.bind(entry[0]))
		dialog.add_child(check)
	dialog.add_child(UI.label("Radio volume", 17, UI.GOLD, true))
	var volume := HSlider.new()
	volume.value = preferences.get_value("game", "volume", 65)
	volume.value_changed.connect(_preference.bind("volume"))
	volume.drag_ended.connect(func(_changed): radio.sound())
	dialog.add_child(volume)
	_option("Done", "check", _back, true)


func _preference(value, key: String) -> void:
	preferences.set_value("game", key, value)
	_apply_settings()
	if preferences.save(Storage.SETTINGS) != OK:
		_error("Settings could not be saved.")


func _apply_settings() -> void:
	if desk:
		desk.pause_on_surge = preferences.get_value("game", "surge", true)
	Engine.max_fps = 30 if preferences.get_value("game", "battery", true) else 60
	var mode := DisplayServer.window_get_mode()
	var full: bool = preferences.get_value("game", "fullscreen", false)
	if full != (mode == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	var level := float(preferences.get_value("game", "volume", 65))
	radio.volume_db = linear_to_db(maxf(level * .01, .00001))


func _guide() -> void:
	_open("Field manual", "guide", 590)
	for entry in [
		["01    HOLD THE LINE", "Keep all three battlegroups above zero readiness for 14 days. Fronts consume supplies at midnight. Shortages damage readiness, while a fully supplied day repairs it."],
		["02    YOUR FIRST CONVOY", "Select the suggested route in Fronts. Review the daily load and confirm. Start with the last mile in Poland, then work back through rail depots and ports to Britain. Every leg needs its own order."],
		["03    BUILD THE CHAIN", "Click a city to open Dispatch. Choose a destination and use + or − to pack cargo, or Auto-load for a suggested mix. Repeat daily retries each hour if a vehicle or stock is missing. Cancel future runs in Orders."],
		["04    WATCH THE CLOCK", "Britain produces at midnight. Vehicles stay busy until they return. Check the intelligence brief for demand surges. Send extra supplies early to earn an exemplary result."],
		["05    CONTROLS", "Drag to pan  •  Wheel to zoom  •  Home to fit  •  Space to pause or run\n1–3 for speed  •  Ctrl+S to save  •  F1 for help  •  Esc for campaign menu"]
	]:
		dialog.add_child(UI.label(entry[0], 16, UI.GOLD, true))
		dialog.add_child(UI.wrap(entry[1], 17))
	_option("Understood", "check", _back, true)


func _surge() -> void:
	var game = desk.game
	for event in game.data.events:
		if (event.day - 1) * 24 != game.hour:
			continue
		var front: String = event.front
		var node: Dictionary = game.data.nodes[front]
		_open("Front report   /   Day %02d" % event.day, "surge", 490)
		dialog.add_child(UI.title("%s   •   %s" % [node.name, event.title], 22, UI.GOLD))
		dialog.add_child(UI.wrap("%s requests extra supplies for the next %d days. Check what is already in transit before sending another convoy." % [node.unit.split(" • ")[0], event.days], 17))
		for item in event.extra:
			var line := UI.row()
			line.add_child(UI.glyph(item))
			line.add_child(UI.label(game.data.cargo[item].name, 18))
			line.add_child(UI.spacer())
			line.add_child(UI.label("+%d per day" % event.extra[item], 18, UI.GOLD, true))
			dialog.add_child(line)
		dialog.add_child(UI.line())
		_option("Review " + node.name + " supplies", "front", _inspect.bind(front), true)
		_option("Stay on map", "map", _close)
		return


func _inspect(front: String) -> void:
	_close()
	desk.side._change(desk.side.FRONTS, front)
	desk.map.fit()
