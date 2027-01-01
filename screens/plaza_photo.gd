extends Control
## Postal de 160 × 96 píxeles. El bus queda en la orilla, los amigos en el agua.
const Style := preload("res://ui/campus_style.gd")
const INK := Color("152f39")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(240, 158)
	size_flags_vertical = SIZE_EXPAND_FILL
	resized.connect(queue_redraw)


func _draw() -> void:
	var ratio := minf(size.x/172.0, size.y/108.0)
	var scale_factor := maxf(1.0, floorf(ratio))
	var center := (size * 0.5).round()
	var inverted := Progress.facts.has("invertida")
	draw_set_transform(center, PI if inverted else 0.0, Vector2.ONE * scale_factor)
	draw_rect(Rect2(-84,-52,168,104),Style.PAPER)
	draw_rect(Rect2(-80,-48,160,96),Color("f1b96c"))
	# La orilla, el follaje y el bus.
	for i in 38:
		var h := 12 + roundi(7*sin(i*0.78))
		draw_rect(Rect2(-80+i*4,-18-h,12,h+7),Color("355753"))
	draw_rect(Rect2(-80,-19,160,12),INK)
	draw_rect(Rect2(-74,-32,53,17),Style.PAPER)
	draw_rect(Rect2(-74,-23,53,6),Color("409aaf"))
	for i in 7:
		draw_rect(Rect2(-72+i*7,-30,6,6),INK)
	for x in [-65, -32]:
		draw_circle(Vector2(x,-15),3.5,INK)
	draw_rect(Rect2(-80,-12,160,3),Style.GOLD)
	draw_rect(Rect2(-80,-9,160,57),Color("397983"))
	draw_rect(Rect2(-80,25,160,23),Color("50948b"))
	# Retratos a partir de las hojas actuales. El agua invierte la imagen.
	for i in LastSheet.FRIENDS.size():
		var actor: String = LastSheet.FRIENDS[i]
		var face := Style.portrait(Game.people[actor])
		draw_texture_rect(face,Rect2(-68+i*34,-8+i%2*3,34,-34),false,Color("cceadf"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	for i in 126:
		var p := Vector2(rng.randi_range(-80,72),rng.randi_range(-7,47))
		draw_rect(Rect2(p,Vector2(rng.randi_range(1,8),1)),Color("78fff0ab") if i%3 else Color("fff9cd9e"))
