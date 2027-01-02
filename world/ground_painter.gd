@tool
class_name GroundPainter
## Compone el suelo de una sala en una sola textura a partir de sus baldosas.

const SHADER := preload("res://render/world.gdshader")
const TILE_PIXELS := 32
const SIDES := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## Hojas caídas por metro cuadrado, bajo cada árbol.
const LITTER := 15.0
## Mitad del ancho de la franja podotáctil.
const GUIDE_HALF := 0.17
## Alcance de la sombra de contacto, en píxeles.
const CONTACT := 11

static var _tiles: Dictionary[String, Image] = {}
## Sombras de contacto ya dibujadas, según el tamaño de la caja.
static var _shadows: Dictionary[Vector2i, Image] = {}


## `tile_at` recibe una celda y devuelve el nombre de su baldosa. `pixels` por celda baja en superficies enormes.
## `bases` son las cajas que dan sombra de contacto; `trees`, los objetos que sueltan hojas, y `trails`, los senderos.
## Con `relief` el suelo sigue el terreno; `covered` es la parte de los alrededores que ya cubren las salas.
static func create(area: Rect2i, tile_at: Callable, holes: Array[Rect2] = [], pixels := TILE_PIXELS, bases: Array[Rect2] = [], trees: Array[Prop] = [], trails: Array[Trail] = [], relief: Relief = null, covered := Rect2i()) -> MeshInstance3D:
	var picture := Image.create_empty(area.size.x * pixels, area.size.y * pixels, false, Image.FORMAT_RGBA8)
	for x in area.size.x:
		for z in area.size.y:
			var cell := area.position + Vector2i(x, z)
			if covered.has_point(cell):
				continue
			var kind: String = tile_at.call(cell)
			var tile: Image
			if kind in CampusTiles.KINDS and (pixels == TILE_PIXELS or relief):
				tile = CampusTiles.sample(kind, cell, pixels)
			else:
				tile = _tile("%s_%d" % [kind, _variant(x, z)], pixels)
			picture.blit_rect(tile, Rect2i(0, 0, pixels, pixels), Vector2i(x, z) * pixels)
			if pixels == TILE_PIXELS:
				_fringe(picture, Vector2i(x, z) * pixels, cell, kind, tile_at)
	for trail in trails:
		_pave(picture, trail, area, pixels)
	for tree in trees:
		_drop_leaves(picture, tree, area)
	for base in bases:
		_contact(picture, base, area)
	for hole in holes:
		var corner := (hole.position - Vector2(area.position)) * pixels
		picture.fill_rect(Rect2i(Vector2i(corner), Vector2i(hole.size * pixels)), Color.TRANSPARENT)

	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("albedo_map", ImageTexture.create_from_image(picture))
	material.set_shader_parameter("ground", true)
	var ground := MeshInstance3D.new()
	ground.material_override = material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if relief:
		ground.mesh = TerrainMesh.ground(relief, area, covered)
		return ground
	var plane := PlaneMesh.new()
	plane.size = area.size
	ground.mesh = plane
	var center := Vector2(area.position) + Vector2(area.size) / 2.0
	ground.position = Vector3(center.x, 0, center.y)
	return ground


## Capa de charcos encima de un suelo ya pintado.
static func flood(ground: MeshInstance3D) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = preload("res://render/puddle.gdshader")
	material.set_shader_parameter("ground_map", ground.material_override.get_shader_parameter("albedo_map"))
	var puddles := MeshInstance3D.new()
	puddles.mesh = ground.mesh
	puddles.material_override = material
	puddles.position = ground.position + Vector3.UP * 0.012
	puddles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puddles


## El zacate y la hojarasca invaden un poco la baldosa vecina, con borde irregular.
static func _fringe(picture: Image, corner: Vector2i, cell: Vector2i, kind: String, tile_at: Callable) -> void:
	for side: Vector2i in SIDES:
		var next: String = tile_at.call(cell + side)
		if next == kind or next != "grass" and (next not in CampusTiles.SOFT or kind in CampusTiles.SOFT):
			continue
		var tile := CampusTiles.sample(next, cell + side)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([cell, side])
		var deep := 2
		for i in TILE_PIXELS:
			deep = clampi(deep + rng.randi_range(-2, 2), 0, 6)
			for d in deep + 1:
				var mirror := TILE_PIXELS - 1 - d
				var inside := Vector2i(d if side.x < 0 else mirror, i) if side.x else Vector2i(i, d if side.y < 0 else mirror)
				var source := Vector2i(mirror if side.x < 0 else d, i) if side.x else Vector2i(i, mirror if side.y < 0 else d)
				# El último píxel es la sombra que deja el borde.
				var color := tile.get_pixelv(source) if d < deep else picture.get_pixelv(corner + inside).darkened(0.35)
				picture.set_pixelv(corner + inside, color)


## Pinta un sendero en bloques de 2 px: su borde queda irregular, como comido por el zacate.
static func _pave(picture: Image, trail: Trail, area: Rect2i, pixels: int) -> void:
	var reach := trail.reach().intersection(Rect2(area))
	if not reach.has_area():
		return
	var noise := FastNoiseLite.new()
	noise.frequency = 0.9
	for x in range(floori(reach.position.x), ceili(reach.end.x)):
		for z in range(floori(reach.position.y), ceili(reach.end.y)):
			var cell := Vector2i(x, z)
			if trail.edge(Vector2(cell) + Vector2(0.5, 0.5)) > 0.75:
				continue
			var tile := CampusTiles.sample(trail.tile, cell, pixels)
			var corner := (cell - area.position) * pixels
			var part := pixels / 4
			for i in 16:
				var from := Vector2i(i % 4, i / 4) * part
				var edge := trail.edge(Vector2(cell) + (Vector2(from) + Vector2.ONE * part / 2.0) / pixels)
				# Casi todas las partes quedan enteras adentro o afuera; solo el borde va bloque por bloque.
				if edge < -0.45 and not (trail.guide and edge + trail.width / 2 < GUIDE_HALF + 0.2):
					picture.blit_rect(tile, Rect2i(from, Vector2i(part, part)), corner + from)
				elif edge < 0.45:
					_pave_edge(picture, trail, tile, noise, cell, corner, Rect2i(from, Vector2i(part, part)))


static func _pave_edge(picture: Image, trail: Trail, tile: Image, noise: FastNoiseLite, cell: Vector2i, corner: Vector2i, part: Rect2i) -> void:
	for x in range(part.position.x, part.end.x, 2):
		for y in range(part.position.y, part.end.y, 2):
			var pixel := Vector2i(x, y)
			var at := Vector2(cell) + Vector2(pixel) / tile.get_width()
			var edge := trail.edge(at)
			var away := edge + noise.get_noise_2dv(at * 4) * 0.16
			if trail.guide and edge + trail.width / 2 < GUIDE_HALF:
				# Una losa cada medio metro, con sus bultos en relieve.
				var bump := (x / 2 + y / 2) % 2 == 0
				picture.fill_rect(Rect2i(corner + pixel, Vector2i(2, 2)), Color("c99c35") if bump else Color("a87c28"))
			elif away < 0:
				picture.blit_rect(tile, Rect2i(pixel, Vector2i(2, 2)), corner + pixel)
			elif away < 0.07:
				picture.fill_rect(Rect2i(corner + pixel, Vector2i(2, 2)), picture.get_pixelv(corner + pixel).darkened(0.3))


## Hojas y flores que cada árbol suelta a su alrededor. El azar sale de su posición: calza entre salas.
static func _drop_leaves(picture: Image, tree: Prop, area: Rect2i) -> void:
	var center := Vector2(tree.global_position.x, tree.global_position.z)
	if not Rect2(area).grow(tree.litter_reach).has_point(center):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(center)
	for i in int(LITTER * PI * tree.litter_reach * tree.litter_reach):
		var at := center + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * tree.litter_reach
		var color := tree.litter[rng.randi() % tree.litter.size()].darkened(rng.randf_range(0.05, 0.35))
		var pixel := Vector2i((at - Vector2(area.position)) * TILE_PIXELS)
		for spot: Vector2i in [pixel, pixel + (Vector2i.RIGHT if rng.randf() < 0.6 else Vector2i.DOWN)]:
			if Rect2i(Vector2i.ZERO, picture.get_size()).has_point(spot):
				picture.set_pixelv(spot, Color(color, picture.get_pixelv(spot).a))


## Sombra de contacto impresa una vez. Sigue a las cajas estáticas al regenerar
## el piso. No requiere lectura de profundidad ni otra luz por objeto.
static func _contact(picture: Image, base: Rect2, area: Rect2i) -> void:
	var size := Vector2i((base.size * TILE_PIXELS).round())
	if not _shadows.has(size):
		_shadows[size] = _shadow(size)
	var corner := Vector2i(((base.position - Vector2(area.position)) * TILE_PIXELS).round())
	picture.blend_rect(_shadows[size], Rect2i(Vector2i.ZERO, _shadows[size].get_size()), corner - Vector2i.ONE * CONTACT)


## Mancha pareja bajo la caja, que se apaga hacia afuera.
static func _shadow(size: Vector2i) -> Image:
	var shadow := Image.create_empty(size.x + CONTACT * 2, size.y + CONTACT * 2, false, Image.FORMAT_RGBA8)
	shadow.fill(Color(Color("281f32"), 0.42))
	var base := Rect2(Vector2.ONE * CONTACT, size)
	for y in shadow.get_height():
		for x in shadow.get_width():
			var at := Vector2(x, y)
			if base.has_point(at):
				continue
			var away := at.distance_to(at.clamp(base.position, base.end))
			shadow.set_pixel(x, y, Color(Color("281f32"), 0.42 * (1.0 - smoothstep(0, CONTACT, away))))
	return shadow


static func _tile(id: String, pixels: int) -> Image:
	var key := "%s:%d" % [id, pixels]
	if not _tiles.has(key):
		var picture := (load("res://assets/floors/%s.png" % id) as Texture2D).get_image()
		picture.convert(Image.FORMAT_RGBA8)
		picture.resize(pixels, pixels, Image.INTERPOLATE_NEAREST)
		if id.get_slice("_", 0) in CampusTiles.SOFT:
			for i in pixels * pixels:
				var at := Vector2i(i % pixels, i / pixels)
				picture.set_pixelv(at, Color(picture.get_pixelv(at), CampusTiles.SOFT_ALPHA))
		_tiles[key] = picture
	return _tiles[key]


## Siete de cada diez celdas usan la baldosa 1; el resto, la 2 o la 3.
static func _variant(x: int, z: int) -> int:
	var mixed := (((x * 73856093) ^ (z * 19349663)) * 0x5bd1e995 & 0xffffffff) >> 16
	return 1 if mixed % 10 < 7 else 2 + mixed % 2
