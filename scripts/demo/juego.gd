extends Node
## Director del demo "Le Tocata — Noche 1".
## Fases: INTRO → PREPARACION (atardecer) → TOCATA (noche) → RECUERDO (blanco y negro) → FINAL.

const Interactuable := preload("res://scripts/demo/interactuable.gd")
const Asistente := preload("res://scripts/demo/asistente.gd")
const Sintetizador := preload("res://scripts/demo/sintetizador.gd")
const Hud := preload("res://scripts/demo/hud.gd")
const Lluvia := preload("res://scripts/props/lluvia.gd")
const MAT_FLYER := preload("res://materiales/flyers/flyer_02_tocata_patio.tres")

enum Fase { INTRO, PREPARACION, TOCATA, RECUERDO, FINAL, TERMINADO }

const PRECIO := 1000
const LLEGADA := Vector3(16.0, 0.0, -11.4)
const FILA: Array[Vector3] = [Vector3(4.75, 0, -10.7), Vector3(4.75, 0, -11.5), Vector3(4.75, 0, -12.3)]
const PASILLO: Array[Vector3] = [Vector3(4.75, 0, -9.0), Vector3(4.75, 0, 0.8)]
const LUGARES: Array[Vector3] = [
	Vector3(-1.5, 0, 5.0), Vector3(0.5, 0, 5.4), Vector3(-0.4, 0, 6.8), Vector3(1.4, 0, 8.0),
	Vector3(-2.6, 0, 7.4), Vector3(-1.2, 0, 9.0), Vector3(0.8, 0, 9.8), Vector3(-3.0, 0, 10.6),
]
const FRENTE_ESCENARIO := Vector3(-0.2, 0, 3.6)
## Segundos desde que abre el portón en que llega cada persona. La 6ª es "el cabro mojado".
const LLEGADAS: Array[float] = [3.0, 15.0, 26.0, 44.0, 58.0, 82.0]
const CORTE_PROGRAMADO := 38.0
const SEG_BAJO_MAX := 15.0

const FRASES_PUBLICO: Array[String] = [
	"Wena, Nico. Toma, una luca justa.",
	"¿Ya empezó la banda?",
	"¿Queda chela en el cooler?",
	"Me dijeron que esta es la última vez que hacen tocatas aquí...",
	"Hola. ¿Aquí es la tocata?",
]
const COLORES_ROPA: Array[Color] = [
	Color(0.12, 0.12, 0.14), Color(0.45, 0.1, 0.12), Color(0.2, 0.28, 0.45),
	Color(0.35, 0.33, 0.3), Color(0.15, 0.3, 0.18),
]

var fase := Fase.INTRO
var plata := 0
var ruido := 0.0
var reclamos := 0
var luz := false
var enchufado := false
var volumen_alto := true
var t_tocata := 0.0

var jugador: CharacterBody3D
var ambiente: Node
var hud: CanvasLayer
var banda: Node3D
var lluvia: Node3D
var post: ShaderMaterial

var tablero: StaticBody3D
var zapatilla: StaticBody3D
var ampli: StaticBody3D
var porton: StaticBody3D
var flyer: StaticBody3D

var fila: Array = []
var adentro: Array = []
var _llegadas_hechas := 0
var _lugar_libre := 0
var _t_bajo := 0.0
var _corte_hecho := false
var _musica_bloqueada := false
var _niño_listo := false
var _figura: Node3D
var _puede_reiniciar := false

var banda_npcs: Array = []
var _luces_guirnalda: Array[Light3D] = []
var _luces_escenario: Array[Light3D] = []
var _luces_casa: Array[Light3D] = []
var _ampolletas: Array[MeshInstance3D] = []
var _mats_ampolletas: Array[Material] = []
var _mat_apagada := StandardMaterial3D.new()
var _led_tablero: OmniLight3D
var _luz_vecina: OmniLight3D
var _vecina: Node3D
var _lluvia_visual: Node3D


func _ready() -> void:
	var main := get_parent()
	jugador = main.get_node("Jugador")
	ambiente = main.get_node("Ambiente")
	post = (ambiente.get_node("Post_Proceso/Filtro") as ColorRect).material as ShaderMaterial

	hud = Hud.new()
	add_child(hud)

	banda = Sintetizador.new()
	banda.position = Vector3(0, 1.5, 2.0)
	main.add_child.call_deferred(banda)
	lluvia = Sintetizador.new()
	lluvia.modo = Sintetizador.Modo.LLUVIA
	lluvia.posicional = false
	add_child(lluvia)

	_mat_apagada.albedo_color = Color(0.12, 0.1, 0.08)
	_crear_interactuables(main)
	_crear_banda.call_deferred(main)
	_recolectar_luces.call_deferred(main)
	_intro.call_deferred()


# ---------------------------------------------------------------- armado

func _crear_interactuables(main: Node) -> void:
	tablero = _interactuable(main, Vector3(3.66, 1.7, -1.2), Vector3(0.25, 0.7, 0.5), "Subir el automático")
	tablero.usado.connect(_on_tablero)
	_led_tablero = OmniLight3D.new()
	_led_tablero.light_color = Color(1, 0.15, 0.1)
	_led_tablero.light_energy = 1.5
	_led_tablero.omni_range = 1.6
	_led_tablero.position = Vector3(3.55, 1.95, -1.2)
	main.add_child.call_deferred(_led_tablero)

	zapatilla = _interactuable(main, Vector3(1.3, 0.47, 0.6), Vector3(0.6, 0.3, 0.4), "Enchufar el alargador")
	zapatilla.activo = false
	zapatilla.usado.connect(_on_zapatilla)

	ampli = _interactuable(main, Vector3(2.0, 0.8, 1.2), Vector3(0.8, 0.9, 0.6), "Bajar el volumen")
	ampli.activo = false
	ampli.usado.connect(_on_ampli)

	porton = _interactuable(main, Vector3(4.8, 1.0, -10.0), Vector3(1.4, 2.0, 0.25), "Abrir el portón")
	porton.activo = false
	porton.usado.connect(_on_porton)

	_luz_vecina = OmniLight3D.new()
	_luz_vecina.light_color = Color(1, 0.85, 0.6)
	_luz_vecina.light_energy = 3.0
	_luz_vecina.omni_range = 4.0
	_luz_vecina.position = Vector3(7.9, 4.1, 6.8)
	_luz_vecina.visible = false
	main.add_child.call_deferred(_luz_vecina)

	# La vecina se asoma por la ventana que da al patio (casa de la derecha, patio.tscn).
	_vecina = Asistente.new()
	_vecina.estilo = Asistente.Estilo.VECINA
	_vecina.solo_busto = true
	_vecina.sin_interaccion = true
	_vecina.enojada = true
	_vecina.position = Vector3(8.3, 2.35, 6.8)
	_vecina.rotation.y = -PI * 0.5
	_vecina.visible = false
	main.add_child.call_deferred(_vecina)


## La banda en el escenario: baterista, vocalista con guitarra y bajista. Tocan cuando suena.
func _crear_banda(main: Node) -> void:
	var datos := [
		[Asistente.Instrumento.BATERIA, Vector3(-0.6, 0.4, 0.2), Asistente.Estilo.POLERON, 0.0],
		[Asistente.Instrumento.GUITARRA, Vector3(0.2, 0.4, 2.0), Asistente.Estilo.METALERO, 0.0],
		[Asistente.Instrumento.BAJO, Vector3(-1.75, 0.4, 1.65), Asistente.Estilo.PUNK, 0.35],
	]
	for d in datos:
		var b := Asistente.new()
		b.instrumento = d[0]
		b.estilo = d[2]
		b.sin_interaccion = true
		b.position = d[1]
		b.rotation.y = d[3]
		main.add_child(b)
		banda_npcs.append(b)


func _interactuable(main: Node, pos: Vector3, tam: Vector3, texto: String) -> StaticBody3D:
	var i := Interactuable.new()
	i.tam = tam
	i.texto = texto
	i.position = pos
	main.add_child.call_deferred(i)
	return i


func _recolectar_luces(main: Node) -> void:
	for n in main.get_node("Props/Guirnaldas").find_children("*", "Light3D", true, false):
		_luces_guirnalda.append(n)
	for n in main.get_node("Props/Guirnaldas").find_children("_gen_ampolleta*", "MeshInstance3D", true, false):
		_ampolletas.append(n)
		_mats_ampolletas.append(n.material_override)
	for n in main.get_node("Iluminacion/Escenario").find_children("*", "Light3D", true, false):
		_luces_escenario.append(n)
	for ruta in ["Iluminacion/Ampolleta_Porche/Luz", "Casa/Cocina/Luz_Cocina"]:
		var l := main.get_node_or_null(ruta)
		if l is Light3D:
			_luces_casa.append(l)
	_aplicar_luces(false, false)


func _aplicar_luces(guirnaldas: bool, escenario: bool) -> void:
	for l in _luces_guirnalda:
		l.visible = guirnaldas
	for i in _ampolletas.size():
		_ampolletas[i].material_override = _mats_ampolletas[i] if guirnaldas else _mat_apagada
	for l in _luces_escenario:
		l.visible = escenario
	for l in _luces_casa:
		l.visible = guirnaldas
	_led_tablero.visible = not guirnaldas and fase != Fase.FINAL


# ---------------------------------------------------------------- intro / preparación

func _intro() -> void:
	jugador.bloqueado = true
	ambiente.hora = 0  # ATARDECER
	hud.fundido(1.0, 0.0)
	hud.cartel("Santiago, 2006.\n\nLa casa de la abuela se vende en un mes.\nQuedan cinco tocatas.")
	await _esperar(5.0)
	hud.cartel("NOCHE 1")
	await _esperar(2.0)
	hud.cartel("")
	await hud.fundido(0.0, 2.0)
	fase = Fase.PREPARACION
	jugador.bloqueado = false
	hud.decir("Nico", "Ya. A armar antes que llegue la gente. Primero, la luz.", 3.5)


func _on_tablero() -> void:
	luz = true
	tablero.activo = false
	_aplicar_luces(true, enchufado or fase == Fase.TOCATA)
	if fase == Fase.PREPARACION:
		hud.decir("Nico", "Listo. Ahora el alargador del escenario.", 3.0)
		zapatilla.activo = true
	elif fase == Fase.TOCATA:
		if _musica_bloqueada:
			_aparece_flyer()
		else:
			hud.decir("Público", "¡Eeeeh! ¡Volvió la luz!", 2.5)
			_actualizar_musica()


func _on_zapatilla() -> void:
	enchufado = true
	zapatilla.activo = false
	_aplicar_luces(true, true)
	banda.sonando = true
	hud.decir("Baterista", "¡Probando, probando! Uno, dos... ¡Suena!", 3.0)
	hud.decir("Nico", "Falta abrir el portón de la entrada.", 3.0)
	porton.activo = true


func _on_porton() -> void:
	porton.queue_free()
	porton = null
	fase = Fase.TOCATA
	ambiente.hora = 1  # NOCHE
	ampli.activo = true
	hud.mostrar_stats(true)
	hud.decir("Nico", "Se abrió la tocata. Una luca la entrada. Que no se pase el ruido... la vecina llama a los pacos.", 5.0)


# ---------------------------------------------------------------- tocata

func _process(delta: float) -> void:
	_actualizar_prompt()
	var suena: bool = banda.sonando
	for b in banda_npcs:
		b.tocando = suena
	if _figura and is_instance_valid(_figura):
		_figura.tocando = suena
	match fase:
		Fase.TOCATA:
			_proceso_tocata(delta)
		Fase.FINAL:
			if _figura and jugador.global_position.distance_to(_figura.global_position) < 2.6:
				_final()
	hud.objetivo(_texto_objetivo())


func _actualizar_prompt() -> void:
	var a = jugador.apuntado
	hud.prompt(("[E] " + a.texto) if a != null and is_instance_valid(a) else "")


func _proceso_tocata(delta: float) -> void:
	t_tocata += delta
	var hora := 22 * 60 + int(t_tocata * 0.6)
	hud.stats("$%s" % _miles(plata), "%02d:%02d" % [(hora / 60) % 24, hora % 60], ruido)

	# Llegadas
	if _llegadas_hechas < LLEGADAS.size() and t_tocata >= LLEGADAS[_llegadas_hechas] and fila.size() < FILA.size():
		_llega_persona(_llegadas_hechas == LLEGADAS.size() - 1)
		_llegadas_hechas += 1

	# Paciencia de la fila
	for a in fila.duplicate():
		if a.especial:
			continue
		a.paciencia -= delta
		if a.paciencia <= 0.0:
			fila.erase(a)
			a.interactuable.activo = false
			a.ir_a([LLEGADA])
			a.llego.connect(a.queue_free, CONNECT_ONE_SHOT)
			hud.decir("", "Alguien se aburrió de esperar en el portón y se fue.", 3.0)
			_reordenar_fila()

	# Corte de luz programado
	if not _corte_hecho and t_tocata >= CORTE_PROGRAMADO and luz:
		_corte_hecho = true
		_cortar_luz()
		hud.decir("Público", "¡Uuuuuh! ¡Se cortó la luz!", 2.5)
		hud.decir("Nico", "Saltó el automático. Mucha carga pal alargador...", 3.0)

	# Ruido y volumen
	var musica: bool = banda.sonando
	if musica and volumen_alto:
		ruido += 2.4 * delta
	elif musica:
		ruido -= 7.0 * delta
		_t_bajo += delta
		if _t_bajo >= SEG_BAJO_MAX:
			hud.decir("Guitarrista", "¡Nico, súbele, hueón! ¡No se escucha nada!", 3.0)
			_set_volumen(true)
	else:
		ruido -= 5.0 * delta
	ruido = clampf(ruido, 0.0, 100.0)
	if ruido >= 100.0:
		_reclamo()

	for a in adentro:
		a.bailando = musica and not a.caminando()


func _llega_persona(especial: bool) -> void:
	var a := Asistente.new()
	if especial:
		a.especial = true
		a.estilo = Asistente.Estilo.POLERON
		a.altura = 0.85
		a.color_ropa = Color(0.16, 0.2, 0.28)
		a.color_piel = Color(0.62, 0.64, 0.68)
		a.velocidad = 1.1
	else:
		a.color_ropa = COLORES_ROPA[randi() % COLORES_ROPA.size()]
		a.altura = randf_range(0.95, 1.08)
	a.position = LLEGADA
	get_parent().add_child(a)
	a.interactuable.usado.connect(_cobrar.bind(a))
	fila.append(a)
	_reordenar_fila()


func _reordenar_fila() -> void:
	for i in fila.size():
		fila[i].ir_a([FILA[i]])
		fila[i].interactuable.activo = i == 0


func _cobrar(a) -> void:
	if fila.is_empty() or fila[0] != a:
		return
	fila.pop_front()
	a.interactuable.activo = false
	if a.especial:
		hud.decir("Cabro", "No ando con plata... pero el Pato dijo que yo podía entrar.", 4.0)
		hud.decir("Nico", "...¿El Pato?", 2.0)
		hud.decir("Cabro", "Dijo que hoy sí terminaban el tema.", 3.5)
		var ruta: Array = PASILLO.duplicate()
		ruta.append(FRENTE_ESCENARIO)
		a.ir_a(ruta)
		a.llego.connect(_niño_en_escenario.bind(a), CONNECT_ONE_SHOT)
	else:
		plata += PRECIO
		hud.decir("Asistente", FRASES_PUBLICO[randi() % FRASES_PUBLICO.size()], 3.0)
		var ruta: Array = PASILLO.duplicate()
		ruta.append(LUGARES[_lugar_libre % LUGARES.size()])
		a.mirar_a = Vector3(0, 0, 1.6)
		_lugar_libre += 1
		a.ir_a(ruta)
		adentro.append(a)
	_reordenar_fila()


func _on_ampli() -> void:
	_set_volumen(not volumen_alto)


func _set_volumen(alto: bool) -> void:
	volumen_alto = alto
	_t_bajo = 0.0
	banda.volumen_db = 0.0 if alto else -14.0
	ampli.texto = "Bajar el volumen" if alto else "Subir el volumen"


func _reclamo() -> void:
	reclamos += 1
	ruido = 35.0
	_luz_vecina.visible = true
	_vecina.visible = true
	get_tree().create_timer(6.0).timeout.connect(func():
		_luz_vecina.visible = false
		_vecina.visible = false)
	match reclamos:
		1:
			hud.decir("Vecina", "¡Bajen esa música, cabros de porquería! ¡Son las once de la noche!", 4.0)
		2:
			hud.decir("Vecina", "¡Última vez que les digo! ¡Voy a llamar a los carabineros!", 4.0)
		_:
			_perder()


func _cortar_luz() -> void:
	luz = false
	tablero.activo = true
	_aplicar_luces(false, false)
	_actualizar_musica()


func _actualizar_musica() -> void:
	banda.sonando = luz and enchufado and not _musica_bloqueada


# ---------------------------------------------------------------- lo raro

func _niño_en_escenario(a) -> void:
	await _esperar(2.5)
	if fase != Fase.TOCATA:
		return
	_musica_bloqueada = true
	_cortar_luz()
	a.queue_free()
	hud.limpiar_subtitulos()
	await _esperar(1.5)
	hud.decir("???", "...aquí siempre tocaba él.", 3.0)
	hud.decir("Nico", "¿Cabro? ...¿Dónde te metiste?", 3.0)


func _aparece_flyer() -> void:
	flyer = Interactuable.new()
	flyer.tam = Vector3(0.5, 0.15, 0.6)
	flyer.texto = "Recoger el papel"
	flyer.position = Vector3(1.0, 0.43, 0.95)
	var hoja := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.42)
	hoja.mesh = q
	hoja.material_override = MAT_FLYER
	hoja.rotation = Vector3(-PI * 0.5, 0.4, 0)
	flyer.add_child(hoja)
	flyer.usado.connect(_recuerdo)
	get_parent().add_child(flyer)
	hud.decir("Baterista", "Oye, Nico... ¿quién dejó eso en el escenario?", 3.5)
	hud.decir("Baterista", "Nadie se ha subido. Te lo juro.", 3.0)


func _recuerdo() -> void:
	fase = Fase.RECUERDO
	flyer.queue_free()
	jugador.bloqueado = true
	ampli.activo = false
	hud.mostrar_stats(false)
	hud.limpiar_subtitulos()
	hud.decir("", "Tocata en el patio. 14 de julio, 2001. Entrada liberada.", 3.0)
	await _esperar(3.0)
	await hud.fundido(1.0, 0.8)

	for a in fila + adentro:
		if is_instance_valid(a):
			a.queue_free()
	for b in banda_npcs:
		b.visible = false
	fila.clear()
	adentro.clear()
	post.set_shader_parameter("saturacion", 0.0)
	post.set_shader_parameter("grano", 0.18)
	post.set_shader_parameter("contraste", 1.35)
	_aplicar_luces(true, true)
	lluvia.sonando = true
	_lluvia_visual = Lluvia.new()
	get_parent().add_child(_lluvia_visual)
	_figura = _crear_figura()

	await hud.fundido(0.0, 1.5)
	await _linea("", "Llovía.", 2.5)
	await _linea("Pato", "Nico, está entrando agua al escenario. ¿Desenchufamos?", 4.0)
	await _linea("Nico", "Tranqui, es un alargador no más. Aguanta.", 3.5)
	await _linea("Pato", "...Ya po. Una más y nos vamos. El tema nuevo.", 3.5)
	_musica_bloqueada = false
	banda.sonando = true
	banda.volumen_db = 0.0
	await _esperar(4.0)

	hud.destello()
	banda.sonando = false
	_aplicar_luces(false, false)
	await hud.fundido(1.0, 0.05)
	lluvia.volumen_db = 6.0
	await _linea("Nico", "Yo enchufé todo a ese alargador.", 4.0)
	await _linea("Nico", "Nunca terminamos el tema.", 3.5)
	lluvia.sonando = false
	if _lluvia_visual:
		_lluvia_visual.queue_free()
		_lluvia_visual = null

	ambiente.restaurar_post()
	fase = Fase.FINAL
	_aplicar_luces(false, true)
	banda.velocidad = 0.55
	banda.sonando = true
	jugador.bloqueado = false
	await hud.fundido(0.0, 2.5)
	hud.decir("", "No queda nadie en el patio. La banda sigue sonando.", 4.0)


func _crear_figura() -> Node3D:
	var f := Asistente.new()
	f.color_ropa = Color(0.1, 0.1, 0.11)
	f.color_piel = Color(0.55, 0.55, 0.57)
	f.altura = 1.05
	f.estilo = Asistente.Estilo.METALERO
	f.instrumento = Asistente.Instrumento.GUITARRA
	f.sin_interaccion = true
	f.position = Vector3(0.2, 0.4, 2.0)
	f.rotation.y = 0.0  # mirando al patio (+z)
	get_parent().add_child(f)
	return f


# ---------------------------------------------------------------- finales

func _final() -> void:
	fase = Fase.TERMINADO
	banda.sonando = false
	_aplicar_luces(false, false)
	jugador.bloqueado = true
	await hud.fundido(1.0, 0.05)
	hud.limpiar_subtitulos()
	await _esperar(2.0)
	hud.decir("Pato", "Te estaba esperando pa terminar el tema.", 4.0)
	await _esperar(4.5)
	hud.cartel("LE TOCATA\n\nNoche 1 de 5\nRecaudado: $%s\n\nFIN DEL DEMO" % _miles(plata))
	await _esperar(3.0)
	_puede_reiniciar = true
	hud.prompt("[E] Jugar de nuevo")


func _perder() -> void:
	fase = Fase.TERMINADO
	banda.sonando = false
	jugador.bloqueado = true
	hud.mostrar_stats(false)
	hud.decir("", "Se escuchan sirenas en la esquina.", 3.0)
	await hud.fundido(1.0, 2.5)
	hud.cartel("Llegaron los carabineros.\nSe acabó la tocata.\n\nRecaudado: $%s" % _miles(plata))
	await _esperar(3.0)
	_puede_reiniciar = true
	hud.prompt("[E] Intentar de nuevo")


func _unhandled_input(event: InputEvent) -> void:
	if _puede_reiniciar and event.is_action_pressed("interactuar"):
		get_tree().reload_current_scene()


# ---------------------------------------------------------------- utilidades

func _texto_objetivo() -> String:
	match fase:
		Fase.PREPARACION:
			if not luz:
				return "Sube el automático (tablero de la cocina)"
			if not enchufado:
				return "Enchufa el alargador en el escenario"
			return "Abre el portón de la entrada (pasillo del costado)"
		Fase.TOCATA:
			if not luz:
				return "¡Se cortó la luz! Sube el automático en la cocina"
			if flyer and is_instance_valid(flyer):
				return "Hay un papel en el escenario..."
			if not fila.is_empty():
				return "Hay gente en el portón: cóbrales la entrada"
			if ruido > 70.0:
				return "¡Mucho ruido! Baja el volumen del amplificador"
			return "Cuida la tocata: cobra la entrada y controla el ruido"
		Fase.FINAL:
			return "Sube al escenario"
	return ""


func _linea(quien: String, texto: String, dur: float) -> void:
	hud.decir(quien, texto, dur)
	await _esperar(dur)


func _esperar(seg: float) -> void:
	await get_tree().create_timer(seg).timeout


func _miles(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
