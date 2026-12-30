class_name MachineScreen extends PixelScreen
## Base de las máquinas de bebidas: el cuarto, el mensaje de abajo y el producto en la mano.

var message := ""
## Lo que se tiene en la mano, por decidir si se consume.
var holding: Item


func room(wall: String, line: String) -> void:
	fill(wall, 0, 0, WIDTH, HEIGHT)
	for y in range(12, 190, 24):
		fill(line, 0, y, WIDTH, 1)
	fill("#3b3f4a", 0, 190, WIDTH, HEIGHT - 190)
	fill("#565c69", 0, 190, WIDTH, 2)


## Se llama al final: el mensaje y, si hay algo en la mano, la pregunta de qué hacer con ello.
func finish_painting() -> void:
	panel(4, 196, WIDTH - 8, 18, "#141d2a")
	text(message.left(46), 9, 201)
	if holding:
		_draw_holding()


func icon(item: Item, x: float, y: float, factor: int) -> void:
	picture(item.icon, x, y, item.icon.get_width() * factor, item.icon.get_height() * factor)


## El producto visto desde los ojos del personaje.
func _draw_holding() -> void:
	cover()
	panel(72, 24, 240, 34, "#141d2a")
	centered(holding.name, 192, 30, "#ffdf9a")
	centered(holding.description.left(29), 192, 43, "#c3cedb")
	# La mano se dibuja a un tercio para que sus píxeles se parezcan a los del producto.
	begin_group(0, 0, 3)
	_limb("#e8b48a", Vector2(75, 60), Vector2(73, 46), 7)
	_limb("#3a5f96", Vector2(76, 78), Vector2(75, 65), 9)
	fill("#2c4a78", 67, 57, 17, 2)
	for i in 4:
		_limb("#d99e74", Vector2(70, 33 + i * 4), Vector2(52, 33 + i * 4), 2)
	_limb("#e8b48a", Vector2(73, 47), Vector2(73, 38), 6)
	end_group()
	icon(holding, 157, 74, 7)
	begin_group(0, 0, 3)
	_limb("#f3c49c", Vector2(75, 47), Vector2(66, 38), 2)
	fill("#ffe3cc", 65, 37, 2, 2)
	end_group()
	button("CONSUMIR", 40, 160, 90, 20, func() -> void: _put_away(Progress.use(holding)))
	button("GUARDAR", 254, 160, 90, 20, func() -> void: _put_away("Guardado en la mochila."), "#3d5f96")


func _put_away(result: String) -> void:
	holding = null
	message = result


## Trazo grueso de puntas redondas con contorno.
func _limb(color: String, from: Vector2, to: Vector2, radius: int) -> void:
	var steps := ceili(from.distance_to(to))
	for outline: bool in [true, false]:
		for i in steps + 1:
			var point := from.lerp(to, float(i) / steps).round()
			disc("#0d1119" if outline else color, point.x, point.y, radius + 1 if outline else radius)
