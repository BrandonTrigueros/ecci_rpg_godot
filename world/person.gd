@tool
class_name Person extends Resource
## Alguien que puede aparecer en el mapa y hablar. Se guarda en content/people.

## Clave permanente de la partida. Al duplicar el recurso, dale una clave nueva.
@export var stable_id := ""
@export var name := ""
## Hoja de cuatro filas (abajo, izquierda, derecha y arriba) con fotogramas cuadrados.
@export var sheet: Texture2D
## Lo que dice. Empieza en `~ inicio` o, si no existe, va rotando entre `~ charla_1`, `~ charla_2`...
@export var dialogue: DialogueResource
## Se puede elegir como personaje propio.
@export var playable := false
@export_group("Animación")
## Lado de cada fotograma, en píxeles.
@export var frame := 32
@export var idle := 1
@export var walk := PackedInt32Array([0, 1, 2, 1])
@export_group("Retrato")
## Boca en el fotograma de frente: x, y, ancho.
@export var mouth := Vector3i(15, 13, 2)
## Si está, el retrato usa `walk` al hablar: píxeles que baja la cabeza en cada columna, en ciclo.
@export var head_drop: PackedInt32Array


func columns() -> int:
	return sheet.get_width() / frame
