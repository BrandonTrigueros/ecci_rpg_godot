shader_type spatial;
// Haz de sol de las ventanas; se apaga si la sala está oculta.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "world.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.851, 0.541);
global uniform float shaft_power;
uniform float strength = 0.2;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	ALBEDO = color * COLOR.r * 2.2;
	ALPHA = shaft_power * strength * room_shade(place).x;
}
