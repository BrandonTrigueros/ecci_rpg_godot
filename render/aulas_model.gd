@tool
class_name AulasModel extends Maquette
## Maquetas del edificio de Aulas y de Física-Matemática con su pasadizo.

enum Design { AULAS, MATE, TECHO, FAROL }

const GREY := "8a94a0"
const WHITE := "c9ced2"
const SKY := "8fb4cf"
const BAND := "3f72ad"
const DARK := ["26333d", "34505d", "1f2a33"]

@export var design := Design.AULAS:
	set(value):
		design = value
		if is_node_ready():
			show_design()


func _draw_design(g: G) -> void:
	match design:
		Design.AULAS: _classrooms(g)
		Design.MATE: _maths(g)
		Design.TECHO: _walkway(g)
		Design.FAROL:
			g.limb(Vector3.ZERO, Vector3(0, 2.7, 0), 0.06, 0.045, "20262b", G.STEEL, 6)
			g.limb(Vector3(0, 2.65, 0), Vector3(0, 2.95, 0), 0.08, 0.22, "ffe9bd", G.BRASS, 8)
			g.limb(Vector3(0, 2.95, 0), Vector3(0, 3.05, 0), 0.27, 0.16, "20262b", G.STEEL, 8)


## Aulas: columnas gruesas con anillos, franjas de ventana y cajas de lámina arriba, una amarilla.
## Los cuatro pisos reales están comprimidos: la cámara solo muestra los primeros cinco metros.
func _classrooms(g: G) -> void:
	g.box(0, 2.6, -2.2, 20, 5.2, 3.2, "6f7882", G.CONCRETE)
	var boxes := [WHITE, SKY, "eaa718", WHITE, SKY]
	for bay in 5:
		var x := -8.0 + bay * 4
		if bay != 3:
			g.box(x, 0.42, -0.5, 3.3, 0.84, 0.24, "c3c7ca", G.BRICK)
			windows(g, x - 1.65, x + 1.65, 1.13, 0.5, -0.42, 5, "59636c", DARK)
			g.box(x, 1.62, -0.45, 3.4, 0.42, 0.42, "98a2ab", G.CONCRETE)
			windows(g, x - 1.65, x + 1.65, 2.08, 0.4, -0.42, 5, "59636c", DARK)
		# Caja de lámina en voladizo, con su ventana.
		g.box(x, 3.3, 0.1, 3.3, 1.7, 1.3, boxes[bay], G.ZINC)
		g.box(x, 3.66, 0.77, 2.8, 0.74, 0.05, boxes[bay], G.PAINT)
		windows(g, x - 1.3, x + 1.3, 3.68, 0.58, 0.82, 3, boxes[bay], DARK)
		g.box(x, 2.42, 0.1, 3.36, 0.08, 1.36, "5d666f", G.PAINT)
	# Entrada en sombra, al final de la rampa.
	g.box(4, 1.0, -1.1, 3.3, 2.0, 0.2, "12161b")
	g.box(4, 0.02, -0.4, 3.3, 0.04, 1.5, "4b4a47", G.CONCRETE)
	g.box(4, 2.2, -0.35, 3.4, 0.4, 0.5, "9aa3ab", G.CONCRETE)
	g.box(2.75, 1.0, -0.95, 0.5, 1.5, 0.05, "dcdfd8", G.CLOTH)
	g.box(5.2, 1.15, -0.95, 0.8, 0.9, 0.05, "2f6d4f", G.CLOTH)
	for i in 6:
		var x := -10.0 + i * 4
		g.box(x, 2.4, 0.05, 0.72, 4.8, 0.9, GREY, G.CONCRETE)
		for ring in 5:
			g.box(x, 0.3 + ring * 0.95, 0.06, 0.82, 0.09, 1.0, "a9b2bb", G.CONCRETE)
		g.limb(Vector3(x + 0.44, 0, 0.42), Vector3(x + 0.44, 4.7, 0.42), 0.05, 0.05, "d5d9da", G.PAINT, 5)
	g.box(0, 4.75, -0.5, 21, 0.4, 3.2, "a3adb6", G.CONCRETE)
	# Rampa de la entrada entre muros bajos.
	for side: int in [-1, 1]:
		g.box(4 + side * 1.85, 0.32, 2.2, 0.32, 0.64, 3.4, "a39c8c", G.CONCRETE)
		g.box(4 + side * 1.85, 0.66, 2.2, 0.4, 0.07, 3.48, "c4bcaa", G.CONCRETE)


## Física-Matemática: franjas blancas y azules, la boca del pasadizo y el auditorio azul.
func _maths(g: G) -> void:
	# El edificio deja el hueco del pasadizo entre x = 1.3 y x = 4.1.
	g.box(-3.6, 3.2, -2.2, 9.8, 6.4, 3.0, "d6dade", G.CONCRETE)
	g.box(2.7, 4.5, -2.2, 2.8, 3.8, 3.0, "d6dade", G.CONCRETE)
	g.box(2.7, 1.3, -3.2, 2.8, 2.6, 0.2, "0c0f14")
	g.box(2.7, 0.01, -1.8, 2.8, 0.03, 3.0, "4b4a47", G.CONCRETE)
	for side: int in [-1, 1]:
		g.box(2.7 + side * 1.42, 1.3, -1.9, 0.1, 2.6, 2.6, "39516c", G.PAINT)
	# Luz al fondo: del otro lado está Económicas.
	g.box(2.7, 1.05, -3.08, 1.1, 1.9, 0.03, "ffdf9e", G.BRASS)
	g.box(2.7, 1.05, -3.05, 0.07, 1.9, 0.04, "2a3038", G.STEEL)
	for level in 3:
		var y := level * 2.05
		g.box(-3.6, y + 0.5, -0.62, 9.8, 0.9, 0.2, "dfe2e3", G.CONCRETE)
		windows(g, -8.4, -3.1, y + 1.3, 0.72, -0.56, 9, "9fb0bd", DARK)
		windows(g, -1.5, 1.2, y + 1.3, 0.72, -0.56, 4, "9fb0bd", DARK)
		g.box(-3.6, y + 1.88, -0.35, 10.1, 0.34, 0.9, BAND, G.PAINT)
	g.box(2.7, 2.78, -0.35, 2.9, 0.34, 0.9, BAND, G.PAINT)
	g.box(2.7, 4.2, -0.6, 2.9, 2.4, 0.2, "dfe2e3", G.CONCRETE)
	# Caja de escaleras acristalada.
	g.box(-2.3, 3.2, -0.35, 1.5, 6.4, 0.6, "35505f", G.GLASS)
	for i in 9:
		g.box(-2.3, 0.4 + i * 0.72, -0.02, 1.5, 0.05, 0.05, "e5e8ea", G.STEEL)
	for x: float in [-3.05, -2.55, -2.05, -1.55]:
		g.box(x, 3.2, -0.02, 0.05, 6.4, 0.05, "e5e8ea", G.STEEL)
	# Auditorio: un volumen ciego de repello azul.
	g.box(6.7, 2.1, -1.4, 5.0, 4.2, 4.6, "2f6fb5", G.CONCRETE)
	g.box(6.7, 4.25, -1.4, 5.2, 0.16, 4.8, "24527f", G.PAINT)
	g.box(5.0, 1.05, 0.93, 0.9, 2.0, 0.06, "1c232b", G.STEEL)


## Pasillo de la entrada. De la cubierta transparente solo se dibujan los arcos: dejan ver el pasadizo.
func _walkway(g: G) -> void:
	for x: float in [-1.35, 1.35]:
		for z: float in [0.4, 2.6, 4.8]:
			g.limb(Vector3(x, 0, z), Vector3(x, 2.45, z), 0.055, 0.055, "39424a", G.STEEL, 5)
		g.box(x, 2.48, 2.6, 0.09, 0.14, 5.2, "39424a", G.STEEL)
	for i in 6:
		var z := i * 0.95 + 0.2
		g.stem([Vector3(-1.5, 2.5, z), Vector3(-0.6, 2.72, z), Vector3(0.6, 2.72, z), Vector3(1.5, 2.5, z)], 0.04, 0.04, "566069", G.STEEL, 4)
