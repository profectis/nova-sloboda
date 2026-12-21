extends RefCounted
## What happens to people: cards with a decision, guests and the standing with the Sich.
## At most one card is open. Without an answer nothing else happens, but the days go on.

const Calendar := preload("res://core/calendar.gd")
const DataReader := preload("res://core/data_reader.gd")
const GameData := preload("res://game/game_data.gd")
const Settlement := preload("res://core/settlement.gd")

const SAVE_SCHEMA := {
	"open": { "type": DataReader.TEXTS }, ## Empty or one card
	"last_day": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"next_day": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"seen": { "type": DataReader.AMOUNTS },
	"sequels": { "type": DataReader.AMOUNTS },
	"standing": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"guest": { "type": DataReader.TEXTS }, ## Empty or one guest
	"guest_days": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
}

const EVENT_CARD := "card"
const EVENT_GUEST_LEFT := "guest_left"
const EVENT_GUEST_STAYED := "guest_stayed"

var open_card := "" ## ID of the card that waits for an answer
var standing := 0 ## With the Sich
var guest := "" ## ID of the Cossack who stays here at the moment
var guest_days := 0 ## Days until the guest moves on

var _data: GameData
var _place: String
var _settlement: Settlement
var _random: RandomNumberGenerator
var _first_year: int
var _last_day := 0
var _next_day: int
var _seen := {} ## Card and the day it was drawn last
var _sequels := {} ## Card and the day it is due


func _init(data: GameData, place: String, settlement: Settlement, random: RandomNumberGenerator) -> void:
	_data = data
	_place = place
	_settlement = settlement
	_random = random
	_first_year = settlement.calendar.year
	_next_day = data.story.first_day


## Call this after the day of the settlement. Returns events like Settlement.advance_day().
func advance_day() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not guest.is_empty():
		guest_days -= 1
		if guest_days <= 0:
			events.append(_say_goodbye())
	if open_card.is_empty():
		open_card = _draw_card()
		if not open_card.is_empty():
			_last_day = _today()
			_next_day = _today() + _data.story.days_between
			_seen[open_card] = _today()
			_sequels.erase(open_card)
			events.append({ "kind": EVENT_CARD, "card": open_card })
	return events


## The defence of the settlement, with help from the Sich if the standing is high.
func protection() -> int:
	return _settlement.defence() + (_data.story.help_defence if has_help() else 0)


func has_help() -> bool:
	return standing >= _data.story.help_standing


## How much protection it takes to beat the threat of a choice this year.
func threat_of(choice: Dictionary) -> int:
	var years := _settlement.calendar.year - _first_year
	return ceili(choice.threat * (100 + _data.start_places[_place].danger_percent_per_year * years) / 100.0)


func can_choose(choice: Dictionary) -> bool:
	if choice.families > _settlement.free_homes():
		return false
	if choice.families < 0 and _settlement.families + choice.families < _data.economy.loyal_families:
		return false
	return _settlement.stores.can_pay(choice.cost)


## Carries out a choice of the open card. Returns { "text": key or empty, "is_bad", "lost", "burned" }.
func choose(index: int) -> Dictionary:
	var choice: Dictionary = _data.cards[open_card].choices[index]
	assert(can_choose(choice))
	open_card = ""
	var outcome := { "text": choice.result, "is_bad": false, "lost": {}, "burned": "" }
	if threat_of(choice) > protection():
		outcome.text = choice.defeat
		outcome.is_bad = true
		_settlement.add_mood(-_data.story.defeat_contentment, _data.story.defeat_days)
	_settlement.stores.pay(choice.cost)
	if choice.threat == 0 or outcome.is_bad: # A beaten threat does no damage.
		outcome.lost = _settlement.lose_share(choice.loses_percent)
		outcome.burned = _burn(choice.burns)
	if not outcome.is_bad:
		for resource: String in choice.gain:
			_settlement.stores.add(resource, choice.gain[resource])
		_settlement.add_mood(choice.contentment, choice.days)
		standing = clampi(standing + choice.standing, 0, _data.story.most_standing)
	_settlement.families += choice.families
	if not choice.guest.is_empty():
		_welcome(choice.guest, _data.story.guest_days)
		var permit: String = _data.guests[choice.guest].permit
		if not permit.is_empty() and not permit in _settlement.permits:
			_settlement.permits.append(permit)
	if not choice.next.is_empty():
		_sequels[choice.next] = _today() + choice.next_days
	return outcome


func to_save() -> Dictionary:
	return {
		"open": [open_card] if open_card else [], "last_day": _last_day, "next_day": _next_day,
		"seen": _seen.duplicate(), "sequels": _sequels.duplicate(), "standing": standing,
		"guest": [guest] if guest else [], "guest_days": guest_days,
	}


## Cards and guests that no longer exist are left out.
func restore(save: Dictionary) -> void:
	open_card = save.open[0] if save.open and _data.cards.has(save.open[0]) else ""
	_last_day = save.last_day
	_next_day = save.next_day
	_seen = save.seen.duplicate()
	_sequels = save.sequels.duplicate()
	standing = save.standing
	if save.guest and _data.guests.has(save.guest[0]):
		_welcome(save.guest[0], save.guest_days)


func _today() -> int:
	return _settlement.calendar.elapsed_days


## Sequels and historical events come first, then one of the others by chance.
func _draw_card() -> String:
	if _today() < _last_day + _data.story.certain_after_days:
		return ""
	for id: String in _sequels:
		if _sequels[id] <= _today():
			return id
	var possible: Array[String] = []
	var weights := PackedFloat32Array()
	for id: String in _data.cards:
		if _is_possible(id):
			if _data.cards[id].certain:
				return id
			possible.append(id)
			weights.append(_data.cards[id].weight)
	if possible.is_empty() or _today() < _next_day or _random.randi_range(1, 100) > _data.story.chance_percent:
		return ""
	return possible[_random.rand_weighted(weights)]


func _is_possible(id: String) -> bool:
	var card: Dictionary = _data.cards[id]
	var calendar := _settlement.calendar
	if card.is_sequel or _is_too_soon(id, card.pause_years):
		return false
	if card.places and not _place in card.places or card.seasons and not calendar.season in card.seasons:
		return false
	if calendar.year < card.from_year or card.to_year > 0 and calendar.year > card.to_year:
		return false
	if calendar.year - _first_year + 1 < card.game_year or _settlement.families < card.min_families:
		return false
	if not card.building.is_empty() and _settlement.count_of(card.building) == 0:
		return false
	if card.brings_guest and not guest.is_empty():
		return false
	return standing >= card.min_standing


## Cards without a pause come only once.
func _is_too_soon(id: String, pause_years: int) -> bool:
	if not _seen.has(id):
		return false
	var days: int = pause_years * _settlement.calendar.days_per_season * Calendar.SEASONS.size()
	return days == 0 or _today() < _seen[id] + days - _settlement.calendar.days_per_season


## The newest building of this type burns down. The last one is spared.
func _burn(type: String) -> String:
	if type.is_empty() or _settlement.count_of(type) < 2:
		return ""
	var burning := {}
	for building in _settlement.buildings:
		if building.type == type:
			burning = building
	_settlement.remove(burning)
	return type


func _welcome(id: String, days: int) -> void:
	guest = id
	guest_days = days
	_settlement.bonus_percent = _data.guests[id].bonus_percent.duplicate()


## Guests settle down if the Sich thinks highly of the place and there is a home.
func _say_goodbye() -> Dictionary:
	var stays: bool = standing >= _data.story.stay_standing and _settlement.free_homes() > 0
	var event := { "kind": EVENT_GUEST_STAYED if stays else EVENT_GUEST_LEFT, "guest": guest }
	guest = ""
	guest_days = 0
	_settlement.bonus_percent = {}
	if stays:
		_settlement.families += 1
	return event
