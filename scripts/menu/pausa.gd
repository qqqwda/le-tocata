extends CanvasLayer
## Menú de pausa (Esc): Continuar, Configuración, Volver al menú principal y Salir.
## La partida se guarda sola en puntos de control (inicio de la tarde y la once), así que
## "Volver al menú" avisa desde dónde se va a retomar.

const UI := preload("res://scripts/menu/estilo_ui.gd")
const PanelConfig := preload("res://scripts/menu/panel_config.gd")

## Texto del último punto de control (lo pone juego.gd).
var punto_de_control := ""

var _raiz: Control
var _caja: VBoxContainer
var _abierta := false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = UI.tema()
	_raiz.visible = false
	add_child(_raiz)
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.6)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(fondo)
	_caja = VBoxContainer.new()
	_caja.position = Vector2(220, 150)
	_caja.size = Vector2(200, 180)
	_caja.add_theme_constant_override("separation", 6)
	_raiz.add_child(_caja)
	UI.anclar(_caja)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("liberar_mouse"):
		get_viewport().set_input_as_handled()
		if _abierta:
			if _caja.visible:
				cerrar()
		else:
			abrir()


func abrir() -> void:
	_abierta = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_raiz.visible = true
	_opciones()


func cerrar() -> void:
	_abierta = false
	get_tree().paused = false
	_raiz.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _opciones() -> void:
	for n in _caja.get_children():
		n.queue_free()
	_caja.visible = true
	_caja.add_child(UI.etiqueta("PAUSA", 16, UI.VERDE))
	var seguir := UI.boton("Continuar", cerrar)
	_caja.add_child(seguir)
	_caja.add_child(UI.boton("Configuración", _config))
	_caja.add_child(UI.boton("Volver al menú principal", _al_menu))
	_caja.add_child(UI.boton("Salir del juego", get_tree().quit))
	if punto_de_control != "":
		_caja.add_child(UI.etiqueta("Último guardado: " + punto_de_control, 9, UI.GRIS))
	seguir.grab_focus.call_deferred()


func _config() -> void:
	_caja.visible = false
	var p := PanelConfig.new()
	p.position = Vector2(140, 50)
	_raiz.add_child(p)
	p.size = Vector2(360, 380)
	UI.anclar(p)
	p.cerrado.connect(_opciones)


func _al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://escenas/menu.tscn")
