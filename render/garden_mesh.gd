@tool
extends RefCounted
## Una superficie por maqueta. UV2.x identifica el acabado: su posición en content/finishes.tres.
enum { PLAIN, STONE, BRICK, TIMBER, GLASS, LEAF, BRASS, CLOTH, STEEL, WATER, CONCRETE, PAINT, BARK, EARTH, BRONZE, ZINC, LATTICE, LOUVER }
## Esquina blanca del atlas: lo que no es hoja usa solo su color.
const BLANK := Vector2(0.003, 0.004)
## Las hojas de pie se estiran lo que la cámara inclinada las encoge.
const STRETCH := 1.2
const GREEN = ["244b34","376139","689043","94ad42","b9d36c"]
const PINK = ["902e54","c94774","f6698e","ffbd9a"]
const GOLD = ["bf5123","eb8128","ffbf34","fff091"]
const SIDES = [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()
static var _material: ShaderMaterial


func _init(seed_value: int) -> void:
	rng.seed = seed_value
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish() -> ArrayMesh:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://render/world.gdshader")
		_material.set_shader_parameter("crafted", true)
		_material.set_shader_parameter("albedo_map", load(FoliageAtlas.PICTURE))
	st.set_material(_material)
	return st.commit()


func paint(tint: String, material: int) -> void:
	st.set_color(Color(tint))
	st.set_uv2(Vector2(material, 0))
	st.set_uv(BLANK)


func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,normal: Vector3) -> void:
	st.set_normal(normal)
	for v: Vector3 in [a,d,c,a,c,b]:
		st.add_vertex(v)


func box(x: float,y: float,z: float,w: float,h: float,d: float,tint: String,kind := PLAIN) -> void:
	paint(tint,kind)
	var center := Vector3(x,y,z)
	var half := Vector3(w,h,d) * 0.5
	for i in 3:
		var u: Vector3 = SIDES[(i+1)%3] * half
		var v: Vector3 = SIDES[(i+2)%3] * half
		# u × v apunta a +n. Invertimos u solo al pasar a la cara opuesta.
		for side in [1,-1]:
			var n: Vector3 = SIDES[i] * side
			var p := center + n * half
			quad(p-u-v,p+u-v,p+u+v,p-u+v,n)
			u = -u


## Tronco, rama, tubo o brazo: un prisma que se afina de `a` a `b`.
func limb(a: Vector3, b: Vector3, from: float, to: float, tint: String, kind := PLAIN, sides := 5) -> void:
	paint(tint, kind)
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.BACK if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	for i in sides:
		var p := u * cos(TAU * i / sides) + v * sin(TAU * i / sides)
		var q := u * cos(TAU * (i + 1) / sides) + v * sin(TAU * (i + 1) / sides)
		quad(a + p * from, a + q * from, b + q * to, b + p * to, (p + q).normalized())
		quad(b, b + p * to, b + q * to, b, axis)


## Varios tramos seguidos: troncos torcidos, raíces y cañas.
func stem(points: Array, from: float, to: float, tint: String, kind := PLAIN, sides := 5) -> void:
	for i in points.size() - 1:
		var n := float(points.size() - 1)
		limb(points[i], points[i + 1], lerpf(from, to, i / n), lerpf(from, to, (i + 1) / n), tint, kind, sides)


## Hoja del atlas. `anchor` es qué altura del dibujo queda en `at` (0 abajo, 1 arriba). `turn` la gira
## sobre la vertical, `lean` la recuesta hacia atrás y `roll` la inclina hacia un lado.
func card(id: String, at: Vector3, anchor := 0.0, scale := 1.0, turn := 0.0, lean := 0.0, roll := 0.0, shade := 1.0, normal := Vector3(0, 0.8, 0.6)) -> void:
	var area: Rect2 = FoliageAtlas.SPRITES[id]
	var size := area.size / 32.0 * scale
	var right := Vector3.RIGHT.rotated(Vector3.UP, turn)
	var up := Vector3.UP.rotated(right, -lean)
	var front := right.cross(up)
	right = right.rotated(front, roll)
	up = up.rotated(front, roll) * lerpf(STRETCH, 1.0, clampf(lean / 0.62, 0, 1))
	var half := right * size.x / 2
	var low := at - up * size.y * anchor
	var high := low + up * size.y
	st.set_color(Color(shade, shade, lerpf(1.0, shade, 0.7)))
	st.set_uv2(Vector2(LEAF, 0))
	st.set_normal(normal.normalized())
	var a := area.position / FoliageAtlas.SIZE
	var b := area.end / FoliageAtlas.SIZE
	if rng.randf() < 0.5:
		var swap := a.x
		a.x = b.x
		b.x = swap
	var corners := [[low - half, Vector2(a.x, b.y)], [high - half, a], [high + half, Vector2(b.x, a.y)],
			[low - half, Vector2(a.x, b.y)], [high + half, Vector2(b.x, a.y)], [low + half, b]]
	for corner: Array in corners:
		st.set_uv(corner[1])
		st.add_vertex(corner[0])
	st.set_uv(BLANK)


## Piedra redondeada a golpes, medio enterrada.
func boulder(at: Vector3, size: Vector3, tint: String, kind := STONE) -> void:
	var rings := []
	for profile: Vector2 in [Vector2(1.0, -0.2), Vector2(0.96, 0.3), Vector2(0.74, 0.72), Vector2(0.36, 0.96), Vector2(0.0, 1.02)]:
		var ring := []
		for i in 7:
			var a := TAU * i / 7 + rings.size() * 0.35
			var out := profile.x * rand(0.88, 1.08)
			ring.append(at + Vector3(cos(a) * out * size.x, profile.y * size.y, sin(a) * out * size.z))
		rings.append(ring)
	paint(tint, kind)
	for j in 4:
		for i in 7:
			var a: Vector3 = rings[j][i]
			var b: Vector3 = rings[j][(i + 1) % 7]
			var c: Vector3 = rings[j + 1][(i + 1) % 7]
			var d: Vector3 = rings[j + 1][i]
			quad(b, a, d, c, (d - b).cross(c - a).normalized())


func rand(a: float,b: float) -> float:
	return rng.randf_range(a,b)


func pick(palette: Array) -> String:
	return palette[rng.randi_range(0,palette.size()-1)]


## Hoja con nervadura, dos caras de distinto valor y una punta doblada.
func leaf(root: Vector3, angle: float, radius: float, rise: float, width: float, hue: String) -> void:
	var along := Vector3(cos(angle),0,sin(angle))
	var wing := Vector3(-along.z,0,along.x) * width
	var tip := root + along * radius + Vector3.UP * rise
	var middle := root.lerp(tip,0.54) + Vector3.UP * width * 0.92
	for signum in [-1,1]:
		var offset: Vector3 = wing * signum
		var n := (offset.cross(tip-root)).normalized() * float(signum)
		paint(hue,LEAF)
		if signum < 0:
			st.set_color(Color(hue).darkened(0.19))
		var side := middle + offset - width*0.18*along
		if signum > 0:
			quad(root,side,tip,middle,n)
		else:
			quad(root,middle,tip,side,n)


func rosette(p: Vector3,r: float,h: float) -> void:
	var angle := rand(0,TAU)
	for i in 16:
		var t := i / 16.0
		leaf(p,angle+i*2.4,r*(1.0-t*0.82), h*(0.2+t)*rand(0.8,1.1),r*0.19,GREEN[mini(4,int(t*4)+rng.randi_range(0,1))])


func shrub(p: Vector3, radius: float, flowers: Array = []) -> void:
	for i in 44:
		var a := rand(0,TAU)
		var t := rand(0,1)
		var root := p + Vector3(cos(a)*t, sqrt(1.0-t*t)*0.7, sin(a)*t)*radius
		var shade := clampi(int((1.0-t)*3)+rng.randi_range(0,2),0,4)
		leaf(root,a+rand(-0.6,0.6),radius*0.48,radius*rand(-0.18,0.28),radius*0.32,GREEN[shade])
		if not flowers.is_empty() and i%3==0:
			var bud := root + Vector3.UP*radius*0.22
			for j in 4:
				leaf(bud,a+j*1.57,radius*0.28,radius*rand(0.06,0.16),radius*0.2,pick(flowers))


func vines(x: float,y: float,z: float,span: float,flowers: Array) -> void:
	for i in int(span*7):
		var a := x+rand(-0.5,0.5)*span
		var count := rng.randi_range(2,9)
		for j in count:
			var p := Vector3(a+rand(-0.035,0.035),y-j*0.084,z+rand(0,0.09))
			leaf(p,rand(0.3,2.8),0.16,-0.11,0.09,pick(GREEN if rng.randf()>0.2 else flowers))


func planter() -> void:
	box(0,0.16,0,5.8,0.32,1.65,"804338",BRICK)
	box(0,0.34,0,5.84,0.08,1.68,"ceac82",STONE)
	box(0,0.39,0,5.62,0.04,1.46,"422d2a")
	for i in 10:
		var x := -2.5+i*0.55
		rosette(Vector3(x,0.39,-0.27),rand(0.48,0.72),rand(0.52,1.13))
		shrub(Vector3(x,0.36,0.4),0.41,PINK if i%3 else GOLD)
	for i in [2,5,8]:
		var x: float = -2.5+i*0.55
		for j in 7:
			var h := rand(0.8,1.6)
			var a := x+rand(-0.23,0.23)
			box(a,0.4+h*0.5,0,0.03,h,0.03,"447037")
			for k in 4:
				leaf(Vector3(a,h+0.28+k*0.08,0),j+PI*k,0.16,0.09,0.06,GOLD[k])
