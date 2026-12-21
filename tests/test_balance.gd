extends "res://tests/support/test_case.gd"
## Plays with the real values from data/. If a change breaks one of these,
## tools/simulate.gd shows what happened.

const GameData := preload("res://game/game_data.gd")
const ScriptedPlayer := preload("res://tests/support/scripted_player.gd")
const SteadyPlayer := preload("res://tests/support/steady_player.gd")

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


func test_a_steady_player_grows_without_losing_anyone() -> void:
	var player := _play_chapter("free no more at 18")
	check(player.chapter.settlement.families >= 20, "families: %d" % player.chapter.settlement.families)
	check_eq(player.chapter.left, {}, "families that left")


func test_ending_the_freedom_is_a_real_choice() -> void:
	var never := _play_chapter("steady growth").chapter.settlement.families
	var at_once := _play_chapter("dues from the start").chapter.settlement.families
	var later := _play_chapter("free no more at 18").chapter.settlement.families
	check(later > never and later > at_once, "never %d, at once %d, later %d" % [never, at_once, later])


func test_staying_small_is_possible() -> void:
	check_eq(_play_chapter("stays small").chapter.settlement.families, 6, "families")


func test_too_few_fields_cost_families() -> void:
	check(not _play_chapter("too few fields").chapter.left.is_empty(), "families leave")


func test_a_bad_first_winter_can_be_made_up_for() -> void:
	for plan: String in ["no granary", "one field", "no houses"]:
		var chapter: ScriptedPlayer.Chapter = ScriptedPlayer.play(_data, ScriptedPlayer.PLANS[plan]).chapter
		var after_winter := chapter.settlement.families
		var player := SteadyPlayer.new(_data, SteadyPlayer.STYLES["free no more at 18"], chapter)
		player.play()
		check(chapter.settlement.families >= 12, "%s: %d families after the winter, %d at the end"
				% [plan, after_winter, chapter.settlement.families])


func _play_chapter(style: String) -> SteadyPlayer:
	var player := SteadyPlayer.new(_data, SteadyPlayer.STYLES[style])
	player.play()
	return player
