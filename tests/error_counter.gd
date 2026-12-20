class_name ErrorCounter
extends Logger
## Compte les erreurs de script (SCRIPT ERROR) pendant les tests.
## Un test qui « plante » s'arrête au milieu sans échouer ses vérifications :
## le lanceur s'en sert pour le compter comme un échec.

var script_errors: int = 0
var last_message: String = ""


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_SCRIPT:
		script_errors += 1
		last_message = "%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function]
