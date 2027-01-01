@tool
extends RefCounted
## Una superficie por maqueta. UV2.x identifica el acabado del shader.
enum { PLAIN, STONE, BRICK, TIMBER, GLASS, LEAF, BRASS, CLOTH, STEEL, WATER }
const GREEN = ["244b34","376139","689043","94ad42","b9d36c"]
const PINK = ["902e54","c94774","f6698e","ffbd9a"]
const GOLD = ["bf5123","eb8128","ffbf34","fff091"]
const VIOLET = ["59377b","78559e","ae74c7","efbef6"]
const SIDES = [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
var rng := RandomNumberGenerator.new()
var st := SurfaceTool.new()


func _init(seed_value: int) -> void:
	rng.seed = seed_value
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish() -> ArrayMesh:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://render/world.gdshader")
	mat.set_shader_parameter("crafted", true)
	st.set_material(mat)
	return st.commit()


func paint(tint: String, material: int) -> void:
	st.set_color(Color(tint))
	st.set_uv2(Vector2(material, 0))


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


func tree(blossom: bool) -> void:
	box(0,1.08,0,0.36,2.16,0.36,"694932",TIMBER)
	for i in 8:
		var a := i*2.4
		var x := cos(a)*0.54
		var z := sin(a)*0.45
		box(x*0.5,1.28+i*0.08,z*0.5,absf(x)+0.13,0.2,absf(z)+0.13,"67402c",TIMBER)
		box(x,1.68+i*0.08,z,0.14,0.8,0.14,"67402c",TIMBER)
		rosette(Vector3(x,0.02,z),0.44,rand(0.32,0.72))
	for i in 30:
		var t := i/30.0
		var p := Vector3(cos(i*2.4)*(1.0-t)*1.24,1.58+t*1.16,sin(i*2.4)*(1.0-t))
		_crown(p,rand(0.49,0.76), VIOLET if blossom and i%5!=0 else GREEN)


# Volúmenes escalonados con grupos de hojas, luz arriba y penumbra bajo las ramas.
func _crown(p: Vector3,r: float,palette: Array) -> void:
	for i in 5:
		var h := (i-2)*0.22
		var w := r*(0.91-absf(h)*0.94)
		box(p.x,p.y+h*r,p.z,w*1.86,r*0.23,w*1.48,palette[mini(3,i)],LEAF)
		box(p.x,p.y+(h+0.02)*r,p.z,w*1.48,r*0.23,w*1.86,palette[mini(3,i)],LEAF)
	for j in 95:
		var a := rand(0,TAU)
		var t := rand(-0.62,0.94)
		var w := r*sqrt(1-t*t)
		var center := p + Vector3(cos(a)*w,r*t*0.68,sin(a)*w)
		var scale := r*rand(0.07,0.20)
		var value := clampi(int(t*2.4)+rng.randi_range(0,2),0,palette.size()-1)
		paint(palette[value],LEAF)
		var u := Vector3(scale,0,0)
		var v := Vector3(0,scale*0.64,-scale*0.72)
		quad(center-u-v,center+u-v,center+u+v,center-u+v,(center-p+Vector3.UP*r*0.76).normalized())


func meadow(cells: Array[Vector2i]) -> void:
	var mask := {}
	for cell in cells:
		mask[cell] = true
	var clusters := FastNoiseLite.new()
	clusters.seed = rng.seed
	clusters.frequency = 0.17
	for cell in cells:
		var density := 6 if clusters.get_noise_2dv(cell) > 0.1 else 2
		# Bordes orgánicos con pequeños grupos de flores en vez de llenar el camino.
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT]:
			if not mask.has(cell+direction) and rng.randf() < 0.53:
				var edge := Vector2(cell) + Vector2(0.5,0.5) + Vector2(direction)*0.39
				shrub(Vector3(edge.x,0.01,edge.y),rand(0.17,0.38),PINK if rng.randf()<0.38 else [])
		for i in density:
			var p := Vector3(cell.x+rand(0,1),0.01,cell.y+rand(0,1))
			var h := rand(0.04,0.16)
			for j in 6:
				leaf(p,j+rand(-0.2,0.2),h,h*rand(0.55,1.48),h*0.32,pick(GREEN))
			if rng.randf()<0.17:
				for j in 5:
					leaf(p+Vector3.UP*h,j*1.25,0.08,0.025,0.05,pick(GOLD if i%2 else PINK))
