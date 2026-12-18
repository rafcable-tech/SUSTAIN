extends RefCounted
## Geographic underlay and map marginalia. Two aligned equirectangular plates
## let us retain regional detail without loading a huge global texture.

const EUROPE = preload("res://assets/atlas/europe.jpg")
const WORLD = preload("res://assets/atlas/world.jpg")
const IVORY := Color("f2ebd8")
const INK := Color("121f23")

var view
var places: Array
var fronts: Array


func setup(map_control: Control) -> void:
	view = map_control
	places = JSON.parse_string(FileAccess.get_file_as_string("res://data/places.json"))
	for id in view.game.data.nodes:
		if view.game.data.nodes[id].kind == "front":
			fronts.append(id)
	fronts.sort_custom(func(a, b): return view.game.data.nodes[a].lat > view.game.data.nodes[b].lat)


func draw_ground() -> void:
	var frame := Rect2(Vector2.ZERO, view.size)
	var europe := Rect2(view.project(-14, 62), Vector2.ZERO).expand(view.project(36, 43))
	if not europe.encloses(frame):
		var global := Rect2(view.project(-180, 90), Vector2.ZERO).expand(view.project(180, -90))
		view.draw_rect(frame, INK)
		view.draw_texture_rect(WORLD, global, false)
	if europe.intersects(frame) and view.detail > .25:
		var opacity := smoothstep(.25, .52, view.detail)
		view.draw_texture_rect(EUROPE, europe, false, Color(Color.WHITE, opacity))
		view.draw_rect(europe, Color(IVORY, opacity * .45), false, 1)
	_draw_places(frame)
	if view.detail > .36 and fronts.size() > 1:
		_draw_front()


func _draw_places(frame: Rect2) -> void:
	var font: Font = view.bold
	for place in places:
		var world: bool = absf(place[1] - 11) > 30 or place[2] < 40
		if not world and view.detail < .55:
			continue
		var p: Vector2 = view.project(place[1], place[2])
		if not frame.grow(90).has_point(p):
			continue
		var sea: bool = place.size() >= 6 and place[5]
		var angle := deg_to_rad(place[4]) if place.size() > 4 else 0.0
		var factor := clampf(pow(view.detail, .55), .76, 1.8) if not world else 1.0
		var height := roundi(place[3] * factor)
		var labels := String(place[0]).to_upper().split("\n")
		var shade := Color("151f1fcf") if not sea else Color("c9e1dfae")
		var baseline := height * .36 - (labels.size() - 1) * (height + 2) * .5
		view.draw_set_transform(p, angle)
		for row in labels:
			var label := " ".join(Array(row.split("")))
			var length := font.get_string_size(label, 0, -1, height).x
			var origin := Vector2(-length * .5, baseline).round()
			var box := Rect2(p + origin - Vector2(0, height), Vector2(length, height))
			if frame.encloses(box):
				if not sea:
					view.draw_string(font, origin + Vector2.DOWN, label, 0, -1, height, Color(IVORY, .23))
				view.draw_string(font, origin, label, 0, -1, height, shade)
			baseline += height + 2
		view.draw_set_transform(Vector2.ZERO)


func _draw_front() -> void:
	# A stylised sector boundary, drawn only behind the eastern units.
	var line := PackedVector2Array()
	for i in range(fronts.size() - 1):
		var a: Vector2 = view.points[fronts[i]]
		var b: Vector2 = view.points[fronts[i + 1]]
		# Each sector gives ground as its readiness falls.
		a.x += (view.game.health[fronts[i]] - 90.0) * view.scale_x * .016
		b.x += (view.game.health[fronts[i + 1]] - 90.0) * view.scale_x * .016
		if i == 0:
			a.y -= view.scale_y * .78
		if i == fronts.size() - 2:
			b.y += view.scale_y * .78
		for j in 21:
			var point := a.lerp(b, j / 21.0)
			point.x += view.scale_x * (1.45 + sin(j * .77) * .12 + cos(j * 2.1) * .06)
			line.append(point)
	var edge := PackedVector2Array()
	for p in line:
		edge.append(p + Vector2(view.scale_x * .64, 0))
	var strip := line.duplicate()
	edge.reverse()
	strip.append_array(edge)
	view.draw_colored_polygon(strip, Color("bf4e3e56"))
	for i in range(2, line.size()):
		view.draw_line(line[i], line[i - 2] + Vector2(view.scale_x * .64, 0), Color("f67a5ba8"), 1, true)
	view.draw_polyline(line, Color("5d241bdf"), 5, true)
	view.draw_polyline(line, Color("ff8968"), 2.5, true)


func draw_margins() -> void:
	# Local horizontal scale varies with latitude.
	var per_km: float = view.scale_x / (111.32 * cos(deg_to_rad(view.centre.y)))
	var km := 1
	if per_km > 110:
		return
	for step in [2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000]:
		if per_km * step > 106:
			break
		km = step
	var width := roundf(per_km * km)
	var base: Vector2 = view.size - Vector2(width + 22, 20)
	var label := "%d km" % km
	var font: Font = view.bold
	view.draw_string_outline(font, base - Vector2(0, 7), label, 2, width, 12, 3, Color(INK, .75))
	view.draw_string(font, base - Vector2(0, 7), label, 2, width, 12, IVORY)
	view.draw_rect(Rect2(base - Vector2.ONE, Vector2(width + 2, 6)), INK)
	for index in [0, 2]:
		view.draw_rect(Rect2(base + Vector2(width * index / 4, 0), Vector2(width / 4, 4)), IVORY)
	_draw_compass(Vector2(view.size.x - 42, 58))


func _draw_compass(p: Vector2) -> void:
	view.draw_circle(p, 16, Color(INK, .38))
	view.draw_arc(p, 16, 0, TAU, 48, Color(IVORY, .7), 1, true)
	for i in 4:
		var direction := Vector2.UP.rotated(i * PI / 2)
		var wing := direction.orthogonal() * 4
		var tip := p + direction * (24 if i == 0 else 20)
		view.draw_colored_polygon(PackedVector2Array([p, p + wing, tip]), Color(IVORY, .92))
		view.draw_colored_polygon(PackedVector2Array([p, p - wing, tip]), Color(INK, .9))
	view.draw_circle(p, 2, IVORY)
	view.draw_string_outline(view.bold, p - Vector2(10, 26), "N", 1, 20, 14, 3, Color(INK, .8))
	view.draw_string(view.bold, p - Vector2(10, 26), "N", 1, 20, 14, IVORY)
