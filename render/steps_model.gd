@tool
class_name StepsModel
## Dibuja gradas, rampas, puentes y abanicos a la medida que tomaron del terreno.

const G := preload("res://render/garden_mesh.gd")
## Contrahuella aproximada, en metros.
const RISER := 0.17
const CONCRETE := "a39c8c"
const NOSING := "cdc4ac"
const TUBE := "5d6a6b"
const YELLOW := "e2a71f"


static func build(steps: Steps) -> MeshInstance3D:
	var g := G.new(roundi(steps.width * 10 + steps.length * 100))
	match steps.shape:
		Steps.Shape.GRADAS: _flight(g, steps)
		Steps.Shape.RAMPA: _ramp(g, steps)
		Steps.Shape.PUENTE: _bridge(g, steps)
		Steps.Shape.ABANICO: _fan(g, steps)
	var model := MeshInstance3D.new()
	model.name = "Modelo"
	model.mesh = g.finish()
	return model


static func _flight(g: G, s: Steps) -> void:
	var count := maxi(1, roundi(absf(s.rise.y - s.rise.x) / RISER))
	var depth := s.length / count
	for i in count:
		var z := -s.length / 2 + (i + 0.5) * depth
		var y := lerpf(s.rise.x, s.rise.y, (i + 0.5) / count)
		g.box(0, y - 0.45, z, s.width, 0.9, depth, CONCRETE, G.CONCRETE)
		# El canto de cada peldaño recibe la luz y marca el desnivel.
		var edge := z + depth / 2 * signf(s.rise.x - s.rise.y)
		g.box(0, y + 0.006, edge - signf(s.rise.x - s.rise.y) * 0.035, s.width, 0.03, 0.08, NOSING, G.CONCRETE)
	for side: int in [-1, 1]:
		var x := side * (s.width / 2 + 0.11)
		for i in count:
			var t := (i + 0.5) / count
			g.box(x, lerpf(s.rise.x, s.rise.y, t) - 0.3, lerpf(-0.5, 0.5, t) * s.length, 0.22, 0.95, depth + 0.01, "8f8a7c", G.CONCRETE)
	if s.railing:
		_rail(g, s, TUBE, 0.95, 2)


static func _ramp(g: G, s: Steps) -> void:
	var half := s.width / 2
	var a := s.rise.x
	var b := s.rise.y
	var far := s.length / 2
	g.paint(CONCRETE, G.CONCRETE)
	g.quad(Vector3(-half, b + 0.01, far), Vector3(half, b + 0.01, far), Vector3(half, a + 0.01, -far), Vector3(-half, a + 0.01, -far), Vector3(0, s.length, b - a).normalized())
	for side: int in [-1, 1]:
		g.limb(Vector3(side * half, a, -far), Vector3(side * half, b, far), 0.11, 0.11, "8f8a7c", G.CONCRETE, 4)
	if s.railing:
		_rail(g, s, TUBE, 0.95, 2)


## Puente peatonal: tablones, largueros y baranda de tubo amarillo.
static func _bridge(g: G, s: Steps) -> void:
	var count := roundi(s.length / 0.25)
	for i in count:
		var t := (i + 0.5) / count
		var y := _deck(s, t)
		g.box(0, y - 0.05, (t - 0.5) * s.length, s.width, 0.09, s.length / count - 0.03, g.pick(["8a6a4c", "7a5d44", "957352", "6f5640"]), G.TIMBER)
	for side: int in [-1, 1]:
		for i in 8:
			var from := i / 8.0
			var to := (i + 1) / 8.0
			g.limb(Vector3(side * s.width * 0.38, _deck(s, from) - 0.2, (from - 0.5) * s.length), Vector3(side * s.width * 0.38, _deck(s, to) - 0.2, (to - 0.5) * s.length), 0.09, 0.09, "3c4a4c", G.STEEL, 4)
	for end: int in [-1, 1]:
		g.box(0, _deck(s, 0.5 + end * 0.5) - 0.55, end * (s.length / 2 - 0.12), s.width + 0.5, 1.0, 0.5, "8f8a7c", G.CONCRETE)
	if s.railing:
		_rail(g, s, YELLOW, 1.02, 3)


## Abanico de gradas alrededor de un descanso, como las de los niños de bronce.
static func _fan(g: G, s: Steps) -> void:
	var count := maxi(1, roundi(absf(s.rise.y - s.rise.x) / RISER))
	var sides := 20
	for i in range(count, -1, -1):
		var outer := lerpf(s.core, s.length, float(i) / count)
		var inner := maxf(0.0, lerpf(s.core, s.length, float(i - 1) / count) - 0.06) if i > 0 else 0.0
		var y := lerpf(s.rise.x, s.rise.y, maxf(0, i - 0.5) / count) if i > 0 else s.rise.x
		for j in sides:
			var a := PI * j / sides
			var b := PI * (j + 1) / sides
			var p := Vector3(cos(a), 0, sin(a))
			var q := Vector3(cos(b), 0, sin(b))
			var up := Vector3.UP * y
			g.paint(CONCRETE, G.CONCRETE)
			g.quad(q * outer + up, p * outer + up, p * inner + up, q * inner + up, Vector3.UP)
			g.quad(q * outer + up + Vector3.DOWN * 0.5, p * outer + up + Vector3.DOWN * 0.5, p * outer + up, q * outer + up, (p + q).normalized())
			g.paint(NOSING, G.CONCRETE)
			var lip := up + Vector3.UP * 0.012
			g.quad(q * outer + lip, p * outer + lip, p * (outer - 0.09) + lip, q * (outer - 0.09) + lip, Vector3.UP)
	if s.railing:
		for side: int in [-1, 1]:
			var posts := []
			for i in 6:
				var r := lerpf(s.core, s.length - 0.1, i / 5.0)
				posts.append(Vector3(side * r, lerpf(s.rise.x, s.rise.y, i / 5.0), 0))
			_tubes(g, posts, TUBE, 0.95, 2)


static func _deck(s: Steps, t: float) -> float:
	return lerpf(s.rise.x, s.rise.y, t) + s.arch * 4 * t * (1 - t)


static func _rail(g: G, s: Steps, tint: String, tall: float, bars: int) -> void:
	var count := maxi(2, ceili(s.length / 1.15))
	for side: int in [-1, 1]:
		var posts := []
		for i in count + 1:
			var t := i / float(count)
			posts.append(Vector3(side * s.width / 2, _deck(s, t), (t - 0.5) * s.length))
		_tubes(g, posts, tint, tall, bars)


static func _tubes(g: G, posts: Array, tint: String, tall: float, bars: int) -> void:
	for i in posts.size():
		var foot: Vector3 = posts[i]
		g.limb(foot + Vector3.DOWN * 0.1, foot + Vector3.UP * tall, 0.04, 0.04, tint, G.PAINT, 5)
		if i == 0:
			continue
		for bar in bars:
			var lift := Vector3.UP * tall * (1.0 - bar / float(bars) * 0.9)
			g.limb(posts[i - 1] + lift, foot + lift, 0.045 if bar == 0 else 0.026, 0.045 if bar == 0 else 0.026, tint, G.PAINT, 5)
