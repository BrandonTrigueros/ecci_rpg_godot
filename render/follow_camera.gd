class_name FollowCamera extends Camera3D
## Cámara con ángulo fijo. Conserva los encuadres más cerrados al escalar la ventana.

const OFFSET := Vector3(0, 15, 13.229)
const TARGET_CELLS_HIGH := 10.0
const ZOOM := 1.1
const FOLLOW_RATE := 8.0
## Alto interno aproximado: la imagen se dibuja así y se amplía por un factor entero.
const TARGET_PIXELS_HIGH := 720.0

var _target := Vector3.ZERO
var offset := OFFSET
var _outside := false


## Mantenemos la distancia de enfoque. La misma pendiente alimenta cámara, óptica y oclusión.
func compose(outside: bool) -> void:
	_outside = outside
	offset = Vector3(0, 0.585, 0.811).normalized() * OFFSET.length() if outside else OFFSET
	look_at_from_position(_target + offset, _target)



func _ready() -> void:
	look_at_from_position(OFFSET, Vector3.ZERO)


## Resolución a la que hay que dibujar una ventana de este tamaño. Ajusta también el ángulo de visión.
func fit(window: Vector2i) -> Vector2i:
	var factor := maxi(1, roundi(window.y / TARGET_PIXELS_HIGH))
	var pixels_high := ceili(float(window.y) / factor)
	# A 1080p, por ejemplo, se renderizan 540 líneas. No alejar la cámara
	# al pasar de 8.44 celdas visibles a la nueva referencia de diez.
	var step := maxi(1, roundi(pixels_high / (11.0 * 32))) * 32
	var cells := minf(TARGET_CELLS_HIGH, pixels_high / (step * ZOOM))
	if _outside:
		cells *= 1.09
	fov = rad_to_deg(2 * atan(half_view(cells)))
	return Vector2i(ceili(float(window.x) / factor), pixels_high)


## Tangente de medio ángulo de visión.
static func half_view(cells_high: float) -> float:
	return cells_high / 2 / OFFSET.length()


func jump_to(point: Vector3) -> void:
	_target = Vector3(point.x, 0, point.z)
	position = _target + offset


func follow(point: Vector3, delta: float) -> void:
	_target = _target.lerp(Vector3(point.x, 0, point.z), 1 - exp(-FOLLOW_RATE * delta))
	position = _target + offset
