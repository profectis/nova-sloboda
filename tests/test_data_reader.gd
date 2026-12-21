extends "res://tests/support/test_case.gd"

const DataReader := preload("res://core/data_reader.gd")
const SCHEMA := {
	"name": { "type": DataReader.TEXT },
	"size": { "type": DataReader.WHOLE_NUMBER, "min": 1 },
	"speed": { "type": DataReader.NUMBER, "above": 0 },
	"cost": { "type": DataReader.AMOUNTS },
}
const VALID := '{ "name": "A", "size": 2, "speed": 1.5, "cost": { "wood": 3 } }'


func test_valid_record_is_read_with_proper_types() -> void:
	var reader := DataReader.new()
	var record := reader.record_from_text(VALID, "x.json", SCHEMA)
	check_eq(reader.errors, PackedStringArray(), "errors")
	check_eq(record, { "name": "A", "size": 2, "speed": 1.5, "cost": { "wood": 3 } }, "record")
	check_eq(typeof(record.size), TYPE_INT, "type of a whole number")
	check_eq(typeof(record.cost.wood), TYPE_INT, "type of an amount")


func test_wrong_values_are_reported() -> void:
	_check_error('"size": 2', '"size": "2"', 'x.json: size must be a whole number, got "2"')
	_check_error('"size": 2', '"size": 2.5', "x.json: size must be a whole number, got 2.5")
	_check_error('"size": 2', '"size": 0', "x.json: size must be at least 1, got 0")
	_check_error('"speed": 1.5', '"speed": 0', "x.json: speed must be above 0, got 0")
	_check_error('"name": "A"', '"name": " "', 'x.json: name must be a text, got " "')
	_check_error('"wood": 3', '"wood": -1', "x.json: cost.wood must be at least 0, got -1")
	_check_error('{ "wood": 3 }', "3", "x.json: cost must be an object in { }")


func test_missing_and_unknown_fields_are_reported() -> void:
	_check_error('"size": 2, ', "", "x.json: size is missing")
	_check_error('"size": 2', '"size": 2, "sise": 3', "x.json: sise is not a known field")


func test_default_replaces_a_missing_field() -> void:
	var reader := DataReader.new()
	var record := reader.record_from_text("{}", "x.json",
			{ "radius": { "type": DataReader.WHOLE_NUMBER, "default": 4 } })
	check_eq(reader.errors, PackedStringArray(), "errors")
	check_eq(record, { "radius": 4 }, "record")


func test_lists_flags_and_nested_records() -> void:
	var schema := {
		"rows": { "type": DataReader.TEXTS },
		"legend": { "type": DataReader.TEXT_BY_ID },
		"open": { "type": DataReader.FLAG },
		"spots": { "type": DataReader.RECORDS, "schema": { "x": { "type": DataReader.WHOLE_NUMBER } } },
	}
	var reader := DataReader.new()
	var record := reader.record_from_text(
			'{ "rows": ["a"], "legend": { "a": "b" }, "open": true, "spots": [{ "x": 1 }] }', "x.json", schema)
	check_eq(reader.errors, PackedStringArray(), "errors")
	check_eq(record, { "rows": ["a"], "legend": { "a": "b" }, "open": true, "spots": [{ "x": 1 }] }, "record")
	reader.record_from_text(
			'{ "rows": ["a", 1], "legend": { "a": 2 }, "open": 1, "spots": [{ "x": 1 }, {}] }', "x.json", schema)
	check_eq(reader.errors, PackedStringArray([
		"x.json: rows[1] must be a text, got 1", "x.json: legend.a must be a text, got 2",
		"x.json: open must be true or false, got 1", "x.json: spots[1].x is missing",
	]), "errors for wrong values")


func test_broken_files_are_reported() -> void:
	_check_error(VALID, "", "x.json: is empty")
	_check_error(VALID, "[]", "x.json: must be an object in { }")
	var reader := DataReader.new()
	reader.record_from_text('{\n"size": 2,\n"name" "A"\n}', "x.json", SCHEMA)
	check_eq(reader.errors.size(), 1, "number of errors for invalid JSON")
	check("line 3" in reader.errors[0], "error names line 3: " + reader.errors[0])


func test_missing_file_is_reported_once() -> void:
	var reader := DataReader.new()
	check_eq(reader.read_table("res://nowhere.json", SCHEMA), {}, "table")
	check_eq(reader.errors, PackedStringArray(["res://nowhere.json: cannot be opened (File not found)"]), "errors")


func test_table_errors_name_the_entry_and_are_all_collected() -> void:
	var reader := DataReader.new()
	reader.table_from_text('{ "a": %s, "b": {}, "c": 1 }' % VALID, "x.json", SCHEMA)
	check_eq(reader.errors, PackedStringArray([
		"x.json: b.name is missing", "x.json: b.size is missing",
		"x.json: b.speed is missing", "x.json: b.cost is missing",
		"x.json: c must be an object in { }",
	]), "errors")


func test_empty_table_is_reported() -> void:
	var reader := DataReader.new()
	reader.table_from_text("{}", "x.json", SCHEMA)
	check_eq(reader.errors, PackedStringArray(["x.json: has no entries"]), "errors")


## Changes one part of the valid record and expects exactly one error.
func _check_error(part: String, replacement: String, expected: String) -> void:
	var reader := DataReader.new()
	reader.record_from_text(VALID.replace(part, replacement), "x.json", SCHEMA)
	check_eq(reader.errors, PackedStringArray([expected]), "errors for %s" % replacement)
