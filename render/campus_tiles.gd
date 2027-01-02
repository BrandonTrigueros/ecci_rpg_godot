@tool
class_name CampusTiles
## Baldosas de exterior de 32 px, dibujadas por código. Cada tipo tiene 16 variantes.
## Las juntas se desfasan y el musgo cambia, así el patrón no se nota.

const KINDS := ["grass", "forest", "plaza", "brick", "concrete", "deck"]
## Aquí crecen plantas.
const SOFT := ["grass", "forest"]
## Alfa de lo que absorbe el agua, incluida la madera: se oscurece con la lluvia, pero no hace charcos.
const SOFT_ALPHA := 0.9
const STONE := ["a89377","b6a486","a79580","998c7b","aea593","b79b7f","baac94","9b907c"]
const GRASS := ["314f38","3c603e","486939","5a783d","718846","395b3d"]
const BRICK := ["8a4b38","9c5a41","7b4335","a86a4c","91523c","6c4036","96604a"]
const LEAVES := ["6b4a26","8a5f2c","a5793a","5c3a20","4f5a2a","7a4a2a","3f4a26"]
const MOSS := ["4d5f34","6b7f3d","83934d"]
static var _samples: Dictionary[String, Image] = {}


static func sample(kind: String, cell: Vector2i, pixels := 32) -> Image:
	# Las losas de concreto miden dos celdas: la variante guarda cuál mitad toca.
	var variant := absi(hash(cell)) % 16 + (16 if kind == "concrete" and cell.x & 1 else 0)
	var key := kind + str(variant)
	if not _samples.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = variant + 541
		match kind:
			"grass": _samples[key] = _lawn(rng)
			"forest": _samples[key] = _litter(rng)
			"brick": _samples[key] = _bricks(rng)
			"concrete": _samples[key] = _slab(rng, variant < 16)
			"deck": _samples[key] = _boards(rng)
			_: _samples[key] = _pavers(rng)
	if pixels == 32:
		return _samples[key]
	var small := "%s:%d" % [key, pixels]
	if not _samples.has(small):
		_samples[small] = _samples[key].duplicate()
		_samples[small].resize(pixels, pixels, Image.INTERPOLATE_NEAREST)
	return _samples[small]


static func _blank(tint: String, alpha := 1.0) -> Image:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(Color(tint), alpha))
	return img


static func _pick(rng: RandomNumberGenerator, tints: Array, alpha := 1.0) -> Color:
	return Color(Color(tints[rng.randi() % tints.size()]), alpha)


static func _shade(tint: Color, value: float) -> Color:
	return Color(tint.r * value, tint.g * value, tint.b * value, tint.a)


static func _lawn(rng: RandomNumberGenerator) -> Image:
	var img := _blank("49673c", SOFT_ALPHA)
	for i in 95:
		var x := rng.randi_range(0,31)
		var y := rng.randi_range(0,31)
		var col := _pick(rng, GRASS, SOFT_ALPHA)
		img.fill_rect(Rect2i(x,y,rng.randi_range(2,7),rng.randi_range(1,4)),col)
		img.fill_rect(Rect2i(x,y-1,1,2),col.lightened(0.08))
		if i%31 == 0:
			img.fill_rect(Rect2i(x,y,2,1),Color(Color("c59d55"), SOFT_ALPHA))
	return img


## Suelo de bosque: tierra oscura, hojas caídas, ramitas y brotes.
static func _litter(rng: RandomNumberGenerator) -> Image:
	var img := _blank("35291d", SOFT_ALPHA)
	for i in 70:
		img.fill_rect(Rect2i(rng.randi_range(-1, 31), rng.randi_range(-1, 31), rng.randi_range(2, 5), rng.randi_range(1, 3)),
				_pick(rng, ["3b2d20", "453525", "2d2419", "33331f"], SOFT_ALPHA))
	for i in 58:
		var at := Vector2i(rng.randi_range(0, 30), rng.randi_range(0, 30))
		var leaf := _shade(_pick(rng, LEAVES, SOFT_ALPHA), rng.randf_range(0.6, 0.95))
		var long := Vector2i(rng.randi_range(2, 4), 1)
		img.fill_rect(Rect2i(at + Vector2i.DOWN, long), _shade(leaf, 0.55))
		img.fill_rect(Rect2i(at, long), leaf)
		img.set_pixelv(at, leaf.lightened(0.14))
	for i in 3:
		var at := Vector2i(rng.randi_range(2, 26), rng.randi_range(3, 28))
		for j in rng.randi_range(3, 7):
			img.set_pixelv((at + Vector2i(j, j / 3)).clampi(0, 31), Color(Color("6d5a41"), SOFT_ALPHA))
	if rng.randf() < 0.6:
		var at := Vector2i(rng.randi_range(3, 26), rng.randi_range(4, 28))
		for j in 7:
			img.set_pixelv((at + Vector2i(j - 3, -absi(j - 3) % 3)).clampi(0, 31), _pick(rng, ["4f7038", "66893f", "3c5a33"], SOFT_ALPHA))
	return img


static func _pavers(rng: RandomNumberGenerator) -> Image:
	var img := _blank("645c51")
	var y := 0
	var split := rng.randi_range(9,14)
	for height: int in [split, 10, 22-split]:
		var x := -rng.randi_range(2,18)
		while x<32:
			var w := rng.randi_range(12,25)
			var tint := _pick(rng, STONE)
			for j in range(1,height):
				for i in range(maxi(1,-x),mini(32-x,w)):
					var edge := mini(mini(i,w-i),mini(j,height-j))
					var value := rng.randf_range(0.92,1.04)
					if edge==1:
						if rng.randf()<0.065: continue
						value *= 1.14 if i==1 or j==1 else 0.8
					if i%7==0 and j%4==1: value *= 0.81
					img.set_pixel(x+i,y+j,_shade(tint,value))
			if rng.randf()<0.28:
				img.fill_rect(Rect2i(x,y,rng.randi_range(3,9),1),Color("5b673f"))
				img.fill_rect(Rect2i(x+2,y+1,2,1),Color("83934d"))
			x+=w
		y+=height
	return img


## Adoquín de ladrillo en espina de pez, como el de la Plaza 24 de Abril.
static func _bricks(rng: RandomNumberGenerator) -> Image:
	const UNIT := 8
	var img := _blank("3f342b")
	var tones := {}
	for y in 32:
		for x in 32:
			var place := Vector2i(x, y) / UNIT
			var step := posmod(place.x - place.y, 4)
			var flat := step < 2
			var first := place - (Vector2i(step, 0) if flat else Vector2i(0, 1 if step == 2 else 0))
			# Los ladrillos que cruzan el borde llevan siempre el mismo tono, para que calcen con la baldosa vecina.
			var whole := first.x >= 0 and first.y >= 0 and (first + (Vector2i.RIGHT if flat else Vector2i.DOWN)).clampi(0, 3) == first + (Vector2i.RIGHT if flat else Vector2i.DOWN)
			if not tones.has(first):
				tones[first] = _shade(_pick(rng, BRICK), rng.randf_range(0.86, 1.12)) if whole else Color("8a4f3b")
			var at := Vector2i(x % UNIT + (step * UNIT if flat else 0), y % UNIT + (UNIT if step == 2 else 0))
			var end := Vector2i(UNIT * 2, UNIT) if flat else Vector2i(UNIT, UNIT * 2)
			if at.x == 0 or at.y == 0:
				if rng.randf() < 0.2:
					img.set_pixel(x, y, _pick(rng, MOSS))
				continue
			var value := rng.randf_range(0.9, 1.06)
			if at.x == 1 or at.y == 1: value *= 1.13
			elif at.x == end.x - 1 or at.y == end.y - 1: value *= 0.8
			img.set_pixel(x, y, _shade(tones[first], value))
	return img


## Losa de concreto chorreado, con escobilla, grietas y musgo en las juntas.
static func _slab(rng: RandomNumberGenerator, left: bool) -> Image:
	var img := _blank("8f8a7d")
	var tint := _pick(rng, ["918b7e", "9b9587", "88847a"])
	for y in 32:
		for x in 32:
			var value := rng.randf_range(0.93, 1.05) * (0.97 if y % 3 == 0 else 1.0)
			img.set_pixel(x, y, _shade(tint, value))
	for i in 3:
		img.fill_rect(Rect2i(rng.randi_range(0, 28), rng.randi_range(0, 28), rng.randi_range(2, 6), rng.randi_range(1, 3)), _shade(tint, 0.84))
	if rng.randf() < 0.3:
		var at := Vector2(rng.randi_range(4, 27), 0)
		while at.y < rng.randi_range(14, 32):
			img.set_pixelv(Vector2i(at).clampi(0, 31), Color("57534a"))
			at += Vector2(rng.randf_range(-1.2, 1.2), 1)
	for i in 32:
		img.set_pixel(i, 0, Color("5c584e") if rng.randf() > 0.22 else _pick(rng, MOSS))
		img.set_pixel(i, 1, _shade(tint, 1.13))
		if left:
			img.set_pixel(0, i, Color("5c584e") if rng.randf() > 0.3 else _pick(rng, MOSS))
			img.set_pixel(1, i, _shade(tint, 1.1))
	return img


## Tablones a lo ancho, con vetas y clavos.
static func _boards(rng: RandomNumberGenerator) -> Image:
	var img := _blank("2e231b", SOFT_ALPHA)
	for board in 4:
		var tint := _pick(rng, ["7c6148", "876b4f", "6f573f", "8f7557", "746049"], SOFT_ALPHA)
		for y in range(1, 8):
			var grain := rng.randf_range(0.88, 1.06)
			for x in 32:
				if rng.randf() < 0.12: grain = rng.randf_range(0.84, 1.08)
				img.set_pixel(x, board * 8 + y, _shade(tint, grain * (1.14 if y == 1 else 0.82 if y == 7 else 1.0)))
		for x: int in [3, 28]:
			img.set_pixel(x, board * 8 + 4, Color(Color("3a3430"), SOFT_ALPHA))
	return img
