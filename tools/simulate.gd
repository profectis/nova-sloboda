extends SceneTree
## Plays the first year of Dykanka with fixed plans, all ten years with several styles and
## each start place with cards and trade, and prints the results.
## Use it after changing values in data/:
##   godot --headless --path . --script res://tools/simulate.gd
## Parts can run at the same time, with the names behind "--": year, styles or the ID of a start place, for example
##   godot --headless --path . --script res://tools/simulate.gd -- year poltava

const GameData := preload("res://game/game_data.gd")
const SteadyPlayer := preload("res://tests/support/steady_player.gd")
const ScriptedPlayer := preload("res://tests/support/scripted_player.gd")


func _process(_delta: float) -> bool:
	var data := GameData.new()
	data.load_all()
	if not data.errors.is_empty():
		print("\n".join(data.errors))
		quit(1)
		return true
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "year" in parts:
		_play_first_year(data)
	if parts.is_empty() or "styles" in parts:
		_play_styles(data)
	for place: String in data.start_places:
		if parts.is_empty() or place in parts:
			_play_place(data, place)
	return true


func _play_first_year(data: GameData) -> void:
	print("%-15s %8s %6s %5s   %s" % ["plan", "families", "grain", "wood", "what went wrong"])
	for plan: String in ScriptedPlayer.PLANS:
		var result := ScriptedPlayer.play(data, ScriptedPlayer.PLANS[plan])
		var settlement: ScriptedPlayer.Settlement = result.chapter.settlement
		var problems := PackedStringArray()
		for event: Dictionary in result.events:
			if event.kind == "warning" or event.kind == "family_left":
				problems.append("%s %s (%s)" % ["-1" if event.kind == "family_left" else "warning", event.trouble, event.date])
			elif event.kind == "harvest" and event.spoiled.get("grain", 0) > 0:
				problems.append("%d grain spoiled" % event.spoiled.grain)
		print("%-15s %8d %6d %5d   %s" % [plan, settlement.families, settlement.stores.amount("grain"),
				settlement.stores.amount("wood"), ", ".join(problems)])


func _play_styles(data: GameData) -> void:
	print("\n%-20s %s" % ["ten years", "families / contentment / silver in each spring"])
	for style: String in SteadyPlayer.STYLES:
		var player := SteadyPlayer.new(data, SteadyPlayer.STYLES[style])
		player.play()
		var years := PackedStringArray()
		for year in player.years:
			years.append("%2d/%2d/%d" % [year.families, year.contentment, year.silver])
		print("%-20s %s   left: %s" % [style, "  ".join(years), player.chapter.left])


func _play_place(data: GameData, place: String) -> void:
	for style: String in ["full life", "careless"]:
		print("\n%s, %s: families / contentment / silver at the end, for four different chances" % [place, style])
		for luck in range(1, 5):
			var player := SteadyPlayer.new(data, SteadyPlayer.STYLES[style], null, place, luck)
			player.play()
			var s := player.chapter.settlement
			print("%2d/%2d/%3d  protection %2d, standing %2d, church %d, %s   left: %s" % [s.families, s.contentment,
					s.stores.amount("silver"), player.chapter.story.protection(), player.chapter.story.standing,
					s.count_of("church"), player.counts, player.chapter.left])
