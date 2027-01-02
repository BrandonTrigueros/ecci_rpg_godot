class_name Sunlight extends Node3D
## Sol o lámparas, según el lugar, y el rebote cálido que ilumina las caras que miran a la cámara.

@onready var _sun: DirectionalLight3D = $Sol
@onready var _bounce: DirectionalLight3D = $Rebote


## Aplica la luz de una hora. La lluvia la enfría y la apaga, menos de noche, que ya es así.
func apply(look: ArtProfile, hour: int, wet: bool) -> void:
	var now := look.hours[hour]
	var overcast := wet and not now.lamps or wet and hour == 2
	_sun.look_at_from_position(now.sun_from, Vector3.ZERO)
	_sun.light_color = now.sun.lerp(look.rain_tint, look.rain_mix) if wet else now.sun
	_sun.light_energy = now.power * (look.rain_power if wet else 1.0)
	_sun.shadow_opacity = look.rain_shadow if wet else now.shadow
	_sun.shadow_blur = now.shadow_blur
	_bounce.light_energy = now.bounce
	_set_sky(look.rain_sky if overcast else now.sky, look.rain_ground if overcast else now.ground, look.rain_ambient if overcast else now.ambient)
	var glow := _sun.light_color.srgb_to_linear() * (_sun.light_energy * PI)
	_set_global("sun_glow", Vector3(glow.r, glow.g, glow.b) if _sun.visible else Vector3.ZERO)


## Luz pareja, sin sombras: la suman todos los materiales del mundo.
static func _set_sky(sky: Color, ground: Color, intensity: float) -> void:
	for pair: Array in [["sky_light", sky], ["ground_light", ground]]:
		var linear := (pair[1] as Color).srgb_to_linear() * (intensity / PI)
		_set_global(pair[0], Vector3(linear.r, linear.g, linear.b))


static func _set_global(id: StringName, value: Variant) -> void:
	RenderingServer.global_shader_parameter_set(id, value)
