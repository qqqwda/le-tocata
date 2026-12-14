// Cielo de Santiago: degradado con smog, resplandor naranja de la ciudad en el horizonte,
// la cordillera recortada (pixelada, estilo PS1) detrás de las casas de enfrente (-Z),
// pocas estrellas y la luna o el sol (LIGHT0, la primera DirectionalLight3D visible).
// El mismo shader sirve de noche y al atardecer cambiando los colores (arrebol en las cumbres).
shader_type sky;

group_uniforms Cielo;
uniform vec3 color_cenit : source_color = vec3(0.02, 0.018, 0.05);
uniform vec3 color_horizonte : source_color = vec3(0.16, 0.07, 0.14);
uniform vec3 color_suelo : source_color = vec3(0.01, 0.008, 0.012);
// Contaminación lumínica (sodio) pegada al horizonte.
uniform vec3 color_ciudad : source_color = vec3(0.34, 0.15, 0.1);
uniform float altura_ciudad = 10.0;

group_uniforms Cordillera;
uniform vec3 color_cerro : source_color = vec3(0.035, 0.03, 0.07);
uniform vec3 color_cerro_lejano : source_color = vec3(0.07, 0.055, 0.11);
uniform vec3 color_nieve : source_color = vec3(0.22, 0.22, 0.32);
uniform float altura_cordillera = 1.35;
// Sobre esta altura (antes de escalar) las cumbres tienen nieve.
uniform float linea_nieve = 0.15;
uniform float pasos_silueta = 160.0; // escalones de la silueta (más bajo = más pixelado)

group_uniforms Astros;
uniform float densidad_estrellas : hint_range(0.0, 0.05) = 0.0018;
uniform float brillo_estrellas = 0.8;
uniform vec3 color_luna : source_color = vec3(0.95, 0.9, 0.8);
uniform float tamano_luna = 0.035;
uniform float brillo_luna = 2.4;
uniform float halo_luna = 0.6;

float azar(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float azar1(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

float ruido1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(azar1(i), azar1(i + 1.0), f);
}

// Perfil de la cordillera según el azimut (0 = mirando a -Z).
float cumbres(float a) {
	float h = 0.075;
	h += 0.055 * ruido1(a * 2.2 + 3.0);
	h += 0.04 * (1.0 - abs(ruido1(a * 6.0 + 11.0) * 2.0 - 1.0));
	h += 0.018 * ruido1(a * 19.0);
	h += 0.006 * ruido1(a * 55.0);
	return h;
}

float precordillera(float a) {
	return 0.035 + 0.025 * ruido1(a * 4.0 + 40.0) + 0.008 * ruido1(a * 23.0);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 c = mix(color_horizonte, color_cenit, smoothstep(-0.02, 0.55, d.y));
	c += color_ciudad * exp(-max(d.y, 0.0) * altura_ciudad);

	if (d.y > 0.015 && !AT_CUBEMAP_PASS) {
		vec3 celda = floor(d * 260.0);
		float h = azar(celda);
		if (h > 1.0 - densidad_estrellas) {
			float titileo = 0.6 + 0.4 * sin(TIME * (2.0 + h * 5.0) + h * 100.0);
			c += vec3(0.85, 0.9, 1.0) * brillo_estrellas * titileo * smoothstep(0.05, 0.3, d.y);
		}
	}

	if (LIGHT0_ENABLED) {
		float m = dot(d, LIGHT0_DIRECTION);
		float halo = pow(max(m, 0.0), 300.0) * 0.6 + pow(max(m, 0.0), 24.0) * 0.12;
		c += color_luna * halo * halo_luna;
		if (m > cos(tamano_luna)) {
			float manchas = azar(floor(d * 900.0)) * 0.25;
			c = color_luna * brillo_luna * (1.0 - manchas);
		}
	}

	// Cordillera: solo hacia -Z (se desvanece hacia los costados).
	vec2 horiz = normalize(d.xz + vec2(0.0001));
	float frente = smoothstep(-0.35, 0.45, -horiz.y);
	float az = atan(horiz.x, -horiz.y);
	float azp = floor(az * pasos_silueta) / pasos_silueta;
	float alto_lejano = cumbres(azp) * frente * altura_cordillera;
	float alto_cerca = precordillera(azp) * frente * altura_cordillera;
	if (d.y > -0.01 && d.y < alto_lejano) {
		float t = clamp(d.y / max(alto_lejano, 0.001), 0.0, 1.0);
		vec3 cerro = mix(color_cerro_lejano * 0.75, color_cerro_lejano, t);
		// Nieve en las cumbres altas.
		float nieve = (linea_nieve + 0.012 * (ruido1(azp * 90.0) - 0.5)) * altura_cordillera * frente;
		if (d.y > nieve) {
			cerro = color_nieve;
		}
		c = mix(c, cerro, 0.92);
	}
	if (d.y > -0.01 && d.y < alto_cerca) {
		c = color_cerro;
	}

	if (d.y < -0.01) {
		c = mix(color_cerro, color_suelo, smoothstep(-0.01, 0.12, -d.y));
	}
	COLOR = c;
}
