extends CanvasLayer
## Interfaz del demo, con estética de terminal verde (fuente pixelada, cajas oscuras):
## - Diálogos en una caja centrada abajo: nombre arriba, texto que aparece letra a letra, y
##   "Presiona ESPACIO para continuar". hablar() espera a que el jugador avance.
## - Elecciones (teclas 1-3) dentro de la misma caja.
## - Subtítulos sueltos (decir) para lo que pasa alrededor sin detener el juego.
## - Objetivo y tareas arriba a la izquierda, plata/hora/ruido arriba a la derecha, bolsillo,
##   avisos, carteles y fundidos.

signal linea_terminada
signal eligio(indice: int)

const VERDE := Color(0.35, 1.0, 0.35)
const VERDE_OSCURO := Color(0.2, 0.6, 0.22)
const GRIS := Color(0.55, 0.58, 0.55)

## Multiplica la duración de las líneas (la prueba automática lo baja).
const UI := preload("res://scripts/menu/estilo_ui.gd")
const Voces := preload("res://scripts/demo/voces.gd")

var escala_tiempo := 1.0
## Si es >= 0, las elecciones se responden solas con esa opción (prueba automática).
var auto_elegir := -1
## Si es true, los diálogos avanzan solos (prueba automática).
var auto_avanzar := false

var _raiz: Control
var _fuente: Font
var _objetivo: Label
var _caja_objetivo: Panel
var _tareas: Label
var _bolsillo: Label
var _prompt: Label
var _subtitulo: Label
var _stats: Label
var _caja_stats: Panel
var _ruido: ProgressBar
var _ruido_txt: Label
var _relleno_ruido: StyleBoxFlat
var _alerta: Label
var _alerta_sub: Label
var _nivel_ruido := 0
var _t_alerta := 0.0
var _negro: ColorRect
var _blanco: ColorRect
var _cartel: Label
var _aviso: Label

var _caja: Panel
var _caja_quien: Label
var _caja_texto: Label
var _caja_pista: Label
var _caja_opciones: Label

var _cola: Array = []
var _sub_t := 0.0
var _aviso_t := 0.0
var _eligiendo := 0
var _en_linea := false
var _escribiendo := false
var _t_linea := 0.0
var _dur_linea := 0.0
var _texto_top := 0.0
# Voz a lo Undertale: un blip por cada tantas letras que aparecen.
var _voz: AudioStreamPlayer
var _voz_perfil: Array = []
var _voz_letras := 0
var _voz_contador := 0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Lucida Console", "Consolas", "Courier New", "monospace"])
	sf.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	sf.hinting = TextServer.HINTING_NONE
	sf.font_weight = 700
	_fuente = sf
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tema := Theme.new()
	tema.default_font = _fuente
	_raiz.theme = tema
	add_child(_raiz)

	var mira := ColorRect.new()
	mira.color = Color(1, 1, 1, 0.55)
	mira.size = Vector2(2, 2)
	mira.position = Vector2(319, 239)
	mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(mira)
	UI.anclar(mira)

	_caja_objetivo = _panel(Vector2(6, 6), Vector2(300, 22), 0.6)
	_objetivo = _label(Vector2(12, 9), Vector2(290, 18), HORIZONTAL_ALIGNMENT_LEFT, 10, VERDE)
	_tareas = _label(Vector2(10, 32), Vector2(300, 150), HORIZONTAL_ALIGNMENT_LEFT, 9, Color(0.85, 0.9, 0.85))
	_bolsillo = _label(Vector2(10, 458), Vector2(400, 16), HORIZONTAL_ALIGNMENT_LEFT, 9, Color(0.7, 0.85, 1.0))

	_caja_stats = _panel(Vector2(424, 6), Vector2(210, 34), 0.6)
	_stats = _label(Vector2(428, 9), Vector2(202, 14), HORIZONTAL_ALIGNMENT_RIGHT, 10, VERDE)
	_ruido_txt = _label(Vector2(430, 24), Vector2(80, 12), HORIZONTAL_ALIGNMENT_RIGHT, 9, GRIS)
	_ruido_txt.text = "RUIDO"
	_ruido = ProgressBar.new()
	_ruido.position = Vector2(516, 27)
	_ruido.size = Vector2(112, 7)
	_ruido.show_percentage = false
	_ruido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0, 0, 0, 0.7)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = Color(0.45, 0.85, 0.4)
	_relleno_ruido = relleno
	_ruido.add_theme_stylebox_override("background", fondo)
	_ruido.add_theme_stylebox_override("fill", relleno)
	_raiz.add_child(_ruido)
	UI.anclar(_ruido)
	# Alerta grande de ruido (arriba al centro), con las marcas de reclamos.
	_alerta = _label(Vector2(170, 52), Vector2(300, 20), HORIZONTAL_ALIGNMENT_CENTER, 14, Color(1.0, 0.35, 0.25))
	_alerta.add_theme_constant_override("outline_size", 4)
	_alerta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_alerta_sub = _label(Vector2(90, 72), Vector2(460, 14), HORIZONTAL_ALIGNMENT_CENTER, 10, Color(1.0, 0.85, 0.6))
	_alerta_sub.add_theme_constant_override("outline_size", 3)
	_alerta_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	mostrar_stats(false)
	_caja_stats.visible = false

	_subtitulo = _label(Vector2(40, 412), Vector2(560, 40), HORIZONTAL_ALIGNMENT_CENTER, 10, Color(0.92, 0.92, 0.88))
	_subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_prompt = _label(Vector2(120, 252), Vector2(400, 16), HORIZONTAL_ALIGNMENT_CENTER, 10, Color(0.95, 0.95, 0.9))
	_aviso = _label(Vector2(120, 290), Vector2(400, 16), HORIZONTAL_ALIGNMENT_CENTER, 10, Color(0.6, 1.0, 0.6))

	# Caja de diálogo (como una terminal vieja).
	# Caja ancha y baja, translúcida y sin borde marcado; nombre arriba, texto verde con brillo.
	_caja = _panel(Vector2(100, 298), Vector2(440, 172), 0.72)
	var sb_caja := StyleBoxFlat.new()
	sb_caja.bg_color = Color(0.07, 0.06, 0.045, 0.74)
	sb_caja.border_color = Color(0.2, 0.2, 0.16, 0.35)
	sb_caja.set_border_width_all(1)
	_caja.add_theme_stylebox_override("panel", sb_caja)
	_caja_quien = _label(Vector2(110, 312), Vector2(420, 22), HORIZONTAL_ALIGNMENT_CENTER, 17, VERDE)
	_caja_texto = _label(Vector2(118, 346), Vector2(404, 84), HORIZONTAL_ALIGNMENT_CENTER, 14, VERDE)
	_caja_opciones = _label(Vector2(150, 342), Vector2(340, 92), HORIZONTAL_ALIGNMENT_LEFT, 14, VERDE)
	_caja_pista = _label(Vector2(110, 446), Vector2(420, 16), HORIZONTAL_ALIGNMENT_CENTER, 11, Color(0.5, 0.52, 0.5))
	for l in [_caja_quien, _caja_texto, _caja_opciones]:
		_brillo(l)
	_texto_top = _caja_texto.offset_top
	_mostrar_caja(false)

	_negro = ColorRect.new()
	_negro.color = Color(0, 0, 0, 0)
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_negro)
	_blanco = ColorRect.new()
	_blanco.color = Color(1, 1, 1, 0)
	_blanco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blanco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_blanco)
	_cartel = _label(Vector2(40, 110), Vector2(560, 260), HORIZONTAL_ALIGNMENT_CENTER, 13, VERDE)
	_cartel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Diálogo y subtítulos también sobre el negro.
	for n in [_caja, _caja_quien, _caja_texto, _caja_opciones, _caja_pista, _subtitulo]:
		_raiz.move_child(n, _raiz.get_child_count() - 1)


func _panel(pos: Vector2, tam: Vector2, alfa: float) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = tam
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.02, alfa)
	sb.border_color = Color(0.25, 0.3, 0.25, alfa)
	sb.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", sb)
	_raiz.add_child(p)
	UI.anclar(p)
	return p


func _label(pos: Vector2, tam: Vector2, alineado: HorizontalAlignment, tam_fuente: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = tam
	l.horizontal_alignment = alineado
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", tam_fuente)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_raiz.add_child(l)
	UI.anclar(l)
	return l


# ---------------------------------------------------------------- arriba

func objetivo(t: String) -> void:
	_objetivo.text = t
	_caja_objetivo.visible = t != ""
	if t != "":
		var ancho := _fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		_caja_objetivo.size.x = clampf(ancho + 14.0, 60.0, 400.0)
		_objetivo.size.x = _caja_objetivo.size.x - 8.0


## Lista de tareas: [[texto, hecha], ...]
func tareas(lista: Array) -> void:
	var lineas: PackedStringArray = []
	for t in lista:
		lineas.append(("[x] " if t[1] else "[ ] ") + t[0])
	_tareas.text = "\n".join(lineas)


func bolsillo(cosas: Array) -> void:
	_bolsillo.text = ("LLEVAS: " + ", ".join(cosas)) if not cosas.is_empty() else ""


func prompt(t: String) -> void:
	_prompt.text = t if not en_dialogo() else ""


func mostrar_stats(si: bool) -> void:
	_stats.visible = si
	_ruido.visible = si
	_ruido_txt.visible = si
	_caja_stats.visible = si
	_caja_stats.size.y = 34


func mostrar_plata(plata: String, hora: String) -> void:
	_stats.visible = true
	_caja_stats.visible = true
	_caja_stats.size.y = 20
	_ruido.visible = false
	_ruido_txt.visible = false
	_stats.text = "%s   %s" % [plata, hora]


func stats(plata: String, hora: String, ruido: float, extra := "") -> void:
	_stats.text = ("%s  %s  %s" % [extra, plata, hora]) if extra != "" else ("%s   %s" % [plata, hora])
	_ruido.value = ruido


## Señal de ruido, por niveles: 0 tranquilo (verde), 1 ojo (amarillo), 2 peligro (rojo que
## pulsa y cartel "BAJA EL VOLUMEN"), 3 a punto de reclamo. reclamos = cuántos van (de 3).
func alerta_ruido(nivel: int, reclamos: int, volumen_alto: bool) -> void:
	_nivel_ruido = nivel
	_ruido_txt.text = "RUIDO" if reclamos == 0 else "RECLAMOS %d/3" % reclamos
	_relleno_ruido.bg_color = [Color(0.45, 0.85, 0.4), Color(0.95, 0.8, 0.25), Color(0.95, 0.3, 0.2), Color(1.0, 0.15, 0.1)][clampi(nivel, 0, 3)]
	if nivel >= 2 and volumen_alto:
		_alerta.text = "¡MUCHO RUIDO!" if nivel == 2 else "¡LA VECINA VA A RECLAMAR!"
		_alerta_sub.text = "Baja el volumen en el ampli del escenario [E]  ·  al 3er reclamo se acaba"
	else:
		_alerta.text = ""
		_alerta_sub.text = ""


func aviso(t: String, dur := 2.5) -> void:
	_aviso.text = t
	_aviso_t = dur


# ---------------------------------------------------------------- diálogos

## Subtítulo suelto, no detiene el juego. quien = "" para texto narrativo.
## mujer: para la gente sin nombre (el público), si quien habla es mujer; null = al azar.
func decir(quien: String, texto: String, duracion := -1.0, mujer = null) -> void:
	_cola.append([quien, texto, duracion if duracion > 0.0 else _duracion(texto), _es_mujer(quien, mujer)])


## La gente sin nombre de la tocata: la mitad son mujeres. Su voz grabada de mujer está en
## audio/voces/mujer/ (y grito/mujer/). Si no se sabe quién habla (un grito de la multitud),
## se elige al azar.
const SIN_NOMBRE := ["Público", "Asistente"]

func _es_mujer(quien: String, mujer) -> bool:
	if not quien in SIN_NOMBRE:
		return false
	return bool(mujer) if mujer != null else randf() < 0.5


func _duracion(texto: String) -> float:
	return 1.6 + texto.length() * 0.055


## Muestra una línea en la caja y espera a que el jugador avance (E o Espacio).
func hablar(quien: String, texto: String, _duracion_ignorada := -1.0, mujer = null) -> void:
	var es_mujer := _es_mujer(quien, mujer)
	_preparar_voz("Cabra" if es_mujer else quien)
	_con_grabacion = _decir_grabado(quien, texto, es_mujer)
	_mostrar_caja(true)
	_caja_opciones.text = ""
	_caja_quien.text = quien if quien != "" else ""
	_caja_texto.text = texto
	_caja_texto.visible_ratio = 0.0
	var subir := 0.0 if quien != "" else 18.0
	_caja_texto.offset_top = _texto_top - subir
	_caja_texto.offset_bottom = _texto_top - subir + 84.0
	_caja_pista.text = "Presiona ESPACIO para continuar"
	_escribiendo = true
	_en_linea = true
	_t_linea = 0.0
	_dur_linea = maxf(0.4, texto.length() / 45.0)
	if auto_avanzar:
		get_tree().create_timer(maxf(0.05, _duracion(texto) * escala_tiempo)).timeout.connect(_terminar_linea, CONNECT_ONE_SHOT)
	await linea_terminada


## E o Espacio: primero completa el texto; si ya está completo, avanza.
func saltar() -> void:
	if not _en_linea:
		return
	if _escribiendo:
		_escribiendo = false
		_caja_texto.visible_ratio = 1.0
	else:
		_terminar_linea()


func _terminar_linea() -> void:
	if not _en_linea:
		return
	_en_linea = false
	_escribiendo = false
	if _con_grabacion and _grabada:
		_grabada.stop()
	_con_grabacion = false
	if _eligiendo == 0:
		_mostrar_caja(false)
	linea_terminada.emit()


func en_dialogo() -> bool:
	return _en_linea or _eligiendo > 0


func _mostrar_caja(si: bool) -> void:
	for n in [_caja, _caja_quien, _caja_texto, _caja_pista, _caja_opciones]:
		n.visible = si


## Muestra opciones en la caja y espera la elección (teclas 1, 2, 3).
func elegir(opciones: Array) -> int:
	var lineas: PackedStringArray = []
	for i in opciones.size():
		lineas.append("%d. %s" % [i + 1, opciones[i]])
	_mostrar_caja(true)
	_caja_quien.text = ""
	_caja_texto.text = ""
	_caja_opciones.text = "\n".join(lineas)
	_caja_pista.text = "Elige con 1, 2 o 3"
	_eligiendo = opciones.size()
	if auto_elegir >= 0:
		_elegido.call_deferred(mini(auto_elegir, opciones.size() - 1))
	var i: int = await eligio
	return i


func _elegido(i: int) -> void:
	_eligiendo = 0
	_caja_opciones.text = ""
	_mostrar_caja(false)
	eligio.emit(i)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.physical_keycode
	if _eligiendo > 0:
		var i := -1
		if k >= KEY_1 and k <= KEY_9:
			i = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_9:
			i = k - KEY_KP_1
		if i >= 0 and i < _eligiendo:
			_elegido(i)
			get_viewport().set_input_as_handled()
	elif k == KEY_SPACE and _en_linea:
		saltar()
		get_viewport().set_input_as_handled()


func limpiar_subtitulos() -> void:
	_cola.clear()
	_sub_t = 0.0
	_subtitulo.text = ""
	_terminar_linea()


func _process(delta: float) -> void:
	_agachar_entorno(delta)
	# La alerta de ruido pulsa (más rápido mientras más cerca del reclamo).
	_t_alerta += delta * (4.0 if _nivel_ruido >= 3 else 2.5)
	var pulso := 0.55 + 0.45 * absf(sin(_t_alerta * PI * 0.5))
	if _alerta:
		_alerta.modulate.a = pulso
		_ruido.modulate = Color(1, 1, 1, pulso if _nivel_ruido >= 2 else 1.0)
	if _aviso_t > 0.0:
		_aviso_t -= delta
		if _aviso_t <= 0.0:
			_aviso.text = ""
	# Gritando por encima de la banda, la caja tiembla un poco.
		# Se suma y se resta un desplazamiento chico (nunca una posición absoluta, que quedaría
	# vieja si la ventana cambia de tamaño).
	var temblor := randf_range(-1.0, 1.0) * nivel_grito if _en_linea and nivel_grito >= GRITO_GRABADO else 0.0
	if temblor != _temblor:
		_caja_texto.offset_left += temblor - _temblor
		_caja_texto.offset_right += temblor - _temblor
		_temblor = temblor
	if _escribiendo:
		_t_linea += delta
		_caja_texto.visible_ratio = minf(1.0, _t_linea / _dur_linea)
		_sonar_voz()
		if _caja_texto.visible_ratio >= 1.0:
			_escribiendo = false
	# Subtítulos sueltos (se esconden mientras hay caja de diálogo).
	_subtitulo.visible = not _caja.visible
	if _sub_t > 0.0:
		_sub_t -= delta
		if _sub_t <= 0.0:
			_subtitulo.text = ""
	if _sub_t <= 0.0 and not _cola.is_empty():
		var l: Array = _cola.pop_front()
		_subtitulo.text = ("%s: %s" % [l[0], l[1]]) if l[0] != "" else ("[ %s ]" % l[1])
		if not _en_linea:
			_decir_grabado(l[0], l[1], l[3])
		_sub_t = l[2] * escala_tiempo


func fundido(alfa: float, tiempo: float) -> void:
	var tw := create_tween()
	tw.tween_property(_negro, "color:a", alfa, maxf(tiempo * escala_tiempo, 0.01))
	await tw.finished


## Muestra una foto (la pantallita de una cámara digital) sobre la caja de diálogo.
## Con tex = null la esconde. La fecha va en naranjo, como las cámaras de 2006.
var _foto: Panel
var _foto_img: TextureRect
var _foto_fecha: Label

func foto(tex: Texture2D, fecha := "14 07 2006") -> void:
	if _foto == null:
		_foto = Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.1, 0.11)
		sb.border_color = Color(0.5, 0.5, 0.52)
		sb.set_border_width_all(2)
		_foto.add_theme_stylebox_override("panel", sb)
		_foto.position = Vector2(196, 56)
		_foto.size = Vector2(248, 188)
		_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_raiz.add_child(_foto)
		_foto_img = TextureRect.new()
		_foto_img.position = Vector2(4, 4)
		_foto_img.size = Vector2(240, 180)
		_foto_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_foto_img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_foto.add_child(_foto_img)
		_foto_fecha = Label.new()
		_foto_fecha.position = Vector2(150, 162)
		_foto_fecha.size = Vector2(90, 14)
		_foto_fecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_foto_fecha.add_theme_font_size_override("font_size", 10)
		_foto_fecha.add_theme_color_override("font_color", Color(1.0, 0.55, 0.15))
		_foto.add_child(_foto_fecha)
		UI.anclar(_foto)
	_foto.visible = tex != null
	_foto_img.texture = tex
	_foto_fecha.text = fecha


## Franjas negras de cine arriba y abajo (cinemáticas cortas).
var _franjas: Array[ColorRect] = []

func cine(si: bool) -> void:
	if _franjas.is_empty():
		for arriba in [true, false]:
			var f := ColorRect.new()
			f.color = Color.BLACK
			f.mouse_filter = Control.MOUSE_FILTER_IGNORE
			f.set_anchors_preset(Control.PRESET_TOP_WIDE if arriba else Control.PRESET_BOTTOM_WIDE)
			f.offset_top = 0.0
			f.offset_bottom = 0.0
			_raiz.add_child(f)
			_franjas.append(f)
	prompt("")
	var alto := 52.0 if si else 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_franjas[0], "offset_bottom", alto, 0.35)
	tw.tween_property(_franjas[1], "offset_top", -alto, 0.35)


func destello() -> void:
	_blanco.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(_blanco, "color:a", 0.0, 0.6)


func cartel(t: String) -> void:
	_cartel.text = t
	if t != "":
		_negro.color.a = maxf(_negro.color.a, 0.85)


# ---------------------------------------------------------------- voces

## Voces grabadas (tools/voces_elevenlabs.py): audio/voces/<md5("Quién|texto")[:12]>.mp3.
## Si la línea no tiene grabación, suenan los blips.
var _grabada: AudioStreamPlayer
var _con_grabacion := false

func _decir_grabado(quien: String, texto: String, mujer := false) -> bool:
	if quien == "" or auto_avanzar:
		return false
	var clave := ("%s|%s" % [quien, texto]).md5_text().substr(0, 12)
	# Mujeres del público: su versión en mujer/ (si falta, la de hombre).
	var sub := "mujer/" if mujer and ResourceLoader.exists("res://audio/voces/mujer/%s.mp3" % clave) else ""
	var ruta := "res://audio/voces/%s%s.mp3" % [sub, clave]
	# Con la banda tocando cerca se grita: versión gritada (eleven_v3) si existe.
	var gritada := "res://audio/voces/grito/%s%s.mp3" % [sub, clave]
	var usa_gritada := nivel_grito >= GRITO_GRABADO and ResourceLoader.exists(gritada)
	if usa_gritada:
		ruta = gritada
	elif not ResourceLoader.exists(ruta):
		return false
	if _grabada == null:
		_grabada = AudioStreamPlayer.new()
		add_child(_grabada)
	_grabada.stream = load(ruta)
	_aplicar_grito(_grabada, 2.0, usa_gritada)
	_grabada.play()
	return true


## Qué tan fuerte hay que hablar para que se escuche (lo pone juego.gd cada cuadro):
## 0 = normal; 1 = al lado del escenario con la banda a todo volumen.
var nivel_grito := 0.0
var _temblor := 0.0
const GRITO_GRABADO := 0.55  # desde aquí se usa la versión gritada si existe
const GRITO_EFECTO := 0.3    # desde aquí la voz pasa por el bus de grito

## Bus "Voces_Grito" (sale a Voces): sin graves, con presencia, un pelo saturado y limitado.
func _bus_grito() -> String:
	var i := AudioServer.get_bus_index("Voces_Grito")
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Voces_Grito")
		AudioServer.set_bus_send(i, "Voces" if AudioServer.get_bus_index("Voces") >= 0 else "Master")
		var eq := AudioEffectEQ6.new()
		eq.set_band_gain_db(0, -12.0)  # 32 Hz
		eq.set_band_gain_db(1, -8.0)   # 100 Hz
		eq.set_band_gain_db(3, 3.0)    # 1 kHz
		eq.set_band_gain_db(4, 5.0)    # 3,2 kHz
		AudioServer.add_bus_effect(i, eq)
		var dist := AudioEffectDistortion.new()
		dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
		dist.drive = 0.18
		dist.post_gain = -3.0
		AudioServer.add_bus_effect(i, dist)
		# Limitador y no compresor: el AudioEffectCompressor de Godot le quitaba ~27 dB a la voz.
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(i, lim)
	return "Voces_Grito"


func _aplicar_grito(p: AudioStreamPlayer, base_db: float, ya_gritada := false) -> void:
	var voces := "Voces" if AudioServer.get_bus_index("Voces") >= 0 else "Master"
	if nivel_grito >= GRITO_EFECTO:
		p.bus = _bus_grito()
		# Cuánto suben las voces con la banda: Configuración → "Voces en la tocata".
		var cfg := get_node_or_null("/root/Config")
		p.volume_db = base_db + nivel_grito * (cfg.voz_tocata_db if cfg else 8.0)
		# La versión gritada ya viene aguda y tensa; a la normal se le sube un poco el tono.
		p.pitch_scale = 1.0 if ya_gritada else 1.0 + nivel_grito * 0.05
	else:
		p.bus = voces
		p.volume_db = base_db
		p.pitch_scale = 1.0


## Mientras suena una voz grabada, la música y el público bajan (Configuración → "Bajar
## entorno al hablar"). Baja rápido y vuelve despacio, para que no "bombee" entre frases.
var _agachado := 0.0

func _agachar_entorno(delta: float) -> void:
	var hablando := _grabada != null and _grabada.playing
	var antes := _agachado
	_agachado = move_toward(_agachado, 1.0 if hablando else 0.0, delta * (6.0 if hablando else 1.5))
	if _agachado != antes:
		var cfg := get_node_or_null("/root/Config")
		if cfg:
			cfg.agachar(_agachado)


func _preparar_voz(quien: String) -> void:
	if _voz == null:
		_voz = AudioStreamPlayer.new()
		_voz.bus = "Voces" if AudioServer.get_bus_index("Voces") >= 0 else "Master"
		_voz.volume_db = -14.0
		_voz.max_polyphony = 2
		add_child(_voz)
	_voz.stream = Voces.blip(quien)
	_aplicar_grito(_voz, -14.0)
	_voz_perfil = Voces.perfil(quien)
	_voz_letras = 0
	_voz_contador = 0


func _sonar_voz() -> void:
	if _voz == null or auto_avanzar or _con_grabacion:
		return
	var visibles := _caja_texto.visible_characters
	if visibles < 0:
		visibles = _caja_texto.get_total_character_count()
	var texto := _caja_texto.text
	while _voz_letras < visibles and _voz_letras < texto.length():
		var c := texto[_voz_letras]
		_voz_letras += 1
		if c == " " or c in ".,;:!?¡¿-—…\"'()":
			continue
		_voz_contador += 1
		if _voz_contador % int(_voz_perfil[4]) == 0:
			_voz.pitch_scale = (1.0 + nivel_grito * 0.08) + randf_range(-_voz_perfil[3], _voz_perfil[3])
			_voz.play()


## Brillo de fósforo verde alrededor de las letras, como un monitor viejo.
func _brillo(l: Label) -> void:
	l.add_theme_constant_override("outline_size", 2)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_color_override("font_shadow_color", Color(0.3, 1.0, 0.35, 0.22))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_constant_override("shadow_outline_size", 7)
