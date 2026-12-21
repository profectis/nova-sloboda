extends RefCounted
## Turns real time into game days. Speed 0 is pause.

var speed := 0

var _seconds_per_day: float
var _waiting := 0.0


func _init(seconds_per_day: float) -> void:
	_seconds_per_day = seconds_per_day


## Returns how many days have passed since the last call.
func advance(delta: float) -> int:
	_waiting += delta * speed
	var days := floori(_waiting / _seconds_per_day)
	_waiting -= days * _seconds_per_day
	return days
