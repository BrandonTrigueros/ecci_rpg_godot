extends Node
## La profesora: recibe tareas impresas, las califica y paga la beca. La usa content/dialogue/profesora.dialogue.

## Impresiones que se ofrecen a la vez al entregar.
const MAX_OFFERS := 4

## Resultado de la última revisión, para la pantalla "review".
var review: Grading.Review
var payment := 0

var _sheet: Dictionary
var _thread: Thread


## Hojas impresas que se pueden entregar.
func offers() -> Array[Dictionary]:
	var sheets := Progress.academics.prints.filter(func(sheet: Dictionary) -> bool: return _task_of(sheet) != null)
	for index in sheets.size():
		if sheets[index].get("episode", false):
			sheets.push_front(sheets.pop_at(index))
			break
	return sheets.slice(0, MAX_OFFERS)


func offer_text(index: int) -> String:
	if index >= offers().size():
		return ""
	var sheet := offers()[index]
	if sheet.get("episode", false):
		return "La última hoja · %s" % ("entrega digital" if sheet.get("digital", false) else "entrega impresa")
	return "%s (impresión %d %%)" % [_task_of(sheet).title, sheet.quality]


## Empieza a probar el programa mientras ella habla.
func start_review(index: int) -> void:
	_sheet = offers()[index]
	_thread = Thread.new()
	_thread.start(Grading.grade.bind(_task_of(_sheet), _sheet.code, _sheet.quality))


## Entrega la nota y la muestra.
func show_review() -> void:
	while _thread.is_alive():
		await get_tree().process_frame
	review = _thread.wait_to_finish()
	payment = Progress.hand_in(_sheet, _task_of(_sheet), review.grade)
	await Game.open_screen("review")


static func _task_of(sheet: Dictionary) -> Task:
	return Task.find(sheet.task_id)
