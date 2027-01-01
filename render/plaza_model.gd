@tool
extends MeshInstance3D
## Hitos de la plaza. Una malla y un material compartido por diseño.
const G := preload("res://render/garden_mesh.gd")
const JADE := "205654"
const INK := "1a313c"
const LIMESTONE := "e5d4af"
const BRONZE := "39625a"
enum Design { GENERALES, MONGE, FUENTE, BANCA, POSTE, SENDERO }
@export var design := Design.GENERALES:
	set(value):
		design = value
		if is_node_ready():
			_ready()
static var cache := {}


func _ready() -> void:
	if not cache.has(design):
		var g := G.new(1957)
		match design:
			Design.GENERALES:
				_facade(g, true)
				_flower(g)
			Design.MONGE:
				_facade(g, false)
			Design.FUENTE: _fountain(g)
			Design.BANCA: _bench(g)
			Design.SENDERO: _path(g)
			Design.POSTE:
				g.box(0,0.85,0,0.12,1.7,0.12,INK,G.STEEL)
				g.box(0,0.14,0,0.30,0.28,0.30,"958469",G.STONE)
				g.box(0,1.92,0,2.56,0.96,0.15,INK,G.TIMBER)
				g.box(0,2.43,0,2.66,0.07,0.27,"edaa45",G.BRASS)
		cache[design] = g.finish()
	mesh = cache[design]


func _facade(g: G, arts: bool) -> void:
	var height := 7.1 if arts else 5.95
	g.box(0,height*0.5,-0.24,12,height,3.52,"9f5336" if arts else "9b9e90",G.BRICK if arts else G.STONE)
	for i in 12:
		var x := -5.5+i
		g.box(x,1.16,1.58,0.99,2.24,0.12,INK,G.STEEL)
		g.box(x,1.34,1.66,0.91,1.64,0.04,g.pick(["286c71","426761","335261","6e664b"]),G.GLASS)
		g.box(x,1.92,1.71,1,0.056,0.05,LIMESTONE,G.STEEL)
		g.box(x,0.88,1.71,1,0.048,0.05,"dbad68",G.STEEL)
		if i%3 == 0:
			g.box(x-0.4,1.23,1.92,0.26,2.46,0.32,LIMESTONE,G.STONE)
	for row in 2:
		var y := 3.32+row*(2.16 if arts else 1.65)
		g.box(0,y,1.56,11.9,1.27,0.08,INK,G.STEEL)
		for i in 20:
			var x := i*0.59-5.6
			g.box(x,y,1.64,0.55,1.08,0.08,g.pick(["31595e","255057","325560","544835"]),G.GLASS)
			if arts:
				g.box(x-0.26,y,1.78,0.08,1.38,0.34,"f1d2a2",G.STONE)
			else:
				for j in 4:
					g.box(x,y-0.48+j*0.31,1.76,0.60,0.064,0.22,"92a099",G.STEEL)
		g.box(0,y-0.68,1.77,12.1,0.12,0.55,LIMESTONE,G.STONE)
	g.box(0,height,0,12.3,0.2,4.12,LIMESTONE,G.STONE)
	g.box(0,height+0.15,0,11.94,0.12,3.8,"516057",G.STEEL)
	g.box(0,2.36,2.03,12.46,0.28,1.16,JADE if arts else INK,G.STEEL)
	g.box(0,2.54,2.05,12.56,0.09,1.25,LIMESTONE,G.STONE)
	for x in [-4.6,-1.6,1.4,4.4]:
		g.box(x,2.19,2.29,1.14,0.08,0.23,"ffd16b",G.BRASS)
	g.vines(4.48,2.63,2.67,1.9,G.PINK if arts else G.VIOLET)
	if arts:
		g.box(-2.12,4.59,1.99,5.85,5.1,0.4,"254941",G.STONE)
	else:
		# Celosía de la biblioteca y paño de cerámica sobre la entrada.
		for i in 22:
			for j in 5:
				g.box(-2.1+i*0.2,3.25+j*0.2,1.97,0.193,0.192,0.11,
					["b95334","eb9c45","f6db87","3c7969","255359"][(j+roundi(2*sin(i*0.44))+5)%5],G.STONE)


## Relieve original en teselas. Cada pétalo tiene un borde en sombra y dos caras.
func _flower(g: G) -> void:
	var center := Vector3(-2.12,3.89,2.74)
	for i in 21:
		var a := TAU*i/21
		var r := Vector3(cos(a),sin(a),0) * 0.87
		var t := Vector3(-r.y,r.x,0)
		var p := center+r*1.21
		var tip := center+r*g.rand(2.39,2.72)+t*0.32
		var left := center+r*1.96+t*0.31
		var right := center+r*1.94-t*0.28
		var ridge := center+r*1.92+Vector3.BACK*0.18
		g.paint(g.pick(["ef8c35","de6525","bc522a"]),G.STONE)
		g.quad(p,right,tip,ridge,Vector3.BACK)
		g.paint(g.pick(["f1ac36","ffce5d","ffb241"]),G.STONE)
		g.quad(p,ridge,tip,left,Vector3.BACK)
	for i in 240:
		var a := i*2.4
		var r := sqrt(float(i))*0.080
		var p := center+Vector3(cos(a)*r,sin(a)*r,0)
		var hue := g.pick(["33454a","587974","202f39","824535","a15d33"])
		if i%13 == 0 or i > 217:
			hue = g.pick(["ffc555","dc8935"])
		g.box(p.x,p.y,2.82+0.16*(1.52-r),0.167,0.173,0.15,hue,G.STONE)


## Franja de revolución, de abajo hacia arriba. Sirve también para la lámina de agua.
func _ring(g: G, y: float, a: float, top: float, b: float, hue: String, kind: int) -> void:
	g.paint(hue, kind)
	for i in 24:
		var start := TAU*i/24
		var end := TAU*(i+1)/24
		var p := Vector3(cos(start),0,sin(start))
		var q := Vector3(cos(end),0,sin(end))
		var normal := ((p+q).normalized()*(top-y)+Vector3.UP*(a-b)).normalized()
		g.quad(p*a+Vector3.UP*y,p*b+Vector3.UP*top,q*b+Vector3.UP*top,q*a+Vector3.UP*y,normal)


func _fountain(g: G) -> void:
	_ring(g,0,2.06,0.15,2.04,"716451",G.STONE)
	_ring(g,0.15,2.04,0.49,1.88,"b39874",G.STONE)
	_ring(g,0.49,1.88,0.55,1.98,"88684b",G.STONE)
	_ring(g,0.55,1.98,0.62,1.98,LIMESTONE,G.STONE)
	_ring(g,0.62,1.98,0.62,1.72,LIMESTONE,G.STONE)
	_ring(g,0.62,1.72,0.40,1.72,"517565",G.STONE)
	_ring(g,0.47,1.72,0.47,0.01,"39a5a0",G.WATER)
	_ring(g,0.43,0.63,0.67,0.41,INK,G.STEEL)
	_ring(g,0.67,0.41,1.55,0.25,BRONZE,G.STEEL)
	_ring(g,1.48,0.27,1.78,1.02,INK,G.STEEL)
	_ring(g,1.78,1.02,1.91,1.04,"619486",G.STEEL)
	_ring(g,1.91,1.04,1.91,0.02,"6cc4b6",G.WATER)
	for i in 12:
		var a := TAU*i/12
		g.box(cos(a)*1.02,1.19,sin(a)*1.02,0.035,1.46,0.035,"8fd9cc",G.WATER)
		g.box(cos(a)*1.02,0.50,sin(a)*1.02,0.18,0.047,0.14,"e4f8ca",G.WATER)
		g.box(cos(a)*1.91,0.32,sin(a)*1.91,0.19,0.48,0.20,"91815e",G.STONE)
	# Silueta del cisne, en bronce con pátina verdosa.
	_ring(g,1.9,0.45,2.14,0.32,INK,G.STEEL)
	g.box(0,2.2,0,0.63,0.36,0.46,BRONZE,G.STEEL)
	for side in [-1,1]:
		for i in 5:
			var t := float(i)/5
			g.box(0.02+t*0.77,2.34+t*0.23,side*(0.21+t*0.38),0.18,0.37+t*0.27,0.16,"50756a",G.STEEL)
	for i in 11:
		var x := -0.43+sin(float(i)*0.47)*0.20
		g.box(x,2.25+i*0.098,0.11,0.15,0.16,0.16,"649181",G.STEEL)
	g.box(-0.68,3.25,0.11,0.31,0.22,0.30,BRONZE,G.STEEL)
	g.box(-0.93,3.18,0.11,0.26,0.11,0.18,"d49c48",G.STEEL)
	g.box(-0.74,3.29,0.27,0.068,0.068,0.02,INK)


func _bench(g: G) -> void:
	for i in 17:
		var x := (i-8)*0.28
		var z := -0.073*x*x
		g.box(x,0.27,z,0.285,0.52,0.46,"ad9274",G.STONE)
		g.box(x,0.56,z,0.285,0.10,0.61,LIMESTONE,G.STONE)
		g.box(x,0.27,z+0.24,0.053,0.056,0.025,"463f37",G.STEEL)
	# Cuaderno olvidado y lapicero.
	g.box(0.32,0.63,0,0.51,0.035,0.34,"b85136",G.CLOTH)
	g.box(0.32,0.66,0,0.46,0.025,0.30,"fff3c3",G.PLAIN)
	g.box(0.55,0.69,0.04,0.04,0.029,0.34,JADE)


## Continuación escénica fuera del mapa. La transición ocurre antes de estas losas.
func _path(g: G) -> void:
	for i in 20:
		for j in 7:
			var tint := g.pick(["a79478","a4957d","918975","ab9e83"])
			g.box(i*0.6+0.3,-0.036,(j-3)*0.54,0.585,0.08,0.527,tint,G.STONE)
		for side in [-1,1]:
			g.box(i*0.6+0.3,0.06,side*1.96,0.59,0.14,0.18,"887563",G.STONE)
			g.shrub(Vector3(i*0.6,0,side*2.46),g.rand(0.46,0.75),G.GOLD if i%3 else G.PINK)
			if i%4 == 1:
				g.rosette(Vector3(i*0.6,0,side*2.87),0.65,g.rand(0.8,1.42))
