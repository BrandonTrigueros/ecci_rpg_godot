shader_type spatial;
// Agua de la quebrada: corre en franjas de píxel, hace espuma en la orilla y deja ver el fondo.
render_mode specular_disabled, ambient_light_disabled, diffuse_lambert, depth_draw_opaque;

#include "world.gdshaderinc"
#include "noise.gdshaderinc"
#include "reflection.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.10, 0.26, 0.25);
uniform vec3 shallow : source_color = vec3(0.34, 0.50, 0.38);
uniform vec3 foam : source_color = vec3(0.85, 0.93, 0.84);
// Hacia dónde corre, en metros por segundo.
uniform vec2 flow = vec2(-0.9, 0.0);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Todo se calcula en texeles de 1/24 m, como el resto de la maqueta.
	vec2 p = floor(at.xz * 24.0) / 24.0;
	float depth = COLOR.r;
	vec2 run = p - flow * TIME;
	float ripple = cloud(run * vec2(2.2, 6.5)) * 0.6 + cloud(run * vec2(5.0, 15.0) + 7.0) * 0.4;
	vec3 color = mix(shallow, deep, smoothstep(0.05, 0.75, depth));
	color *= 0.82 + floor(ripple * 5.0) * 0.09;
	float edge = 1.0 - smoothstep(0.0, 0.20, depth + (ripple - 0.5) * 0.16);
	float streak = step(0.74, ripple) * step(0.12, depth);
	color = mix(color, foam, max(edge * step(0.42, ripple) * 0.75, streak * 0.42));
	// El agua honda y quieta refleja; la espuma, no.
	vec3 normal = normalize(vec3((ripple - 0.5) * 0.10, 1.0, (cloud(run * 4.0) - 0.5) * 0.14));
	vec3 seen = mirror(VERTEX, normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz), PROJECTION_MATRIX, INV_PROJECTION_MATRIX, p);
	float still = smoothstep(0.10, 0.5, depth) * (1.0 - streak) * 0.42;
	ALBEDO = color * 0.7 * (1.0 - still);
	EMISSION = mix(color * hemisphere(vec3(0.0, 1.0, 0.0)) * 1.05, seen, still) + streak * (sky_light * 0.25 + sun_glow * 0.03);
	ALPHA = mix(0.55, 0.95, smoothstep(0.0, 0.5, depth));
}
