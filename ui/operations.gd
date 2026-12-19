## Presentation of the moving sectors. IDs remain stable while the city names change.
extends RefCounted

const UI = preload("res://ui/kit.gd")


static func callsign(node: Dictionary) -> String:
	return node.unit.split(" • ")[0]


static func objectives(game) -> String:
	var names := PackedStringArray()
	for id in game.battles:
		names.append(game.data.nodes[id].track.back().name)
	return "   /   ".join(names)


static func secured(game) -> int:
	var count := 0
	for id in game.battles:
		if game.battles[id].stage == game.data.nodes[id].track.size() - 1:
			count += 1
	return count


static func tint(advantage: float) -> Color:
	return UI.GREEN if advantage > 50 else UI.RED if advantage < 50 else UI.GOLD


static func posture(game, id: String) -> String:
	var fight: Dictionary = game.battles[id]
	if fight.attacking:
		return "Attacking  ·  %dh" % (fight.until - game.hour)
	if fight.progress < 0 and fight.advantage < 50:
		return "Under attack"
	if fight.stage == game.data.nodes[id].track.size() - 1:
		return "Secured"
	if fight.ready_at > game.hour:
		return "Regroup  ·  %dh" % (fight.ready_at - game.hour)
	return "Holding"


static func _track(node: Dictionary, stage: int) -> Control:
	var strip := UI.row(3)
	for i in range(1, node.track.size()):
		var segment := UI.line()
		segment.color = UI.GOLD if i <= stage else UI.EDGE
		segment.custom_minimum_size.y = 4
		segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.add_child(segment)
	return strip


static func card(game, id: String, status: String, on_pick: Callable) -> Control:
	var node: Dictionary = game.data.nodes[id]
	var fight: Dictionary = game.battles[id]
	var hp := roundi(game.health[id])
	var body := UI.column(4)
	var headline := UI.row()
	headline.add_child(UI.glyph("flag", UI.GOLD, 16))
	headline.add_child(UI.label(callsign(node).to_upper(), 17, UI.TEXT, true))
	headline.add_child(UI.spacer())
	headline.add_child(UI.label("%d%% ready" % hp, 15, UI.GREEN if hp >= 75 else UI.GOLD if hp > 35 else UI.RED, true))
	headline.add_child(UI.glyph("chevron-right", UI.MUTED, 16))
	body.add_child(headline)
	var next: int = mini(fight.stage + 1, node.track.size() - 1)
	var leg: String = node.name
	if next != fight.stage:
		leg += " → " + node.track[next].name
	var location := UI.row()
	location.add_child(UI.label(leg, 16))
	location.add_child(UI.spacer())
	location.add_child(UI.label("%d / %d" % [fight.stage, node.track.size() - 1], 14, UI.MUTED, true))
	body.add_child(location)
	body.add_child(_track(node, fight.stage))
	var line := UI.row()
	var color := tint(fight.advantage)
	line.add_child(UI.glyph("front", color, 16))
	line.add_child(UI.label("%d" % roundi(fight.advantage), 16, color, true))
	line.add_child(UI.label(posture(game, id), 15))
	line.add_child(UI.spacer())
	var supplied := status == "Supplied"
	if supplied and (fight.attacking or fight.progress < 0):
		line.add_child(UI.label("%+d%%" % roundi(fight.progress), 16, color, true))
	else:
		line.add_child(UI.label(status, 15, UI.MUTED if supplied else UI.RED, true))
	body.add_child(line)
	var tile := UI.panel(body, UI.RAISED, 9, UI.EDGE)
	var hit := Button.new()
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.add_theme_stylebox_override("hover", UI.box(Color("f3d8a311"), UI.GOLD))
	hit.tooltip_text = "Review supplies and issue orders to %s.\nObjective  •  %s" % [node.unit, node.track.back().name]
	hit.pressed.connect(on_pick)
	tile.add_child(hit)
	return tile


static func battle(body: VBoxContainer, game, id: String, issue: Callable) -> void:
	var node: Dictionary = game.data.nodes[id]
	var fight: Dictionary = game.battles[id]
	var stage: int = fight.stage
	var at_goal: bool = stage == node.track.size() - 1
	var heading := UI.row()
	heading.add_child(UI.title(callsign(node).to_upper(), 22))
	heading.add_child(UI.spacer())
	heading.add_child(UI.label("%d%% readiness" % roundi(game.health[id]), 16, UI.TEXT, true))
	body.add_child(heading)
	var leg: String = node.name
	if not at_goal:
		leg += " → " + node.track[stage + 1].name
	var city := UI.row()
	city.add_child(UI.label(leg, 18, UI.GOLD, true))
	city.add_child(UI.spacer())
	city.add_child(UI.label("%d / %d" % [stage, node.track.size() - 1], 15, UI.MUTED))
	body.add_child(city)
	body.add_child(_track(node, stage))
	var report := UI.column(5)
	var h := UI.row(5)
	h.add_child(UI.glyph("front", tint(fight.advantage), 17))
	h.add_child(UI.label("%d advantage" % roundi(fight.advantage), 16, tint(fight.advantage), true))
	h.add_child(UI.spacer())
	h.add_child(UI.label(posture(game, id), 16))
	report.add_child(h)
	var push := UI.row(2)
	for sign_value in [-1, 1]:
		var meter := UI.bar(maxf(0, fight.progress * sign_value), UI.GREEN if sign_value > 0 else UI.RED, 7)
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if sign_value < 0:
			meter.fill_mode = ProgressBar.FILL_END_TO_BEGIN
		push.add_child(meter)
		if sign_value < 0:
			var mid := UI.line()
			mid.color = UI.TEXT
			mid.custom_minimum_size = Vector2(2, 9)
			push.add_child(mid)
	report.add_child(push)
	var scale := UI.row()
	scale.add_child(UI.label("−100   FALL BACK", 12, UI.MUTED, true))
	scale.add_child(UI.spacer())
	scale.add_child(UI.label("%+d" % roundi(fight.progress), 15, UI.TEXT, true))
	scale.add_child(UI.spacer())
	scale.add_child(UI.label("ADVANCE   +100", 12, UI.MUTED, true))
	report.add_child(scale)
	body.add_child(UI.panel(report, UI.RAISED, 8))
	if at_goal:
		body.add_child(UI.wrap("Objective held. Maintain deliveries to defend this sector.", 16, UI.GREEN))
		return
	var locked: String = game.attack_blocker(id) if not fight.attacking else ""
	var b := UI.button("Halt offensive" if fight.attacking else "Launch offensive", "pause" if fight.attacking else "front", not fight.attacking)
	if not fight.attacking and not locked:
		var forecast := roundi(game.Battle.advantage(game, id, true))
		b.text += "    •    %d advantage" % forecast
		b.tooltip_text = "Starting advantage using current stocks. Above 50 gains ground. Deliver reserves first if low."
	b.disabled = not locked.is_empty()
	b.custom_minimum_size.y = 33
	b.pressed.connect(issue)
	body.add_child(b)
	var extra := PackedStringArray()
	for item in node.assault:
		extra.append("+%d %s" % [node.assault[item], game.data.cargo[item].name.to_lower()])
	var cost := "Extra / day    " + ", ".join(extra)
	if fight.committed:
		cost = "Today's demand includes offensive supplies."
	if locked:
		cost = locked + "   •   " + cost
	body.add_child(UI.wrap(cost, 15, UI.GOLD if locked else UI.MUTED))
