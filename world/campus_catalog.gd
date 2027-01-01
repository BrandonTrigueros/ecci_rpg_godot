class_name CampusCatalog extends RefCounted
## El taller y el validador leen el mismo catálogo. Los niveles en pausa
## conservan su escena y sus recursos para poder volver a editarlos.
const DIR := "res://scenes/floors"
const PAUSED := ["food", "chou", "lucy", "subway"]


static func files() -> PackedStringArray:
	var result := PackedStringArray()
	for file in ResourceLoader.list_directory(DIR):
		if file.ends_with(".tscn") and file.get_basename() not in PAUSED:
			result.append(file)
	result.sort()
	return result


static func available(id: String) -> bool:
	return id.is_valid_identifier() and id not in PAUSED and ResourceLoader.exists(DIR.path_join(id + ".tscn"))
