// Cabezas de las personas: una textura envuelta (cara al frente, cuero cabelludo atrás) que se
// tiñe con el color de piel y de pelo. Ver tools/texturas_personas.py para la codificación:
//   alfa 1       -> piel (rgb = multiplicador gris ~0.62)
//   alfa 0.25..1 -> mezcla pelo -> piel (cejas, barba)
//   alfa 0       -> color crudo (ojos, dientes, lentes)
// Mismo vertex snapping y mapeo afín que psx.gdshader.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D textura : source_color, filter_nearest, repeat_enable;
uniform vec4 color_piel : source_color = vec4(0.78, 0.6, 0.47, 1.0);
uniform vec4 color_pelo : source_color = vec4(0.08, 0.06, 0.05, 1.0);
uniform float resolucion_snap = 180.0;
uniform bool usar_vertex_snap = true;

varying vec3 uv_afin;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (usar_vertex_snap && clip.w > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) {
		vec2 grilla = vec2(resolucion_snap * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, resolucion_snap);
		vec3 ndc = clip.xyz / clip.w;
		ndc.xy = round(ndc.xy * grilla) / grilla;
		clip.xyz = ndc * clip.w;
	}
	POSITION = clip;
	uv_afin = vec3(UV * clip.w, clip.w);
}

void fragment() {
	vec2 uv = uv_afin.z > 0.0 ? uv_afin.xy / uv_afin.z : UV;
	vec4 t = texture(textura, uv);
	vec3 c;
	if (t.a < 0.12) {
		c = t.rgb;
	} else {
		float k = clamp((t.a - 0.25) / 0.75, 0.0, 1.0);
		c = mix(color_pelo.rgb, color_piel.rgb, k) * t.rgb * 1.6;
	}
	ALBEDO = c;
}
