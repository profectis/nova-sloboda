extends "res://tests/support/test_case.gd"

const Chapter := preload("res://game/chapter.gd")
const GameData := preload("res://game/game_data.gd")
const Valka := preload("res://game/valka.gd")

var _data := GameData.new()


func _init() -> void:
	_data.load_all()
	_data.cards = {}
	_data.trade.merge({ "cart_load": { "grain": 20 }, "cart_brings": { "salt": 5, "silver": 4 }, "days": 10, "risk_percent": 10,
			"risk_percent_per_cart": 5, "escort_cost": { "silver": 2 }, "escort_risk_percent": -50, "loss_percent": 40 }, true)


func test_reasons_against_a_valka() -> void:
	var chapter := Chapter.new(_data, "dykanka")
	check_eq(chapter.valka.check_send(1, false), Valka.NO_YARD, "without a yard")
	_add_yard(chapter)
	check_eq(chapter.valka.check_send(4, false), Valka.COST, "too much grain")
	check_eq(chapter.valka.check_send(1, true), Valka.COST, "no silver for the escort")
	check_eq(chapter.valka.send(3, false), Valka.OK, "three carts")
	check_eq(chapter.settlement.stores.amount("grain"), 10, "grain left")
	check_eq(chapter.valka.check_send(1, false), Valka.AWAY, "already on the road")
	var winter := Chapter.new(_data, "dykanka")
	_add_yard(winter)
	for day in 90:
		winter.advance_day()
	check_eq(winter.valka.check_send(1, false), Valka.WINTER, "in winter")


func test_safe_and_robbed_valka() -> void:
	for risk: int in [0, 100]:
		var chapter := Chapter.new(_data, "dykanka")
		_add_yard(chapter)
		chapter.valka.send(2, false)
		chapter.valka.risk = risk
		var events: Array[Dictionary] = []
		for day in 10:
			check(chapter.valka.is_away(), "on the road on day %d" % day)
			events.append_array(chapter.advance_day())
		var back := events.filter(func(event: Dictionary) -> bool: return event.kind == Valka.EVENT_BACK)
		check_eq(back.size(), 1, "comes back once")
		check_eq(back[0].is_robbed, risk == 100, "robbed")
		check_eq(back[0].goods, { "salt": 10, "silver": 8 } if risk == 0 else { "salt": 6, "silver": 4 }, "goods with risk %d" % risk)
		check_eq(chapter.settlement.stores.amount("silver"), back[0].goods.silver, "silver in the stores")


func test_risk() -> void:
	var chapter := Chapter.new(_data, "dykanka")
	check_eq([chapter.valka.risk_percent(1, false), chapter.valka.risk_percent(3, false), chapter.valka.risk_percent(3, true)],
			[10, 20, 10], "one cart, three carts, with an escort")
	chapter.settlement.bonus_percent = { Valka.BONUS_RISK: -50 }
	check_eq(chapter.valka.risk_percent(3, true), 5, "with a guide")


func _add_yard(chapter: Chapter) -> void:
	chapter.settlement.add_building("chumak_yard", Vector2i(16, 14))
