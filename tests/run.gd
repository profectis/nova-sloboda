extends SceneTree
## Headless test runner. Start it with tools/test.sh or tools/test.ps1.
## Exit code 0 only if at least one test ran and all of them passed.
## With "-- 2/3" it only runs the second of three parts, so that parts can run at the same time.

const TestCase := preload("res://tests/support/test_case.gd")
const ErrorCatcher := preload("res://tests/support/error_catcher.gd")
const TEST_DIR := "res://tests"

var _catcher := ErrorCatcher.new()
var _passed := 0
var _failed := 0


## Runs in the first frame, because nodes only become ready once the tree is live.
func _process(_delta: float) -> bool:
	quit(1) # Stays the result if the runner itself breaks before the end.
	OS.add_logger(_catcher)
	var part := PackedInt32Array([1, 1])
	if not OS.get_cmdline_user_args().is_empty():
		part = Array(OS.get_cmdline_user_args()[0].split("/")).map(func(number: String) -> int: return int(number))
	var number := 0
	for file in DirAccess.get_files_at(TEST_DIR):
		if file.begins_with("test_") and file.ends_with(".gd"):
			number += 1
			if number % part[1] == part[0] % part[1]:
				_run_file(file)
	OS.remove_logger(_catcher)

	print("\n%d passed, %d failed" % [_passed, _failed])
	if _passed + _failed == 0:
		print("NO TESTS FOUND")
	elif _failed == 0:
		print("TESTS OK")
		quit(0)
	return true


func _run_file(file: String) -> void:
	var script := load(TEST_DIR.path_join(file)) as GDScript
	var load_errors := _catcher.take()
	if script == null or not script.can_instantiate() or not load_errors.is_empty():
		_report(file, load_errors if load_errors else PackedStringArray(["cannot load file"]))
		return
	if not script.new() is TestCase:
		_report(file, ["does not extend tests/support/test_case.gd"])
		return

	var count := 0
	for method in script.get_script_method_list():
		if method.name.begins_with("test_"):
			count += 1
			_run_test(script, file, method.name)
	if count == 0:
		_report(file, ["contains no test_ methods"])


func _run_test(script: GDScript, file: String, method: String) -> void:
	var test: TestCase = script.new()
	test.call(method)
	var problems := test.failures + _catcher.take()
	if problems.is_empty() and test.check_count == 0:
		problems.append("checks nothing")
	_report("%s > %s" % [file, method], problems)


func _report(title: String, problems: PackedStringArray) -> void:
	if problems.is_empty():
		_passed += 1
		print("ok    ", title)
		return
	_failed += 1
	print("FAIL  ", title)
	for problem in problems:
		print("      - ", problem)
