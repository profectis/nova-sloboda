extends "res://tests/support/test_case.gd"
## Guards the version pinning and the layout of the translation table.


func test_project_uses_pinned_godot_version() -> void:
	var pinned := FileAccess.get_file_as_string("res://.godot-version").strip_edges()
	var features: PackedStringArray = ProjectSettings.get_setting("application/config/features")
	var info := Engine.get_version_info()
	check_eq("%s.%s" % [pinned.get_slice(".", 0), pinned.get_slice(".", 1)], features[0],
			"config/features matches .godot-version")
	check(info.string.replace("-", ".").begins_with(pinned),
			"running engine %s is %s" % [info.string, pinned])


func test_translation_table_has_expected_columns() -> void:
	var file := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	check(file != null, "locale/strings.csv can be opened")
	if file:
		check_eq(",".join(file.get_csv_line()), "keys,?plural,en,uk", "header of locale/strings.csv")
