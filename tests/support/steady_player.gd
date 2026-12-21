extends RefCounted
## Plays a whole chapter by simple rules, like a player who watches the outlook.
## Used for balance tests and tools/simulate.gd.

const Chapter := preload("res://game/chapter.gd")
const GameData := preload("res://game/game_data.gd")
const Placement := preload("res://core/placement.gd")
const Settlement := preload("res://core/settlement.gd")

## "end_freedom_at": families at which the freedom is ended, 0 for never.
## "grow": builds khaty for newcomers. "spare_fields": fields beyond one for two families.
const STYLES := {
	"steady growth": { "grow": true, "end_freedom_at": 0, "spare_fields": 2 },
	"free no more at 12": { "grow": true, "end_freedom_at": 12, "spare_fields": 2 },
	"free no more at 18": { "grow": true, "end_freedom_at": 18, "spare_fields": 2 },
	"dues from the start": { "grow": true, "end_freedom_at": 1, "spare_fields": 2 },
	"stays small": { "grow": false, "end_freedom_at": 0, "spare_fields": 1 },
	"too few fields": { "grow": true, "end_freedom_at": 0, "spare_fields": -2 },
}

var chapter: Chapter
## One record per year: { "year", "families", "contentment", "silver" }
var years: Array[Dictionary] = []

var _style: Dictionary
var _data: GameData


func _init(data: GameData, style: Dictionary, existing: Chapter = null) -> void:
	_data = data
	_style = style
	chapter = existing if existing else Chapter.new(data, "dykanka")


func play() -> void:
	while not chapter.is_over():
		_decide()
		for event in chapter.advance_day():
			if event.kind == Settlement.EVENT_SEASON and event.season == "spring":
				var settlement := chapter.settlement
				years.append({ "year": settlement.calendar.year, "families": settlement.families,
						"contentment": settlement.contentment, "silver": settlement.stores.amount("silver") })


func _decide() -> void:
	var s := chapter.settlement
	if _style.end_freedom_at > 0 and s.families >= _style.end_freedom_at and s.is_free():
		s.end_freedom()
	var planned := s.families + (s.willing_newcomers() if _style.grow else 0)
	if s.is_sowing_time() and s.count_of("field") < ceili(planned / 2.0) + _style.spare_fields:
		_build("field")
	if s.count_of("woodcutter") < 1 + ceili(planned / 9.0):
		_build("woodcutter")
	if s.stores.capacity < s.count_of("field") * 50:
		_build("granary")
	if s.homeless_families() > 0:
		_build("khata")
	elif s.stores.amount("silver") >= 20 and s.count_of("church") == 0:
		_build("church")
	elif _style.grow and s.free_homes() < s.willing_newcomers() and s.calendar.season in ["spring", "summer"]:
		if s.stores.amount("wood") >= 24:
			_build("khata")


func _build(type: String) -> void:
	var s := chapter.settlement
	var definition: Dictionary = _data.buildings[type]
	if not s.stores.can_pay(definition.cost) or s.free_families() < definition.workers:
		return
	var best := Vector2i(-1, -1)
	var best_share := 0.0
	for y in s.grid.size.y:
		for x in s.grid.size.x:
			if s.grid.is_buildable(Vector2i(x, y)) and s.check_build(type, Vector2i(x, y)) == Placement.OK:
				var share := s.yield_share_at(type, Vector2i(x, y))
				if share > best_share:
					best = Vector2i(x, y)
					best_share = share
				if best_share == 1.0:
					s.build(type, best)
					return
	if best_share > 0.0:
		s.build(type, best)
