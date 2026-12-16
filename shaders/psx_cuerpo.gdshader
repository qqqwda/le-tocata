// Cuerpo de las personas hechas en Blender (modelos/personas/*.glb): una sola superficie, con la
// zona (torso, brazo, pierna... ver ZONAS en tools/personas_blender.py) en la segunda UV:
// u = (zona + 0.5) / 16. Cada zona tiene su color y una de 4 telas (-1 = sin tela, piel).
// Color x tela que se repite x la sombra horneada en Blender (oclusión, en la primera UV).
// Tiembla como psx_persona.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

const int ZONAS = 11;
uniform vec4 color_zona[ZONAS] : source_color;
uniform int tela_zona[ZONAS];
uniform sampler2D tela_0 : source_color, filter_nearest_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D tela_1 : source_color, filter_nearest_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D tela_2 : source_color, filter_nearest_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D tela_3 : source_color, filter_nearest_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float escala_tela = 8.0;
uniform sampler2D sombra : filter_linear, hint_default_white;
uniform float fuerza_sombra : hint_range(0.0, 1.5) = 1.0;
uniform float resolucion_snap = 180.0;
uniform bool usar_vertex_snap = true;

varying vec3 uv_afin;
varying flat int zona;

void vertex() {
	zona = clamp(int(UV2.x * 16.0), 0, ZONAS - 1);
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (usar_vertex_snap && !IN_SHADOW_PASS && clip.w > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) {
		vec2 grilla = vec2(resolucion_snap * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, resolucion_snap);
		vec3 ndc = clip.xyz / clip.w;
		ndc.xy = round(ndc.xy * grilla) / grilla;
		clip.xyz = ndc * clip.w;
	}
	POSITION = clip;
	uv_afin = vec3(UV * clip.w, clip.w);
}

void fragment() {
	vec2 uv = (uv_afin.z > 0.0 ? uv_afin.xy / uv_afin.z : UV) * escala_tela;
	int t = tela_zona[zona];
	vec3 tela = vec3(1.0);
	if (t == 0) {
		tela = texture(tela_0, uv).rgb;
	} else if (t == 1) {
		tela = texture(tela_1, uv).rgb;
	} else if (t == 2) {
		tela = texture(tela_2, uv).rgb;
	} else if (t == 3) {
		tela = texture(tela_3, uv).rgb;
	}
	float s = mix(1.0, texture(sombra, UV).r, fuerza_sombra);
	ALBEDO = color_zona[zona].rgb * tela * s;
}
