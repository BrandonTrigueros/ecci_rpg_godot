// Reflejo de lo que hay en pantalla, para charcos y quebradas.
uniform sampler2D screen_map : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;

global uniform vec3 sun_glow;

// Recorre la pantalla siguiendo el rayo reflejado hasta tocar algo. Si no toca nada ve el cielo
// entre las copas; `place` es el punto del suelo, para que esas copas no se muevan con la cámara.
vec3 mirror(vec3 from, vec3 normal, mat4 projection, mat4 unprojection, vec2 place) {
	vec3 ray = reflect(normalize(from), normal);
	float leaves = smoothstep(0.44, 0.53, cloud(vec2(place.x * 1.1, place.y * 0.42) + 31.0) * 0.7 + cloud(place * vec2(4.5, 2.2)) * 0.3);
	vec3 sky = mix(sky_light * vec3(0.10, 0.17, 0.13), sky_light * vec3(0.68, 0.80, 0.96) + sun_glow * 0.02, leaves);
	vec3 to = from + ray * 16.0;
	if (to.z > -0.5) to = from + ray * ((-0.5 - from.z) / ray.z);
	vec4 a = projection * vec4(from, 1.0), b = projection * vec4(to, 1.0);
	// En pantalla, el inverso de la distancia cambia de forma pareja: va en la tercera componente.
	vec3 start = vec3(a.xy / a.w * 0.5 + 0.5, 1.0 / a.w);
	vec3 path = vec3(b.xy / b.w * 0.5 + 0.5, 1.0 / b.w) - start;
	float full = length(path.xy);
	float walked = 0.0, stride = 0.0028;
	for (int i = 0; i < 72; i++) {
		walked += stride;
		stride *= 1.03;
		vec3 p = start + path * (walked / full);
		if (walked > full || p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) break;
		vec4 hit = unprojection * vec4(p.xy * 2.0 - 1.0, texture(depth_map, p.xy).r, 1.0);
		float gap = hit.z / hit.w + 1.0 / p.z;
		if (gap > 0.02 && gap < 0.45 + stride * 8.0) return texture(screen_map, p.xy).rgb;
	}
	return sky;
}
