class_name Inventory extends RefCounted
## Existencias de la mochila y papel de impresora.
var items: Dictionary[String, int] = {}
var sheets := 2


func count(id: String) -> int:
	return items.get(id, 0)


func give(id: String, amount: int) -> void:
	items[id] = maxi(count(id) + amount, 0)


func receive(item: Item) -> void:
	if item.paper_sheets > 0:
		sheets += item.paper_sheets
	else:
		give(item.id(), 1)


func take_sheet() -> bool:
	if sheets <= 0:
		return false
	sheets -= 1
	return true


func consume(item: Item) -> bool:
	if not item.use_hint.is_empty() or count(item.id()) <= 0:
		return false
	give(item.id(), -1)
	return true
