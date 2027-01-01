@tool
class_name GroundPainter
## Compone el suelo de una sala en una sola textura a partir de sus baldosas.

const SHADER := preload("res://render/world.gdshader")
const TILE_PIXELS := 32
const CampusTiles := preload("res://render/campus_tiles.gd")

static var _tiles: Dictionary[String, Image] = {}


## `tile_at` recibe una celda y devuelve el nombre de su baldosa. `pixels` por celda baja en superficies enormes.
static func create(area: Rect2i, tile_at: Callable, holes: Array[Rect2] = [], pixels := TILE_PIXELS, bases: Array[Rect2] = []) -> MeshInstance3D:
	var picture := Image.create_empty(area.size.x * pixels, area.size.y * pixels, false, Image.FORMAT_RGBA8)
	for x in area.size.x:
		for z in area.size.y:
			var cell := area.position + Vector2i(x, z)
			var kind: String = tile_at.call(cell)
			var tile: Image
			if pixels == TILE_PIXELS and kind in ["grass", "plaza"]:
				tile = CampusTiles.sample(kind, cell)
			else:
				tile = _tile("%s_%d" % [kind, _variant(x, z)], pixels)
			picture.blit_rect(tile, Rect2i(0, 0, pixels, pixels), Vector2i(x, z) * pixels)
	for base in bases:
		_contact(picture, base, area, pixels)
	for hole in holes:
		var corner := (hole.position - Vector2(area.position)) * pixels
		picture.fill_rect(Rect2i(Vector2i(corner), Vector2i(hole.size * pixels)), Color.TRANSPARENT)

	var plane := PlaneMesh.new()
	plane.size = area.size
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("albedo_map", ImageTexture.create_from_image(picture))
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var center := Vector2(area.position) + Vector2(area.size) / 2.0
	ground.position = Vector3(center.x, 0, center.y)
	return ground


## Sombra de contacto impresa una vez. Sigue a las cajas estáticas al regenerar
## el piso. No requiere lectura de profundidad ni otra luz por objeto.
static func _contact(image: Image, base: Rect2, area: Rect2i, pixels: int) -> void:
	var bounds := Rect2((base.position - Vector2(area.position)) * pixels, base.size * pixels)
	var radius := 0.34 * pixels
	var patch := Rect2i(bounds.grow(radius)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	for y in range(patch.position.y, patch.end.y):
		for x in range(patch.position.x, patch.end.x):
			var pos := Vector2(x, y)
			var d := pos.distance_to(pos.clamp(bounds.position, bounds.end))
			if d < radius:
				var value := 1.0 - smoothstep(0, radius, d)
				image.set_pixel(x,y,image.get_pixel(x,y).lerp(Color("281f32"),value*0.42))


static func _tile(id: String, pixels: int) -> Image:
	var key := "%s:%d" % [id, pixels]
	if not _tiles.has(key):
		var picture := (load("res://assets/floors/%s.png" % id) as Texture2D).get_image()
		picture.convert(Image.FORMAT_RGBA8)
		picture.resize(pixels, pixels, Image.INTERPOLATE_NEAREST)
		_tiles[key] = picture
	return _tiles[key]


## Siete de cada diez celdas usan la baldosa 1; el resto, la 2 o la 3.
static func _variant(x: int, z: int) -> int:
	var mixed := (((x * 73856093) ^ (z * 19349663)) * 0x5bd1e995 & 0xffffffff) >> 16
	return 1 if mixed % 10 < 7 else 2 + mixed % 2
