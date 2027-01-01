@tool
class_name PlazaModel extends Maquette
## Maquetas del Pretil: la torre del Girasol, la fuente del cisne, la banca y el poste de los rumbos.

enum Design { GIRASOL, FUENTE, BANCA, POSTE, MURAL, FOTO }

const INK := "1a313c"
const SLAB := "a39c8c"
const MAUVE := "93706b"
const MARQUEE := "3f7a35"
const DARK_BRONZE := "27312f"
const PATINA := "4f6c61"

@export var design := Design.GIRASOL:
	set(value):
		design = value
		if is_node_ready():
			show_design()


func _draw_design(g: G) -> void:
	match design:
		Design.GIRASOL:
			_building(g)
			_sunflower(g, Vector3(-3.4, 3.3, 0.34))
		Design.FUENTE: _fountain(g)
		Design.BANCA: _bench(g)
		Design.POSTE:
			g.box(0, 0.85, 0, 0.12, 1.7, 0.12, INK, G.STEEL)
			g.box(0, 0.14, 0, 0.30, 0.28, 0.30, "958469", G.STONE)
			g.box(0, 1.92, 0, 2.56, 0.96, 0.15, INK, G.TIMBER)
			g.box(0, 2.43, 0, 2.66, 0.07, 0.27, "edaa45", G.BRASS)
		Design.FOTO:
			# Revelada al instante: el agua, la orilla y cuatro cabezas.
			g.box(0, 0.19, 0, 0.36, 0.38, 0.02, "fff1d8", G.PAINT)
			g.box(0, 0.22, 0.012, 0.3, 0.27, 0.01, "397983", G.PAINT)
			g.box(0, 0.31, 0.02, 0.3, 0.08, 0.01, "f1b96c", G.PAINT)
			for i in 4:
				g.box(-0.1 + i * 0.067, 0.2, 0.025, 0.045, 0.07, 0.01, ["79e4bf", "ff957d", "c7adff", "ffd381"][i], G.PAINT)
		Design.MURAL:
			for x: float in [-1.25, 1.25]:
				g.box(x, 0.85, -0.05, 0.08, 1.7, 0.08, "3a3f42", G.STEEL)
			for i in 9:
				for j in 11:
					g.box(-1.12 + i * 0.28, 0.42 + j * 0.12, 0, 0.3, 0.13, g.rand(0.03, 0.08),
							g.pick(["c8401f", "e0702a", "d9952f", "a82c1c", "7d3a1c"] if absi(j - 5) < 4 else ["3c2a1c", "8a5a22", "b87a2a"]), G.GLASS)


## Estudios Generales visto desde el Pretil: torre verde, bloque calado, columnas rojas y marquesina.
func _building(g: G) -> void:
	g.box(3.2, 3.5, -1.9, 7.2, 7.0, 3.0, "54454d", G.CONCRETE)
	for level in 2:
		var y := 2.95 + level * 2.1
		g.box(3.2, y + 0.95, -0.42, 7.2, 1.7, 0.1, "a79bab", G.CONCRETE)
		windows(g, -0.2, 6.7, y + 1.15, 0.7, -0.33, 10, "3b3f48", ["2c3b46", "35505a", "24313c"])
		g.box(3.2, y - 0.08, -0.05, 7.4, 0.42, 1.0, MAUVE, G.CONCRETE)
		rail(g, Vector3(-0.2, y + 0.12, 0.38), Vector3(6.8, y + 0.12, 0.38), "4b4650", 0.7, 4, 0.8)
		for x: float in [1.1, 5.0]:
			g.box(x, y + 1.0, 0.32, 1.8, 1.75, 0.16, "d94a28", G.LATTICE)
	g.box(3.2, 7.15, -0.7, 7.8, 0.75, 3.4, "7f5c58", G.CONCRETE)
	# Vestíbulo de vidrio bajo la marquesina.
	windows(g, -0.3, 6.7, 1.1, 2.2, -0.3, 9, "d9d4c6", ["22302f", "2c4240", "1c2628", "3a5550"])
	g.box(3.2, 0.07, 0.35, 7.2, 0.14, 1.5, SLAB, G.CONCRETE)
	for x: float in [0.75, 3.2, 5.65]:
		g.limb(Vector3(x, 0, 0.5), Vector3(x, 2.5, 0.5), 0.2, 0.2, "6b2f23", G.PAINT, 9)
	g.box(3.35, 2.62, 0.7, 7.3, 0.66, 1.7, MARQUEE, G.PAINT)
	g.box(3.35, 2.98, 0.7, 7.4, 0.07, 1.8, "28532a", G.STEEL)
	# Torre donde va el relieve.
	g.box(-3.4, 3.15, -1.15, 6.2, 6.3, 2.9, "33503f", G.STONE)
	g.box(-3.4, 0.12, 0.05, 6.4, 0.24, 0.7, "28402f", G.STONE)


## El Girasol: pétalos que giran hacia un lado, vitral en el centro y una reja que lo abraza.
func _sunflower(g: G, center: Vector3) -> void:
	for i in 22:
		var a := TAU * i / 22 + 0.1
		# Los pétalos llegan más lejos en las esquinas: el relieve llena toda la torre.
		_petal(g, center, a, 1.5, 2.35 / pow(maxf(absf(cos(a)), absf(sin(a))), 0.8) + g.rand(-0.1, 0.22), g.rand(0.42, 0.52))
	for ring in 6:
		for i in 20:
			var a := TAU * i / 20
			var b := TAU * (i + 1) / 20
			var near := ring * 0.27
			g.paint(g.pick(["4a6076", "6b4f6a", "8a4438", "3f6e62", "8f97a8", "b0603a", "35506a"]), G.GLASS)
			g.quad(center + _spoke(a) * near, center + _spoke(a) * (near + 0.27), center + _spoke(b) * (near + 0.27), center + _spoke(b) * near, Vector3.BACK)
	for i in 14:
		var bars := []
		for j in 5:
			var t := j / 4.0
			bars.append(center + _spoke(TAU * i / 14 + t * 0.8) * (0.08 + t * 1.56) + Vector3.BACK * (0.34 - 0.26 * t * t))
		g.stem(bars, 0.03, 0.05, "a9b88f", G.PAINT, 4)
	for radius: float in [0.5, 0.95, 1.62]:
		var hoop := []
		for i in 21:
			hoop.append(center + _spoke(TAU * i / 20) * radius + Vector3.BACK * (0.34 - 0.1 * radius * radius))
		g.stem(hoop, 0.03 if radius < 1.6 else 0.08, 0.03 if radius < 1.6 else 0.08, "9aa08f" if radius < 1.6 else "5f7a58", G.PAINT, 4)


## Pétalo de mosaico: una quilla al centro y dos caras, del rojo de la base al dorado de la punta.
func _petal(g: G, center: Vector3, angle: float, from: float, to: float, wide: float) -> void:
	var out := _spoke(angle)
	var side := Vector3(-out.y, out.x, 0)
	var spine: Array[Vector3] = []
	var half: Array[Vector3] = []
	for i in 7:
		var t := i / 6.0
		spine.append(center + out * lerpf(from, to, t) + side * t * t * 0.3 + Vector3.BACK * (0.1 + 0.2 * sin(PI * t)))
		half.append(side * wide * sin(PI * pow(0.12 + 0.88 * t, 0.7)))
	for i in 6:
		var tint := Color("8f3820").lerp(Color("eba63a"), i / 5.0)
		g.paint(tint.to_html(false), G.STONE)
		g.quad(spine[i], spine[i + 1], spine[i + 1] + half[i + 1] + Vector3.FORWARD * 0.14, spine[i] + half[i] + Vector3.FORWARD * 0.14, (Vector3.BACK + side * 0.5).normalized())
		g.paint(tint.darkened(0.25).to_html(false), G.STONE)
		g.quad(spine[i] - half[i] + Vector3.FORWARD * 0.14, spine[i + 1] - half[i + 1] + Vector3.FORWARD * 0.14, spine[i + 1], spine[i], (Vector3.BACK - side * 0.5).normalized())


static func _spoke(angle: float) -> Vector3:
	return Vector3(cos(angle), sin(angle), 0)


## Franja de revolución, de abajo hacia arriba. Sirve también para la lámina de agua.
func _ring(g: G, y: float, a: float, top: float, b: float, hue: String, kind: int) -> void:
	g.paint(hue, kind)
	for i in 24:
		var start := TAU*i/24
		var end := TAU*(i+1)/24
		var p := Vector3(cos(start), 0, sin(start))
		var q := Vector3(cos(end), 0, sin(end))
		var normal := ((p+q).normalized()*(top-y)+Vector3.UP*(a-b)).normalized()
		g.quad(p*a+Vector3.UP*y, p*b+Vector3.UP*top, q*b+Vector3.UP*top, q*a+Vector3.UP*y, normal)


## Gradas de concreto, taza de bronce oscuro y el cisne arriba.
func _fountain(g: G) -> void:
	_ring(g, 0, 2.08, 0.13, 2.06, SLAB, G.CONCRETE)
	_ring(g, 0.13, 2.06, 0.13, 1.94, "b9b2a2", G.CONCRETE)
	_ring(g, 0.13, 1.94, 0.26, 1.92, SLAB, G.CONCRETE)
	_ring(g, 0.26, 1.92, 0.26, 1.7, "b9b2a2", G.CONCRETE)
	_ring(g, 0.26, 1.76, 0.50, 1.64, DARK_BRONZE, G.STEEL)
	_ring(g, 0.50, 1.64, 0.62, 1.8, PATINA, G.STEEL)
	_ring(g, 0.62, 1.8, 0.62, 1.62, "3a4a45", G.STEEL)
	_ring(g, 0.62, 1.62, 0.44, 1.62, "24433f", G.STEEL)
	_ring(g, 0.50, 1.62, 0.50, 0.01, "2f8f86", G.WATER)
	_ring(g, 0.48, 0.63, 0.70, 0.41, DARK_BRONZE, G.STEEL)
	_ring(g, 0.70, 0.41, 1.55, 0.25, PATINA, G.STEEL)
	_ring(g, 1.48, 0.27, 1.78, 1.02, DARK_BRONZE, G.STEEL)
	_ring(g, 1.78, 1.02, 1.91, 1.04, PATINA, G.STEEL)
	_ring(g, 1.91, 1.04, 1.91, 0.02, "4fa79b", G.WATER)
	for i in 12:
		var a := TAU * i / 12
		g.box(cos(a) * 1.02, 1.2, sin(a) * 1.02, 0.035, 1.44, 0.035, "8fd9cc", G.WATER)
		g.box(cos(a) * 1.02, 0.53, sin(a) * 1.02, 0.18, 0.047, 0.14, "cfe8d6", G.WATER)
		g.boulder(Vector3(cos(a) * 1.76, 0.34, sin(a) * 1.76), Vector3(0.1, 0.16, 0.1), PATINA, G.STEEL)
	_swan(g)


## Cuerpo, alas abiertas y el cuello en curva.
func _swan(g: G) -> void:
	_ring(g, 1.9, 0.45, 2.14, 0.32, DARK_BRONZE, G.STEEL)
	g.boulder(Vector3(0, 2.2, 0), Vector3(0.42, 0.34, 0.28), PATINA, G.STEEL)
	for side: int in [-1, 1]:
		for i in 6:
			var t := i / 5.0
			g.limb(Vector3(0.1 - t * 0.1, 2.36, side * 0.2), Vector3(0.25 + t * 0.55, 2.95 - t * 0.32, side * (0.62 + t * 0.2)), 0.11, 0.04, PATINA if i % 2 else "42594f", G.STEEL, 4)
	g.stem([Vector3(-0.3, 2.3, 0), Vector3(-0.62, 2.55, 0.04), Vector3(-0.52, 2.95, 0.08), Vector3(-0.34, 3.2, 0.1), Vector3(-0.46, 3.38, 0.1), Vector3(-0.66, 3.34, 0.1)], 0.13, 0.07, "5d7d70", G.STEEL, 6)
	g.limb(Vector3(-0.66, 3.34, 0.1), Vector3(-0.9, 3.22, 0.1), 0.05, 0.02, "c08f45", G.STEEL, 4)


## El pretil curvo donde quedaron el cuaderno y el lapicero.
func _bench(g: G) -> void:
	for i in 17:
		var x := (i-8)*0.28
		var z := -0.073*x*x
		g.box(x, 0.27, z, 0.285, 0.52, 0.46, "8f8674", G.CONCRETE)
		g.box(x, 0.56, z, 0.285, 0.10, 0.61, "bdb39c", G.CONCRETE)
		g.box(x, 0.27, z+0.24, 0.053, 0.056, 0.025, "463f37", G.STEEL)
	# Cuaderno olvidado y lapicero.
	g.box(0.32, 0.63, 0, 0.51, 0.035, 0.34, "b85136", G.CLOTH)
	g.box(0.32, 0.66, 0, 0.46, 0.025, 0.30, "fff3c3", G.PLAIN)
	g.box(0.55, 0.69, 0.04, 0.04, 0.029, 0.34, "205654")
