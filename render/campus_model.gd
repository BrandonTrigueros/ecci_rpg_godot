@tool
extends MeshInstance3D
## Modelos del frente de la ECCI. Las colisiones pertenecen a la escena Prop.
const Garden := preload("res://render/garden_mesh.gd")
const CREAM := "e1c9a0"
const JADE := "1b514f"
const INK := "162e38"
const BRONZE := "d2904a"
const LETTERS := {
	"E":["1111","1000","1110","1000","1111"],
	"C":["1111","1000","1000","1000","1111"],
	"I":["111","010","010","010","111"]
}
@export_enum("Fachada","Jardinera","Árbol","Seto","Bananal") var model := 0
static var _meshes := {}


func _ready() -> void:
	var variant := 0 if model < 2 else int(absf(get_parent().position.x)*10+0.5) % 7
	var key := Vector2i(model, variant)
	if not _meshes.has(key):
		var g := Garden.new(438+variant)
		match model:
			0: _facade(g)
			1: g.planter()
			2: g.tree(variant in [0,3,5,6])
			3:
				for i in 10:
					g.shrub(Vector3(-1.8+i*0.4,0,0),0.51)
					g.shrub(Vector3(-1.8+i*0.4,0.41,0),0.46,Garden.PINK if i%3==0 else [])
			4:
				for i in 5:
					var p := Vector3(cos(i*2.4)*0.47,0,sin(i*2.4)*0.47)
					g.rosette(p,0.66,g.rand(0.8,1.72))
					g.shrub(p,0.42,Garden.GOLD)
		_meshes[key] = g.finish()
	mesh = _meshes[key]


func _facade(g: Garden) -> void:
	# Basamento, dos plantas y cornisa de concreto.
	g.box(0,3.8,-0.88,26,7.6,4.24,"b6997a",Garden.STONE)
	for y in [0.2,3.56,7.22]:
		g.box(0,y,1.33,26,0.38,0.29,CREAM,Garden.STONE)
		g.box(0,y+0.19,1.46,26,0.07,0.19,INK)
	g.box(0,7.68,-0.74,26,0.23,4.52,JADE)
	for x in [-12.92,-10.0,-7.15,-2.78,1.45,5.25,8.93,12.91]:
		g.box(x,3.65,1.34,0.18,7.3,0.27,CREAM,Garden.STONE)
	for i in 13:
		_window(g,-12+i*2,4.16,1.34,1.8)
	for x in [-11.5,-8.6,10.1,11.95]:
		_window(g,x,0.58,1.34,1.72)
	# Portal abierto, vidrio con tiradores y voladizo con listones.
	g.box(-4.99,1.45,1.49,4.08,2.87,0.14,INK)
	g.box(-7.15,1.63,2.22,0.5,3.26,1.55,"b15e3d",Garden.BRICK)
	g.box(-5.04,0.025,2.15,4.1,0.05,1.74,"9a5437",Garden.BRICK)
	for i in 3:
		g.box(-6.52+i*0.74,1.31,1.59,0.68,2.48,0.06,"447582",Garden.GLASS)
		g.box(-6.52+i*0.74,0.19,1.64,0.73,0.16,0.08,JADE)
	for x in [-4.89,-3.03]:
		g.box(x,1.32,1.63,0.1,2.62,0.16,BRONZE)
		g.box(x,1.23,1.76,0.055,0.7,0.06,"ffde93",Garden.BRASS)
	g.box(-3.96,2.62,1.72,1.92,0.11,0.11,"ffecac",Garden.BRASS)
	g.box(-5,2.96,2.25,5,0.23,1.94,JADE)
	for i in 22:
		g.box(-7.38+i*0.226,3.09,2.26,0.16,0.07,1.91,"905537",Garden.TIMBER)
	g.box(-5,2.98,3.22,5.1,0.18,0.08,BRONZE)
	# Paño de ladrillo retranqueado con letras en relieve.
	g.box(3.1,1.72,1.74,11.8,3.44,0.92,"ad553b",Garden.BRICK)
	g.box(3.1,0.17,2.19,11.8,0.34,0.1,"625c58",Garden.STONE)
	g.box(0.12,1.76,2.23,4.23,1.74,0.16,INK)
	g.box(0.12,1.77,2.34,4.09,1.59,0.08,JADE)
	for y in [1.01,2.53]:
		g.box(0.12,y,2.4,4.11,0.04,0.05,BRONZE)
	var start := -1.5
	for letter in "ECCI":
		var rows: Array = LETTERS[letter]
		for j in 5:
			for i in rows[j].length():
				if rows[j][i]=="1":
					g.box(start+i*0.16,2.2-j*0.226,2.44,0.162,0.23,0.13,"ffe1a0",Garden.BRASS)
		start += (rows[0].length()+1.45)*0.162
	for x in [3.8,6.45]:
		_window(g,x,0.73,2.27,2.27)
	for x in [-2.51,2.39,5.11,7.92,8.62]:
		g.box(x,1.74,2.29,0.14,3.41,0.16,"81432f",Garden.TIMBER)
	for x in [-2.46,2.41,8.62]:
		g.box(x,2.12,2.46,0.24,0.57,0.22,INK)
		g.box(x,2.12,2.59,0.14,0.43,0.06,"ffcc6e",Garden.BRASS)
	g.box(3.1,3.32,1.98,12.05,0.24,1.57,CREAM,Garden.STONE)
	g.box(3.1,3.5,2.76,12.05,0.17,0.08,JADE)
	for i in 26:
		g.shrub(Vector3(-2.56+0.45*i,3.54,2.37),0.34,Garden.PINK if i%4 else Garden.GOLD)
	for x in [-2.48,2.56,5.4,8.42]:
		g.vines(x,3.61,2.78,1.0,Garden.PINK)


func _window(g: Garden,x: float,y: float,z: float,w: float) -> void:
	g.box(x,y+1,z,w,2.02,0.13,INK)
	for i in 3:
		var mid := x+w*(i-1)/3
		g.box(mid,y+1,z+0.08,w/3-0.066,1.89,0.06,g.pick(["345960","46747a","396775"]),Garden.GLASS)
		g.box(mid,y+1.49,z+0.12,w/3,0.06,0.06,INK)
	g.box(x,y,z+0.06,w+0.13,0.11,0.31,CREAM,Garden.STONE)
	for i in 3:
		g.box(x,y+2.03-i*0.12,z+0.13,w+0.08,0.065,0.27,"a46639",Garden.TIMBER)
