extends "res://tests/support/test_case.gd"

const Stores := preload("res://core/stores.gd")
const Flow := preload("res://core/flow.gd")


func test_surplus_spoils_at_the_capacity() -> void:
	var stores := Stores.new(70)
	check_eq(stores.add("grain", 50), 50, "first delivery fits")
	check_eq(stores.add("grain", 50), 20, "second delivery fits partly")
	check_eq(stores.amount("grain"), 70, "grain")
	check_eq(stores.add("wood", 70), 70, "each resource has its own space")


func test_amounts_never_go_negative() -> void:
	var stores := Stores.new(70)
	stores.add("grain", 5)
	check_eq(stores.take("grain", 8), 5, "taken")
	check_eq(stores.amount("grain"), 0, "grain")
	check_eq(stores.take("wood", 1), 0, "taking an unknown resource")


func test_stock_above_a_reduced_capacity_stays() -> void:
	var stores := Stores.new(70)
	stores.add("grain", 70)
	stores.capacity = 50
	check_eq(stores.add("grain", 5), 0, "stored")
	check_eq(stores.amount("grain"), 70, "grain")


func test_paying_is_all_or_nothing() -> void:
	var stores := Stores.new(70)
	stores.add("wood", 10)
	check_eq(stores.pay({ "wood": 5, "grain": 1 }), false, "pay without grain")
	check_eq(stores.amount("wood"), 10, "wood after failed payment")
	check_eq(stores.pay({ "wood": 10 }), true, "pay exact amount")
	check_eq(stores.amount("wood"), 0, "wood after payment")


func test_copy_is_independent() -> void:
	var stores := Stores.new(70)
	stores.add("wood", 10)
	var other := stores.copy()
	other.take("wood", 10)
	check_eq(stores.amount("wood"), 10, "wood in the original")


func test_flow_adds_up_exactly_over_a_season() -> void:
	for per_season: int in [0, 1, 7, 20, 36, 95]:
		var flow := Flow.new()
		var total := 0
		for day in 30:
			total += flow.next_day(per_season, 30)
		check_eq(total, per_season, "sum of the days")
