// Cuerpo de world.gdshader y world_faded.gdshader.
#include "world.gdshaderinc"

uniform sampler2D albedo_map : source_color, filter_nearest, repeat_disable;
// Pantallas, luces y letreros: se ven con su color, sin sombras.
uniform bool unlit = false;
// Puertas y letreros se ven siempre: indican dónde hay una sala por descubrir.
uniform bool always_visible = false;
uniform bool crafted = false;
uniform float finish_kind = 0.0;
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

// Ladrillo a soga, piedra, vetas y reflejos comparten la misma escala física.
vec3 finish_surface(vec3 base, float kind, vec3 p, vec3 normal) {
	vec3 cell = floor(p * 32.0);
	float grit = fleck(cell);
	vec2 face = abs(normal.y) > 0.65 ? cell.xz : vec2(abs(normal.z) > 0.65 ? cell.x : cell.z, cell.y);
	if (kind == 1.0) {
		return base * (0.77 + 0.20 * grit + 0.16 * fleck(cell * 0.28));
	}
	if (kind == 2.0) {
		face.x += mod(floor(face.y / 6.0), 2.0) * 7.0;
		vec2 tile = mod(face, vec2(14.0, 6.0));
		if (min(tile.x,tile.y) < 1.0) return base * vec3(0.52,0.68,0.83);
		float value = fleck(vec3(floor(face / vec2(14.0,6.0)),1.0));
		return base * (0.68 + value * 0.40 + grit * 0.14 + step(5.0,tile.y)*0.17);
	}
	if (kind == 3.0) {
		float band = fleck(vec3(face.x + sin(face.y*0.14)*0.9, floor(face.y/22.0), 5.0));
		return base * (0.64 + band*0.5 + grit*0.09);
	}
	if (kind == 4.0) {
		float strip = mod(face.x - floor(face.y*0.55), 49.0);
		float gleam = strip < 4.0 || strip == 6.0 ? 0.32 : 0.0;
		return base * (0.68 + fleck(cell*0.14) * 0.23) + vec3(0.5,0.84,0.9)*gleam;
	}
	if (kind == 5.0) return base * (0.82 + floor(grit*3.0)*0.14);
	if (kind == 7.0) {
		float weave = mod(face.x + face.y, 2.0);
		return base * (0.83 + 0.15 * weave + 0.10 * grit);
	}
	if (kind == 8.0) {
		float scratch = step(0.963,fleck(vec3(floor(face.x/4.0),face.y,7.0)));
		return base * (0.91 + 0.09 * grit) + vec3(0.04,0.05,0.06) * scratch;
	}
	return base;
}

varying vec3 object_normal;
void vertex() {
	object_normal = NORMAL;
	local_point = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	if (crafted && round(UV2.x) == 5.0) {
		float gust = sin(dot(place, vec2(0.86, 0.51)) + TIME * 1.75);
		VERTEX.x += gust * (0.027 + 0.012*sin(TIME*3.0)) * smoothstep(0.012,0.23,VERTEX.y);
	}
}

void fragment() {
	vec4 texel = texture(albedo_map, UV);
	if (texel.a < cutoff) discard;
	vec3 color = texel.rgb * COLOR.rgb;
	if (!unlit && !always_visible && grain_power > 0.0) {
		if (crafted || finish_kind > 0.0) color = finish_surface(color, crafted ? round(UV2.x) : finish_kind, local_point, object_normal);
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
	if (crafted && round(UV2.x) == 6.0) EMISSION += color * 0.67 * lit;
	if (crafted && round(UV2.x) == 9.0) {
		vec3 p = floor(local_point*28.0)/28.0;
		float waves = sin(length(p.xz)*24.0-TIME*3.4) + sin(p.z*31.0+p.x*6.0+TIME*2.7);
		float glint = step(1.42, waves + (fleck(p*28.0)-0.5)*0.7);
		ALBEDO *= 0.48 + floor((waves+2.0)*1.5)*0.09;
		EMISSION += glint * vec3(0.28, 0.49, 0.4) + vec3(0.0, 0.037, 0.05);
	}
#ifdef FADED
	ALPHA = IN_SHADOW_PASS ? 1.0 : opacity;
#endif
}
