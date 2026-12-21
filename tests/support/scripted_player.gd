extends RefCounted
## Plays the first years of a chapter by a fixed plan: builds everything on the list as soon as it is possible,
## earlier entries first, each on the best free site. Used for balance tests and tools/simulate.gd.

const Chapter := preload("res://game/chapter.gd")
const GameData := preload("res://game/game_data.gd")
const Placement := preload("res://core/placement.gd")
const Settlement := preload("res://core/settlement.gd")

const PLANS := {
	"good play": ["field", "field", "woodcutter", "granary", "khata", "khata", "khata"],
	"two cutters": ["field", "field", "woodcutter", "woodcutter", "granary", "khata", "khata", "khata"],
	"houses first": ["khata", "khata", "khata", "woodcutter", "field", "field", "granary"],
	"no granary": ["field", "field", "woodcutter", "khata", "khata", "khata"],
	"one field": ["field", "woodcutter", "granary", "khata", "khata", "khata"],
	"no fields": ["woodcutter", "khata", "khata", "khata"],
	"no woodcutter": ["field", "field", "granary", "khata", "khata", "khata"],
	"no houses": ["field", "field", "woodcutter", "granary"],
	"nothing": [],
}


## Returns the chapter after these years and what happened as { "chapter", "events" }.
static func play(data: GameData, plan: Array, years := 1) -> Dictionary:
	var chapter := Chapter.new(data, "dykanka")
	var settlement := chapter.settlement
	var open := plan.duplicate()
	var events: Array[Dictionary] = []
	while not chapter.is_over() and settlement.calendar.year < chapter.place.start_year + years:
		var still_open := []
		for type: String in open:
			if not _build(settlement, type):
				still_open.append(type)
		open = still_open
		var date := "%s %d" % [settlement.calendar.season, settlement.calendar.day_of_season]
		for event in settlement.advance_day():
			event.date = date
			events.append(event)
	return { "chapter": chapter, "events": events }


static func _build(settlement: Settlement, type: String) -> bool:
	var best := Vector2i(-1, -1)
	var best_share := 0.0
	for y in settlement.grid.size.y:
		for x in settlement.grid.size.x:
			if settlement.check_build(type, Vector2i(x, y)) == Placement.OK:
				var share := settlement.yield_share_at(type, Vector2i(x, y))
				if share > best_share:
					best = Vector2i(x, y)
					best_share = share
	return best_share > 0.0 and settlement.build(type, best) == Placement.OK
