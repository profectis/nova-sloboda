extends RefCounted
## Plays a whole chapter by simple rules, like a player who watches the outlook.
## Used for balance tests and tools/simulate.gd.

const Chapter := preload("res://game/chapter.gd")
const GameData := preload("res://game/game_data.gd")
const Placement := preload("res://core/placement.gd")
const Settlement := preload("res://core/settlement.gd")

## "end_freedom_at": families at which the freedom is ended, 0 for never.
## "full": also trades, invites guests, builds protection and answers cards. The others leave cards open.
## "careless": trades without escort, builds nothing for protection and takes the first possible answer.
## "grow": builds khaty for newcomers. "spare_fields": fields beyond one for two families.
const STYLES := {
	"steady growth": { "grow": true, "end_freedom_at": 0, "spare_fields": 2 },
	"free no more at 12": { "grow": true, "end_freedom_at": 12, "spare_fields": 2 },
	"free no more at 18": { "grow": true, "end_freedom_at": 18, "spare_fields": 2 },
	"dues from the start": { "grow": true, "end_freedom_at": 1, "spare_fields": 2 },
	"stays small": { "grow": false, "end_freedom_at": 0, "spare_fields": 1 },
	"full life": { "grow": true, "end_freedom_at": 0, "spare_fields": 3, "full": true },
	"full life with dues": { "grow": true, "end_freedom_at": 14, "spare_fields": 3, "full": true },
	"careless": { "grow": true, "end_freedom_at": 0, "spare_fields": 1, "full": true, "careless": true },
	"too few fields": { "grow": true, "end_freedom_at": 0, "spare_fields": -2 },
}

## Grain per family that is never sold: enough from summer to the next harvest.
const RESERVE := 24

var chapter: Chapter
## One record per year: { "year", "families", "contentment", "silver" }
var years: Array[Dictionary] = []

var _style: Dictionary
var _data: GameData


## What happened, by kind: "cards", "defeats", "valkas", "robbed", "guests".
var counts := {}


func _init(data: GameData, style: Dictionary, existing: Chapter = null, place := "dykanka", luck := 1) -> void:
	_data = data
	_style = style
	chapter = existing if existing else Chapter.new(data, place, luck)


func play() -> void:
	while not chapter.is_over():
		_decide()
		var events := chapter.advance_day()
		if _style.get("full", false):
			_live_fully(events)
		for event in events:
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


func _live_fully(events: Array[Dictionary]) -> void:
	var s := chapter.settlement
	for event in events:
		if event.kind == Chapter.Valka.EVENT_BACK:
			_count("valkas")
			if event.is_robbed:
				_count("robbed")
	if not chapter.story.open_card.is_empty():
		_answer()
	var is_careless: bool = _style.get("careless", false)
	if s.homeless_families() > 0 or s.calendar.year == chapter.place.start_year:
		return
	if s.count_of("chumak_yard") == 0:
		_build("chumak_yard")
	elif not is_careless and (s.count_of("church") > 0 or s.families < 11):
		for type: String in ["korchma", "watchtower", "sich"]:
			if s.count_of(type) == 0 and s.is_permitted(type) and s.stores.amount("wood") > 50:
				_build(type)
		if s.stores.amount("wood") > 70 and s.count_of("palisade") < s.families / 3:
			_build("palisade")
	var spare := s.stores.amount("grain") - s.families * RESERVE
	var carts := clampi(spare / 20, 0, _data.trade.most_carts)
	if carts > 0 and s.calendar.season in ["summer", "autumn"]:
		if is_careless or chapter.valka.send(carts, true) != chapter.valka.OK:
			chapter.valka.send(carts, false)


## Takes the first choice that is affordable without risk, and faces a threat only if it can be beaten.
func _answer() -> void:
	var card := chapter.story.open_card
	var choices: Array = _data.cards[card].choices
	var best := -1
	var best_worth := -INF
	for i in choices.size():
		var choice: Dictionary = choices[i]
		if chapter.story.can_choose(choice):
			var worth: float = choice.contentment + choice.standing * 2 + choice.families * 8 - choice.loses_percent * float(choice.threat == 0)
			for resource: String in choice.cost:
				worth -= choice.cost[resource] * 20.0 / maxf(20.0, chapter.settlement.stores.amount(resource)) * (0.6 if resource != "silver" else 1.0)
			if choice.guest:
				worth += 6
			if chapter.story.threat_of(choice) > chapter.story.protection():
				worth -= 40
			if _style.get("careless", false):
				worth = -i
			if worth > best_worth:
				best_worth = worth
				best = i
	_count("cards")
	if choices[best].guest:
		_count("guests")
	if chapter.choose(best).is_bad:
		_count("defeats")


func _count(kind: String) -> void:
	counts[kind] = counts.get(kind, 0) + 1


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
