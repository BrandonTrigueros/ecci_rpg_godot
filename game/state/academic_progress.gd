class_name AcademicProgress extends RefCounted
## Expediente, archivos del estudiante e impresiones pendientes.
const PASSING_GRADE := 70

var files: Dictionary[String, String] = {}
var tasks: PackedStringArray = []
var grades: Dictionary[String, int] = {}
var circuits: PackedStringArray = []
var prints: Array[Dictionary] = []


func add_print(path: String, code: String, quality: int) -> void:
	var task := Task.for_file(path)
	prints.append({"file": path, "code": code, "quality": quality, "task_id": task.id() if task else ""})


func solve_circuit(id: String) -> bool:
	if circuits.has(id):
		return false
	circuits.append(id)
	return true


## Consume una impresión y calcula únicamente la mejora de beca.
func hand_in(sheet: Dictionary, task: Task, grade: int, group_best := 0) -> int:
	if not prints.has(sheet) or sheet.task_id != task.id():
		return 0
	prints.erase(sheet)
	var best: int = grades.get(task.id(), 0)
	grades[task.id()] = maxi(best, grade)
	if grade >= PASSING_GRADE and not tasks.has(task.id()):
		tasks.append(task.id())
	return maxi(_scholarship(task.reward, grade) - _scholarship(task.reward, maxi(group_best, best)), 0)


static func _scholarship(reward: int, grade: int) -> int:
	return roundi(reward * grade / 100.0) if grade >= PASSING_GRADE else 0
