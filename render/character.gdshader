shader_type spatial;
// Personajes: un fotograma de su hoja sobre un plano vertical.
render_mode cull_disabled, specular_disabled, ambient_light_disabled, diffuse_lambert;

#include "world.gdshaderinc"

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
// Esquina (xy) y tamaño (zw) del fotograma dentro de la hoja.
uniform vec4 frame = vec4(0.0, 0.0, 1.0, 1.0);
uniform bool always_visible = false;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec4 texel = texture(sheet, frame.xy + UV * frame.zw);
	if (texel.a < 0.5) discard;
	vec2 shade = always_visible ? vec2(1.0, 0.0) : room_shade(place);
	float lit = mix(0.05, 1.0, shade.x);
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = texel.rgb * lit;
	EMISSION = texel.rgb * lit * hemisphere(world_normal) + (SHADE_COLOR + BEAM_COLOR * shade.y) * (1.0 - shade.x);
}
