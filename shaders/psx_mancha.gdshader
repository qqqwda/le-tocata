// Calcomanía PSX (manchas de aceite, humedad, hojarasca, sombras falsas): la transparencia se
// hace con dither ordenado 4x4 en vez de mezcla, como en PS1. Sin problemas de orden.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled, shadows_disabled;

uniform sampler2D textura : source_color, filter_nearest, repeat_disable;
uniform vec4 color_base : source_color = vec4(1.0);
uniform float opacidad : hint_range(0.0, 1.0) = 1.0;
uniform float resolucion_snap : hint_range(16.0, 480.0) = 90.0;
// Apagado: una calcomanía que tiembla distinto que el piso de abajo se ve "pelear" con él.
uniform bool usar_vertex_snap = false;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (usar_vertex_snap && clip.w > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) {
		vec2 grilla = vec2(resolucion_snap * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, resolucion_snap);
		vec3 ndc = clip.xyz / clip.w;
		ndc.xy = round(ndc.xy * grilla) / grilla;
		clip.xyz = ndc * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	vec4 t = texture(textura, UV);
	// Patrón en espacio de textura (pegado al suelo): en espacio de pantalla se "arrastra" al caminar.
	ivec2 p = ivec2(floor(UV * vec2(textureSize(textura, 0)))) % 4;
	float umbral = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0;
	if (t.a * opacidad < umbral) {
		discard;
	}
	ALBEDO = t.rgb * color_base.rgb;
}
