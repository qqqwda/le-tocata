extends Node
## Director del demo "Le Tocata — Noche 1" (~1 hora).
##
## INTRO → TARDE (tareas libres por el barrio) → BANDA (llega la Jauría, se entran los equipos)
## → PRUEBA (luz, alargador, prueba de sonido) → CENA (once con la abuela, cae la noche)
## → TOCATA (Cables Pelaos) → ENTRETIEMPO → TOCATA2 (Jauría) → RECUERDO → FINAL.
##
## Las decisiones cambian la noche: el kuchen hace amiga a la vecina (más tolerancia y te
## defiende ante los carabineros), el alargador nuevo evita los cortes de luz, y el cuaderno
## del Pato cambia el final.

const Interactuable := preload("res://scripts/demo/interactuable.gd")
const Asistente := preload("res://scripts/demo/asistente.gd")
const Sintetizador := preload("res://scripts/demo/sintetizador.gd")
const Hud := preload("res://scripts/demo/hud.gd")
const Lluvia := preload("res://scripts/props/lluvia.gd")
const Calle := preload("res://scripts/demo/calle.gd")
const AmbienteSonoro := preload("res://scripts/demo/ambiente_sonoro.gd")
const SonidoMundo := preload("res://scripts/demo/sonido_mundo.gd")
const Absurdos := preload("res://scripts/demo/absurdos.gd")
const Atropello := preload("res://scripts/demo/atropello.gd")
const Borrachera := preload("res://scripts/demo/borrachera.gd")
const EscenasTocata := preload("res://scripts/demo/escenas_tocata.gd")
const Senales := preload("res://scripts/demo/senales.gd")
const Pausa := preload("res://scripts/menu/pausa.gd")
const Quiltro := preload("res://scripts/barrio/quiltro.gd")
const MICRO := preload("res://scripts/barrio/micro.gd")
const SHADER_PSX := preload("res://shaders/psx.gdshader")
const MAT_FLYER := preload("res://materiales/flyers/flyer_02_tocata_patio.tres")

enum Fase { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }

const PRECIO := 1000
const PRECIO_CHELA := 1000
const PLATA_INICIAL := 12000

# ---------------------------------------------------------------- lugares
const LLEGADA := Vector3(16.0, 0.0, -11.4)
const FILA: Array[Vector3] = [Vector3(4.75, 0, -10.7), Vector3(4.75, 0, -11.5), Vector3(4.75, 0, -12.3)]
const PASILLO: Array[Vector3] = [Vector3(4.75, 0, -9.0), Vector3(4.75, 0, 0.8)]
const LUGARES: Array[Vector3] = [
	Vector3(-1.5, 0, 5.0), Vector3(0.5, 0, 5.4), Vector3(-0.4, 0, 6.8), Vector3(1.4, 0, 8.0),
	Vector3(-2.6, 0, 7.4), Vector3(-1.2, 0, 9.0), Vector3(0.8, 0, 9.8), Vector3(-3.0, 0, 10.6),
	Vector3(-3.8, 0, 5.6), Vector3(1.9, 0, 4.6), Vector3(-0.2, 0, 11.6), Vector3(-4.2, 0, 8.8),
	Vector3(2.6, 0, 10.4), Vector3(-1.9, 0, 12.4), Vector3(0.9, 0, 12.0), Vector3(-3.0, 0, 3.9),
]
const FRENTE_ESCENARIO := Vector3(-0.2, 0, 3.6)
const ESCENARIO := Vector3(-0.2, 0.4, 1.4)
const MIRAR_ESCENARIO := Vector3(0, 0, 1.6)
const COOLER := Vector3(2.05, 0, 6.6)
const ABUELA_SILLA := Vector3(1.13, 0.42, -3.3)
const INICIO_JUGADOR := Vector3(2.75, 0.42, -1.4)
const DON_TITO := Vector3(-28.0, 0, -19.85)
const DON_LUCHO := Vector3(4.0, 0, -19.85)
const CARMEN := Vector3(13.6, 0, -9.45)
const TARRO := Vector3(-1.7, 0, -10.55)
const PILA_SILLAS := Vector3(-5.2, 0, 14.4)
const CAJA_CABLES := Vector3(-5.85, 0.2, 13.4)
const CAJA_PATO := Vector3(-5.9, 1.15, 14.3)
const BASURA: Array[Vector3] = [
	Vector3(-3.5, 0, 3.2), Vector3(2.8, 0, 4.2), Vector3(-0.8, 0, 11.5), Vector3(3.6, 0, 12.4),
	Vector3(-4.8, 0, 9.6), Vector3(0.9, 0, 13.8), Vector3(-2.2, 0, 5.6), Vector3(4.9, 0, -5.0),
]
## Postes y paradero de la vereda de enfrente donde se pegan los flyers.
const POSTES_FLYER: Array[Vector3] = [
	Vector3(-44, 1.65, -18.52), Vector3(-22, 1.65, -18.52), Vector3(0.3, 1.65, -18.52),
	Vector3(22, 1.65, -18.52), Vector3(44, 1.65, -18.52), Vector3(-9.6, 1.4, -18.2),
]
const BANDA_POS: Array = [
	[Asistente.Instrumento.BATERIA, Vector3(-0.6, 0.4, 0.2), 0.0],
	[Asistente.Instrumento.GUITARRA, Vector3(0.2, 0.4, 2.0), 0.0],
	[Asistente.Instrumento.BAJO, Vector3(-1.75, 0.4, 1.65), 0.35],
]

# ---------------------------------------------------------------- tiempos (segundos reales)
const DURACION_SET := 540.0
const DURACION_ENTRETIEMPO := 300.0
const LLEGADAS_1: Array[float] = [5.0, 22.0, 40.0, 60.0, 85.0, 110.0, 140.0, 175.0, 215.0, 260.0]
const LLEGADAS_2: Array[float] = [20.0, 60.0, 105.0, 150.0, 190.0, 240.0]
const CORTES_VIEJO_1: Array[float] = [130.0, 300.0, 450.0]
const CORTES_NUEVO_1: Array[float] = [300.0]
const CORTES_VIEJO_2: Array[float] = [140.0]
const T_RATA := 330.0
const T_PERRO := 90.0
const T_PACOS := 200.0
const T_CABRO := 330.0
const SEG_BAJO_MAX := 15.0

const FRASES_COBRO: Array[String] = [
	"Wena, Nico. Toma, una luca justa.",
	"¿Ya empezó la banda?",
	"Vengo por la oveja del flyer, jaja.",
	"Me dijeron que esta es la última vez que hacen tocatas aquí...",
	"Hola. ¿Aquí es la tocata?",
	"¿Tocan los Cables Pelaos? Los vi en el Galpón.",
	"Toma. Pero sin vuelto, que es lo último que me queda.",
	"¡Nico! Cuánto tiempo, weón.",
]
const CONVERSAS: Array[String] = [
	"La raja la tocata, Nico. Esto no se encuentra en ningún lado.",
	"¿Es verdad que venden la casa? Qué pena, weón.",
	"Yo vine en el 2001. Esa noche llovía tanto...",
	"¿Cachaste la oveja del flyer? Está pegada en todo el barrio.",
	"El baño está ocupado hace rato. Creo que alguien se quedó dormido.",
	"Dicen que el Pato todavía se aparece en las tocatas. Puras weás.",
	"Los Cables Pelaos suenan como una licuadora. Me encanta, conchetumare.",
	"Mañana tengo prueba de cálculo. Me importa un pico.",
	"¿A qué hora toca la Jauría?",
	"Tu abuela es la raja. Me pasó un pan con palta por la ventana.",
	# Guiños del 2006.
	"¿Fuiste a ver a Tronic el otro día? Yo quedé sin voz. Bueno, como siempre.",
	"Mi hermana chica está obsesionada con Gufi. Tiene el polerón y todo.",
	"Estuvimos tres semanas en toma en el liceo. Mi vieja todavía no me habla.",
	"¿Viste a los pingüinos en la tele? Medio Chile marchando con uniforme.",
	"Sácame una foto pal fotolog. No, de este lado. No, de este otro.",
	"Dicen que el próximo año sacan las micros amarillas. Van a poner unas articuladas.",
	"Los pokemones de la plaza me miraron feo. Yo con mi chasquilla también los miré feo.",
	"¿Alguien tiene saldo? Tengo que mandar un mensaje y me quedan cero pesos, weón.",
	"Este tema me lo grabé en un cassette de la radio. Con el locutor hablando encima.",
	"Mi viejo dice que esto es puro ruido. Mi viejo escucha Los Prisioneros en loop.",
	"Me salió más caro el completo que la entrada. Y el completo culiao estaba malo.",
]

var fase := Fase.INTRO
var plata := PLATA_INICIAL
var recaudado_entradas := 0
var recaudado_chelas := 0
var ruido := 0.0
var reclamos := 0
var luz := false
var enchufado := false
var volumen_alto := true
var t_fase := 0.0
var reloj := 17.0 * 60.0 + 30.0  # minutos

# Decisiones e inventario.
var bolsillo: Array[String] = []
var tiene_pan := false
var tiene_kuchen := false
var pan_entregado := false
var vecina_amiga := false
var hablo_con_carmen := false
var alargador_nuevo := false
var cuaderno := false
## Objetos de la casa ya revisados (lore).
var recuerdos_casa: Dictionary = {}
## Lo raro de la noche (ver _proceso_raro).
var sonidos: Node
var sonido: Node  # sonido_mundo.gd: ambiente real, perros, autos, pasos y efectos
var absurdos: Node
var atropello: Node  # atropello.gd: si la micro o el auto pasan a llevar a Nico, vuela
var borrachera: Node  # borrachera.gd: Nico se puede tomar las chelas del cooler
var escenas: Node  # escenas_tocata.gd: la Cata del fotolog y la pareja del pasillo
var pausa: CanvasLayer
## Partida a retomar (la deja el menú en Config.pendiente).
var _retomar: Dictionary = {}
var _sombra_ventana: Node3D
var _sombra_pasaje: Node3D
var _t_visto := 0.0
var _momento_raro := false
var _t_raro := 0.0
var _puerta_abierta := false
var vio_caja_pato := false
var flyers_en_mano := 0
var flyers_pegados := 0
var sillas_puestas := 0
var basura_recogida := 0
var basura_botada := false
var chelas_compradas := false
var chelas := 0
var hielo := false
var cooler_listo := 0
var equipos := 0
var repuso_chelas := false
var vio_oveja := false
## Qué noche se juega (juego.gd es la Noche 1; noche2.gd hereda de aquí).
var noche := 1
## Lo que pasa a la noche siguiente: cómo terminó con el Rata (-1 no lo encaró, 0 le cobró,
## 1 lo dejó quedarse, 2 lo echó), si la Cata le sacó la foto y cuántas se tomó.
var rata_trato := -1
var cata_foto := false
## Cómo terminó la pelea de la Fran y el Bastián en el pasillo (escenas_tocata.gd): -1 no se vio,
## 0 Nico los calmó, 1 le dio la razón a la Fran (o se fueron cada uno por su lado), 2 les pasó una
## chela. La Noche 2 los trae de vuelta según esto (escenas_n2.gd).
var pareja := -1
var tomadas := 0

## Para la prueba automática: acorta todos los tiempos.
var rapido := false
var _k := 1.0

var jugador: CharacterBody3D
var ambiente: Node
var hud: CanvasLayer
var banda: Node3D
var lluvia: Node3D
var post: ShaderMaterial
var main: Node
var casa: Node

var inter := {}
var tablero: StaticBody3D
var zapatilla: StaticBody3D
var ampli: StaticBody3D
var porton: StaticBody3D
var flyer: StaticBody3D

var fila: Array = []
var adentro: Array = []
var pedidos: Array = []
var _llegadas_hechas := 0
var _lugar_libre := 0
var _t_bajo := 0.0
var _cortes_hechos := 0
var _musica_bloqueada := false
var _figura: Node3D
var _puede_reiniciar := false
var _carga_tipo := ""
var _en_dialogo := 0
var _conversadores: Array[Node3D] = []
var _prox_pedido := 60.0
var _evento_rata := false
var _evento_perro := false
var _evento_pacos := false
var _cabro_llego := false
var _volumen_forzado := 0.0
var _tolerancia := 1.0

var abuela: Node3D
var don_tito: Node3D
var don_lucho: Node3D
var carmen: Node3D
var jauria: Array = []
var cables: Array = []
var vale: Node3D
var _perro: Node3D
var _luces_guirnalda: Array[Light3D] = []
var _luces_escenario: Array[Light3D] = []
var _luces_casa: Array[Light3D] = []
var _ampolletas: Array[MeshInstance3D] = []
var _mats_ampolletas: Array[Material] = []
var _mat_apagada := StandardMaterial3D.new()
var _led_tablero: OmniLight3D
var _luz_vecina: OmniLight3D
var _vecina_ventana: Node3D
var _lluvia_visual: Node3D
var _mats := {}


func _ready() -> void:
	main = get_parent()
	_k = 0.08 if rapido else 1.0
	jugador = main.get_node("Jugador")
	ambiente = main.get_node("Ambiente")
	casa = main.get_node("Detalles_Casa")
	post = (ambiente.get_node("Post_Proceso/Filtro") as ColorRect).material as ShaderMaterial

	hud = Hud.new()
	add_child(hud)
	sonidos = AmbienteSonoro.new()
	add_child(sonidos)
	sonido = SonidoMundo.new()
	sonido.jugador = jugador
	sonido.ambiente = ambiente
	sonido.barrio = main.get_node_or_null("Barrio")
	sonido.juego = self
	add_child(sonido)
	pausa = Pausa.new()
	add_child(pausa)
	var cfg := get_node_or_null("/root/Config")
	if cfg and not rapido:
		_retomar = cfg.pendiente
		cfg.pendiente = {}
	absurdos = Absurdos.new()
	absurdos.juego = self
	add_child(absurdos)
	atropello = Atropello.new()
	atropello.juego = self
	add_child(atropello)
	borrachera = Borrachera.new()
	borrachera.juego = self
	add_child(borrachera)
	escenas = EscenasTocata.new()
	escenas.juego = self
	add_child(escenas)
	var senales := Senales.new()
	senales.juego = self
	add_child(senales)
	if rapido:
		hud.escala_tiempo = 0.04
		hud.auto_elegir = 0
		hud.auto_avanzar = true

	banda = Sintetizador.new()
	banda.position = Vector3(0, 1.5, 2.0)
	main.add_child.call_deferred(banda)
	lluvia = Sintetizador.new()
	lluvia.modo = Sintetizador.Modo.LLUVIA
	lluvia.posicional = false
	add_child(lluvia)

	_mat_apagada.albedo_color = Color(0.12, 0.1, 0.08)
	jugador.accion_libre.connect(_on_accion_libre)
	_armar.call_deferred()


func _armar() -> void:
	_crear_interactuables()
	_crear_casa()
	var calle := Calle.new()
	calle.name = "Gente_Calle"
	calle.juego = self
	main.add_child.call_deferred(calle)
	_crear_personajes()
	_recolectar_luces()
	_preparar_escenario()
	_empezar()


## Arranca la noche según la partida a retomar. Cada noche reemplaza esta función.
func _empezar() -> void:
	match str(_retomar.get("punto", "")):
		"noche":
			_retomar_noche()
		"tocata":
			_atajo_tocata()
		"tarde":
			_retomar_tarde()
		_:
			_intro()


# ================================================================ armado

func _mat(c: Color, emision := 0.0) -> ShaderMaterial:
	var clave := "%s%s" % [c, emision]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SHADER_PSX
		m.set_shader_parameter("color_base", c)
		if emision > 0.0:
			m.set_shader_parameter("color_emision", c)
			m.set_shader_parameter("energia_emision", emision)
		_mats[clave] = m
	return _mats[clave]


func _malla(padre: Node3D, malla: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	padre.add_child(mi)
	return mi


func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	return _malla(padre, b, mat, pos, rot)


func _cil(padre: Node3D, pos: Vector3, r: float, alto: float, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = alto
	c.radial_segments = 8
	c.rings = 1
	return _malla(padre, c, mat, pos, rot)


## Interactuable con nombre (queda en `inter`).
func _inter(nombre: String, pos: Vector3, tam: Vector3, texto: String, accion: Callable, activo := true) -> StaticBody3D:
	var i := Interactuable.new()
	i.name = nombre
	i.tam = tam
	i.texto = texto
	i.activo = activo
	i.position = pos
	i.usado.connect(accion)
	main.add_child(i)
	inter[nombre] = i
	return i


func _crear_interactuables() -> void:
	tablero = _inter("tablero", Vector3(3.66, 1.7, -1.2), Vector3(0.25, 0.7, 0.5), "Subir el automático", _on_tablero, false)
	_led_tablero = OmniLight3D.new()
	_led_tablero.light_color = Color(1, 0.15, 0.1)
	_led_tablero.light_energy = 1.5
	_led_tablero.omni_range = 1.6
	_led_tablero.position = Vector3(3.55, 1.95, -1.2)
	main.add_child(_led_tablero)
	zapatilla = _inter("zapatilla", Vector3(1.3, 0.47, 0.6), Vector3(0.6, 0.3, 0.4), "Enchufar el alargador", _on_zapatilla, false)
	ampli = _inter("ampli", Vector3(2.0, 0.8, 1.2), Vector3(0.8, 0.9, 0.6), "Bajar el volumen", _on_ampli, false)
	porton = _inter("porton", Vector3(4.8, 1.0, -10.0), Vector3(1.4, 2.0, 0.25), "Abrir la tocata", _on_porton, false)

	_inter("pila_sillas", PILA_SILLAS + Vector3(0, 0.5, 0), Vector3(0.6, 1.0, 0.6), "Sacar una silla", _on_pila_sillas)
	_inter("caja_cables", CAJA_CABLES, Vector3(0.6, 0.5, 0.5), "Revisar la caja de cables", _on_caja_cables)
	_inter("caja_pato", CAJA_PATO, Vector3(0.5, 0.4, 0.5), "Abrir la caja que dice PATO", _on_caja_pato)
	_inter("cooler", COOLER + Vector3(0, 0.35, 0), Vector3(0.8, 0.7, 0.55), "Cooler (vacío)", _on_cooler)
	_inter("tarro", TARRO + Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.7), "Tarro de basura", _on_tarro)

	# Los flyers, sobre la mesa plegable.
	var f := _inter("flyers", Vector3(3.4, 0.82, 6.5), Vector3(0.4, 0.15, 0.4), "Tomar los flyers", _on_tomar_flyers)
	for k in 3:
		var hoja := _malla(f, _quad(Vector2(0.21, 0.3)), MAT_FLYER, Vector3(k * 0.02, -0.05 + k * 0.004, k * 0.015), Vector3(-PI * 0.5, 0.2 * k, 0))
		hoja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for i in POSTES_FLYER.size():
		_inter("poste_%d" % i, POSTES_FLYER[i], Vector3(0.6, 1.0, 0.5), "Pegar un flyer", _on_poste.bind(i), false)

	# Basura del patio.
	for i in BASURA.size():
		var b := _inter("basura_%d" % i, BASURA[i] + Vector3(0, 0.1, 0), Vector3(0.4, 0.3, 0.4), "Recoger la basura", _on_basura.bind(i))
		_visual_basura(b, i)

	_luz_vecina = OmniLight3D.new()
	_luz_vecina.light_color = Color(1, 0.85, 0.6)
	_luz_vecina.light_energy = 3.0
	_luz_vecina.omni_range = 4.0
	_luz_vecina.position = Vector3(7.9, 4.1, 6.8)
	_luz_vecina.visible = false
	main.add_child(_luz_vecina)


func _quad(tam: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = tam
	return q


func _visual_basura(padre: Node3D, i: int) -> void:
	var v := Node3D.new()
	v.position.y = -0.1
	padre.add_child(v)
	match i % 4:
		0:  # Lata aplastada.
			_cil(v, Vector3(0, 0.03, 0), 0.033, 0.07, _mat(Color(0.7, 0.68, 0.6)), Vector3(PI * 0.5, 0.6, 0))
		1:  # Botella.
			_cil(v, Vector3(0, 0.04, 0), 0.035, 0.24, _mat(Color(0.2, 0.4, 0.2)), Vector3(PI * 0.5, -0.4, 0))
		2:  # Bolsa de papas.
			_caja(v, Vector3(0, 0.015, 0), Vector3(0.15, 0.03, 0.2), _mat(Color(0.85, 0.3, 0.1)), Vector3(0, 0.7, 0))
		_:  # Cajetilla y colillas.
			_caja(v, Vector3(0, 0.02, 0), Vector3(0.05, 0.03, 0.09), _mat(Color(0.85, 0.85, 0.8)), Vector3(0, 0.3, 0))
			for k in 3:
				_cil(v, Vector3(0.08 + k * 0.03, 0.005, 0.04 - k * 0.05), 0.006, 0.03, _mat(Color(0.9, 0.7, 0.4)), Vector3(PI * 0.5, k, 0))


## Objeto que se puede tomar y llevar en las manos.
func _cargable(tipo: String, pos: Vector3, rot_y := 0.0) -> StaticBody3D:
	var i := Interactuable.new()
	i.tam = Vector3(0.7, 0.8, 0.7)
	i.position = pos + Vector3(0, 0.4, 0)
	i.rotation.y = rot_y
	var v := _visual_carga(tipo)
	v.name = "Visual"
	v.position.y = -0.4
	i.add_child(v)
	var textos := {"silla": "Tomar la silla", "pack": "Tomar las chelas", "hielo": "Tomar el hielo",
		"basura": "Tomar la bolsa de basura", "bombo": "Tomar el bombo", "ampli": "Tomar el ampli del bajo",
		"estuche": "Tomar el estuche de la guitarra"}
	i.texto = textos.get(tipo, "Tomar")
	i.usado.connect(_tomar.bind(i, tipo))
	i.set_meta("tipo", tipo)
	i.add_to_group("cargables")
	main.add_child(i)
	return i


func _visual_carga(tipo: String) -> Node3D:
	var v := Node3D.new()
	match tipo:
		"silla":
			var s: Node3D = casa._silla_plastica(Color(0.92, 0.92, 0.9))
			v.add_child(s)
		"pack":
			# Dos packs de Baltazar (guiño a la cerveza popular chilena; nombre y diseño propios).
			for k in 2:
				_caja(v, Vector3(0, 0.13 + k * 0.26, 0), Vector3(0.42, 0.25, 0.28), _mat(Color(0.75, 0.55, 0.3)))
				_caja(v, Vector3(0, 0.13 + k * 0.26, 0.142), Vector3(0.36, 0.15, 0.005), _mat(Color(0.12, 0.16, 0.42)))
				_rotulo(v, "BALTAZAR", Vector3(0, 0.15 + k * 0.26, 0.146), 0.0024, Color(0.95, 0.82, 0.35))
				_rotulo(v, "12 latas · la del pueblo", Vector3(0, 0.1 + k * 0.26, 0.146), 0.0011, Color(0.92, 0.92, 0.88))
		"hielo":
			_caja(v, Vector3(0, 0.15, 0), Vector3(0.38, 0.3, 0.22), _mat(Color(0.78, 0.88, 0.95)))
			_caja(v, Vector3(0, 0.18, 0.112), Vector3(0.2, 0.1, 0.005), _mat(Color(0.2, 0.4, 0.8)))
		"basura":
			var e := SphereMesh.new()
			e.radius = 0.25
			e.height = 0.5
			e.radial_segments = 8
			e.rings = 4
			_malla(v, e, _mat(Color(0.06, 0.06, 0.07)), Vector3(0, 0.25, 0)).scale = Vector3(1, 1.25, 1)
			_cil(v, Vector3(0, 0.58, 0), 0.04, 0.12, _mat(Color(0.06, 0.06, 0.07)))
		"bombo":
			_cil(v, Vector3(0, 0.28, 0), 0.28, 0.4, _mat(Color(0.6, 0.08, 0.1)), Vector3(PI * 0.5, 0, 0))
			_cil(v, Vector3(0, 0.28, 0.205), 0.26, 0.01, _mat(Color(0.92, 0.9, 0.85)), Vector3(PI * 0.5, 0, 0))
		"ampli":
			_caja(v, Vector3(0, 0.3, 0), Vector3(0.55, 0.6, 0.32), _mat(Color(0.08, 0.08, 0.09)))
			_caja(v, Vector3(0, 0.36, 0.162), Vector3(0.45, 0.4, 0.005), _mat(Color(0.2, 0.2, 0.22)))
		"estuche":
			_caja(v, Vector3(0, 0.08, 0), Vector3(0.38, 0.12, 1.05), _mat(Color(0.1, 0.09, 0.08)))
		"lata":
			# Lata de Baltazar: azul con franja dorada.
			_cil(v, Vector3(0, 0.0, 0), 0.033, 0.12, _mat(Color(0.12, 0.16, 0.42)))
			_cil(v, Vector3(0, 0.012, 0), 0.034, 0.035, _mat(Color(0.9, 0.75, 0.3)))
			_cil(v, Vector3(0, 0.061, 0), 0.026, 0.004, _mat(Color(0.75, 0.76, 0.78)))
			_rotulo(v, "BALTAZAR", Vector3(0, 0.012, 0.0345), 0.00032, Color(0.12, 0.16, 0.42))
	return v


## Texto impreso (etiquetas de cajas y latas). Iluminado por la escena, no brilla.
func _rotulo(padre: Node3D, texto: String, pos: Vector3, tam: float, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.pixel_size = tam
	l.font_size = 32
	l.outline_size = 0
	l.modulate = color
	l.shaded = true
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.position = pos
	padre.add_child(l)
	return l


func _persona(estilo: int, nombre: String, pos: Vector3, rot_y := 0.0, mujer = null, ficha := "") -> Node3D:
	var a := Asistente.new()
	a.ficha = ficha
	a.estilo = estilo
	a.nombre = nombre
	a.position = pos
	a.rotation.y = rot_y
	a.paciencia = 9999.0
	if mujer != null:
		a.mujer = mujer
	main.add_child(a)
	return a


func _crear_personajes() -> void:
	abuela = _persona(Asistente.Estilo.ABUELA, "Abuela", ABUELA_SILLA, PI * 0.5, null, "abuela")
	abuela.sentado = true
	abuela.interactuable.activo = true
	abuela.interactuable.texto = "Hablar con la abuela"
	abuela.interactuable.usado.connect(_on_abuela)

	don_tito = _persona(Asistente.Estilo.VENDEDOR, "Don Tito", DON_TITO, 0.0, null, "don_tito")
	don_tito.interactuable.activo = true
	don_tito.interactuable.texto = "Hablar con Don Tito (almacén)"
	don_tito.interactuable.usado.connect(_on_don_tito)

	don_lucho = _persona(Asistente.Estilo.VENDEDOR, "Don Lucho", DON_LUCHO, 0.0, null, "don_lucho")
	don_lucho.interactuable.activo = true
	don_lucho.interactuable.texto = "Hablar con Don Lucho (botillería)"
	don_lucho.interactuable.usado.connect(_on_don_lucho)

	carmen = _persona(Asistente.Estilo.VECINA, "Señora Carmen", CARMEN, PI, null, "carmen")
	carmen.interactuable.activo = true
	carmen.interactuable.texto = "Hablar con la señora Carmen"
	carmen.interactuable.usado.connect(_on_carmen)

	# La vecina asomada por la ventana del patio cuando reclama.
	_vecina_ventana = Asistente.new()
	_vecina_ventana.estilo = Asistente.Estilo.VECINA
	_vecina_ventana.ficha = "carmen"
	_vecina_ventana.solo_busto = true
	_vecina_ventana.sin_interaccion = true
	_vecina_ventana.enojada = true
	_vecina_ventana.mirar_jugador = false
	_vecina_ventana.position = Vector3(8.3, 2.3, 6.8)
	_vecina_ventana.rotation.y = -PI * 0.5
	_vecina_ventana.visible = false
	main.add_child(_vecina_ventana)


## Esconde los equipos de la Jauría (llegan en la micro) y mueve la basura que tapa la bodega.
func _preparar_escenario() -> void:
	for n in ["Bateria", "Amplificador_1", "Guitarra"]:
		_mostrar_con_colision(main.get_node_or_null("Props/Escenario_Banda/" + n), false)
	var bolsas := main.get_node_or_null("Props/Detalles/Bolsas_Basura")
	if bolsas:
		bolsas.position = Vector3(4.6, 0, 14.3)
	# Las sillas se sacan de la bodega.
	_mostrar_con_colision(main.get_node_or_null("Props/Detalles/Sillas"), false)


## Esconde o muestra un prop junto con su colisión: un prop escondido no puede quedar como
## bloque invisible en el patio.
func _mostrar_con_colision(nodo: Node, si: bool) -> void:
	if nodo == null:
		return
	(nodo as Node3D).visible = si
	for c in nodo.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", not si)
	if nodo is CollisionShape3D:
		(nodo as CollisionShape3D).set_deferred("disabled", not si)
	# Los props CSG (sillas, equipos) chocan con use_collision.
	var csgs := nodo.find_children("*", "CSGShape3D", true, false)
	if nodo is CSGShape3D:
		csgs.append(nodo)
	for c in csgs:
		var csg := c as CSGShape3D
		if not csg.has_meta("chocaba"):
			csg.set_meta("chocaba", csg.use_collision)
		if csg.get_meta("chocaba"):
			csg.use_collision = si


func _recolectar_luces() -> void:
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
		l.visible = guirnaldas or fase <= Fase.TARDE
	_led_tablero.visible = not guirnaldas and fase >= Fase.PRUEBA and fase != Fase.FINAL


# ================================================================ diálogo

## Cuánto hay que gritar para hablar, según si toca la banda, a qué volumen y dónde está Nico:
## patio cerca del escenario 1, fondo del patio 0,85, pasillo/portón 0,6, calle 0,35,
## dentro de la casa 0,15 (por 0,7 con el volumen bajo y 0,4 con la banda casi apagada).
## En el recuerdo nadie grita.
func _nivel_grito() -> float:
	if banda == null or not banda.sonando or fase == Fase.RECUERDO:
		return 0.0
	var p := jugador.global_position
	var lugar := 0.15
	if p.y > 2.8:
		lugar = 0.05                       # segundo piso
	elif p.z > 0.3:
		lugar = 1.0 if p.distance_to(ESCENARIO) < 9.0 else 0.85  # patio
	elif p.x > 4.3 and p.z > -12.5:
		lugar = 0.6                        # pasillo y portón
	elif p.z < -10.5:
		lugar = 0.35                       # calle
	# Volumen real de la banda: alto (0 dB), bajo (-14 dB) o casi apagada (-18 dB, carabineros).
	var vol := 1.0 if banda.volumen_db > -7.0 else (0.7 if banda.volumen_db > -16.0 else 0.4)
	return lugar * vol


func _empezar_dialogo(npc: Node3D = null) -> void:
	_en_dialogo += 1
	jugador.bloqueado = true
	if npc:
		npc.mirar_hacia(jugador.global_position)
		_detener_para_conversar(npc)


func _terminar_dialogo() -> void:
	_en_dialogo = maxi(0, _en_dialogo - 1)
	if _en_dialogo == 0:
		_soltar_conversadores()
	if _en_dialogo == 0 and fase not in [Fase.RECUERDO, Fase.TERMINADO, Fase.INTRO]:
		jugador.bloqueado = false


## Quien conversa con Nico se detiene (aunque vaya caminando) y lo mira hasta que termina el diálogo.
func _detener_para_conversar(npc: Node3D) -> void:
	if is_instance_valid(npc) and "en_conversa" in npc:
		npc.en_conversa = true
		if not npc in _conversadores:
			_conversadores.append(npc)


func _soltar_conversadores() -> void:
	for n in _conversadores:
		if is_instance_valid(n):
			n.en_conversa = false
	_conversadores.clear()


func _linea(quien: String, texto: String, npc: Node3D = null, dur := -1.0) -> void:
	if npc and is_instance_valid(npc):
		npc.hablando = true
		_detener_para_conversar(npc)
	var mujer = npc.get("mujer") if npc and is_instance_valid(npc) else null
	await hud.hablar(quien, texto, dur, mujer)
	if npc and is_instance_valid(npc):
		npc.hablando = false
	if _en_dialogo == 0:
		_soltar_conversadores()


func _elegir(opciones: Array) -> int:
	return await hud.elegir(opciones)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interactuar"):
		if _puede_reiniciar:
			_reiniciar()
		elif hud.en_dialogo():
			hud.saltar()


# ================================================================ intro

func _intro() -> void:
	jugador.bloqueado = true
	ambiente.hora = 0  # ATARDECER
	jugador.global_position = INICIO_JUGADOR
	jugador.rotation.y = atan2(INICIO_JUGADOR.x - ABUELA_SILLA.x, INICIO_JUGADOR.z - ABUELA_SILLA.z)
	hud.fundido(1.0, 0.0)
	hud.cartel("Santiago, julio de 2006.\n\nLa casa de la abuela se vende en un mes.\nQuedan cinco tocatas.")
	await _esperar(5.0)
	hud.cartel("NOCHE 1\nsábado")
	await _esperar(2.5)
	hud.cartel("")
	hud.fundido(0.0, 2.0)
	await _esperar(1.0)
	_luces_casa_encendidas(true)
	_empezar_dialogo(abuela)
	await _linea("Abuela", "Nicolás. ¿Recién te levantaste? Son las cinco y media de la tarde, mijo.", abuela)
	await _linea("Nico", "Anoche me quedé fotocopiando los flyers, abuela.")
	await _linea("Abuela", "Hoy es la primera, ¿cierto? La primera de las últimas.", abuela)
	await _linea("Nico", "Sí. Toca la Jauría. Primera vez que tocan aquí desde... bueno.")
	await _linea("Abuela", "Desde el Pato. Puedes decir su nombre, mijo. No se va a romper nada.", abuela)
	var e := await _elegir(["Desde el Pato.", "Prefiero no hablar de eso, abuela."])
	if e == 0:
		await _linea("Nico", "Desde el Pato.")
		await _linea("Abuela", "Así me gusta. Ese cabro comía más pan que tú y yo juntos.", abuela)
	else:
		await _linea("Abuela", "Ya. Pero algún día vas a tener que hablarlo. Antes que entreguemos la casa.", abuela)
	await _linea("Abuela", "Antes que llegue tu gente, anda donde el Tito y tráeme pan. Media docena de marraquetas.", abuela)
	await _linea("Abuela", "El almacén, cruzando el pasaje, a la izquierda. Ya sabes.", abuela)
	await _linea("Nico", "Ya, abuela. Vuelvo altiro.")
	fase = Fase.TARDE
	t_fase = 0.0
	_terminar_dialogo()
	hud.aviso("WASD caminar · Shift correr · E usar · 1-2-3 elegir · Esc pausa", 6.0)
	_guardar("tarde", "Noche 1 · La tarde (17:30)")


func _luces_casa_encendidas(si: bool) -> void:
	for l in _luces_casa:
		l.visible = si


# ================================================================ tarde: tareas

## La tarde se revela por etapas, para que el jugador aprenda de a poco:
## 0 pan para la abuela → 1 patio (sillas y basura) → 2 flyers → 3 chelas.
## Cada etapa la anuncia alguien; lo que ya se hizo antes de tiempo igual cuenta.
var _etapa_vista := -1


func _etapa_tarde() -> int:
	if not pan_entregado:
		return 0
	if sillas_puestas < 6 or not basura_botada:
		return 1
	if flyers_pegados < 5:
		return 2
	return 3


func _tareas_tarde() -> Array:
	var lista := []
	match _etapa_tarde():
		0:
			lista.append(["Comprar pan donde Don Tito", tiene_pan])
			lista.append(["Llevarle el pan a la abuela", false])
		1:
			lista.append(["Sacar las sillas de la bodega (%d/6)" % sillas_puestas, sillas_puestas >= 6])
			lista.append(["Recoger la basura del patio (%d/%d)" % [basura_recogida, BASURA.size()], basura_recogida >= BASURA.size()])
			if basura_recogida >= BASURA.size():
				lista.append(["Botar la bolsa en el tarro de la calle", basura_botada])
		2:
			lista.append(["Tomar los flyers (mesa del patio)", flyers_en_mano > 0 or flyers_pegados > 0])
			lista.append(["Pegar flyers en los postes de enfrente (%d/5)" % flyers_pegados, false])
		3:
			lista.append(["Comprar chelas y hielo donde Don Lucho", chelas_compradas])
			if chelas_compradas:
				lista.append(["Traerlas de la vereda de la botillería al cooler (%d/2)" % cooler_listo, cooler_listo >= 2])
	# Lo opcional aparece cuando alguien lo menciona.
	if _etapa_tarde() >= 1 and not hablo_con_carmen:
		lista.append(["(Opcional) Hablar con la señora Carmen", false])
	if _etapa_tarde() >= 1 and (not vio_caja_pato or not alargador_nuevo):
		lista.append(["(Opcional) Revisar las cajas de la bodega", false])
	return lista


## Anuncia la etapa nueva con una línea y un aviso (no detiene el juego).
func _anunciar_etapa() -> void:
	var e := _etapa_tarde()
	if fase != Fase.TARDE or e == _etapa_vista:
		return
	_etapa_vista = e
	match e:
		1:
			hud.aviso("Nueva tarea: preparar el patio", 4.0)
		2:
			hud.decir("Nico", "Patio listo. Ahora los flyers: están en la mesa del patio.")
			hud.aviso("Nueva tarea: pegar los flyers", 4.0)
		3:
			hud.decir("Nico", "Falta lo más importante: las chelas. Donde Don Lucho, en la botillería.")
			hud.aviso("Nueva tarea: comprar las chelas", 4.0)


func _tarde_completa() -> bool:
	return pan_entregado and sillas_puestas >= 6 and basura_botada and flyers_pegados >= 5 and cooler_listo >= 2


func _revisar_tarde() -> void:
	if fase == Fase.TARDE and _tarde_completa():
		fase = Fase.BANDA
		t_fase = 0.0
		_llega_jauria()


func _texto_objetivo() -> String:
	match fase:
		Fase.TARDE:
			match _etapa_tarde():
				0:
					if not tiene_pan:
						return "Compra pan donde Don Tito (cruzando el pasaje, a la izquierda)"
					return "Llévale el pan a la abuela (cocina)"
				1:
					if jugador.cargado and _carga_tipo == "silla":
						return "Deja la silla en el patio (E)"
					if basura_recogida >= BASURA.size() and not basura_botada:
						return "Bota la bolsa en el tarro de la calle"
					if sillas_puestas < 6:
						return "Saca las sillas de la bodega (al fondo del patio)"
					return "Recoge la basura del patio"
				2:
					if flyers_en_mano <= 0:
						return "Toma los flyers de la mesa del patio"
					return "Pega los flyers en los postes de la vereda de enfrente"
				3:
					if chelas_compradas:
						if jugador.cargado and _carga_tipo in ["pack", "hielo"]:
							return "Echa %s al cooler (junto a la mesa del patio)" % ("las chelas" if _carga_tipo == "pack" else "el hielo")
						return "Toma las chelas y el hielo de la vereda de la botillería"
					return "Compra chelas y hielo donde Don Lucho (botillería)"
			return ""
		Fase.BANDA:
			if equipos < 3:
				return "Ayuda a la Jauría a entrar los equipos al escenario (%d/3)" % equipos
			return "Habla con el Feña"
		Fase.PRUEBA:
			if not luz:
				return "Sube el automático (tablero de la cocina)"
			if not enchufado:
				return "Enchufa el alargador en el escenario"
			return "Prueba de sonido"
		Fase.CENA:
			if porton and not porton.activo:
				return "Toma once con la abuela (cocina)"
			return "Abre la tocata (portón del pasillo)"
		Fase.TOCATA, Fase.TOCATA2:
			if not luz:
				return "¡Se cortó la luz! Sube el automático en la cocina"
			if flyer and is_instance_valid(flyer):
				return "Hay un papel en el escenario..."
			if not fila.is_empty():
				return "Hay gente en el portón: cóbrales la entrada"
			if ruido > 70.0:
				return "¡Mucho ruido! Baja el volumen del amplificador"
			if not pedidos.is_empty():
				return "Alguien pide una chela (saca una del cooler)"
			return "Cuida la tocata: cobra, vende chelas y controla el ruido"
		Fase.ENTRETIEMPO:
			if chelas < 8 and not repuso_chelas:
				return "Quedan pocas chelas: compra más en la botillería antes que cierre"
			return "Entretiempo: conversa con la gente. Avísale al Feña cuando partan"
		Fase.FINAL:
			return "Sube al escenario"
	return ""


# ---------------------------------------------------------------- abuela

func _on_abuela() -> void:
	if fase == Fase.TARDE and tiene_pan and not pan_entregado:
		await _entregar_pan()
	elif fase == Fase.CENA:
		await _once()
	elif fase > Fase.CENA:
		# En su pieza, a oscuras. No se da vuelta.
		_empezar_dialogo()
		var vez: int = recuerdos_casa.get("abuela_noche", 0)
		recuerdos_casa["abuela_noche"] = vez + 1
		if vez == 0:
			await _linea("Abuela", "...¿Pato? ¿Eres tú, mijito? Cierra la puerta, que entra el frío.", abuela)
			await _linea("Nico", "Soy yo, abuela. El Nico.")
			await _linea("Abuela", "Ah. Claro. El Nico. Anda, anda, que te están esperando.", abuela)
		elif vez == 1:
			await _linea("Abuela", "Hace rato que alguien camina en el segundo piso. Pensé que eras tú.", abuela)
		else:
			await _linea("Abuela", "Duérmete temprano, mijo.", abuela)
		_terminar_dialogo()
	else:
		_empezar_dialogo(abuela)
		var frases := ["¿Ya sacaste las sillas, mijo?", "Ponte un chaleco, que en la noche hiela.",
			"No dejes que se metan a la cocina con las botellas.", "Anda, anda. Yo estoy bien aquí con mi tecito."]
		await _linea("Abuela", frases[randi() % frases.size()], abuela)
		_terminar_dialogo()


func _entregar_pan() -> void:
	_empezar_dialogo(abuela)
	tiene_pan = false
	pan_entregado = true
	bolsillo.erase("pan")
	await _linea("Nico", "Llegó el pan, abuela. Calientito.")
	await _linea("Abuela", "Gracias, mijo. Siéntate un ratito, aunque sea.", abuela)
	await _linea("Abuela", "¿Sabes por qué la vendo? No es por la plata. Es que esta casa ya no me cabe.", abuela)
	await _linea("Abuela", "Tu abuelo levantó la pieza del fondo con sus manos. Y el pasto del patio lo pusieron ustedes, con el Pato.", abuela)
	await _linea("Nico", "Pa que no se embarrara en las tocatas.")
	await _linea("Abuela", "Y se embarró igual.", abuela)
	await _linea("Abuela", "Ahora saca las sillas de la bodega y limpia ese patio, que da vergüenza. La bodega está abierta, como siempre.", abuela)
	await _linea("Abuela", "Ahí están las cosas del Pato también... por si las quieres ver. Y pásate donde la Carmen, que anda con el genio malo.", abuela)
	_terminar_dialogo()
	_revisar_tarde()


# ---------------------------------------------------------------- almacén

func _on_don_tito() -> void:
	_empezar_dialogo(don_tito)
	if fase != Fase.TARDE or tiene_pan or pan_entregado:
		var frases := ["¿Se le quedó algo, mijo?", "Dígale a la señora Elena que el lunes llega la leche.",
			"Esos flyers con la oveja... ¿son suyos? Me tienen la vitrina llena.",
			"Ya compraron la casa del lado de la botillería. Van a hacer departamentos."]
		await _linea("Don Tito", frases[randi() % frases.size()], don_tito)
		_terminar_dialogo()
		return
	await _linea("Don Tito", "¡Nicolás! ¿Lo de siempre pa la señora Elena?", don_tito)
	await _linea("Nico", "Media docena de marraquetas, don Tito.")
	await _linea("Don Tito", "Calientitas, recién salidas. Oiga... ¿es cierto que venden la casa?", don_tito)
	var e := await _elegir(["Sí. En un mes.", "¿Quién le contó?"])
	if e == 0:
		await _linea("Don Tito", "Pucha. Ya compraron la de la esquina. Dicen que es pa unos edificios.", don_tito)
	else:
		await _linea("Don Tito", "Aquí se sabe todo, mijo. La inmobiliaria anda preguntando casa por casa.", don_tito)
	await _linea("Don Tito", "¿Algo más? Tengo kuchen de manzana, llegó hoy.", don_tito)
	e = await _elegir(["Llevo un kuchen también. ($2.500)", "Solo el pan. ($800)"])
	plata -= 800
	tiene_pan = true
	bolsillo.append("pan")
	if e == 0:
		plata -= 2500
		tiene_kuchen = true
		bolsillo.append("kuchen")
		await _linea("Nico", "Es pa la señora Carmen. Pa que no hinche tanto esta noche.")
		await _linea("Don Tito", "Jaja. Buena estrategia. La Carmen es dulce por dentro... bien por dentro.", don_tito)
	await _linea("Don Tito", "Ahí tiene. Salúdeme a la señora Elena.", don_tito)
	_terminar_dialogo()


# ---------------------------------------------------------------- botillería

func _on_don_lucho() -> void:
	_empezar_dialogo(don_lucho)
	if fase == Fase.TARDE and not chelas_compradas:
		await _linea("Don Lucho", "Wena, Nico. ¿Pa la tocata?", don_lucho)
		await _linea("Nico", "Dos packs de Baltazar y una bolsa de hielo, don Lucho.")
		await _linea("Don Lucho", "Baltazar, la del pueblo. Buena elección, mijo. La más heladita y la más barata.", don_lucho)
		await _linea("Don Lucho", "Siete lucas. ¿Así que vuelve a tocar la Jauría? No los veo desde...", don_lucho)
		await _linea("Don Lucho", "Esa noche, la del 2001, se cortó la luz en toda la cuadra. Yo estaba cerrando por la lluvia.", don_lucho)
		await _linea("Don Lucho", "Después pasó la ambulancia. Nunca se me va a olvidar esa sirena.", don_lucho)
		var e := await _elegir(["A mí tampoco.", "Hoy va a ser distinto."])
		if e == 0:
			await _linea("Don Lucho", "Ya, ya. No te quiero amargar la noche.", don_lucho)
		else:
			await _linea("Don Lucho", "Ojalá, mijo. Ojalá.", don_lucho)
		plata -= 7000
		chelas_compradas = true
		await _linea("Don Lucho", "Te dejo las cosas en la vereda. Las chelas pesan, ojo con la espalda.", don_lucho)
		_cargable("pack", Vector3(3.3, 0, -18.3), 0.2)
		_cargable("hielo", Vector3(4.9, 0, -18.3), -0.3)
		hud.aviso("Las chelas y el hielo quedaron en la vereda, frente a la reja. Tómalos (E) y llévalos al cooler.", 5.0)
	elif fase == Fase.ENTRETIEMPO and not repuso_chelas:
		await _linea("Don Lucho", "¿Más? Ya iba a cerrar, po. Te queda un pack, nada más.", don_lucho)
		var e := await _elegir(["Lo llevo. ($4.000)", "No, gracias."])
		if e == 0:
			plata -= 4000
			repuso_chelas = true
			_cargable("pack", Vector3(3.3, 0, -18.3), 0.2)
			await _linea("Don Lucho", "Ahí en la vereda. Y que no se pase el ruido, que la Carmen ya me llamó a mí también.", don_lucho)
	else:
		var frases := ["Cerramos a las doce y media, mijo.", "¿Y la oveja esa? Alguien la pegó en mi reja.",
			"La Jauría... el Pato me compraba cigarros sueltos. Se los fiaba."]
		if fase >= Fase.TOCATA2:
			frases = ["Ya cerré, Nico. Mañana."]
		await _linea("Don Lucho", frases[randi() % frases.size()], don_lucho)
	_terminar_dialogo()


# ---------------------------------------------------------------- vecina

func _on_carmen() -> void:
	_empezar_dialogo(carmen)
	if hablo_con_carmen:
		if tiene_kuchen:
			await _darle_kuchen()
		else:
			var frases := ["Ya te dije lo que pienso, Nicolás.", "Hasta las doce. Ni un minuto más.", "Saluda a tu abuela."]
			if vecina_amiga:
				frases = ["Gracias por el kuchen. Estaba rico.", "Bajen la batería después de las doce, ¿ya?"]
			await _linea("Señora Carmen", frases[randi() % frases.size()], carmen)
		_terminar_dialogo()
		return
	hablo_con_carmen = true
	await _linea("Señora Carmen", "Ya sé a qué vienes. A avisarme que hoy hay ruido.", carmen)
	await _linea("Nico", "Solo hasta las dos, señora Carmen. Es la primera de las últimas.")
	await _linea("Señora Carmen", "Las últimas. Eso dijeron en el 2001 también.", carmen)
	await _linea("Señora Carmen", "Yo llamé a la ambulancia esa noche, ¿sabías? Era la única con teléfono en el pasaje.", carmen)
	var e := await _elegir(["No sabía. Gracias.", "Esta vez vamos a tener cuidado."])
	if e == 0:
		await _linea("Señora Carmen", "No me des las gracias. Llegaron tarde igual.", carmen)
	else:
		await _linea("Señora Carmen", "Cuidado. Eso dicen siempre los cabros.", carmen)
	if tiene_kuchen:
		await _darle_kuchen()
	else:
		await _linea("Señora Carmen", "Si pasa de la medianoche y me retumba la ventana, llamo a los carabineros.", carmen)
	_terminar_dialogo()


func _darle_kuchen() -> void:
	tiene_kuchen = false
	bolsillo.erase("kuchen")
	vecina_amiga = true
	await _linea("Nico", "Le traje un kuchen, señora Carmen. De manzana.")
	await _linea("Señora Carmen", "...¿Me estás sobornando, Nicolás?", carmen)
	await _linea("Nico", "Un poquito.")
	await _linea("Señora Carmen", "Igualito a tu abuelo. Ya. Pero bajen la batería después de las doce.", carmen)
	hud.aviso("La señora Carmen va a tener más paciencia esta noche.", 4.0)


# ---------------------------------------------------------------- bodega

func _on_pila_sillas() -> void:
	if sillas_puestas + _sillas_en_mano() >= 6:
		hud.aviso("Ya no quedan sillas en la bodega.")
		return
	if jugador.cargado:
		hud.aviso("Tienes las manos ocupadas.")
		return
	var pila := casa.get_node_or_null("_gen_casa/Bodega/Pila_Sillas")
	if pila:
		var queda: Node3D = pila.get_node_or_null("Silla_%d" % (5 - sillas_puestas))
		if queda:
			queda.visible = false
	var v := _visual_carga("silla")
	main.add_child(v)
	jugador.tomar(v, true)
	_carga_tipo = "silla"
	hud.aviso("Déjala en el patio con E")


func _sillas_en_mano() -> int:
	return 1 if _carga_tipo == "silla" and jugador.cargado else 0


func _on_caja_cables() -> void:
	_empezar_dialogo()
	if alargador_nuevo:
		await _linea("", "Alargadores enredados, enchufes, un ventilador sin aspas.")
	else:
		await _linea("", "Alargadores enredados, enchufes, un ventilador sin aspas...")
		await _linea("", "Abajo hay un alargador nuevo, todavía en su bolsa. Con tierra y todo.")
		await _linea("Nico", "Lo compró la abuela después de esa noche. Nunca lo usamos.")
		alargador_nuevo = true
		bolsillo.append("alargador nuevo")
		inter["caja_cables"].texto = "Caja de cables"
	_terminar_dialogo()


func _on_caja_pato() -> void:
	_empezar_dialogo()
	if not vio_caja_pato:
		vio_caja_pato = true
		await _linea("", "Una caja de cartón. Dice PATO con plumón, con la letra de la abuela.")
		await _linea("", "Adentro hay púas, un cable de guitarra y una polera de la Jauría que le quedaba chica.")
		await _linea("", "Y un cuaderno con la tapa mojada y seca muchas veces.")
	if cuaderno:
		await _linea("", "La caja está casi vacía. El cuaderno lo tienes tú.")
		_terminar_dialogo()
		return
	await _linea("", "\"PATIO DE LUZ\". Tema nuevo. La letra está a medias.")
	await _linea("", "\"Si se corta la luz, que no se corte el patio. / Si se moja el cable, que no se moje el canto.\"")
	await _linea("", "La última línea está en blanco. Nunca la escribió.")
	var e := await _elegir(["Llevarme el cuaderno.", "Dejarlo en la caja."])
	if e == 0:
		cuaderno = true
		bolsillo.append("cuaderno del Pato")
		await _linea("Nico", "...Ya, Pato. Lo terminamos hoy.")
		inter["caja_pato"].texto = "Caja del Pato"
	else:
		await _linea("", "Lo dejas donde estaba. Todavía no.")
	_terminar_dialogo()


# ---------------------------------------------------------------- basura y tarro

func _on_basura(i: int) -> void:
	var b: StaticBody3D = inter.get("basura_%d" % i)
	if b == null:
		return
	b.queue_free()
	inter.erase("basura_%d" % i)
	basura_recogida += 1
	sonido.efecto("bolsa_basura", null, -8.0)
	hud.aviso("Basura recogida (%d/%d)" % [basura_recogida, BASURA.size()])
	if basura_recogida >= BASURA.size():
		hud.decir("Nico", "Listo. Ahora la bolsa al tarro de la calle.")
		_cargable("basura", jugador.punto_al_frente(0.8))


func _on_tarro() -> void:
	if _carga_tipo == "basura" and jugador.cargado:
		var v: Node3D = jugador.soltar(main, TARRO + Vector3(0, 1.0, 0))
		v.queue_free()
		_carga_tipo = ""
		basura_botada = true
		sonido.efecto("tarro_basura", jugador.global_position + Vector3(0, 0.8, 0), -2.0)
		hud.aviso("Bolsa botada.")
		_revisar_tarde()
	else:
		hud.aviso("Un tarro de basura. Huele a tarro de basura.")


# ---------------------------------------------------------------- flyers

func _on_tomar_flyers() -> void:
	inter["flyers"].queue_free()
	inter.erase("flyers")
	flyers_en_mano = 6
	bolsillo.append("flyers")
	for i in POSTES_FLYER.size():
		inter["poste_%d" % i].activo = true
	hud.decir("", "Seis flyers fotocopiados: TOCATA EN EL PATIO · JAURÍA + CABLES PELAOS · SÁBADO · $1.000.")
	hud.decir("Nico", "Hay que pegarlos en los postes de enfrente. Con cinco basta.")


func _on_poste(i: int) -> void:
	if flyers_en_mano <= 0:
		hud.aviso("No te quedan flyers.")
		return
	var p: StaticBody3D = inter["poste_%d" % i]
	p.activo = false
	if i == 2 and not vio_oveja:
		vio_oveja = true
		_empezar_dialogo()
		await _linea("", "Alguien ya pegó otro flyer en este poste. Es... una oveja.")
		await _linea("", "\"hi... im new\"")
		await _linea("Nico", "¿Quién chucha hace estos flyers? ...Y dice que es en nuestro patio.")
		_terminar_dialogo()
	flyers_en_mano -= 1
	flyers_pegados += 1
	sonido.efecto("bolsa_basura", null, -16.0, 1.5)  # el papel contra el poste
	_flyer_pegado(i)
	hud.aviso("Flyer pegado (%d/5)" % mini(flyers_pegados, 5))
	if flyers_pegados >= 5:
		for k in POSTES_FLYER.size():
			inter["poste_%d" % k].activo = false
		bolsillo.erase("flyers")
		_revisar_tarde()


# ---------------------------------------------------------------- cooler y chelas

## Dónde se guardan las chelas: el cooler del patio o, en la Noche 2 (llueve), el refri de la cocina.
func _nombre_cooler() -> String:
	return "cooler" if noche == 1 else "refri"


func _on_cooler() -> void:
	# El interactuable está donde se guardan (la Noche 2 lo lleva al refri).
	var boca: Vector3 = inter["cooler"].global_position + Vector3(0, 0.15, 0)
	if jugador.cargado and _carga_tipo in ["pack", "hielo"]:
		sonido.efecto("latas_chocan" if _carga_tipo == "pack" else "bolsa_basura", boca, -3.0)
		var v: Node3D = jugador.soltar(main, boca)
		v.queue_free()
		if _carga_tipo == "pack":
			chelas += 24 if cooler_listo < 2 or not repuso_chelas else 12
			if fase == Fase.ENTRETIEMPO:
				chelas += 0
		else:
			hielo = true
		_carga_tipo = ""
		if fase == Fase.TARDE:
			cooler_listo += 1
			hud.aviso("Al %s (%d/2)" % [_nombre_cooler(), cooler_listo])
			_revisar_tarde()
		else:
			hud.aviso("%s repuesto: %d chelas" % [_nombre_cooler().capitalize(), chelas])
		return
	if jugador.cargado and _carga_tipo == "lata":
		var v: Node3D = jugador.soltar(main, boca)
		v.queue_free()
		_carga_tipo = ""
		chelas += 1
		return
	if fase in [Fase.TOCATA, Fase.ENTRETIEMPO, Fase.TOCATA2] and chelas > 0 and not jugador.cargado:
		sonido.efecto("latas_chocan", boca, -9.0, 1.1)
		chelas -= 1
		var lata := _visual_carga("lata")
		main.add_child(lata)
		jugador.tomar(lata)
		_carga_tipo = "lata"
		return
	if chelas <= 0 and fase >= Fase.TOCATA:
		hud.aviso("El %s está vacío." % _nombre_cooler())
	elif fase == Fase.TARDE and chelas_compradas and cooler_listo < 2:
		hud.aviso("Está vacío. Las chelas y el hielo quedaron en la vereda de la botillería: tráelos de a uno.", 5.0)
	elif fase == Fase.TARDE and not chelas_compradas:
		hud.aviso("Está vacío. Hay que comprar chelas y hielo donde Don Lucho (la botillería de enfrente).", 5.0)
	elif fase < Fase.TOCATA:
		hud.aviso("Las chelas son pa la tocata, Nico.")


# ---------------------------------------------------------------- llevar y soltar

func _tomar(i: StaticBody3D, tipo: String) -> void:
	if jugador.cargado:
		hud.aviso("Tienes las manos ocupadas.")
		return
	var v: Node3D = i.get_node("Visual")
	i.remove_child(v)
	main.add_child(v)
	i.queue_free()
	jugador.tomar(v, tipo in ["pack", "bombo", "ampli", "basura", "silla"])
	match tipo:
		"silla": sonido.efecto("silla_plastico", null, -10.0, 1.1)
		"pack": sonido.efecto("latas_chocan", null, -10.0)
		"basura", "hielo": sonido.efecto("bolsa_basura", null, -10.0)
	_carga_tipo = tipo


func _en_patio(p: Vector3) -> bool:
	var en_bodega := p.x < -4.3 and p.z > 12.8
	return p.x > -6.4 and p.x < 5.4 and p.z > 0.6 and p.z < 14.8 and not en_bodega


func _on_accion_libre() -> void:
	if not jugador.cargado or _en_dialogo > 0:
		return
	var p: Vector3 = jugador.punto_al_frente(0.9)
	match _carga_tipo:
		"silla":
			if not _en_patio(p):
				hud.aviso("Déjala en el patio.")
				return
			jugador.soltar(main, Vector3(p.x, 0.0, p.z), jugador.rotation.y + PI)
			_carga_tipo = ""
			sillas_puestas += 1
			sonido.efecto("silla_plastico", Vector3(p.x, 0.3, p.z), -2.0)
			hud.aviso("Silla puesta (%d/6)" % sillas_puestas)
			_revisar_tarde()
		"bombo", "ampli", "estuche":
			if Vector2(p.x, p.z).distance_to(Vector2(ESCENARIO.x, ESCENARIO.z)) > 3.4:
				hud.aviso("Llévalo al escenario.")
				return
			var v: Node3D = jugador.soltar(main, p)
			v.queue_free()
			_entregar_equipo(_carga_tipo)
			_carga_tipo = ""
		"pack", "hielo":
			hud.aviso("Échalo al cooler (junto a la mesa del patio)." if noche == 1 else "Guárdalo en el refri de la cocina.")
		"basura":
			hud.aviso("Bótala en el tarro de la calle.")
		"lata":
			hud.aviso("Pásasela a quien te la pidió, devuélvela al %s o tómatela tú (clic izquierdo)." % _nombre_cooler(), 4.0)


# ================================================================ llega la banda

## en_micro = false al retomar una partida: aparecen de inmediato, sin la micro.
func _llega_jauria(en_micro := true) -> void:
	reloj = maxf(reloj, 19.0 * 60.0)
	var m: Node3D = null
	if en_micro:
		m = await _micro_de_la_banda()
	var datos := [
		[Asistente.Estilo.POLERON, "Feña", Vector3(21.0, 0, -11.2), false, "fena"],
		[Asistente.Estilo.METALERO, "Mono", Vector3(22.1, 0, -10.8), false, "mono"],
		[Asistente.Estilo.EMO, "Coca", Vector3(23.2, 0, -11.3), true, "coca"],
	]
	for d in datos:
		var b := _persona(d[0], d[1], Vector3(22.4, 0, -12.2), PI, d[3], d[4])
		b.sin_interaccion = false
		b.ir_a([d[2]])
		b.mirar_a = Vector3(10.0, 0, -11.0)
		jauria.append(b)
	var fena: Node3D = jauria[0]
	fena.interactuable.activo = true
	fena.interactuable.texto = "Hablar con el Feña"
	fena.interactuable.usado.connect(_on_fena)
	jauria[1].interactuable.activo = true
	jauria[1].interactuable.texto = "Hablar con el Mono"
	jauria[1].interactuable.usado.connect(_on_mono)
	jauria[2].interactuable.activo = true
	jauria[2].interactuable.texto = "Hablar con la Coca"
	jauria[2].interactuable.usado.connect(_on_coca)
	_cargable("bombo", Vector3(20.6, 0, -10.5), 0.3)
	_cargable("ampli", Vector3(21.8, 0, -10.3), -0.2)
	_cargable("estuche", Vector3(23.0, 0, -10.5), 0.1)
	if m == null:
		return
	hud.decir("Feña", "¡NICOOOO! ¡Llegó la Jauría, weón! ¡En la 317, con bombo y todo!")
	hud.decir("Chofer", "¡Ya, cabros culiaos, bajen luego esa batería que voy atrasado!")
	hud.decir("Nico", "Dejaron las cosas en la vereda. Hay que ayudarlos a entrarlas.")
	# La micro sigue su recorrido.
	await _esperar(2.5)
	var tw2 := create_tween()
	tw2.tween_property(m, "position:x", 140.0, 8.0 * maxf(_k, 0.2)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw2.tween_callback(m.queue_free)


## La micro que trae a la Jauría: llega por el pasaje y para frente a la casa (las puertas dan
## a nuestra vereda). La banda baja fuera de la ruta del público (x > 19,5).
func _micro_de_la_banda() -> Node3D:
	hud.decir("", "Se escucha un bocinazo largo en el pasaje.")
	var m := MICRO.new()
	m.set_physics_process(false)
	main.add_child(m)
	m.visible = true
	m.position = Vector3(-60.0, 0, -13.4)
	m.rotation.y = 0.0
	sonido.loop_en("micro_motor", m, 0.0, 10.0)
	var tw := create_tween()
	tw.tween_property(m, "position:x", 18.0, 5.0 * maxf(_k, 0.2)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	sonido.efecto("micro_frenos", m.global_position + Vector3(0, 1, 0), 0.0, 1.0, 10.0)
	sonido.efecto("bocina_micro", m.global_position + Vector3(4, 1.5, 0), 2.0, 1.0, 10.0)
	return m


func _entregar_equipo(tipo: String) -> void:
	var nodos := {"bombo": "Bateria", "ampli": "Amplificador_1", "estuche": "Guitarra"}
	_mostrar_con_colision(main.get_node_or_null("Props/Escenario_Banda/" + str(nodos.get(tipo, ""))), true)
	equipos += 1
	hud.aviso("Equipo en el escenario (%d/3)" % equipos)
	if equipos == 1:
		# La banda entra al patio y espera junto al escenario.
		var esperas := [Vector3(-2.6, 0, 4.2), Vector3(-1.4, 0, 4.6), Vector3(0.3, 0, 4.3)]
		for k in jauria.size():
			var ruta := [Vector3(19.5 + k, 0, -12.6), Vector3(4.75 + k * 0.2, 0, -11.6)]
			ruta.append_array(PASILLO)
			ruta.append(esperas[k])
			jauria[k].ir_a(ruta)
			jauria[k].mirar_a = MIRAR_ESCENARIO
	if equipos >= 3:
		hud.decir("Feña", "¡Eso, weón! Ahora danos luz y corriente, Nico.")
		fase = Fase.PRUEBA
		t_fase = 0.0
		tablero.activo = true
		_aplicar_luces(false, false)


func _on_fena() -> void:
	var fena: Node3D = jauria[0]
	_empezar_dialogo(fena)
	match fase:
		Fase.BANDA:
			await _linea("Feña", "Ayúdanos con las weás, que el bombo pesa más que el Mono.", fena)
			await _linea("Mono", "Oye, culiao.", jauria[1])
		Fase.ENTRETIEMPO:
			await _linea("Feña", "¿Y, weón? ¿Partimos? La gente está prendida.", fena)
			var e := await _elegir(["¡Dale, que suene la Jauría!", "Espera un poco más."])
			if e == 0:
				_terminar_dialogo()
				_empezar_set_2()
				return
			await _linea("Feña", "Ya, pero no mucho, que el Mono se pone a chupar.", fena)
		Fase.TOCATA:
			await _linea("Feña", "Los Cables tocan rápido, pero nosotros tocamos fuerte, weón. Ya vai a ver.", fena)
		_:
			var frases := ["Hace cinco años que no tocábamos aquí. Me tiemblan las manos, weón.",
				"El Pato siempre decía que este patio sonaba mejor que cualquier sala.",
				"¿Cachaste la oveja de los flyers? La pegó la Coca. Es nuestra mascota ahora."]
			await _linea("Feña", frases[randi() % frases.size()], fena)
	_terminar_dialogo()


func _on_mono() -> void:
	var mono: Node3D = jauria[1]
	_empezar_dialogo(mono)
	var frases := ["Yo canto, pero las letras las escribía el Pato. Ahora las robo de los libros del colegio.",
		"¿Tú tienes el cuaderno del Pato? ...No, nada. Pregunto no más.",
		"Esta noche tocamos el repertorio viejo. Todo menos el tema nuevo. Ese no."]
	if cuaderno:
		frases = ["¿Ese es el cuaderno del Pato? \"Patio de luz\"... nunca nos dejó leerlo entero.",
			"Si terminai la letra, la tocamos. Te lo juro por mi guitarra."]
	await _linea("Mono", frases[randi() % frases.size()], mono)
	_terminar_dialogo()


func _on_coca() -> void:
	var coca: Node3D = jauria[2]
	_empezar_dialogo(coca)
	var frases := ["La oveja es mía. Hi, I'm new. Es un estado de ánimo.",
		"Entré a la Jauría después que el Pato... bueno. Nunca lo conocí. Siento que sí.",
		"Tu abuela me ofreció once. Creo que me voy a quedar a vivir aquí."]
	await _linea("Coca", frases[randi() % frases.size()], coca)
	_terminar_dialogo()


# ================================================================ prueba de sonido

func _on_tablero() -> void:
	luz = true
	tablero.activo = false
	_aplicar_luces(true, enchufado)
	match fase:
		Fase.PRUEBA:
			hud.decir("Nico", "Luz. Ahora el alargador del escenario.")
			zapatilla.activo = true
			zapatilla.texto = "Enchufar el alargador nuevo" if alargador_nuevo else "Enchufar el alargador viejo"
		Fase.TOCATA, Fase.TOCATA2:
			if _musica_bloqueada:
				_aparece_flyer()
			else:
				hud.decir("Público", "¡Eeeeh! ¡Volvió la luz!")
				_actualizar_musica()


func _on_zapatilla() -> void:
	if not alargador_nuevo:
		_empezar_dialogo()
		await _linea("", "El alargador naranjo. La cinta aislante. El mismo de esa noche.")
		var e := await _elegir(["Enchufarlo igual.", "Buscar otro en la bodega."])
		_terminar_dialogo()
		if e == 1:
			hud.decir("Nico", "Tiene que haber otro en la caja de cables.")
			return
	else:
		_empezar_dialogo()
		await _linea("Nico", "El viejo no. Hoy uso el nuevo.")
		await _linea("Feña", "¿Y el naranjo?", jauria[0])
		await _linea("Nico", "Mañana lo boto.")
		_terminar_dialogo()
	enchufado = true
	zapatilla.activo = false
	_aplicar_luces(true, true)
	# La banda sube al escenario a probar.
	for k in jauria.size():
		var b: Node3D = jauria[k]
		b.ir_a([BANDA_POS[k][1]])
		b.llego.connect(_subir_a_tocar.bind(b, k), CONNECT_ONE_SHOT)
	_prueba_de_sonido()


func _subir_a_tocar(b: Node3D, k: int) -> void:
	b.rotation.y = BANDA_POS[k][2]
	b.instrumento = BANDA_POS[k][0]
	b.mirar_a = null
	b.sentado = b.instrumento == Asistente.Instrumento.BATERIA


func _prueba_de_sonido() -> void:
	await _esperar(4.0)
	banda.bpm = 150.0
	banda.repertorio = "jauria"
	banda.sonando = true
	hud.decir("Mono", "¡Probando, probando! Uno, dos... ¡Suena la raja!")
	hud.decir("Feña", "¡Más bombo en el monitor, weón!")
	await _esperar(18.0)
	banda.sonando = false
	hud.decir("Feña", "Suena filete. Vamos a comer algo y volvemos a las diez.")
	await _esperar(3.0)
	for k in jauria.size():
		var b: Node3D = jauria[k]
		b.instrumento = Asistente.Instrumento.NINGUNO
		b.sentado = false
		b.tocando = false
	await hud.fundido(1.0, 1.5)
	_empezar_cena()
	await hud.fundido(0.0, 2.0)


# ================================================================ once con la abuela

func _empezar_cena() -> void:
	fase = Fase.CENA
	t_fase = 0.0
	reloj = 21.0 * 60.0
	ambiente.hora = 1  # NOCHE
	_aplicar_luces(true, false)
	_luces_casa_encendidas(true)
	# La banda se fue a comer: vuelven para tocar.
	for b in jauria:
		b.visible = false
		b.interactuable.activo = false
	abuela.interactuable.texto = "Tomar once con la abuela"
	hud.decir("", "Más tarde. Cayó la noche.")
	_crear_sombras()
	_guardar("noche", "Noche 1 · La once (21:00)")
	# El ambiente de noche sintetizado solo si faltan las grabaciones reales.
	if not sonido.hay("amb_grillos_noche"):
		sonidos.reproducir("amb_noche", -12.0, true, 3.0)
	sonido.efecto("tetera", Vector3(3.3, 1.4, -1.5), -6.0, 1.0, 2.5)
	get_tree().create_timer(4.0).timeout.connect(func(): sonido.efecto("tazas", Vector3(1.85, 1.2, -3.4), -6.0, 1.0, 2.0))
	# La radio de la pieza del fondo toca, muy bajito, el tema del Pato. Nadie la prendió.
	sonidos.reproducir_en("radio_cocina", Vector3(-1.75, 0.9, -3.2), -8.0, true, 2.0, 2.0)
	if not alargador_nuevo:
		sonidos.reproducir_en("amb_zumbido", Vector3(1.3, 0.47, 0.6), -6.0, true, 2.0, 2.0)


func _once() -> void:
	_empezar_dialogo(abuela)
	await _linea("Abuela", "Te guardé un pan con palta. Siéntate.", abuela)
	await _linea("Abuela", "Mijo... esa noche yo estaba durmiendo. Desperté con la sirena.", abuela)
	await _linea("Abuela", "Por años pensé que ibas a odiar esta casa. Y mírate: aquí sigues.", abuela)
	var e := await _elegir(["Fue mi culpa, abuela.", "No quiero que se venda."])
	if e == 0:
		await _linea("Nico", "Fue mi culpa. Yo enchufé todo a ese alargador.")
		await _linea("Abuela", "Fue la lluvia, fue un alargador viejo, fue mala suerte. Y él te dijo que sí.", abuela)
		await _linea("Abuela", "Eran dos cabros chicos, Nico. Dos cabros chicos.", abuela)
	else:
		await _linea("Abuela", "Yo tampoco. Pero las casas no son pa siempre. Las tocatas sí, un poquito.", abuela)
	if cuaderno:
		await _linea("Abuela", "¿Ese es el cuaderno del Pato? Escribía aquí, en esta mesa, mientras yo cocinaba.", abuela)
		await _linea("Abuela", "Siempre me leía las letras. Esa última nunca me la quiso leer.", abuela)
	if alargador_nuevo:
		await _linea("Abuela", "Y usa el alargador nuevo, ¿ya? Pa eso lo compré.", abuela)
	await _linea("Abuela", "Me voy a acostar. Si llegan los carabineros, despiértame. A mí me tienen miedo.", abuela)
	# Se va a su pieza. Queda sentada en la cama, a oscuras, mirando el ropero.
	abuela.position = Vector3(2.3, 0.47, -6.45)
	abuela.rotation.y = 0.0
	abuela.mirar_jugador = false
	abuela.interactuable.texto = "Abuela"
	reloj = 21.0 * 60.0 + 50.0
	porton.activo = true
	_terminar_dialogo()
	hud.decir("", "Afuera ya se escuchan voces. Llegó la gente.")


# ================================================================ la tocata

func _on_porton() -> void:
	sonido.efecto("porton_metal", porton.global_position + Vector3(0, 1.0, 0), 0.0, 1.0, 5.0)
	sonido.multitud(0.5)
	porton.queue_free()
	porton = null
	fase = Fase.TOCATA
	t_fase = 0.0
	reloj = 22.0 * 60.0
	_llegadas_hechas = 0
	_cortes_hechos = 0
	_prox_pedido = 60.0
	ampli.activo = true
	hud.mostrar_stats(true)
	_tolerancia = 0.65 if vecina_amiga else 1.0
	# Los Cables Pelaos tocan primero; la Jauría mira desde el patio.
	# La Jota en la batería, el Toño en la guitarra y el Seba en el bajo (el orden de BANDA_POS).
	var estilos := [Asistente.Estilo.PUNK, Asistente.Estilo.PUNK, Asistente.Estilo.EMO]
	var nombres := ["Jota", "Toño", "Seba"]
	var fichas := ["jota", "tono", "seba"]
	for k in 3:
		var c := _persona(estilos[k], nombres[k], BANDA_POS[k][1], BANDA_POS[k][2], k == 0, fichas[k])
		c.instrumento = BANDA_POS[k][0]
		c.sentado = c.instrumento == Asistente.Instrumento.BATERIA
		c.sin_interaccion = true
		cables.append(c)
	var mirando := [Vector3(2.9, 0, 7.4), Vector3(3.3, 0, 8.1), Vector3(2.4, 0, 8.4)]
	for k in jauria.size():
		var b: Node3D = jauria[k]
		b.visible = true
		b.position = mirando[k]
		b.mirar_a = MIRAR_ESCENARIO
		b.interactuable.activo = true
		b.pose = 3
	banda.bpm = 178.0
	banda.repertorio = "cables"
	_set_volumen(true)
	luz = true
	_actualizar_musica()
	hud.decir("Nico", "Se abrió la tocata. Una luca la entrada. Que no se pase el ruido...")
	hud.decir("Jota", "¡Wena, patio culiao! ¡Somos los Cables Pelaos y esto es ruido!")


func _process(delta: float) -> void:
	_actualizar_prompt()
	hud.nivel_grito = _nivel_grito()
	var suena: bool = banda.sonando
	for b in jauria + cables:
		if is_instance_valid(b) and b.instrumento != Asistente.Instrumento.NINGUNO:
			b.tocando = suena
	if _figura and is_instance_valid(_figura):
		_figura.tocando = suena
	t_fase += delta
	match fase:
		Fase.TARDE, Fase.BANDA, Fase.PRUEBA:
			reloj += delta / 12.0
		Fase.CENA:
			reloj += delta / 20.0
		Fase.TOCATA, Fase.TOCATA2:
			reloj += delta / 6.0 / _k
			_proceso_tocata(delta)
			_proceso_raro(delta)
		Fase.ENTRETIEMPO:
			reloj += delta / 6.0 / _k
			_proceso_entretiempo(delta)
		Fase.FINAL:
			if _figura and jugador.global_position.distance_to(_figura.global_position) < 2.6:
				_final()
	_actualizar_hud()


func _actualizar_hud() -> void:
	hud.objetivo(_texto_objetivo())
	var cosas := bolsillo.duplicate()
	if flyers_en_mano > 0:
		cosas.erase("flyers")
		cosas.append("%d flyers" % flyers_en_mano)
	hud.bolsillo(cosas)
	var hora := "%02d:%02d" % [(int(reloj) / 60) % 24, int(reloj) % 60]
	if fase in [Fase.TARDE, Fase.BANDA, Fase.PRUEBA, Fase.CENA]:
		_anunciar_etapa()
		hud.tareas(_tareas_tarde() if fase == Fase.TARDE else [])
		hud.mostrar_plata("$%s" % _miles(plata), hora)
	elif fase in [Fase.TOCATA, Fase.ENTRETIEMPO, Fase.TOCATA2]:
		hud.tareas([])
		hud.stats("$%s" % _miles(plata), hora, ruido, "chelas %d" % chelas)
	else:
		hud.tareas([])
	inter["cooler"].texto = ("Echar al cooler" if _carga_tipo in ["pack", "hielo"] and jugador.cargado
		else ("Sacar una Baltazar (%d)" % chelas if fase in [Fase.TOCATA, Fase.ENTRETIEMPO, Fase.TOCATA2] and chelas > 0 else "Cooler"))
	inter["tarro"].texto = "Botar la bolsa" if _carga_tipo == "basura" and jugador.cargado else "Tarro de basura"


func _actualizar_prompt() -> void:
	var a = jugador.apuntado
	if a != null and is_instance_valid(a) and _en_dialogo == 0:
		hud.prompt("[E] " + a.texto)
	elif jugador.cargado and _carga_tipo == "lata" and _en_dialogo == 0 and not jugador.bloqueado:
		hud.prompt("[Clic] Tomártela")
	else:
		hud.prompt("")


func _proceso_tocata(delta: float) -> void:
	var t := t_fase
	var llegadas := _llegadas_del_set()
	if _llegadas_hechas < llegadas.size() and t >= llegadas[_llegadas_hechas] * _k and fila.size() < FILA.size():
		_llega_persona()
		_llegadas_hechas += 1

	# Paciencia de la fila.
	for a in fila.duplicate():
		if a.especial or a.estilo == Asistente.Estilo.CARABINERO:
			continue
		a.paciencia -= delta
		if a.paciencia <= 0.0:
			fila.erase(a)
			a.interactuable.activo = false
			a.ir_a([LLEGADA])
			a.llego.connect(a.queue_free, CONNECT_ONE_SHOT)
			if noche == 1:
				hud.decir("", "Alguien se aburrió de esperar en el portón y se fue.")
			else:
				hud.decir("", "Alguien se aburrió de esperar bajo la lluvia y se fue.")
			_reordenar_fila()

	# Cortes de luz.
	var cortes := _cortes_del_set()
	if _cortes_hechos < cortes.size() and t >= cortes[_cortes_hechos] * _k and luz and not _musica_bloqueada:
		_cortes_hechos += 1
		_cortar_luz()
		hud.decir("Público", "¡Uuuuuh! ¡Se cortó la luz, weón!")
		if alargador_nuevo:
			hud.decir("Nico", "Saltó el automático. La abuela debe haber prendido el hervidor...")
		else:
			hud.decir("Nico", "Saltó el automático. El alargador viejo no da más, la wea...")

	# Pedidos de chela.
	_proceso_pedidos(delta)

	_eventos_tocata(t)

	# Ruido y volumen.
	_proceso_ruido(delta)

	for a in adentro:
		if is_instance_valid(a) and not a in pedidos:
			a.bailando = banda.sonando and not a.caminando() and not a.hablando
	for b in jauria + cables:
		if is_instance_valid(b) and b.instrumento == Asistente.Instrumento.NINGUNO:
			b.bailando = banda.sonando and not b.hablando and not b.caminando()

	# Fin del set.
	if fase == Fase.TOCATA and t >= DURACION_SET * _k and luz:
		_fin_set_1()


## Ruta de quien acaba de pagar la entrada: por el pasillo hasta su lugar en el patio.
func _ruta_al_publico() -> Array:
	var ruta: Array = PASILLO.duplicate()
	ruta.append(LUGARES[_lugar_libre % LUGARES.size()] + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)))
	return ruta


## Segundos (de t_fase) en que llega cada persona a la fila en este set.
func _llegadas_del_set() -> Array[float]:
	return LLEGADAS_1 if fase == Fase.TOCATA else LLEGADAS_2


## Segundos en que salta el automático en este set.
func _cortes_del_set() -> Array[float]:
	if fase == Fase.TOCATA:
		return CORTES_NUEVO_1 if alargador_nuevo else CORTES_VIEJO_1
	if not alargador_nuevo:
		return CORTES_VIEJO_2
	return []


## Lo que pasa a cierta hora del set: el Rata, el perro, el cabro.
func _eventos_tocata(t: float) -> void:
	if fase == Fase.TOCATA and not _evento_rata and t >= T_RATA * _k:
		_evento_rata = true
		_rata()
	if fase == Fase.TOCATA2:
		if not _evento_perro and t >= T_PERRO * _k:
			_evento_perro = true
			_perro_al_escenario()
		if not _cabro_llego and t >= T_CABRO * _k and fila.size() < FILA.size():
			_cabro_llego = true
			_llega_persona(true)


## El ruido sube con la banda a todo volumen y baja con el volumen bajo; al llenarse, reclamo.
func _proceso_ruido(delta: float) -> void:
	_volumen_forzado = maxf(0.0, _volumen_forzado - delta)
	var musica: bool = banda.sonando
	# Mientras Nico conversa o revisa algo (diálogo u opciones abiertas), el ruido no sube:
	# no se puede bajar el volumen con una caja de diálogo en pantalla.
	var ocupado: bool = _en_dialogo > 0 or hud.en_dialogo()
	if musica and volumen_alto:
		if not ocupado:
			ruido += 2.4 * _tolerancia * delta / _k
	elif musica:
		ruido -= 7.0 * delta / _k
		_t_bajo += delta
		if _t_bajo >= SEG_BAJO_MAX * _k and _volumen_forzado <= 0.0:
			if noche == 1:
				hud.decir("Toño", "¡Nico, súbele, weón! ¡No se escucha ni una wea!")
			else:
				hud.decir("Tomi", "¡Nico, súbele, weón! ¡Con la lluvia no se escucha ni una wea!")
			_set_volumen(true)
	else:
		ruido -= 5.0 * delta / _k
	ruido = clampf(ruido, 0.0, 100.0)
	_senal_ruido()
	if ruido >= 100.0:
		_reclamo()


func _proceso_pedidos(delta: float) -> void:
	_prox_pedido -= delta
	if _prox_pedido <= 0.0:
		_prox_pedido = randf_range(40.0, 70.0) * _k
		var candidatos := adentro.filter(func(a): return is_instance_valid(a) and not a.caminando() and not a in pedidos and not a.con_chela)
		if not candidatos.is_empty() and pedidos.size() < 2:
			var a: Node3D = candidatos[randi() % candidatos.size()]
			pedidos.append(a)
			a.marca(true)
			a.bailando = false
			a.interactuable.texto = "Pasarle una chela ($1.000)"
			hud.decir("Público", ["¡Nico! ¿Me traí una chela?", "¡Oye, weón! ¡Una chela acá!", "¿Quedan chelas? Te pago altiro."][randi() % 3], -1.0, a.mujer)
			get_tree().create_timer(70.0 * maxf(_k, 0.3)).timeout.connect(_pedido_vencido.bind(a))


func _pedido_vencido(a) -> void:
	if is_instance_valid(a) and a in pedidos:
		pedidos.erase(a)
		a.marca(false)
		a.interactuable.texto = "Conversar"
		if noche == 1:
			hud.decir("Público", "Ya, filo, voy a comprar a la botillería.", -1.0, a.mujer)
		else:
			hud.decir("Público", "Ya, filo. Y la botillería cerrada con esta lluvia...", -1.0, a.mujer)


func _proceso_entretiempo(delta: float) -> void:
	_proceso_pedidos(delta)
	ruido = maxf(0.0, ruido - 6.0 * delta / _k)
	_senal_ruido()
	for a in adentro:
		if is_instance_valid(a):
			a.bailando = false
	if t_fase >= DURACION_ENTRETIEMPO * _k:
		hud.decir("Feña", "¡Ya, Nico, partimos, weón! ¡La gente se está yendo!")
		_empezar_set_2()


func _llega_persona(especial := false) -> void:
	var a := Asistente.new()
	if especial:
		a.ficha = "cabro_fantasma"
		a.especial = true
		a.estilo = Asistente.Estilo.POLERON
		a.altura = 0.88  # la ficha manda; mismo valor
		a.color_ropa = Color(0.16, 0.2, 0.28)
		a.color_piel = Color(0.62, 0.64, 0.68)
		a.velocidad = 1.1
	else:
		a.altura = randf_range(0.95, 1.06)
		a.paciencia = 45.0 if not rapido else 9999.0
	a.position = LLEGADA
	main.add_child(a)
	a.interactuable.texto = "Cobrar entrada ($1.000)"
	a.interactuable.usado.connect(_usar_persona.bind(a))
	fila.append(a)
	_reordenar_fila()


func _reordenar_fila() -> void:
	for i in fila.size():
		fila[i].ir_a([FILA[i]])
		fila[i].interactuable.activo = i == 0


func _usar_persona(a: Node3D) -> void:
	if a in fila:
		_cobrar(a)
	elif a in pedidos:
		_entregar_chela(a)
	elif a == vale:
		await _hablar_vale()
	else:
		_empezar_dialogo(a)
		await _linea("Público", CONVERSAS[randi() % CONVERSAS.size()], a)
		_terminar_dialogo()


func _cobrar(a: Node3D) -> void:
	if fila.is_empty() or fila[0] != a:
		return
	fila.pop_front()
	if a.especial:
		a.interactuable.activo = false
		hud.decir("Cabro", "No ando con plata... pero el Pato dijo que yo podía entrar.")
		hud.decir("Nico", "...¿El Pato?")
		hud.decir("Cabro", "Dijo que hoy sí terminaban el tema.")
		var ruta: Array = PASILLO.duplicate()
		ruta.append(FRENTE_ESCENARIO)
		a.ir_a(ruta)
		a.llego.connect(_niño_en_escenario.bind(a), CONNECT_ONE_SHOT)
	else:
		plata += PRECIO
		recaudado_entradas += PRECIO
		if a == vale:
			hud.decir("Vale", "Hola, Nico. Después hablamos, ¿ya?")
		else:
			hud.decir("Asistente", FRASES_COBRO[randi() % FRASES_COBRO.size()], -1.0, a.mujer)
		var ruta: Array = _ruta_al_publico()
		a.mirar_a = MIRAR_ESCENARIO
		_lugar_libre += 1
		a.ir_a(ruta)
		a.interactuable.texto = "Conversar" if a != vale else "Hablar con la Vale"
		a.interactuable.activo = true
		adentro.append(a)
	_reordenar_fila()


func _entregar_chela(a: Node3D) -> void:
	if not (jugador.cargado and _carga_tipo == "lata"):
		hud.aviso("Primero saca una chela del %s." % _nombre_cooler())
		return
	var v: Node3D = jugador.soltar(main, a.global_position)
	v.queue_free()
	_carga_tipo = ""
	sonido.efecto("lata_abre", a.global_position + Vector3(0, 1.2, 0), -2.0, 1.0, 2.0)
	pedidos.erase(a)
	a.marca(false)
	a.con_chela = true
	a.interactuable.texto = "Conversar"
	plata += PRECIO_CHELA
	recaudado_chelas += PRECIO_CHELA
	hud.aviso("+$1.000 (chela)")
	hud.decir("Público", ["¡Grande, Nico!", "Baltazar heladita. Gracias.", "Salud por la casa de la abuela.", "¡La del pueblo!"][randi() % 4], -1.0, a.mujer)


func _on_ampli() -> void:
	if _volumen_forzado > 0.0 and not volumen_alto:
		hud.aviso("Le prometiste a los carabineros. Un rato más bajito.")
		return
	_set_volumen(not volumen_alto)


func _set_volumen(alto: bool) -> void:
	if not alto and volumen_alto and _alerta_ruido > 0:
		hud.aviso("Volumen bajo: el ruido va bajando.", 3.0)
	volumen_alto = alto
	_t_bajo = 0.0
	banda.volumen_db = 0.0 if alto else -14.0
	ampli.texto = "Bajar el volumen" if alto else "Subir el volumen"


## Señales que escalan antes del reclamo, para que se note sin mirar la barra:
## 55 se prende la luz donde la vecina y ladra un perro; 72 alguien te avisa y la vecina se
## asoma (y el ampli queda marcado); 88 la vecina golpea la pandereta. Al bajar de 40 se apaga.
var _alerta_ruido := 0

func _senal_ruido() -> void:
	var nivel := 0
	if ruido >= 88.0:
		nivel = 3
	elif ruido >= 72.0:
		nivel = 2
	elif ruido >= 55.0:
		nivel = 1
	hud.alerta_ruido(nivel, reclamos, volumen_alto)
	if nivel > _alerta_ruido and volumen_alto:
		_alerta_ruido = nivel
		var pandereta := _luz_vecina.global_position + Vector3(-2.0, -3.0, 0)
		match nivel:
			1:
				_luz_vecina.visible = true
				sonido.efecto("perro_ladra", pandereta + Vector3(1, 0, 2), -2.0, 1.1, 8.0)
				hud.decir("", "Se prendió la luz donde la vecina.")
			2:
				_vecina_ventana.visible = true
				hud.decir(["Feña", "Público"][randi() % 2], "¡Nico, bájale al ampli, weón! ¡La vecina se asomó!")
			3:
				sonido.efecto("golpe_seco", pandereta, 2.0, 0.9, 8.0)
				get_tree().create_timer(0.5).timeout.connect(func(): sonido.efecto("golpe_seco", pandereta, 2.0, 0.85, 8.0))
				hud.decir("Señora Carmen", "¡¡CABROS!!", 1.8)
	elif ruido < 40.0 and _alerta_ruido > 0:
		_alerta_ruido = 0
		_luz_vecina.visible = false
		_vecina_ventana.visible = false


func _reclamo() -> void:
	reclamos += 1
	ruido = 35.0
	_luz_vecina.visible = true
	_vecina_ventana.visible = true
	get_tree().create_timer(6.0).timeout.connect(func():
		_luz_vecina.visible = false
		_vecina_ventana.visible = false)
	var hora := "%d" % ((int(reloj) / 60) % 24)
	match reclamos:
		1:
			hud.decir("Señora Carmen", "¡Bajen esa música, cabros, por la cresta! ¡Son más de las %s!" % hora)
			if vecina_amiga:
				hud.decir("Señora Carmen", "¡Que les traje paciencia, no sordera!")
		2:
			hud.decir("Señora Carmen", "¡Última vez que les digo, por la cresta! ¡Voy a llamar a los carabineros!")
			if not _evento_pacos:
				_evento_pacos = true
				get_tree().create_timer(25.0 * maxf(_k, 0.2)).timeout.connect(_llegan_pacos)
		_:
			_perder()
	if reclamos < 3:
		hud.aviso("Reclamo %d de 3. Al tercero se acaba la tocata: baja el volumen en el ampli (E)." % reclamos, 6.0)


func _cortar_luz() -> void:
	sonido.efecto("chispa_electrica", Vector3(3.76, 1.7, -1.2), 0.0, 1.0, 4.0)
	sonido.efecto("corte_luz", Vector3(3.76, 1.7, -1.2), 0.0, 1.0, 5.0)
	luz = false
	tablero.activo = true
	_aplicar_luces(false, false)
	_actualizar_musica()


func _actualizar_musica() -> void:
	banda.sonando = luz and enchufado and not _musica_bloqueada and fase in [Fase.TOCATA, Fase.TOCATA2, Fase.RECUERDO]


# ---------------------------------------------------------------- eventos

func _rata() -> void:
	var r := _persona(Asistente.Estilo.POLERON, "Rata", Vector3(-1.5, 0, 14.6), PI, false, "rata")
	r.marca(true)
	r.interactuable.activo = true
	r.interactuable.texto = "Encarar al que se coló"
	r.interactuable.usado.connect(_on_rata.bind(r))
	hud.decir("Coca", "¡Nico, weón! ¡Alguien se saltó la pandereta del fondo!")


func _on_rata(r: Node3D) -> void:
	r.marca(false)
	r.interactuable.activo = false
	_empezar_dialogo(r)
	await _linea("Rata", "¡Wena, Nico! No me mirís así, weón. No ando con ni una.", r)
	await _linea("Rata", "Yo era amigo del Pato, ¿te acordai? El Rata. Le prestaba la guitarra.", r)
	var e := await _elegir(["Pásame la luca igual.", "Quédate. Pero por el portón la próxima.", "Fuera de aquí."])
	rata_trato = e
	match e:
		0:
			await _linea("Rata", "Ya, ya... toma. Rata la wea, Nico.", r)
			plata += PRECIO
			recaudado_entradas += PRECIO
			_rata_adentro(r)
		1:
			await _linea("Rata", "Gracias, weón. ¿Cachai que esa noche el Pato quería desenchufar?", r)
			await _linea("Rata", "Me lo dijo a mí. 'Una más y desenchufamos'. Siempre era una más.", r)
			_rata_adentro(r)
		_:
			await _linea("Rata", "Ya, ya. Me voy, filo. Igual se escucha desde el callejón.", r)
			r.ir_a([Vector3(-1.5, 0, 14.6)])
			r.llego.connect(r.queue_free, CONNECT_ONE_SHOT)
	_terminar_dialogo()


func _rata_adentro(r: Node3D) -> void:
	r.ir_a([Vector3(-3.6, 0, 9.4)])
	r.mirar_a = MIRAR_ESCENARIO
	r.interactuable.texto = "Conversar"
	r.interactuable.activo = true
	for c in r.interactuable.usado.get_connections():
		r.interactuable.usado.disconnect(c["callable"])
	r.interactuable.usado.connect(_usar_persona.bind(r))
	adentro.append(r)


func _fin_set_1() -> void:
	fase = Fase.ENTRETIEMPO
	t_fase = 0.0
	banda.sonando = false
	hud.decir("Jota", "¡Gracias, patio culiao! ¡Ahora viene la Jauría! ¡Diez minutos!")
	hud.decir("", "Entretiempo.")
	# Cambio de banda.
	var abajo := [Vector3(3.1, 0, 9.2), Vector3(2.5, 0, 9.8), Vector3(3.6, 0, 10.0)]
	for k in cables.size():
		var c: Node3D = cables[k]
		c.instrumento = Asistente.Instrumento.NINGUNO
		c.sentado = false
		c.tocando = false
		c.ir_a([FRENTE_ESCENARIO + Vector3(k * 0.5, 0, 0), abajo[k]])
		c.mirar_a = MIRAR_ESCENARIO
		c.pose = 3
	var mono: Node3D = jauria[1]
	mono.ir_a([Vector3(1.6, 0, 3.2)])
	# Llega la Vale.
	vale = Asistente.new()
	vale.estilo = Asistente.Estilo.EMO
	vale.ficha = "vale"
	vale.mujer = true
	vale.nombre = "Vale"
	vale.paciencia = 9999.0
	vale.position = LLEGADA
	main.add_child(vale)
	vale.interactuable.texto = "Cobrar entrada ($1.000)"
	vale.interactuable.usado.connect(_usar_persona.bind(vale))
	fila.append(vale)
	_reordenar_fila()


func _hablar_vale() -> void:
	_empezar_dialogo(vale)
	if vale.get_meta("hablo", false):
		await _linea("Vale", "Ve a escuchar a la Jauría, Nico. Yo me quedo aquí atrás.", vale)
		_terminar_dialogo()
		return
	vale.set_meta("hablo", true)
	await _linea("Vale", "Hace cinco años que no venía. El patio está igual. Más chico, pero igual.", vale)
	if borrachera.mareo() > 0.4:
		await _linea("Vale", "...¿Estái curado, Nico? Tení los ojos chiquititos.", vale)
		await _linea("Nico", "Es el humo de la máquina.")
		await _linea("Vale", "No hay máquina de humo.", vale)
	await _linea("Vale", "El Pato me escribió una carta esa semana. Decía que el tema nuevo no era pa mí.", vale)
	await _linea("Vale", "Era pa ti. \"Patio de luz\". Por las tocatas. Por esta casa.", vale)
	var opciones := ["Nunca lo terminó."]
	if cuaderno:
		opciones.push_front("Encontré su cuaderno. La última línea está en blanco.")
	var e := await _elegir(opciones)
	if cuaderno and e == 0:
		await _linea("Vale", "Entonces termínala tú. Él no sabía terminar nada. Tú sí.", vale)
	else:
		await _linea("Vale", "Él dejaba todo a medias. Menos a sus amigos.", vale)
	_terminar_dialogo()


func _empezar_set_2() -> void:
	if fase != Fase.ENTRETIEMPO:
		return
	fase = Fase.TOCATA2
	t_fase = 0.0
	_llegadas_hechas = 0
	_cortes_hechos = 0
	for k in jauria.size():
		var b: Node3D = jauria[k]
		b.ir_a([FRENTE_ESCENARIO + Vector3(k * 0.4 - 0.4, 0, 0), BANDA_POS[k][1]])
		b.llego.connect(_subir_a_tocar.bind(b, k), CONNECT_ONE_SHOT)
		b.pose = 0
	await _esperar(5.0)
	banda.bpm = 150.0
	banda.repertorio = "jauria"
	_set_volumen(true)
	_actualizar_musica()
	hud.decir("Mono", "Buenas noches. Somos la Jauría. Hace cinco años que no tocábamos aquí.")
	hud.decir("Mono", "Este va pal Pato.")


func _perro_al_escenario() -> void:
	_perro = Quiltro.new()
	_perro.pose = Quiltro.Pose.PARADO
	_perro.color_pelo = Color(0.55, 0.38, 0.2)
	_perro.position = Vector3(4.75, 0, -6.0)
	main.add_child(_perro)
	var tw := create_tween()
	tw.tween_property(_perro, "position", Vector3(4.75, 0, 1.5), 4.0 * maxf(_k, 0.2))
	tw.tween_property(_perro, "position", Vector3(1.2, 0.4, 2.6), 2.5 * maxf(_k, 0.2))
	_perro.look_at_from_position(_perro.position, Vector3(4.75, 0, 1.5))
	hud.decir("Público", "¡Jajaja! ¡Se subió un quiltro al escenario, weón!")
	_inter("perro", Vector3(1.2, 0.8, 2.6), Vector3(0.8, 0.8, 0.9), "Sacar al perro", _on_perro)


func _on_perro() -> void:
	inter["perro"].queue_free()
	inter.erase("perro")
	hud.decir("Nico", "¡Fuera, Canelo! ¡Pa la casa!")
	hud.decir("Público", "¡Nooo, déjalo! ¡Canelo, Canelo!")
	var tw := create_tween()
	tw.tween_property(_perro, "position", Vector3(4.75, 0, 1.0), 1.5)
	tw.tween_property(_perro, "position", Vector3(4.75, 0, -12.0), 4.0)
	tw.tween_callback(_perro.queue_free)


func _llegan_pacos() -> void:
	if fase not in [Fase.TOCATA, Fase.TOCATA2, Fase.ENTRETIEMPO]:
		return
	sonido.efecto("sirena_carabineros", Vector3(30.0, 1.0, -14.5), -2.0, 1.0, 18.0)
	sonido.efecto("radio_estatica", LLEGADA + Vector3(0, 1.3, 0), -4.0, 1.0, 3.0)
	var p := _persona(Asistente.Estilo.CARABINERO, "Carabinero", LLEGADA, 0.0, false, "carabinero")
	p.interactuable.texto = "Hablar con el carabinero"
	p.interactuable.usado.connect(_on_pacos.bind(p))
	p.ir_a([Vector3(4.75, 0, -11.0)])
	p.marca(true)
	hud.decir("Público", "Chucha... llegaron los pacos.")
	p.llego.connect(func(): p.interactuable.activo = true, CONNECT_ONE_SHOT)


func _on_pacos(p: Node3D) -> void:
	p.marca(false)
	p.interactuable.activo = false
	_empezar_dialogo(p)
	var antes: bool = banda.sonando
	banda.volumen_db = -18.0
	await _linea("Carabinero", "Buenas noches. Tenemos una denuncia por ruidos molestos. ¿Usted es el dueño de casa?", p)
	await _linea("Nico", "Es de mi abuela. Yo organizo.")
	var e := await _elegir(["Bajamos altiro, mi cabo.", "Es la última tocata de la casa, mi cabo. Se vende."])
	if e == 0:
		await _linea("Carabinero", "Bien. Volumen bajo hasta el final. Si volvemos, se acaba la fiesta.", p)
		_set_volumen(false)
		_volumen_forzado = 90.0 * _k
		ruido = 0.0
	else:
		if vecina_amiga:
			await _linea("Señora Carmen", "¡Déjelos, mi cabo! ¡Yo les di permiso! ¡Son buenos cabros!")
			await _linea("Carabinero", "...¿Usted hizo la denuncia, señora?", p)
			await _linea("Señora Carmen", "¡Me equivoqué de casa!")
			await _linea("Carabinero", "Ya. Que no se repita.", p)
			reclamos = 0
			ruido = 10.0
		else:
			await _linea("Carabinero", "No me interesa si se vende o no. La próxima denuncia, se acaba.", p)
			ruido = 20.0
	banda.volumen_db = 0.0 if volumen_alto else -14.0
	banda.sonando = antes
	p.ir_a([LLEGADA])
	p.llego.connect(p.queue_free, CONNECT_ONE_SHOT)
	_terminar_dialogo()


# ================================================================ lo raro

func _niño_en_escenario(a: Node3D) -> void:
	await _esperar(2.5)
	if fase != Fase.TOCATA2:
		return
	_musica_bloqueada = true
	_cortar_luz()
	a.queue_free()
	hud.limpiar_subtitulos()
	await _esperar(1.5)
	hud.decir("???", "...aquí siempre tocaba él.")
	hud.decir("Nico", "¿Cabro? ...¿Dónde te metiste?")


func _aparece_flyer() -> void:
	flyer = Interactuable.new()
	flyer.tam = Vector3(0.5, 0.15, 0.6)
	flyer.texto = "Recoger el papel"
	flyer.position = Vector3(1.0, 0.43, 0.95)
	var hoja := MeshInstance3D.new()
	hoja.mesh = _quad(Vector2(0.3, 0.42))
	hoja.material_override = MAT_FLYER
	hoja.rotation = Vector3(-PI * 0.5, 0.4, 0)
	flyer.add_child(hoja)
	flyer.usado.connect(_recuerdo)
	main.add_child(flyer)
	hud.decir("Feña", "Oye, Nico... ¿quién dejó eso en el escenario?")
	hud.decir("Feña", "Nadie se ha subido, weón. Te lo juro.")


func _recuerdo() -> void:
	fase = Fase.RECUERDO
	sonido.activo(false, 3.0)
	sonido.multitud(0.0)
	flyer.queue_free()
	if jugador.cargado:
		jugador.soltar(main, jugador.punto_al_frente()).queue_free()
		_carga_tipo = ""
	jugador.bloqueado = true
	ampli.activo = false
	hud.mostrar_stats(false)
	hud.limpiar_subtitulos()
	sonidos.reproducir("amb_sirena_lejana", -6.0, false)
	await _linea("", "TOCATA EN EL PATIO. 14 de julio, 2001. Entrada liberada.")
	await hud.fundido(1.0, 0.8)

	for a in fila + adentro + pedidos:
		if is_instance_valid(a):
			a.queue_free()
	for b in jauria + cables:
		if is_instance_valid(b):
			b.visible = false
	if vale and is_instance_valid(vale):
		vale.visible = false
	fila.clear()
	adentro.clear()
	pedidos.clear()
	post.set_shader_parameter("saturacion", 0.0)
	post.set_shader_parameter("grano", 0.18)
	post.set_shader_parameter("contraste", 1.35)
	_aplicar_luces(true, true)
	lluvia.sonando = true
	_lluvia_visual = Lluvia.new()
	main.add_child(_lluvia_visual)
	_figura = _crear_figura()

	await hud.fundido(0.0, 1.5)
	await _linea("", "Llovía.")
	await _linea("Pato", "Nico, está entrando agua al escenario. ¿Desenchufamos?", _figura)
	await _linea("Nico", "Tranqui, es un alargador no más. Aguanta.")
	await _linea("Pato", "...Ya po. Una más y nos vamos. El tema nuevo.", _figura)
	await _linea("Pato", "Todavía no tiene final. Lo inventamos tocando.", _figura)
	_musica_bloqueada = false
	banda.repertorio = "patio_de_luz"
	banda.sonando = true
	banda.volumen_db = 0.0
	await _esperar(4.0)

	hud.destello()
	banda.sonando = false
	_aplicar_luces(false, false)
	await hud.fundido(1.0, 0.05)
	lluvia.volumen_db = 6.0
	await _linea("Nico", "Yo enchufé todo a ese alargador.")
	await _linea("Nico", "Nunca terminamos el tema.")
	lluvia.sonando = false
	if _lluvia_visual:
		_lluvia_visual.queue_free()
		_lluvia_visual = null

	ambiente.restaurar_post()
	sonido.activo(true, 4.0)
	fase = Fase.FINAL
	_aplicar_luces(false, true)
	# Final: el tema del Pato. Con el cuaderno, completo; sin él, lento y sin final.
	banda.repertorio = "patio_de_luz_final" if cuaderno else "patio_de_luz"
	banda.velocidad = 1.0 if cuaderno else 0.55
	banda.sonando = true
	jugador.bloqueado = false
	await hud.fundido(0.0, 2.5)
	hud.decir("", "No queda nadie en el patio. La banda sigue sonando.")


func _crear_figura() -> Node3D:
	var f := Asistente.new()
	f.color_ropa = Color(0.1, 0.1, 0.11)
	f.color_piel = Color(0.55, 0.55, 0.57)
	f.altura = 1.05
	f.ficha = "pato"
	f.estilo = Asistente.Estilo.METALERO
	f.mujer = false
	f.instrumento = Asistente.Instrumento.GUITARRA
	f.sin_interaccion = true
	f.position = Vector3(0.2, 0.4, 2.0)
	f.rotation.y = 0.0
	main.add_child(f)
	return f


# ================================================================ finales

func _final() -> void:
	fase = Fase.TERMINADO
	banda.sonando = false
	_aplicar_luces(false, false)
	jugador.bloqueado = true
	await hud.fundido(1.0, 0.05)
	hud.limpiar_subtitulos()
	await _esperar(2.0)
	await _linea("Pato", "Te estaba esperando pa terminar el tema.")
	if borrachera.tomadas >= 3:
		await _linea("Pato", "¿Tomaste? Te dije que no se toma cuando hay cables enchufados.")
		await _linea("Nico", "...Fueron unas pocas.")
		await _linea("Pato", "Eso decía yo.")
	if cuaderno:
		await _linea("Nico", "Traje tu cuaderno. La última línea la escribí yo.")
		await _linea("Pato", "...¿Y cómo termina?")
		await _linea("Nico", "\"Que no se apague el patio.\"")
		await _linea("Pato", "Filete.")
	else:
		await _linea("Nico", "No sé cómo termina, Pato.")
		await _linea("Pato", "Yo tampoco. Por eso te esperaba.")
	await _esperar(1.5)
	var lineas := PackedStringArray(["LE TOCATA", "", "Noche 1 de 5", "",
		"Entradas: $%s   ·   Chelas: $%s" % [_miles(recaudado_entradas), _miles(recaudado_chelas)],
		"La señora Carmen: %s" % ("amiga" if vecina_amiga else "enojada"),
		"Alargador: %s" % ("nuevo" if alargador_nuevo else "el de esa noche"),
		"El cuaderno del Pato: %s" % ("terminado" if cuaderno else "en la caja"),
		"", "FIN DEL DEMO"])
	hud.cartel("\n".join(lineas))
	await _esperar(3.0)
	_puede_reiniciar = true
	_seguir = true
	hud.prompt("[E] Seguir a la Noche 2")


## Al terminar la noche, E sigue a la siguiente; al perder, vuelve a empezar esta.
var _seguir := false


func _reiniciar() -> void:
	var cfg := get_node_or_null("/root/Config")
	if cfg == null or rapido:
		get_tree().reload_current_scene()
		return
	if _seguir:
		cfg.pendiente = _datos_siguiente_noche()
		if not str(_retomar.get("punto", "")).begins_with("atajo") and _retomar.get("punto", "") != "tocata":
			cfg.guardar_partida(cfg.pendiente)
	else:
		# Vuelve al último punto de control de esta noche (o a como empezó).
		var guardada: Dictionary = cfg.info_partida(cfg.slot)
		cfg.pendiente = guardada if int(guardada.get("noche", 1)) == noche else _retomar
	cfg.abrir_juego(get_tree())


## La partida con que empieza la noche siguiente: las decisiones de esta y las de antes.
func _datos_siguiente_noche() -> Dictionary:
	tomadas = maxi(tomadas, borrachera.tomadas)
	cata_foto = cata_foto or escenas.cata_foto
	if escenas.pareja_resultado >= 0:
		pareja = escenas.pareja_resultado
	var d := {}
	for k in _claves_partida():
		d[k] = get(k)
	d["bolsillo"] = []
	d["recuerdos_casa"] = {}
	d["noche"] = noche + 1
	d["punto"] = "n%d_tarde" % (noche + 1)
	d["lugar"] = "Noche %d · El despertar" % (noche + 1)
	return d


func _perder() -> void:
	fase = Fase.TERMINADO
	banda.sonando = false
	jugador.bloqueado = true
	hud.mostrar_stats(false)
	hud.decir("", "Se escuchan sirenas en la esquina. Esta vez no se van.")
	await hud.fundido(1.0, 2.5)
	hud.cartel("Volvieron los carabineros.\nSe acabó la tocata.\n\nRecaudado: $%s" % _miles(recaudado_entradas + recaudado_chelas))
	await _esperar(3.0)
	_puede_reiniciar = true
	hud.prompt("[E] Intentar de nuevo")


# ================================================================ utilidades

func _esperar(seg: float) -> void:
	await get_tree().create_timer(seg * _k).timeout


func _miles(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out



# ================================================================ la casa (lore)
## Cosas de la casa que cuentan la historia. Ninguna es obligatoria: el demo se puede terminar
## sin entrar, pero el que recorre la casa entiende mejor a la abuela, al Pato y la venta.

const COSAS_CASA := {
	"fotos_abuela": [Vector3(2.6, 1.45, -9.55), "Mirar las fotos"],
	"contrato": [Vector3(2.9, 1.35, -9.4), "Leer el papel"],
	"tele": [Vector3(-1.4, 1.25, -9.25), "Tele"],
	"telefono": [Vector3(-0.17, 1.33, -3.0), "Teléfono"],
	"colchon_pato": [Vector3(-1.2, 3.5, -1.0), "Colchón"],
	"ampli_pato": [Vector3(-0.3, 3.75, -3.8), "Ampli viejo"],
	"puerta_abuelo": [Vector3(-0.1, 4.3, -4.775), "Puerta cerrada"],
	"compu_nico": [Vector3(-2.2, 4.2, -9.45), "Computador"],
	"guitarra_nico": [Vector3(-0.2, 3.6, -6.2), "Guitarra"],
	"radio_fondo": [Vector3(-1.75, 1.0, -3.2), "Radio"],
	"calefon": [Vector3(-3.6, 2.3, -1.0), "Calefón"],
	"vitrina": [Vector3(0.45, 1.8, -9.0), "Vitrina"],
}


func _crear_casa() -> void:
	_inter("puerta_calle", Vector3(0, 1.45, -10.12), Vector3(1.0, 2.1, 0.3), "Abrir la puerta", _on_puerta_calle)
	for clave in COSAS_CASA:
		var d: Array = COSAS_CASA[clave]
		_inter("casa_" + clave, d[0], Vector3(0.5, 0.5, 0.5), d[1], _on_cosa_casa.bind(clave))


func _on_puerta_calle() -> void:
	# Ojo: en casa.tscn el hueco del muro (CSG) también se llama Puerta_Calle; la hoja que gira
	# es la de casa_chilena.gd.
	var puerta := main.get_node_or_null("Detalles_Casa/_gen_casa/Fachada/Puerta_Calle") as Node3D
	if puerta == null:
		return
	_puerta_abierta = not _puerta_abierta
	inter["puerta_calle"].texto = "Cerrar la puerta" if _puerta_abierta else "Abrir la puerta"
	var tw := create_tween()
	tw.tween_property(puerta, "rotation:y", -1.6 if _puerta_abierta else 0.0, 0.6).set_trans(Tween.TRANS_SINE)


func _es_de_noche() -> bool:
	return fase >= Fase.CENA


func _on_cosa_casa(clave: String) -> void:
	if _en_dialogo > 0:
		return
	var vez: int = recuerdos_casa.get(clave, 0)
	recuerdos_casa[clave] = vez + 1
	var noche := _es_de_noche()
	_empezar_dialogo()
	match clave:
		"fotos_abuela":
			await _linea("Nico", "La abuela con el Tata en Cartagena, el 71. Ella con el mismo peinado que tiene ahora.")
			await _linea("Nico", "Y esta es del cumpleaños del Pato, en el patio. Los dos con la cara llena de torta.")
			if noche:
				await _linea("", "En la foto del cumpleaños, alguien está parado detrás del parrón. No lo habías visto nunca.")
		"contrato":
			await _linea("Nico", "\"Promesa de compraventa\". Entrega del inmueble: 30 de agosto. Firmado por ella.")
			await _linea("Nico", "Hay una lista escrita a mano: \"llevar: loza, máquina, fotos, caja del Pato\".")
		"tele":
			if noche:
				await _linea("", "La tele está prendida en un canal sin señal. Entre la estática se arma, un segundo, la silueta del patio.")
				await _linea("Nico", "...La abuela la deja prendida pa no sentirse sola. Eso es.")
			else:
				await _linea("Nico", "Las noticias. Lluvia pal fin de semana. Ojalá que no.")
		"telefono":
			if noche and vez == 0:
				await _linea("", "El teléfono suena una vez. Contestas. Del otro lado se escucha una batería, lejos, como bajo el agua.")
				await _linea("Nico", "¿Aló? ...¿Aló?")
				await _linea("", "Cortan.")
			else:
				await _linea("Nico", "El teléfono de disco. La abuela se sabe todos los números de memoria.")
		"colchon_pato":
			await _linea("Nico", "El Pato se quedaba aquí cuando peleaba con su viejo. O sea, casi todos los fines de semana.")
			await _linea("Nico", "La abuela nunca quiso sacar el colchón.")
			if noche:
				await _linea("", "El colchón está hundido, como si alguien se acabara de levantar.")
		"ampli_pato":
			await _linea("Nico", "El ampli del Pato. Diez watts y un zumbido que no se le quitaba nunca.")
			if noche:
				await _linea("", "Está desenchufado. Igual zumba.")
		"puerta_abuelo":
			await _linea("", "Está con llave. Era la pieza del Tata. Nadie entra desde el 98.")
			if noche and vez > 0:
				await _linea("", "Por debajo de la puerta sale luz. Y se apaga cuando te acercas.")
		"compu_nico":
			await _linea("Nico", "El chat abierto. La Vale está conectada: \"ya voy, guárdame una chela\".")
			await _linea("Nico", "En el escritorio hay una carpeta que se llama \"patio de luz - maquetas\". No la abro hace cinco años.")
		"guitarra_nico":
			await _linea("Nico", "La primera guitarra. La compramos con el Pato en el persa, a medias. Él la afinaba, yo la rompía.")
		"radio_fondo":
			if noche:
				await _linea("", "La radio a pilas se prende sola. Un locutor dice la hora: \"once y cuarto\". Después, solo lluvia.")
			else:
				await _linea("Nico", "La radio del Tata. Todavía tiene puesta la radio de las noticias, la de siempre.")
		"calefon":
			await _linea("Nico", "El calefón con su llamita azul. La abuela le dice \"el Lucho\". No sé por qué.")
		"vitrina":
			await _linea("Nico", "La loza buena. Se usó dos veces: el matrimonio de mi mamá y el funeral del Pato.")
	_terminar_dialogo()



# ================================================================ lo raro de la noche
## Terror psicológico a fuego lento. Nada ataca: las cosas solo están donde no deberían.
## - Una silueta en la ventana de la pieza de Nico, que se ve desde la calle y desaparece si la
##   miras mucho rato o si subes.
## - Alguien parado al fondo del pasaje, bajo el farol, que no está cuando te acercas.
## - En el segundo set, la música se corta tres segundos y todo el público te mira.

func _sombra(pos: Vector3, rot_y: float) -> Node3D:
	var f := Asistente.new()
	f.ficha = "sombra"
	f.estilo = Asistente.Estilo.POLERON
	f.mujer = false
	f.color_ropa = Color(0.04, 0.04, 0.05)
	f.color_piel = Color(0.1, 0.1, 0.11)
	f.color_pelo = Color(0.02, 0.02, 0.02)
	f.sin_interaccion = true
	f.mirar_jugador = false
	f.position = pos
	f.rotation.y = rot_y
	f.pose = 0
	main.add_child(f)
	return f


func _crear_sombras() -> void:
	# En la pieza de Nico, de pie frente a la ventana de la fachada (mira a la calle, -z).
	_sombra_ventana = _sombra(Vector3(-2.0, 3.22, -9.45), PI)
	_sombra_ventana.visible = false
	# Al fondo del pasaje, junto al último farol.
	_sombra_pasaje = _sombra(Vector3(-46.0, 0.04, -18.2), PI * 0.5)
	_sombra_pasaje.visible = false


func _proceso_raro(delta: float) -> void:
	var pj := jugador.global_position
	# Silueta en la ventana: aparece cuando estás en la calle, de espaldas a la casa o lejos.
	if _sombra_ventana and is_instance_valid(_sombra_ventana):
		var en_calle := pj.z < -12.5
		if not _sombra_ventana.visible and en_calle and t_fase > 60.0 * _k:
			_sombra_ventana.visible = true
		if _sombra_ventana.visible:
			var hacia := (_sombra_ventana.global_position + Vector3(0, 1.5, 0)) - (pj + Vector3(0, 1.6, 0))
			var cam := jugador.get_viewport().get_camera_3d()
			var mirando := cam != null and (-cam.global_transform.basis.z).dot(hacia.normalized()) > 0.95
			if mirando:
				_t_visto += delta
			if _t_visto > 1.8 or pj.y > 2.5 or not en_calle and pj.z > -9.0:
				_sombra_ventana.queue_free()
				_sombra_ventana = null
				if _t_visto > 1.8:
					hud.decir("", "La luz de la pieza de arriba parpadea. Ya no hay nadie en la ventana.")
	# El del fondo del pasaje: se va si te acercas a menos de 18 m.
	if _sombra_pasaje and is_instance_valid(_sombra_pasaje):
		if not _sombra_pasaje.visible and fase == Fase.TOCATA2:
			_sombra_pasaje.visible = true
		if _sombra_pasaje.visible and pj.distance_to(_sombra_pasaje.global_position) < 18.0:
			_sombra_pasaje.queue_free()
			_sombra_pasaje = null
	# El público te mira.
	if fase == Fase.TOCATA2 and not _momento_raro and t_fase > 150.0 * _k and banda.sonando and luz:
		_momento_raro = true
		_todos_miran()


func _todos_miran() -> void:
	banda.sonando = false
	_musica_bloqueada = true
	var antes := {}
	for a in adentro:
		if is_instance_valid(a):
			antes[a] = a.mirar_a
			a.bailando = false
			a.mirar_a = jugador.global_position
			a.mirar_jugador = true
	await _esperar(3.5)
	for a in antes:
		if is_instance_valid(a):
			a.mirar_a = antes[a]
	# Si mientras tanto llegó el cabro y cortó la luz, eso manda.
	if luz and fase == Fase.TOCATA2:
		_musica_bloqueada = false
		banda.sonando = true
	hud.decir("Público", "¡Eeeeh! ¡Otra, otra!")
	hud.decir("Nico", "...¿Nadie más vio eso?")



# ================================================================ partidas guardadas
## Puntos de control: "tarde" (recién despierto) y "noche" (la once, antes de abrir).
## Se guarda lo que cambia la historia; lo demás se reconstruye.

const CLAVES_PARTIDA := ["plata", "alargador_nuevo", "cuaderno", "vecina_amiga", "hablo_con_carmen",
	"vio_caja_pato", "vio_oveja", "tiene_kuchen", "recuerdos_casa"]


func _guardar(punto: String, lugar: String) -> void:
	var cfg := get_node_or_null("/root/Config")
	if cfg == null or rapido or _retomar.get("punto", "") == "tocata":
		return  # el atajo de la tocata no pisa las partidas guardadas
	var d := {"punto": punto, "lugar": lugar, "noche": noche}
	for k in _claves_partida():
		d[k] = get(k)
	d["bolsillo"] = Array(bolsillo)
	cfg.guardar_partida(d)
	pausa.punto_de_control = lugar
	hud.aviso("Partida guardada", 2.0)


## Lo que se guarda en la partida (cada noche agrega lo suyo).
func _claves_partida() -> Array:
	return CLAVES_PARTIDA + ["rata_trato", "cata_foto", "tomadas", "pareja"]


func _cargar_claves() -> void:
	for k in _claves_partida():
		if _retomar.has(k):
			set(k, _retomar[k])
	bolsillo.clear()
	for c in _retomar.get("bolsillo", []):
		bolsillo.append(str(c))
	pausa.punto_de_control = str(_retomar.get("lugar", ""))


func _flyer_pegado(i: int) -> void:
	var hoja := MeshInstance3D.new()
	hoja.mesh = _quad(Vector2(0.3, 0.42))
	hoja.material_override = MAT_FLYER
	if i < 5:
		# En el costado oriente del poste, mirando a la calle (el frente lo tapa el farol).
		var x_poste := roundf(POSTES_FLYER[i].x / 22.0) * 22.0
		hoja.position = Vector3(x_poste + sin(1.0) * 0.2, POSTES_FLYER[i].y + 0.05, -18.7 + cos(1.0) * 0.2)
		hoja.rotation.y = 1.0
	else:
		hoja.position = POSTES_FLYER[i] + Vector3(0, 0.05, 0.02)
	hoja.rotation.z = randf_range(-0.1, 0.1)
	main.add_child(hoja)


func _retomar_tarde() -> void:
	_cargar_claves()
	ambiente.hora = 0
	jugador.global_position = INICIO_JUGADOR
	jugador.rotation.y = atan2(INICIO_JUGADOR.x - ABUELA_SILLA.x, INICIO_JUGADOR.z - ABUELA_SILLA.z)
	_luces_casa_encendidas(true)
	fase = Fase.TARDE
	t_fase = 0.0
	hud.fundido(1.0, 0.0)
	hud.fundido(0.0, 1.5)
	hud.aviso("Noche 1 · La tarde", 3.0)


## Atajo para probar (tocata.bat): la tarde, la once y todas las misiones opcionales hechas,
## y la tocata empieza al tiro con Nico en el patio. No guarda partida.
func _atajo_tocata() -> void:
	_retomar["alargador_nuevo"] = true
	_retomar["cuaderno"] = true
	_retomar["vecina_amiga"] = true
	_retomar["hablo_con_carmen"] = true
	_retomar["vio_caja_pato"] = true
	_retomar["vio_oveja"] = true
	_retomar["bolsillo"] = ["alargador nuevo", "cuaderno del Pato"]
	_retomar_noche()
	for c in ["caja_cables", "caja_pato"]:
		if inter.has(c):
			inter[c].texto = "Caja de cables" if c == "caja_cables" else "Caja del Pato"
	# La once ya pasó: la abuela se fue a su pieza.
	abuela.position = Vector3(2.3, 0.47, -6.45)
	abuela.rotation.y = 0.0
	abuela.mirar_jugador = false
	abuela.interactuable.texto = "Abuela"
	hud.limpiar_subtitulos()
	_on_porton()
	jugador.global_position = Vector3(0.0, 0.1, 6.0)
	jugador.rotation.y = 0.0  # mirando al escenario


func _retomar_noche() -> void:
	_cargar_claves()
	# La tarde ya se hizo: pan, sillas, basura, flyers, chelas.
	tiene_pan = false
	pan_entregado = true
	sillas_puestas = 6
	var pila := casa.get_node_or_null("_gen_casa/Bodega/Pila_Sillas")
	if pila:
		for n in pila.get_children():
			n.visible = false
	var puestos := [Vector3(-2.2, 0, 7.6), Vector3(-1.4, 0, 7.9), Vector3(-0.6, 0, 7.7), Vector3(0.3, 0, 8.0),
		Vector3(-3.3, 0, 9.6), Vector3(1.2, 0, 7.8)]
	for k in 6:
		var v := _visual_carga("silla")
		main.add_child(v)
		v.position = puestos[k]
		v.rotation.y = PI + randf_range(-0.3, 0.3)
	for i in BASURA.size():
		if inter.has("basura_%d" % i):
			inter["basura_%d" % i].queue_free()
			inter.erase("basura_%d" % i)
	basura_recogida = BASURA.size()
	basura_botada = true
	if inter.has("flyers"):
		inter["flyers"].queue_free()
		inter.erase("flyers")
	for i in 5:
		_flyer_pegado(i)
	flyers_pegados = 5
	chelas_compradas = true
	cooler_listo = 2
	chelas = 24
	hielo = true
	# Llegó la Jauría y se probó sonido.
	_llega_jauria(false)
	for n in main.get_children():
		if n is StaticBody3D and n.has_node("Visual") and str(n.get("texto")).begins_with("Tomar"):
			n.queue_free()
	for tipo in ["bombo", "ampli", "estuche"]:
		_entregar_equipo(tipo)
	luz = true
	enchufado = true
	tablero.activo = false
	zapatilla.activo = false
	hud.limpiar_subtitulos()
	fase = Fase.PRUEBA
	hud.fundido(1.0, 0.0)
	_empezar_cena()
	jugador.global_position = INICIO_JUGADOR
	jugador.rotation.y = atan2(INICIO_JUGADOR.x - ABUELA_SILLA.x, INICIO_JUGADOR.z - ABUELA_SILLA.z)
	hud.fundido(0.0, 1.5)
