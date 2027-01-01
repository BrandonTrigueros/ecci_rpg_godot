extends Postcard
## La carrera de barquitos: los cuatro asomados al puente amarillo y, abajo, el ganador adelante.

const LEAVES := ["24503d", "2f6347", "3f7a4c", "5a9152"]
const RAIL := Color("f0b32c")
const WATER := Color("2f6f6c")


func paint() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	draw_rect(AREA, Color("1d4034"))
	for i in 150:
		var at := Vector2(rng.randi_range(-80, 74), rng.randi_range(-48, -2))
		draw_rect(Rect2(at, Vector2(6, 3)), Color(LEAVES[rng.randi() % LEAVES.size()]))
	# El puente, con los cuatro detrás de la baranda.
	for i in LastSheet.FRIENDS.size():
		draw_texture_rect(Style.portrait(Game.people[LastSheet.FRIENDS[i]]), Rect2(-69 + i * 35, -45, 34, 34), false)
	draw_rect(Rect2(-80, -12, 160, 7), Color("6f5640"))
	draw_rect(Rect2(-80, -12, 160, 2), Color("957352"))
	for height: int in [-25, -19]:
		draw_rect(Rect2(-80, height, 160, 2), RAIL)
	for x in range(-80, 80, 20):
		draw_rect(Rect2(x, -25, 2, 14), RAIL.darkened(0.15))
	# La quebrada corre hacia la izquierda.
	draw_rect(Rect2(-80, -5, 160, 5), Color("14302c"))
	draw_rect(Rect2(-80, 0, 160, 48), WATER)
	for i in 90:
		var at := Vector2(rng.randi_range(-80, 68), rng.randi_range(1, 46))
		draw_rect(Rect2(at, Vector2(rng.randi_range(3, 12), 1)), WATER.lightened(rng.randf_range(0.08, 0.4)))
	# La famosa piedra.
	draw_circle(Vector2(-20, 37), 8, Color("4f4a40"))
	draw_circle(Vector2(-21, 35), 6, Color("827d6e"))
	var friends := PaperBoats.order()
	for i in friends.size():
		_boat(Vector2(-58 + i * 36, 31 if i % 2 else 19), Style.TINT[friends[i]])


func _boat(at: Vector2, flag: Color) -> void:
	draw_rect(Rect2(at + Vector2(-9, 5), Vector2(19, 2)), WATER.darkened(0.3))
	draw_colored_polygon([at + Vector2(-6, -1), at + Vector2(0, -11), at + Vector2(6, -1)], Color("fffaf0"))
	draw_colored_polygon([at + Vector2(-11, -3), at + Vector2(11, -3), at + Vector2(6, 5), at + Vector2(-6, 5)], Color("e0d8c6"))
	draw_rect(Rect2(at + Vector2(0, -18), Vector2(1, 8)), Color("4f3a2a"))
	draw_rect(Rect2(at + Vector2(1, -18), Vector2(7, 4)), flag)
