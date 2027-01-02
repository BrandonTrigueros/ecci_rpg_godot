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
var _zoom := 1.0


## Toma el ángulo y el acercamiento del perfil de arte. La distancia de enfoque no cambia:
## la misma pendiente alimenta cámara, óptica y oclusión.
func compose(look: ArtProfile) -> void:
	_zoom = look.zoom
	offset = offset_of(look)
	look_at_from_position(_target + offset, _target)


static func offset_of(look: ArtProfile) -> Vector3:
	return Vector3(0, sin(deg_to_rad(look.pitch)), cos(deg_to_rad(look.pitch))) * OFFSET.length()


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
	fov = rad_to_deg(2 * atan(half_view(cells * _zoom)))
	return Vector2i(ceili(float(window.x) / factor), pixels_high)


## Tangente de medio ángulo de visión.
static func half_view(cells_high: float) -> float:
	return cells_high / 2 / OFFSET.length()


func jump_to(point: Vector3) -> void:
	_target = point
	position = _target + offset


func follow(point: Vector3, delta: float) -> void:
	_target = _target.lerp(point, 1 - exp(-FOLLOW_RATE * delta))
	position = _target + offset
