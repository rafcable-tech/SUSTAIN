## Deterministic campaign model. One tick is one hour. Day 1 begins at hour 0.
## This class has no dependency on the scene tree, UI, real time or filesystem saves.
extends RefCounted

const Codec = preload("res://sim/save_codec.gd")
const Battle = preload("res://sim/battle.gd")
const CAMPAIGN = "res://data/campaign.json"
const LEGACY_CAMPAIGN = "res://data/legacy.json"
const LOG_LIMIT = 80
const HOURS_PER_DAY = 24
const MIN_DAILY_LOSS = 4.0
const MAX_DAILY_LOSS = 25.0
const DAILY_RECOVERY = 1.5

var data: Dictionary
var hour := 0
var result := ""
var stock := {}
var health := {}
var battles := {}
var shipments := []
var orders := []
var log := []
var delivered := 0

var _returns := []
var _next_id := 1
var _routes := {}


func _init(campaign_path: String = CAMPAIGN):
	data = Codec.normalise(JSON.parse_string(FileAccess.get_file_as_string(campaign_path)))
	if not data.has("events"):
		data.events = []
	for node_id in data.nodes:
		var node: Dictionary = data.nodes[node_id]
		stock[node_id] = {}
		for key in ["stock", "production", "demand"]:
			if not node.has(key):
				node[key] = {}
		for item in data.cargo:
			stock[node_id][item] = node.stock.get(item, 0)
		if node.kind == "front":
			health[node_id] = float(node.get("health", 90.0))
			if node.has("track"):
				battles[node_id] = Battle.create()
		_routes[node_id] = {}
	for route in data.links:
		_routes[route.a][route.b] = route
		if battles.has(route.b):
			route.base_hours = route.hours
	if battles.is_empty():
		_report("Command assumed. Supply all sectors for %d days." % data.days)
	else:
		for id in battles:
			Battle.refresh(self, id)
		_report("Secure all objectives within %d days." % data.days)


func offensive(id: String) -> String:
	return Battle.launch(self, id)


func attack_blocker(id: String) -> String:
	return Battle.blocker(self, id)


func halt(id: String) -> void:
	if result.is_empty() and battles.has(id) and battles[id].attacking:
		Battle.stop(self, id, "Attack halted • Regrouping")


func link(a: String, b: String) -> Dictionary:
	return _routes.get(a, {}).get(b, {})


func weight(manifest: Dictionary) -> int:
	var total := 0
	for item in manifest:
		total += data.cargo[item].weight * manifest[item]
	return total


func available(mode_id: String) -> int:
	var free: int = data.modes[mode_id].count - returning(mode_id)
	for shipment in shipments:
		if shipment.mode == mode_id:
			free -= 1
	return free


func returning(mode_id: String) -> int:
	var count := 0
	for service in _returns:
		if service.mode == mode_id:
			count += 1
	return count


## Earliest absolute hour that a currently assigned vehicle re-enters the pool.
func next_free(mode_id: String) -> int:
	var earliest := -1
	for service in _returns:
		if service.mode == mode_id:
			earliest = _earlier(earliest, service.free)
	for shipment in shipments:
		if shipment.mode == mode_id:
			earliest = _earlier(earliest, 2 * shipment.arrival - shipment.start)
	return earliest


func _earlier(previous: int, candidate: int) -> int:
	return candidate if previous == -1 else mini(previous, candidate)


func dispatch(a: String, b: String, manifest: Dictionary, repeat_daily: bool, revise_id := 0) -> String:
	if result != "":
		return "Campaign complete"
	var route := link(a, b)
	if route.is_empty():
		return "No direct connection"
	var cargo := {}
	for item in manifest:
		var amount = manifest[item]
		if not data.cargo.has(item) or not Codec.is_count(amount):
			return "Invalid cargo or quantity"
		if amount > 0:
			cargo[item] = int(amount)
	if cargo.is_empty():
		return "Add cargo to the manifest"
	if weight(cargo) > data.modes[route.mode].capacity:
		return "Load exceeds vehicle capacity"
	# Revising a standing order preserves priority, due hour and in-flight loads.
	if revise_id != 0:
		for order in orders:
			if order.id == revise_id and order.a == a and order.b == b and repeat_daily:
				order.manifest = cargo
				_try_order(order)
				return ""
		return "Order no longer available"
	if repeat_daily:
		var order := {
			"id": _next_id, "a": a, "b": b, "manifest": cargo,
			"next": hour, "reason": ""
		}
		_next_id += 1
		orders.append(order)
		_try_order(order)
		return ""
	return _send(route, cargo)


func cancel_order(id: int) -> void:
	if result != "":
		return
	for i in orders.size():
		if orders[i].id == id:
			orders.remove_at(i)
			return


func _try_order(order: Dictionary) -> void:
	if order.next > hour:
		return
	var reason := _send(link(order.a, order.b), order.manifest)
	if reason.is_empty():
		order.next = hour + HOURS_PER_DAY
	elif order.reason.is_empty():
		_report("%s → %s waiting. %s" % [
			data.nodes[order.a].name, data.nodes[order.b].name, reason
		])
	order.reason = reason


## No mutation until every quantity and the vehicle have been checked.
func _send(route: Dictionary, cargo: Dictionary) -> String:
	if closed_hours(route) > 0:
		return "Route closed • %dh" % closed_hours(route)
	if available(route.mode) <= 0:
		return "%s fleet busy" % data.modes[route.mode].name
	# Keep reason selection stable even if JSON sorted a manifest on disk.
	for item in data.cargo:
		if stock[route.a][item] < cargo.get(item, 0):
			return "Insufficient %s" % data.cargo[item].name.to_lower()
	for item in cargo:
		stock[route.a][item] -= cargo[item]
	var shipment := {
		"a": route.a, "b": route.b, "mode": route.mode, "start": hour,
		"arrival": hour + route.hours, "manifest": cargo.duplicate()
	}
	if battles.has(route.b):
		shipment.stage = battles[route.b].stage
	shipments.append(shipment)
	return ""


func tick() -> void:
	if result != "":
		return
	hour += 1
	_process_traffic()
	for id in battles:
		Battle.step(self, id)
	if hour % HOURS_PER_DAY == 0:
		_resolve_day()
		for id in battles:
			battles[id].committed = battles[id].attacking
			Battle.refresh(self, id)
	if result == "defeat":
		_report("A sector has fallen. Withdraw all forces.")
	elif Battle.secured(data.nodes, battles):
		result = "victory"
		_report("All objectives secured. Operation complete.")
	elif hour == data.days * HOURS_PER_DAY:
		result = "victory" if battles.is_empty() else "defeat"
		_report("All sectors held. Operation complete." if battles.is_empty() else "Out of time. Objectives incomplete.")
	if result != "":
		return
	if hour % HOURS_PER_DAY == 0:
		_produce()
		for event in data.get("disruptions", []):
			if _day() == event.day:
				_report("%s • %dh disruption" % [event.title, event.hours])
		for event in data.events:
			if _day() == event.day:
				_report("%s • %s" % [data.nodes[event.front].name, event.title])
	# Oldest standing order has priority when several are due at once.
	for order in orders:
		_try_order(order)


func _process_traffic() -> void:
	for i in range(_returns.size() - 1, -1, -1):
		if _returns[i].free <= hour:
			_returns.remove_at(i)
	for i in range(shipments.size() - 1, -1, -1):
		var shipment: Dictionary = shipments[i]
		if shipment.arrival > hour:
			continue
		for item in shipment.manifest:
			stock[shipment.b][item] += shipment.manifest[item]
		var load_points := weight(shipment.manifest)
		if health.has(shipment.b):
			delivered += load_points
		_report("%s → %s • %d delivered" % [
			data.nodes[shipment.a].name, data.nodes[shipment.b].name, load_points
		])
		_returns.append({"mode": shipment.mode, "free": 2 * hour - shipment.start})
		shipments.remove_at(i)


func _produce() -> void:
	for node_id in data.nodes:
		var production: Dictionary = data.nodes[node_id].production
		for item in production:
			stock[node_id][item] += production[item]


func _day() -> int:
	return mini(1 + floori(float(hour) / HOURS_PER_DAY), data.days)


func demand(front_id: String) -> Dictionary:
	return _demand_on(front_id, _day())


func _demand_on(front_id: String, day: int) -> Dictionary:
	var required: Dictionary = data.nodes[front_id].demand.duplicate()
	if battles.has(front_id) and battles[front_id].committed:
		var assault: Dictionary = data.nodes[front_id].assault
		for item in assault:
			required[item] = required.get(item, 0) + assault[item]
	for event in data.events:
		if event.front == front_id and day >= event.day and day < event.day + event.days:
			for item in event.extra:
				required[item] = required.get(item, 0) + event.extra[item]
	return required


## Closures delay new departures only. Their remaining time is derived from
## the campaign clock, so saves need no separate timer or recovery logic.
func closed_hours(route: Dictionary) -> int:
	for event in data.get("disruptions", []):
		var start: int = (event.day - 1) * HOURS_PER_DAY
		if hour < start or hour >= start + event.hours:
			continue
		if route.a == event.origin and route.b == event.get("destination", route.b):
			return start + event.hours - hour
	return 0


func forecast() -> String:
	for event in data.get("disruptions", []):
		var start: int = (event.day - 1) * HOURS_PER_DAY
		if hour >= start and hour < start + event.hours:
			return "%s • %dh remaining" % [event.title, start + event.hours - hour]
	var today := _day()
	for event in data.events:
		var last: int = event.day + event.days - 1
		if today <= last:
			var when := "Now" if today >= event.day else "Day %d" % event.day
			return "%s • %s • %s" % [when, data.nodes[event.front].name, event.title]
	return "Normal demand through day %d" % data.days


## Deliveries exactly on the boundary count for the day that just ended.
## A shortfall is the mean unfilled fraction across demanded cargo types.
## Each category matters equally, so cheap bulk supplies cannot replace equipment.
func _resolve_day() -> void:
	var day := floori(float(hour) / HOURS_PER_DAY)
	for front in health:
		if health[front] <= 0.0:
			continue
		var required := _demand_on(front, day)
		var missing := 0.0
		var shortages := PackedStringArray()
		for item in required:
			var used := mini(required[item], stock[front][item])
			stock[front][item] -= used
			if used < required[item]:
				missing += 1.0 - float(used) / required[item]
				shortages.append(data.cargo[item].name)
		if missing > 0.0:
			var penalty := maxf(MIN_DAILY_LOSS, MAX_DAILY_LOSS * missing / required.size())
			if battles.has(front):
				var loss := maxf(Battle.MIN_LOSS, Battle.MAX_LOSS * missing / required.size())
				penalty = snappedf(loss, Battle.PRECISION)
			health[front] = maxf(0.0, health[front] - penalty)
			_report("%s −%.1f%% • Short of %s" % [
				data.nodes[front].name, penalty, ", ".join(shortages)
			])
			if health[front] <= 0.0:
				if battles.has(front) and battles[front].stage > 0:
					Battle.retreat(self, front)
				else:
					result = "defeat"
		else:
			var recovery := Battle.RECOVERY if battles.has(front) else DAILY_RECOVERY
			health[front] = minf(100.0, health[front] + recovery)


func _report(message: String) -> void:
	var day := _day()
	var clock := hour % HOURS_PER_DAY
	if hour == data.days * HOURS_PER_DAY:
		clock = HOURS_PER_DAY
	log.append("D%02d %02d:00  %s" % [day, clock, message])
	if log.size() > LOG_LIMIT:
		log.pop_front()


func snapshot() -> Dictionary:
	var state := {
		"version": 1 if battles.is_empty() else Codec.VERSION, "campaign": data.title, "hour": hour,
		"result": result, "stock": stock, "health": health, "shipments": shipments,
		"orders": orders, "log": log, "delivered": delivered,
		"returns": _returns, "next_id": _next_id
	}
	if not battles.is_empty():
		state.battles = battles
	return state.duplicate(true)


func restore(saved: Dictionary) -> bool:
	# Validate against the right scenario without changing a running game.
	# Never pass a path from the save file to FileAccess.
	var scenario = self
	if not is_same(saved.get("campaign"), data.title):
		if not Codec.is_count(saved.get("version")):
			return false
		var path := LEGACY_CAMPAIGN if saved.version == 1 else CAMPAIGN
		scenario = get_script().new(path)
	var state := Codec.decode(saved, scenario)
	if state.is_empty():
		return false
	data = scenario.data
	_routes = scenario._routes
	hour = state.hour
	result = state.result
	stock = state.stock
	health = state.health
	battles = state.get("battles", {})
	for id in battles:
		Battle.position(self, id)
	shipments = state.shipments
	orders = state.orders
	log = state.log
	delivered = state.delivered
	_returns = state.returns
	_next_id = state.next_id
	return true
