class_name SaveStore extends RefCounted
## Formato en disco. Una lectura fallida bloquea la escritura sobre ese archivo.
const VERSION := 1
const SECTION := "partida"

var path: String
var _writable := false
var _legacy := false


func _init(file_path: String) -> void:
	path = file_path


## El llamador solo aplica los datos después de validar el documento entero.
func read(data: Dictionary) -> Error:
	_writable = false
	_legacy = false
	data.clear()
	if not FileAccess.file_exists(path):
		_writable = true
		return ERR_FILE_NOT_FOUND
	var cfg := ConfigFile.new()
	var error := cfg.load(path)
	if error != OK:
		return error
	var version: Variant = cfg.get_value("meta", "version", 0)
	if version is not int or version < 0 or version > VERSION:
		return ERR_FILE_UNRECOGNIZED
	if not cfg.has_section(SECTION):
		return ERR_FILE_CORRUPT
	for field in cfg.get_section_keys(SECTION):
		data[field] = cfg.get_value(SECTION, field)
	if not _valid(data):
		return ERR_FILE_CORRUPT
	if version == 0:
		_migrate_v0(data)
		_legacy = true
	for sheet: Dictionary in data.prints:
		if sheet.get("task_id") is not String:
			return ERR_FILE_CORRUPT
	_writable = true
	return OK


## Los IDs originales coinciden con los nombres antiguos. Solo las impresiones
## dependían además de la ruta virtual del programa.
static func _migrate_v0(data: Dictionary) -> void:
	for sheet: Dictionary in data.prints:
		var task := Task.for_file(sheet.file)
		sheet.task_id = task.id() if task else ""


static func _valid(d: Dictionary) -> bool:
	if d.get("character") is not String or d.character.is_empty():
		return false
	for key: String in ["money", "sheets"]:
		if d.get(key) is not int or d[key] < 0:
			return false
	for key: String in ["tasks", "circuits"]:
		if d.get(key) is not PackedStringArray:
			return false
	var types := {"items": TYPE_INT, "files": TYPE_STRING, "grades": TYPE_INT,
			"boards": TYPE_PACKED_BYTE_ARRAY, "records": TYPE_INT}
	for field: String in types:
		if d.get(field) is not Dictionary:
			return false
		for key: Variant in d[field]:
			if key is not String or typeof(d[field][key]) != types[field]:
				return false
	if d.get("prints") is not Array:
		return false
	for sheet: Variant in d.prints:
		if sheet is not Dictionary or sheet.get("file") is not String or sheet.get("code") is not String or sheet.get("quality") is not int:
			return false
	return true


func write(data: Dictionary) -> Error:
	if not _writable:
		return ERR_FILE_NO_PERMISSION
	if _legacy and not FileAccess.file_exists(path + ".v0.bak"):
		var backup := DirAccess.copy_absolute(path, path + ".v0.bak")
		if backup != OK:
			return backup
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	for field: String in data:
		cfg.set_value(SECTION, field, data[field])
	var error := cfg.save(path + ".tmp")
	if error == OK:
		error = DirAccess.rename_absolute(path + ".tmp", path)
	if error == OK:
		_legacy = false
	return error
