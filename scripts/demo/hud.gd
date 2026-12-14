extends CanvasLayer
## Interfaz del demo: objetivo, indicador de interacción, subtítulos, plata/hora/ruido y fundidos.

var _objetivo: Label
var _prompt: Label
var _subtitulo: Label
var _stats: Label
var _ruido: ProgressBar
var _ruido_txt: Label
var _negro: ColorRect
var _blanco: ColorRect
var _cartel: Label

var _cola: Array = []
var _sub_t := 0.0


func _ready() -> void:
	layer = 5

	var mira := ColorRect.new()
	mira.color = Color(1, 1, 1, 0.6)
	mira.size = Vector2(2, 2)
	mira.position = Vector2(319, 239)
	mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mira)

	_objetivo = _label(Vector2(8, 6), Vector2(400, 40), HORIZONTAL_ALIGNMENT_LEFT, 11)
	_objetivo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	_stats = _label(Vector2(430, 6), Vector2(202, 20), HORIZONTAL_ALIGNMENT_RIGHT, 11)

	_ruido_txt = _label(Vector2(430, 24), Vector2(80, 14), HORIZONTAL_ALIGNMENT_RIGHT, 9)
	_ruido_txt.text = "RUIDO"
	_ruido = ProgressBar.new()
	_ruido.position = Vector2(516, 27)
	_ruido.size = Vector2(116, 8)
	_ruido.show_percentage = false
	_ruido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0, 0, 0, 0.6)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = Color(0.9, 0.25, 0.2)
	_ruido.add_theme_stylebox_override("background", fondo)
	_ruido.add_theme_stylebox_override("fill", relleno)
	add_child(_ruido)
	mostrar_stats(false)

	_subtitulo = _label(Vector2(20, 380), Vector2(600, 50), HORIZONTAL_ALIGNMENT_CENTER, 12)
	_subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_prompt = _label(Vector2(120, 260), Vector2(400, 20), HORIZONTAL_ALIGNMENT_CENTER, 11)

	_negro = ColorRect.new()
	_negro.color = Color(0, 0, 0, 0)
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_negro)
	_blanco = ColorRect.new()
	_blanco.color = Color(1, 1, 1, 0)
	_blanco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blanco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_blanco)

	_cartel = _label(Vector2(40, 120), Vector2(560, 240), HORIZONTAL_ALIGNMENT_CENTER, 14)
	_cartel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# El subtítulo debe verse también sobre el negro.
	move_child(_subtitulo, get_child_count() - 1)


func _label(pos: Vector2, tam: Vector2, alineado: HorizontalAlignment, fuente: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = tam
	l.horizontal_alignment = alineado
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", fuente)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(l)
	return l


func objetivo(t: String) -> void:
	_objetivo.text = ("> " + t) if t != "" else ""


func prompt(t: String) -> void:
	_prompt.text = t


func mostrar_stats(si: bool) -> void:
	_stats.visible = si
	_ruido.visible = si
	_ruido_txt.visible = si


func stats(plata: String, hora: String, ruido: float) -> void:
	_stats.text = "%s   %s" % [plata, hora]
	_ruido.value = ruido


## Agrega una línea de diálogo a la cola. quien = "" para texto narrativo.
func decir(quien: String, texto: String, duracion := 3.5) -> void:
	_cola.append([quien, texto, duracion])


func limpiar_subtitulos() -> void:
	_cola.clear()
	_sub_t = 0.0
	_subtitulo.text = ""


func _process(delta: float) -> void:
	if _sub_t > 0.0:
		_sub_t -= delta
		if _sub_t <= 0.0:
			_subtitulo.text = ""
	if _sub_t <= 0.0 and not _cola.is_empty():
		var l: Array = _cola.pop_front()
		_subtitulo.text = ("%s: %s" % [l[0], l[1]]) if l[0] != "" else ("[ %s ]" % l[1])
		_sub_t = l[2]


func fundido(alfa: float, tiempo: float) -> void:
	var tw := create_tween()
	tw.tween_property(_negro, "color:a", alfa, maxf(tiempo, 0.01))
	await tw.finished


func destello() -> void:
	_blanco.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(_blanco, "color:a", 0.0, 0.6)


func cartel(t: String) -> void:
	_cartel.text = t
