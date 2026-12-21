extends RefCounted
## Reads JSON data files and checks them against a schema.
## Problems are collected in `errors`, so one run reports all of them.
##
## A schema maps each field to a rule with one of the types below. Numbers can have a limit
## ("min" or "above"), RECORD and RECORDS need the "schema" of their fields. A field is required
## unless its rule has a "default". Unknown fields are errors, which catches typos.

const TEXT := "text"
const NUMBER := "number"
const WHOLE_NUMBER := "whole number"
const FLAG := "flag" ## true or false
const AMOUNTS := "amounts" ## IDs with whole numbers from 0
const CHANGES := "changes" ## IDs with whole numbers, also below 0
const TEXTS := "texts" ## list of texts
const TEXT_BY_ID := "text by id"
const RECORD := "record"
const RECORDS := "records" ## list of records

var errors: PackedStringArray = []


## Reads a file that holds one record.
func read_record(path: String, schema: Dictionary) -> Dictionary:
	var text: Variant = _read_text(path)
	return {} if text == null else record_from_text(text, path, schema)


## Reads a file that holds several records by ID.
func read_table(path: String, schema: Dictionary) -> Dictionary:
	var text: Variant = _read_text(path)
	return {} if text == null else table_from_text(text, path, schema)


func record_from_text(text: String, source: String, schema: Dictionary) -> Dictionary:
	var parsed: Variant = _parse(text, source)
	return {} if parsed == null else _check_record(parsed, source, "", schema)


func table_from_text(text: String, source: String, schema: Dictionary) -> Dictionary:
	var table := {}
	var parsed: Variant = _parse(text, source)
	if parsed == null:
		return table
	if parsed.is_empty():
		add_error(source, "", "has no entries")
	for id: String in parsed:
		table[id] = _check_record(parsed[id], source, id, schema)
	return table


func add_error(source: String, where: String, problem: String) -> void:
	errors.append("%s: %s" % [source, problem] if where.is_empty()
			else "%s: %s %s" % [source, where, problem])


## Returns the content, or null after reporting why it cannot be read.
func _read_text(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		add_error(path, "", "cannot be opened (%s)" % error_string(FileAccess.get_open_error()))
		return null
	return file.get_as_text()


## Returns the top-level object, or null after reporting why there is none.
func _parse(text: String, source: String) -> Variant:
	if text.strip_edges().is_empty():
		add_error(source, "", "is empty")
		return null
	var json := JSON.new()
	if json.parse(text) != OK:
		add_error(source, "", "is not valid JSON, line %d: %s"
				% [json.get_error_line() + 1, json.get_error_message()])
		return null
	if not json.data is Dictionary:
		add_error(source, "", "must be an object in { }")
		return null
	return json.data


func _check_record(value: Variant, source: String, where: String, schema: Dictionary) -> Dictionary:
	if not value is Dictionary:
		add_error(source, where, "must be an object in { }")
		return {}
	var record := {}
	for field: String in schema:
		var field_where := field if where.is_empty() else "%s.%s" % [where, field]
		if value.has(field):
			record[field] = _check_value(value[field], source, field_where, schema[field])
		elif schema[field].has("default"):
			record[field] = schema[field].default
		else:
			add_error(source, field_where, "is missing")
	for field: String in value:
		if not schema.has(field):
			add_error(source, field if where.is_empty() else "%s.%s" % [where, field],
					"is not a known field")
	return record


func _check_value(value: Variant, source: String, where: String, rule: Dictionary) -> Variant:
	match rule.type:
		TEXT:
			return _check_text(value, source, where)
		FLAG:
			if not value is bool:
				add_error(source, where, "must be true or false, got %s" % _show(value))
				return false
			return value
		TEXTS:
			if not value is Array:
				add_error(source, where, "must be a list in [ ]")
				return []
			return range(value.size()).map(func(i: int) -> String:
				return _check_text(value[i], source, "%s[%d]" % [where, i]))
		RECORD:
			return _check_record(value, source, where, rule.schema)
		RECORDS:
			if not value is Array:
				add_error(source, where, "must be a list in [ ]")
				return []
			return range(value.size()).map(func(i: int) -> Dictionary:
				return _check_record(value[i], source, "%s[%d]" % [where, i], rule.schema))
		TEXT_BY_ID:
			if not value is Dictionary:
				add_error(source, where, "must be an object in { }")
				return {}
			var texts := {}
			for id: String in value:
				texts[id] = _check_text(value[id], source, "%s.%s" % [where, id])
			return texts
		AMOUNTS, CHANGES:
			if not value is Dictionary:
				add_error(source, where, "must be an object in { }")
				return {}
			var amounts := {}
			for id: String in value:
				amounts[id] = _check_number(value[id], source, "%s.%s" % [where, id],
						{ "type": WHOLE_NUMBER, "min": 0 } if rule.type == AMOUNTS else { "type": WHOLE_NUMBER })
			return amounts
		_:
			return _check_number(value, source, where, rule)


func _check_text(value: Variant, source: String, where: String) -> String:
	if not value is String or value.strip_edges().is_empty():
		add_error(source, where, "must be a text, got %s" % _show(value))
		return ""
	return value


## JSON only knows floats, so whole numbers are converted to int here.
func _check_number(value: Variant, source: String, where: String, rule: Dictionary) -> Variant:
	var whole: bool = rule.type == WHOLE_NUMBER
	var is_number := value is float or value is int
	if not is_number or (whole and value != floorf(value)):
		add_error(source, where, "must be a %s, got %s" % [rule.type, _show(value)])
		return 0 if whole else 0.0
	if rule.has("min") and value < rule.min:
		add_error(source, where, "must be at least %s, got %s" % [rule.min, _show(value)])
	if rule.has("above") and value <= rule.above:
		add_error(source, where, "must be above %s, got %s" % [rule.above, _show(value)])
	return int(value) if whole else float(value)


## Shows a value the way it is written in the file: 0 instead of 0.0.
func _show(value: Variant) -> String:
	if value is float and value == floorf(value):
		return str(int(value))
	return JSON.stringify(value)
