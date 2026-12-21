extends "res://tests/support/test_case.gd"

const Chapter := preload("res://game/chapter.gd")
const GameData := preload("res://game/game_data.gd")
const Story := preload("res://game/story.gd")

const CHOICE := { "text": "X", "result": "GOOD", "cost": {}, "gain": {}, "contentment": 0, "days": 10, "standing": 0, "families": 0,
	"guest": "", "threat": 0, "defeat": "BAD", "loses_percent": 0, "burns": "", "next": "", "next_days": 5 }
const CARD := { "title": "X", "text": "X", "places": [], "seasons": [], "from_year": 0, "to_year": 0, "game_year": 1, "min_families": 0,
	"min_standing": 0, "building": "", "brings_guest": false, "certain": true, "is_sequel": false, "pause_years": 0, "weight": 1.0 }

var _data := GameData.new()


func _init() -> void:
	_data.load_all()


func test_shipped_cards_can_always_be_answered() -> void:
	check(_data.cards.size() >= 15, "there are cards")
	for id: String in _data.cards:
		var card: Dictionary = _data.cards[id]
		check(card.choices.any(func(choice: Dictionary) -> bool: return choice.cost.is_empty() and choice.families == 0),
				id + " has a choice that is always possible")
		for season: String in card.seasons:
			check(season in Chapter.Calendar.SEASONS, "%s: season %s" % [id, season])
		for place: String in card.places:
			check(_data.start_places.has(place), "%s: place %s" % [id, place])
		check(card.building.is_empty() or _data.buildings.has(card.building), id + ": building")
		for choice: Dictionary in card.choices:
			check(choice.threat == 0 or not choice.defeat.is_empty(), id + ": a threat needs a text for defeat")
			check(choice.next.is_empty() or _data.cards[choice.next].is_sequel, id + ": the next card is a sequel")


func test_cards_come_now_and_then_and_wait_for_an_answer() -> void:
	var chapter := Chapter.new(_data, "dykanka", 7)
	var drawn := {}
	var last_day := -100
	for day in 1200:
		for event in chapter.advance_day():
			if event.kind == Story.EVENT_CARD:
				check(day - last_day >= _data.story.certain_after_days, "pause before " + event.card)
				last_day = day
				drawn[event.card] = drawn.get(event.card, 0) + 1
				chapter.choose(_first_choice(chapter))
	var count := 0
	for id: String in drawn:
		count += drawn[id]
	check(count >= 15 and count <= 45, "%d cards in ten years" % count)
	check(drawn.size() >= 8, "%d different cards" % drawn.size())
	var silent := Chapter.new(_data, "dykanka", 7)
	var cards := 0
	for day in 300:
		cards += silent.advance_day().filter(func(event: Dictionary) -> bool: return event.kind == Story.EVENT_CARD).size()
	check_eq(cards, 1, "only one card without an answer")


func test_conditions_of_a_card() -> void:
	for example: Array in [[{}, true], [{ "seasons": ["winter"] }, false], [{ "seasons": ["spring"] }, true], [{ "from_year": 1659 }, false],
			[{ "to_year": 1657 }, false], [{ "game_year": 2 }, false], [{ "min_families": 7 }, false], [{ "min_standing": 1 }, false],
			[{ "building": "church" }, false], [{ "building": "khata" }, true], [{ "places": ["elsewhere"] }, false], [{ "is_sequel": true }, false]]:
		var chapter := _chapter_with({ "only": _card(example[0], [{}]) })
		_wait(chapter, 20)
		check_eq(chapter.story.open_card == "only", example[1], "card with %s comes" % example[0])


func test_choice_changes_the_settlement() -> void:
	var chapter := _chapter_with({ "only": _card({}, [{ "cost": { "grain": 5 }, "gain": { "silver": 3 }, "contentment": 6, "standing": 2 },
			{ "cost": { "silver": 99 } }, { "families": 1 }]) })
	_wait(chapter, 10)
	var choices: Array = _data.cards.only.choices
	check_eq(choices.map(chapter.story.can_choose), [true, false, false], "possible choices")
	var grain := chapter.settlement.stores.amount("grain")
	check_eq(chapter.choose(0).text, "GOOD", "text")
	check_eq(chapter.settlement.stores.amount("grain"), grain - 5, "grain")
	check_eq(chapter.settlement.stores.amount("silver"), 3, "silver")
	check_eq(chapter.settlement.contentment_points().mood, 6, "mood")
	check_eq(chapter.story.standing, 2, "standing")
	_wait(chapter, 50)
	check_eq(chapter.story.open_card, "", "the card comes only once")


func test_threats_become_bolder_with_the_years() -> void:
	var chapter := _chapter_with({ "only": _card({}, [{ "threat": 10 }]) })
	var choice: Dictionary = { "threat": 10 }
	check_eq(chapter.story.threat_of(choice), 10, "first year")
	chapter.settlement.calendar.elapsed_days = 5 * 4 * chapter.settlement.calendar.days_per_season
	var percent: int = chapter.place.danger_percent_per_year
	check(percent > 0, "danger grows")
	check_eq(chapter.story.threat_of(choice), ceili(10 * (100 + 5 * percent) / 100.0), "sixth year")


func test_threat_is_measured_against_the_protection() -> void:
	for threat: int in [1, 2]: # Six families alone are worth 1.
		var chapter := _chapter_with({ "only": _card({}, [{ "threat": threat, "loses_percent": 50, "burns": "khata", "gain": { "silver": 1 } }]) })
		_wait(chapter, 10)
		var outcome := chapter.choose(0)
		var is_beaten := threat == 1
		check_eq(outcome.is_bad, not is_beaten, "defeat with threat %d" % threat)
		check_eq(outcome.text, "GOOD" if is_beaten else "BAD", "text")
		check_eq(chapter.settlement.count_of("khata"), 3 if is_beaten else 2, "khaty left")
		check_eq(outcome.lost.is_empty(), is_beaten, "nothing lost")
		check_eq(chapter.settlement.stores.amount("silver"), 1 if is_beaten else 0, "silver")


func test_sequel_follows_a_choice() -> void:
	var chapter := _chapter_with({ "first": _card({}, [{ "next": "second", "next_days": 9 }]), "second": _card({ "is_sequel": true }, [{}]) })
	_wait(chapter, 10)
	chapter.choose(0)
	_wait(chapter, 8)
	check_eq(chapter.story.open_card, "", "too early")
	_wait(chapter, 1)
	check_eq(chapter.story.open_card, "second", "card after nine days")


func test_guest_brings_a_bonus_and_may_stay() -> void:
	for standing: int in [0, 20]:
		var chapter := _chapter_with({ "only": _card({}, [{ "guest": "horse_breeder" }]) })
		_wait(chapter, 10)
		chapter.choose(0)
		chapter.story.standing = standing
		chapter.settlement.add_building("khata", Vector2i(16, 14))
		chapter.settlement.families = 3
		check_eq(chapter.settlement.permits, ["livestock"] as Array[String], "permits")
		chapter.story._welcome("smith", 5)
		check_eq(chapter.settlement.cost_of("khata"), { "wood": 9 }, "cheaper with a smith")
		_wait(chapter, 5)
		check_eq(chapter.story.guest, "", "guest has left")
		check_eq(chapter.settlement.cost_of("khata"), { "wood": 12 }, "normal cost")
		check_eq(chapter.settlement.families, 4 if standing == 20 else 3, "families with standing %d" % standing)


func _first_choice(chapter: Chapter) -> int:
	var choices: Array = _data.cards[chapter.story.open_card].choices
	for i in choices.size():
		if chapter.story.can_choose(choices[i]):
			return i
	return -1


func _card(fields: Dictionary, choices: Array) -> Dictionary:
	return CARD.merged(fields, true).merged({ "choices": choices.map(func(choice: Dictionary) -> Dictionary: return CHOICE.merged(choice, true)) })


func _chapter_with(cards: Dictionary) -> Chapter:
	_data.cards = cards
	return Chapter.new(_data, "dykanka")


func _wait(chapter: Chapter, days: int) -> void:
	for day in days:
		chapter.advance_day()
