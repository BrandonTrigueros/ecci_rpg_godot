class_name Sunlight extends Node3D
## Sol o lámparas, según el lugar, y el rebote cálido que ilumina las caras que miran a la cámara.

@onready var _sun: DirectionalLight3D = $Sol
@onready var _bounce: DirectionalLight3D = $Rebote


func set_indoor(indoor: bool) -> void:
	if indoor:
		# Bajo techo: tubos casi verticales, con sombras cortas y tenues junto a los muebles.
		_aim(_sun, Vector3(-2, 14, 3), Color("fff0d4"), 1.35)
		_sun.shadow_opacity = 0.5
		_sun.shadow_blur = 2.0
		_bounce.light_energy = 0.7 / PI
		_set_sky(Color("dfe9f2"), Color("a7a3a6"), 1.5)
	else:
		# Al aire libre: sol bajo desde el noroeste, que alarga las sombras hacia la cámara.
		_aim(_sun, Vector3(-13, 14, -2.4), Color("ffe0a8"), 2.17)
		_sun.shadow_opacity = 1.0
		_sun.shadow_blur = 0.6
		_bounce.light_energy = 0.85 / PI
		_set_sky(Color("c5def9"), Color("9a9eb5"), 1.15)


static func _aim(light: DirectionalLight3D, from: Vector3, color: Color, intensity: float) -> void:
	light.look_at_from_position(from, Vector3.ZERO)
	light.light_color = color
	light.light_energy = intensity / PI


## Luz pareja, sin sombras: la suman todos los materiales del mundo.
static func _set_sky(sky: Color, ground: Color, intensity: float) -> void:
	for pair: Array in [["sky_light", sky], ["ground_light", ground]]:
		var linear := (pair[1] as Color).srgb_to_linear() * (intensity / PI)
		RenderingServer.global_shader_parameter_set(pair[0], Vector3(linear.r, linear.g, linear.b))
