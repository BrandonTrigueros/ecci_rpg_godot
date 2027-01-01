class_name SaveStore extends RefCounted
## Formato en disco. Una lectura fallida bloquea la escritura sobre ese archivo.
const VERSION := 4
const SECTION := "partida"

var path: String
var _writable := false
var _legacy := -1


func _init(file_path: String) -> void:
	path = file_path


## El llamador solo aplica los datos después de validar el documento entero.
func read(data: Dictionary) -> Error:
	_writable = false
	_legacy = -1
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
	if data.get("facts", {}) is not Dictionary or not _valid(data):
		return ERR_FILE_CORRUPT
	if version == 0:
		_migrate_v0(data)
	if version < 2:
		data.party = Party.new().snapshot()
		data.episode = LastSheet.new().snapshot()
		_legacy = version
	if version in [2, 3] and data.get("party") is Dictionary and data.party.get("positions") is Dictionary:
		_legacy = version
		_relocate(data.party.positions)
	if data.get("party") is not Dictionary or not Party.valid(data.party, data.character):
		return ERR_FILE_CORRUPT
	if data.get("episode") is not Dictionary or not LastSheet.valid(data.episode):
		return ERR_FILE_CORRUPT
	if version == 2:
		for spot: Dictionary in data.party.positions.values():
			spot.at = _compact_position(spot.floor, spot.at)
	var submissions := 0
	for sheet: Dictionary in data.prints:
		if sheet.get("task_id") is not String or sheet.get("episode", false) is not bool:
			return ERR_FILE_CORRUPT
		if sheet.get("episode", false):
			if sheet.task_id != LastSheet.TASK:
				return ERR_FILE_CORRUPT
			submissions += 1
	if submissions != (1 if data.episode.step == "review" else 0):
		return ERR_FILE_CORRUPT
	_writable = true
	return OK


## El destino histórico de la v4 es fijo incluso si los locales vuelven al juego.
static func _relocate(positions: Dictionary) -> void:
	for id: String in LastSheet.FRIENDS:
		var spot: Variant = positions.get(id)
		if spot is Dictionary and spot.get("floor") in ["food", "chou", "lucy", "subway"] \
				and spot.get("at") is Vector3 and spot.at.is_finite() and spot.get("room") is String:
			spot.floor = "campus"
			spot.at = Vector3(24.5 + LastSheet.FRIENDS.find(id), 0, 15)
			spot.room = "Parada del bus interno"


## El mobiliario se desplaza con su pared. Solo se comprime el centro libre.
static func _compact_position(level: String, at: Vector3) -> Vector3:
	if level == "campus":
		# Dos árboles nuevos en el césped. Dejá libre el paso hacia la acera.
		for trunk: Vector2 in [Vector2(10.7,10.5), Vector2(26.4,8.45)]:
			if absf(at.x-trunk.x) < 1.22 and absf(at.z-trunk.y) < 1.0:
				at.z = trunk.y + 1.05
	if level not in ["first", "second"] or at.x < 0:
		return at
	if level == "second" and at.x >= 82:
		at.z -= 2
	elif at.z >= 7:
		if level == "first" and at.z < 28 and at.x < 7:
			at.x += 1.0 - smoothstep(2.9, 5.4, at.x)
		at.z -= 2
	elif at.z >= 0:
		at.z -= 2.0 * clampf((at.z - 1.9) / 3.2, 0, 1)
	elif level == "first" and at.z >= -18 and at.x >= 75:
		if at.x < 82:
			at.x -= smoothstep(78.5, 81.0, at.x)
		if at.x >= 81 and at.z < -11:
			at.z -= 2.0 * clampf((at.z + 16.1) / 3.2, 0, 1)
	return at


## Los IDs originales coinciden con los nombres antiguos. Solo las impresiones
## dependían además de la ruta virtual del programa.
static func _migrate_v0(data: Dictionary) -> void:
	for sheet: Dictionary in data.prints:
		var task := Task.for_file(sheet.file)
		sheet.task_id = task.id() if task else ""


static func _valid(d: Dictionary) -> bool:
	if d.get("character") not in LastSheet.FRIENDS:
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
	var original := path + ".v%d.bak" % _legacy
	if _legacy >= 0 and not FileAccess.file_exists(original):
		var backup := DirAccess.copy_absolute(path, original)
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
		_legacy = -1
	return error
