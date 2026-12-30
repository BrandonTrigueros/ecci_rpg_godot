class_name Portrait extends Control
## Cara ampliada de una persona; mientras habla abre y cierra la boca y se balancea.

## Recorte de la cabeza en un fotograma de 32x32; en hojas mayores se escala igual.
const HEAD_LEFT := 4
const HEAD_SIZE := 24
const COMMON_FRAME := 32.0
const MOUTH_SECONDS := 0.095
const MOUTH_COLOR := Color("5c1626")
const TONGUE_COLOR := Color("b8485a")
## Muelle con el que el cuerpo se mueve al empezar cada frase; medidas en píxeles de la hoja.
const STIFFNESS := 170.0
const DAMPING := 6.0
const LEAN_PUSH := 13.5
const DIP_PUSH := 10.7
## Lo que dura el ciclo de caminar en el mapa.
const CYCLE_SECONDS := 1.333

var person: Person:
	set(value):
		person = value
		_cycle = -1.0
		queue_redraw()
var talking := false:
	set(value):
		if value and not talking:
			_start_talking()
		talking = value

## Cuánto se abre la boca: 0, 1 o 2.
var _opening := 0
var _mouth_timer := 0.0
## x: inclinación. y: hundimiento.
var _sway := Vector2.ZERO
var _sway_speed := Vector2.ZERO
var _side := 1.0
## Segundos dentro del ciclo de caminar; negativo si está quieto.
var _cycle := -1.0


func _init() -> void:
	clip_contents = true
	texture_filter = TEXTURE_FILTER_NEAREST


func _start_talking() -> void:
	if person.head_drop.is_empty():
		_side = -_side
		_sway_speed += Vector2(_side * LEAN_PUSH, DIP_PUSH)
	elif _cycle < 0:
		_cycle = 0.0


func _process(delta: float) -> void:
	if not person or not is_visible_in_tree():
		return
	_mouth_timer += delta
	if not talking:
		_opening = 0
	elif _mouth_timer > MOUTH_SECONDS:
		_mouth_timer = 0.0
		_opening = randi_range(1, 2) if _opening == 0 else 0
	var step := minf(delta, 0.03)
	_sway_speed += (-STIFFNESS * _sway - DAMPING * _sway_speed) * step
	_sway += _sway_speed * step
	if _cycle >= 0:
		_cycle += delta
		# Al callarse termina el ciclo empezado.
		if _cycle >= CYCLE_SECONDS:
			_cycle = _cycle - CYCLE_SECONDS if talking else -1.0
	queue_redraw()


func _draw() -> void:
	if not person:
		return
	var density := person.frame / COMMON_FRAME
	var rows := int(HEAD_SIZE * density)
	var pixel := size.x / rows
	var column := person.idle
	if _cycle >= 0:
		column = person.walk[int(_cycle / CYCLE_SECONDS * person.walk.size())]
	var drops := person.head_drop
	var bob := (0.5 if _opening and drops.is_empty() else 0.0) + maxf(_sway.y, 0)
	var top := roundf(bob * density * pixel)
	var left := (column * person.frame) + HEAD_LEFT * density
	for row in rows:
		draw_texture_rect_region(person.sheet, Rect2(_lean(row, rows, pixel, density), top + row * pixel, size.x, pixel + 0.5), Rect2(left, row, rows, 1))
	if _opening == 0:
		return
	# La boca sigue a la cabeza y se abre más en unas sílabas que en otras.
	var mouth := person.mouth
	var drop := 0 if drops.is_empty() else drops[column % drops.size()]
	var corner := Vector2((mouth.x - HEAD_LEFT * density) * pixel + _lean(mouth.y, rows, pixel, density), (mouth.y + drop) * pixel + top)
	var unit := pixel * density
	draw_rect(Rect2(corner, Vector2(mouth.z * pixel, unit * (1.5 if _opening == 2 else 1.0))), MOUTH_COLOR)
	if _opening == 2:
		draw_rect(Rect2(corner + Vector2(pixel / 2, unit), Vector2((mouth.z - 1) * pixel, unit / 2)), TONGUE_COLOR)


## La inclinación crece hacia arriba: los hombros casi no se mueven.
func _lean(row: int, rows: int, pixel: float, density: float) -> float:
	return roundf(_sway.x * density * pixel * (1.0 - float(row) / rows))
