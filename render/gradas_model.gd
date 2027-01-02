@tool
class_name GradasModel extends Maquette
## Maquetas de las gradas del Pretil y la Plaza 24 de Abril.

enum Design { GENERALES, BIBLIOTECA, NINO_DE_PIE, NINA_EN_EL_MURO, NINO_EN_LA_GRADA, BULTO, LAMPARA, EMERGENCIA, BUSTO, BANCA, JUAN_Y_MARIA }

const MAUVE := "7f5c58"
const CALADO := "d94a28"
const LILAC := "a79bab"
const BLUE := "5d7f9b"
const PALE := "b4c3c9"
const BRONZE := "46392b"
const SLAB := "a39c8c"
## Colores de una figura: pelo, piel, camisa, pantalón y zapatos. Los niños son de bronce entero.
const CAST: Array[String] = ["372c21", BRONZE, BRONZE, BRONZE, BRONZE]
const MARIA: Array[String] = ["221d24", "b9795a", "e6ded2", "2a2831", "c4a07f"]
const JUAN: Array[String] = ["221d24", "a9694a", "8fb7cc", "2c5f43", "8a6446"]

@export var design := Design.GENERALES:
	set(value):
		design = value
		if is_node_ready():
			show_design()


func _draw_design(g: G) -> void:
	match design:
		Design.GENERALES: _generales(g)
		Design.BIBLIOTECA: _library(g)
		Design.NINO_DE_PIE:
			_figure(g, Vector3(0, 0.62, 0), Vector3(0, 1.08, 0.02), [Vector3(-0.56, 0.92, 0.1), Vector3(0.56, 0.98, 0.04)],
					[Vector3(-0.1, 0.33, 0.03), Vector3(0.1, 0.33, -0.02)], [Vector3(-0.13, 0, 0.06), Vector3(0.12, 0, -0.06)])
		Design.NINA_EN_EL_MURO:
			_figure(g, Vector3(0, 0.1, 0), Vector3(0, 0.55, 0.05), [Vector3(-0.24, 0.05, 0.03), Vector3(0.1, 0.2, 0.3)],
					[Vector3(-0.1, 0.1, 0.34), Vector3(0.1, 0.1, 0.34)], [Vector3(-0.1, -0.3, 0.36), Vector3(0.14, -0.27, 0.42)])
			g.limb(Vector3(0, 0.78, -0.08), Vector3(0.02, 0.42, -0.12), 0.05, 0.02, BRONZE, G.BRONZE, 5)
		Design.NINO_EN_LA_GRADA:
			_figure(g, Vector3(0, 0.1, 0), Vector3(0, 0.5, 0.16), [Vector3(-0.07, 0.44, 0.4), Vector3(0.09, 0.4, 0.42)],
					[Vector3(-0.15, 0.3, 0.34), Vector3(0.15, 0.3, 0.34)], [Vector3(-0.13, -0.12, 0.44), Vector3(0.13, -0.12, 0.44)])
		Design.BULTO:
			g.boulder(Vector3(0, 0.04, 0), Vector3(0.24, 0.3, 0.16), BRONZE, G.BRONZE)
			g.stem([Vector3(-0.16, 0.1, 0.14), Vector3(-0.3, 0.05, 0.3), Vector3(-0.1, 0.03, 0.34), Vector3(0.1, 0.1, 0.16)], 0.025, 0.025, BRONZE, G.BRONZE, 4)
		Design.LAMPARA:
			g.box(0, 0, -0.02, 0.34, 0.34, 0.06, "6f736b", G.STEEL)
			g.boulder(Vector3(0, -0.06, 0.05), Vector3(0.14, 0.15, 0.1), "ffe3a6", G.BRASS)
		Design.EMERGENCIA:
			g.box(0, 0.06, 0, 0.5, 0.12, 0.5, SLAB, G.CONCRETE)
			g.box(0, 1.2, 0, 0.26, 2.3, 0.26, "1f5fae", G.PAINT)
			g.box(0, 1.35, 0.135, 0.18, 0.3, 0.02, "dfe6ea", G.STEEL)
			g.box(0, 1.28, 0.15, 0.07, 0.07, 0.02, "e0452f", G.BRASS)
			g.limb(Vector3(0, 2.35, 0), Vector3(0, 2.6, 0), 0.1, 0.08, "7fc4ff", G.BRASS, 8)
		Design.BUSTO:
			g.box(0, 0.1, 0, 1.0, 0.2, 1.0, SLAB, G.CONCRETE)
			g.box(0, 0.72, 0, 0.56, 1.08, 0.56, "8d8576", G.STONE)
			g.box(0, 0.8, 0.29, 0.36, 0.24, 0.02, "b98f4a", G.BRONZE)
			g.boulder(Vector3(0, 1.36, 0), Vector3(0.28, 0.24, 0.2), BRONZE, G.BRONZE)
			g.limb(Vector3(0, 1.45, 0), Vector3(0, 1.68, 0.02), 0.09, 0.08, BRONZE, G.BRONZE, 7)
			g.boulder(Vector3(0, 1.72, 0.03), Vector3(0.14, 0.24, 0.15), BRONZE, G.BRONZE)
		Design.BANCA:
			for x: float in [-0.58, 0.58]:
				g.box(x, 0.2, 0, 0.18, 0.4, 0.38, "8a8476", G.CONCRETE)
			g.box(0, 0.45, 0, 1.7, 0.12, 0.52, "b5ad9b", G.CONCRETE)
		Design.JUAN_Y_MARIA: _couple(g)


## Estudios Generales visto desde las gradas: losas corridas, corredores abiertos y bloque calado rojo.
func _generales(g: G) -> void:
	g.box(0, 3.6, -2.3, 14, 7.2, 2.2, "54454d", G.CONCRETE)
	for level in 3:
		var y := level * 2.2
		g.box(0, y + 1.0, -1.08, 14, 2.0, 0.1, LILAC, G.CONCRETE)
		windows(g, -6.8, 4.6, y + 1.42, 0.5, -0.98, 16, "3b3f48", ["2c3b46", "35505a", "24313c"])
		g.box(0, y + 2.08, -0.45, 14.2, 0.40, 1.5, "93706b", G.CONCRETE)
		g.box(0, y + 1.86, -0.5, 14.1, 0.05, 1.36, "6c524f", G.PLAIN)
		if level > 0:
			rail(g, Vector3(-7, y, 0.2), Vector3(5, y, 0.2), "4b4650", 0.78, 4, 0.8)
	# Puertas del primer piso, en sombra.
	for x: float in [-3.4, 0.25]:
		g.box(x, 0.95, -0.96, 1.5, 1.9, 0.08, "191c23", G.GLASS)
	for x: float in [-5.5, -1.75, 2.6]:
		for level in 3:
			g.box(x, level * 2.2 + 0.94, 0.16, 1.9, 1.9, 0.16, CALADO, G.LATTICE)
			for side: int in [-1, 1]:
				g.box(x + side * 0.98, level * 2.2 + 0.94, 0.18, 0.09, 1.9, 0.24, "a83a24", G.PAINT)
	# Torre de las escaleras, de vidrio, con los tramos a la vista.
	g.box(5.95, 3.3, -0.7, 2.1, 6.6, 1.5, "3f5560", G.GLASS)
	for i in 6:
		g.limb(Vector3(5.1, i * 1.1 + 0.1, 0.1), Vector3(6.8, i * 1.1 + 1.1, 0.1) if i % 2 == 0 else Vector3(6.8, i * 1.1 + 0.1, 0.1), 0.06, 0.06, "d8d2c6", G.PAINT, 4)
		g.box(5.95, i * 1.1 + 0.55, 0.09, 2.1, 0.05, 0.05, "e6e2d8", G.STEEL)
	for x: float in [4.92, 5.45, 5.98, 6.5, 6.98]:
		g.box(x, 3.3, 0.1, 0.06, 6.6, 0.06, "e6e2d8", G.STEEL)
	g.box(0, 6.95, -0.7, 14.5, 0.9, 3.2, MAUVE, G.CONCRETE)
	g.box(0, 7.42, -0.7, 14.6, 0.08, 3.3, "4d3836", G.STEEL)


## Biblioteca Carlos Monge: bandas de celosía, parales dobles de acero y alero inclinado.
func _library(g: G) -> void:
	g.box(0, 3.1, -1.7, 13, 6.2, 2.6, "7f93a3", G.CONCRETE)
	windows(g, -6.4, 6.4, 1.1, 1.7, -0.34, 18, "c5d0d4", ["2b3c47", "395664", "223039", "46616b"])
	for i in 5:
		g.box(-6.3 + i * 3.15, 1.1, -0.2, 0.5, 2.2, 0.5, BLUE, G.PAINT)
	for x: float in [-4.7, 4.7]:
		g.box(x, 0.5, -0.24, 1.9, 0.9, 0.08, PALE, G.PAINT)
	# Dintel donde van las letras.
	g.box(0, 2.45, -0.05, 13.2, 0.55, 0.75, "8ea5b0", G.CONCRETE)
	g.box(0, 2.75, 0.02, 13.3, 0.07, 0.95, "d3dbdb", G.CONCRETE)
	for level in 2:
		var y := 2.8 + level * 1.75
		g.box(0, y + 0.3, -0.3, 13, 0.55, 0.12, PALE, G.PAINT)
		windows(g, -6.4, 6.4, y + 0.82, 0.5, -0.28, 22, "9fb0b6", ["31454f", "3f6270", "283a44"])
		g.box(0, y + 1.33, 0.1, 13, 0.62, 0.1, "46525c", G.LATTICE)
		g.box(0, y + 1.68, -0.05, 13.1, 0.08, 0.6, "c3cdce", G.STEEL)
	for i in 5:
		for side: int in [-1, 1]:
			g.limb(Vector3(-5.6 + i * 2.8 + side * 0.09, 0, 0.42), Vector3(-5.6 + i * 2.8 + side * 0.09, 6.2, 0.42), 0.05, 0.05, "c3cdce", G.STEEL, 5)
	roof(g, -7, 7, Vector2(-3, 6.3), Vector2(1.1, 6.75), "6d7c86", G.ZINC)


## «Juan y María», de Leda Astorga (1992): dos personas de concreto pintado que se dan la mano.
func _couple(g: G) -> void:
	var maria := Vector3(-0.46, 1.34, 0)
	var juan := Vector3(0.46, 1.42, 0)
	_figure(g, Vector3(-0.46, 0.84, 0), maria, [Vector3(-0.52, 1.02, 0.27), Vector3(-0.03, 0.98, 0.16)],
			[Vector3(-0.55, 0.44, 0.06), Vector3(-0.37, 0.44, 0.02)], [Vector3(-0.56, 0, 0.1), Vector3(-0.36, 0, 0)], MARIA, G.PAINT)
	_figure(g, Vector3(0.46, 0.9, 0), juan, [Vector3(0.03, 0.98, 0.16), Vector3(0.68, 0.86, 0.08)],
			[Vector3(0.36, 0.47, 0.03), Vector3(0.56, 0.47, 0.05)], [Vector3(0.35, 0, 0.02), Vector3(0.58, 0, 0.08)], JUAN, G.PAINT)
	# Ella: pelo colocho con flores, delantal rojo y un libro. Él: chaleco azul y bigote.
	g.boulder(maria + Vector3(-0.02, 0.02, -0.12), Vector3(0.2, 0.34, 0.15), MARIA[0], G.PAINT)
	for spot: Vector3 in [Vector3(-0.17, 0.3, 0.06), Vector3(-0.1, 0.37, 0.07)]:
		g.boulder(maria + spot, Vector3(0.05, 0.06, 0.05), "e0648c", G.PAINT)
	g.box(-0.46, 1.03, 0.13, 0.27, 0.42, 0.08, "c23a34", G.PAINT)
	g.box(-0.5, 1.06, 0.27, 0.19, 0.24, 0.06, "e2ab3c", G.PAINT)
	g.box(0.46, 1.12, 0.12, 0.28, 0.42, 0.08, "2d5d94", G.PAINT)
	g.box(0.46, 1.12, 0.165, 0.07, 0.42, 0.02, JUAN[2], G.PAINT)
	g.box(0.46, 1.52, 0.115, 0.12, 0.035, 0.03, JUAN[0], G.PAINT)


## Figura armada desde sus articulaciones: caderas, cuello, manos, rodillas y pies.
func _figure(g: G, hip: Vector3, neck: Vector3, hands: Array, knees: Array, feet: Array, tones := CAST, kind := G.BRONZE) -> void:
	g.limb(hip + Vector3.DOWN * 0.07, neck + Vector3.DOWN * 0.07, 0.13, 0.16, tones[2], kind, 7)
	g.limb(neck + Vector3.DOWN * 0.08, neck + Vector3.UP * 0.06, 0.07, 0.05, tones[1], kind, 6)
	g.boulder(neck + Vector3.UP * 0.07, Vector3(0.1, 0.24, 0.11), tones[1], kind)
	g.boulder(neck + Vector3(0, 0.15, -0.02), Vector3(0.115, 0.19, 0.12), tones[0], kind)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var shoulder := neck + Vector3(side * 0.16, -0.09, 0)
		g.stem([shoulder, shoulder.lerp(hands[i], 0.5) + Vector3(side * 0.03, -0.05, 0), hands[i]], 0.06, 0.034, tones[2], kind, 5)
		g.boulder(hands[i] + Vector3.DOWN * 0.03, Vector3(0.045, 0.07, 0.045), tones[1], kind)
		g.stem([hip + Vector3(side * 0.08, 0, 0), knees[i], feet[i]], 0.088, 0.046, tones[3], kind, 6)
		g.box(feet[i].x, feet[i].y + 0.035, feet[i].z + 0.05, 0.1, 0.08, 0.21, tones[4], kind)
