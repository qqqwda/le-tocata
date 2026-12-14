extends Node3D
## Menú de inicio: de fondo, una tocata en el patio de noche (la banda toca, el público baila;
## sin sonido por ahora) con la cámara dando vueltas lento. Encima, la pantalla de título y
## el menú: Continuar, Nueva partida, Cargar partida, Configuración y Salir.

const UI := preload("res://scripts/menu/estilo_ui.gd")
const PanelConfig := preload("res://scripts/menu/panel_config.gd")
const Asistente := preload("res://scripts/demo/asistente.gd")
const Juego := preload("res://scripts/demo/juego.gd")

const PUBLICO: Array[Vector3] = [
	Vector3(-2.4, 0, 4.6), Vector3(-1.4, 0, 4.9), Vector3(-0.3, 0, 4.4), Vector3(0.8, 0, 4.8), Vector3(1.9, 0, 4.5),
	Vector3(-3.0, 0, 5.9), Vector3(-1.9, 0, 6.1), Vector3(-0.7, 0, 5.7), Vector3(0.5, 0, 6.2), Vector3(1.6, 0, 5.9),
	Vector3(2.8, 0, 6.4), Vector3(-2.5, 0, 7.4), Vector3(-0.2, 0, 7.6), Vector3(1.2, 0, 7.3), Vector3(3.2, 0, 8.6),
	Vector3(-3.8, 0, 8.9),
]

var _cam: Camera3D
var _t := 0.0
var _ui: Control
var _titulo: Control
var _pulsa: Label
var _menu: VBoxContainer
var _lateral: Control
var _negro: ColorRect
var _en_titulo := true
var _config: Node


func _ready() -> void:
	_config = get_node_or_null("/root/Config")
	_armar_mundo()
	_armar_ui()


# ================================================================ la tocata de fondo

func _armar_mundo() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	var juego := main.get_node_or_null("Juego")
	if juego:
		main.remove_child(juego)
		juego.free()
	var jugador := main.get_node_or_null("Jugador")
	if jugador:
		main.remove_child(jugador)
		jugador.free()
	add_child(main)
	var amb := main.get_node("Ambiente")
	amb.hora = 1  # NOCHE
	_cam = Camera3D.new()
	_cam.fov = 62.0
	add_child(_cam)
	_cam.make_current()
	# La banda.
	var estilos := [Asistente.Estilo.POLERON, Asistente.Estilo.METALERO, Asistente.Estilo.PUNK]
	for k in 3:
		var b := Asistente.new()
		b.estilo = estilos[k]
		b.mujer = k == 2
		b.sin_interaccion = true
		b.mirar_jugador = false
		b.position = Juego.BANDA_POS[k][1]
		b.rotation.y = Juego.BANDA_POS[k][2]
		b.instrumento = Juego.BANDA_POS[k][0]
		b.sentado = b.instrumento == Asistente.Instrumento.BATERIA
		main.add_child(b)
		b.tocando = true
	# El público.
	for i in PUBLICO.size():
		var a := Asistente.new()
		a.sin_interaccion = true
		a.mirar_jugador = false
		a.position = PUBLICO[i] + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
		a.mirar_a = Juego.MIRAR_ESCENARIO
		a.rotation.y = PI + randf_range(-0.3, 0.3)
		if i % 5 == 4:
			a.con_chela = true
		main.add_child(a)
		a.bailando = true


func _process(delta: float) -> void:
	_t += delta
	# Vuelta lenta por detrás del público, mirando al escenario.
	var ang := sin(_t * 0.06) * 0.55
	var r := 9.0
	var centro := Vector3(-0.2, 0, 2.6)
	_cam.position = centro + Vector3(sin(ang) * r, 2.3 + sin(_t * 0.11) * 0.3, cos(ang) * r)
	_cam.look_at(centro + Vector3(0, 1.3, 0))
	if _pulsa:
		_pulsa.visible = fmod(_t, 1.2) < 0.8


# ================================================================ interfaz

func _armar_ui() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.theme = UI.tema()
	capa.add_child(_ui)

	# Franja oscura a la izquierda para que se lea el menú.
	var franja := ColorRect.new()
	franja.color = Color(0, 0, 0, 0.45)
	_ui.add_child(franja)
	franja.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	franja.offset_right = 250

	_titulo = Control.new()
	_ui.add_child(_titulo)
	var t := UI.etiqueta("LE TOCATA", 40, UI.VERDE)
	t.position = Vector2(26, 60)
	t.add_theme_constant_override("outline_size", 6)
	_titulo.add_child(t)
	var s := UI.etiqueta("Santiago · invierno de 2006", 11, UI.BLANCO)
	s.position = Vector2(30, 110)
	_titulo.add_child(s)
	var s2 := UI.etiqueta("Noche 1: la primera de las últimas", 10, UI.GRIS)
	s2.position = Vector2(30, 126)
	_titulo.add_child(s2)

	_pulsa = UI.etiqueta("— PRESIONA ENTER —", 12, UI.BLANCO)
	_pulsa.position = Vector2(0, 400)
	_pulsa.size = Vector2(640, 20)
	_pulsa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(_pulsa)
	UI.anclar(_pulsa)

	var version := UI.etiqueta("demo v0.3", 9, UI.GRIS)
	version.position = Vector2(560, 460)
	version.size = Vector2(70, 14)
	_ui.add_child(version)
	UI.anclar(version)

	_menu = VBoxContainer.new()
	_menu.position = Vector2(30, 200)
	_menu.custom_minimum_size = Vector2(200, 0)
	_menu.add_theme_constant_override("separation", 6)
	_menu.visible = false
	_ui.add_child(_menu)

	_negro = ColorRect.new()
	_negro.color = Color(0, 0, 0, 1)
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_negro)
	create_tween().tween_property(_negro, "color:a", 0.0, 2.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if _en_titulo and (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		get_viewport().set_input_as_handled()
		_en_titulo = false
		_pulsa.queue_free()
		_pulsa = null
		_menu_principal()


func _limpiar_menu() -> void:
	for n in _menu.get_children():
		n.queue_free()
	if _lateral and is_instance_valid(_lateral):
		_lateral.queue_free()
	_lateral = null


func _menu_principal() -> void:
	_limpiar_menu()
	_menu.visible = true
	_titulo.visible = true
	var primero: Button = null
	var ultima: int = _config.ultima_partida() if _config else 0
	if ultima > 0:
		primero = UI.boton("Continuar", _cargar.bind(ultima))
		_menu.add_child(primero)
	var nueva := UI.boton("Nueva partida", _elegir_slot.bind(true))
	_menu.add_child(nueva)
	if primero == null:
		primero = nueva
	var cargar := UI.boton("Cargar partida", _elegir_slot.bind(false))
	cargar.disabled = ultima == 0
	_menu.add_child(cargar)
	_menu.add_child(UI.boton("Configuración", _abrir_config))
	_menu.add_child(UI.boton("Salir", get_tree().quit))
	primero.grab_focus.call_deferred()


func _elegir_slot(nueva: bool) -> void:
	_limpiar_menu()
	_menu.add_child(UI.etiqueta("NUEVA PARTIDA" if nueva else "CARGAR PARTIDA", 12, UI.VERDE))
	var primero: Button = null
	for s in range(1, _config.SLOTS + 1):
		var d: Dictionary = _config.info_partida(s)
		var texto := "Partida %d — vacía" % s
		if not d.is_empty():
			texto = "Partida %d — %s" % [s, d.get("lugar", "Noche 1")]
		var b := UI.boton(texto, _al_elegir_slot.bind(s, nueva, d.is_empty()))
		if not nueva and d.is_empty():
			b.disabled = true
		_menu.add_child(b)
		if not d.is_empty():
			var f := UI.etiqueta("     " + str(d.get("fecha", "")).replace("T", " "), 9, UI.GRIS)
			_menu.add_child(f)
		if primero == null and not b.disabled:
			primero = b
	var volver := UI.boton("Volver", _menu_principal)
	_menu.add_child(volver)
	(primero if primero else volver).grab_focus.call_deferred()


var _confirmar := 0


func _al_elegir_slot(s: int, nueva: bool, vacio: bool) -> void:
	if not nueva:
		_cargar(s)
		return
	if not vacio and _confirmar != s:
		_confirmar = s
		_menu.add_child(UI.etiqueta("La partida %d se va a borrar. Elígela de nuevo para confirmar." % s, 9, Color(1, 0.6, 0.4)))
		return
	_confirmar = 0
	_config.slot = s
	_config.pendiente = {}
	_config.borrar_partida(s)
	_empezar()


func _cargar(s: int) -> void:
	_config.slot = s
	_config.pendiente = _config.info_partida(s)
	_empezar()


func _empezar() -> void:
	_menu.visible = false
	var tw := create_tween()
	tw.tween_property(_negro, "color:a", 1.0, 1.2)
	await tw.finished
	get_tree().change_scene_to_file("res://main.tscn")


func _abrir_config() -> void:
	_menu.visible = false
	_titulo.visible = false
	var p := PanelConfig.new()
	p.position = Vector2(30, 40)
	_ui.add_child(p)
	_lateral = p
	p.cerrado.connect(_menu_principal)
