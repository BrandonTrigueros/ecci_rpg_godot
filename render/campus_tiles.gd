@tool
extends RefCounted
## Muestras reutilizables de 32 px. Las juntas de las losas se desfasan por hilera.
const STONE := ["a89377","b6a486","a79580","998c7b","aea593","b79b7f","baac94","9b907c"]
const GRASS := ["314f38","3c603e","486939","5a783d","718846","395b3d"]
static var _samples := {}


static func sample(kind: String, cell: Vector2i) -> Image:
	var variant := absi(hash(cell)) % 16
	var key := kind + str(variant)
	if not _samples.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = variant + 541
		_samples[key] = _lawn(rng) if kind == "grass" else _pavers(rng)
	return _samples[key]


static func _lawn(rng: RandomNumberGenerator) -> Image:
	var img := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	img.fill(Color("49673c"))
	for i in 95:
		var x := rng.randi_range(0,31)
		var y := rng.randi_range(0,31)
		var col := Color(GRASS[rng.randi_range(0,5)])
		img.fill_rect(Rect2i(x,y,rng.randi_range(2,7),rng.randi_range(1,4)),col)
		img.fill_rect(Rect2i(x,y-1,1,2),col.lightened(0.08))
		if i%31 == 0:
			img.fill_rect(Rect2i(x,y,2,1),Color("c59d55"))
	return img


static func _pavers(rng: RandomNumberGenerator) -> Image:
	var img := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	img.fill(Color("645c51"))
	var y := 0
	var split := rng.randi_range(9,14)
	for height: int in [split, 10, 22-split]:
		var x := -rng.randi_range(2,18)
		while x<32:
			var w := rng.randi_range(12,25)
			var tint := Color(STONE[rng.randi_range(0,STONE.size()-1)])
			for j in range(1,height):
				for i in range(maxi(1,-x),mini(32-x,w)):
					var edge := mini(mini(i,w-i),mini(j,height-j))
					var value := rng.randf_range(0.92,1.04)
					if edge==1:
						if rng.randf()<0.065: continue
						value *= 1.14 if i==1 or j==1 else 0.8
					if i%7==0 and j%4==1: value *= 0.81
					img.set_pixel(x+i,y+j,Color(tint.r*value,tint.g*value,tint.b*value))
			if rng.randf()<0.28:
				img.fill_rect(Rect2i(x,y,rng.randi_range(3,9),1),Color("5b673f"))
				img.fill_rect(Rect2i(x+2,y+1,2,1),Color("83934d"))
			x+=w
		y+=height
	return img
