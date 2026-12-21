extends RefCounted
## Base for all tests. A test file is tests/test_*.gd, extends this script,
## and every method starting with "test_" runs on a fresh instance.

var failures: PackedStringArray = []
var check_count := 0


func check(condition: bool, message: String) -> void:
	check_count += 1
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	# Compare types first: GDScript raises an error for e.g. "1" == 1.
	var same: bool = typeof(actual) == typeof(expected) and actual == expected
	check(same, "%s: expected %s, got %s" % [message, var_to_str(expected), var_to_str(actual)])
