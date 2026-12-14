// Papel PSX (flyers, afiches): vertex snapping, mapeo afín y bordes recortados por alfa.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D textura : source_color, filter_nearest, repeat_disable;
uniform vec4 color_base : source_color = vec4(1.0);
// Cuánto se ha destenido el papel con el sol y la lluvia.
uniform float destenido : hint_range(0.0, 1.0) = 0.0;
uniform float resolucion_snap : hint_range(16.0, 480.0) = 90.0;
// Apagado: una calcomanía que tiembla distinto que el piso de abajo se ve "pelear" con él.
uniform bool usar_vertex_snap = false;
uniform bool usar_mapeo_afin = false;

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
	vec2 uv = UV;
	if (usar_mapeo_afin && uv_afin.z > 0.0) {
		uv = uv_afin.xy / uv_afin.z;
	}
	vec4 t = texture(textura, uv);
	vec3 c = t.rgb * color_base.rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(luma) * vec3(1.0, 0.97, 0.88) + 0.12, destenido);
	ALBEDO = c;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
