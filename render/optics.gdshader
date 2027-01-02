shader_type canvas_item;
// Acabado de la imagen: desenfoque de maqueta, brillo, viñeta, paleta y tramado de consola antigua.

// La escena llega en luz lineal y a baja resolución (SubViewport con HDR 2D).
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// Tangente de medio ángulo de visión; la fija la cámara.
uniform float half_view = 0.28;

uniform float slope = 0.88193;
// Del perfil de arte del lugar.
uniform vec3 veil = vec3(0.076, 0.126, 0.16);
uniform float veil_power = 0.3;
uniform vec3 shadow_tint = vec3(0.72, 0.88, 1.0);
uniform vec3 light_tint = vec3(1.13, 1.05, 0.92);
uniform float exposure = 1.0;
uniform float saturation = 0.85;
uniform float bloom = 0.05;
global uniform float air_depth;
const float FOCUS = 20.0;

// Distancia al suelo según la altura en pantalla: la cámara comunica la pendiente del plano actual.
float ground_distance(float v) {
	return FOCUS / (1.0 - slope * (1.0 - 2.0 * v) * half_view);
}

vec3 to_srgb(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 pixel = floor(UV * size);
	vec2 uv = (pixel + 0.5) / size;
	float z = ground_distance(uv.y) - FOCUS;
	float depth = min(1.0, air_depth);
	// La banda nítida incluye cabeza y pies, también al caminar hacia el fondo.
	float blur = mix(smoothstep(3.0, 7.5, abs(z)), smoothstep(3.6, 7.7, abs(z)), depth) * strength;

	vec3 sharp = texture(TEXTURE, uv).rgb;
	vec3 soft = vec3(0.0);
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float angle = 2.4 * float(i);
		vec2 offset = vec2(cos(angle), sin(angle)) * sqrt(float(i) + 1.0) / size;
		soft += texture(TEXTURE, uv + offset * 1.7 * blur).rgb;
		glow += max(texture(TEXTURE, uv + offset * 2.6).rgb - 0.7, 0.0);
	}
	vec3 color = mix(sharp, soft / 12.0, blur * (0.75 + depth * 0.22)) + glow * bloom;

	// El fondo toma el color de la bruma. No se borra el contraste junto al jugador.
	float mist = smoothstep(2.3, 9.3, z) * veil_power * air_depth;
	float lightness = dot(color, vec3(0.21, 0.72, 0.07));
	color = mix(color, veil + lightness * 0.64, mist);
	color *= exposure * (1.0 - smoothstep(3.2, 6.1, -z) * depth * 0.28);
	vec2 center = uv - 0.5;
	color *= 1.0 - 1.05 * dot(center, center) * strength;

	// Sombras frías, luces pajizas y color algo apagado.
	float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
	color = mix(vec3(luma), color, saturation);
	color *= mix(shadow_tint, light_tint, smoothstep(0.02, 0.55, luma));
	color = to_srgb(color);

	// Cinco bits por canal con tramado 2x2.
	vec2 cell = mod(pixel, 2.0);
	float dither = (cell.x * 2.0 + cell.y * 3.0 - 4.0 * cell.x * cell.y - 1.5) * 0.15;
	COLOR = vec4(floor(color * 31.0 + 0.5 + dither) / 31.0, 1.0);
}
