class_name Interaction
## Elige con qué se puede interactuar desde donde está el jugador.

const REACH := 1.15
## Lo que queda en otro nivel del terreno no se alcanza.
const REACH_UP := 1.2


## Lo más cercano, con preferencia por lo que se tiene de frente: una persona, un objeto o null.
static func nearest(floor_node: Floor, player: Player) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	var here := player.place()
	var ahead_of := Facing.VECTORS[player.facing]
	var candidates: Array[Node3D] = []
	candidates.assign(floor_node.npcs)
	candidates.append_array(floor_node.usable)
	for node in candidates:
		if not node.visible or here.distance_squared_to(Vector2(node.global_position.x, node.global_position.z)) > 100:
			continue
		if absf(node.global_position.y - player.global_position.y) > REACH_UP:
			continue
		# Al cambiar de protagonista pueden coincidir en el mismo punto de uso.
		if node is Npc and node.person.playable and node.body().intersects(player.feet()):
			continue
		for outline in _outlines(node):
			var offset := _closest(outline, here) - here
			var distance := offset.length()
			var ahead := 1.0 if distance == 0 else offset.dot(ahead_of) / distance
			var score := distance - ahead * 0.6
			if distance <= REACH and ahead >= 0.2 and score < best_score:
				best_score = score
				best = node
	return best


static func label(node: Node3D) -> String:
	return "Hablar con %s" % (node as Npc).person.name if node is Npc else (node as Prop).prompt


static func _outlines(node: Node3D) -> Array[PackedVector2Array]:
	if node is Prop:
		return (node as Prop).handles()
	var body := (node as Npc).body()
	return [PackedVector2Array([body.position, Vector2(body.end.x, body.position.y), body.end, Vector2(body.position.x, body.end.y)])]


static func _closest(outline: PackedVector2Array, point: Vector2) -> Vector2:
	if Geometry2D.is_point_in_polygon(point, outline):
		return point
	var best := outline[0]
	for i in outline.size():
		var candidate := Geometry2D.get_closest_point_to_segment(point, outline[i], outline[(i + 1) % outline.size()])
		if candidate.distance_squared_to(point) < best.distance_squared_to(point):
			best = candidate
	return best
