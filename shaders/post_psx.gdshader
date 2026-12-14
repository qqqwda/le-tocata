// Post-proceso de pantalla: reducción de color con dither Bayer (estilo PS1),
// grano de película, viñeta, contraste y tinte.
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, filter_nearest;
uniform float niveles_color : hint_range(4.0, 256.0) = 32.0; // 32 = color de 15 bits de PS1
uniform float fuerza_dither : hint_range(0.0, 2.0) = 0.7;
uniform float grano : hint_range(0.0, 0.3) = 0.05;
uniform float vinieta : hint_range(0.0, 2.0) = 0.7;
uniform float contraste : hint_range(0.5, 2.0) = 1.08;
uniform float saturacion : hint_range(0.0, 2.0) = 0.9;
uniform vec3 tinte : source_color = vec3(1.0);
// Configuración del jugador (Config): no los toca ambiente.gd ni juego.gd.
uniform float brillo : hint_range(0.5, 2.0) = 1.0;
uniform float escala_grano : hint_range(0.0, 2.0) = 1.0;
// Borrachera (borrachera.gd): visión doble y la imagen ondea un poco. 0 = sobrio.
uniform float mareo : hint_range(0.0, 1.0) = 0.0;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	if (mareo > 0.001) {
		vec2 uv = SCREEN_UV;
		uv.x += sin(uv.y * 5.0 + TIME * 1.1) * 0.005 * mareo;
		vec2 off = vec2(0.016, 0.005) * mareo * (0.65 + 0.35 * sin(TIME * 0.6));
		c = mix(texture(pantalla, uv).rgb, texture(pantalla, uv + off).rgb, 0.42 * min(mareo * 1.4, 1.0));
	}

	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(luma), c, saturacion);
	c = (c - 0.5) * contraste + 0.5;
	c *= tinte * brillo;

	// Grano cambiando a 24 cuadros por segundo, como película.
	float cuadro = floor(TIME * 24.0);
	c += (azar(FRAGCOORD.xy + cuadro * vec2(17.3, 91.1)) - 0.5) * grano * escala_grano;

	vec2 centro = SCREEN_UV - 0.5;
	c *= clamp(1.0 - dot(centro, centro) * vinieta * 1.6, 0.0, 1.0);

	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	float d = BAYER[p.y * 4 + p.x] / 16.0 - 0.5;
	c += d * fuerza_dither / niveles_color;
	c = floor(c * niveles_color + 0.5) / niveles_color;

	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
