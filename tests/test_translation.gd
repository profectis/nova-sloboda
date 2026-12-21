extends "res://tests/support/test_case.gd"

const DraftTranslation := preload("res://game/draft_translation.gd")
## The codex explains the renaming, and two cards quote letters from officials.
const MAY_QUOTE: Array[String] = ["CODEX_MUSCOVY_TEXT", "CARD_LETTER_1721_TEXT", "CARD_SURVEYORS_TEXT"]


func _init() -> void:
	DraftTranslation.replace("uk")
	TranslationServer.set_locale("uk")


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		TranslationServer.set_locale("en")


func test_drafts_are_shown_without_their_mark() -> void:
	check_eq(tr("SEASON_WINTER"), "Зима", "simple text")
	check_eq(tr("NO_SUCH_KEY"), "NO_SUCH_KEY", "missing text")


func test_ukrainian_has_three_plural_forms() -> void:
	for example: Array in [[1, "день"], [2, "дні"], [4, "дні"], [5, "днів"], [11, "днів"], [12, "днів"], [21, "день"], [22, "дні"], [25, "днів"]]:
		var text := tr_n("VALKA_AWAY", "VALKA_AWAY_PLURAL", example[0]).format({ "days": example[0] })
		check_eq(text, "Валка повернеться за %d %s" % example, "%d days" % example[0])


func test_both_languages_are_complete_and_use_the_same_values() -> void:
	var file := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	var head := file.get_csv_line()
	var english := head.find("en")
	var ukrainian := head.find("uk")
	var values := RegEx.create_from_string("\\{\\w+\\}")
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() <= ukrainian or line[0].begins_with("?"):
			continue
		check(not line[ukrainian].is_empty(), "%s has a Ukrainian text" % line[0])
		if not line[english].is_empty():
			var used := []
			for text: String in [line[english], line[ukrainian]]:
				var names := values.search_all(text).map(func(found: RegExMatch) -> String: return found.get_string())
				names.sort()
				used.append(names)
			check_eq(used[1], used[0], "values in " + line[0])
		for forbidden: String in ["Росія", "росій", "москал", "Russia", "Kiev", "Dnepr"]:
			check(line[0] in MAY_QUOTE or not (line[english] + line[ukrainian]).contains(forbidden), "%s does not use %s" % [line[0], forbidden])
