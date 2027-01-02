@tool
class_name Thicket extends Prop
## Macizo de plantas y piedras. Crece solo sobre zacate o tierra y deja libres senderos, agua y gradas.
## Las especies altas quedan atrás y las bajas al frente; para que una salga más, se repite en la lista.

## Las plantas altas se agrupan en mallas de este tamaño: solo se desvanece la que tapa al personaje.
const PATCH := 2.5
## Las bajas nunca tapan: van en mallas grandes, que se dibujan más rápido.
const LOW_PATCH := 10.0
const LOW := 0.6
const CELL := 0.5

## Ancho y fondo, en celdas, desde la esquina noroeste.
@export var size := Vector2(4, 2)
@export var species: Array[Flora.Species] = []
## Plantas por metro cuadrado.
@export_range(0.1, 6, 0.1) var density := 1.6
## Apagado se puede cruzar: pasto, cobertura y flores bajas.
@export var solid := true
## Cambiarlo da otra distribución.
@export var mix := 1


class Patch:
	var area: Rect2
	var base := INF
	var top := -INF
	var mesh: MeshInstance3D


var patches: Array[Patch] = []


func rect() -> Rect2:
	return Rect2(global_position.x, global_position.z, size.x, size.y)


## Lo llama el piso cuando ya conoce su terreno.
func grow(floor_node: Floor) -> void:
	patches.clear()
	for old in get_children():
		if old.has_meta("hecho"):
			old.free()
	if species.is_empty():
		return
	_plant(floor_node)
	if solid:
		_block(floor_node)


func _plant(floor_node: Floor) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = mix * 7919
	var spots: Array[Vector2] = []
	var kinds: Array[Flora.Species] = []
	# Una cuadrícula con desorden reparte mejor que el azar puro.
	var step := 1.0 / sqrt(density)
	var bed := rect()
	for row in ceili(size.y / step):
		for column in ceili(size.x / step):
			var spot := bed.position + Vector2(column + rng.randf_range(0.1, 0.9), row + rng.randf_range(0.1, 0.9)) * step
			if bed.has_point(spot) and floor_node.can_grow(spot):
				spots.append(spot)
				kinds.append(species[rng.randi() % species.size()])
	kinds.sort_custom(func(a: Flora.Species, b: Flora.Species) -> bool: return Flora.TALL[a] > Flora.TALL[b])
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	var patch_size := PATCH if species.any(func(kind: Flora.Species) -> bool: return Flora.TALL[kind] > LOW) else LOW_PATCH
	var tools: Dictionary[Vector2i, Flora.G] = {}
	var found: Dictionary[Vector2i, Patch] = {}
	for i in spots.size():
		var key := Vector2i(((spots[i] - rect().position) / patch_size).floor())
		if not tools.has(key):
			tools[key] = Flora.G.new(mix * 31 + key.x * 7 + key.y * 1013)
			found[key] = Patch.new()
			found[key].area = Rect2(spots[i], Vector2.ZERO)
		var ground := floor_node.height_at(spots[i])
		Flora.draw(tools[key], kinds[i], Vector3(spots[i].x, ground, spots[i].y) - global_position)
		found[key].area = found[key].area.expand(spots[i])
		found[key].base = minf(found[key].base, ground)
		found[key].top = maxf(found[key].top, ground + Flora.TALL[kinds[i]])
	for key in tools:
		var patch := found[key]
		patch.area = patch.area.grow(0.35)
		patch.mesh = MeshInstance3D.new()
		patch.mesh.mesh = tools[key].finish()
		patches.append(patch)
		_add(patch.mesh)


## Cajas de las celdas donde sí creció algo, unidas por filas.
func _block(floor_node: Floor) -> void:
	var open: Array[Rect2] = []
	for row in roundi(size.y / CELL):
		var runs: Array[Rect2] = []
		for column in roundi(size.x / CELL):
			var cell := Rect2(rect().position + Vector2(column, row) * CELL, Vector2.ONE * CELL)
			if not floor_node.can_grow(cell.get_center()):
				continue
			if runs.is_empty() or not is_equal_approx(runs[-1].end.x, cell.position.x):
				runs.append(cell)
			else:
				runs[-1] = runs[-1].merge(cell)
		# Una fila igual a la anterior alarga la misma caja.
		for run in runs:
			var above := open.find_custom(func(box: Rect2) -> bool:
				return is_equal_approx(box.position.x, run.position.x) and is_equal_approx(box.end.x, run.end.x) and is_equal_approx(box.end.y, run.position.y))
			if above >= 0:
				open[above] = open[above].merge(run)
			else:
				open.append(run)
	for box in open:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(box.size.x, 2, box.size.y)
		shape.position = Vector3(box.get_center().x, 1, box.get_center().y) - Vector3(global_position.x, 0, global_position.z)
		_add(shape)


func _add(node: Node3D) -> void:
	node.set_meta("hecho", true)
	add_child(node)
