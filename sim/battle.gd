## Hourly movement and supply pressure for mobile battlegroups.
## Data and saves refer to a group by its original node ID throughout the campaign.
extends RefCounted

const DURATION = 72
const REST = 12
const MIN_READINESS = 35.0
const RECOVERY = 4.0
const MIN_LOSS = 2.0
const MAX_LOSS = 20.0
# Binary fractions round-trip through JSON without shifting an advance by one hour.
const PRECISION = 1.0 / 1024.0


static func create() -> Dictionary:
	return {
		"stage": 0, "progress": 0.0, "advantage": 50.0,
		"attacking": false, "committed": false, "until": 0, "ready_at": 0
	}


static func blocker(game, id: String) -> String:
	if not game.battles.has(id):
		return "No mobile group"
	if game.result != "":
		return "Campaign complete"
	var battle: Dictionary = game.battles[id]
	if battle.attacking:
		return "Already attacking"
	if battle.stage == game.data.nodes[id].track.size() - 1:
		return "Objective secured"
	if game.hour < battle.ready_at:
		return "Regrouping • %dh" % (battle.ready_at - game.hour)
	if game.health[id] < MIN_READINESS:
		return "Need %d%% readiness" % MIN_READINESS
	return ""


static func launch(game, id: String) -> String:
	var reason := blocker(game, id)
	if not reason.is_empty():
		return reason
	var battle: Dictionary = game.battles[id]
	battle.attacking = true
	battle.committed = true
	battle.until = game.hour + DURATION
	var node: Dictionary = game.data.nodes[id]
	game._report("%s • Attack towards %s" % [node.name, node.track[battle.stage + 1].name])
	refresh(game, id)
	return ""


static func stop(game, id: String, message: String) -> void:
	var battle: Dictionary = game.battles[id]
	battle.attacking = false
	battle.until = 0
	battle.ready_at = game.hour + REST
	# Today's extra stores stay committed until the midnight accounting.
	game._report("%s • %s" % [game.data.nodes[id].name, message])
	refresh(game, id)


## Each category contributes equally. Attacks require a reserve of their
## specific extra stores over and above ordinary and event consumption.
static func refresh(game, id: String, day := 0) -> void:
	game.battles[id].advantage = advantage(game, id, game.battles[id].attacking, day)


## Also used by the order panel to forecast the first hour of an offensive.
static func advantage(game, id: String, attacking: bool, day := 0) -> float:
	var battle: Dictionary = game.battles[id]
	var today: int = game._day() if day == 0 else day
	var demand: Dictionary = game._demand_on(id, today)
	var node: Dictionary = game.data.nodes[id]
	var stores: Dictionary = game.stock[id]
	if attacking and not battle.committed:
		for item in node.assault:
			demand[item] = demand.get(item, 0) + node.assault[item]
	var coverage := 0.0
	for item in demand:
		coverage += minf(1.0, float(stores[item]) / demand[item])
	coverage /= demand.size()
	var pressure := 1.25 * float(battle.stage)
	for event in game.data.events:
		if event.front == id and today >= event.day and today < event.day + event.days:
			pressure += event.get("pressure", 9.0)
	var readiness: float = game.health[id] / 100.0
	var score := 37.0 * readiness + 58.0 * coverage
	if attacking:
		var reserve := 0.0
		for item in node.assault:
			var extra: int = node.assault[item]
			var surplus: int = stores[item] - (demand[item] - extra)
			reserve += clampf(float(surplus) / extra, 0.0, 1.0)
		reserve /= node.assault.size()
		score = 23.0 * readiness + 31.0 * coverage + 45.0 * reserve
	return snappedf(clampf(score - pressure, 0.0, 100.0), PRECISION)


## Called after arrivals, before the daily issue of stocks. An attack ordered at
## hour 0 has exactly 72 hourly evaluations, including the last hour of day 3.
static func step(game, id: String) -> void:
	var battle: Dictionary = game.battles[id]
	var day := 1 + floori(float(game.hour - 1) / game.HOURS_PER_DAY)
	refresh(game, id, day)
	var lead: float = battle.advantage - 50.0
	if battle.attacking or lead < 0.0:
		battle.progress += lead / 16.0
	else:
		# Defending can reclaim lost ground inside a sector, never capture one.
		battle.progress = move_toward(battle.progress, 0.0, maxf(0.5, lead / 16.0))
	battle.progress = snappedf(battle.progress, PRECISION)
	if battle.progress >= 100.0:
		battle.stage += 1
		battle.progress = 0.0
		position(game, id)
		stop(game, id, "Captured • Supply line extended")
	elif battle.progress <= -100.0:
		retreat(game, id)
	elif battle.attacking and game.hour >= battle.until:
		stop(game, id, "Attack stalled • Regrouping")


static func retreat(game, id: String) -> void:
	var battle: Dictionary = game.battles[id]
	battle.progress = 0.0
	if battle.stage > 0:
		battle.stage -= 1
		position(game, id)
		game.health[id] = maxf(game.health[id], MIN_READINESS)
		stop(game, id, "Fell back to a shorter line")
	else:
		game.health[id] = maxf(0.0, game.health[id] - 12.0)
		stop(game, id, "Defences breached • Readiness lost")
		if game.health[id] <= 0.0:
			game.result = "defeat"


static func position(game, id: String) -> void:
	var stage: int = game.battles[id].stage
	var node: Dictionary = game.data.nodes[id]
	var point: Dictionary = node.track[stage]
	for key in ["name", "lon", "lat"]:
		node[key] = point[key]
	for route in game.data.links:
		if route.b == id:
			route.hours = travel_time(route, stage)


static func travel_time(route: Dictionary, stage: int) -> int:
	var extra: int = route.get("stage_hours", 1 if route.mode == "air" else 2)
	return route.base_hours + extra * stage


static func secured(nodes: Dictionary, battles: Dictionary) -> bool:
	for id in battles:
		if battles[id].stage < nodes[id].track.size() - 1:
			return false
	return not battles.is_empty()
