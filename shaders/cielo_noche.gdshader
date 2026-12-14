// Cielo nocturno: degradado con contaminación lumínica en el horizonte, estrellas y luna.
// La luna sale de la primera DirectionalLight3D visible (LIGHT0).
shader_type sky;

uniform vec3 color_cenit : source_color = vec3(0.008, 0.01, 0.03);
uniform vec3 color_horizonte : source_color = vec3(0.1, 0.055, 0.12);
uniform vec3 color_suelo : source_color = vec3(0.01, 0.008, 0.012);
uniform float densidad_estrellas : hint_range(0.0, 0.05) = 0.006;
uniform float brillo_estrellas = 1.4;
uniform vec3 color_luna : source_color = vec3(0.95, 0.92, 0.85);
uniform float tamano_luna = 0.035;
uniform float brillo_luna = 3.0;

float azar(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 c = mix(color_horizonte, color_cenit, smoothstep(-0.02, 0.5, d.y));
	if (d.y < 0.0) {
		c = mix(color_horizonte, color_suelo, smoothstep(0.0, 0.12, -d.y));
	}

	if (d.y > 0.02 && !AT_CUBEMAP_PASS) {
		vec3 celda = floor(d * 260.0);
		float h = azar(celda);
		if (h > 1.0 - densidad_estrellas) {
			float titileo = 0.6 + 0.4 * sin(TIME * (2.0 + h * 5.0) + h * 100.0);
			c += vec3(0.85, 0.9, 1.0) * brillo_estrellas * titileo * smoothstep(0.02, 0.25, d.y);
		}
	}

	if (LIGHT0_ENABLED) {
		float m = dot(d, LIGHT0_DIRECTION);
		float halo = pow(max(m, 0.0), 300.0) * 0.6 + pow(max(m, 0.0), 30.0) * 0.08;
		c += color_luna * halo;
		if (m > cos(tamano_luna)) {
			// Manchas simples en la luna.
			float manchas = azar(floor(d * 900.0)) * 0.25;
			c = color_luna * brillo_luna * (1.0 - manchas);
		}
	}

	COLOR = c;
}
