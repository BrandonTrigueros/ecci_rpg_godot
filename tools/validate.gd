extends Node
## Revisa el juego completo sin abrirlo:
##   godot --headless --path . res://tools/validate.tscn
## Para revisar solo unas partes, se nombran al final: `-- mapa tareas`.

const PARTS: Dictionary[String, String] = {
	"contenido": "res://tools/checks/check_content.gd",
	"tareas": "res://tools/checks/check_tasks.gd",
	"mapa": "res://tools/checks/check_map.gd",
	"recorrido": "res://tools/checks/check_walk.gd",
	"guardado": "res://tools/checks/check_save.gd",
	"campus": "res://tools/checks/check_campus.gd",
	"episodio": "res://tools/checks/check_episode.gd",
	"partida": "res://tools/checks/check_play.gd",
}


## Los errores de Godot y de los scripts también cuentan como fallos.
class ErrorCatcher extends Logger:
	var messages: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			messages.append("%s:%d %s" % [file, line, rationale if rationale else code])


func _ready() -> void:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	Progress.saving = false
	Progress.reset()
	var names := OS.get_cmdline_user_args()
	var failed := false
	for part: String in names if names else PackedStringArray(PARTS.keys()):
		if not PARTS.has(part):
			printerr("Grupo de pruebas desconocido: %s" % part)
			get_tree().quit(1)
			return
		var script := load(PARTS[part]) as GDScript
		if not script or not script.can_instantiate():
			printerr("No se pudo cargar la validación de %s" % part)
			get_tree().quit(1)
			return
		var check: Check = script.new()
		add_child(check)
		@warning_ignore("redundant_await")
		await check.run()
		check.errors.append_array(catcher.messages)
		catcher.messages.clear()
		for warning in check.warnings:
			print("Aviso: %s" % warning)
		for error in check.errors:
			print("x %s" % error)
		print("%s: %s" % [part, "%d errores" % check.errors.size() if check.errors else "OK"])
		failed = failed or not check.errors.is_empty()
		check.queue_free()
		await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
