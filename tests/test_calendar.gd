extends "res://tests/support/test_case.gd"

const Calendar := preload("res://core/calendar.gd")
const GameData := preload("res://game/game_data.gd")


func test_starts_on_first_spring_day() -> void:
	_check_date(Calendar.new(1658, 30), 1, "spring", 1658)


func test_season_changes_after_its_last_day() -> void:
	var calendar := Calendar.new(1658, 30)
	_advance(calendar, 29)
	_check_date(calendar, 30, "spring", 1658)
	_advance(calendar, 1)
	_check_date(calendar, 1, "summer", 1658)


func test_seasons_follow_each_other_through_the_year() -> void:
	var calendar := Calendar.new(1658, 30)
	var seen: Array[String] = []
	for i in 5:
		seen.append("%s %d" % [calendar.season, calendar.year])
		_advance(calendar, 30)
	check_eq(seen, ["spring 1658", "summer 1658", "autumn 1658", "winter 1658", "spring 1659"]
			as Array[String], "seasons")


func test_year_changes_after_winter() -> void:
	var calendar := Calendar.new(1658, 30)
	_advance(calendar, 119)
	_check_date(calendar, 30, "winter", 1658)
	_advance(calendar, 1)
	_check_date(calendar, 1, "spring", 1659)


func test_a_whole_chapter_of_ten_years() -> void:
	var calendar := Calendar.new(1658, 30)
	_advance(calendar, 10 * 120)
	_check_date(calendar, 1, "spring", 1668)


func test_season_length_comes_from_the_data() -> void:
	var data := GameData.new()
	data.load_all()
	var calendar := Calendar.new(data.start_places.dykanka.start_year, data.time.days_per_season)
	_check_date(calendar, 1, "spring", 1658)
	_advance(calendar, 4 * data.time.days_per_season)
	_check_date(calendar, 1, "spring", 1659)


func _advance(calendar: Calendar, days: int) -> void:
	for i in days:
		calendar.advance_day()


func _check_date(calendar: Calendar, day: int, season: String, year: int) -> void:
	check_eq("%d %s %d" % [calendar.day_of_season, calendar.season, calendar.year],
			"%d %s %d" % [day, season, year], "date after %d days" % calendar.elapsed_days)
