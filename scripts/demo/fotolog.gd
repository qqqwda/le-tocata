extends CanvasLayer
## La pantalla del fotolog (Noche 2): Nico prende el computador de su pieza y abre el flog de la
## Cata. Un monitor CRT viejo con un navegador del 2006 (inventado, sin marcas) y la página
## "flog.cl/la_kta_xD": título con brillitos, la foto de la tocata, el texto y las firmas, que
## llegan de a una como con módem. La última es de "patio_de_luz", fechada el 14/07/2001.
##
## Uso (desde el director), con `const Fotolog := preload("res://scripts/demo/fotolog.gd")`:
##     var flog := Fotolog.new()
##     add_child(flog)
##     flog.abrir(foto)          # foto: Texture2D o null (usa foto_respaldo())
##     await flog.cerrado        # al cerrarse se libera solo
##
## Mientras está abierta se come el teclado y el mouse (`_input` + set_input_as_handled), y deja
## al Jugador de la escena con `bloqueado = true` (lo devuelve como estaba al cerrar).
## Rueda, W/S o flechas: bajar y subir. E/Espacio/Esc: cerrar (si todavía carga, apura).

signal cerrado

const UI := preload("res://scripts/menu/estilo_ui.gd")
const Asistente := preload("res://scripts/demo/asistente.gd")

## Tamaño de la foto (el mismo de la foto de la Cata en escenas_tocata.gd).
const TAM_FOTO := Vector2i(320, 240)
## Capa de render del Pato en la foto de respaldo (mundo propio: no choca con las del juego).
const CAPA_PATO := 1 << 1
const DIRECCION := "http://www.flog.cl/la_kta_xD"
const FECHA_FOTO := "15/07/2006"
const TEXTO_FOTO := "tocata en el patio del nico!!! los PICAFLORES no tocaron pero igual la raja jaja... el de atras??? nadie sabe xD"

## Nick, fecha y texto. El color sale de la lista COLORES_NICK.
const FIRMAS := [
	["xX_kami_Xx", "15/07/2006 23:12", "wenaaa kta!!! q buena la tocata, la proxima voi si o si =) besoos"],
	["la_jota_cables", "16/07/2006 02:40", "jajaja salio el nico con cara de sueño xD pasen x el flog de los cables q subimos las del primer set"],
	["b4st14n_xx", "16/07/2006 03:05", "kien es el del fondo wn"],
	["~*pancha_l0ve*~", "16/07/2006 11:31", "aiii q lindaa!! te kiero amiwi <3 flog actualizado pasa x el mio ;)"],
	["feña_jauria", "16/07/2006 13:58", "wn... ese es el pato?? no puede ser. bórrala porfa"],
	["el_kevin_", "16/07/2006 16:20", "yo sali en la ambulancia jajaja pasen x mi flog q tengo la foto del parche"],
	["fran_xx_punk", "16/07/2006 19:47", "el de atras tiene la misma polera de la jauria q usaba el feña antes... q onda"],
	["la_kta_xD", "16/07/2006 22:10", "jaja nose kien es!!! debe ser el flash. no la voi a borrar, quedo bkn"],
]
## La que no debería estar: sin hora, del día que murió el Pato.
const ULTIMA := ["patio_de_luz", "14/07/2001", "gracias x guardarme la entrada"]

const COLORES_NICK := [Color(1.0, 0.45, 0.8), Color(0.45, 0.95, 1.0), Color(1.0, 0.85, 0.3),
	Color(0.75, 0.55, 1.0), Color(0.5, 1.0, 0.55), Color(1.0, 0.6, 0.35)]
const ROSADO := Color(1.0, 0.42, 0.78)
const GRIS_VENTANA := Color(0.78, 0.77, 0.72)

const SHADER_CRT := """
shader_type canvas_item;
// Pantalla de tubo: 32 niveles con dither, líneas de barrido y viñeta. Sin suavizado.
uniform sampler2D pantalla : hint_screen_texture, filter_nearest;
uniform float brillo = 1.0;
const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	float d = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0 - 0.5;
	c = floor(c * 31.0 + 0.5 + d) / 31.0;
	float linea = mod(floor(FRAGCOORD.y), 2.0) < 1.0 ? 0.84 : 1.0;
	vec2 q = UV - 0.5;
	float vin = 1.0 - dot(q, q) * 0.75;
	COLOR = vec4(c * linea * vin * brillo, 1.0);
}
"""

## True cuando ya llegaron todas las firmas (entonces E cierra).
var listo := false

var _abierto := false
var _foto: Texture2D
var _rapidez := 1.0
var _scroll := 0.0
var _auto := false
var _jugador: Node
var _jugador_antes := false
var _firmas_puestas := 0

var _raiz: Control
var _monitor: Panel
var _pantalla: Control
var _crt: ShaderMaterial
var _estado: Label
var _vista: Control
var _pagina: Control
var _fondo_pag: TextureRect
var _lista: VBoxContainer
var _firmas: VBoxContainer
var _marco_foto: Panel
var _recorte_foto: Control
var _img_foto: TextureRect
var _texto_foto: VBoxContainer
var _barra: ColorRect
var _pulgar: ColorRect
var _ayuda: Label

static var _f_web: Font
static var _f_titulo: Font


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_armar()
	_raiz.visible = false


# ================================================================ API

## Muestra el fotolog. Si `foto` es null, genera la de respaldo (sacada sin la Noche 1).
func abrir(foto: Texture2D) -> void:
	if _abierto:
		return
	if _raiz == null:
		await ready
	_foto = foto
	_abierto = true
	listo = false
	_raiz.visible = true
	_raiz.modulate = Color.WHITE
	var escena := get_tree().current_scene
	_jugador = escena.get_node_or_null("Jugador") if escena else null
	if _jugador and "bloqueado" in _jugador:
		_jugador_antes = _jugador.bloqueado
		_jugador.bloqueado = true
	_cargar()


func cerrar() -> void:
	if not _abierto:
		return
	_abierto = false
	var tw := create_tween()
	tw.tween_property(_pantalla, "scale", Vector2(1.0, 0.01), 0.12)
	tw.tween_property(_raiz, "modulate", Color(1, 1, 1, 0), 0.25)
	await tw.finished
	if _jugador and is_instance_valid(_jugador) and "bloqueado" in _jugador:
		_jugador.bloqueado = _jugador_antes
	_raiz.visible = false
	cerrado.emit()
	queue_free()


func firmas_cargadas() -> int:
	return _firmas_puestas


## Lee una foto guardada (por ejemplo la de la Cata en user://). Null si no hay.
static func cargar_foto(ruta: String) -> Texture2D:
	if not FileAccess.file_exists(ruta):
		return null
	var img := Image.load_from_file(ruta)
	return ImageTexture.create_from_image(img) if img else null


static func guardar_foto(tex: Texture2D, ruta: String) -> void:
	if tex and tex.get_image():
		tex.get_image().save_png(ruta)


## La foto de la tocata cuando no hay una de la Noche 1 (Nico no se dejó fotografiar): flash en
## la cara, ampolletas de la guirnalda desenfocadas atrás y el Pato asomado tras el hombro.
## Es una corrutina: `var tex := await Fotolog.foto_respaldo(self)`. Mundo 3D propio (no depende
## de la hora del juego); el SubViewport se libera al terminar. Devuelve un ImageTexture 320x240.
static func foto_respaldo(padre: Node) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = TAM_FOTO
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	padre.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.01, 0.022)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.26, 0.45)
	env.ambient_light_energy = 0.3
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	# La pandereta del fondo, apenas tocada por el flash.
	var muro := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(10.0, 3.0, 0.2)
	muro.mesh = caja
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.22, 0.21, 0.2)
	if ResourceLoader.exists("res://texturas/gen/pandereta.png"):
		mm.albedo_texture = load("res://texturas/gen/pandereta.png")
		mm.uv1_scale = Vector3(5.0, 1.5, 1.0)
	mm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	muro.material_override = mm
	muro.position = Vector3(0, 1.5, -4.2)
	vp.add_child(muro)
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(10.0, 8.0)
	piso.mesh = plano
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.2, 0.17, 0.14)
	piso.material_override = mp
	piso.position = Vector3(0, 0, -1.0)
	vp.add_child(piso)
	# Ampolletas de la guirnalda, fuera de foco: discos de luz cálida.
	var disco := GradientTexture2D.new()
	disco.fill = GradientTexture2D.FILL_RADIAL
	disco.fill_from = Vector2(0.5, 0.5)
	disco.fill_to = Vector2(1.0, 0.5)
	disco.width = 32
	disco.height = 32
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.7, 0.86, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	disco.gradient = g
	var tonos := [Color(1.0, 0.62, 0.22), Color(1.0, 0.8, 0.4), Color(1.0, 0.42, 0.2), Color(1.0, 0.7, 0.3), Color(0.55, 0.8, 0.4)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2006
	for i in 11:
		var u := float(i) / 10.0
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		var t := rng.randf_range(0.2, 0.55)
		quad.size = Vector2(t, t)
		q.mesh = quad
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = disco
		m.albedo_color = tonos[i % tonos.size()] * Color(1, 1, 1, rng.randf_range(0.35, 0.8))
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		q.material_override = m
		# Dos tiras colgando en curva, una más lejos que la otra.
		var x := lerpf(-2.4, 2.6, u) + rng.randf_range(-0.15, 0.15)
		var y := 2.45 - 0.45 * sin(u * PI) + rng.randf_range(-0.08, 0.08)
		q.position = Vector3(x, y, -3.0 - (i % 3) * 0.35)
		vp.add_child(q)
	# Nico de frente (el mismo doble de escenas_tocata.gd).
	var nico := Asistente.new()
	nico.estilo = Asistente.Estilo.POLERON
	nico.nombre = "Nico"
	nico.ficha = "nico"
	nico.mujer = false
	nico.color_ropa = Color(0.14, 0.15, 0.18)
	nico.sin_interaccion = true
	nico.mirar_jugador = false
	nico.pose = 1
	vp.add_child(nico)
	# El Pato (como juego._crear_figura()): asomado tras el hombro, a la derecha de la foto. Vive
	# en su propia capa: se saca la foto con y sin él, y donde está se pinta gris y medio
	# transparente (el mismo gris desaturado del recuerdo).
	var pato := Asistente.new()
	pato.color_ropa = Color(0.1, 0.1, 0.11)
	pato.color_piel = Color(0.55, 0.55, 0.57)
	pato.altura = 1.05
	pato.ficha = "pato"
	pato.estilo = Asistente.Estilo.METALERO
	pato.mujer = false
	pato.instrumento = Asistente.Instrumento.GUITARRA
	pato.sin_interaccion = true
	pato.mirar_jugador = false
	pato.pose = 0
	pato.position = Vector3(0.34, 0, -1.0)
	vp.add_child(pato)
	# Cámara a la altura de la Cata, un poco chueca (foto sacada a la rápida).
	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.05
	cam.far = 40.0
	cam.position = Vector3(0.04, 1.52, 1.15)
	vp.add_child(cam)
	cam.look_at(Vector3(0.12, 1.4, 0.0))
	cam.rotate_object_local(Vector3.BACK, deg_to_rad(-3.0))
	cam.current = true
	nico.mirar_hacia(cam.global_position)
	pato.mirar_hacia(cam.global_position)
	var flash := OmniLight3D.new()
	flash.light_energy = 5.0
	flash.omni_range = 8.0
	flash.shadow_enabled = false
	flash.position = cam.position + Vector3(0.12, 0.08, -0.25)
	vp.add_child(flash)
	await padre.get_tree().process_frame
	for n in pato.find_children("*", "VisualInstance3D", true, false):
		(n as VisualInstance3D).layers = CAPA_PATO
	await padre.get_tree().create_timer(0.6).timeout
	# Quietos para las dos tomas: si no, lo que se movió entre una y otra también saldría gris.
	nico.process_mode = Node.PROCESS_MODE_DISABLED
	pato.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 3:
		await RenderingServer.frame_post_draw
	var con := vp.get_texture().get_image()
	cam.cull_mask &= ~CAPA_PATO
	for i in 3:
		await RenderingServer.frame_post_draw
	var sin := vp.get_texture().get_image()
	vp.queue_free()
	con.convert(Image.FORMAT_RGB8)
	sin.convert(Image.FORMAT_RGB8)
	var img := Image.create(con.get_width(), con.get_height(), false, Image.FORMAT_RGB8)
	for y in img.get_height():
		for x in img.get_width():
			var a := con.get_pixel(x, y)
			var b := sin.get_pixel(x, y)
			var c := a
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.015:
				var v := a.get_luminance() * 0.8
				c = b.lerp(Color(v, v, v * 1.06), 0.78)
			# Grano de cámara barata.
			var n := rng.randf_range(-0.025, 0.025)
			img.set_pixel(x, y, Color(c.r + n, c.g + n, c.b + n * 1.4))
	return ImageTexture.create_from_image(img)


# ================================================================ carga (módem)

func _pausa(seg: float) -> void:
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += get_process_delta_time() * _rapidez


func _cargar() -> void:
	# Prende el tubo: una raya que se abre.
	_pantalla.scale = Vector2(1.0, 0.01)
	var tw := create_tween()
	tw.tween_property(_pantalla, "scale", Vector2.ONE, 0.25)
	_estado.text = "Abriendo página %s..." % DIRECCION
	await _pausa(0.9)
	_pagina.visible = true
	_estado.text = "Cargando imagen... (quedan %d elementos)" % (FIRMAS.size() + 2)
	if _foto == null:
		_foto = await foto_respaldo(self)
	_img_foto.texture = _foto
	# La foto baja de a franjas, como JPEG por módem.
	var alto := 0
	while alto < TAM_FOTO.y:
		alto = mini(alto + 12, TAM_FOTO.y)
		_recorte_foto.size.y = alto
		await _pausa(0.11)
	_texto_foto.visible = true
	await _pausa(0.6)
	for i in FIRMAS.size():
		var f: Array = FIRMAS[i]
		_estado.text = "Cargando firmas... (quedan %d elementos)" % (FIRMAS.size() - i + 1)
		await _pausa(0.6 + fmod(i * 0.37, 0.7))
		_firmas.add_child(_firma(f[0], f[1], f[2], COLORES_NICK[i % COLORES_NICK.size()], false))
		_firmas_puestas += 1
	# La última se demora. Aunque se apure, espera.
	_estado.text = "Cargando... (queda 1 elemento)"
	var antes := _rapidez
	_rapidez = minf(_rapidez, 1.5)
	await _pausa(3.2)
	_rapidez = antes
	_firmas.add_child(_firma(ULTIMA[0], ULTIMA[1], ULTIMA[2], Color.WHITE, true))
	_firmas_puestas += 1
	_parpadeo()
	await get_tree().process_frame
	# Si no se ve, la página baja sola hasta ella.
	if _scroll < _max_scroll() - 4.0:
		_auto = true
	_estado.text = "Listo"
	listo = true
	_ayuda.text = "[W/S] bajar   [E] cerrar"


## El tubo baja un poco el brillo y vuelve, como si alguien prendiera algo en la casa.
func _parpadeo() -> void:
	var tw := create_tween()
	tw.tween_method(_brillo, 1.0, 0.72, 0.06)
	tw.tween_method(_brillo, 0.72, 1.0, 0.1)
	tw.tween_interval(0.12)
	tw.tween_method(_brillo, 1.0, 0.85, 0.04)
	tw.tween_method(_brillo, 0.85, 1.0, 0.3)


func _brillo(v: float) -> void:
	_crt.set_shader_parameter("brillo", v)


# ================================================================ entrada

func _input(event: InputEvent) -> void:
	if not _abierto:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll += 28.0
			_auto = false
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll -= 28.0
			_auto = false
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_apretar()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if event.is_action_pressed("interactuar") or k in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
			_apretar()
	get_viewport().set_input_as_handled()


func _apretar() -> void:
	if listo:
		cerrar()
	else:
		_rapidez = 5.0


func _max_scroll() -> float:
	if _lista == null:
		return 0.0
	return maxf(0.0, _lista.size.y - _vista.size.y)


func _process(delta: float) -> void:
	if not _abierto:
		return
	var dir := 0.0
	if Input.is_action_pressed("mover_atras") or Input.is_key_pressed(KEY_DOWN):
		dir += 1.0
	if Input.is_action_pressed("mover_adelante") or Input.is_key_pressed(KEY_UP):
		dir -= 1.0
	var tope := _max_scroll()
	if dir != 0.0:
		_auto = false
		_scroll += dir * 190.0 * delta
	elif _auto:
		_scroll = move_toward(_scroll, tope, 110.0 * delta)
		if _scroll >= tope:
			_auto = false
	_scroll = clampf(_scroll, 0.0, tope)
	_pagina.position.y = -roundf(_scroll)
	_fondo_pag.size = Vector2(_vista.size.x, maxf(_lista.size.y, _vista.size.y))
	# La barra de desplazamiento.
	var total := maxf(_lista.size.y, _vista.size.y)
	var alto := maxf(16.0, _barra.size.y * _vista.size.y / total)
	_pulgar.size = Vector2(_barra.size.x - 2.0, roundf(alto))
	var libre := _barra.size.y - alto
	_pulgar.position = Vector2(1.0, roundf(libre * (_scroll / tope if tope > 0.0 else 0.0)))


# ================================================================ armado

static func _fuente(nombres: Array, peso := 400) -> Font:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(nombres)
	sf.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	sf.hinting = TextServer.HINTING_NONE
	sf.font_weight = peso
	return sf


static func _web() -> Font:
	if _f_web == null:
		_f_web = _fuente(["Verdana", "Tahoma", "Arial", "sans-serif"])
	return _f_web


static func _letra_titulo() -> Font:
	if _f_titulo == null:
		_f_titulo = _fuente(["Comic Sans MS", "Verdana", "sans-serif"], 700)
	return _f_titulo


func _caja(col: Color, borde := Color(0, 0, 0, 0), ancho := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = borde
	sb.set_border_width_all(ancho)
	sb.anti_aliasing = false
	return sb


func _texto(t: String, tam: int, col: Color, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f else _web())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _rect(pos: Vector2, tam: Vector2, col: Color, padre: Control) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = tam
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(r)
	return r


## Biselado de ventana vieja: claro arriba-izquierda, oscuro abajo-derecha.
func _bisel(pos: Vector2, tam: Vector2, padre: Control, hundido := false) -> ColorRect:
	var claro := Color(1, 1, 1) if not hundido else Color(0.45, 0.45, 0.42)
	var oscuro := Color(0.45, 0.45, 0.42) if not hundido else Color(1, 1, 1)
	var r := _rect(pos, tam, GRIS_VENTANA, padre)
	_rect(Vector2.ZERO, Vector2(tam.x, 1), claro, r)
	_rect(Vector2.ZERO, Vector2(1, tam.y), claro, r)
	_rect(Vector2(0, tam.y - 1), Vector2(tam.x, 1), oscuro, r)
	_rect(Vector2(tam.x - 1, 0), Vector2(1, tam.y), oscuro, r)
	return r


func _armar() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_raiz)
	# La pieza a oscuras alrededor del monitor.
	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.02, 0.018, 0.03)
	_raiz.add_child(fondo)
	# Monitor de 15" color hueso, ya amarillento.
	_monitor = Panel.new()
	_monitor.position = Vector2(42, 4)
	_monitor.size = Vector2(556, 452)
	var sb := _caja(Color(0.66, 0.63, 0.53), Color(0.36, 0.34, 0.28), 2)
	_monitor.add_theme_stylebox_override("panel", sb)
	_raiz.add_child(_monitor)
	UI.anclar(_monitor)
	var bisel := Panel.new()
	bisel.position = Vector2(18, 16)
	bisel.size = Vector2(520, 394)
	bisel.add_theme_stylebox_override("panel", _caja(Color(0.08, 0.08, 0.08), Color(0.48, 0.46, 0.38), 3))
	_monitor.add_child(bisel)
	var marca := _texto("monitor color 15\"", 9, Color(0.4, 0.38, 0.31), UI.fuente())
	marca.position = Vector2(24, 420)
	_monitor.add_child(marca)
	var led := _rect(Vector2(500, 424), Vector2(6, 4), Color(0.3, 1.0, 0.35), _monitor)
	led.name = "Led"
	_rect(Vector2(470, 422), Vector2(22, 8), Color(0.55, 0.52, 0.44), _monitor)
	# La pantalla (504 x 378, 4:3).
	_pantalla = Control.new()
	_pantalla.position = Vector2(26, 24)
	_pantalla.size = Vector2(504, 378)
	_pantalla.pivot_offset = _pantalla.size * 0.5
	_pantalla.clip_contents = true
	_monitor.add_child(_pantalla)
	_armar_navegador()
	# El vidrio del tubo encima de todo.
	var vidrio := ColorRect.new()
	vidrio.size = _pantalla.size
	vidrio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crt = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER_CRT
	_crt.shader = sh
	vidrio.material = _crt
	_pantalla.add_child(vidrio)
	# Ayuda abajo, fuera del monitor.
	_ayuda = UI.etiqueta("[W/S] bajar   [E] apurar", 11, UI.GRIS)
	_ayuda.position = Vector2(170, 460)
	_ayuda.size = Vector2(300, 16)
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.add_theme_font_override("font", UI.fuente())
	_raiz.add_child(_ayuda)
	UI.anclar(_ayuda)


func _armar_navegador() -> void:
	var w := _pantalla.size.x
	var h := _pantalla.size.y
	_rect(Vector2.ZERO, _pantalla.size, GRIS_VENTANA, _pantalla)
	# Barra de título: degradado azul de las ventanas viejas.
	var titulo := TextureRect.new()
	var grad := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.04, 0.1, 0.45), Color(0.35, 0.55, 0.85)])
	grad.gradient = g
	grad.width = 64
	grad.height = 4
	titulo.texture = grad
	titulo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	titulo.stretch_mode = TextureRect.STRETCH_SCALE
	titulo.position = Vector2(2, 2)
	titulo.size = Vector2(w - 4, 15)
	titulo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pantalla.add_child(titulo)
	var t := _texto("la_kta_xD  ~*  pasa x mi flog  *~ - Navegador", 9, Color.WHITE, UI.fuente())
	t.position = Vector2(5, 1)
	titulo.add_child(t)
	for i in 3:
		var b := _bisel(Vector2(w - 4 - 15 * (3 - i), 3), Vector2(14, 12), _pantalla)
		var s := _texto(["_", "□", "x"][i], 9, Color.BLACK, UI.fuente())
		s.position = Vector2(3, -1)
		b.add_child(s)
	# Menú.
	var menu := _texto("Archivo   Edición   Ver   Favoritos   Herramientas   Ayuda", 9, Color.BLACK)
	menu.position = Vector2(6, 18)
	_pantalla.add_child(menu)
	# Botones grandes de la barra.
	var x := 4.0
	for nombre in ["< Atrás", "Adelante >", "Detener", "Actualizar", "Inicio"]:
		var ancho := 14.0 + _web().get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		var b := _bisel(Vector2(x, 33), Vector2(ancho, 17), _pantalla)
		var l := _texto(nombre, 9, Color(0.15, 0.15, 0.15) if nombre != "Detener" else Color(0.6, 0.1, 0.1))
		l.position = Vector2(7, 2)
		b.add_child(l)
		x += ancho + 3.0
	# Dirección.
	var d := _texto("Dirección", 9, Color(0.2, 0.2, 0.2))
	d.position = Vector2(6, 54)
	_pantalla.add_child(d)
	var campo := _bisel(Vector2(62, 53), Vector2(w - 98, 16), _pantalla, true)
	campo.color = Color.WHITE
	var url := _texto(DIRECCION, 9, Color.BLACK)
	url.position = Vector2(4, 1)
	campo.add_child(url)
	var ir := _bisel(Vector2(w - 32, 53), Vector2(26, 16), _pantalla)
	var lir := _texto("Ir", 9, Color.BLACK)
	lir.position = Vector2(8, 1)
	ir.add_child(lir)
	# Zona de la página.
	var arriba := 73.0
	var abajo := h - 16.0
	_vista = Control.new()
	_vista.position = Vector2(2, arriba)
	_vista.size = Vector2(w - 4 - 13, abajo - arriba)
	_vista.clip_contents = true
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pantalla.add_child(_vista)
	_rect(Vector2.ZERO, _vista.size, Color.WHITE, _vista)  # página en blanco mientras carga
	# Barra de desplazamiento.
	_barra = _rect(Vector2(w - 15, arriba), Vector2(13, abajo - arriba), Color(0.86, 0.85, 0.82), _pantalla)
	_pulgar = _bisel(Vector2(1, 0), Vector2(11, 40), _barra)
	# Barra de estado.
	var estado := _bisel(Vector2(2, h - 15), Vector2(w - 4, 14), _pantalla, true)
	_estado = _texto("", 9, Color.BLACK)
	_estado.position = Vector2(5, 0)
	estado.add_child(_estado)
	var zona := _texto("Internet", 9, Color(0.2, 0.2, 0.2))
	zona.position = Vector2(w - 62, 0)
	estado.add_child(zona)
	_armar_pagina()


func _armar_pagina() -> void:
	var ancho := _vista.size.x
	_pagina = Control.new()
	_pagina.size = Vector2(ancho, _vista.size.y)
	_pagina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pagina.visible = false
	_vista.add_child(_pagina)
	# Fondo negro con estrellitas rosadas repetidas.
	var img := Image.create(24, 24, false, Image.FORMAT_RGB8)
	img.fill(Color(0.06, 0.02, 0.06))
	for p in [Vector2i(4, 5), Vector2i(16, 17)]:
		img.set_pixelv(p, Color(0.45, 0.12, 0.35))
		img.set_pixelv(p + Vector2i(1, 0), Color(0.3, 0.08, 0.24))
		img.set_pixelv(p + Vector2i(-1, 0), Color(0.3, 0.08, 0.24))
		img.set_pixelv(p + Vector2i(0, 1), Color(0.3, 0.08, 0.24))
		img.set_pixelv(p + Vector2i(0, -1), Color(0.3, 0.08, 0.24))
	_fondo_pag = TextureRect.new()
	_fondo_pag.texture = ImageTexture.create_from_image(img)
	_fondo_pag.stretch_mode = TextureRect.STRETCH_TILE
	_fondo_pag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fondo_pag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fondo_pag.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_fondo_pag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pagina.add_child(_fondo_pag)
	_lista = VBoxContainer.new()
	_lista.position = Vector2.ZERO
	_lista.custom_minimum_size = Vector2(ancho, 0)
	_lista.add_theme_constant_override("separation", 4)
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pagina.add_child(_lista)
	_lista.add_child(_espacio(6))
	# Título con brillitos.
	var tit := Titulo.new()
	tit.texto = "~*La KtA*~"
	tit.fuente = _letra_titulo()
	tit.custom_minimum_size = Vector2(ancho, 40)
	_lista.add_child(tit)
	var sub := _centrado(_texto("pasa x mi flog ;)    ·    kta, 17 años, stgo    ·    fotos: 112", 9, ROSADO), ancho)
	_lista.add_child(sub)
	var lin := ColorRect.new()
	lin.custom_minimum_size = Vector2(ancho - 60, 1)
	lin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lin.color = Color(0.6, 0.2, 0.5)
	_lista.add_child(lin)
	_lista.add_child(_espacio(2))
	# La foto, con marco blanco.
	_marco_foto = Panel.new()
	_marco_foto.custom_minimum_size = Vector2(TAM_FOTO) + Vector2(8, 8)
	_marco_foto.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_marco_foto.add_theme_stylebox_override("panel", _caja(Color(0.2, 0.2, 0.22), Color(0.95, 0.95, 0.95), 4))
	_marco_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.add_child(_marco_foto)
	_recorte_foto = Control.new()
	_recorte_foto.position = Vector2(4, 4)
	_recorte_foto.size = Vector2(TAM_FOTO.x, 0)
	_recorte_foto.clip_contents = true
	_recorte_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco_foto.add_child(_recorte_foto)
	_img_foto = TextureRect.new()
	_img_foto.size = Vector2(TAM_FOTO)
	_img_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_foto.stretch_mode = TextureRect.STRETCH_SCALE
	_img_foto.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_img_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recorte_foto.add_child(_img_foto)
	# La fecha de la cámara, naranja, como en la foto del HUD.
	var sello := _texto("14 07 2006", 10, Color(1.0, 0.55, 0.15), UI.fuente())
	sello.position = Vector2(TAM_FOTO.x - 84, TAM_FOTO.y - 18)
	_img_foto.add_child(sello)
	# Texto de la foto.
	_texto_foto = VBoxContainer.new()
	_texto_foto.add_theme_constant_override("separation", 3)
	_texto_foto.visible = false
	_lista.add_child(_texto_foto)
	_texto_foto.add_child(_centrado(_texto(FECHA_FOTO, 10, Color(1.0, 0.85, 0.3)), ancho))
	var desc := _texto(TEXTO_FOTO, 10, Color.WHITE)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size = Vector2(380, 0)
	desc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_texto_foto.add_child(desc)
	_texto_foto.add_child(_centrado(_texto("visitas: 341    ·    [ firma este flog ]", 9, Color(0.55, 0.95, 1.0)), ancho))
	_texto_foto.add_child(_espacio(4))
	_texto_foto.add_child(_centrado(_texto("~ firmas (%d) ~" % FIRMAS.size(), 11, ROSADO, _letra_titulo()), ancho))
	_firmas = VBoxContainer.new()
	_firmas.add_theme_constant_override("separation", 5)
	_lista.add_child(_firmas)
	_lista.add_child(_espacio(10))
	_lista.add_child(_centrado(_texto("flog.cl  ·  tu foto del dia  ·  2006", 8, Color(0.45, 0.35, 0.45)), ancho))
	_lista.add_child(_espacio(8))


func _espacio(alto: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, alto)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _centrado(l: Label, ancho: float) -> Label:
	l.custom_minimum_size = Vector2(ancho, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Una firma: avatar, nick, fecha y texto. La de patio_de_luz va sin caja ni colores.
func _firma(nick: String, fecha: String, texto: String, col: Color, rara: bool) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat
	if rara:
		sb = _caja(Color(0, 0, 0, 0), Color(0.32, 0.32, 0.34), 1)
	else:
		sb = _caja(Color(0.16, 0.04, 0.13), Color(0.55, 0.18, 0.45), 1)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", sb)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 7)
	panel.add_child(fila)
	var av := TextureRect.new()
	av.custom_minimum_size = Vector2(32, 32)
	av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av.stretch_mode = TextureRect.STRETCH_SCALE
	av.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	av.texture = _avatar_pato() if rara else _avatar(nick, col)
	fila.add_child(av)
	var col_txt := VBoxContainer.new()
	col_txt.add_theme_constant_override("separation", 1)
	fila.add_child(col_txt)
	var cab := HBoxContainer.new()
	col_txt.add_child(cab)
	var l_nick := _texto(nick, 10, Color(0.78, 0.78, 0.8) if rara else col, _fuente(["Verdana", "Tahoma", "sans-serif"], 700))
	cab.add_child(l_nick)
	cab.add_child(_texto(" dijo:", 9, Color(0.55, 0.55, 0.58) if rara else Color(0.75, 0.6, 0.72)))
	var l_fecha := _texto(fecha, 8, Color(0.6, 0.6, 0.62) if rara else Color(0.65, 0.5, 0.62))
	l_fecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_fecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cab.add_child(l_fecha)
	var l_txt := _texto(texto, 10, Color(0.82, 0.82, 0.84) if rara else Color.WHITE)
	l_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_txt.custom_minimum_size = Vector2(386, 0)
	col_txt.add_child(l_txt)
	return panel


## Avatar chiquitito de 2006: una cara pixelada sobre un fondo de color, distinta por nick.
func _avatar(nick: String, col: Color) -> Texture2D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nick)
	var img := Image.create(8, 8, false, Image.FORMAT_RGB8)
	img.fill(col.darkened(rng.randf_range(0.3, 0.6)))
	var piel: Color = [Color(0.85, 0.66, 0.54), Color(0.72, 0.53, 0.4), Color(0.9, 0.75, 0.65)][rng.randi() % 3]
	var pelo: Color = [Color(0.08, 0.06, 0.05), Color(0.3, 0.18, 0.1), Color(0.75, 0.2, 0.45), Color(0.1, 0.1, 0.12)][rng.randi() % 4]
	for y in range(2, 7):
		for x in range(2, 6):
			img.set_pixel(x, y, piel)
	for x in range(1, 7):
		img.set_pixel(x, 1, pelo)
	if rng.randf() < 0.5:  # chasquilla emo
		img.set_pixel(2, 2, pelo)
		img.set_pixel(3, 2, pelo)
		img.set_pixel(1, 3, pelo)
	img.set_pixel(3, 4, Color(0.1, 0.08, 0.08))
	img.set_pixel(4, 4, Color(0.1, 0.08, 0.08))
	for x in range(1, 7):
		img.set_pixel(x, 7, col)
	return ImageTexture.create_from_image(img)


## El avatar de patio_de_luz: un pedazo de la misma foto, justo donde está el de atrás, gris.
func _avatar_pato() -> Texture2D:
	var img: Image = _foto.get_image() if _foto else null
	if img == null:
		img = Image.create(8, 8, false, Image.FORMAT_RGB8)
		img.fill(Color(0.12, 0.12, 0.13))
		return ImageTexture.create_from_image(img)
	img = img.duplicate()
	var w := img.get_width()
	var h := img.get_height()
	var lado := int(w * 0.2)
	img = img.get_region(Rect2i(int(w * 0.555) - lado / 2, int(h * 0.36) - lado / 2, lado, lado))
	img.resize(12, 12, Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGB8)
	for y in 12:
		for x in 12:
			var c := img.get_pixel(x, y)
			var v := c.get_luminance() * 0.8
			img.set_pixel(x, y, Color(v, v, v * 1.04))
	return ImageTexture.create_from_image(img)


## Título del flog: letras que cambian de color a saltos y destellos que aparecen y se van.
class Titulo extends Control:
	const COLORES := [Color(1.0, 0.45, 0.8), Color(1, 1, 1), Color(0.55, 0.95, 1.0), Color(1.0, 0.85, 0.3)]
	var texto := ""
	var fuente: Font
	var tam := 30
	var _t := 0.0
	var _paso := -1
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		var p := int(_t * 5.0)
		if p != _paso:
			_paso = p
			queue_redraw()

	func _draw() -> void:
		if fuente == null:
			return
		var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var x0 := floorf((size.x - ancho) * 0.5)
		var x := x0
		var base := float(tam)
		for i in texto.length():
			var ch := texto[i]
			var col: Color = COLORES[(i + maxi(_paso, 0)) % COLORES.size()]
			draw_string_outline(fuente, Vector2(x, base), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0.3, 0.0, 0.22))
			draw_string(fuente, Vector2(x, base), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)
			x += fuente.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		# Brillitos (cruces de un pixel).
		_rng.seed = maxi(_paso, 0) * 7919 + 13
		for k in 8:
			var p := Vector2(floorf(_rng.randf_range(x0, x)), floorf(_rng.randf_range(2.0, base)))
			var tam_b := 2.0 if _rng.randf() < 0.6 else 3.0
			draw_rect(Rect2(p - Vector2(tam_b, 0), Vector2(tam_b * 2 + 1, 1)), Color.WHITE)
			draw_rect(Rect2(p - Vector2(0, tam_b), Vector2(1, tam_b * 2 + 1)), Color.WHITE)
