extends RefCounted
## Planning aid only. The simulation always validates the final manifest.

# Count each front once even if several main routes reach it. Standing orders
# cover normal consumption. One-off lifts can react to temporary battle demand.
static func downstream_demand(game, start: String, baseline := false) -> Dictionary:
	var demand := {}
	var queue := [start]
	for node_id in queue:
		var node: Dictionary = game.data.nodes[node_id]
		if node.kind == "front":
			var rates: Dictionary = node.demand if baseline else game.demand(node_id)
			_add(demand, rates)
		for link in game.data.links:
			if link.a == node_id and not link.get("alternate", false) and not queue.has(link.b):
				queue.append(link.b)
	return demand


static func _add(total: Dictionary, cargo: Dictionary) -> void:
	for item in cargo:
		total[item] = total.get(item, 0) + int(cargo[item])


static func incoming(game, node_id: String, by_hour := -1) -> Dictionary:
	var result := {}
	for trip in game.shipments:
		if trip.b == node_id and (by_hour < 0 or trip.arrival <= by_hour):
			_add(result, trip.manifest)
	return result


static func totals(game) -> Dictionary:
	var result := {}
	for inventory in game.stock.values():
		_add(result, inventory)
	for trip in game.shipments:
		_add(result, trip.manifest)
	return result


# A specialist source or airfield with a fixed feeder cannot promise arbitrary
# supplies. Mixed railheads can receive any cargo through ordinary connections.
static func _daily_limits(game, origin: String) -> Dictionary:
	var limits: Dictionary = game.data.nodes[origin].production.duplicate()
	for link in game.data.links:
		if link.b != origin:
			continue
		if not link.has("manifest"):
			return {}
		_add(limits, link.manifest)
	return limits


static func route_demand(game, route: Dictionary, baseline := false) -> Dictionary:
	if route.has("manifest"):
		# Feeder and split routes carry an assigned share of the line's needs.
		return route.manifest.duplicate()
	return downstream_demand(game, route.b, baseline)


static func suggest(game, a: String, b: String, daily: bool = false) -> Dictionary:
	var route: Dictionary = game.link(a, b)
	if route.is_empty():
		return {}
	var remaining := int(game.data.modes[route.mode].capacity)
	var demand := route_demand(game, route, daily)
	if daily and route.has("manifest") and game.weight(demand) <= remaining:
		return demand

	# Include only shipments due before the first consumption after this load
	# arrives. A fast airlift can cover shortages that a later truck will miss.
	var arrival := int(game.hour + route.hours)
	var deadline := ceili(arrival / 24.0) * 24
	var inbound := incoming(game, b, deadline)
	var limits: Dictionary = _daily_limits(game, a) if daily else game.stock[a]
	var result := {}
	while remaining > 0:
		var best := ""
		var lowest_cover := INF
		for item in demand:
			var weight := int(game.data.cargo[item].weight)
			var picked := int(result.get(item, 0))
			var rate := int(demand[item])
			if rate <= 0 or weight > remaining:
				continue
			if daily and picked >= rate:
				continue
			if not limits.is_empty() and picked >= limits.get(item, 0):
				continue
			var supply := int(game.stock[b].get(item, 0)) + int(inbound.get(item, 0))
			var cover := (supply + picked + 0.5) / rate
			if cover < lowest_cover:
				best = item
				lowest_cover = cover
		if best.is_empty():
			break
		result[best] = result.get(best, 0) + 1
		remaining -= int(game.data.cargo[best].weight)
	return result
