extends Screen
## Mochila: lo que se tiene y el resumen de la partida.

const ROW := preload("res://scenes/ui/item_row.tscn")

var _rows: Dictionary[Item, ItemRow] = {}

@onready var _message: Label = %Message


func _ready() -> void:
	for item in Item.all():
		if Progress.count(item.id()) == 0:
			continue
		var row: ItemRow = ROW.instantiate()
		%List.add_child(row)
		row.chosen.connect(_use.bind(item))
		_rows[item] = row
	_refresh()
	if _rows:
		(_rows.values()[0] as ItemRow).button.grab_focus()
	else:
		_message.text = "La mochila está vacía."
	var lines: PackedStringArray = ["Dinero: %s · Hojas: %d · Tareas: %d · Circuitos: %d" % [Game.money(Progress.money), Progress.inventory.sheets, Progress.academics.tasks.size(), Progress.academics.circuits.size()]]
	for sheet in Progress.academics.prints:
		if sheet.get("digital", false):
			lines.append("Buzón del grupo · %s" % sheet.file)
		else:
			lines.append("Impreso: %s (%d %%)" % [sheet.file, sheet.quality])
	(%Summary as Label).text = "\n".join(lines)


func _input(event: InputEvent) -> void:
	UiFocus.handle(event, get_viewport())


func _use(item: Item) -> void:
	_message.text = Progress.use(item)
	_refresh()


func _refresh() -> void:
	for item in _rows:
		var count := Progress.count(item.id())
		_rows[item].show_item(item, "%s x%d" % [item.name, count], item.description, "Usar")
		_rows[item].button.disabled = count == 0
