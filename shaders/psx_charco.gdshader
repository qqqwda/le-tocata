// Charco de agua en el suelo (Noche 2: la gente entra mojada). Calcomanía como psx_mancha:
// el borde se recorta con dither 4x4 en espacio de textura (pegado al suelo, no se "arrastra").
// Oscuro y brillante: el brillo es falso (fresnel en la emisión), casi sin especular: los focos
// del patio le dejaban una mancha magenta encima. La forma es irregular y
// crece con `tam` (0 = nada, 1 = charco completo); cada charco tiene su `semilla`.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, shadows_disabled, ambient_light_disabled;

instance uniform float tam : hint_range(0.0, 1.0) = 1.0;
instance uniform float semilla = 0.0;
uniform vec4 color_agua : source_color = vec4(0.05, 0.06, 0.07, 1.0);
uniform vec4 color_borde : source_color = vec4(0.12, 0.1, 0.08, 1.0);
// Brillo falso de "agua" al mirar de lado (sin sonda de reflejos adentro de la casa: el cielo
// se reflejaba morado).
uniform vec4 color_reflejo : source_color = vec4(0.42, 0.45, 0.5, 1.0);
uniform float reflejo = 0.5;
// Pixeles de la "textura" virtual del dither (el charco mide 1 m y la casa usa 64 px por metro).
uniform float pixeles = 64.0;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

float borde(vec2 p) {
	// Radio irregular según el ángulo: tres ondas con fase por charco.
	float a = atan(p.y, p.x);
	float s = semilla * 6.283;
	return 0.78 + sin(a * 2.0 + s) * 0.1 + sin(a * 3.0 + s * 1.7) * 0.07 + sin(a * 5.0 + s * 2.3) * 0.04;
}

void fragment() {
	// UV cuantizado a la grilla de pixeles: el contorno queda escalonado, como textura PS1.
	vec2 uvp = (floor(UV * pixeles) + 0.5) / pixeles;
	vec2 p = (uvp - 0.5) * 2.0;
	float r = length(p) / max(borde(p) * tam, 0.001);
	ivec2 q = ivec2(floor(UV * pixeles)) % 4;
	float umbral = (BAYER[q.y * 4 + q.x] + 0.5) / 16.0;
	// Adentro (r < 0.8) es agua; entre 0.8 y 1.0 se deshace con el dither.
	float cobertura = 1.0 - smoothstep(0.8, 1.0, r);
	if (tam <= 0.001 || cobertura < umbral) {
		discard;
	}
	// El borde mojado es más café (tierra que trae la gente en los zapatos).
	float orilla = smoothstep(0.55, 0.95, r);
	ALBEDO = mix(color_agua.rgb, color_borde.rgb, orilla);
	ROUGHNESS = 0.5;
	METALLIC = 0.0;
	SPECULAR = 0.08;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = color_reflejo.rgb * (0.08 + fres * reflejo) * (1.0 - orilla);
}
