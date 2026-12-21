extends Logger
## Collects engine and script errors. A GDScript runtime error only aborts the
## current function, so without this a broken test would look like a passed one.

var _errors: PackedStringArray = []
var _mutex := Mutex.new()


func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	_mutex.lock()
	_errors.append("%s (%s:%d)" % [rationale if rationale else code, file, line])
	_mutex.unlock()


## Returns the errors since the last call and clears them.
func take() -> PackedStringArray:
	_mutex.lock()
	var taken := _errors.duplicate()
	_errors.clear()
	_mutex.unlock()
	return taken
