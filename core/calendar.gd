extends RefCounted
## Game calendar: one tick is one day, a year is four seasons of equal length.
## The year starts in spring, so winter belongs to the year of the harvest before it.

const SPRING := "spring"
const SUMMER := "summer"
const AUTUMN := "autumn"
const WINTER := "winter"
const SEASONS: Array[String] = [SPRING, SUMMER, AUTUMN, WINTER]

## Days since the start of the game. Everything else follows from it.
var elapsed_days := 0

@warning_ignore("integer_division")
var year: int:
	get: return _start_year + elapsed_days / (_days_per_season * SEASONS.size())

@warning_ignore("integer_division")
var season: String:
	get: return SEASONS[elapsed_days / _days_per_season % SEASONS.size()]

## Counts from 1.
var day_of_season: int:
	get: return elapsed_days % _days_per_season + 1

var _start_year: int
var _days_per_season: int


## Starts on the first spring day of start_year.
func _init(start_year: int, days_per_season: int) -> void:
	_start_year = start_year
	_days_per_season = days_per_season


func advance_day() -> void:
	elapsed_days += 1
