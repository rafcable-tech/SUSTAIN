extends Control
## The atlas uses geographic coordinates (east, north) and screen-space
## symbols. Zoom changes the scale of the geography, never the hit targets.

signal picked(id: String)

const Kit = preload("res://ui/kit.gd")
const Atlas = preload("res://map/atlas.gd")
const Network = preload("res://map/network.gd")

var game
var selection := ""
var destination := ""
var hover := ""
var points: Dictionary = {}
var regions: Dictionary = {}
var icons: Dictionary = {}
var bold: Font = Kit.BOLD

var centre := Vector2.ZERO
var scale_x := 0.0
var scale_y := 0.0
var home_scale := 1.0
var min_scale := 1.0
var detail := 1.0
var atlas := Atlas.new()
var network := Network.new()

var _holding := false
var _dragging := false
var _press := Vector2.ZERO
var _press_centre := Vector2.ZERO
var _press_id := ""
var _at_home := true


func _ready() -> void:
	clip_contents = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_STOP
	for kind in ["factory", "base", "port", "depot"] + game.data.modes.keys():
		icons[kind] = Kit.icon(kind)
	atlas.setup(self)
	network.setup(self)
	mouse_exited.connect(func(): _set_hover(""))
	visibility_changed.connect(_cancel_interaction)
	get_window().focus_exited.connect(_cancel_interaction)
	resized.connect(_resize)
	fit()


func _resize() -> void:
	if _at_home:
		fit()
	else:
		_set_scale(scale_x)
		_update_view()


func _coord(node: Dictionary) -> Vector2:
	return Vector2(node.lon, node.lat)


func fit() -> void:
	var bounds := Rect2()
	var first := true
	for node in game.data.nodes.values():
		var pos := _coord(node)
		if first:
			bounds = Rect2(pos, Vector2.ZERO)
			first = false
		else:
			bounds = bounds.expand(pos)
	if size.x < 2 or size.y < 2:
		return
	# Centre the bases and units but keep long air arcs visible on wide displays.
	centre = bounds.get_center()
	var radius := bounds.size * .5
	for route in network.via.values():
		for knot in route:
			radius = radius.max((Vector2(knot[0], knot[1]) - centre).abs())
	home_scale = minf(
		maxf(size.x - 152.0, size.x * .76) / maxf(radius.x * 2, 1),
		maxf(size.y - 68.0, size.y * .76) / maxf(radius.y * 2 * 1.625, 1)
	)
	_at_home = true
	_set_scale(home_scale)
	_update_view()


func _set_scale(value: float) -> void:
	min_scale = minf(size.x / 360, size.y / 180)
	scale_x = clampf(value, min_scale, home_scale * 6)
	detail = scale_x / home_scale
	# World overview is a plate carrée. Higher scales correct aspect at 52° N.
	scale_y = scale_x * lerpf(1.0, 1.625, smoothstep(min_scale, home_scale * .65, scale_x))


func project(lon: float, lat: float) -> Vector2:
	return size * .5 + Vector2((lon - centre.x) * scale_x, (centre.y - lat) * scale_y)


func unproject(pixel: Vector2) -> Vector2:
	return centre + (pixel - size * .5) / Vector2(scale_x, -scale_y)


func _update_view() -> void:
	_set_hover("")
	var limit := Vector2(180, 90) - size * .5 / Vector2(scale_x, scale_y)
	limit = limit.max(Vector2.ZERO)
	centre = centre.clamp(-limit, limit)
	for id in game.data.nodes:
		var node: Dictionary = game.data.nodes[id]
		points[id] = project(node.lon, node.lat)
	network.project()
	queue_redraw()


func zoom_by(factor: float) -> void:
	_zoom(factor, size * .5)


func _zoom(factor: float, pivot: Vector2) -> void:
	_at_home = false
	var pinned := unproject(pivot)
	_set_scale(scale_x * factor)
	centre += pinned - unproject(pivot)
	_update_view()


func locate(id: String) -> void:
	if not game.data.nodes.has(id):
		return
	_at_home = false
	centre = _coord(game.data.nodes[id])
	_set_scale(maxf(scale_x, home_scale * 1.35))
	_update_view()


func refresh(selected: String, target: String) -> void:
	selection = selected
	destination = target
	network.update_traffic()
	queue_redraw()


func _pick(pixel: Vector2) -> String:
	var best := ""
	var distance := INF
	for id in regions:
		var label_visible: bool = detail >= .52 and detail < .8 and (id == hover or id == selection)
		if regions[id].has_point(pixel) or (label_visible and network._name_rect(id).has_point(pixel)):
			var d := pixel.distance_squared_to(points[id])
			if d < distance:
				best = id
				distance = d
	return best


func _cancel_interaction() -> void:
	_holding = false
	_dragging = false
	_set_hover("")


func _set_hover(id: String) -> void:
	if id != hover:
		hover = id
		queue_redraw()
	mouse_default_cursor_shape = (
		CURSOR_DRAG if _dragging else CURSOR_POINTING_HAND if hover != "" else CURSOR_ARROW
	)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed and not _holding:
				_zoom(1.22 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.22, event.position)
				_set_hover(_pick(event.position))
		elif event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			if event.pressed:
				_holding = true
				_press = event.position
				_press_centre = centre
				_press_id = _pick(event.position)
			else:
				if _holding and not _dragging and event.button_index == MOUSE_BUTTON_LEFT:
					if _press_id != "" and detail < .52:
						locate(_press_id)
					elif _press_id == _pick(event.position):
						picked.emit(_press_id)
				_dragging = false
				_holding = false
				_set_hover(_pick(event.position))
	elif event is InputEventMouseMotion:
		if _holding and (_dragging or _press.distance_squared_to(event.position) > 16):
			_dragging = true
			_at_home = false
			centre = _press_centre - (event.position - _press) / Vector2(scale_x, -scale_y)
			_update_view()
		_set_hover("" if _dragging else _pick(event.position))
	elif event is InputEventMagnifyGesture:
		_zoom(event.factor, event.position)


func _draw() -> void:
	if not is_node_ready() or scale_x <= 0:
		return
	atlas.draw_ground()
	network.draw_routes()
	network.draw_sites()
	atlas.draw_margins()


func _get_tooltip(at_position: Vector2) -> String:
	if _dragging:
		return ""
	var id := _pick(at_position)
	if id.is_empty():
		return network.traffic_tip(at_position)
	var node: Dictionary = game.data.nodes[id]
	if detail < .52:
		return "Zoom to " + node.name
	var lines := PackedStringArray()
	if node.kind == "front":
		lines.append("%s     %d%%" % [node.unit, roundi(game.health[id])])
		var gaps := network.shortfall(id)
		if gaps.is_empty():
			lines.append("Supplied for the next assessment")
		else:
			lines.append("Due by midnight")
			lines.append_array(gaps)
	else:
		lines.append("%s  •  %s" % [node.name, node.kind.capitalize()])
		lines.append("%d load points in stock" % game.weight(game.stock[id]))
	var route: Dictionary = game.link(selection, id)
	if not route.is_empty():
		lines.append("%s from %s  •  %dh" % [
			game.data.modes[route.mode].name, game.data.nodes[selection].name, route.hours
		])
	return "\n".join(lines)
