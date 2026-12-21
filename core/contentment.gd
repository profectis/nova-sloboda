extends RefCounted
## What makes families content. Each need adds points when it is met and costs points
## when it is not. The sum is where the contentment of the settlement moves to.

const HOME := "home"
const FOOD := "food"
const WARMTH := "warmth"
const COMMUNITY := "community"
const FREEDOM := "freedom"
const NEEDS: Array[String] = [HOME, FOOD, WARMTH, COMMUNITY, FREEDOM]
const MOOD := "mood" ## Passing joys and worries, not a need of its own

const HIGHEST := 100


## `met` tells for each need whether it is met. Returns the points of each need.
## A community building is only missed in a larger settlement, and the more so the larger it is.
static func points(met: Dictionary, families: int, rules: Dictionary) -> Dictionary:
	var result := {}
	for need in NEEDS:
		if met[need]:
			result[need] = rules[need + "_met"]
		elif need == COMMUNITY:
			var missing := maxi(0, families - rules.community_expected_above)
			result[need] = -mini(rules.community_missing_max, missing * rules.community_missing_per_family)
		else:
			result[need] = -rules[need + "_missing"]
	return result


static func target(need_points: Dictionary, rules: Dictionary) -> int:
	var sum: int = rules.base
	for need: String in need_points:
		sum += need_points[need]
	return clampi(sum, 0, HIGHEST)
