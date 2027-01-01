@tool
class_name Maquette extends MeshInstance3D
## Base de las maquetas hechas por código. Cada hija tiene una lista `design` y dibuja el que esté elegido.
## El frente queda en Z = 0 y el volumen hacia atrás; las colisiones pertenecen a la escena Prop que la contiene.

const G := preload("res://render/garden_mesh.gd")
## Una sola malla por diseño, aunque se use muchas veces.
static var _drawn: Dictionary[String, ArrayMesh] = {}


func _ready() -> void:
	show_design()


func show_design() -> void:
	var key := "%s:%d" % [get_script().resource_path, get("design")]
	if not _drawn.has(key):
		var g := G.new(1957)
		_draw_design(g)
		_drawn[key] = g.finish()
	mesh = _drawn[key]


## La implementa cada hija.
func _draw_design(_g: G) -> void:
	pass


## Fila de ventanas entre `from` y `to`, con marco y parteluces.
static func windows(g: G, from: float, to: float, y: float, height: float, z: float, panes: int, frame: String, tints: Array) -> void:
	var wide := (to - from) / panes
	g.box((from + to) / 2, y, z - 0.05, to - from, height, 0.06, "1b232b", G.STEEL)
	for i in panes:
		g.box(from + wide * (i + 0.5), y, z, wide - 0.07, height - 0.08, 0.05, g.pick(tints), G.GLASS)
		g.box(from + wide * (i + 1), y, z + 0.03, 0.05, height, 0.06, frame, G.STEEL)
	g.box((from + to) / 2, y - height / 2, z + 0.05, to - from, 0.07, 0.14, frame, G.STEEL)


## Baranda recta de tubo entre dos puntos.
static func rail(g: G, a: Vector3, b: Vector3, tint: String, tall := 0.95, bars := 2, gap := 1.1) -> void:
	var count := maxi(1, roundi(a.distance_to(b) / gap))
	for i in count + 1:
		var foot := a.lerp(b, i / float(count))
		g.limb(foot, foot + Vector3.UP * tall, 0.035, 0.035, tint, G.PAINT, 4)
	for bar in bars:
		var lift := Vector3.UP * tall * (1.0 - bar / float(bars) * 0.9)
		g.limb(a + lift, b + lift, 0.042 if bar == 0 else 0.024, 0.042 if bar == 0 else 0.024, tint, G.PAINT, 4)


## Alero o techo inclinado: baja de `back` a `front`.
static func roof(g: G, from: float, to: float, back: Vector2, front: Vector2, tint: String, kind: int) -> void:
	g.paint(tint, kind)
	var normal := Vector3(0, back.x - front.x, back.y - front.y).normalized()
	if normal.y < 0:
		normal = -normal
	# x es la profundidad y y la altura de cada borde.
	var a := Vector3(from, back.y, back.x)
	var b := Vector3(to, back.y, back.x)
	var c := Vector3(to, front.y, front.x)
	var d := Vector3(from, front.y, front.x)
	g.quad(d, c, b, a, Vector3(0, absf(front.x - back.x), back.y - front.y).normalized())
	g.quad(a + Vector3.DOWN * 0.12, b + Vector3.DOWN * 0.12, c + Vector3.DOWN * 0.12, d + Vector3.DOWN * 0.12, Vector3.DOWN)
	g.box((from + to) / 2, front.y - 0.07, front.x, to - from, 0.18, 0.08, tint, G.PAINT)


## Muro curvo de concreto alrededor de `center`, entre dos ángulos medidos desde +Z.
static func arc(g: G, center: Vector3, radius: float, from: float, to: float, thick: float, tall: float, tint: String) -> void:
	g.paint(tint, G.CONCRETE)
	var steps := 10
	var up := Vector3.UP * tall
	for i in steps:
		var p := Vector3.BACK.rotated(Vector3.UP, lerpf(from, to, i / float(steps)))
		var q := Vector3.BACK.rotated(Vector3.UP, lerpf(from, to, (i + 1) / float(steps)))
		var near_p := center + p * (radius + thick / 2)
		var near_q := center + q * (radius + thick / 2)
		var far_p := center + p * (radius - thick / 2)
		var far_q := center + q * (radius - thick / 2)
		g.quad(near_p, near_q, near_q + up, near_p + up, (p + q).normalized())
		g.quad(far_q, far_p, far_p + up, far_q + up, -(p + q).normalized())
		g.quad(near_p + up, near_q + up, far_q + up, far_p + up, Vector3.UP)
