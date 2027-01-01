@tool
class_name TerrainMesh
## Lo que se ve del relieve: el suelo inclinado, los cortes verticales y el agua.

const G := preload("res://render/garden_mesh.gd")
## Por debajo de este desnivel no hay corte: es la misma superficie.
const SEAM := 0.03


## Suelo de una sala, o de los alrededores si `hole` marca lo que ya cubren las salas.
static func ground(relief: Relief, area: Rect2i, hole := Rect2i()) -> ArrayMesh:
	return _surroundings(relief, area, hole) if hole.has_area() else _room(relief, area)


## Cada celda guarda sus propias esquinas, porque el terreno puede cortarse entre una y otra.
static func _room(relief: Relief, area: Rect2i) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var heights := relief.heights()
	var origin := (area.position - relief.area.position) * 2
	# Una sala plana cabe en un solo cuadro.
	var step := Vector2(area.size) if _is_flat(relief, origin, area.size * 2) else Vector2.ONE * Relief.STEP
	for z in roundi(area.size.y / step.y):
		for x in roundi(area.size.x / step.x):
			var cell := relief.index(origin.x + x, origin.y + z)
			for i: int in [0, 1, 2, 0, 2, 3]:
				var corner := (Vector2(x, z) + Vector2(1 if i in [1, 2] else 0, 1 if i >= 2 else 0)) * step
				tool.set_uv(corner / Vector2(area.size))
				tool.add_vertex(Vector3(area.position.x + corner.x, heights[cell + i], area.position.y + corner.y))
	tool.generate_normals()
	return tool.commit()


static func _is_flat(relief: Relief, origin: Vector2i, size: Vector2i) -> bool:
	var level := relief.heights()[relief.index(origin.x, origin.y)]
	for z in range(origin.y, origin.y + size.y):
		if relief.heights().slice(relief.index(origin.x, z), relief.index(origin.x + size.x, z)).count(level) < size.x * 4:
			return false
	return true


## Una rejilla de un metro, sin cortes.
static func _surroundings(relief: Relief, area: Rect2i, hole: Rect2i) -> ArrayMesh:
	var across := area.size.x + 1
	# Dos celdas hacia adentro ya no influyen en las orillas.
	var inside := hole.grow(-2)
	var heights := PackedFloat32Array()
	for z in area.size.y + 1:
		for x in across:
			var at := area.position + Vector2i(x, z)
			heights.append(0.0 if inside.has_point(at) else relief.blend(at))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for z in area.size.y + 1:
		for x in across:
			var at := z * across + x
			points.append(Vector3(area.position.x + x, heights[at], area.position.y + z))
			uvs.append(Vector2(x, z) / Vector2(area.size))
			var west := heights[at - 1 if x > 0 else at]
			var east := heights[at + 1 if x < area.size.x else at]
			var north := heights[at - across if z > 0 else at]
			var south := heights[at + across if z < area.size.y else at]
			normals.append(Vector3(west - east, 2, north - south).normalized())
			if x < area.size.x and z < area.size.y and not hole.has_point(area.position + Vector2i(x, z)):
				order.append_array([at, at + 1, at + across + 1, at, at + across + 1, at + across])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Caras verticales donde el terreno se corta, con remate de concreto o tierra viva según la sala de arriba.
static func cuts(relief: Relief, floor_node: Floor) -> MeshInstance3D:
	var g := G.new(1957)
	g.box(0, -60, 0, 0.01, 0.01, 0.01, "000000")
	var heights := relief.heights()
	var step := Relief.STEP
	for room in floor_node.rooms:
		var from := (room.rect().position - relief.area.position) * 2
		for z in range(from.y, from.y + room.size.y * 2):
			for x in range(from.x, from.x + room.size.x * 2):
				var here := relief.index(x, z)
				var at := Vector2(relief.area.position) + Vector2(x, z) * step
				if x + 1 == relief.columns:
					_rim(g, floor_node, relief, at + Vector2(step, 0), Vector2(0, step), heights[here + 1], heights[here + 2], Vector2.RIGHT)
				else:
					_cut(g, floor_node, at + Vector2(step, 0), Vector2(0, step), heights[here + 1], heights[here + 2], heights[here + 4], heights[here + 7], Vector2.RIGHT)
				if z + 1 == relief.rows:
					_rim(g, floor_node, relief, at + Vector2(0, step), Vector2(step, 0), heights[here + 3], heights[here + 2], Vector2.DOWN)
				else:
					var south := here + relief.columns * 4
					_cut(g, floor_node, at + Vector2(0, step), Vector2(step, 0), heights[here + 3], heights[here + 2], heights[south], heights[south + 1], Vector2.DOWN)
				if x == 0:
					_rim(g, floor_node, relief, at, Vector2(0, step), heights[here], heights[here + 3], Vector2.LEFT)
				if z == 0:
					_rim(g, floor_node, relief, at, Vector2(step, 0), heights[here], heights[here + 1], Vector2.UP)
	var model := MeshInstance3D.new()
	model.mesh = g.finish()
	return model


## Cierra la orilla entre las salas y los alrededores, que van en una malla el doble de gruesa.
static func _rim(g: G, floor_node: Floor, relief: Relief, at: Vector2, along: Vector2, a: float, b: float, toward: Vector2) -> void:
	var outside := func(point: Vector2) -> float:
		return (relief.blend(point.floor()) + relief.blend(point.ceil())) / 2
	_cut(g, floor_node, at, along, a, b, outside.call(at), outside.call(at + along), toward)


## Tramo entre dos celdas: `a` y `b` son las alturas de este lado; `c` y `d`, las del otro.
static func _cut(g: G, floor_node: Floor, at: Vector2, along: Vector2, a: float, b: float, c: float, d: float, toward: Vector2) -> void:
	if maxf(absf(a - c), absf(b - d)) < SEAM:
		return
	var facing := toward if a + b > c + d else -toward
	var earth := floor_node.tile_at(Vector2i((at + along / 2 - facing * 0.1).floor())) in CampusTiles.SOFT
	var start := Vector3(at.x, 0, at.y)
	var end := start + Vector3(along.x, 0, along.y)
	var normal := Vector3(facing.x, 0, facing.y)
	g.paint("6a5238" if earth else "9a9486", G.EARTH if earth else G.CONCRETE)
	var low := [start + Vector3.UP * (minf(a, c) - 0.05), end + Vector3.UP * (minf(b, d) - 0.05)]
	var top := [start + Vector3.UP * maxf(a, c), end + Vector3.UP * maxf(b, d)]
	if Vector3.UP.cross(normal).dot(end - start) < 0:
		low.reverse()
		top.reverse()
	g.quad(low[0], low[1], top[1], top[0], normal)
	if earth or maxf(a, c) - minf(a, c) < 0.2:
		return
	# Remate del muro: una hilada clara que dibuja el borde.
	var center: Vector3 = (top[0] + top[1]) / 2 - normal * 0.06
	var size := Vector3(absf(along.x) + 0.002 + absf(normal.x) * 0.26, 0.11, absf(along.y) + 0.002 + absf(normal.z) * 0.26)
	g.box(center.x, center.y + 0.03, center.z, size.x, size.y, size.z, "c9bfa8", G.CONCRETE)


## Agua donde el fondo queda por debajo del nivel de la quebrada.
static func water(relief: Relief, creeks: Array[Creek]) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for creek in creeks:
		var reach := creek.reach().grow(1)
		for z in range(floori(reach.position.y * 2), ceili(reach.end.y * 2)):
			for x in range(floori(reach.position.x * 2), ceili(reach.end.x * 2)):
				var at := Vector2(x, z) * Relief.STEP
				if creek.edge(at + Vector2.ONE * Relief.STEP / 2) > 0.55:
					continue
				for i: int in [0, 1, 2, 0, 2, 3]:
					var corner := at + Vector2(1 if i in [1, 2] else 0, 1 if i >= 2 else 0) * Relief.STEP
					# El color guarda cuánto fondo hay: la orilla hace espuma.
					tool.set_color(Color(clampf(-creek.edge(corner) / (creek.width / 2), 0, 1), 0, 0))
					tool.add_vertex(Vector3(corner.x, creek.water(corner), corner.y))
	var model := MeshInstance3D.new()
	if not creeks.is_empty():
		model.mesh = tool.commit()
		model.material_override = preload("res://render/creek.tres")
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model
