## Optional established supply network. Uses the same suggestions, validation
## and fleet reservations as approving each recommended daily order in turn.
extends RefCounted

const Reports = preload("res://ui/reports.gd")
const Plan = preload("res://ui/load_plan.gd")


static func schedule(game) -> String:
	var advisor := Reports.new()
	advisor.game = game
	for i in game.data.links.size():
		var leg := advisor.recommend()
		if leg.is_empty():
			break
		var manifest := Plan.suggest(game, leg.a, leg.b, true)
		var error: String = game.dispatch(leg.a, leg.b, manifest, true)
		if error:
			return error
	return ""
