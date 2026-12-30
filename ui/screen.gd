class_name Screen extends Control
## Pantalla completa (tienda, computadora, impresora...). Cada una es una escena de scenes/screens.

signal closed

## Lo que se lee arriba.
@export var title := ""


func close() -> void:
	closed.emit()
