class_name Party extends RefCounted
## Las fichas personales inactivas no se mezclan con los recursos compartidos.
var positions: Dictionary = {}
var inactive: Dictionary = {}


func remember(id: String, floor_id: String, place: Vector3, facing: int, room: String, speed := 1.0, left := 0.0) -> void:
	positions[id] = {"floor": floor_id, "at": place, "facing": facing, "room": room, "speed": speed, "left": roundi(left * 1000) / 1000.0}


func snapshot() -> Dictionary:
	return {"positions": positions, "inactive": inactive}


static func valid(data: Dictionary, active: String) -> bool:
	if data.get("positions") is not Dictionary or data.get("inactive") is not Dictionary or data.inactive.has(active):
		return false
	for id: Variant in data.positions:
		var p: Variant = data.positions[id]
		if id not in LastSheet.FRIENDS or p is not Dictionary or p.get("floor") is not String \
				or not p.floor.is_valid_identifier() or not ResourceLoader.exists("res://scenes/floors/%s.tscn" % p.floor) \
				or p.get("at") is not Vector3 or not p.at.is_finite() \
				or p.get("facing") is not int or p.facing < 0 or p.facing > 3 or p.get("room") is not String \
				or p.get("speed") is not float or p.get("left") is not float:
			return false
	for id: Variant in data.inactive:
		var f: Variant = data.inactive[id]
		if id not in LastSheet.FRIENDS or f is not Dictionary or f.get("money") is not int or f.money < 0 or f.get("tasks") is not PackedStringArray:
			return false
		for field: String in ["items", "grades"]:
			if f.get(field) is not Dictionary:
				return false
			for key: Variant in f[field]:
				if key is not String or f[field][key] is not int:
					return false
	return true
