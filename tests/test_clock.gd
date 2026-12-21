extends "res://tests/support/test_case.gd"

const Clock := preload("res://core/clock.gd")


func test_days_follow_real_time_and_speed() -> void:
	var clock := Clock.new(3.0)
	check_eq(clock.advance(10.0), 0, "days while paused")
	clock.speed = 1
	check_eq(clock.advance(2.0), 0, "days after 2 seconds")
	check_eq(clock.advance(1.0), 1, "days after 3 seconds")
	clock.speed = 4
	check_eq(clock.advance(3.0), 4, "days in 3 seconds at 4x")
