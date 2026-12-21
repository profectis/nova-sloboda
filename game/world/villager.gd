extends "res://game/world/walker.gd"
## One of the two people who stand for a family.

const HOME := "home"
const WORK := "work"
const VISIT := "visit"
const ROAD := "road" ## Leaves the settlement for good

var family := 0
var is_worker := false ## The other one keeps the house and visits people
var errand := HOME
var has_roof := false ## Goes inside at home
var is_setting_off := false ## Still at home until the wait is over
var workplace := {} ## Building or empty
var delay := 0.0 ## Share of the day this person is later than others


func is_inside() -> bool:
	return has_roof and (path.is_empty() if errand == HOME else is_setting_off and wait > 0.0)


func is_working() -> bool:
	return errand == WORK and not is_setting_off and (path.is_empty() or wait > 0.0)
