class_name FollowCamera extends Camera3D
## Cámara con ángulo fijo. A la altura del jugador cada píxel de las texturas ocupa píxeles enteros.

const OFFSET := Vector3(0, 15, 13.229)
const PIXELS_PER_CELL := 32
const TARGET_CELLS_HIGH := 11
const FOLLOW_RATE := 8.0
## Alto interno aproximado: la imagen se dibuja así y se amplía por un factor entero.
const TARGET_PIXELS_HIGH := 720.0

var _target := Vector3.ZERO


func _ready() -> void:
	look_at_from_position(OFFSET, Vector3.ZERO)


## Resolución a la que hay que dibujar una ventana de este tamaño. Ajusta también el ángulo de visión.
func fit(window: Vector2i) -> Vector2i:
	var factor := maxi(1, roundi(window.y / TARGET_PIXELS_HIGH))
	var pixels_high := ceili(float(window.y) / factor)
	var pixels_per_cell := PIXELS_PER_CELL * maxi(1, roundi(float(pixels_high) / (TARGET_CELLS_HIGH * PIXELS_PER_CELL)))
	fov = rad_to_deg(2 * atan(half_view(float(pixels_high) / pixels_per_cell)))
	return Vector2i(ceili(float(window.x) / factor), pixels_high)


## Tangente de medio ángulo de visión.
static func half_view(cells_high: float) -> float:
	return cells_high / 2 / OFFSET.length()


func jump_to(point: Vector3) -> void:
	_target = Vector3(point.x, 0, point.z)
	position = _target + OFFSET


func follow(point: Vector3, delta: float) -> void:
	_target = _target.lerp(Vector3(point.x, 0, point.z), 1 - exp(-FOLLOW_RATE * delta))
	position = _target + OFFSET
