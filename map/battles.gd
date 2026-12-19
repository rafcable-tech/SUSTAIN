extends RefCounted
## Movement is visual only. The simulation has already committed the new
## position, transit times and strength by the time a counter starts moving.

const GOLD := Color("ffd77e")
const INK := Color("142228")
const PAPER := Color("fff9e4")
const GREEN := Color("8ee9a1")
const RED := Color("ff917a")

var view
var positions := {}
var objectives := {}
var bubbles := {}
var pins := {}
var transition: Tween
var _from := {}
var _to := {}


func setup(map_control: Control) -> void:
	view = map_control
	for id in view.atlas.fronts:
		var node: Dictionary = view.game.data.nodes[id]
		if node.has("track"):
			positions[id] = Vector2(node.lon, node.lat)
	_to = positions.duplicate()


func refresh() -> void:
	var changed := false
	for id in positions:
		var node: Dictionary = view.game.data.nodes[id]
		var dest := Vector2(node.lon, node.lat)
		if dest != _to[id]:
			_to[id] = dest
			changed = true
	if changed:
		if transition and transition.is_valid():
			transition.kill()
		_from = positions.duplicate()
		transition = view.create_tween()
		transition.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		transition.tween_method(_travel, 0.0, 1.0, .95)


func _travel(t: float) -> void:
	for id in positions:
		positions[id] = _from[id].lerp(_to[id], t)
	view._update_view(false)


func layout() -> void:
	bubbles.clear()
	objectives.clear()
	pins.clear()
	if view.detail < .68:
		return
	# At theatre scale opposing axes can converge in fewer pixels than the
	# counter labels need. Offset only those callouts that actually collide.
	for i in view.atlas.fronts.size() - 1:
		var north: String = view.atlas.fronts[i]
		var south: String = view.atlas.fronts[i + 1]
		if not positions.has(north):
			continue
		var delta: Vector2 = view.points[south] - view.points[north]
		if absf(delta.x) < 93 and absf(delta.y) < 61:
			var spread := (61 - delta.y) * .5
			view.points[north].y -= spread
			view.points[south].y += spread
	var occupied: Array[Rect2] = []
	for id in positions:
		bubbles[id] = view.points[id] + Vector2(43, 0)
		occupied.append(Rect2(view.points[id] - Vector2(35, 20), Vector2(103, 60)))
	for id in positions:
		var node: Dictionary = view.game.data.nodes[id]
		var end: Dictionary = node.track.back()
		if view.game.battles[id].stage == node.track.size() - 1:
			continue
		var target: Vector2 = view.project(end.lon, end.lat)
		pins[id] = target
		var label := Rect2(target - Vector2(32, 19), Vector2(64, 45))
		# Move a label to the nearer clear space, preserving the geographic pin.
		var above := label
		var below := label
		for j in occupied.size():
			for rect in occupied:
				if above.intersects(rect.grow(2)):
					above.position.y = rect.position.y - above.size.y - 3
				if below.intersects(rect.grow(2)):
					below.position.y = rect.end.y + 3
		label = above if label.position.y - above.position.y < below.position.y - label.position.y else below
		objectives[id] = label.position + Vector2(32, 19)
		occupied.append(label)


func pick(point: Vector2) -> String:
	for id in bubbles:
		if bubbles[id].distance_squared_to(point) < 20 * 20:
			return id
	for id in objectives:
		if Rect2(objectives[id] - Vector2(32, 19), Vector2(64, 45)).has_point(point):
			return id
	return ""


func report(id: String) -> String:
	var battle: Dictionary = view.game.battles[id]
	var track: Array = view.game.data.nodes[id].track
	var status := "Offensive" if battle.attacking else "Defending"
	var next := mini(track.size() - 1, battle.stage + 1)
	var direction := "towards %s" % track[next].name
	if battle.progress < 0:
		direction = "towards retreat"
	elif battle.stage == track.size() - 1:
		direction = "at the objective"
	return "%s  •  %d%% advantage\n%d%% %s" % [
		status, roundi(battle.advantage), abs(roundi(battle.progress)), direction
	]


func draw_axes() -> void:
	for id in objectives:
		var p: Vector2 = view.points[id]
		var node: Dictionary = view.game.data.nodes[id]
		var battle: Dictionary = view.game.battles[id]
		var active: bool = battle.attacking or id in [view.hover, view.selection]
		var tint := Color(GOLD, .88 if active else .55)
		for i in range(battle.stage + 1, node.track.size()):
			var objective: Dictionary = node.track[i]
			var q: Vector2 = view.project(objective.lon, objective.lat)
			view.draw_dashed_line(p, q, Color(INK, .7), 3, 6, true, true)
			view.draw_dashed_line(p, q, tint, 1.6, 6, true, true)
			if i < node.track.size() - 1:
				view.draw_circle(q, 3.5, INK, true, -1, true)
				view.draw_circle(q, 2, tint, true, -1, true)
				if active and i == battle.stage + 1 and view.scale_x > 32:
					var offset := 11.0
					if q.distance_to(bubbles[id]) < 46 or q.distance_to(view.points[id]) < 55:
						offset = -45.0
					_caption(q, objective.name, offset, tint)
			p = q


func _caption(p: Vector2, label: String, offset: float, tint: Color) -> void:
	var length := ceilf(view.bold.get_string_size(label, 0, -1, 14).x) + 12
	var base := (p + Vector2(-length / 2, offset)).round()
	view.draw_rect(Rect2(base, Vector2(length, 19)), Color(INK, .94))
	view.draw_string(view.bold, base + Vector2(0, 14), label, 1, length, 14, tint)


func draw_objectives() -> void:
	for id in objectives:
		var p: Vector2 = objectives[id].round()
		if p.distance_to(pins[id]) > 2:
			view.draw_line(p, pins[id], Color(GOLD, .7), 1.3, true)
			view.draw_circle(pins[id], 3, GOLD, true, -1, true)
		var tip := p - Vector2(0, 19)
		var target: Dictionary = view.game.data.nodes[id].track.back()
		var tint := PAPER if id == view.hover else GOLD
		view.draw_circle(p, 4, INK, true, -1, true)
		view.draw_line(p, tip, INK, 5, true)
		view.draw_line(p, tip, tint, 2, true)
		var flag := PackedVector2Array([tip, tip + Vector2(19, 0), tip + Vector2(14, 6),
				tip + Vector2(19, 12), tip + Vector2(0, 12), tip])
		view.draw_polyline(flag, INK, 3, true)
		view.draw_colored_polygon(flag.slice(0, -1), tint)
		_caption(p, target.name.to_upper(), 6, tint)


func draw_bubbles() -> void:
	for id in bubbles:
		var p: Vector2 = bubbles[id].round()
		var battle: Dictionary = view.game.battles[id]
		var edge := roundi(battle.advantage)
		var direction := signi(edge - 50)
		var colour := GREEN if direction > 0 else RED if direction < 0 else GOLD
		var base := Color("175838") if direction > 0 else Color("943c30") if direction < 0 else Color("79572b")
		var progress: float = battle.progress
		view.draw_circle(p, 19, INK, true, -1, true)
		view.draw_circle(p, 14, base, true, -1, true)
		view.draw_circle(p, 14, colour, false, 1.3, true)
		if not is_zero_approx(progress):
			view.draw_arc(p, 17, -PI / 2, -PI / 2 + progress * TAU / 100, 48,
					GREEN if progress > 0 else RED, 2.5, true)
		if direction:
			var delta := Vector2(direction, 0)
			var arrow := PackedVector2Array([p + delta * 17 + Vector2(0, 6),
				p + delta * 25, p + delta * 17 - Vector2(0, 6)])
			view.draw_polyline(arrow, INK, 3, true)
			view.draw_colored_polygon(arrow, colour)
		if battle.attacking:
			view.draw_arc(p, 21, -PI * .8, -PI * .2, 16, GOLD, 2, true)
		view.draw_string(view.bold, p + Vector2(-16, 5), str(edge), 1, 32, 15, PAPER)
