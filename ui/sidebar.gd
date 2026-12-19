extends VBoxContainer

signal selection(origin: String, dest: String)
signal sent(a: String, b: String)
signal show_intel
signal command(id: String)

const UI = preload("res://ui/kit.gd")
const Dispatch = preload("res://ui/dispatch.gd")
const Reports = preload("res://ui/reports.gd")

enum { FRONTS, DISPATCH, ORDERS }
var game
var selected := ""
var target := ""
var page := FRONTS
var dispatch := Dispatch.new()
var reports := Reports.new()
var tabs := []
var _scroll := ScrollContainer.new()
var _body := UI.column(7)


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	var nav := UI.row(2)
	add_child(nav)
	for i in 3:
		var tab := UI.button(["Fronts", "Dispatch", "Orders"][i], ["front", "package-check", "list-checks"][i])
		tab.custom_minimum_size.y = 45
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.toggle_mode = true
		tab.pressed.connect(_change.bind(i))
		nav.add_child(tab)
		tabs.append(tab)
	dispatch.game = game
	dispatch.sent.connect(_on_sent)
	dispatch.destination_changed.connect(_destination)
	dispatch.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(dispatch)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(_scroll)
	var content := UI.panel(_body, UI.PANEL, 14)
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(content)
	reports.game = game
	reports.host = self
	_change(FRONTS)


func pick(id: String) -> void:
	if id.is_empty():
		_change(FRONTS)
	elif page == DISPATCH and not game.link(selected, id).is_empty():
		plan(selected, id)
	elif game.health.has(id):
		_change(FRONTS, id)
	else:
		plan(id)


func plan(origin: String, dest := "", daily := false) -> void:
	dispatch.stop_editing()
	dispatch.select(origin, dest)
	if daily:
		dispatch.prepare_daily()
	_change(DISPATCH)


func revise(order: Dictionary) -> void:
	dispatch.revise(order)
	_change(DISPATCH)


func _destination(id: String) -> void:
	selected = dispatch.origin
	target = id
	selection.emit(selected, target)


func _on_sent() -> void:
	var a := selected
	var b := target
	_change(FRONTS)
	sent.emit(a, b)


func _change(index: int, front := "") -> void:
	page = index
	if page == DISPATCH:
		if dispatch.origin.is_empty():
			var route := reports.recommend()
			if route.is_empty():
				route = game.data.links[0]
			dispatch.select(route.a, route.b)
		selected = dispatch.origin
		target = dispatch.destination
	else:
		dispatch.stop_editing()
		selected = front
		target = ""
	dispatch.visible = page == DISPATCH
	_scroll.visible = not dispatch.visible
	_scroll.scroll_vertical = 0
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == page)
	selection.emit(selected, target)
	refresh()


func refresh() -> void:
	if page == DISPATCH:
		dispatch.refresh()
		return
	UI.clear(_body)
	_body.add_theme_constant_override("separation", 4 if selected else 7)
	if page == ORDERS:
		reports.orders(_body)
	elif selected:
		reports.detail(_body, selected)
	else:
		reports.overview(_body)


func issue(id: String) -> void:
	command.emit(id)
