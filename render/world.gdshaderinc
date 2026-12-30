// Luz pareja y oscurecido por salas, comunes a todo lo que hay en el mundo.

// Zona oculta a la que pertenece cada celda (0 = siempre visible).
global uniform sampler2D room_map : filter_nearest, repeat_disable;
// Luz que entra por las puertas; ocho texeles por celda.
global uniform sampler2D beam_map : filter_linear, repeat_disable;
// Por cada zona: origen de la luz (x, z) y radio ya revelado.
global uniform sampler2D reveal_map : filter_nearest, repeat_disable;
global uniform vec2 shade_origin;
global uniform vec3 sky_light;
global uniform vec3 ground_light;

const vec3 SHADE_COLOR = vec3(0.0080, 0.0194, 0.0423);
const vec3 BEAM_COLOR = vec3(0.5841, 0.2542, 0.0595);
const float EDGE_SOFTNESS = 3.0;

// x: cuánto se ve el punto. y: luz que le llega desde una puerta.
vec2 room_shade(vec2 place) {
	vec2 local = place - shade_origin;
	ivec2 size = textureSize(room_map, 0);
	if (local.x < 0.0 || local.y < 0.0 || local.x >= float(size.x) || local.y >= float(size.y)) return vec2(1.0, 0.0);
	int zone = int(texelFetch(room_map, ivec2(local), 0).r * 255.0 + 0.5);
	if (zone == 0) return vec2(1.0, 0.0);
	vec3 reveal = texelFetch(reveal_map, ivec2(zone, 0), 0).xyz;
	float light = clamp((reveal.z - distance(place, reveal.xy)) / EDGE_SOFTNESS, 0.0, 1.0);
	return vec2(light, texture(beam_map, local / vec2(size)).r);
}

// Luz del cielo por arriba y del suelo por abajo.
vec3 hemisphere(vec3 world_normal) {
	return mix(ground_light, sky_light, world_normal.y * 0.5 + 0.5);
}
