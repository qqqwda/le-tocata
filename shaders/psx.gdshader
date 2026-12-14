// Shader PSX reutilizable: vertex snapping, mapeo afín de texturas, color por parámetro,
// suciedad triplanar en coordenadas de mundo y líneas de tablas procedurales.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

group_uniforms Color;
uniform vec4 color_base : source_color = vec4(1.0);
uniform sampler2D textura : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform vec2 escala_uv = vec2(1.0, 1.0);

group_uniforms Textura_Mundo;
// Textura pixel art proyectada por el eje dominante de la normal (sin depender de UVs):
// así cualquier caja queda texturizada con el tamaño real (ladrillo, estuco, teja...).
uniform bool usar_tri = false;
uniform sampler2D textura_tri : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform vec2 escala_tri = vec2(1.0, 1.0); // repeticiones por metro (horizontal, vertical)
uniform vec2 desfase_tri = vec2(0.0, 0.0);
// Rota 90° el mapeo en superficies horizontales (para que las tejas sigan la pendiente).
uniform bool girar_tri_suelo = false;

group_uniforms Suciedad;
// Textura de ruido proyectada en espacio de mundo (no depende de las UV de los CSG).
uniform sampler2D textura_mundo : filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform float escala_mundo = 0.5; // repeticiones por metro
uniform float intensidad_mundo : hint_range(0.0, 1.0) = 0.0;
// Suciedad extra cerca del suelo (manchas de humedad / barro en la base de los muros).
uniform float suciedad_base : hint_range(0.0, 1.0) = 0.0;
uniform float altura_suciedad = 0.6;

group_uniforms Tablas;
// x: líneas horizontales por metro (revestimiento), y: líneas verticales por metro (cercos).
uniform vec2 tablas = vec2(0.0, 0.0);
uniform float oscuridad_tablas : hint_range(0.0, 1.0) = 0.35;

group_uniforms Emision;
uniform vec4 color_emision : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float energia_emision : hint_range(0.0, 16.0) = 0.0;
// Emite el propio albedo (ventanas iluminadas, letreros con luz, faros).
uniform float emision_textura : hint_range(0.0, 16.0) = 0.0;

group_uniforms PSX;
// Líneas de la grilla de snapping en vertical (120 = un píxel a 240p).
// Más bajo = más temblor de vértices.
uniform float resolucion_snap : hint_range(16.0, 480.0) = 90.0;
// Apagados por defecto: en el mundo (pisos, muros) el temblor de vértices y el mapeo afín hacen
// que el piso cambie de forma y que las sombras se arrastren al caminar. Solo las personas los usan.
uniform bool usar_vertex_snap = false;
uniform bool usar_mapeo_afin = false;

// UV * w y w: al dividir en el fragment se anula la corrección de perspectiva (mapeo afín).
varying vec3 uv_afin;
varying vec3 pos_mundo;
varying vec3 normal_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	// PROJECTION_MATRIX[3][3] == 1 en proyección ortográfica (pasada de sombra de la luz
	// direccional): ahí no se snapea, o las sombras tiemblan al mover la cámara.
	if (usar_vertex_snap && clip.w > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) {
		vec2 grilla = vec2(resolucion_snap * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, resolucion_snap);
		vec3 ndc = clip.xyz / clip.w;
		ndc.xy = round(ndc.xy * grilla) / grilla;
		clip.xyz = ndc * clip.w;
	}
	POSITION = clip;
	UV = UV * escala_uv;
	uv_afin = vec3(UV * clip.w, clip.w);
}

float muestra_triplanar(vec3 p, vec3 n) {
	vec3 w = abs(n);
	w /= max(w.x + w.y + w.z, 0.0001);
	return texture(textura_mundo, p.zy).r * w.x
		+ texture(textura_mundo, p.xz).r * w.y
		+ texture(textura_mundo, p.xy).r * w.z;
}

void fragment() {
	vec2 uv = UV;
	if (usar_mapeo_afin && uv_afin.z > 0.0) {
		uv = uv_afin.xy / uv_afin.z;
	}
	vec3 albedo = color_base.rgb * texture(textura, uv).rgb;
	vec3 n = normalize(normal_mundo);
	if (usar_tri) {
		vec3 an = abs(n);
		vec2 uvt;
		if (an.y > an.x && an.y > an.z) {
			uvt = girar_tri_suelo ? pos_mundo.zx : pos_mundo.xz;
			uvt *= escala_tri.xx;
		} else if (an.x > an.z) {
			uvt = vec2(pos_mundo.z * sign(n.x), -pos_mundo.y) * escala_tri;
		} else {
			uvt = vec2(-pos_mundo.x * sign(n.z), -pos_mundo.y) * escala_tri;
		}
		albedo *= texture(textura_tri, uvt + desfase_tri).rgb;
	}
	float vertical = 1.0 - abs(n.y);

	if (intensidad_mundo > 0.0) {
		float ruido = muestra_triplanar(pos_mundo * escala_mundo, n);
		albedo *= mix(1.0, ruido, intensidad_mundo);
	}
	if (suciedad_base > 0.0) {
		float ruido_base = muestra_triplanar(pos_mundo * escala_mundo * 2.3, n);
		float zona = 1.0 - smoothstep(0.0, altura_suciedad, pos_mundo.y + ruido_base * 0.4);
		albedo *= 1.0 - suciedad_base * zona * vertical;
	}
	if (tablas.x > 0.0) {
		float linea = step(0.9, fract(pos_mundo.y * tablas.x));
		albedo *= 1.0 - oscuridad_tablas * linea * vertical;
	}
	if (tablas.y > 0.0) {
		float coord = abs(n.x) > abs(n.z) ? pos_mundo.z : pos_mundo.x;
		float linea = step(0.88, fract(coord * tablas.y));
		albedo *= 1.0 - oscuridad_tablas * linea * vertical;
	}

	ALBEDO = albedo;
	EMISSION = color_emision.rgb * energia_emision + albedo * emision_textura;
}
