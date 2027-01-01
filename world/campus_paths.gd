class_name CampusPaths extends RefCounted
## Rejilla local por sala. El margen incluye el cuerpo del NPC y media celda.
static func route(room: Room, npc: Npc, goal: Marker3D) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, room.size * 4)
	grid.cell_size = Vector2.ONE * 0.25
	grid.offset = Vector2(room.rect().position)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	var floor_node := room.get_parent() as Floor
	var blocks := floor_node.outline + floor_node.cuts
	for prop in floor_node.props:
		if prop.get_parent() == room:
			blocks.append_array(prop.bounds())
	for other in floor_node.npcs:
		if other != npc and other.get_parent() == room and other.collision_layer != 0:
			blocks.append(other.body())
	for block: Rect2 in blocks:
		var low := Vector2i(((block.position - grid.offset - Npc.HALF) * 4).floor())
		var high := Vector2i(((block.end - grid.offset + Npc.HALF) * 4).ceil())
		var area := Rect2i(low, high - low + Vector2i.ONE).intersection(grid.region)
		if area.has_area():
			grid.fill_solid_region(area)
	var point := Vector2(goal.global_position.x, goal.global_position.z)
	var start := Vector2i(((npc.place() - grid.offset) * 4).round())
	var finish := Vector2i(((point - grid.offset) * 4).round())
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(finish):
		return []
	grid.set_point_solid(start, false)
	return grid.get_point_path(start, finish)


static func schedule(floor_node: Floor, time: int) -> void:
	var shifts: Dictionary = CampusStory.SHIFTS.get(Game.floor_id(), {})
	for path: String in shifts:
		var npc := floor_node.get_node_or_null(path) as Npc
		if not npc:
			continue
		if not npc.home:
			var home := Marker3D.new()
			home.name = "Home"
			npc.get_parent().add_child(home, true)
			home.global_position = npc.global_position
			npc.home = home
		var destination: String = shifts[path][time]
		var target: Marker3D = npc.home if destination == path else floor_node.get_node_or_null(destination)
		if target:
			npc.steps = route(npc.get_parent(), npc, target)
