extends RefCounted
## Colour of the light and brightness of the windows over one day in the village.
## The phase of the day runs from 0 (sunrise) to 1 (next sunrise). Only for show:
## a day in the village has nothing to do with the days of the calendar.

const Calendar := preload("res://core/calendar.gd")

const DAY := Color("ffffff")
const WINTER_DAY := Color("eaf0fc")
const GOLDEN := Color("ffe2ba")
const DUSK := Color("c2b0cc")
const NIGHT := Color("707cac")
const DAWN := Color("d2bad0")


## Share of the day between sunrise and sunset.
static func day_share(season: String) -> float:
	match season:
		Calendar.SUMMER: return 0.75
		Calendar.WINTER: return 0.58
		_: return 0.67


## Colour to multiply the world with.
static func tint(phase: float, season: String) -> Color:
	var day := WINTER_DAY if season == Calendar.WINTER else DAY
	var sunset := day_share(season)
	return _between(phase, [[0.0, DAWN], [0.05, day], [sunset - 0.1, day], [sunset - 0.045, GOLDEN],
			[sunset, DUSK], [sunset + 0.05, NIGHT], [0.96, NIGHT], [1.0, DAWN]])


## How strongly windows and fires shine, from 0 to 1.
static func glow(phase: float, season: String) -> float:
	var sunset := day_share(season)
	return _between(phase, [[0.0, 0.5], [0.05, 0.0], [sunset - 0.1, 0.0], [sunset, 0.8],
			[sunset + 0.05, 1.0], [0.96, 1.0], [1.0, 0.5]])


static func _between(phase: float, steps: Array) -> Variant:
	for i in range(1, steps.size()):
		if phase <= steps[i][0]:
			return lerp(steps[i - 1][1], steps[i][1], smoothstep(steps[i - 1][0], steps[i][0], phase))
	return steps[-1][1]
