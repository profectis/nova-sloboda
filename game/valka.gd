extends RefCounted
## The chumak caravan of the settlement: ox carts take grain to the south
## and bring back salt and silver, unless something happens on the way.

const DataReader := preload("res://core/data_reader.gd")
const Settlement := preload("res://core/settlement.gd")

const SAVE_SCHEMA := {
	"carts": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"days_left": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
	"risk": { "type": DataReader.WHOLE_NUMBER, "min": 0 },
}

const BONUS_RISK := "risk"
const EVENT_BACK := "valka_back"

## Refusals.
const OK := ""
const NO_YARD := "no_yard"
const AWAY := "away"
const WINTER := "winter"
const COST := "cost"

var carts := 0 ## On the road, 0 if there is no caravan
var days_left := 0
var risk := 0 ## In percent, fixed on departure

var _rules: Dictionary
var _settlement: Settlement
var _random: RandomNumberGenerator


func _init(rules: Dictionary, settlement: Settlement, random: RandomNumberGenerator) -> void:
	_rules = rules
	_settlement = settlement
	_random = random


func is_away() -> bool:
	return carts > 0


func check_send(count: int, has_escort: bool) -> String:
	if _settlement.count_of(_rules.building) == 0:
		return NO_YARD
	if is_away():
		return AWAY
	if not _settlement.calendar.season in _rules.seasons:
		return WINTER
	return OK if _settlement.stores.can_pay(cost(count, has_escort)) else COST


func send(count: int, has_escort: bool) -> String:
	var reason := check_send(count, has_escort)
	if reason == OK:
		_settlement.stores.pay(cost(count, has_escort))
		carts = count
		days_left = _rules.days
		risk = risk_percent(count, has_escort)
	return reason


## The load and the pay of the escort.
func cost(count: int, has_escort: bool) -> Dictionary:
	var sum := _times(_rules.cart_load, count)
	if has_escort:
		for resource: String in _rules.escort_cost:
			sum[resource] = sum.get(resource, 0) + _rules.escort_cost[resource]
	return sum


func brings(count: int) -> Dictionary:
	return _times(_rules.cart_brings, count)


func risk_percent(count: int, has_escort: bool) -> int:
	var percent: float = _rules.risk_percent + _rules.risk_percent_per_cart * (count - 1)
	if has_escort:
		percent *= (100 + _rules.escort_risk_percent) / 100.0
	return roundi(percent * (100 + _settlement.bonus_percent.get(BONUS_RISK, 0)) / 100.0)


func advance_day() -> Array[Dictionary]:
	if not is_away():
		return []
	days_left -= 1
	if days_left > 0:
		return []
	var goods := brings(carts)
	var is_robbed := _random.randi_range(1, 100) <= risk
	for resource: String in goods:
		if is_robbed:
			goods[resource] = goods[resource] * (100 - _rules.loss_percent) / 100
		goods[resource] = _settlement.stores.add(resource, goods[resource])
	var event := { "kind": EVENT_BACK, "carts": carts, "goods": goods, "is_robbed": is_robbed }
	carts = 0
	return [event]


func to_save() -> Dictionary:
	return { "carts": carts, "days_left": days_left, "risk": risk }


func restore(save: Dictionary) -> void:
	carts = save.carts
	days_left = save.days_left
	risk = save.risk


func _times(goods: Dictionary, count: int) -> Dictionary:
	var sum := {}
	for resource: String in goods:
		sum[resource] = goods[resource] * count
	return sum
