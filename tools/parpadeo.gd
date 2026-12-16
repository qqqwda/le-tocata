extends SceneTree
## Mide el parpadeo al caminar: mueve la cámara 2 cm por cuadro (como caminar despacio) y
## compara cada cuadro con el anterior. Un piso estable no cambia; el parpadeo (sombras que se
## arrastran, vértices que saltan, dos superficies que pelean) sí.
## Uso: godot --path . --resolution 640x480 -s res://tools/parpadeo.gd -- salida=capturas/parpadeo
##   [atardecer] [noche=2] [solo=giro_patio,casa] [sin=niebla,sombras,sombras_luna,sombras_focos,post,glow]
##   [trampa] [cuadros]
## Imprime "PARPADEO <vista>: media X, peor Y, zona Z -> OK|ALERTA", al final "PARPADEO FIN: todo OK" o
## "ALERTA", y guarda por vista el último cuadro y el mapa de diferencias (blanco = parpadea);
## con `cuadros`, también cada cuadro (<vista>_NN.png). `zona` es la peor zona de 32x32 px: un
## parpadeo chico casi no mueve la media pero sí su zona.
##
## Cómo compara: cada píxel se compara con el punto del cuadro anterior que muestra lo mismo.
## Una segunda cámara (en un SubViewport, mismo mundo) dibuja la profundidad; con ella cada
## píxel se reproyecta al cuadro anterior. Así lo que se mide es lo que cambia en la superficie y
## no el movimiento de la cámara (antes, girar la cabeza en `giro_patio` daba 0,044 solo por el
## giro, y en el living, con los muros a un metro, cualquier paso daba ALERTA). Como el dither
## del post va fijo a la pantalla y las texturas son nearest, se toma el mejor de los 2x2
## píxeles que rodean el punto reproyectado; lo que estaba tapado en el cuadro anterior no cuenta.
## Todo el mundo queda quieto (solo se mueve la cámara).
##
## noche=2: la tocata del living de la Noche 2 (ampolletas de color, charcos, el alargador, y
## después del apagón las velas y la linterna).
## sin=: apaga cosas para buscar la causa de una ALERTA (niebla volumétrica, sombras, post, glow).
## trampa: pone a propósito dos planos que pelean (z-fighting) con la superficie del centro de
## cada vista, para comprobar que la medición sí detecta un parpadeo de verdad: las vistas con
## trampa visible deben dar ALERTA (mira <vista>_cuadro.png: si la tapa algo, no cuenta).

const RECORRIDOS := {
	"patio": [Vector3(-2.0, 1.6, 12.0), Vector3(-1.0, 1.6, 7.0), Vector3(-0.5, 0.3, 2.0)],
	"calle": [Vector3(2.0, 1.6, -11.2), Vector3(8.0, 1.6, -11.2), Vector3(14.0, 0.2, -12.0)],
	"pasillo": [Vector3(4.75, 1.6, -9.0), Vector3(4.75, 1.6, -4.0), Vector3(4.75, 0.3, 2.0)],
	# Girar la cabeza en el patio, bajo las guirnaldas: aquí se notaban las sombras raras.
	"giro_patio": [Vector3(0.5, 1.6, 8.0), Vector3(0.5, 1.6, 8.0), Vector3(-3.0, 0.8, 5.0), Vector3(0.12, 0, 0.0)],
	"casa": [Vector3(0.3, 2.0, -5.6), Vector3(-1.0, 2.0, -6.6), Vector3(-1.6, 1.0, -9.6)],
}
## Noche 2 ("La resaca"): la tocata del living (piso a y = 0,42, ojos a ~2,0). Ampolletas de
## color sobre la tarima, charcos en la entrada y sobre el alargador; con el apagón (quinto
## elemento = true), velas y la linterna en la mano (va pegada a la cámara).
const RECORRIDOS_N2 := {
	"living": [Vector3(0.6, 2.0, -9.0), Vector3(-0.6, 2.0, -7.6), Vector3(-2.0, 0.8, -5.6)],
	"living_charcos": [Vector3(0.6, 2.0, -6.6), Vector3(0.0, 2.0, -8.4), Vector3(-0.3, 0.42, -9.0)],
	"giro_living": [Vector3(-0.6, 2.0, -8.2), Vector3(-0.6, 2.0, -8.2), Vector3(-3.0, 1.0, -5.8), Vector3(0.12, 0, 0.0)],
	"pasillo_cable": [Vector3(-0.5, 2.0, -2.2), Vector3(-0.5, 2.0, -4.6), Vector3(-0.3, 0.42, -6.0)],
	"apagon_living": [Vector3(0.6, 2.0, -9.0), Vector3(-0.6, 2.0, -7.6), Vector3(-2.0, 0.8, -5.6), Vector3.ZERO, true],
	"apagon_giro": [Vector3(-0.6, 2.0, -8.2), Vector3(-0.6, 2.0, -8.2), Vector3(-3.0, 1.0, -5.8), Vector3(0.12, 0, 0.0), true],
	"apagon_pasillo": [Vector3(-0.5, 2.0, -2.2), Vector3(-0.5, 2.0, -4.6), Vector3(-0.3, 0.42, -6.0), Vector3.ZERO, true],
}
const CUADROS := 40
## Umbrales de la diferencia reproyectada (0..1): media de toda la pantalla y peor zona de
## 32x32 px. Medidos con las dos noches: sin nada raro, media 0,002-0,005 y zona 0,006-0,034;
## con `trampa` (z-fighting a la vista), zona 0,05-0,29.
const UMBRAL := 0.008
const UMBRAL_ZONA := 0.045
## Capa de render de la pantalla de profundidad: solo la ve la cámara de profundidad.
const CAPA_PROF := 20
## La profundidad se guarda en 16 bits (R alto, G bajo) hasta PROF_MAX metros.
const PROF_MAX := 64.0
const SHADER_PROF := """
shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, cull_disabled, shadows_disabled;
uniform sampler2D prof : hint_depth_texture, filter_nearest;
uniform float maximo = 64.0;
vec3 a_lineal(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	float d = texture(prof, SCREEN_UV).x;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float z = clamp(-v.z / v.w, 0.0, maximo) / maximo * 65535.0;
	float alto = floor(z / 256.0);
	float bajo = floor(z - alto * 256.0);
	// La salida pasa de lineal a sRGB: se deshace antes para que lleguen los bytes exactos.
	ALBEDO = a_lineal(vec3(alto, bajo, 0.0) / 255.0);
	ALPHA = 1.0;
}
"""

var _cam: Camera3D
var _cam_prof: Camera3D
var _vp_prof: SubViewport
var _guardar_cuadros := false


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var salida := ""
	var hora := 1
	var noche := 1
	var solo := PackedStringArray()
	var sin := PackedStringArray()
	var trampa := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
		elif arg.begins_with("noche="):
			noche = int(arg.substr(6))
		elif arg.begins_with("solo="):
			solo = arg.substr(5).split(",", false)
		elif arg.begins_with("sin="):
			sin = arg.substr(4).split(",", false)
		elif arg == "atardecer":
			hora = 0
		elif arg == "trampa":
			trampa = true
		elif arg == "cuadros":
			_guardar_cuadros = true
	if salida == "":
		salida = "capturas/parpadeo" if noche == 1 else "capturas/parpadeo_n2"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))

	var main: Node
	var juego: Node
	var recorridos: Dictionary = RECORRIDOS
	if noche == 2:
		recorridos = RECORRIDOS_N2
		var cfg := root.get_node("Config")
		cfg.pendiente = {"punto": "n2_tocata", "noche": 2, "atajo": true, "alargador_nuevo": true,
			"cuaderno": true, "vecina_amiga": true, "rata_trato": 1, "tomadas": 0}
		cfg.abrir_juego(self)
		await create_timer(5.0).timeout
		main = current_scene
		juego = main.get_node("Juego")
		await _preparar_n2(main, juego)
	else:
		main = load("res://main.tscn").instantiate()
		juego = main.get_node_or_null("Juego")
		if juego:
			main.remove_child(juego)
			juego.free()
			juego = null
		root.add_child(main)
		main.get_node("Ambiente").hora = hora
	var post_rect := main.get_node("Ambiente/Post_Proceso/Filtro") as ColorRect
	var post := post_rect.material as ShaderMaterial
	post.set_shader_parameter("grano", 0.0)
	# Todo queda quieto y solo se mueve la cámara: cada cuadro de la medición tarda casi medio
	# segundo (el script compara píxel a píxel), así que lo que se mueve solo (árboles con viento,
	# quiltros, la micro, luces que tiemblan) salta entre cuadros y sus sombras parecían
	# parpadeo (la sombra del farol sobre la vereda en `calle`). Lo que se mueve no es parpadeo.
	main.process_mode = Node.PROCESS_MODE_DISABLED
	_diagnostico(main, sin, post_rect)
	_cam = Camera3D.new()
	_cam.fov = 75.0
	_cam.near = 0.05
	_cam.set_cull_mask_value(CAPA_PROF, false)
	main.add_child(_cam)
	_cam.make_current()
	_preparar_profundidad(main)
	var hubo_alerta := false
	var apagon_hecho := false
	for nombre in recorridos:
		if not solo.is_empty() and not nombre in solo:
			continue
		var r: Array = recorridos[nombre]
		if r.size() > 4 and r[4] and not apagon_hecho:
			_apagon_n2(juego)
			apagon_hecho = true
		var plano: Node3D = _trampa(main, r) if trampa else null
		var alerta: float = await _medir(nombre, r, salida)
		hubo_alerta = hubo_alerta or alerta > 0.0
		if plano:
			plano.queue_free()
	print("PARPADEO FIN: ", "ALERTA" if hubo_alerta else "todo OK")
	quit()


## Deja la Noche 2 quieta en la tocata llena: la gente congelada en su pose (si bailan, cada
## cuadro cambia y no se mide nada), las ampolletas del living prendidas, dos charcos en la
## entrada y uno sobre el alargador, y sin lluvia (las gotas se mueven solas).
func _preparar_n2(main: Node, juego: Node) -> void:
	juego.fase = juego.Fase.TOCATA
	juego._aplicar_luces(true, true)
	juego._nuevo_charco(false)
	juego._nuevo_charco(false)
	juego._nuevo_charco(true)
	for c in juego.charcos:
		c["nodo"].tam = 1.0
	juego._llover(false)
	for _i in 10:
		await process_frame
	juego.process_mode = Node.PROCESS_MODE_DISABLED
	for n in main.find_children("*", "Node3D", true, false):
		if n.has_signal("llego"):  # las personas (asistente.gd)
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for n in main.find_children("*", "CanvasLayer", true, false):
		if n.name != "Post_Proceso":
			(n as CanvasLayer).visible = false


## El apagón de la Noche 2: se corta la luz, se prenden las velas y Nico lleva la linterna
## (en la cámara de la medición, como la llevaría el jugador).
func _apagon_n2(juego: Node) -> void:
	juego.apagon = true
	juego.luz = false
	juego._aplicar_luces(false, false)
	juego._apagar_barrio(true)
	juego._encender_velas()
	juego._dar_linterna(true)
	var linterna: Node3D = juego._linterna
	if linterna:
		linterna.reparent(_cam, false)
		linterna.position = Vector3(0.15, -0.15, 0)


## La cámara de profundidad: mismo mundo y misma lente, sin niebla ni glow ni tonemap, con una
## pantalla completa (capa CAPA_PROF) que escribe la distancia de cada píxel.
func _preparar_profundidad(main: Node) -> void:
	_vp_prof = SubViewport.new()
	_vp_prof.size = root.get_texture().get_size()
	_vp_prof.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_prof.msaa_3d = Viewport.MSAA_DISABLED
	_vp_prof.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_vp_prof.use_taa = false
	# Sin atlas de sombras propio: compartir las luces con otro atlas hacía que las sombras de los
	# focos de la cámara principal se dibujaran mal (cambiaban de forma cada cuadro).
	_vp_prof.positional_shadow_atlas_size = 0
	main.add_child(_vp_prof)
	_cam_prof = Camera3D.new()
	_cam_prof.fov = _cam.fov
	_cam_prof.near = _cam.near
	_cam_prof.far = _cam.far
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	_cam_prof.environment = env
	_vp_prof.add_child(_cam_prof)
	_cam_prof.make_current()
	var pantalla := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	pantalla.mesh = q
	pantalla.extra_cull_margin = 16384.0
	pantalla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pantalla.layers = 1 << (CAPA_PROF - 1)
	var sh := Shader.new()
	sh.code = SHADER_PROF
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("maximo", PROF_MAX)
	pantalla.material_override = mat
	_cam_prof.add_child(pantalla)
	pantalla.position = Vector3(0, 0, -1.0)


## Dos planos de colores justo sobre la superficie que toca el centro de la vista al empezar
## (misma altura, girados entre sí): pelean (z-fighting) con ella y entre ellos. Si el centro no
## toca nada sólido, esa vista va sin trampa.
func _trampa(main: Node, r: Array) -> Node3D:
	var desde: Vector3 = r[0]
	var mirar: Vector3 = r[2]
	var espacio := (main as Node3D).get_world_3d().direct_space_state
	# Solo la capa 1 (lo sólido): los interactuables (capa 2) son cajas invisibles más grandes.
	var q := PhysicsRayQueryParameters3D.create(desde, desde + (mirar - desde).normalized() * 30.0, 1)
	var choque := espacio.intersect_ray(q)
	if choque.is_empty():
		print("TRAMPA: la vista no toca nada sólido; va sin trampa")
		return null
	var punto: Vector3 = choque.position
	var normal: Vector3 = choque.normal
	var lado := clampf(desde.distance_to(punto) * 0.35, 0.8, 3.0)
	print("TRAMPA en %s (sobre %s)" % [punto, choque.collider.name])
	var raiz := Node3D.new()
	main.add_child(raiz)
	# El PlaneMesh mira a +Y: la raíz se acuesta sobre la superficie (+Y = normal).
	var eje := Vector3.FORWARD if absf(normal.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := normal.cross(eje).normalized()
	raiz.global_transform = Transform3D(Basis(x, normal, x.cross(normal).normalized()), punto)
	for k in 2:
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(lado, lado)
		pm.subdivide_width = 7 * k
		pm.subdivide_depth = 5 * k
		m.mesh = pm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = [Color(1.0, 0.1, 0.6), Color(0.1, 1.0, 0.3)][k]
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = mat
		m.rotation.y = 0.7 * k
		raiz.add_child(m)
	return raiz


## Apaga partes del render para encontrar qué parpadea (sin=niebla,sombras,post,glow).
func _diagnostico(main: Node, sin: PackedStringArray, post_rect: ColorRect) -> void:
	if sin.is_empty():
		return
	print("PARPADEO diagnóstico sin: ", ", ".join(sin))
	var env: Environment = (main.get_node("Ambiente/Entorno_Mundo") as WorldEnvironment).environment
	if "niebla" in sin:
		env.volumetric_fog_enabled = false
	# sombras: todas; sombras_luna: solo las de la luna o el sol; sombras_focos: las demás.
	for l in main.find_children("*", "Light3D", true, false):
		var dir := l is DirectionalLight3D
		if "sombras" in sin or ("sombras_luna" in sin and dir) or ("sombras_focos" in sin and not dir):
			(l as Light3D).shadow_enabled = false
	if "post" in sin:
		post_rect.visible = false
	if "glow" in sin:
		env.glow_enabled = false


func _medir(nombre: String, r: Array, salida: String) -> float:
	var desde: Vector3 = r[0]
	var hasta: Vector3 = r[1]
	var mirar: Vector3 = r[2]
	var paso := (hasta - desde).normalized() * 0.02
	var giro: Vector3 = r[3] if r.size() > 3 else Vector3.ZERO
	_mover(desde, mirar)
	for i in 30:
		await process_frame
	var anterior: Image = null
	var prof_anterior := PackedFloat32Array()
	var t_anterior := Transform3D()
	var suma := PackedFloat32Array()
	var w := 0
	var h := 0
	var medias: Array[float] = []
	for f in CUADROS:
		_mover(desde + paso * f, mirar + paso * f + giro * f)
		await process_frame
		await process_frame
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var prof := _profundidad()
		if _guardar_cuadros:
			img.save_png(ProjectSettings.globalize_path("res://%s/%s_%02d.png" % [salida, nombre, f]))
		var t := _cam.global_transform
		if anterior:
			if suma.is_empty():
				w = img.get_width()
				h = img.get_height()
				suma.resize(w * h)
			medias.append(_diferencia(img, anterior, prof, prof_anterior, t, t_anterior, suma, w, h))
		anterior = img
		prof_anterior = prof
		t_anterior = t
	medias.sort()
	var media := 0.0
	for m in medias:
		media += m
	media /= medias.size()
	var zona := _peor_zona(suma, w, h)
	# Si una vista pasa un umbral, algo volvió a pelear con el piso o a temblar.
	var mal := media >= UMBRAL or zona >= UMBRAL_ZONA
	var estado := "ALERTA (revisa z-fighting, snapping o sombras)" if mal else "OK"
	print("PARPADEO %s: media %.4f, peor %.4f, zona %.4f -> %s" % [nombre, media, medias[medias.size() - 1], zona, estado])
	# Mapa de diferencias acumuladas (blanco = mucho cambio entre cuadros).
	var mapa := Image.create(w, h, false, Image.FORMAT_L8)
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var v := clampf(suma[y * w + x] / CUADROS * 12.0, 0.0, 1.0)
			for dy in 2:
				for dx in 2:
					mapa.set_pixel(x + dx, y + dy, Color(v, v, v))
	mapa.save_png(ProjectSettings.globalize_path("res://%s/%s_diferencia.png" % [salida, nombre]))
	anterior.save_png(ProjectSettings.globalize_path("res://%s/%s_cuadro.png" % [salida, nombre]))
	return 1.0 if mal else 0.0


## La zona de 32x32 píxeles que más cambió en promedio: un parpadeo chico (una calcomanía que
## pelea con el piso) casi no mueve la media de toda la pantalla, pero sí su zona.
func _peor_zona(suma: PackedFloat32Array, w: int, h: int) -> float:
	var peor := 0.0
	for by in range(0, h - 31, 16):
		for bx in range(0, w - 31, 16):
			var t := 0.0
			for y in range(by, by + 32, 2):
				for x in range(bx, bx + 32, 2):
					t += suma[y * w + x]
			peor = maxf(peor, t / 256.0 / (CUADROS - 1))
	return peor


func _mover(desde: Vector3, hacia: Vector3) -> void:
	_cam.look_at_from_position(desde, hacia)
	_cam_prof.global_transform = _cam.global_transform


## Distancia (metros, a lo largo de -Z de la cámara) de cada píxel del cuadro.
func _profundidad() -> PackedFloat32Array:
	var img := _vp_prof.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var datos := img.get_data()
	var n := img.get_width() * img.get_height()
	var z := PackedFloat32Array()
	z.resize(n)
	for i in n:
		z[i] = (datos[i * 3] * 256.0 + datos[i * 3 + 1]) / 65535.0 * PROF_MAX
	return z


## Diferencia media con el cuadro anterior, reproyectada: cada píxel (con su profundidad) se
## lleva al cuadro anterior y se compara con el mejor de los 2x2 píxeles que lo rodean. Lo que
## estaba tapado en el cuadro anterior (la profundidad no calza) no cuenta. Lo más lejano que
## PROF_MAX (el cielo) se trata como dirección pura.
func _diferencia(img: Image, anterior: Image, prof: PackedFloat32Array, prof_ant: PackedFloat32Array,
		t: Transform3D, t_ant: Transform3D, suma: PackedFloat32Array, w: int, h: int) -> float:
	var a := img.get_data()
	var b := anterior.get_data()
	var f := (h * 0.5) / tan(deg_to_rad(_cam.fov) * 0.5)  # fov vertical (keep_height)
	var cx := w * 0.5
	var cy := h * 0.5
	# Del espacio de la cámara actual al de la anterior.
	var rel := t_ant.affine_inverse() * t
	var total := 0.0
	var n := 0
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var i := y * w + x
			var z := prof[i]
			var dir := Vector3((x + 0.5 - cx) / f, -(y + 0.5 - cy) / f, -1.0)
			var p: Vector3
			if z >= PROF_MAX - 0.5:
				p = rel.basis * dir
			else:
				p = rel * (dir * z)
			if p.z >= -0.01:
				continue
			# Posición exacta (en píxeles, con decimales) en el cuadro anterior; se compara con los
			# 2x2 píxeles que la rodean.
			var fx := cx + f * p.x / -p.z - 0.5
			var fy := cy - f * p.y / -p.z - 0.5
			var px := int(floorf(fx))
			var py := int(floorf(fy))
			if px < 0 or py < 0 or px >= w - 1 or py >= h - 1:
				continue
			# Tapado en el cuadro anterior: ahí había algo más cerca.
			var z_ant := prof_ant[int(roundf(fy)) * w + int(roundf(fx))]
			if z < PROF_MAX - 0.5 and absf(z_ant - (-p.z)) > 0.05 + 0.03 * z_ant:
				continue
			var k := i * 3
			var mejor := 1.0
			for dy in 2:
				for dx in 2:
					var j := ((py + dy) * w + px + dx) * 3
					var d := (absf(a[k] - b[j]) + absf(a[k + 1] - b[j + 1]) + absf(a[k + 2] - b[j + 2])) / 765.0
					mejor = minf(mejor, d)
			suma[i] += mejor
			total += mejor
			n += 1
	return total / maxf(n, 1.0)
