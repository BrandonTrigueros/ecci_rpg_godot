@tool
class_name GroundPainter
## Compone el suelo de una sala en una sola textura a partir de sus baldosas.

const SHADER := preload("res://render/world.gdshader")
const TILE_PIXELS := 32
const CampusTiles := preload("res://render/campus_tiles.gd")

static var _tiles: Dictionary[String, Image] = {}


## `tile_at` recibe una celda y devuelve el nombre de su baldosa. `pixels` por celda baja en superficies enormes.
static func create(area: Rect2i, tile_at: Callable, holes: Array[Rect2] = [], pixels := TILE_PIXELS) -> MeshInstance3D:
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
