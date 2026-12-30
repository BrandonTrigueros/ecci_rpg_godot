// Cuerpo de world.gdshader y world_faded.gdshader.
#include "world.gdshaderinc"

uniform sampler2D albedo_map : source_color, filter_nearest, repeat_disable;
// Pantallas, luces y letreros: se ven con su color, sin sombras.
uniform bool unlit = false;
// Puertas y letreros se ven siempre: indican dónde hay una sala por descubrir.
uniform bool always_visible = false;
uniform float cutoff = 0.4;
instance uniform float opacity = 1.0;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec4 texel = texture(albedo_map, UV);
	if (texel.a < cutoff) discard;
	vec3 color = texel.rgb * COLOR.rgb;
	vec2 shade = always_visible ? vec2(1.0, 0.0) : room_shade(place);
	float lit = mix(0.05, 1.0, shade.x);
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = unlit ? vec3(0.0) : color * lit;
	EMISSION = color * lit * (unlit ? vec3(1.0) : hemisphere(world_normal)) + (SHADE_COLOR + BEAM_COLOR * shade.y) * (1.0 - shade.x);
#ifdef FADED
	ALPHA = IN_SHADOW_PASS ? 1.0 : opacity;
#endif
}
