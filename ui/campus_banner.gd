extends Control
## Miniatura de la ECCI dibujada en una cuadrícula de tres píxeles.
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(216,78)


func _draw() -> void:
	draw_set_transform(Vector2(size.x-216,0),0,Vector2(3,3))
	for y in 26:
		var length := mini(72,48+y)
		draw_rect(Rect2(72-length,y,length,1),Color("31566b").lerp(Color("e29162"),floor(y/3.0)/8.0))
	for y in range(-5,6):
		var radius := floori(sqrt(28-y*y))
		draw_rect(Rect2(55-radius,11+y,2*radius+1,1),Color("ffe09a"))
	for x in range(13,72):
		var h := int(6+sin(x*0.18)*3+cos(x*0.43))
		draw_rect(Rect2(x,26-h,1,h),Color("414961"))
	draw_rect(Rect2(19,12,29,14),Color("172e3d"))
	draw_rect(Rect2(16,11,35,2),Color("234759"))
	draw_rect(Rect2(18,10,31,1),Color("ffca87"))
	for y in [14,20]:
		for x in range(21,47,4):
			draw_rect(Rect2(x,y,3,3),Color("f5b46c") if (x+y)%3==0 else Color("48878a"))
	for x in [11,17,47,63,69]:
		var h: int = (x%5)*2+4
		draw_rect(Rect2(x-2,26-h,5,h),Color("12343c"))
		draw_rect(Rect2(x-4,28-h,9,h-2),Color("12343c"))
		draw_rect(Rect2(x-2,25-h,4,1),Color("629478"))
	draw_rect(Rect2(0,24,72,2),Color("102731"))
