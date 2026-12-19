extends RefCounted
## Rebuild paths only when projection changes. In-flight tokens animate on an
## independent canvas so the atlas and station labels can stay cached.

const MODES = preload("res://ui/kit.gd").MODES
const TYPES := {
	"base": Color("f2d99f"), "factory": Color("f2d99f"), "port": Color("94dcf3"),
	"airbase": Color("e1c2ff"), "depot": Color("f2ead1"), "front": Color("ff9276")
}
const INK := Color("122028")
const GOLD := Color("ffc55d")
const PAPER := Color("fff4dc")
const SHADOW := Color("0c161ad9")
const MAX_TRAVEL_TIME := .85

var view
var via: Dictionary
var paths: Dictionary = {}
var clusters := {}
var moving := {}
var visible_links: Array = []
var token_ranges := {}
var traffic := Control.new()
var animation: Tween
var last_hour := 0
var last_tick := 0
var phase := 0.0


func setup(map_control: Control) -> void:
	view = map_control
	via = JSON.parse_string(FileAccess.get_file_as_string("res://data/routes.json"))
	traffic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	traffic.draw.connect(_draw_traffic)
	view.add_child(traffic)
	last_hour = view.game.hour


# Preserve access to neighbouring stations when two markers would cover
# one another. Taper callout offsets to zero as the viewer zooms in.
func space_markers() -> void:
	var weight := 1.0 - smoothstep(21, 42, view.scale_x)
	var offsets := {
		"bristol": Vector2(-7, 1), "brize": Vector2(11, -24),
		"portsmouth": Vector2(-2, 6), "dover": Vector2(3, 1)
	}
	for id in offsets:
		if view.points.has(id):
			view.points[id] += offsets[id] * weight
	if view.points.has("cardiff"):
		view.points.cardiff.x = minf(view.points.cardiff.x, view.points.bristol.x - 40)


func project() -> void:
	visible_links.clear()
	paths.clear()
	token_ranges.clear()
	var frame := Rect2(Vector2.ZERO, view.size).grow(40)
	for link in view.game.data.links:
		if not view.points.has(link.a) or not view.points.has(link.b):
			continue
		var key: String = link.a + ":" + link.b
		var route := Curve2D.new()
		var line := PackedVector2Array([view.points[link.a]])
		for knot in via.get(key, []):
			line.append(view.project(knot[0], knot[1]))
		if link.mode == "road" and view.battles.positions.has(link.b):
			var front: Dictionary = view.game.data.nodes[link.b]
			for stop in front.track:
				if stop.lon >= view.battles.positions[link.b].x - .02:
					break
				line.append(view.project(stop.lon, stop.lat))
		line.append(view.points[link.b])
		var bounds := Rect2(line[0], Vector2.ZERO)
		for knot in line:
			bounds = bounds.expand(knot)
		if not frame.intersects(bounds.grow(maxf(bounds.size.x, bounds.size.y) * .12)):
			continue
		visible_links.append(link)
		for i in line.size():
			var delta := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) / 6
			route.add_point(line[i], -delta, delta)
		paths[key] = route
		token_ranges[route] = _token_range(route, link)
	traffic.queue_redraw()
	_layout_sites()


# Trim in-flight token paths around the source and destination. A departing
# train should never cover the name plate of the station it just left.
func _token_range(route: Curve2D, link: Dictionary) -> Vector2:
	var length := route.get_baked_length()
	var buffer := minf(28, length * .34)
	var limits := Vector2(buffer, length - buffer)
	if view.detail >= .8:
		var origin := _name_rect(link.a).grow(12)
		var target := _name_rect(link.b).grow(12)
		while limits.x < length * .47 and origin.has_point(route.sample_baked(limits.x)):
			limits.x += 3
		while limits.y > length * .53 and target.has_point(route.sample_baked(limits.y)):
			limits.y -= 3
	return limits


func cluster_at(point: Vector2) -> String:
	for hub in clusters:
		if clusters[hub].has_point(point):
			return hub
	return ""


func _layout_sites() -> void:
	view.regions.clear()
	clusters.clear()
	for id in view.points:
		var pos: Vector2 = view.points[id]
		if view.detail < .52:
			view.regions[id] = Rect2(pos - Vector2.ONE * 9, Vector2.ONE * 18)
			continue
		if not view.expanded and id in view.feeders:
			var anchor := Vector2(32, -13) if id == "bristol" else Vector2(35, 32)
			clusters[id] = Rect2((pos - anchor).round(), Vector2(27, 19))
		var site: Dictionary = view.game.data.nodes[id]
		var side := 19 if site.kind == "front" else 16
		var region := Rect2(pos - Vector2.ONE * side, Vector2.ONE * side * 2)
		if view.detail >= .8:
			region = region.merge(_name_rect(id))
		view.regions[id] = region


func _name_rect(id: String) -> Rect2:
	var site: Dictionary = view.game.data.nodes[id]
	var font: Font = view.bold
	var label: String = site.get("short_name", site.name)
	var length := ceilf(font.get_string_size(label, 0, -1, 15).x) + 14
	var pos: Vector2 = view.points[id]
	var top := 17 if site.kind == "front" else 15
	var offset := Vector2(-length / 2, top)
	if not view.feeders.is_empty():
		if id == "brize" or id == "newcastle":
			offset = Vector2(16, -12)
		if id == "cardiff" or id == "carlisle" or (id == "bristol" and not view.expanded):
			offset = Vector2(-length - 16, -10)
		if id == "brize" and not view.expanded:
			offset = Vector2(-length - 16, -14)
		if id == "dover" and not view.expanded:
			offset = Vector2(-length / 2 + 16, 16)
		if id == "hull" and not view.expanded:
			offset = Vector2(-length / 2, -37)
		if id == "birmingham":
			offset = Vector2(-length / 2, -37)
		if id == "plock" and view.scale_x < 29:
			offset.x -= 11
	return Rect2((pos + offset).round(), Vector2(length, 21))


func draw_routes() -> void:
	if view.detail < .25:
		return
	var focus := []
	for link in visible_links:
		var kind: String = view.game.data.nodes[link.a].kind
		var optional: bool = not view.expanded and not view.feeders.is_empty() and link.get("alternate", false)
		if (kind == "airbase" or optional) and link.a not in [view.selection, view.hover]:
			if not moving.has(link.a + ":" + link.b) and not view.game.closed_hours(link):
				continue
		if link.a == view.selection or link.a == view.hover:
			focus.append(link)
		else:
			_draw_link(link, false)
	for link in focus:
		_draw_link(link, true)


func _draw_link(link: Dictionary, focus: bool) -> void:
	var route: Curve2D = paths[link.a + ":" + link.b]
	var mode: String = link.mode
	var show_time: bool = focus and (
		link.b == view.hover or (link.a == view.selection and link.b == view.destination)
	)
	var line := route.get_baked_points()
	var length := route.get_baked_length()
	var tint: Color = MODES[mode] if view.game.closed_hours(link) == 0 else Color("ff6f60")
	var width := 2.4 if focus else 1.8
	if not focus:
		if view.selection != "":
			tint.a = .67
		elif link.get("alternate", false):
			tint.a = .83
	if view.detail < .52:
		view.draw_polyline(line, tint, 1, true)
		return
	if show_time:
		view.draw_polyline(line, Color(GOLD, .65), 9, true)
	if mode == "road" or mode == "rail":
		view.draw_polyline(line, SHADOW, width + 3, true)
		view.draw_polyline(line, tint, width, true)
		if mode == "rail":
			var ties := PackedVector2Array()
			for d in range(18, int(length) - 16, 8):
				var at := route.sample_baked_with_rotation(d)
				ties.append(at.origin + at.y * 2.5)
				ties.append(at.origin - at.y * 2.5)
			if not ties.is_empty():
				view.draw_multiline(ties, tint, 1.4, true)
	else:
		var dashes := PackedVector2Array()
		var dash := 10 if mode == "sea" else 4
		for d in range(0, int(length), dash + 5):
			dashes.append(route.sample_baked(d))
			dashes.append(route.sample_baked(d + dash))
		view.draw_multiline(dashes, SHADOW, width + 2.5, true)
		view.draw_multiline(dashes, tint, width, true)
	if length > 62:
		var at := route.sample_baked_with_rotation(length * .56)
		var tip := at.origin + at.x * 5
		var tail := at.origin - at.x * 4
		var arrow := PackedVector2Array([tail - at.y * 4, tip, tail + at.y * 4])
		view.draw_polyline(arrow, INK, 5, true)
		view.draw_polyline(arrow, tint, 2.2, true)
		if show_time:
			var p := (at.origin + at.y * 16).round()
			view.draw_rect(Rect2(p - Vector2(16, 9), Vector2(32, 18)), INK)
			view.draw_string(view.bold, p + Vector2(-16, 5), "%dh" % link.hours, 1, 32, 14, GOLD)


func draw_sites() -> void:
	var frame := Rect2(Vector2.ZERO, view.size)
	for id in view.points:
		if frame.intersects(view.regions[id]):
			_draw_site(id)
	for hub in clusters:
		var rect: Rect2 = clusters[hub]
		view.draw_rect(rect.grow(2), INK)
		view.draw_rect(rect, GOLD if view.hover == hub else Color("e4cb8d"))
		view.draw_string(view.bold, rect.position + Vector2(0, 15),
			"+%d" % view.feeders[hub], 1, rect.size.x, 14, INK)


func _draw_site(id: String) -> void:
	var pos: Vector2 = view.points[id].round()
	var site: Dictionary = view.game.data.nodes[id]
	var selected: bool = id == view.selection
	var hover: bool = id == view.hover
	var target: bool = id == view.destination
	var kind: String = site.kind
	var tint: Color = TYPES[kind]
	if selected or target:
		tint = GOLD
	elif hover:
		tint = Color.WHITE
	if view.detail < .52:
		view.draw_circle(pos, 5, INK, true, -1, true)
		view.draw_circle(pos, 3, tint, true, -1, true)
		return
	if hover or selected or target:
		view.draw_circle(pos, 23, Color(tint, .22), true, -1, true)
		for index in 4:
			var angle := index * PI / 2
			view.draw_arc(pos, 22, angle - .51, angle + .51, 18, tint, 2, true)
	if kind == "front":
		_draw_unit(pos, site.get("symbol", "infantry"), tint, view.game.health[id])
		if not shortfall(id).is_empty():
			var badge := pos + Vector2(17, -12)
			view.draw_circle(badge, 9, INK, true, -1, true)
			view.draw_circle(badge, 7, Color("d84b34"), true, -1, true)
			view.draw_string(view.bold, badge + Vector2(-7, 5), "!", 1, 14, 15, PAPER)
	else:
		view.draw_circle(pos + Vector2(1, 2), 16, SHADOW, true, -1, true)
		view.draw_circle(pos, 16, INK, true, -1, true)
		view.draw_circle(pos, 14, tint, false, 1.6, true)
		view.draw_texture_rect(view.icons[kind], Rect2(pos - Vector2.ONE * 9, Vector2.ONE * 18), false, tint)
	if view.detail >= .8 or selected or hover:
		var box := _name_rect(id)
		view.draw_rect(box.grow(1), SHADOW)
		view.draw_rect(box, GOLD if selected else INK)
		if target or hover:
			view.draw_rect(box, tint, false, 1)
		view.draw_string(view.bold, box.position + Vector2(0, 16), site.get("short_name", site.name), 1, box.size.x, 15, INK if selected else PAPER)


func _draw_unit(pos: Vector2, symbol: String, tint: Color, health: float) -> void:
	var frame := Rect2(pos - Vector2(17, 12), Vector2(34, 22))
	view.draw_rect(frame.grow(3), INK)
	view.draw_rect(frame, tint, false, 2)
	if symbol == "armour":
		view.draw_set_transform(pos - Vector2.DOWN, 0, Vector2(1.8, 1))
		view.draw_arc(Vector2.ZERO, 6, 0, TAU, 24, tint, 1.5, true)
		view.draw_set_transform(Vector2.ZERO)
	else:
		view.draw_line(frame.position + Vector2(0, frame.size.y), frame.position + Vector2(frame.size.x, 0), tint, 2, true)
		if symbol == "infantry":
			view.draw_line(frame.position, frame.end, tint, 2, true)
	var meter := Rect2(pos + Vector2(-17, 12), Vector2(34, 3))
	view.draw_rect(meter.grow(2), INK)
	meter.size.x *= clampf(health / 100, 0, 1)
	view.draw_rect(meter, Color("a5d397") if health > 65 else GOLD if health > 35 else Color("f35b4f"))


func update_traffic() -> void:
	moving.clear()
	for shipment in view.game.shipments:
		moving[shipment.a + ":" + shipment.b] = true
	if view.game.hour != last_hour:
		last_hour = view.game.hour
		if animation and animation.is_valid():
			animation.kill()
		var now := Time.get_ticks_msec()
		var duration := clampf((now - last_tick) * .001, .04, MAX_TRAVEL_TIME)
		last_tick = now
		if not view.game.shipments.is_empty() and view.is_inside_tree():
			animation = view.create_tween()
			animation.tween_method(_animate, maxf(phase - 1, -1.5), 0.0, duration)
		else:
			phase = 0
	traffic.queue_redraw()


func _animate(offset: float) -> void:
	phase = offset
	traffic.queue_redraw()


func shortfall(id: String) -> PackedStringArray:
	var due: int = last_hour + 24 - last_hour % 24
	var stock: Dictionary = view.game.stock[id].duplicate()
	for shipment in view.game.shipments:
		if shipment.b == id and shipment.arrival <= due:
			for item in shipment.manifest:
				stock[item] += shipment.manifest[item]
	var missing := PackedStringArray()
	var demand: Dictionary = view.game.demand(id)
	for item in demand:
		var need: int = demand[item] - stock[item]
		if need > 0:
			missing.append("%d × %s" % [need, view.game.data.cargo[item].name])
	return missing


func _token_position(route: Curve2D, shipment: Dictionary) -> Vector2:
	var elapsed: float = last_hour + phase - shipment.start
	var progress: float = elapsed / (shipment.arrival - shipment.start)
	var limits: Vector2 = token_ranges[route]
	return route.sample_baked(lerpf(limits.x, limits.y, clampf(progress, 0, 1)))


func traffic_tip(point: Vector2) -> String:
	if view.detail < .52:
		return ""
	var lines := PackedStringArray()
	for shipment in view.game.shipments:
		var route: Curve2D = paths.get(shipment.a + ":" + shipment.b)
		if not route or point.distance_squared_to(_token_position(route, shipment)) > 144:
			continue
		lines.append("%s → %s  •  %dh left" % [
			view.game.data.nodes[shipment.a].name, view.game.data.nodes[shipment.b].name,
			shipment.arrival - last_hour
		])
		for item in shipment.manifest:
			lines.append("%d × %s" % [shipment.manifest[item], view.game.data.cargo[item].name])
	return "\n".join(lines)


func _draw_traffic() -> void:
	if view.detail < .52:
		return
	for shipment in view.game.shipments:
		var route: Curve2D = paths.get(shipment.a + ":" + shipment.b)
		if not route:
			continue
		var p := _token_position(route, shipment)
		var tint: Color = MODES[shipment.mode]
		traffic.draw_circle(p, 12, INK, true, -1, true)
		traffic.draw_circle(p, 10, tint, true, -1, true)
		traffic.draw_texture_rect(view.icons[shipment.mode], Rect2(p - Vector2.ONE * 8, Vector2.ONE * 16), false, INK)
