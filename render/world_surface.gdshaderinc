// Cuerpo de world.gdshader y world_faded.gdshader.
#include "world.gdshaderinc"
#include "noise.gdshaderinc"

uniform sampler2D albedo_map : source_color, filter_nearest, repeat_disable;
// Pantallas, luces y letreros: se ven con su color, sin sombras.
uniform bool unlit = false;
// Puertas y letreros se ven siempre: indican dónde hay una sala por descubrir.
uniform bool always_visible = false;
// Maquetas: el acabado de cada cara viene en UV2.x. Los demás modelos tienen uno solo.
uniform bool crafted = false;
uniform float finish_kind = 0.0;
// Suelos: el alfa de la textura dice si absorbe el agua (menos de 0.95) o si brilla al mojarse.
uniform bool ground = false;
uniform float cutoff = 0.4;
instance uniform float opacity = 1.0;

global uniform float grain_power;
// Una fila por acabado de content/finishes.tres: dibujo, fuerza, chorretes, musgo; humedad.
global uniform sampler2D finish_map : filter_nearest, repeat_disable;
// Del perfil de arte del lugar: humedad, musgo, desgaste y charcos.
global uniform vec4 weathering;
// Color del sol, para los destellos.
global uniform vec3 sun_glow;
varying vec3 local_point;
varying vec3 at;

const vec3 MOSS_DARK = vec3(0.045, 0.085, 0.022);
const vec3 MOSS_LIGHT = vec3(0.155, 0.215, 0.045);

// Ladrillo a soga, piedra, vetas y reflejos comparten la misma escala física: 32 texeles por metro.
vec3 surface_pattern(vec3 base, int pattern, vec3 cell, vec2 face) {
	float grit = fleck(cell);
	if (pattern == 1) {
		return base * (0.77 + 0.20 * grit + 0.16 * fleck(cell * 0.28));
	}
	if (pattern == 2) {
		face.x += mod(floor(face.y / 6.0), 2.0) * 7.0;
		vec2 tile = mod(face, vec2(14.0, 6.0));
		if (min(tile.x, tile.y) < 1.0) return base * vec3(0.52, 0.68, 0.83);
		float value = fleck(vec3(floor(face / vec2(14.0, 6.0)), 1.0));
		return base * (0.68 + value * 0.40 + grit * 0.14 + step(5.0, tile.y) * 0.17);
	}
	if (pattern == 3) {
		float band = fleck(vec3(face.x + sin(face.y * 0.14) * 0.9, floor(face.y / 22.0), 5.0));
		return base * (0.64 + band * 0.5 + grit * 0.09);
	}
	if (pattern == 4) {
		float strip = mod(face.x - floor(face.y * 0.55), 49.0);
		float gleam = strip < 4.0 || strip == 6.0 ? 0.32 : 0.0;
		return base * (0.68 + fleck(cell * 0.14) * 0.23) + vec3(0.5, 0.84, 0.9) * gleam;
	}
	if (pattern == 5) return base * (0.82 + floor(grit * 3.0) * 0.14);
	if (pattern == 7) {
		float weave = mod(face.x + face.y, 2.0);
		return base * (0.83 + 0.15 * weave + 0.10 * grit);
	}
	if (pattern == 8) {
		float scratch = step(0.963, fleck(vec3(floor(face.x / 4.0), face.y, 7.0)));
		return base * (0.91 + 0.09 * grit) + vec3(0.04, 0.05, 0.06) * scratch;
	}
	// Concreto chorreado: marcas de formaleta, poros y manchas anchas.
	if (pattern == 10) {
		float board = step(mod(face.y + 3.0, 19.0), 0.9) * 0.10;
		float pore = step(0.978, fleck(cell * 0.5)) * 0.26;
		return base * (0.82 + 0.13 * grit + 0.17 * cloud(face * 0.09) - board - pore);
	}
	if (pattern == 11) {
		float crack = fleck(vec3(floor((face.x + sin(face.y * 0.21) * 1.6) / 2.0), floor(face.y / 7.0), 11.0));
		return base * (0.55 + crack * 0.58 + grit * 0.14);
	}
	if (pattern == 12) {
		float pebble = step(0.9, fleck(cell * 0.21)) * 0.28;
		return base * (0.60 + 0.30 * fleck(cell * 0.3) + 0.18 * grit + pebble);
	}
	if (pattern == 13) {
		float wave = abs(fract(face.x / 7.0) - 0.5) * 2.0;
		return base * (0.66 + 0.44 * wave + 0.06 * grit);
	}
	// Bloque calado: una rejilla con huecos oscuros.
	if (pattern == 14) {
		vec2 hole = mod(face, vec2(5.0, 6.0));
		if (hole.x >= 2.0 && hole.y >= 2.0) return base * (hole.y >= 5.0 ? 0.13 : 0.22);
		return base * (0.84 + 0.14 * grit + step(hole.y, 0.5) * 0.14);
	}
	// Lamas horizontales con sombra entre una y otra.
	if (pattern == 15) {
		float slat = mod(face.y, 5.0);
		return slat < 1.5 ? base * 0.20 : base * (0.80 + 0.07 * slat);
	}
	return base;
}

// La lluvia escurre por las paredes, el musgo crece arriba y al pie, y lo mojado se oscurece.
vec3 weather(vec3 color, vec3 normal, vec3 cell, vec2 face, float streaks, float moss, float wet) {
	float up = smoothstep(0.35, 0.85, normal.y);
	float side = 1.0 - smoothstep(0.25, 0.6, abs(normal.y));
	float grit = fleck(cell + 5.0);
	float column = fleck(vec3(floor(face.x / 2.0), 4.0, 7.0));
	float run = step(0.66, column) * cloud(vec2(face.x * 0.5, face.y * 0.035)) + smoothstep(0.55, 0.85, cloud(face * 0.045)) * 0.55;
	color *= 1.0 - side * streaks * weathering.z * run * 0.62;
	float foot = side * (1.0 - smoothstep(0.02, 0.85, local_point.y));
	float amount = moss * weathering.y * max(up, foot);
	float grown = step(1.18 - amount * 0.9, cloud(at.xz * 1.6 + at.y * 1.1) + (grit - 0.5) * 0.34);
	color = mix(color, mix(MOSS_DARK, MOSS_LIGHT, floor(grit * 3.0) / 2.0), grown * 0.86);
	return color * (1.0 - wet * weathering.x * (0.16 + 0.26 * up));
}

varying vec3 object_normal;
void vertex() {
	object_normal = NORMAL;
	local_point = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (crafted && int(texelFetch(finish_map, ivec2(0, int(round(UV2.x))), 0).x) == 5) {
		float gust = sin(dot(at.xz, vec2(0.86, 0.51)) + TIME * 1.75);
		VERTEX.x += gust * (0.027 + 0.012 * sin(TIME * 3.0)) * smoothstep(0.012, 0.23, VERTEX.y);
	}
}

void fragment() {
	vec4 texel = texture(albedo_map, UV);
	if (texel.a < cutoff) discard;
	vec3 color = texel.rgb * COLOR.rgb;
	vec3 normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	int row = int(crafted ? round(UV2.x) : finish_kind);
	vec4 finish = texelFetch(finish_map, ivec2(0, row), 0);
	int pattern = int(finish.x);
	vec3 shine = vec3(0.0);
	if (!unlit && !always_visible && grain_power > 0.0) {
		if (row > 0) {
			vec3 cell = floor(local_point * 32.0);
			vec2 face = abs(object_normal.y) > 0.65 ? cell.xz : vec2(abs(object_normal.z) > 0.65 ? cell.x : cell.z, cell.y);
			color = max(vec3(0.0), mix(color, surface_pattern(color, pattern, cell, face), finish.y));
			color = weather(color, normal, cell, face, finish.z, finish.w, texelFetch(finish_map, ivec2(1, row), 0).x);
		}
		vec3 cell = local_point * 24.0;
		float fine = fleck(cell);
		float patch = fleck(cell * vec3(0.22, 0.55, 0.29));
		float pigment = (floor(fine * 4.0) - 1.5) * 0.049 + (floor(patch * 3.0) - 1.0) * 0.064;
		vec3 ink = sqrt(max(color, vec3(0.0)));
		vec3 ramp = floor(ink * 24.0 + 0.5 + (fine - 0.5) * 0.55) / 24.0;
		vec3 painted = ramp * ramp * (0.98 + pigment);
		color = mix(color, painted, grain_power);
	}
	if (ground && weathering.x > 0.0) {
		// Mojado: más oscuro, con destellos en el pavimento. Los charcos son otra capa (puddle.gdshader).
		float paved = step(0.95, texel.a);
		color *= 1.0 - weathering.x * mix(0.14, 0.34, paved);
		shine = paved * weathering.x * step(0.8, fleck(vec3(at.xz * 32.0, 9.0))) * (sky_light * 0.12 + sun_glow * 0.018);
	}
	vec2 shade = always_visible ? vec2(1.0, 0.0) : room_shade(at.xz);
	float lit = mix(0.05, 1.0, shade.x);
	ALBEDO = unlit ? vec3(0.0) : color * lit;
	EMISSION = color * lit * (unlit ? vec3(1.0) : hemisphere(normal)) + shine * lit + (SHADE_COLOR + BEAM_COLOR * shade.y) * (1.0 - shade.x);
	if (crafted && pattern == 6) EMISSION += color * 0.67 * lit;
	if (crafted && pattern == 9) {
		vec3 p = floor(local_point * 28.0) / 28.0;
		float waves = sin(length(p.xz) * 24.0 - TIME * 3.4) + sin(p.z * 31.0 + p.x * 6.0 + TIME * 2.7);
		float glint = step(1.42, waves + (fleck(p * 28.0) - 0.5) * 0.7);
		ALBEDO *= 0.48 + floor((waves + 2.0) * 1.5) * 0.09;
		EMISSION += glint * vec3(0.28, 0.49, 0.4) + vec3(0.0, 0.037, 0.05);
	}
#ifdef FADED
	ALPHA = IN_SHADOW_PASS ? 1.0 : opacity;
#endif
}
