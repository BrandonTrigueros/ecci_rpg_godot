shader_type spatial;
// Charcos sobre el pavimento: aparecen con la humedad del perfil de arte y reflejan la escena.
render_mode unshaded, shadows_disabled, depth_draw_never;

#include "world.gdshaderinc"
#include "noise.gdshaderinc"
#include "reflection.gdshaderinc"

// El alfa del suelo dice qué es pavimento y qué absorbe el agua.
uniform sampler2D ground_map : filter_nearest, repeat_disable;
global uniform vec4 weathering;
global uniform float rainfall;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 spot = floor(at.xz * 32.0) / 32.0;
	float flatness = smoothstep(0.93, 0.985, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	float pool = cloud(spot * 0.85) * 0.75 + cloud(spot * 2.9) * 0.25 + (fleck(vec3(spot * 32.0, 9.0)) - 0.5) * 0.02;
	float rim = (pool - 1.0) + weathering.x * weathering.w * flatness;
	if (rim < 0.0 || texture(ground_map, UV).a < 0.95) discard;
	// El agua casi quieta tiembla; con lluvia, cada gota abre un anillo.
	vec3 normal = normalize(vec3(cloud(spot * 3.1 + TIME * 0.35) - 0.5, 30.0, cloud(spot * 2.7 - TIME * 0.3) - 0.5));
	if (rainfall > 0.0) {
		vec2 cell = floor(spot * 2.6);
		float age = fract(TIME * 1.4 + fleck(vec3(cell, 2.0)));
		vec2 away = fract(spot * 2.6) - vec2(0.3) - 0.4 * vec2(fleck(vec3(cell, 4.0)), fleck(vec3(cell, 6.0)));
		float ring = smoothstep(0.07, 0.0, abs(length(away) - age * 0.32)) * (1.0 - age);
		normal = normalize(normal + vec3(away.x, 0.0, away.y) * ring * 2.2 * rainfall);
	}
	vec3 seen = mirror(VERTEX, normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz), PROJECTION_MATRIX, INV_PROJECTION_MATRIX, spot);
	float shore = smoothstep(0.0, 0.035, rim);
	vec2 shade = room_shade(at.xz);
	ALBEDO = seen * (0.45 + 0.3 * shore) * mix(0.05, 1.0, shade.x);
	ALPHA = 0.5 + 0.3 * shore;
}
