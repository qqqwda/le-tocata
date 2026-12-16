extends Node
## Nico también se puede tomar una chela: con una lata del cooler en la mano, clic izquierdo (o Q).
## Cada chela que se toma es una que no se vende. Con cada una el mundo se tuerce un poco más:
## la cámara se mece, aparece el hipo, la vista se duplica (uniform `mareo` del post) y se camina
## chueco (jugador.mareo). Se pasa solo con el tiempo, y de golpe con el recuerdo.
## La crea juego.gd (borrachera.juego = self).

const MAX_CHELAS := 5
const FRASES := [
	"Ahhh. Baltazar heladita, la raja. La del pueblo.",
	"...Una más no le hace mal a nadie, po.",
	"¿El patio siempre estuvo chueco, weón?",
	"Te quiero harto, patio. Harto.",
	"Pato, weón... ¿erís tú el que mueve el suelo?",
]
## Las mismas en la Noche 2, que se toca en el living (no en el patio).
const FRASES_LIVING := [
	"Ahhh. Baltazar heladita, la raja. La del pueblo.",
	"...Una más no le hace mal a nadie, po.",
	"¿El living siempre estuvo chueco, weón?",
	"Te quiero harto, casa. Harto.",
	"Pato, weón... ¿erís tú el que mueve el suelo?",
]

var juego: Node
## Chelas en el cuerpo: sube 1 por chela y baja sola (una cada ~2,5 minutos).
var nivel := 0.0
var tomadas := 0
var _tomando := false
var _t := 0.0
var _hipo := 25.0
var _salto_hipo := 0.0
var _mareo_post := -1.0


func _ready() -> void:
	if not InputMap.has_action("beber"):
		InputMap.add_action("beber")
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("beber", clic)
		var q := InputEventKey.new()
		q.physical_keycode = KEY_Q
		InputMap.action_add_event("beber", q)


## 0 = sobrio, 1 = curado.
func mareo() -> float:
	return clampf(nivel / 4.0, 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("beber") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		intentar()


func intentar() -> void:
	var j: Node = juego.jugador
	if _tomando or juego._en_dialogo > 0 or j.bloqueado:
		return
	if not (j.cargado and juego._carga_tipo == "lata"):
		return
	if tomadas >= MAX_CHELAS:
		juego.hud.decir("Nico", "...No. Ya no más, weón. Hay cables enchufados.")
		return
	_tomar()


func _tomar() -> void:
	_tomando = true
	var j: Node = juego.jugador
	var lata: Node3D = j.cargado
	juego.sonido.efecto("lata_abre", null, -6.0)
	# La lata sube a la boca y se inclina.
	var tw := create_tween().set_parallel(true)
	tw.tween_property(lata, "position", Vector3(0.02, -0.1, -0.24), 0.35)
	tw.tween_property(lata, "rotation", Vector3(1.15, PI, 0), 0.35)
	var cab: Node3D = j.get_node("Cabeza")
	tw.tween_property(cab, "rotation:x", minf(cab.rotation.x + 0.35, 1.2), 0.5)
	await tw.finished
	await get_tree().create_timer(1.1).timeout
	if is_instance_valid(lata) and j.cargado == lata:
		j.cargado = null
		j.carga_pesada = false
		lata.queue_free()
		juego._carga_tipo = ""
	tomadas += 1
	nivel += 1.0
	var en_patio: bool = juego.noche == 1
	if en_patio:
		juego.hud.decir("Nico", FRASES[mini(tomadas, FRASES.size()) - 1])
	else:
		juego.hud.decir("Nico", FRASES_LIVING[mini(tomadas, FRASES_LIVING.size()) - 1])
	match tomadas:
		2:
			juego.hud.decir("Público", "¡Eso, Nico conchetumare! ¡Salud con Baltazar!")
		3:
			if en_patio:
				juego.hud.decir("Feña", "Nico, weón, ¿no estabai trabajando vo?")
			else:
				juego.hud.decir("Público", "Nico, weón, ¿no estabai trabajando vo?")
		4:
			juego.hud.decir("", "El patio se inclina un poco hacia la izquierda." if en_patio
				else "El living se inclina un poco hacia la izquierda.")
	_tomando = false


func _process(delta: float) -> void:
	if juego == null or juego.jugador == null:
		return
	_t += delta
	# El recuerdo (2001) le pasa la borrachera de golpe.
	if juego.fase >= juego.Fase.RECUERDO:
		nivel = 0.0
	nivel = maxf(0.0, nivel - delta / 150.0)
	var m := mareo()
	var j: Node = juego.jugador
	j.mareo = m
	var mp := snappedf(m, 0.01)
	if mp != _mareo_post and juego.post:
		_mareo_post = mp
		juego.post.set_shader_parameter("mareo", mp)
	# La cámara se mece (no durante un atropello, que maneja la cámara).
	var cam: Node3D = j.get_node_or_null("Cabeza/Camara")
	var volando: bool = juego.atropello != null and juego.atropello.volando
	if cam and not volando:
		cam.rotation.z = (sin(_t * 0.8) * 0.055 + sin(_t * 1.9) * 0.02) * m
		_salto_hipo = move_toward(_salto_hipo, 0.0, delta * 0.5)
		cam.position.y = _salto_hipo
	# Hipo.
	if m > 0.3 and not j.bloqueado:
		_hipo -= delta
		if _hipo <= 0.0:
			_hipo = randf_range(12.0, 28.0) / m
			_salto_hipo = 0.07
			juego.hud.decir("Nico", "¡hip!", 1.2)
