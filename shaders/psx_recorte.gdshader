// Recorte PSX: rejas, mallas, protecciones de ventana, rayados. Alfa recortado (sin orden de
// transparencias), doble cara y vertex snapping. Dos modos de mapeo:
//  - mundo: la textura se proyecta sobre planos verticales con tamaño real (rejas largas
//    de cualquier ancho con una sola caja/quad). `tope` es la altura (y de mundo) del borde
//    superior de la textura.
//  - uv: usa las UV del quad (protecciones de ventana, puertas de reja, rayados).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D textura : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 color_base : source_color = vec4(1.0);
uniform bool mapeo_mundo = true;
uniform vec2 escala = vec2(1.0, 0.5556); // repeticiones por metro (1 m x 1.8 m)
uniform float tope = 1.8;
uniform bool repetir_v = false;
uniform float emision_textura : hint_range(0.0, 8.0) = 0.0;
uniform float resolucion_snap : hint_range(16.0, 480.0) = 90.0;
// Apagado: una calcomanía que tiembla distinto que el piso de abajo se ve "pelear" con él.
uniform bool usar_vertex_snap = false;

varying vec3 pos_mundo;
varying vec3 normal_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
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
	vec2 uv = UV;
	if (mapeo_mundo) {
		vec3 an = abs(normal_mundo);
		float h = an.x > an.z ? pos_mundo.z : pos_mundo.x;
		uv = vec2(h * escala.x, (tope - pos_mundo.y) * escala.y);
		if (!repetir_v) {
			uv.y = clamp(uv.y, 0.001, 0.999);
		}
	}
	vec4 t = texture(textura, uv);
	ALBEDO = t.rgb * color_base.rgb;
	EMISSION = ALBEDO * emision_textura;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
