class_name LastSheet extends RefCounted
## Un episodio por partida. Solo cambia al confirmar decisiones o acciones del mundo.
const BOARD := "first/lab101/wall_board_1"
const TASK := "promedio"
const STEPS := ["invitation", "debug", "printer", "rescue", "review", "bus", "end"]
const FRIENDS := ["player", "red", "purple", "marquito"]
var step := "invitation"
var promise := false
var route := ""
var outcome := ""
var grade := -1
var helpers: Dictionary = {}
var tested_code := ""


func snapshot() -> Dictionary:
	return {"step": step, "promise": promise, "route": route, "outcome": outcome,
		"grade": grade, "helpers": helpers, "tested_code": tested_code}


static func valid(data: Dictionary) -> bool:
	if data.get("helpers") is not Dictionary:
		return false
	for key: Variant in data.helpers:
		if key not in ["reply", "code", "jam", "hint", "delivery", "review", "bus", "apology", "read"] or data.helpers[key] not in FRIENDS:
			return false
	if data.get("step") != "invitation" and not data.helpers.has("reply"):
		return false
	return data.get("step") in STEPS and data.get("promise") is bool \
		and data.get("route") in ["", "paper", "support", "circuit"] \
		and data.get("outcome") in ["", "together", "alone"] \
		and data.get("grade") is int \
		and data.get("tested_code") is String


func restore(data: Dictionary) -> void:
	step = data.step
	promise = data.promise
	route = data.route
	outcome = data.outcome
	grade = data.grade
	helpers = data.helpers
	tested_code = data.tested_code


func begin(wait: bool, actor := "player") -> void:
	if step != "invitation":
		return
	helpers["reply"] = actor
	promise = wait
	step = "debug"


func tested(actor: String, code: String) -> void:
	if step != "debug":
		return
	helpers["code"] = actor
	tested_code = code
	step = "printer"


func jam(actor: String) -> void:
	if step == "printer":
		helpers["jam"] = actor
		step = "rescue"


func submitted(actor: String, method: String) -> void:
	if step == "rescue":
		helpers["delivery"] = actor
		route = method
		step = "review"


func reviewed(actor: String, mark: int) -> void:
	if step != "review":
		return
	grade = mark
	if mark >= AcademicProgress.PASSING_GRADE:
		helpers["review"] = actor
		step = "bus"
	else:
		step = "debug"
		route = ""
		helpers.erase("delivery")
		helpers.erase("jam")


func finish(actor: String, wait: bool) -> void:
	if step != "bus":
		return
	outcome = "together" if wait else "alone"
	helpers["bus"] = actor
	step = "end"


func memory() -> String:
	if helpers.has("apology"):
		return "repaired"
	if outcome == "together":
		return "kept" if promise else "surprise"
	return "broken" if promise else "warned"
