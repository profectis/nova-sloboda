extends RefCounted
## Stored goods in whole units. No amount goes below 0 or above the capacity,
## which applies to each resource on its own. Some need no room, such as money.

var capacity: int

var _amounts := {}
var _unlimited: Array


func _init(new_capacity: int, unlimited: Array = []) -> void:
	capacity = new_capacity
	_unlimited = unlimited


func amount(resource: String) -> int:
	return _amounts.get(resource, 0)


## Stores as much as fits and returns how much that was. The rest spoils.
func add(resource: String, count: int) -> int:
	var stored := count if needs_no_room(resource) else clampi(capacity - amount(resource), 0, count)
	_amounts[resource] = amount(resource) + stored
	return stored


func needs_no_room(resource: String) -> bool:
	return resource in _unlimited


## Takes as much as there is and returns how much that was.
func take(resource: String, count: int) -> int:
	var taken := mini(amount(resource), count)
	_amounts[resource] = amount(resource) - taken
	return taken


func can_pay(cost: Dictionary) -> bool:
	for resource: String in cost:
		if amount(resource) < cost[resource]:
			return false
	return true


## Takes the whole cost, or nothing if something is missing.
func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	for resource: String in cost:
		take(resource, cost[resource])
	return true


func all_amounts() -> Dictionary:
	return _amounts.duplicate()


## Replaces everything, regardless of the capacity.
func set_amounts(amounts: Dictionary) -> void:
	_amounts = amounts.duplicate()


func copy() -> RefCounted:
	var other: RefCounted = get_script().new(capacity, _unlimited)
	other._amounts = _amounts.duplicate()
	return other
