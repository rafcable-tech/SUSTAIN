extends VBoxContainer
## Sidebar for a single leg. Selection changes are separate from hourly refreshes
## so the player can keep drafting an order while time runs.

signal sent
signal destination_changed(id: String)

const UI = preload("res://ui/kit.gd")
const Ops = preload("res://ui/operations.gd")
const Plan = preload("res://ui/load_plan.gd")
const STOCK_WIDTH := 32
const RATE_WIDTH := 27
const NEED_WIDTH := 31
const PICK_WIDTH := 84

var game
var revision := 0
var origin := ""
var destination := ""
var manifest := {}

var _cities: Array[String] = []
var _rows := {}
var _title: Label
var _role: Label
var _symbol: TextureRect
var _picker: OptionButton
var _fleet: Label
var _duration: Label
var _status: Label
var _guidance: Label
var _rate_heading: Label
var _gauge: ProgressBar
var _load: Label
var _daily: Button
var _note: Label
var _confirm: Button
var _reset: Button
var _auto: Button
var _auto_selected := false


func _ready() -> void:
	var margin := MarginContainer.new()
	margin.size_flags_vertical = SIZE_EXPAND_FILL
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 12 if edge in ["left", "right"] else 8)
	add_child(margin)
	var body := UI.column(6)
	margin.add_child(body)
	_build_route(body)
	_build_manifest(body)
	_build_actions(body)


func _build_route(body: VBoxContainer) -> void:
	var header := UI.row(9)
	body.add_child(header)
	_symbol = _icon(22)
	_symbol.modulate = UI.GOLD
	header.add_child(_symbol)
	_title = UI.label("", 23, UI.TEXT, true)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_title.clip_text = true
	header.add_child(_title)
	_role = UI.label("", 14, UI.GOLD, true)
	header.add_child(_role)

	_picker = OptionButton.new()
	_picker.fit_to_longest_item = false
	_picker.focus_mode = Control.FOCUS_NONE
	_picker.custom_minimum_size.y = 36
	_picker.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_picker.item_selected.connect(_choose)
	body.add_child(_picker)
	var trip := UI.row()
	_duration = UI.label("", 15, UI.TEXT)
	_fleet = UI.label("", 15, UI.GREEN, true)
	trip.add_child(_duration)
	trip.add_child(UI.spacer())
	trip.add_child(_fleet)
	body.add_child(trip)
	var summary := UI.row(8)
	_status = UI.label("", 13, UI.GOLD, true)
	_guidance = UI.label("", 15, UI.TEXT)
	_guidance.clip_text = true
	_guidance.size_flags_horizontal = SIZE_EXPAND_FILL
	_guidance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	summary.add_child(_status)
	summary.add_child(_guidance)
	body.add_child(summary)
	body.add_child(UI.line())


func _build_manifest(body: VBoxContainer) -> void:
	var heads := UI.row(2)
	var cargo_label := UI.label("CARGO", 13, UI.MUTED, true)
	cargo_label.size_flags_horizontal = SIZE_EXPAND_FILL
	heads.add_child(cargo_label)
	heads.add_child(_cell(STOCK_WIDTH, "HERE", 13))
	_rate_heading = _cell(RATE_WIDTH, "+/D", 13)
	_rate_heading.mouse_filter = Control.MOUSE_FILTER_PASS
	_rate_heading.tooltip_text = "Daily production at the selected origin."
	heads.add_child(_rate_heading)
	var need_heading := _cell(NEED_WIDTH, "NEED", 13)
	need_heading.mouse_filter = Control.MOUSE_FILTER_PASS
	need_heading.tooltip_text = "Today’s demand along this route, or its assigned share for a feeder."
	heads.add_child(need_heading)
	heads.add_child(_cell(STOCK_WIDTH, "DEST", 13))
	heads.add_child(_cell(PICK_WIDTH, "LOAD", 13))
	body.add_child(heads)
	var table := UI.column(2)
	table.size_flags_vertical = SIZE_EXPAND_FILL
	for item in game.data.cargo:
		_add_row(table, item)
	body.add_child(table)
	body.add_child(UI.line())

	var meter := UI.row(12)
	meter.add_child(UI.label("CAPACITY", 13, UI.MUTED, true))
	_gauge = UI.bar(0, UI.GOLD, 7)
	_gauge.size_flags_horizontal = SIZE_EXPAND_FILL
	_gauge.size_flags_vertical = SIZE_SHRINK_CENTER
	_gauge.add_theme_stylebox_override("background", UI.box(UI.RAISED))
	meter.add_child(_gauge)
	_load = UI.label("", 16, UI.GOLD, true)
	meter.add_child(_load)
	body.add_child(meter)


func _build_actions(body: VBoxContainer) -> void:
	var actions := UI.row(5)
	_daily = UI.button("Repeat daily", "repeat")
	_daily.toggle_mode = true
	_daily.tooltip_text = "Repeat this exact manifest every 24h. If stock or transport is short, wait and retry each hour."
	_daily.toggled.connect(_repeat_changed)
	actions.add_child(_daily)
	actions.add_child(UI.spacer())
	_auto = UI.button("Auto-load")
	_auto.pressed.connect(_fill)
	actions.add_child(_auto)
	_reset = UI.button("Clear")
	_reset.pressed.connect(_clear)
	actions.add_child(_reset)
	body.add_child(actions)
	_note = UI.label("", 14, UI.MUTED)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.clip_text = true
	_note.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(_note)
	_confirm = UI.button("Dispatch", "arrow-right", true)
	_confirm.custom_minimum_size.y = 40
	_confirm.pressed.connect(_dispatch)
	body.add_child(_confirm)


func _cell(width: int, caption := "", font_size := 16) -> Label:
	var label := UI.label(caption, font_size, UI.MUTED, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = width
	label.clip_text = true
	return label


func _icon(width: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(width, width)
	return icon


func _stepper(item: String, delta: int) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.text = "+" if delta > 0 else "−"
	button.tooltip_text = "Shift changes five units. Ctrl changes as many as possible."
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(28, 28)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", UI.box(UI.RAISED))
	button.add_theme_stylebox_override("disabled", UI.box(Color(UI.RAISED, 0.35)))
	button.add_theme_stylebox_override("hover", UI.box(UI.RAISED.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", UI.box(UI.BG, UI.GOLD))
	button.pressed.connect(_adjust.bind(item, delta))
	return button


func _add_row(table: VBoxContainer, item: String) -> void:
	var line := UI.row(2)
	line.size_flags_vertical = SIZE_EXPAND_FILL
	var item_label := UI.row(6)
	item_label.size_flags_horizontal = SIZE_EXPAND_FILL
	item_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item_label.add_child(UI.glyph(item, UI.GOLD, 18))
	line.add_child(item_label)
	var title := UI.label(game.data.cargo[item].name, 14)
	title.clip_text = true
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	item_label.add_child(title)
	var here := _cell(STOCK_WIDTH)
	var rate := _cell(RATE_WIDTH, "", 14)
	var need := _cell(NEED_WIDTH)
	var there := _cell(STOCK_WIDTH)
	line.add_child(here)
	line.add_child(rate)
	line.add_child(need)
	line.add_child(there)
	var picker := UI.row(0)
	picker.size_flags_vertical = SIZE_SHRINK_CENTER
	var minus := _stepper(item, -1)
	var amount := _cell(PICK_WIDTH - 56)
	var plus := _stepper(item, 1)
	picker.add_child(minus)
	picker.add_child(amount)
	picker.add_child(plus)
	line.add_child(picker)
	table.add_child(line)
	_rows[item] = {
		"line": line, "here": here, "rate": rate, "need": need, "there": there,
		"minus": minus, "amount": amount, "plus": plus,
	}


func select(origin_id: String, dest: String = "") -> void:
	if not game.data.nodes.has(origin_id) or game.data.nodes[origin_id].kind == "front":
		return
	var same_origin := origin_id == origin
	if not same_origin:
		origin = origin_id
		var location: Dictionary = game.data.nodes[origin]
		_symbol.texture = UI.icon(location.kind)
		_title.text = location.name
		_title.get_parent().tooltip_text = location.description
		_role.text = location.kind.to_upper()
		_picker.clear()
		_cities.clear()
		for link in game.data.links:
			if link.a != origin:
				continue
			_picker.add_icon_item(UI.icon(link.mode), _caption(link))
			_picker.set_item_tooltip(_cities.size(), _destination_tip(link.b))
			_cities.append(link.b)
	if _cities.is_empty():
		return
	if same_origin and (dest.is_empty() or dest == destination):
		refresh()
		destination_changed.emit(destination)
		return
	var index := maxi(0, _cities.find(dest))
	_picker.select(index)
	_choose(index)


func _caption(link: Dictionary) -> String:
	var target: Dictionary = game.data.nodes[link.b]
	var name_text: String = target.name
	if target.kind == "front":
		name_text = "%s  /  %s" % [Ops.callsign(target), target.name]
	return "%s    ·    %s  %dh" % [name_text, game.data.modes[link.mode].name, link.hours]


func _destination_tip(id: String) -> String:
	var target: Dictionary = game.data.nodes[id]
	if target.has("track"):
		return "%s at %s. Deliveries follow the battlegroup as it moves." % [target.unit, target.name]
	return target.description


func revise(order: Dictionary) -> void:
	select(order.a, order.b)
	revision = order.id
	_auto_selected = false
	manifest = order.manifest.duplicate()
	_daily.set_pressed_no_signal(true)
	_daily.disabled = true
	_picker.disabled = true
	refresh()


func stop_editing() -> void:
	if revision:
		revision = 0
		_daily.disabled = false
		_picker.disabled = false
		_daily.set_pressed_no_signal(false)
		_clear()


func _choose(index: int) -> void:
	destination = _cities[index]
	_picker.tooltip_text = _destination_tip(destination)
	_daily.set_pressed_no_signal(false)
	_clear()
	destination_changed.emit(destination)


func _clear() -> void:
	_auto_selected = false
	manifest.clear()
	refresh()


func _adjust(item: String, delta: int) -> void:
	_auto_selected = false
	var step := 5 if Input.is_key_pressed(KEY_SHIFT) else 1
	if Input.is_key_pressed(KEY_CTRL):
		step = int(_gauge.max_value)
	var count := int(manifest.get(item, 0))
	var free := int(_gauge.max_value) - int(game.weight(manifest))
	var limit := count + floori(free / float(game.data.cargo[item].weight))
	if not _daily.button_pressed and delta > 0:
		limit = mini(limit, int(game.stock[origin][item]))
	var adjusted := clampi(count + step * delta, 0, limit)
	if adjusted == 0:
		manifest.erase(item)
	else:
		manifest[item] = adjusted
	refresh()


func prepare_daily() -> void:
	_daily.set_pressed_no_signal(true)
	_fill()


func _repeat_changed(_enabled: bool) -> void:
	if _auto_selected:
		_fill()
	else:
		refresh()


func _fill() -> void:
	manifest = Plan.suggest(game, origin, destination, _daily.button_pressed)
	_auto_selected = not manifest.is_empty()
	refresh()
	if manifest.is_empty():
		_message("No suitable stock here. Try a daily order.", UI.GOLD)


func _message(caption: String, tint: Color) -> void:
	_note.text = caption
	_note.tooltip_text = caption
	_note.add_theme_color_override("font_color", tint)


func _dispatch() -> void:
	var error: String = game.dispatch(origin, destination, manifest.duplicate(), _daily.button_pressed, revision)
	if not error.is_empty():
		_message(error, UI.RED)
		return
	stop_editing()
	_daily.set_pressed_no_signal(false)
	_clear()
	sent.emit()


func refresh() -> void:
	if destination.is_empty():
		return
	var link: Dictionary = game.link(origin, destination)
	var ready := int(game.available(link.mode))
	var capacity := int(game.data.modes[link.mode].capacity)
	var used := int(game.weight(manifest))
	var daily := _daily.button_pressed
	_daily.icon = UI.icon("check" if daily else "repeat")
	_gauge.max_value = capacity
	_gauge.value = used
	_load.text = "%d / %d" % [used, capacity]
	var demand := Plan.route_demand(game, link)
	var shortage := _refresh_rows(capacity - used, daily, demand)
	_refresh_journey(link, ready, shortage)
	_refresh_guidance(link, demand)
	if daily:
		_auto.tooltip_text = "Pack the baseline daily load. Send extra supplies for offensives."
	else:
		_auto.tooltip_text = "Prioritise shortages, including inbound loads due before the first midnight after arrival."
	_reset.disabled = manifest.is_empty()
	_confirm.text = "Schedule daily order" if daily else "Dispatch now"
	_confirm.disabled = used == 0 or (not daily and (shortage or ready == 0))
	var closed: int = game.closed_hours(link)
	if closed:
		_confirm.disabled = used == 0 or not daily
		_message("Closed for %dh. Daily orders will wait." % closed, UI.RED)
		if revision:
			_confirm.text = "Update daily order"
	elif revision:
		_confirm.text = "Update daily order"
		_message("Changes apply to future departures only.", UI.GOLD)
	elif shortage:
		_message("Order will wait for stock." if daily else "Insufficient stock. Adjust the load.", UI.GOLD)
	elif ready == 0:
		var wait_hours := int(game.next_free(link.mode)) - int(game.hour)
		_message("Transport free in %dh. Daily orders can wait." % wait_hours, UI.GOLD)
	elif daily:
		_message("This load repeats every 24h until cancelled.", UI.MUTED)
	else:
		_message("Shift for 5 units   ·   Ctrl for maximum", UI.MUTED)


# Refresh the entire picker. Another battlegroup can advance while this draft is open.
func _refresh_journey(link: Dictionary, ready: int, shortage: bool) -> void:
	for i in _cities.size():
		var city := _cities[i]
		var caption := _caption(game.link(origin, city))
		if _picker.get_item_text(i) != caption:
			_picker.set_item_text(i, caption)
			_picker.set_item_tooltip(i, _destination_tip(city))
	_picker.tooltip_text = _destination_tip(destination)
	var earliest := int(game.hour) if ready else int(game.next_free(link.mode))
	if revision:
		for order in game.orders:
			if order.id == revision:
				earliest = maxi(earliest, order.next)
				break
	var eta := maxi(earliest, game.hour + game.closed_hours(link)) + int(link.hours)
	var time_text := "ETA  D%d  %02d:00" % [1 + floori(eta / 24.0), eta % 24]
	if shortage:
		time_text = "Awaiting stock"
	_duration.text = "%s   ·   %dh round trip" % [time_text, link.hours * 2]
	_duration.get_parent().tooltip_text = "Earliest arrival at the current position. Each trip ties up a vehicle until it returns."
	_fleet.text = "%d / %d free" % [ready, game.data.modes[link.mode].count]
	_fleet.add_theme_color_override("font_color", UI.GREEN if ready else UI.RED)


func _refresh_guidance(link: Dictionary, demand: Dictionary) -> void:
	var target: Dictionary = game.data.nodes[destination]
	var tint := UI.MUTED
	if target.kind == "front":
		_status.text = "HOLDING"
		if game.battles.has(destination):
			_status.text = Ops.posture(game, destination).get_slice("  ·  ", 0).to_upper()
		var midnight := (floori(game.hour / 24.0) + 1) * 24
		var due := Plan.incoming(game, destination, midnight)
		var shortfall := {}
		for item in demand:
			var have := int(game.stock[destination][item]) + int(due.get(item, 0))
			shortfall[item] = maxi(0, demand[item] - have)
		var gap := int(game.weight(shortfall))
		var report := "%d pts short by 00:00" % gap if gap else "Supplied for today"
		tint = UI.RED if gap else UI.GREEN
		_guidance.get_parent().tooltip_text = "Today's demand less stock and inbound loads due by midnight."
		# Preview the effect only for an immediately dispatchable load.
		if gap > 0 and not revision and game.hour + link.hours <= midnight and game.available(link.mode):
			var projected := _projected_gap(shortfall)
			if projected < gap:
				report = "Gap %d → %d pts" % [gap, projected]
				tint = UI.GOLD if projected else UI.GREEN
				_guidance.get_parent().tooltip_text += " The arrow shows the effect of dispatching this load."
		_guidance.text = "%d%% ready   ·   %s" % [roundi(game.health[destination]), report]
	else:
		_status.text = "FEEDER" if link.has("manifest") else "TRANSFER"
		var inbound := int(game.weight(Plan.incoming(game, destination)))
		_guidance.text = "%d pts/day   ·   %d inbound" % [game.weight(demand), inbound]
		_guidance.get_parent().tooltip_text = "Daily load needed on this route and the total already heading to this destination."
	_guidance.add_theme_color_override("font_color", tint)


func _projected_gap(shortfall: Dictionary) -> int:
	var remaining := shortfall.duplicate()
	for item in manifest:
		if manifest[item] > game.stock[origin][item]:
			return game.weight(shortfall)
		remaining[item] = maxi(0, remaining.get(item, 0) - manifest[item])
	return game.weight(remaining)


func _refresh_rows(free: int, daily: bool, demand: Dictionary) -> bool:
	var production: Dictionary = game.data.nodes[origin].production
	var inbound := Plan.incoming(game, destination)
	var totals := Plan.totals(game)
	var shortage := false
	_rate_heading.visible = not production.is_empty()
	for item in _rows:
		var row: Dictionary = _rows[item]
		var cargo: Dictionary = game.data.cargo[item]
		var count := int(manifest.get(item, 0))
		var local := int(game.stock[origin][item])
		var there := int(game.stock[destination][item])
		var make := int(production.get(item, 0))
		var need := int(demand.get(item, 0))
		var shortfall := count > local
		shortage = shortage or shortfall
		row.here.text = str(local)
		row.here.add_theme_color_override("font_color", UI.RED if shortfall else UI.TEXT if local else UI.MUTED)
		row.rate.visible = _rate_heading.visible
		row.rate.text = "+%d" % make if make else "–"
		row.rate.add_theme_color_override("font_color", UI.GREEN if make else UI.MUTED)
		row.need.text = str(need) if need else "–"
		var extra: bool = game.battles.has(destination) and need > game.data.nodes[destination].demand.get(item, 0)
		row.need.add_theme_color_override("font_color", UI.GOLD if extra else UI.MUTED)
		row.there.text = str(there)
		row.there.add_theme_color_override("font_color", UI.RED if need > there else UI.TEXT)
		row.amount.text = str(count)
		row.amount.add_theme_color_override("font_color", UI.GOLD if count else UI.MUTED)
		row.minus.disabled = count == 0
		row.plus.disabled = free < cargo.weight or (count >= local and not daily)
		row.line.tooltip_text = "\n".join([
			"%s   ·   Load cost %d" % [cargo.name, cargo.weight],
			cargo.description,
			"%s holds %d and produces %d per day." % [game.data.nodes[origin].name, local, make],
			"%s holds %d with %d inbound." % [game.data.nodes[destination].name, there, inbound.get(item, 0)],
			"This route needs %d per day." % need,
			"Total in storage and in transit across all routes   %d" % totals.get(item, 0),
		])
	return shortage
