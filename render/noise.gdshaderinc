// Azar repetible para granos, manchas, musgo y charcos.
float fleck(vec3 p) {
	vec3 q = fract(floor(p) * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

// Manchas suaves.
float cloud(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(fleck(vec3(i, 3.0)), fleck(vec3(i + vec2(1, 0), 3.0)), f.x), mix(fleck(vec3(i + vec2(0, 1), 3.0)), fleck(vec3(i + vec2(1, 1), 3.0)), f.x), f.y);
}
