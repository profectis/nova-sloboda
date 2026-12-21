extends RefCounted
## Something that walks along a path of world positions.

var position := Vector2.ZERO ## Where the feet are, in world pixels
var path: PackedVector2Array = []
var wait := 0.0 ## Seconds to stand still before anything else happens
var speed := 13.0 ## World pixels per second
var faces_left := false
var is_chumak := false ## A cart of the settlement's own caravan


func is_walking() -> bool:
	return wait <= 0.0 and not path.is_empty()


## Returns true once the walker stands at the end of its path and has waited long enough.
func step(delta: float) -> bool:
	if wait > 0.0:
		wait -= delta
		return false
	var left := speed * delta
	while not path.is_empty() and left > 0.0:
		var way := path[0] - position
		if absf(way.x) > 0.5:
			faces_left = way.x < 0.0
		if way.length() > left:
			position += way.normalized() * left
			return false
		left -= way.length()
		position = path[0]
		path.remove_at(0)
	return path.is_empty()
