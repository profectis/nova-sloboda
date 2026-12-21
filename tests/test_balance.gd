extends "res://tests/support/test_case.gd"
## Plays the first year with the real values from data/. If a change breaks one of these,
## tools/simulate.gd shows what happened.

const GameData := preload("res://game/game_data.gd")
const ScriptedPlayer := preload("res://tests/support/scripted_player.gd")

var _data := GameData.new()


func _init() -> void:
	_data.load_all()


func test_good_play_brings_all_families_through_the_winter() -> void:
	check_eq(_families_after("good play"), 6, "families")


func test_the_order_of_a_good_plan_does_not_matter() -> void:
	check_eq(_families_after("houses first"), 6, "families")


func test_every_part_of_the_plan_is_needed() -> void:
	for plan: String in ["no granary", "one field", "no fields", "no woodcutter", "no houses", "nothing"]:
		var families := _families_after(plan)
		check(families < 6, "%s loses families, %d stayed" % [plan, families])


func test_doing_nothing_loses_most_families() -> void:
	check(_families_after("nothing") <= 2, "at most 2 families stay")


func test_a_woodcutter_is_always_possible_without_wood() -> void:
	check_eq(_data.buildings.woodcutter.cost, {}, "cost, otherwise players can get stuck")


func _families_after(plan: String) -> int:
	return ScriptedPlayer.play(_data, ScriptedPlayer.PLANS[plan]).chapter.settlement.families
