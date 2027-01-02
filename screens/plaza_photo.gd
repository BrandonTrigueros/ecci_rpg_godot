extends Postcard
## Una foto de los cuatro: el bus queda en la orilla y los amigos, en el agua.


func _ready() -> void:
	turned = Progress.facts.has("invertida")
	super()


func paint() -> void:
	draw_rect(AREA, Color("f1b96c"))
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
