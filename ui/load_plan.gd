extends RefCounted
## Planning aid only. The simulation always validates the final manifest.

# Count each front once even when there are multiple routes to it.
static func downstream_demand(game, start: String) -> Dictionary:
	var demand := {}
	var queue := [start]
	for node_id in queue:
		if game.data.nodes[node_id].kind == "front":
			var rates: Dictionary = game.demand(node_id)
			for item in rates:
				demand[item] = demand.get(item, 0) + int(rates[item])
		for link in game.data.links:
			if link.a == node_id and not link.get("alternate", false) and not queue.has(link.b):
				queue.append(link.b)
	return demand


static func incoming(game, node_id: String) -> Dictionary:
	var result := {}
	for trip in game.shipments:
		if trip.b == node_id:
			for item in trip.manifest:
				result[item] = result.get(item, 0) + int(trip.manifest[item])
	return result


static func totals(game) -> Dictionary:
	var result := {}
	for inventory in game.stock.values():
		for item in inventory:
			result[item] = result.get(item, 0) + int(inventory[item])
	for trip in game.shipments:
		for item in trip.manifest:
			result[item] = result.get(item, 0) + int(trip.manifest[item])
	return result


# Balance days of cover. Include incoming convoys so
# successive one-off departures address different shortages. A daily order
# requests at most a day's demand, even from a depot awaiting resupply.
static func suggest(game, a: String, b: String, daily: bool = false) -> Dictionary:
	var route: Dictionary = game.link(a, b)
	if route.is_empty():
		return {}
	var remaining := int(game.data.modes[route.mode].capacity)
	var demand := downstream_demand(game, b)
	var inbound := incoming(game, b)
	var result := {}
	var is_relay := false
	for link in game.data.links:
		if link.b == a:
			is_relay = true
			break
	while remaining > 0:
		var best := ""
		var lowest_cover := INF
		for item in demand:
			var weight := int(game.data.cargo[item].weight)
			var picked := int(result.get(item, 0))
			var rate := int(demand[item])
			if rate <= 0 or weight > remaining:
				continue
			if daily:
				if picked >= rate:
					continue
				if not is_relay and game.data.nodes[a].get("production", {}).get(item, 0) == 0:
					if picked >= game.stock[a].get(item, 0):
						continue
			elif picked >= game.stock[a].get(item, 0):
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
