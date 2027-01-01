@tool
class_name QuebradaModel extends Maquette
## Maquetas de la zona verde: Económicas, el Anexo de la ECCI y los muebles del parque.

enum Design { ECONOMICAS, ANEXO, BARANDA, GLOBOS, MESA, MURETE, PIEDRAS, ESTACION, BARQUITO, AVISO }

const CONCRETE := "9d978a"
const YELLOW := "e0a81f"
const NAVY := "243f86"
const DARK := ["26333d", "34505d", "1f2a33"]

@export var design := Design.ECONOMICAS:
	set(value):
		design = value
		if is_node_ready():
			show_design()


func _draw_design(g: G) -> void:
	match design:
		Design.ECONOMICAS: _economics(g)
		Design.ANEXO: _annex(g)
		Design.BARANDA:
			# Como la de la acera real: tubo gris y el pasamanos del medio amarillo.
			rail(g, Vector3(-2, 0, 0), Vector3(2, 0, 0), "6b757c", 0.95, 3, 1.0)
			g.limb(Vector3(-2, 0.66, 0.02), Vector3(2, 0.66, 0.02), 0.045, 0.045, YELLOW, G.PAINT, 4)
		Design.GLOBOS:
			g.limb(Vector3.ZERO, Vector3(0, 2.6, 0), 0.06, 0.045, "20262b", G.STEEL, 6)
			g.limb(Vector3(-0.42, 2.6, 0), Vector3(0.42, 2.6, 0), 0.035, 0.035, "20262b", G.STEEL, 4)
			for side: int in [-1, 1]:
				g.boulder(Vector3(side * 0.42, 2.68, 0), Vector3(0.19, 0.3, 0.19), "fff0cc", G.BRASS)
		Design.MESA:
			g.box(0, 0.36, 0, 0.34, 0.7, 0.34, "8a8476", G.CONCRETE)
			g.box(0, 0.74, 0, 1.5, 0.1, 0.9, "b5ad9b", G.CONCRETE)
			for side: int in [-1, 1]:
				g.box(0, 0.2, side * 0.78, 1.1, 0.4, 0.2, "8a8476", G.CONCRETE)
				g.box(0, 0.42, side * 0.78, 1.5, 0.09, 0.36, "b5ad9b", G.CONCRETE)
		Design.MURETE:
			arc(g, Vector3(0, 0, -3), 3.0, -1.05, 1.05, 0.34, 0.48, "8d8677")
			arc(g, Vector3(0, 0.44, -3), 3.0, -1.05, 1.05, 0.44, 0.1, "b5ad9b")
		Design.PIEDRAS:
			for spot: Vector4 in [Vector4(0, 0, 0.62, 0.5), Vector4(0.85, 0.25, 0.42, 0.34), Vector4(-0.72, 0.3, 0.36, 0.28), Vector4(0.25, 0.62, 0.28, 0.2)]:
				g.boulder(Vector3(spot.x, 0, spot.y), Vector3(spot.z, spot.w, spot.z * 0.8), g.pick(["827d6e", "716c60", "8f8875"]))
		Design.ESTACION:
			# Poste con medidor de nivel: la quebrada sube rápido cuando llueve.
			g.limb(Vector3(0, -0.3, 0), Vector3(0, 2.2, 0), 0.05, 0.05, "d5d9da", G.PAINT, 6)
			g.box(0, 1.9, 0.02, 0.44, 0.34, 0.24, "d9dcd6", G.STEEL)
			g.box(0, 2.32, -0.04, 0.6, 0.04, 0.4, "1f3a63", G.GLASS)
			for i in 6:
				g.box(0, 0.1 + i * 0.22, 0.06, 0.16, 0.11, 0.02, "d24b36" if i % 2 else "f0eee4", G.PAINT)
		Design.BARQUITO: boat(g, "5fb0c4")
		Design.AVISO:
			for side: int in [-1, 1]:
				g.limb(Vector3(side * 0.34, 0, 0), Vector3(side * 0.34, 1.35, 0), 0.04, 0.04, "4a5058", G.STEEL, 4)
			g.box(0, 1.12, 0.05, 0.94, 0.62, 0.05, YELLOW, G.PAINT)
			g.box(0, 1.12, 0.08, 0.84, 0.52, 0.02, "f4ecd8", G.PAINT)
			g.box(0, 1.3, 0.1, 0.84, 0.16, 0.02, "b8352c", G.PAINT)
			for line in 2:
				g.box(0, 1.1 - line * 0.12, 0.1, 0.62 - line * 0.2, 0.05, 0.02, "2a3238", G.PAINT)


## Barquito de papel doblado, de dos palmos. `flag` pinta la banderita.
static func boat(g: G, flag: String) -> void:
	for side: int in [-1, 1]:
		var keel := [Vector3(-0.16, -0.02, 0.03 * side), Vector3(0.16, -0.02, 0.03 * side)]
		var lip := Vector3(0, 0.12, 0.13 * side)
		var faces := [[keel[0], keel[1], lip], [keel[0], lip, Vector3(-0.33, 0.21, 0)], [keel[1], Vector3(0.33, 0.21, 0), lip],
				[Vector3(-0.15, 0.08, 0.05 * side), Vector3(0.15, 0.08, 0.05 * side), Vector3(0, 0.36, 0)]]
		for i in faces.size():
			g.paint("f4eedd" if i % 2 == 0 else "d8d2c4", G.PAINT)
			var out := Vector3(0, 0.45, side).normalized()
			g.quad(faces[i][0], faces[i][1], faces[i][2], faces[i][2], out)
			g.quad(faces[i][1], faces[i][0], faces[i][2], faces[i][2], out)
	g.limb(Vector3(0, 0.34, 0), Vector3(0, 0.56, 0), 0.012, 0.012, "6f5640", G.TIMBER, 4)
	g.box(0.08, 0.5, 0, 0.16, 0.1, 0.012, flag, G.PAINT)


## Ciencias Económicas: mole de concreto, franjas amarillas con aleros azules y escalera exterior.
func _economics(g: G) -> void:
	g.box(0, 3.1, -2.1, 16, 6.2, 3.4, CONCRETE, G.CONCRETE)
	g.box(-5.9, 3.5, -0.6, 4.4, 7.0, 1.0, "aaa396", G.CONCRETE)
	for level in 3:
		var y := level * 2.0
		if level > 0:
			g.box(2.2, y + 0.35, -0.3, 11.4, 0.72, 0.2, YELLOW, G.PAINT)
			windows(g, -3.4, 7.8, y + 1.0, 0.62, -0.28, 14, "39424a", DARK)
			roof(g, -3.6, 8.0, Vector2(-0.3, y + 1.62), Vector2(0.62, y + 1.22), NAVY, G.ZINC)
		g.box(2.2, y + 1.78, -0.25, 11.6, 0.3, 0.5, "8b8578", G.CONCRETE)
	# Planta baja azul, con la puerta iluminada.
	g.box(2.2, 0.85, -0.32, 11.4, 1.7, 0.16, "2c55a0", G.PAINT)
	windows(g, 3.9, 7.6, 1.05, 0.9, -0.2, 5, YELLOW, DARK)
	g.box(0.6, 0.95, -0.2, 2.3, 1.9, 0.1, "1a2026", G.STEEL)
	for side: int in [-1, 1]:
		g.box(0.6 + side * 0.56, 0.95, -0.13, 1.02, 1.76, 0.05, "557c86", G.GLASS)
		g.box(0.6 + side * 0.1, 0.95, -0.08, 0.05, 0.6, 0.05, YELLOW, G.PAINT)
	g.box(0.6, 1.9, -0.1, 2.5, 0.1, 0.3, "ffe9b0", G.BRASS)
	# El alero azul que rodea la entrada; encima va el rótulo.
	g.box(2.2, 2.2, 0.12, 11.9, 0.44, 0.94, "3d6d9c", G.PAINT)
	g.box(2.2, 2.44, 0.12, 12.0, 0.06, 1.0, "2b4f78", G.ZINC)
	for x: float in [-3.3, 7.7]:
		g.limb(Vector3(x, 0, 0.48), Vector3(x, 2, 0.48), 0.07, 0.07, "26333d", G.STEEL, 5)
	# Escalera exterior en zigzag con pasamanos amarillo.
	for level in 2:
		var y := level * 2.0
		for half in 2:
			var from := Vector3(-7.4 if half == 0 else -4.4, y + half, 0.35 + (0.0 if half == 0 else 0.75))
			var to := Vector3(-4.4 if half == 0 else -7.4, y + half + 1, from.z)
			for i in 6:
				var at := from.lerp(to, (i + 0.5) / 6)
				g.box(at.x, at.y, at.z, 0.52, 0.07, 0.7, "4a5058", G.STEEL)
			rail(g, from + Vector3(0, 0, 0.36), to + Vector3(0, 0, 0.36), YELLOW, 0.85, 3, 0.75)
			g.limb(from + Vector3(0, -0.08, 0.34), to + Vector3(0, -0.08, 0.34), 0.07, 0.07, "3a4047", G.STEEL, 4)
		g.box(-4.1, y + 1, 0.7, 0.9, 0.08, 1.5, "4a5058", G.STEEL)
		g.box(-7.6, y + 2, 0.7, 0.9, 0.08, 1.5, "4a5058", G.STEEL)
	for x: float in [-7.9, -3.8]:
		g.limb(Vector3(x, 0, 1.4), Vector3(x, 5, 1.4), 0.07, 0.07, "3a4047", G.STEEL, 5)
	g.box(0, 6.3, -1.9, 16.3, 0.3, 4.0, "7d776b", G.CONCRETE)


## Anexo de la ECCI: dos bloques altos de concreto claro, parasoles blancos y techo inclinado.
func _annex(g: G) -> void:
	for side: int in [-1, 1]:
		var x := side * 4.9
		g.box(x, 3.7, -2.2, 8.2, 7.4, 3.8, "c2b9a6", G.CONCRETE)
		for level in 3:
			var y := level * 2.3
			windows(g, x - 3.6, x + 1.7, y + 1.15, 1.35, -0.28, 8, "6f7a80", ["2f4754", "3d6070", "263640"])
			# Parasoles de lamas blancas delante del vidrio.
			if level > 0:
				for panel in 2:
					g.box(x - 2.35 + panel * 2.65, y + 1.2, 0.16, 2.2, 1.35, 0.1, "dfe1dd", G.LOUVER)
				g.box(x - 0.95, y + 0.5, 0.1, 5.5, 0.06, 0.34, "8d949a", G.STEEL)
			g.box(x - 0.9, y + 2.08, -0.2, 5.8, 0.28, 0.3, "aea593", G.CONCRETE)
			g.box(x + 2.85, y + 1.25, -0.27, 0.5, 0.95, 0.06, "26343d", G.GLASS)
		g.box(x + 2.9, 3.7, -0.3, 2.3, 7.4, 0.06, "cbc2af", G.CONCRETE)
		roof(g, x - 4.5, x + 4.5, Vector2(-4, 7.3), Vector2(1.0, 7.9), "8e979c", G.ZINC)
	# Vestíbulo de vidrio entre los dos bloques, con la entrada.
	g.box(0, 2.9, -2.0, 1.8, 5.8, 3.0, "37525f", G.GLASS)
	for i in 6:
		g.box(0, 0.05 + i * 1.1, -0.44, 1.8, 0.07, 0.08, "dfe1dd", G.STEEL)
	g.box(0, 1.05, -0.4, 1.5, 2.0, 0.08, "1a2026", G.STEEL)
	for side: int in [-1, 1]:
		g.box(side * 0.37, 1.05, -0.34, 0.64, 1.85, 0.05, "5f8791", G.GLASS)
	g.box(0, 2.3, 0.15, 3.2, 0.14, 1.5, "8d949a", G.STEEL)
	g.box(0, 2.2, 0.4, 2.2, 0.06, 0.2, "fff0c4", G.BRASS)
