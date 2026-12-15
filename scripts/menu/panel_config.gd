extends PanelContainer
## Panel de configuración de video y controles (lo usan el menú de inicio y la pausa).
## Cada cambio se aplica al tiro y se guarda en user://config.cfg. Esc o "Volver" cierra.

const UI := preload("res://scripts/menu/estilo_ui.gd")

signal cerrado

var _primero: Control


func _ready() -> void:
	theme = UI.tema()
	var c := get_node("/root/Config")
	# Con desplazamiento: video, audio y controles no caben en 480 líneas.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(390, 396)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(caja)
	caja.add_child(UI.etiqueta("CONFIGURACIÓN", 13, UI.VERDE))
	caja.add_child(UI.etiqueta("Video", 10, UI.GRIS))
	_primero = _opcion(caja, "Pantalla completa", ["No", "Sí"], 1 if c.pantalla_completa else 0,
		func(i): c.pantalla_completa = i == 1)
	_opcion(caja, "Tamaño de ventana", c.NOMBRES_TAMANO, c.tamano, func(i): c.tamano = i)
	_opcion(caja, "Escalado", c.NOMBRES_ESCALA, c.escala, func(i): c.escala = i)
	_opcion(caja, "Sincronización vertical", ["No", "Sí"], 1 if c.vsync else 0, func(i): c.vsync = i == 1)
	_opcion(caja, "Límite de cuadros", c.NOMBRES_FPS, c.limite_fps, func(i): c.limite_fps = i)
	_opcion(caja, "Sombras", c.NOMBRES_SOMBRAS, c.sombras, func(i): c.sombras = i)
	_opcion(caja, "Niebla volumétrica", ["No", "Sí"], 1 if c.niebla else 0, func(i): c.niebla = i == 1)
	_deslizador(caja, "Brillo", 0.6, 1.6, c.brillo, func(v): c.brillo = v)
	_deslizador(caja, "Grano de película", 0.0, 2.0, c.grano, func(v): c.grano = v)
	caja.add_child(UI.etiqueta("Audio", 10, UI.GRIS))
	_deslizador(caja, "Volumen general", 0.0, 1.0, c.vol_general, func(v): c.vol_general = v)
	_deslizador(caja, "Música", 0.0, 1.0, c.vol_musica, func(v): c.vol_musica = v)
	_deslizador(caja, "Ambiente", 0.0, 1.0, c.vol_ambiente, func(v): c.vol_ambiente = v)
	_deslizador(caja, "Efectos", 0.0, 1.0, c.vol_efectos, func(v): c.vol_efectos = v)
	_deslizador(caja, "Voces de diálogo", 0.0, 1.0, c.vol_voces, func(v): c.vol_voces = v)
	_deslizador(caja, "Voces en la tocata", 0.0, 15.0, c.voz_tocata_db, func(v): c.voz_tocata_db = v, "+%.0f dB")
	_deslizador(caja, "Bajar entorno al hablar", 0.0, 20.0, c.bajar_al_hablar_db, func(v): c.bajar_al_hablar_db = v, "-%.0f dB")
	caja.add_child(UI.etiqueta("Controles", 10, UI.GRIS))
	_deslizador(caja, "Campo de visión", 60.0, 95.0, c.fov, func(v): c.fov = v)
	_deslizador(caja, "Sensibilidad del mouse", 0.3, 2.5, c.sensibilidad, func(v): c.sensibilidad = v)
	_opcion(caja, "Invertir eje Y", ["No", "Sí"], 1 if c.invertir_y else 0, func(i): c.invertir_y = i == 1)
	var volver := UI.boton("Volver", _cerrar)
	caja.add_child(volver)
	_primero.grab_focus.call_deferred()


func _fila(caja: VBoxContainer, texto: String) -> HBoxContainer:
	var f := HBoxContainer.new()
	var l := UI.etiqueta(texto)
	l.custom_minimum_size.x = 190
	f.add_child(l)
	caja.add_child(f)
	return f


func _opcion(caja: VBoxContainer, texto: String, opciones: Array, actual: int, al_cambiar: Callable) -> Control:
	var f := _fila(caja, texto)
	var o := OptionButton.new()
	for t in opciones:
		o.add_item(t)
	o.selected = actual
	o.custom_minimum_size.x = 150
	o.item_selected.connect(func(i):
		al_cambiar.call(i)
		_aplicar())
	o.mouse_entered.connect(o.grab_focus)
	f.add_child(o)
	return o


func _deslizador(caja: VBoxContainer, texto: String, minimo: float, maximo: float, actual: float, al_cambiar: Callable, formato := "%.2f") -> void:
	var f := _fila(caja, texto)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = (maximo - minimo) / 40.0
	s.value = actual
	s.custom_minimum_size = Vector2(110, 14)
	s.focus_mode = Control.FOCUS_ALL
	var valor := UI.etiqueta(formato % actual, 10, UI.GRIS)
	s.value_changed.connect(func(v):
		al_cambiar.call(v)
		valor.text = formato % v
		_aplicar())
	s.mouse_entered.connect(s.grab_focus)
	f.add_child(s)
	f.add_child(valor)


func _aplicar() -> void:
	var c := get_node("/root/Config")
	c.aplicar()
	c.guardar()


func _cerrar() -> void:
	cerrado.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("liberar_mouse"):
		get_viewport().set_input_as_handled()
		_cerrar()
