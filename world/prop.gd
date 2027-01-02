@tool
class_name Prop extends StaticBody3D
## Mueble u objeto. El modelo y las cajas de colisión son nodos hijos de su escena.
## Para que se pueda usar basta con llenar `prompt` y un diálogo o una pantalla.

## Follaje o toldos que tapan al personaje más allá de la base física.
@export_range(0,4,0.05) var overhang := 0.0
@export var height := 1.0
## Altura a la que empieza la copa de un árbol alto. El nodo `Copa` se desvanece aparte del tronco.
@export_range(0,12,0.1) var canopy := 0.0
## Se apoya solo en el terreno. Apagado, conserva la altura que tenga en la escena.
@export var grounded := true
## Colores de las hojas o flores que deja en el suelo, y hasta dónde llegan.
@export var litter: PackedColorArray
@export_range(0, 6, 0.1) var litter_reach := 2.4
## Módulo de pared: sustituye tantas celdas de muro como indique. 0 si es un mueble.
@export var wall_width := 0
@export_group("Interacción")
## Lo que se lee junto a la tecla. Vacío: no se puede usar.
@export var prompt := ""
@export var dialogue: DialogueResource
@export var cue := ""
## Quien se sienta mira hacia el frente del mueble (sofás y bancas). Apagado, mira hacia él (mesas).
@export var sit_forward := false
## Pantalla que abre: nombre de un archivo de scenes/screens, sin extensión.
@export var screen := ""


## Cómo lo nombran los recuerdos y los eventos: su pantalla o su conversación.
func id() -> String:
	return screen if screen else cue


## Qué pasa al usarlo. Una clase hija puede cambiarlo.
func interact() -> void:
	if screen != "":
		await Game.open_screen(screen)
	elif dialogue:
		await Game.talk(dialogue, cue)


## Contorno de cada caja de colisión, en coordenadas del piso.
func outlines() -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for child in get_children():
		var shape := child as CollisionShape3D
		if shape:
			result.append(outline_of(global_transform * shape.transform, (shape.shape as BoxShape3D).size))
	return result


## Desde dónde se usa. Si tiene una caja llamada `Puerta` solo cuenta esa, para que un edificio no responda por toda su fachada.
func handles() -> Array[PackedVector2Array]:
	var door := get_node_or_null("Puerta") as CollisionShape3D
	return [outline_of(door.global_transform, (door.shape as BoxShape3D).size)] if door else outlines()


## Rectángulos rectos que encierran cada caja.
func bounds() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for outline in outlines():
		var rect := Rect2(outline[0], Vector2.ZERO)
		for point in outline:
			rect = rect.expand(point)
		result.append(rect)
	return result


static func outline_of(place: Transform3D, size: Vector3) -> PackedVector2Array:
	var points := PackedVector2Array()
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		var point := place * Vector3(corner.x * size.x, 0, corner.y * size.z)
		points.append(Vector2(point.x, point.z))
	return points


## Puntos locales en el prefab. Una persona cercana reserva el asiento.
func seat_for(at: Vector3, people: Array[Npc]) -> Marker3D:
	var best: Marker3D
	var distance := 2.4
	for id: String in ["Seat", "Left", "Right"]:
		var seat := get_node_or_null(id) as Marker3D
		if not seat or at.distance_to(seat.global_position) >= distance:
			continue
		var occupied := false
		for person in people:
			if person.global_position.distance_to(seat.global_position) < 0.72:
				occupied = true
				break
		if not occupied:
			best = seat
			distance = at.distance_to(seat.global_position)
	return best
