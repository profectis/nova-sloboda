extends RefCounted
## Spreads an amount per season evenly over its days in whole units.
## The remainder is carried over, so nothing is lost to rounding.

var _rest := 0


func next_day(per_season: int, days_per_season: int) -> int:
	_rest += per_season
	@warning_ignore("integer_division")
	var today := _rest / days_per_season
	_rest %= days_per_season
	return today


func copy() -> RefCounted:
	var other: RefCounted = get_script().new()
	other._rest = _rest
	return other
