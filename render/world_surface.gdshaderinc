// Cuerpo de world.gdshader y world_faded.gdshader.
#include "world.gdshaderinc"

uniform sampler2D albedo_map : source_color, filter_nearest, repeat_disable;
// Pantallas, luces y letreros: se ven con su color, sin sombras.
uniform bool unlit = false;
// Puertas y letreros se ven siempre: indican dónde hay una sala por descubrir.
uniform bool always_visible = false;
uniform float cutoff = 0.4;
instance uniform float opacity = 1.0;

global uniform float grain_power;
varying vec3 local_point;
varying vec2 place;

// Grano anclado a la maqueta. Las dos escalas agrupan pequeñas pinceladas.
float fleck(vec3 p) {
	vec3 q = fract(floor(p) * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	local_point = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec4 texel = texture(albedo_map, UV);
	if (texel.a < cutoff) discard;
	vec3 color = texel.rgb * COLOR.rgb;
	if (!unlit && !always_visible && grain_power > 0.0) {
		vec3 cell = local_point * 24.0;
		float fine = fleck(cell);
		float patch = fleck(cell * vec3(0.22, 0.55, 0.29));
		float pigment = (floor(fine * 4.0) - 1.5) * 0.049 + (floor(patch * 3.0) - 1.0) * 0.064;
		vec3 ink = sqrt(max(color, vec3(0.0)));
		vec3 ramp = floor(ink * 24.0 + 0.5 + (fine - 0.5) * 0.55) / 24.0;
		vec3 painted = ramp * ramp * (0.98 + pigment);
		color = mix(color, painted, grain_power);
	}
	vec2 shade = always_visible ? vec2(1.0, 0.0) : room_shade(place);
	float lit = mix(0.05, 1.0, shade.x);
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = unlit ? vec3(0.0) : color * lit;
	EMISSION = color * lit * (unlit ? vec3(1.0) : hemisphere(world_normal)) + (SHADE_COLOR + BEAM_COLOR * shade.y) * (1.0 - shade.x);
#ifdef FADED
	ALPHA = IN_SHADOW_PASS ? 1.0 : opacity;
#endif
}
