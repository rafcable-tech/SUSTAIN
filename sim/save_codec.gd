## Validate the complete payload before replacing any live state. JSON numbers
## arrive as floats, so the same normalisation is used for data and snapshots.
extends RefCounted

const Battle = preload("res://sim/battle.gd")
const VERSION = 2
const COUNT_LIMIT = 1_000_000_000


static func normalise(value: Variant) -> Variant:
	if value is Dictionary:
		var fields := {}
		for key in value:
			fields[key] = normalise(value[key])
		return fields
	if value is Array:
		var entries := []
		for entry in value:
			entries.append(normalise(entry))
		return entries
	if value is float and is_count(value):
		return int(value)
	return value


static func is_count(value: Variant) -> bool:
	return (value is int or value is float) and value >= 0 and value <= COUNT_LIMIT and int(value) == value


static func decode(saved: Dictionary, game: RefCounted) -> Dictionary:
	var state: Dictionary = normalise(saved)
	var version := 1 if game.battles.is_empty() else VERSION
	if not is_same(state.get("version"), version) or not is_same(state.get("campaign"), game.data.title):
		return {}
	for key in ["hour", "delivered", "next_id"]:
		if not is_count(state.get(key)):
			return {}
	if state.hour > game.data.days * game.HOURS_PER_DAY or state.next_id < 1:
		return {}
	if not (state.get("stock") is Dictionary and state.get("health") is Dictionary):
		return {}
	if state.stock.size() != game.stock.size() or state.health.size() != game.health.size():
		return {}
	# Preserve campaign order for day-end reports and UI iteration even when the
	# serializer sorts JSON keys alphabetically.
	var stock := {}
	for node_id in game.data.nodes:
		var goods = state.stock.get(node_id)
		if not goods is Dictionary or goods.size() != game.data.cargo.size():
			return {}
		stock[node_id] = {}
		for item in game.data.cargo:
			if not is_count(goods.get(item)):
				return {}
			stock[node_id][item] = goods[item]
	state.stock = stock
	var deadline: bool = state.hour == game.data.days * game.HOURS_PER_DAY
	var expected := "victory" if deadline else ""
	if version == VERSION:
		if not _valid_battles(state, game):
			return {}
		expected = "defeat" if deadline else ""
		if Battle.secured(game.data.nodes, state.battles):
			expected = "victory"
	elif state.has("battles"):
		return {}
	var health := {}
	for front in game.health:
		var hp = state.health.get(front)
		if not (hp is float or hp is int) or not is_finite(hp) or hp < 0 or hp > 100:
			return {}
		health[front] = float(hp)
		if hp == 0:
			expected = "defeat"
	state.health = health
	if not is_same(state.get("result"), expected):
		return {}
	for key in ["log", "orders", "shipments", "returns"]:
		if not state.get(key) is Array:
			return {}
	if state.log.size() > game.LOG_LIMIT:
		return {}
	for message in state.log:
		if not message is String:
			return {}
	if not _valid_routes(state, game):
		return {}
	return state


static func _valid_battles(state: Dictionary, game: RefCounted) -> bool:
	if not state.get("battles") is Dictionary or state.battles.size() != game.battles.size():
		return false
	var ordered := {}
	for id in game.battles:
		var battle = state.battles.get(id)
		if not battle is Dictionary:
			return false
		var last: int = game.data.nodes[id].track.size() - 1
		if not is_count(battle.get("stage")) or battle.stage > last:
			return false
		for key in ["progress", "advantage"]:
			var value = battle.get(key)
			if not (value is int or value is float) or not is_finite(value):
				return false
			battle[key] = float(value)
		if absf(battle.progress) >= 100 or battle.advantage < 0 or battle.advantage > 100:
			return false
		if not battle.get("attacking") is bool or not battle.get("committed") is bool:
			return false
		if not is_count(battle.get("until")) or not is_count(battle.get("ready_at")):
			return false
		if battle.ready_at > state.hour + Battle.REST:
			return false
		if battle.attacking:
			if not battle.committed or battle.stage == last or battle.ready_at > state.hour:
				return false
			if battle.until <= state.hour or battle.until > state.hour + Battle.DURATION:
				return false
		elif battle.until != 0:
			return false
		ordered[id] = battle
	state.battles = ordered
	return true


static func _valid_routes(state: Dictionary, game: RefCounted) -> bool:
	var occupied := {}
	for service in state.returns:
		if not service is Dictionary or not game.data.modes.has(service.get("mode")):
			return false
		if not is_count(service.get("free")) or service.free <= state.hour:
			return false
		occupied[service.mode] = occupied.get(service.mode, 0) + 1
	for shipment in state.shipments:
		if not _valid_load(shipment, game):
			return false
		var route: Dictionary = game.link(shipment.a, shipment.b)
		if not is_same(shipment.get("mode"), route.mode) or not is_count(shipment.get("start")):
			return false
		var duration: int = route.hours
		# A shipment keeps the travel time of its departure stage even after
		# the battlegroup advances or falls back.
		if game.battles.has(route.b):
			if not is_count(shipment.get("stage")) or shipment.stage >= game.data.nodes[route.b].track.size():
				return false
			duration = Battle.travel_time(route, shipment.stage)
		if not is_same(shipment.get("arrival"), shipment.start + duration):
			return false
		if shipment.start > state.hour or shipment.arrival <= state.hour:
			return false
		occupied[route.mode] = occupied.get(route.mode, 0) + 1
	for mode in occupied:
		if occupied[mode] > game.data.modes[mode].count:
			return false
	var last_id := 0
	for order in state.orders:
		if not _valid_load(order, game) or not is_count(order.get("id")):
			return false
		if order.id <= last_id or order.id >= state.next_id:
			return false
		if not is_count(order.get("next")) or order.next > state.hour + game.HOURS_PER_DAY:
			return false
		if not order.get("reason") is String:
			return false
		last_id = order.id
	return true


static func _valid_load(entry: Variant, game: RefCounted) -> bool:
	if not entry is Dictionary or not entry.get("manifest") is Dictionary:
		return false
	if not entry.get("a") is String or not entry.get("b") is String:
		return false
	var route: Dictionary = game.link(entry.a, entry.b)
	if route.is_empty() or entry.manifest.is_empty():
		return false
	for item in entry.manifest:
		var amount = entry.manifest[item]
		if not game.data.cargo.has(item) or not is_count(amount) or amount == 0:
			return false
	return game.weight(entry.manifest) <= game.data.modes[route.mode].capacity
