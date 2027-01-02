@tool
class_name Flora
## Plantas y piedras del campus, con hojas de assets/flora/follaje.png. Cada especie dibuja su base y su copa.

const G := preload("res://render/garden_mesh.gd")
enum Part { TODO, BASE, COPA }
enum Species {
	ROBLE_DE_SABANA, JACARANDA, CORTEZ, HIGUERON, PINO, EUCALIPTO, BAMBU, GUARUMO, PALMA, RABO_DE_MICO, PLATANO, ARBOL,
	MONSTERA, TIQUISQUE, HELECHO, PLATANILLO, CANA_INDIA, AVE_DEL_PARAISO, PAVONCILLO, TRADESCANTIA, MANI, PASTO, JUNCO, FLORES, PIEDRA,
}
## Altura aproximada de cada especie, en el orden de la lista.
const TALL: Array[float] = [4.8, 4.6, 4.4, 6.7, 8.4, 8.8, 6.0, 5.0, 4.0, 2.7, 3.0, 4.6, 1.3, 1.3, 1.1, 1.8, 1.5, 1.5, 1.5, 0.5, 0.4, 1.0, 1.4, 0.6, 0.5]
## La cámara nunca gira: las copas miran siempre hacia ella.
const FACING := 0.62

static var _cache: Dictionary[Vector3i, ArrayMesh] = {}


static func mesh(species: Species, part: Part, variant: int) -> ArrayMesh:
	var key := Vector3i(species, part, variant)
	if not _cache.has(key):
		var g := G.new(species * 97 + variant * 31 + 7)
		draw(g, species, Vector3.ZERO, part)
		_cache[key] = g.finish()
	return _cache[key]


static func draw(g: G, species: Species, at: Vector3, part := Part.TODO) -> void:
	# La base y la copa se piden por separado, pero comparten el mismo azar.
	match species:
		Species.ROBLE_DE_SABANA: _tree(g, at, part, 2.5, Vector3(1.9, 1.15, 1.3), 0.21, "8a7a68", ["roble_a", "roble_b", "roble_c"])
		Species.JACARANDA: _tree(g, at, part, 2.6, Vector3(2.15, 1.0, 1.5), 0.2, "6f6258", ["jacaranda_a", "jacaranda_b"])
		Species.CORTEZ: _tree(g, at, part, 2.3, Vector3(1.6, 1.05, 1.2), 0.17, "7c6a52", ["cortes_a"])
		Species.ARBOL: _tree(g, at, part, 2.3, Vector3(1.75, 1.2, 1.35), 0.22, "6a5140", ["copa_a", "copa_b", "copa_c", "copa_clara_a"])
		Species.HIGUERON: _fig(g, at, part)
		Species.PINO: _pine(g, at, part)
		Species.EUCALIPTO: _gum(g, at, part)
		Species.BAMBU: _bamboo(g, at, part)
		Species.GUARUMO: _cecropia(g, at, part)
		Species.PALMA: _palm(g, at, part, 2.7, 0.15, "86765c", ["palma_a", "palma_b"], 1.0)
		Species.RABO_DE_MICO: _palm(g, at, part, 1.35, 0.13, "33281f", ["helecho_a", "helecho_b"], 1.15)
		Species.PLATANO: _palm(g, at, part, 1.1, 0.15, "7d8c46", ["platano_a", "platano_b"], 1.0)
		Species.MONSTERA: _broad(g, at, ["monstera_a", "monstera_b"], 8, 0.95)
		Species.TIQUISQUE: _broad(g, at, ["tiquisque_a", "tiquisque_b"], 7, 1.05)
		Species.HELECHO:
			for i in 7:
				_blade(g, at, ["helecho_a", "helecho_b"], lerpf(-1.25, 1.25, i / 6.0), g.rand(0.55, 0.8))
		Species.PLATANILLO:
			for i in 6:
				_blade(g, at, ["platano_b", "platano_c"], lerpf(-0.75, 0.75, i / 5.0), g.rand(0.75, 1.0))
			for i in 2:
				var top := at + Vector3(g.rand(-0.35, 0.35), g.rand(1.15, 1.4), 0.16 + i * 0.05)
				g.card("heliconia_flor", top, 1.0, 0.72, 0, 0, g.rand(-0.1, 0.1))
		Species.CANA_INDIA: _stand(g, at, ["cana_india_a", "cana_india_b"], 3, 0.9)
		Species.AVE_DEL_PARAISO: _stand(g, at, ["ave_paraiso_a", "ave_paraiso_b"], 2, 0.85)
		Species.PAVONCILLO: _stand(g, at, ["pavoncillo"], 2, 0.9)
		Species.TRADESCANTIA: _mat(g, at, ["tradescantia"], 4)
		Species.MANI: _mat(g, at, ["mani"], 4)
		Species.PASTO: _stand(g, at, ["pasto_alto_a", "pasto_alto_b", "espada_a"], 3, 0.75)
		Species.JUNCO: _stand(g, at, ["papiro", "pasto_alto_a"], 2, 0.9)
		Species.FLORES: _mat(g, at, ["flores_rosa", "flores_amarillas", "flores_blancas", "flores_rojas"], 3)
		Species.PIEDRA: g.boulder(at, Vector3(g.rand(0.3, 0.55), g.rand(0.2, 0.42), g.rand(0.26, 0.42)), g.pick(["8b8676", "7a7668", "978f7c"]))


## Tronco bifurcado y copa redonda, con las ramas metidas entre las hojas.
static func _tree(g: G, at: Vector3, part: Part, rise: float, size: Vector3, thick: float, bark: String, leaves: Array) -> void:
	var lean := Vector3(g.rand(-0.25, 0.25), 0, g.rand(-0.1, 0.1))
	var fork := at + Vector3(0, rise * 0.62, 0) + lean
	var center := at + Vector3(0, rise + size.y, 0) + lean * 1.6
	if part != Part.COPA:
		g.stem([at + Vector3.DOWN * 0.5, at + Vector3(lean.x * 0.3, rise * 0.3, 0), fork], thick * 1.25, thick, bark, G.BARK, 7)
		_roots(g, at, 5, thick * 2.6, thick * 0.55, bark)
		for i in 5:
			var a := i * 2.4 + 0.4
			var tip := center + Vector3(cos(a) * size.x * 0.62, g.rand(-0.35, 0.15) * size.y, sin(a) * size.z * 0.6)
			g.stem([fork, fork.lerp(tip, 0.5) + Vector3.UP * 0.16, tip], thick * 0.62, thick * 0.2, bark, G.BARK, 4)
		if g.rng.randf() < 0.5:
			g.card(g.pick(["bromelia", "guaria_morada"]), fork + Vector3(0.1, 0.02, thick), 0.0, 0.8)
	if part != Part.BASE:
		_crown(g, center, size, leaves)


## Racimos en la superficie de un elipsoide: abajo en penumbra, arriba con luz.
static func _crown(g: G, center: Vector3, size: Vector3, leaves: Array, amount := 1.0) -> void:
	var count := roundi(size.x * size.y * 21 * amount)
	for i in count:
		var t := (i + 0.5) / count
		var high := lerpf(-0.85, 1.0, t)
		var ring := sqrt(maxf(0.0, 1.0 - high * high))
		var a := i * 2.4 + g.rand(-0.3, 0.3)
		var away := Vector3(cos(a) * ring, high, sin(a) * ring)
		var flat := i % 6 == 0
		g.card(g.pick(leaves), center + away * size * g.rand(0.72, 0.95), 0.5, g.rand(0.92, 1.25),
				g.rand(-0.3, 0.3), 1.5 if flat else FACING + g.rand(-0.2, 0.2), g.rand(-0.5, 0.5),
				lerpf(0.56, 1.04, clampf(t * 1.25, 0, 1)), away + Vector3(0, 0.45, 0.2))


static func _roots(g: G, at: Vector3, count: int, reach: float, thick: float, bark: String) -> void:
	for i in count:
		var a := i * TAU / count + g.rand(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		g.limb(at + out * reach + Vector3.DOWN * 0.12, at + out * thick * 0.6 + Vector3.UP * reach * 0.55, thick * 0.5, thick, bark, G.BARK, 4)


## Higuerón: gambas anchas, raíces que cuelgan y copa oscura.
static func _fig(g: G, at: Vector3, part: Part) -> void:
	var bark := "6b6255"
	var center := at + Vector3(0, 5.2, -0.2)
	if part != Part.COPA:
		g.stem([at + Vector3.DOWN * 0.6, at + Vector3(0.05, 1.2, 0), at + Vector3(-0.08, 3.4, -0.1)], 0.62, 0.4, bark, G.BARK, 8)
		_roots(g, at, 8, 1.15, 0.3, bark)
		for i in 7:
			var a := i * 2.4
			var tip := center + Vector3(cos(a) * 2.0, g.rand(-0.5, 0.1), sin(a) * 1.3)
			g.stem([at + Vector3(-0.08, g.rand(2.5, 3.3), -0.1), tip + Vector3.DOWN * 0.7, tip], 0.24, 0.09, bark, G.BARK, 5)
			if i % 2:
				var from := Vector3(tip.x, tip.y - 0.4, tip.z)
				g.stem([from, Vector3(tip.x + 0.1, at.y + 1.6, tip.z), Vector3(tip.x + 0.04, at.y - 0.2, tip.z)], 0.035, 0.055, "7a6a55", G.BARK, 3)
		for i in 5:
			g.card(g.pick(["enredadera_b", "raices", "bromelia"]), at + Vector3(g.rand(-0.35, 0.35), g.rand(1.6, 3.1), 0.52), 1.0, 0.85)
	if part != Part.BASE:
		_crown(g, center, Vector3(2.9, 1.5, 1.9), ["higueron_a", "higueron_b"], 0.95)
		for i in 7:
			g.card(g.pick(["enredadera_a", "raices"]), center + Vector3(g.rand(-2.2, 2.2), -0.9, g.rand(0.3, 1.4)), 1.0, g.rand(0.9, 1.2), 0, 0, 0, 0.7)


static func _pine(g: G, at: Vector3, part: Part) -> void:
	var bark := "76543c"
	var tip := at + Vector3(g.rand(-0.35, 0.35), 8.2, 0)
	if part != Part.COPA:
		g.stem([at + Vector3.DOWN * 0.5, at.lerp(tip, 0.5) + Vector3(g.rand(-0.1, 0.1), 0, 0), tip], 0.24, 0.07, bark, G.BARK, 6)
		_roots(g, at, 5, 0.42, 0.13, bark)
		for i in 3:
			var stub := at.lerp(tip, 0.2 + i * 0.11)
			g.limb(stub, stub + Vector3(0.4 if i % 2 else -0.36, 0.14, 0.05), 0.035, 0.015, bark, G.BARK, 3)
	if part != Part.BASE:
		for i in 26:
			var t := i / 25.0
			var reach := lerpf(1.55, 0.25, t) * g.rand(0.6, 1.0)
			var a := i * 2.4
			var on := at.lerp(tip, lerpf(0.5, 1.02, t))
			var end := on + Vector3(cos(a) * reach, 0.18, sin(a) * reach * 0.8)
			g.limb(on, end, 0.035, 0.014, bark, G.BARK, 3)
			g.card(g.pick(["pino_a", "pino_b"]), end, 0.5, g.rand(0.8, 1.15), 0, 0.5, g.rand(-0.25, 0.25), lerpf(0.66, 1.05, t), Vector3(cos(a), 1.2, sin(a)))


## Eucalipto: tronco claro con corteza que se desprende y ramas colgantes.
static func _gum(g: G, at: Vector3, part: Part) -> void:
	var lean := g.rand(-0.5, 0.5)
	var points := [at + Vector3.DOWN * 0.5, at + Vector3(lean * 0.2, 2.4, 0), at + Vector3(lean * 0.55, 5.2, 0), at + Vector3(lean, 8.4, 0)]
	if part != Part.COPA:
		g.stem(points, 0.27, 0.1, "b3a78f", G.BARK, 7)
		_roots(g, at, 5, 0.46, 0.14, "9a8c74")
		for i in 7:
			var y := g.rand(0.3, 4.2)
			var side := g.rand(-0.16, 0.16)
			g.box(at.x + lean * y * 0.09 + side, at.y + y, at.z + 0.235 - y * 0.012, 0.09, g.rand(0.3, 0.8), 0.03, g.pick(["8d6a4c", "7b8b78", "cfc4a8"]), G.BARK)
	if part != Part.BASE:
		for i in 22:
			var t := i / 21.0
			var on: Vector3 = points[2].lerp(points[3], t)
			var a := i * 2.4
			var end := on + Vector3(cos(a) * lerpf(1.7, 0.5, t), g.rand(0.1, 0.5), sin(a) * lerpf(1.1, 0.3, t))
			g.limb(on, end, 0.045, 0.015, "a79a80", G.BARK, 3)
			g.card(g.pick(["eucalipto_a", "eucalipto_b"]), end + Vector3.UP * 0.25, 0.9, g.rand(0.95, 1.25), 0, 0.35, g.rand(-0.3, 0.3), lerpf(0.7, 1.08, t), Vector3(cos(a), 1, sin(a) + 0.4))


## Mata de bambú: cañas que se abren y se doblan con el peso de las hojas.
static func _bamboo(g: G, at: Vector3, part: Part) -> void:
	for i in 15:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a) * 0.7)
		var tall := g.rand(4.2, 6.2)
		var spread := g.rand(0.7, 1.7)
		var foot := at + out * sqrt(i / 15.0) * 0.55
		var points := []
		for j in 6:
			var t := j / 5.0
			points.append(foot + out * spread * t * t * 1.5 + Vector3.UP * (tall * t - 1.35 * t * t * t - (0.4 if j == 0 else 0.0)))
		if part != Part.COPA:
			g.stem(points, 0.062, 0.022, g.pick(["8f9b3e", "75903b", "b0a548", "9c8a42"]), G.BARK, 4)
		if part != Part.BASE:
			for j in 3:
				var p: Vector3 = points[3 + j]
				g.card(g.pick(["bambu_a", "bambu_b", "bambu_c"]), p + Vector3(0, 0.2, 0.05), 0.85, g.rand(0.9, 1.2), 0, 0.3, g.rand(-0.4, 0.4), lerpf(0.72, 1.05, j / 2.0), out + Vector3(0, 0.9, 0.3))


static func _cecropia(g: G, at: Vector3, part: Part) -> void:
	var top := at + Vector3(g.rand(-0.3, 0.3), 4.1, 0)
	if part != Part.COPA:
		g.stem([at + Vector3.DOWN * 0.4, at.lerp(top, 0.5), top], 0.13, 0.08, "c3bda8", G.BARK, 6)
		for i in 9:
			g.limb(at.lerp(top, 0.1 * i + 0.06), at.lerp(top, 0.1 * i + 0.072), 0.14 - i * 0.005, 0.14 - i * 0.005, "8f8a78", G.BARK, 6)
	for i in 6:
		var a := i * TAU / 6 + 0.3
		var tip := top + Vector3(cos(a) * 1.05, g.rand(0.3, 0.75), sin(a) * 0.7)
		if part != Part.COPA:
			g.limb(top + Vector3.DOWN * 0.1, tip, 0.05, 0.03, "b5ae98", G.BARK, 4)
		if part != Part.BASE:
			for j in 3:
				g.card("guarumo", tip + Vector3(g.rand(-0.35, 0.35), g.rand(-0.1, 0.25), g.rand(-0.1, 0.2)), 0.5, g.rand(0.8, 1.05), 0, 0.75, g.rand(-0.4, 0.4), g.rand(0.78, 1.05), Vector3(cos(a), 1.4, sin(a)))


## Un tronco y un penacho: palmas, helechos arborescentes y matas de plátano.
static func _palm(g: G, at: Vector3, part: Part, rise: float, thick: float, bark: String, leaves: Array, scale: float) -> void:
	var top := at + Vector3(g.rand(-0.2, 0.2), rise, 0)
	if part != Part.COPA:
		g.stem([at + Vector3.DOWN * 0.4, at.lerp(top, 0.5), top], thick * 1.25, thick * 0.8, bark, G.BARK, 7)
		for i in int(rise * 4):
			var on := at.lerp(top, (i + 0.5) / (rise * 4))
			g.limb(on, on + Vector3.UP * 0.035, thick * 1.18, thick * 1.1, bark, G.BARK, 7)
	if part != Part.BASE:
		for i in 13:
			var side := lerpf(-1.9, 1.9, i / 12.0)
			g.card(g.pick(leaves), top + Vector3(0, -0.06, 0.1 - absf(side) * 0.05), 0.02, scale * g.rand(0.88, 1.08), g.rand(-0.35, 0.35), g.rand(0.1, 0.5), side, lerpf(1.05, 0.68, absf(side) / 1.9), Vector3(-side * 0.5, 1, 0.4))


## Hojas grandes que cuelgan de su tallo.
static func _broad(g: G, at: Vector3, leaves: Array, count: int, tall: float) -> void:
	for i in count:
		var a := i * 2.4
		var t := sqrt((i + 0.4) / count)
		var tip := at + Vector3(cos(a) * t * 0.62, tall * lerpf(1.0, 0.45, t) * g.rand(0.85, 1.1), sin(a) * t * 0.36)
		g.stem([at + Vector3(cos(a) * 0.08, -0.1, sin(a) * 0.05), at.lerp(tip, 0.6) + Vector3.UP * 0.12, tip], 0.022, 0.014, "3f6a3c", G.PLAIN, 3)
		g.card(g.pick(leaves), tip + Vector3(0, 0.03, 0.04), 0.96, g.rand(0.55, 0.78), g.rand(-0.35, 0.35), g.rand(0.35, 0.9), cos(a) * -0.5, lerpf(1.05, 0.72, t), Vector3(cos(a) * 0.5, 1, 0.5))


## Zacate bajo con manchas de flores, sin colisión, sobre las celdas donde puede crecer.
static func meadow(g: G, floor_node: Floor, cells: Array[Vector2i]) -> void:
	var clusters := FastNoiseLite.new()
	clusters.frequency = 0.17
	for cell in cells:
		var lush := clusters.get_noise_2dv(cell) > 0.08
		for i in 4 if lush else 2:
			var spot := Vector2(cell) + Vector2(g.rng.randf(), g.rng.randf())
			if not floor_node.can_grow(spot):
				continue
			var at := Vector3(spot.x, floor_node.height_at(spot) - 0.02, spot.y)
			if lush and g.rng.randf() < 0.24:
				g.card(g.pick(["flores_rosa", "flores_amarillas", "flores_blancas", "mani"]), at, 0.0, g.rand(0.5, 0.75), 0, 0.2)
			else:
				g.card(g.pick(["pasto_a", "pasto_b"]), at, 0.0, g.rand(0.6, 1.0), 0, 0.15, 0, g.rand(0.82, 1.06))


static func _blade(g: G, at: Vector3, leaves: Array, roll: float, scale: float) -> void:
	g.card(g.pick(leaves), at + Vector3(0, -0.05, g.rand(-0.1, 0.12) - absf(roll) * 0.04), 0.0, scale, g.rand(-0.3, 0.3), g.rand(0.0, 0.3), roll, lerpf(1.05, 0.75, absf(roll) / 1.3), Vector3(-roll * 0.5, 1, 0.5))


## Matas completas, una detrás de otra.
static func _stand(g: G, at: Vector3, leaves: Array, count: int, scale: float) -> void:
	for i in count:
		var away := Vector3(g.rand(-0.3, 0.3), -0.04, (i - count / 2.0) * 0.16)
		g.card(g.pick(leaves), at + away, 0.0, scale * g.rand(0.85, 1.12), 0, 0.05, g.rand(-0.08, 0.08), lerpf(0.78, 1.04, (i + 1.0) / count))


## Cobertura baja.
static func _mat(g: G, at: Vector3, leaves: Array, count: int) -> void:
	for i in count:
		g.card(g.pick(leaves), at + Vector3(g.rand(-0.45, 0.45), -0.03, g.rand(-0.35, 0.35)), 0.0, g.rand(0.75, 1.05), 0, 0.25, 0, g.rand(0.85, 1.05))
