extends "res://scripts/demo/juego.gd"
## Director de la Noche 2, "La resaca" (ver historia/noche2.md). Hereda todo lo de la Noche 1
## (diálogo, cargables, fila, cobro, chelas, ruido, luces, guardado) y cambia lo que pasa:
##
## INTRO (Nico despierta en el colchón del Pato) → TARDE (latas de anoche → cajas de la mudanza →
## el fotolog de la Cata → chelas) → BANDA (llegan los Picaflores, empieza a llover) → PRUEBA
## (automático, alargador hasta el living, primer charco y el trapero) → CENA (once entre cajas)
## → TOCATA (los Picaflores en el living; la gente entra por la puerta de la calle, mojada) →
## ENTRETIEMPO (cassette de la Jauría en la radio; llega Canaleta Rota y su auto se queda pegado en
## un charco del pasaje) → TOCATA2 (Canaleta Rota en el living; en el coro final de "Velas" se corta
## la luz en toda la cuadra y el living termina el tema a capela con velas; Don Lucho trae más
## velas, el fusible con alambre) → RECUERDO (2001 desde la botillería) → FINAL (Don Lucho
## confiesa, la gente se va, la pizarra de Nico).
##
## Lo nuevo: los charcos (la gente entra mojada; si un charco alcanza el alargador y no se seca
## con el trapero, salta el automático) y la pizarra (qué cree Nico que pasó en 2001).

const Mudanza := preload("res://scripts/demo/mudanza.gd")
const Fotolog := preload("res://scripts/demo/fotolog.gd")
const EscenasTocataN2 := preload("res://scripts/demo/escenas_tocata.gd")
const EscenasN2 := preload("res://scripts/demo/escenas_n2.gd")

# ---------------------------------------------------------------- lugares
const INICIO_N2 := Vector3(-1.75, 3.22, -1.7)        # junto al colchón del Pato, segundo piso
const PUERTA_AFUERA := Vector3(0.3, 0.0, -10.9)       # vereda, frente a la puerta de la calle
const PUERTA_ADENTRO := Vector3(0.1, 0.42, -9.35)     # recién entrando al living
const FILA_N2: Array[Vector3] = [Vector3(0.9, 0, -11.0), Vector3(1.8, 0, -11.3), Vector3(2.7, 0, -11.6)]
## Del living a la cocina: por la puerta del pasillo, el pasillo y la puerta de la cocina.
const RUTA_COCINA: Array[Vector3] = [Vector3(-0.6, 0.42, -5.7), Vector3(-0.6, 0.42, -4.4),
	Vector3(-0.6, 0.42, -1.8), Vector3(0.7, 0.42, -1.8)]
const RADIO_TATA := Vector3(-1.75, 1.0, -3.2)
const REFRI := Vector3(0.55, 0.42, -3.35)
const PIZARRA := Vector3(-0.06, 4.6, -7.0)            # muro oriente de la pieza de Nico
const POSTE_CABLE := Vector3(0.3, 6.2, -18.52)        # el poste de enfrente (recuerdo)
const TECHO_CABLE := Vector3(-0.8, 5.1, -10.0)
const LUCHO_PUERTA := Vector3(0.15, 0.42, -9.1)

# Tiempos revisados con tools/duracion_n2.gd (plan de mejora, C1): la noche entera duraba unos
# 29 min. El entretiempo era la mitad del de la Noche 1 (300 s) y el apagón llegaba 50 s después
# de que todos miran a Nico (150 s), con toda la gente de la fiesta llegando en el primer minuto y
# medio. Ahora la fiesta respira y la gente sigue llegando hasta poco antes de que se corte la cuadra.
const DURACION_ENTRETIEMPO_N2 := 210.0
const T_APAGON := 300.0  # después del momento en que todos miran a Nico (150 s)
const LLEGADAS_N2_1: Array[float] = [5.0, 18.0, 32.0, 46.0, 62.0, 80.0, 100.0, 122.0, 146.0, 172.0, 200.0, 232.0, 265.0]
const LLEGADAS_N2_2: Array[float] = [10.0, 35.0, 65.0, 100.0, 175.0, 230.0]
## Cada cuánto crece un charco (fracción por segundo) y desde qué tamaño moja el alargador.
const CRECE_CHARCO := 0.045
const CHARCO_PELIGRO := 0.75

## Canaleta Rota (segundo set, ver historia/banda_nueva.md). Llegan en el entretiempo: el auto del
## papá del Pelusa se queda pegado en un charco del pasaje, frente a la botillería. Nico (y el
## Kevin) lo empujan y entran el ampli de la Ro y el bombo del Pelusa. Si nadie ayuda, a los
## DURACION_ENTRETIEMPO_N2 empujan solos y al rato entran ellos mismos sus cosas.
const T_LLEGA_CANALETA := 30.0
const T_ENTRAN_SOLOS := 75.0      # desde que bajan los equipos a la vereda
const T_ARMAR_CANALETA := 35.0    # lo que tardan en armar después de entrar los equipos
const T_MIN_SET_CANALETA := 150.0 # el set no empieza antes (el entretiempo respira)
const AUTO_CANALETA := Vector3(9.0, 0, -15.85)   # pista de la botillería (las micros van por -13,4)
const EMPUJE := 3.4                              # metros que lo sacan del charco (hacia -x)
## El coro final de "Velas" (canaleta_5) empieza a los 3:00: ahí se corta la cuadra.
const CORO_FINAL_VELAS := 180.0
## Lo mismo en tiempo de juego con música: "Siete cuadras" (3:19,5) + "Paraguas dado vuelta"
## (3:02,8) + 3:00 de "Velas". Cuenta solo mientras suena la banda (los cortes lo pausan, como al
## tema); sirve cuando el motor va acelerado (tools/duracion_n2.gd: Engine.time_scale no acelera
## el audio).
const SET_HASTA_CORO_VELAS := 199.5 + 182.8 + CORO_FINAL_VELAS
## Red de seguridad: si el tema no carga o la luz estuvo cortada demasiado rato, igual se corta.
const T_APAGON_MAXIMO := 900.0
const FRASES_PELUSA: Array[String] = ["Las baquetas las traigo en una bolsa de pan. Así no se mojan. Y huelen rico.",
		"El tarro de pintura es la percusión de la lluvia, weón. En el garage gotea justo encima del bombo.",
		"Mi papá no sabe que traje el auto. Bueno, ahora sabe. El charco le va a contar."]
const FRASES_JOACO: Array[String] = ["Una melodía sirve si se puede silbar en la micro. Si no, es puro ruido bonito.",
		"El pedal de delay es prestado. Hace dos años. Ya es mío por usucapión.",
		"¿La Fabi dijo algo de mí? ...No, por nada. Pregunto no más."]
const FRASES_RO: Array[String] = ["Perdón por el agua. Y por el ruido. Y por el auto. ...Perdón.",
		"Escribo las letras en servilletas de la U. Esta noche se me mojaron todas. Me las sé igual.",
		"Tu living suena bonito, Nico. Como si la casa también cantara."]
const FRASES_CONI: Array[String] = ["¿Cuántas cosas hay enchufadas en ese alargador? ...No, nada. Pregunto no más.",
		"Uno-dos-tres-cuatro, uno-dos-tres. Perdón, cuento en voz alta cuando estoy nerviosa.",
		"Ese tablero tiene fusibles de loza. Mi abuelo tenía uno igual. \"Nunca salta\", decía. Eso no es bueno, Nico."]

const FRASES_COBRO_N2: Array[String] = [
	"Toma, Nico. Vengo estilando, perdona.",
	"¿Aquí es? Pensé que era en el patio. Con esta lluvia...",
	"Una luca. Y dónde dejo el paraguas, weón.",
	"¿Tocan los Picaflores? Dicen que tocan en compases raros.",
	"Hola, Nico. Vi la foto en el flog de la Cata. ¿Quién es el de atrás?",
	"Me mojé entera en la micro. Igual vine.",
	"Toma. ¿Hay que sacarse los zapatos? Es la casa de tu abuela.",
]
const CONVERSAS_N2: Array[String] = [
	"Esto es como las tocatas de antes, en el living de alguien. La raja.",
	"Cuidado con el cable, weón, que está todo mojado.",
	"¿Viste el flog de la Cata? Hay uno atrás tuyo. Pura weá, seguro es el flash.",
	"Los Picaflores tocan en 7/8. No sé qué significa, pero se me enreda el pie.",
	"Tu abuela tiene la loza envuelta en diario. Igual que mi abuela cuando se cambió.",
	"Me dijeron que anoche se cortó la luz como tres veces. Aquí adentro ojalá que no.",
	"Llueve igual que esa vez, dicen. Yo no estaba, era chico.",
	"¿Dónde está el baño? ...¿Detrás de esas cajas?",
	"Hay una caja que dice PATO en la pieza del fondo. Nadie la ha tocado.",
	"Mañana hay paro de micros. O eso dijo mi vieja. Me da lo mismo, vivo a dos cuadras.",
	"Esto se llena más que el patio, weón. Estamos como sardinas.",
	"Me pisaron como diez veces. Igual la raja.",
	# Lo de anoche.
	"Anoche vi volar al Kevin. Hoy me cobró quinientos pesos por contarme cómo fue.",
	"¿Cachaste que anoche llegaron los pacos? Hoy con esta lluvia ni los pacos salen.",
	"¿Y el perro de anoche? El Canelo. Bailaba mejor que yo, weón.",
	"Dicen que la vecina de al lado ahora es fan tuya. O enemiga. No me quedó claro.",
	"Mi vieja dice que este barrio se queda sin luz cada vez que llueve. Desde siempre, dice.",
	"Estoy esperando que se me sequen las zapatillas. Llevo una hora. Ya son parte de mí.",
]

# ---------------------------------------------------------------- estado
var mudanza: Node
var cajas_movidas := 0
var vio_fotolog := false
var hablo_cata_tel := false
var kevin_pagado := false
var lucho_encarado := false
var pizarra_2 := -1
var vale_carta := false
var fena_demo := false
var charcos_secados := 0
var apagon := false
## Qué le respondió Nico a la Fran y el Bastián esta noche (escenas_n2.gd): -1 no les habló.
var pareja_n2 := -1
var escenas_n2: Node

var picaflores: Array = []          # [baterista (Tomi), guitarrista (Fabi)]
var charcos: Array = []             # [{nodo, inter, en_cable, tam}]
var _telefono_suena := false
var _kevin: Node3D
var _cata: Node3D
var _vale2: Node3D
var _lucho_n2: Node3D
var _luces_interior: Array[Light3D] = []
var _luces_living: Array[Light3D] = []
var _apagados: Array = []           # [nodo, visible] y [material, parametro, valor] del apagón
var _velas: Array[Node3D] = []
var _linterna: SpotLight3D
var _lluvia_patio: Node3D
var _lluvia_calle: Node3D
var _escenario_living: Node3D
var _pizarra: StaticBody3D
var _evento_jauria := false
var _evento_cata := false
var _evento_kevin := false
var _t_charco := 0.0
var _t_recorte := 0.0
var _cable_mojado := false
var _equipos_living: Node3D
var _prueba_hecha := false
var _rotulo_caja := ""
var _modo_trapero := "apoyado"
var _equipos_sueltos: Array[Node3D] = []
var _bolsas := {}                   # frases al azar sin repetir (ver _sin_repetir)
var _visitas_tito := {}
var _tito_apagon := false

var canaleta: Array = []            # [Pelusa (batería), Joaco (guitarra), Ro (voz y guitarra), Coni (bajo)]
var equipos_canaleta := 0
## 0 todavía no llegan, 1 el auto pegado, 2 empujando, 3 los equipos en la vereda, 4 armando,
## 5 tocando.
var _canaleta_estado := 0
var _t_canaleta := 0.0              # t_fase en que pasó al estado actual
var _auto_canaleta: Node3D
var _charco_auto: Node3D
var _cassette := false
var _fabi_74 := false
var _a_capela := false
var _auto_llegando := false
var _t_set_sonando := 0.0           # segundos de juego que lleva sonando el set de Canaleta


func _ready() -> void:
	noche = 2
	super()
	# Lo de la Noche 1 que no corre esta noche: el colado, el stage dive, la Cata y la pareja del
	# pasillo del patio. Esta noche tiene sus propias escenas (abajo).
	absurdos.set_process(false)
	escenas.set_process(false)
	mudanza = Mudanza.new()
	mudanza.main = main
	add_child(mudanza)
	escenas_n2 = EscenasN2.new()
	escenas_n2.juego = self
	add_child(escenas_n2)


# ================================================================ arranque

func _empezar() -> void:
	_cargar_claves()  # antes de preparar la casa: la caja del Pato depende del cuaderno
	_preparar_noche2()
	match str(_retomar.get("punto", "")):
		"n2_noche":
			_retomar_noche_n2()
		"n2_tocata":
			_atajo_tocata_n2()
		"n2_fin":
			_cartel_fin()
		_:
			_despertar()


## La casa como está esta semana: el living a medio embalar, la cocina con la loza en diarios.
func _preparar_noche2() -> void:
	mudanza.vaciar_living()
	# El refrigerador hace de cooler (afuera llueve).
	inter["cooler"].position = REFRI + Vector3(0, 0.9, -0.1)
	# El ampli (volumen) va junto al escenario del living; la zapatilla, donde llega el alargador.
	zapatilla.position = mudanza.ZAPATILLA_LIVING + Vector3(0, 0.05, 0)
	# Las cajas sueltas del living que hay que correr a la pieza del fondo.
	var rotulos: Array = mudanza.ROTULOS_CAJAS
	for i in mudanza.CAJAS_LIVING.size():
		_rotulo_caja = rotulos[i % rotulos.size()]
		var c := _cargable("caja", mudanza.CAJAS_LIVING[i], mudanza.ROT_CAJAS_LIVING[i])
		c.texto = "Tomar la caja (%s)" % _rotulo_caja
		c.set_meta("rotulo", _rotulo_caja)
	# El trapero, apoyado en el muro de la cocina, con su balde.
	var t := _cargable("trapero", mudanza.TRAPERO_LUGAR, mudanza.TRAPERO_ROT_Y)
	t.texto = "Tomar el trapero"
	_modo_trapero = "suelo"
	# Sin el cuaderno, la caja del Pato ya no está: "la abuela la llevó a la casa nueva".
	if not cuaderno:
		_mostrar_con_colision(main.get_node_or_null("Mudanza/Living/Caja_Pato"), false)
	# El portón del pasillo queda cerrado: esta noche se entra por la puerta de la calle.
	porton.position = PUERTA_ADENTRO + Vector3(0, 1.0, -0.25)
	porton.texto = "Abrir la tocata (puerta de la calle)"
	ampli.position = mudanza.ZAPATILLA_LIVING + Vector3(0.5, 0.45, 0.2)
	_crear_pizarra()
	_recolectar_luces_n2()
	# Las sillas de la Noche 1 ya no están en el patio y la bodega tiene las cajas del Pato.
	_lluvia_patio = Lluvia.new()
	_lluvia_patio.visible = false
	main.add_child(_lluvia_patio)
	_lluvia_calle = Lluvia.new()
	_lluvia_calle.centro = Vector3(0, 0, -15.6)
	_lluvia_calle.extension = Vector3(24.0, 0.5, 5.0)
	_lluvia_calle.visible = false
	main.add_child(_lluvia_calle)


func _recolectar_luces_n2() -> void:
	var interior := casa.get_node_or_null("_gen_casa/Interior")
	if interior:
		for l in interior.find_children("*", "Light3D", true, false):
			_luces_interior.append(l)
	# Dos ampolletas de color que traen los Picaflores (sin sombras: regla anti-parpadeo).
	var esc: Array = mudanza.BANDA_LIVING
	var centro: Vector3 = (esc[0][0] + esc[1][0]) * 0.5
	for k in 2:
		var l := OmniLight3D.new()
		l.light_color = [Color(1.0, 0.35, 0.25), Color(0.35, 0.55, 1.0)][k]
		l.light_energy = 1.4
		l.omni_range = 4.5
		l.shadow_enabled = false
		l.position = centro + Vector3(-0.7 + k * 1.4, 2.1, -0.9)  # sobre la tarima, del lado del living
		l.visible = false
		main.add_child(l)
		_luces_living.append(l)


func _aplicar_luces(guirnaldas: bool, escenario: bool) -> void:
	# En la Noche 2 no hay guirnaldas en el patio (llueve): la "luz" es la de la casa.
	super(false, false)
	for l in _luces_casa:
		l.visible = guirnaldas
	for l in _luces_interior:
		l.visible = guirnaldas
	for l in _luces_living:
		l.visible = escenario and guirnaldas
	_led_tablero.visible = not guirnaldas and fase >= Fase.PRUEBA and fase not in [Fase.FINAL, Fase.RECUERDO]


func _llover(si: bool) -> void:
	lluvia.sonando = si
	_lluvia_patio.visible = si
	_lluvia_calle.visible = si


# ================================================================ despertar

func _despertar() -> void:
	_cargar_claves()
	jugador.bloqueado = true
	ambiente.hora = 0
	reloj = 13.0 * 60.0
	luz = true
	_aplicar_luces(true, false)
	jugador.global_position = INICIO_N2
	jugador.rotation.y = PI * 0.75
	hud.fundido(1.0, 0.0)
	hud.cartel("NOCHE 2\nsábado")
	await _esperar(3.0)
	hud.cartel("")
	hud.fundido(0.0, 2.5)
	if tomadas >= 3:
		borrachera.nivel = 2.4  # la resaca: se ve doble un rato y se pasa sola
	await _esperar(1.0)
	_empezar_dialogo()
	await _linea("", "Despiertas en el colchón del Pato. No te acuerdas de haber subido.")
	if tomadas >= 3:
		await _linea("Nico", "Uf. La cabeza. ...¿Cuántas me tomé?")
	if cuaderno:
		await _linea("", "El cuaderno del Pato está abierto en el suelo, al lado tuyo.")
		await _linea("", "Debajo de \"Que no se apague el patio\" hay una línea nueva. No es tu letra.")
		await _linea("", "\"Pero si se apaga, que alguien sepa por qué.\"")
		await _linea("Nico", "...Anoche estaba muy cansado. Eso es. Lo escribí yo y no me acuerdo.")
	else:
		await _linea("", "En el suelo hay una púa. Verde, con un rayo. Era del Pato.")
	await _linea("Abuela", "¡Nicolás! ¡Es la una de la tarde! ¡Baja, que el patio está hecho un chiquero!")
	_terminar_dialogo()
	fase = Fase.TARDE
	t_fase = 0.0
	jugador.bloqueado = false
	hud.aviso("Baja a la cocina: la abuela te está llamando.", 4.0)
	_guardar("n2_tarde", "Noche 2 · El despertar (13:00)")


func _intro() -> void:
	_despertar()


# ================================================================ la tarde por etapas
## 0 latas de anoche → 1 cajas de la mudanza → 2 el fotolog → 3 chelas.

func _etapa_tarde() -> int:
	if basura_recogida < BASURA.size() or not basura_botada:
		return 0
	if cajas_movidas < mudanza.CAJAS_LIVING.size():
		return 1
	if not vio_fotolog:
		return 2
	return 3


func _tareas_tarde() -> Array:
	var lista := []
	match _etapa_tarde():
		0:
			lista.append(["Recoger las latas de anoche en el patio (%d/%d)" % [basura_recogida, BASURA.size()], basura_recogida >= BASURA.size()])
			if basura_recogida >= BASURA.size():
				lista.append(["Botar la bolsa en el tarro de la calle", basura_botada])
		1:
			lista.append(["Correr las cajas del living a la pieza del fondo (%d/%d)" % [cajas_movidas, mudanza.CAJAS_LIVING.size()], false])
		2:
			if not hablo_cata_tel:
				lista.append(["Contestar el teléfono", false])
			lista.append(["Ver el fotolog en el computador (tu pieza)", vio_fotolog])
		3:
			lista.append(["Comprar chelas y hielo donde Don Lucho", chelas_compradas])
			if chelas_compradas:
				lista.append(["Guardarlas en el refrigerador de la cocina (%d/2)" % cooler_listo, cooler_listo >= 2])
	if _etapa_tarde() >= 1 and not hablo_con_carmen:
		lista.append(["(Opcional) Hablar con la señora Carmen", false])
	if _etapa_tarde() >= 3 and not kevin_pagado and _kevin and is_instance_valid(_kevin):
		lista.append(["(Opcional) El Kevin te espera en la botillería", false])
	return lista


func _anunciar_etapa() -> void:
	var e := _etapa_tarde()
	if fase != Fase.TARDE or e == _etapa_vista:
		return
	_etapa_vista = e
	match e:
		1:
			hud.decir("Abuela", "Ahora ayúdame con las cajas del living, mijo. A la pieza del fondo.")
			hud.aviso("Nueva tarea: la mudanza", 4.0)
		2:
			_sonar_telefono()
		3:
			hud.decir("Nico", "Faltan las chelas. Donde Don Lucho.")
			hud.aviso("Nueva tarea: comprar las chelas", 4.0)
			_aparece_kevin()


func _tarde_completa() -> bool:
	return _etapa_tarde() == 3 and cooler_listo >= 2


func _revisar_tarde() -> void:
	if fase == Fase.TARDE and _tarde_completa():
		fase = Fase.BANDA
		t_fase = 0.0
		_llegan_picaflores()


func _texto_objetivo() -> String:
	match fase:
		Fase.INTRO:
			return ""
		Fase.TARDE:
			match _etapa_tarde():
				0:
					if basura_recogida >= BASURA.size():
						return "Bota la bolsa en el tarro de la calle"
					if abuela and not abuela.get_meta("hablo_n2", false):
						return "Baja a hablar con la abuela (cocina)"
					return "Recoge las latas de anoche en el patio"
				1:
					if jugador.cargado and _carga_tipo == "caja":
						return "Deja la caja en la pieza del fondo (E)"
					return "Corre las cajas del living a la pieza del fondo"
				2:
					if _telefono_suena:
						return "Contesta el teléfono (pasillo)"
					return "Mira el fotolog de la Cata en tu computador (segundo piso)"
				3:
					if chelas_compradas:
						if jugador.cargado and _carga_tipo in ["pack", "hielo"]:
							return "Guárdalo en el refrigerador de la cocina"
						return "Trae las chelas y el hielo de la vereda de la botillería"
					return "Compra chelas y hielo donde Don Lucho (botillería)"
		Fase.BANDA:
			if equipos < 3:
				return "Entra los equipos de los Picaflores al living (%d/3)" % equipos
			return "Habla con la Fabi"
		Fase.PRUEBA:
			if not luz:
				return "Sube el automático (tablero de la cocina)"
			if not enchufado:
				return "Enchufa el alargador junto al escenario del living"
			if not charcos.is_empty():
				return "Seca el charco con el trapero (cocina)"
			return "Prueba de sonido"
		Fase.CENA:
			if porton and not porton.activo:
				return "Toma once con la abuela (cocina)"
			return "Abre la tocata (puerta de la calle)"
		Fase.TOCATA, Fase.TOCATA2:
			if apagon:
				if _lucho_n2 and is_instance_valid(_lucho_n2) and not tablero.activo:
					return "Habla con Don Lucho (puerta de la calle)"
				return "Revisa el tablero de la cocina con la linterna"
			if not luz:
				return "¡Se cortó la luz! Sube el automático en la cocina"
			if _cable_mojado:
				return "¡Hay agua en el alargador! Sécala con el trapero"
			if not fila.is_empty():
				return "Hay gente en la puerta: cóbrales la entrada"
			if ruido > 70.0:
				return "¡Mucho ruido! Baja el volumen del ampli"
			if not pedidos.is_empty():
				return "Alguien pide una chela (en el refri)"
			if not charcos.is_empty():
				return "Seca los charcos antes que lleguen al cable"
			return "Cuida la tocata: cobra, vende chelas, seca los charcos"
		Fase.ENTRETIEMPO:
			match _canaleta_estado:
				1:
					return "Canaleta Rota se quedó pegada en el pasaje: ayuda a empujar el auto"
				2:
					return "¡Empuja!"
				3:
					if jugador.cargado and _carga_tipo in ["bombo", "ampli"]:
						return "Llévalo al escenario del living"
					return "Entra los equipos de Canaleta Rota al living (%d/2)" % equipos_canaleta
				4:
					return "Canaleta Rota está armando. Conversa con la gente"
			return "Entretiempo: conversa con la gente"
		Fase.FINAL:
			if _pizarra and _pizarra.activo:
				return "Sube a tu pieza"
	return ""


## Flechas verdes de senales.gd para esta noche.
func objetivos_noche() -> Array:
	var lleva: String = _carga_tipo if jugador.cargado else ""
	var r: Array = []
	if fase == Fase.TARDE:
		if lleva == "basura":
			return [[TARRO + Vector3(0, 0.8, 0), "TARRO DE BASURA"]]
		if lleva == "caja":
			return [[mudanza.DESTINO_CAJAS + Vector3(0, 0.6, 0), "PIEZA DEL FONDO"]]
		if lleva in ["pack", "hielo"]:
			return [[REFRI + Vector3(0, 1.0, 0), "REFRIGERADOR"]]
		match _etapa_tarde():
			0:
				if abuela and not abuela.get_meta("hablo_n2", false):
					return [[abuela.global_position + Vector3(0, 1.2, 0), "ABUELA"]]
				for k in BASURA.size():
					if inter.has("basura_%d" % k):
						r.append([BASURA[k] + Vector3(0, 0.2, 0), ""])
				_cargables_de(r, ["basura"])
			1:
				_cargables_de(r, ["caja"])
			2:
				if _telefono_suena:
					return [[COSAS_CASA["telefono"][0], "TELÉFONO"]]
				return [[COSAS_CASA["compu_nico"][0], "COMPUTADOR"]]
			3:
				if not chelas_compradas:
					return [[DON_LUCHO + Vector3(0, 1.4, 0), "DON LUCHO (CHELAS)"]]
				_cargables_de(r, ["pack", "hielo"])
	elif fase == Fase.BANDA:
		if lleva in ["bombo", "ampli", "estuche"]:
			return [[_centro_escenario() + Vector3(0, 0.3, 0), "ESCENARIO (LIVING)"]]
		_cargables_de(r, ["bombo", "ampli", "estuche"])
	elif fase == Fase.ENTRETIEMPO:
		if lleva in ["bombo", "ampli"]:
			return [[_centro_escenario() + Vector3(0, 0.3, 0), "ESCENARIO (LIVING)"]]
		if _canaleta_estado == 1 and inter.has("auto_canaleta"):
			return [[inter["auto_canaleta"].global_position + Vector3(0, 0.6, 0), "EMPUJAR EL AUTO"]]
		if _canaleta_estado == 3:
			_cargables_de(r, ["bombo", "ampli"])
	elif fase in [Fase.PRUEBA, Fase.TOCATA, Fase.TOCATA2]:
		if apagon:
			if tablero.activo:
				return [[tablero.global_position, "TABLERO"]]
			return []
		if not charcos.is_empty():
			if lleva != "trapero":
				_cargables_de(r, ["trapero"])
				if r.is_empty():
					return []
				r[0][1] = "TRAPERO"
				return r
			for c in charcos:
				r.append([c["nodo"].global_position + Vector3(0, 0.1, 0), ""])
			return r
		if fase == Fase.PRUEBA:
			if not luz:
				return [[tablero.global_position, "TABLERO"]]
			if zapatilla.activo:
				return [[zapatilla.global_position, "ALARGADOR"]]
		if ruido >= 72.0 and volumen_alto and lleva == "":
			return [[ampli.global_position + Vector3(0, 0.3, 0), "AMPLI · BAJAR VOLUMEN"]]
	elif fase == Fase.FINAL and _pizarra and _pizarra.activo:
		return [[_pizarra.global_position, "PIZARRA"]]
	if r.size() == 1 and r[0][1] == "":
		r[0][1] = "AQUÍ"
	return r


func _cargables_de(r: Array, tipos: Array) -> void:
	for g in get_tree().get_nodes_in_group("cargables"):
		if is_instance_valid(g) and not g.is_queued_for_deletion() and str(g.get_meta("tipo", "")) in tipos:
			r.append([g.global_position + Vector3(0, 0.3, 0), ""])


# ---------------------------------------------------------------- visuales de lo que se carga

func _visual_carga(tipo: String) -> Node3D:
	match tipo:
		"caja":
			return mudanza.visual_caja(_rotulo_caja)
		"trapero":
			return mudanza.visual_trapero(_modo_trapero)
	return super(tipo)


func _tomar(i: StaticBody3D, tipo: String) -> void:
	if jugador.cargado:
		hud.aviso("Tienes las manos ocupadas.")
		return
	if tipo in ["caja", "trapero"]:
		# La caja se lleva como carga pesada (tapa la vista); el trapero, con su visual de mano.
		var v: Node3D = i.get_node("Visual")
		var en_mano: Node3D = v
		i.remove_child(v)
		if tipo == "trapero":
			v.queue_free()
			en_mano = mudanza.visual_trapero("mano")
		main.add_child(en_mano)
		i.queue_free()
		jugador.tomar(en_mano, tipo == "caja")
		sonido.efecto("bolsa_basura", null, -14.0, 0.8)
		_carga_tipo = tipo
		if tipo == "trapero":
			hud.aviso("Acércate a un charco y sécalo (E).", 3.0)
		return
	super(i, tipo)


func _on_accion_libre() -> void:
	if not jugador.cargado or _en_dialogo > 0:
		return
	var p: Vector3 = jugador.punto_al_frente(0.9)
	match _carga_tipo:
		"caja":
			if Vector2(p.x, p.z).distance_to(Vector2(mudanza.DESTINO_CAJAS.x, mudanza.DESTINO_CAJAS.z)) > 1.9:
				hud.aviso("Llévala a la pieza del fondo (por el pasillo).")
				return
			var v: Node3D = jugador.soltar(main, p)
			v.queue_free()
			_carga_tipo = ""
			mudanza.apilar_caja(cajas_movidas)
			cajas_movidas += 1
			sonido.efecto("golpe_seco", p + Vector3(0, 0.3, 0), -14.0, 1.3)
			hud.aviso("Caja en la pieza del fondo (%d/%d)" % [cajas_movidas, mudanza.CAJAS_LIVING.size()])
			if cajas_movidas >= mudanza.CAJAS_LIVING.size():
				mudanza.armar_escenario()
				hud.decir("Nico", "Listo el living. Con las cajas de la tele y unas tablas quedó un escenario.")
			_revisar_tarde()
		"trapero":
			# Con el trapero en la mano, E en el aire seca el charco más cercano si está a mano.
			var c = _charco_cerca(p, 1.4)
			if c != null:
				_secar(c)
			else:
				# Sin charco cerca, lo deja en el suelo frente a Nico, donde se pueda volver a tomar.
				var donde := _punto_para_dejar()
				var v: Node3D = jugador.soltar(main, donde)
				v.queue_free()
				_carga_tipo = ""
				_modo_trapero = "suelo"
				var t := _cargable("trapero", donde, jugador.rotation.y)
				t.texto = "Tomar el trapero"
		"bombo", "ampli", "estuche":
			if p.distance_to(_centro_escenario()) > 2.6:
				hud.aviso("Llévalo al escenario del living.")
				return
			# Queda en la tarima hasta que estén los tres; ahí se arman los equipos.
			var v: Node3D = jugador.soltar(main, p)
			_equipos_sueltos.append(v)
			if fase == Fase.ENTRETIEMPO:
				_carga_tipo = ""
				_entregar_equipo_canaleta()
				return
			_entregar_equipo(_carga_tipo)
			_carga_tipo = ""
		_:
			super()


## Punto del suelo frente a Nico donde dejar algo: lo más lejos posible (hasta 0,9 m) sin que quede
## metido en un muro o un mueble y con piso debajo a la altura de sus pies. Si no hay, a sus pies.
## (Antes el trapero se dejaba a 0,9 m pasara lo que pasara y podía quedar dentro de un muro,
## donde el rayo de interacción ya no lo alcanza.)
func _punto_para_dejar() -> Vector3:
	var espacio := jugador.get_world_3d().direct_space_state
	var pie := jugador.global_position
	var forma := CylinderShape3D.new()
	forma.radius = 0.18
	forma.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	q.exclude = [jugador.get_rid()]
	for dist in [0.9, 0.7, 0.5, 0.3]:
		var p: Vector3 = jugador.punto_al_frente(dist)
		# Que no haya nada entre Nico y el punto (no dejarlo al otro lado de un muro).
		var rayo := PhysicsRayQueryParameters3D.create(pie + Vector3(0, 0.7, 0), p + Vector3(0, 0.7, 0), 1, [jugador.get_rid()])
		if not espacio.intersect_ray(rayo).is_empty():
			continue
		q.transform = Transform3D(Basis(), p + Vector3(0, 0.7, 0))
		if not espacio.intersect_shape(q, 1).is_empty():
			continue
		var abajo := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p + Vector3(0, -0.5, 0), 1, [jugador.get_rid()])
		var h := espacio.intersect_ray(abajo)
		if h.is_empty() or absf(h.position.y - pie.y) > 0.15:
			continue
		return Vector3(p.x, h.position.y, p.z)
	return pie


func _centro_escenario() -> Vector3:
	var esc: Array = mudanza.BANDA_LIVING
	return (esc[0][0] + esc[1][0]) * 0.5


# ---------------------------------------------------------------- abuela

func _on_abuela() -> void:
	if fase == Fase.TARDE and not abuela.get_meta("hablo_n2", false):
		abuela.set_meta("hablo_n2", true)
		_empezar_dialogo(abuela)
		if tomadas >= 3:
			await _linea("Abuela", "Mírate la cara. Toma, agüita de boldo. Pa la guata y pa la vergüenza.", abuela)
		else:
			await _linea("Abuela", "Ahí estás. Dormiste arriba, en el colchón del Pato. Te encontré con la luz prendida.", abuela)
		await _linea("Abuela", "Anoche se pasó bien, ¿ah? Hasta la Carmen dijo que no estuvo tan mal.", abuela)
		if not vecina_amiga:
			await _linea("Abuela", "Bueno. Lo dijo gritando. Pero lo dijo.", abuela)
		await _linea("Abuela", "Hoy va a llover. Los cabros van a tener que tocar adentro, en el living.", abuela)
		await _linea("Nico", "¿En el living? Abuela, está lleno de cajas.")
		await _linea("Abuela", "Por eso. Me ayudas a correrlas y queda el espacio. Pero primero el patio: está lleno de latas.", abuela)
		_terminar_dialogo()
		return
	if fase == Fase.CENA:
		await _once()
		return
	if fase > Fase.CENA:
		_empezar_dialogo()
		var vez: int = recuerdos_casa.get("abuela_noche2", 0)
		recuerdos_casa["abuela_noche2"] = vez + 1
		if vez == 0:
			await _linea("Abuela", "A mí no me despierta ni un terremoto, mijo. Anda.", abuela)
		elif vez == 1:
			await _linea("Abuela", "...El Lucho decía que esa instalación aguantaba un terremoto. Duérmete, Elena.", abuela)
			await _linea("", "Lo dijo con los ojos cerrados. Como si hablara con otro.")
		else:
			await _linea("Abuela", "Shh.", abuela)
		_terminar_dialogo()
		return
	_empezar_dialogo(abuela)
	var frases := ["Las cajas de la loza, con cuidado, ¿ya?", "Ponte algo, que va a llover.",
		"La caja que dice PATO no la toques. Esa me la llevo yo.", "¿Ya hablaste con la Carmen? Te anda buscando."]
	await _linea("Abuela", frases[_sin_repetir(frases[0], frases.size())], abuela)
	_terminar_dialogo()


func _once() -> void:
	_empezar_dialogo(abuela)
	await _linea("Abuela", "Siéntate. Entre las cajas, pero siéntate. Te hice sopaipillas, que con lluvia se comen.", abuela)
	await _linea("Abuela", "La última vez que llovió así con gente en la casa...", abuela)
	await _linea("Nico", "Ya sé, abuela.")
	# Lo que la abuela vio esa noche desde la cocina queda para la Noche 4 (historia/arco.md): aquí lo esquiva.
	await _linea("Abuela", "...Se me enfrían las sopaipillas. Come, mijo.", abuela)
	var e := await _elegir(["¿Qué me iba a decir, abuela?", "Ya, abuela. Mejor no."])
	if e == 0:
		await _linea("Abuela", "Nada. Cosas de vieja. Pásame el azúcar.", abuela)
		await _linea("", "Le pasa el azúcar. Ella se queda un rato mirando la ventana de la cocina, la que da al patio.")
	else:
		await _linea("Abuela", "Mejor no. Con la lluvia una se pone a pensar leseras.", abuela)
	await _linea("Abuela", "Ya. Basta de eso. Hoy se toca adentro, y adentro mando yo.", abuela)
	await _linea("Abuela", "Me voy a acostar. Si se moja el piso, se seca. El trapero está al lado del refri.", abuela)
	abuela.position = Vector3(2.3, 0.47, -6.45)
	abuela.rotation.y = 0.0
	abuela.mirar_jugador = false
	abuela.interactuable.texto = "Abuela"
	reloj = 21.0 * 60.0 + 50.0
	porton.activo = true
	inter["puerta_calle"].activo = false
	_terminar_dialogo()
	hud.decir("", "Afuera, bajo la lluvia, ya se escuchan voces.")


# ---------------------------------------------------------------- la casa: lo nuevo de esta noche

func _on_cosa_casa(clave: String) -> void:
	if _en_dialogo > 0:
		return
	if clave == "telefono" and _telefono_suena:
		await _contestar_cata()
		return
	if clave == "compu_nico" and fase == Fase.TARDE and _etapa_tarde() == 2:
		await _ver_fotolog()
		return
	match clave:
		"colchon_pato":
			_empezar_dialogo()
			await _linea("", "La marca de tu cuerpo todavía está en el colchón. Y al lado, otra más angosta.")
			_terminar_dialogo()
		"puerta_abuelo":
			_empezar_dialogo()
			await _linea("", "La pieza del Tata. Con llave, como siempre.")
			if _es_de_noche():
				await _linea("", "Del otro lado se escucha la radio de las noticias. Dice la hora: \"once y cuarto\".")
			_terminar_dialogo()
		"calefon":
			_empezar_dialogo()
			await _linea("Nico", "El calefón. \"El Lucho\", le dice la abuela.")
			if fase >= Fase.FINAL:
				await _linea("Nico", "...Porque lo instaló él. Claro. Como todo lo demás.")
			_terminar_dialogo()
		"compu_nico" when vio_fotolog:
			_empezar_dialogo()
			await _linea("", "El flog de la Cata sigue abierto. Ya tiene 61 firmas. La última sigue siendo la misma.")
			_terminar_dialogo()
		_:
			await super(clave)


## El teléfono de disco suena: es la Cata.
func _sonar_telefono() -> void:
	_telefono_suena = true
	inter["casa_telefono"].texto = "Contestar el teléfono"
	hud.aviso("Nueva tarea: suena el teléfono", 4.0)
	while _telefono_suena and is_inside_tree():
		_ring(COSAS_CASA["telefono"][0])
		hud.decir("", "RIIIING... RIIIING...", 2.0)
		await _esperar(4.0)


func _contestar_cata() -> void:
	_telefono_suena = false
	hablo_cata_tel = true
	inter["casa_telefono"].texto = "Teléfono"
	_empezar_dialogo()
	await _linea("Nico", "¿Aló?")
	await _linea("Cata", "¡Nico! Soy la Cata, la del flog. Tu abuela me dio el número en la tocata, jaja.")
	if cata_foto:
		await _linea("Cata", "Subí la foto que te saqué. ¡Tiene como cincuenta firmas!")
	else:
		await _linea("Cata", "Te saqué una foto de lejos, no te diste ni cuenta. ¡La subí y tiene como cincuenta firmas!")
	await _linea("Cata", "Todos preguntan por el de atrás tuyo. Y hay una firma rara... mírala tú. Yo no la borro, me da cosa.")
	await _linea("Cata", "¡Y esta noche voy! Chao, chao.")
	await _linea("", "Corta antes que alcances a decir nada.")
	_terminar_dialogo()
	hud.aviso("Mira el fotolog en el computador de tu pieza (segundo piso).", 4.0)


func _ver_fotolog() -> void:
	_empezar_dialogo()
	jugador.bloqueado = true
	# La foto que sacó la Cata en la Noche 1; si no hay, el fotolog genera la de respaldo.
	var foto: Texture2D = null
	var cfg := get_node_or_null("/root/Config")
	if cata_foto and cfg:
		foto = Fotolog.cargar_foto(EscenasTocataN2.ruta_foto(cfg.slot))
	var flog := Fotolog.new()
	add_child(flog)
	flog.abrir(foto)
	if rapido:
		get_tree().create_timer(2.0).timeout.connect(func(): if is_instance_valid(flog): flog.cerrar())
	await flog.cerrado
	jugador.bloqueado = true
	vio_fotolog = true
	await _linea("Nico", "\"patio_de_luz\". Así se llamaba la carpeta de las maquetas. Nadie más sabía ese nombre.")
	await _linea("Nico", "...La Cata dijo que no la iba a borrar. Yo tampoco.")
	_terminar_dialogo()
	_revisar_tarde()


## Timbre del teléfono de disco, sintetizado (dos campanillas a 20 Hz, como los de antes).
func _ring(pos: Vector3) -> void:
	var mix := 22050
	var n := int(mix * 1.6)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	for i in n:
		var t := float(i) / mix
		var sonando := fmod(t, 0.8) < 0.55
		var v := 0.0
		if sonando:
			var golpe := absf(sin(TAU * 20.0 * t))
			v = (sin(TAU * 1250.0 * t) * 0.5 + sin(TAU * 1640.0 * t) * 0.35) * golpe
		datos.encode_s16(i * 2, int(clampf(v * 0.45, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = mix
	w.data = datos
	var r := AudioStreamPlayer3D.new()
	r.stream = w
	r.unit_size = 5.0
	r.volume_db = -2.0
	r.bus = "Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else "Master"
	main.add_child(r)
	r.global_position = pos
	r.play()
	r.finished.connect(r.queue_free)


func _on_caja_cables() -> void:
	_empezar_dialogo()
	if alargador_nuevo:
		await _linea("", "En la caja de cables está el alargador naranjo. El viejo. El que ibas a botar.")
		await _linea("", "Está enrollado en ocho, con la cinta amarrada en la punta. Así lo enrollaba el Pato.")
		await _linea("Nico", "...Lo habrá guardado la abuela.")
	elif not enchufado:
		# Fue a buscar otro (_on_zapatilla): no hay ninguno que llegue al living.
		await _linea("", "Alargadores enredados. Todos cortos, de los de la plancha. Ninguno llega de la cocina al living.")
		await _linea("Nico", "Va a tener que ser el naranjo. Con cinta y todo.")
	else:
		await _linea("", "Alargadores enredados. El naranjo no está: está tendido hasta el living.")
		await _linea("", "Te acuerdas de la punta del enchufe: negra, quemada. Anoche no se cortó nunca de verdad.")
	_terminar_dialogo()


func _on_caja_pato() -> void:
	_empezar_dialogo()
	if cuaderno:
		await _linea("", "La caja del Pato. Púas, el cable de guitarra, la polera. El cuaderno lo tienes tú.")
	else:
		await _linea("", "Donde estaba la caja del Pato hay un rectángulo sin polvo. La abuela se la llevó.")
		await _linea("Nico", "\"A la casa nueva\", dijo. Pero la casa nueva todavía no la tiene.")
	_terminar_dialogo()


# ---------------------------------------------------------------- vecinos

func _on_carmen() -> void:
	_empezar_dialogo(carmen)
	if hablo_con_carmen:
		var frases := ["Adentro igual se escucha, Nicolás.", "Saluda a tu abuela.", "Con esta lluvia, ojo con los cables."]
		await _linea("Señora Carmen", frases[_sin_repetir(frases[0], frases.size())], carmen)
		_terminar_dialogo()
		return
	hablo_con_carmen = true
	if vecina_amiga:
		await _linea("Señora Carmen", "Toma, tu fuente. El kuchen estaba bueno. Le faltaba azúcar, pero bueno.", carmen)
		await _linea("Señora Carmen", "Oye... anoche, como a las tres, me levanté al baño. Y había un cabro en tu patio.", carmen)
		await _linea("Señora Carmen", "Flaquito, con una guitarra. Parado al lado del parrón, mirando la casa. Bajo la lluvia.", carmen)
		await _linea("Nico", "Anoche no llovió, señora Carmen.")
		await _linea("Señora Carmen", "...Ya sé. Por eso te lo cuento.", carmen)
		_tolerancia_base = 0.4
	else:
		await _linea("Señora Carmen", "Te dejé una carta de la junta de vecinos debajo de la puerta. Léela.", carmen)
		await _linea("Señora Carmen", "Y que conste que esta vez no llamé a nadie. Todavía.", carmen)
		await _linea("Nico", "Hoy es adentro, señora Carmen. En el living. Se va a escuchar menos.")
		await _linea("Señora Carmen", "Adentro. Con lluvia. ...Tengan cuidado, cabros. Lo digo en serio.", carmen)
		_tolerancia_base = 0.6
	_terminar_dialogo()


var _tolerancia_base := 0.5


func _aparece_kevin() -> void:
	if _kevin:
		return
	# En la vereda, al lado de la banca (más adentro queda metido en el muro de la casa del lado).
	_kevin = _persona(Asistente.Estilo.POLERON, "Kevin", Vector3(8.0, 0.04, -18.55), -0.9, false, "kevin")
	_kevin.interactuable.activo = true
	_kevin.interactuable.texto = "Hablar con el Kevin (con muletas)"
	_kevin.interactuable.usado.connect(_on_kevin)
	# Dos muletas apoyadas en el muro de al lado (la punta queda a 2,5 cm del muro, en z -19,15).
	var m := Node3D.new()
	m.position = Vector3(7.55, 0.04, -19.05)
	main.add_child(m)
	for k in 2:
		_cil(m, Vector3(k * 0.12, 0.62, 0), 0.015, 1.25, _mat(Color(0.7, 0.72, 0.75)), Vector3(-0.12, 0, 0.06 - k * 0.12))


func _on_kevin() -> void:
	_empezar_dialogo(_kevin)
	if kevin_pagado:
		await _linea("Kevin", "Igual voy en la noche, Nico. Con muletas se pogea mejor, tení más alcance.", _kevin)
		_terminar_dialogo()
		return
	await _linea("Kevin", "¡Nico, weón! Mira cómo quedé. Fémur, rótula, todo. Bueno, un esguince. Pero grado dos.", _kevin)
	await _linea("Kevin", "Me atropellaron en TU tocata. Eso es responsabilidad civil, weón. Lo vi en la tele.", _kevin)
	await _linea("Kevin", "Quiero una indemnización. Dos lucas. O entrada liberada de por vida.", _kevin)
	var e := await _elegir(["Toma, dos lucas. Pa los remedios. ($2.000)", "Te colaste, Kevin. Te atropellaron por colado."])
	kevin_pagado = true
	if e == 0 and plata >= 2000:
		plata -= 2000
		await _linea("Kevin", "Eres un caballero, Nico. Un caballero. Con esto me compro... remedios. Sí.", _kevin)
	else:
		await _linea("Kevin", "Ya, ya. Pero entrada liberada igual. Lo voy a hablar con mi abogado. Mi primo.", _kevin)
	_terminar_dialogo()


func _on_don_lucho() -> void:
	_empezar_dialogo(don_lucho)
	if fase == Fase.TARDE and _etapa_tarde() == 3 and not chelas_compradas:
		await _linea("Don Lucho", "Nico. ¿Otra vez? ¿Con esta lluvia que viene?", don_lucho)
		await _linea("Nico", "Adentro, don Lucho. En el living. Dos packs y hielo.")
		await _linea("Don Lucho", "Adentro... ya. Mejor.", don_lucho)
		await _linea("Don Lucho", "Oye. ¿Y la luz? ¿De dónde van a sacar la luz pa los equipos?", don_lucho)
		var e := await _elegir(["De la cocina, con el alargador.", "¿Por qué pregunta?"])
		if e == 0:
			await _linea("Don Lucho", "De la cocina. Ya. Esa parte está buena. Esa la hice... esa está buena.", don_lucho)
		else:
			await _linea("Don Lucho", "Por nada, mijo. Por preguntar. Uno se pone viejo y pregunta.", don_lucho)
		if plata >= 7000:
			plata -= 7000
		else:
			# De la Noche 1 puede venir con menos plata: no queda debiendo en negativo.
			await _linea("Don Lucho", "¿No te alcanza? Ya, llévatelas. Me pagai después de la tocata.", don_lucho)
			plata = 0
		chelas_compradas = true
		await _linea("Don Lucho", "Te las dejo en la vereda. Y Nico... si salta el automático, no lo fuerces. Me llamas.", don_lucho)
		_cargable("pack", Vector3(3.3, 0, -18.3), 0.2)
		_cargable("hielo", Vector3(4.9, 0, -18.3), -0.3)
		hud.aviso("Las chelas quedaron en la vereda. Llévalas al refrigerador de la cocina.", 5.0)
	else:
		var frases := ["Cierro temprano hoy, mijo. Con lluvia no viene nadie.",
			"¿Y la Jauría? ¿Tocan hoy?", "Saludos a la Elena."]
		if fase >= Fase.TOCATA:
			frases = ["Ya cerré, Nico."]
		await _linea("Don Lucho", frases[_sin_repetir(frases[0], frases.size())], don_lucho)
	_terminar_dialogo()


## Un índice al azar de una lista de n frases, sin repetir hasta que salgan todas (después se
## vuelve a barajar). Así la gente no dice dos veces lo mismo en la noche.
func _sin_repetir(bolsa: String, n: int) -> int:
	var b: Array = _bolsas.get(bolsa, [])
	if b.is_empty():
		b = range(n)
		b.shuffle()
		_bolsas[bolsa] = b
	return b.pop_back()


# ---------------------------------------------------------------- almacén (Don Tito)

## La abuela compró el pan temprano: Don Tito ya no vende, conversa. De anoche, de la venta y, de
## a poco, de Don Lucho. Cada visita usa la siguiente conversación; la última se repite.
func _on_don_tito() -> void:
	_empezar_dialogo(don_tito)
	if apagon and not _tito_apagon:
		_tito_apagon = true
		await _linea("Don Tito", "Se fue en toda la cuadra, mijo. Igual que esa vez. Y yo justo cerrando, igual que esa vez.", don_tito)
		await _linea("Don Tito", "Lleve velas. No me las pague: hoy las velas no se cobran.", don_tito)
		_terminar_dialogo()
		return
	var lluvia: bool = fase >= Fase.BANDA
	var k := "lluvia" if lluvia else "tarde"
	var vez: int = _visitas_tito.get(k, 0)
	_visitas_tito[k] = vez + 1
	if lluvia:
		match mini(vez, 2):
			0:
				await _linea("Don Tito", "Con lluvia vendo puras velas. Hoy van como veinte. No sé por qué la gente compra velas cuando llueve.", don_tito)
				await _linea("Don Tito", "Costumbre, será. En este barrio la lluvia y la luz nunca se han llevado bien.", don_tito)
			1:
				await _linea("Don Tito", "Esa noche, la del 2001, yo cerré temprano. El Lucho también. Fuimos los únicos de la cuadra.", don_tito)
				await _linea("Don Tito", "Él dijo que le dolía la cabeza. Yo cerré porque cerró él. Uno se acostumbra a cerrar cuando cierra el Lucho.", don_tito)
			_:
				await _linea("Don Tito", "Cierre bien la puerta, mijo. Con lluvia esta cuadra se pone mañosa.", don_tito)
	else:
		match mini(vez, 4):
			0:
				await _linea("Don Tito", "¡Nicolás! ¿El pan? No, si la señora Elena vino ella misma, temprano. Compró poquito.", don_tito)
				await _linea("Don Tito", "Dice que la loza ya está embalada y que va a comer en plato de cartón hasta el treinta.", don_tito)
				await _linea("Nico", "Y a mí me tiene cargando cajas.")
				await _linea("Don Tito", "Pa eso están los nietos, mijo. Pa cargar cajas y pa heredar deudas.", don_tito)
			1:
				await _linea("Don Tito", "¿Y? ¿Funcionó lo del kuchen con la Carmen?", don_tito)
				if vecina_amiga:
					await _linea("Nico", "Me devolvió la fuente.")
					await _linea("Don Tito", "Entonces funcionó. La Carmen no devuelve fuentes. Yo tengo tres esperando desde el noventa y cuatro.", don_tito)
				else:
					await _linea("Nico", "...No le llevé nada.")
					await _linea("Don Tito", "Ah. Por eso vino a comprar sobres. Pa una carta de la junta de vecinos, dijo. Yo no pregunté pa quién. Mentira, pregunté.", don_tito)
			2:
				await _linea("Don Tito", "El Lucho vino en la mañana a comprar cinta aislante. Tres rollos. Y una linterna.", don_tito)
				await _linea("Don Tito", "¿Pa qué quiere tres rollos de cinta aislante un botillero, digo yo? Ni me miró pa pagar.", don_tito)
			3:
				await _linea("Don Tito", "Me llegó un papel del Transantiago. Que el paradero lo corren a la otra cuadra.", don_tito)
				await _linea("Don Tito", "Cuarenta años vendiendo pan al lado del paradero. Ahora voy a vender pan al lado de un poste.", don_tito)
			_:
				await _linea("Don Tito", "Llévese algo, mijo, aunque sea un chicle. La inmobiliaria no compra chicles.", don_tito)
	_terminar_dialogo()


# ================================================================ llegan los Picaflores

func _llegan_picaflores() -> void:
	reloj = maxf(reloj, 19.0 * 60.0)
	hud.decir("", "Empieza a llover. Primero despacito.")
	_llover(true)
	lluvia.volumen_db = -8.0
	var datos := [
		[Asistente.Estilo.PUNK, "Tomi", Vector3(21.0, 0, -11.2), false],
		[Asistente.Estilo.EMO, "Fabi", Vector3(22.2, 0, -10.9), true],
	]
	for d in datos:
		var b := _persona(d[0], d[1], Vector3(30.0, 0, -11.8), PI, d[3])
		b.sin_interaccion = false
		b.ir_a([d[2]])
		b.mirar_a = Vector3(10.0, 0, -11.0)
		picaflores.append(b)
		b.interactuable.activo = true
		b.interactuable.texto = "Hablar con %s" % ("la Fabi" if d[1] == "Fabi" else "el Tomi")
		b.interactuable.usado.connect(_on_picaflor.bind(b))
	# El carro de feria con la batería, y los equipos en la vereda.
	_cargable("bombo", Vector3(20.6, 0, -10.4), 0.3)
	_cargable("ampli", Vector3(21.8, 0, -10.3), -0.2)
	_cargable("estuche", Vector3(23.0, 0, -10.5), 0.1)
	hud.decir("Tomi", "¡Nico! ¡Somos los Picaflores! ¡Venimos a pata desde la Gran Avenida, weón!")
	hud.decir("Fabi", "Hola. El bombo pesa. Ayúdanos.")
	if not _puerta_abierta:
		_on_puerta_calle()


func _entregar_equipo(tipo: String) -> void:
	equipos += 1
	hud.aviso("Equipo en el escenario (%d/3)" % equipos)
	if equipos == 1:
		for k in picaflores.size():
			var b: Node3D = picaflores[k]
			b.ir_a([PUERTA_AFUERA + Vector3(k * 0.4, 0, 0), PUERTA_ADENTRO, ESPERA_PICAFLORES[k]])
			b.mirar_a = _centro_escenario()
	if equipos >= 3:
		for v in _equipos_sueltos:
			if is_instance_valid(v):
				v.queue_free()
		_equipos_sueltos.clear()
		mudanza.armar_equipos()
		hud.decir("Tomi", "¡Eso! Ahora la luz, Nico. Que estamos estilando y quiero sentir algo que no sea agua.")
		fase = Fase.PRUEBA
		t_fase = 0.0
		luz = false
		tablero.activo = true
		_aplicar_luces(false, false)
		hud.decir("Nico", "Saltó el automático con la lluvia. El tablero está en la cocina.")


func _on_picaflor(b: Node3D) -> void:
	_empezar_dialogo(b)
	var fabi: bool = b.nombre == "Fabi"
	var frases: Array
	if fabi:
		frases = ["Tocamos en 7/8. Si la gente no sabe bailarlo, que se balancee. También vale.",
			"El Tomi dice que este living suena mejor que una sala. Tiene razón. Es por la madera.",
			"Leí la letra del tema de tu amigo en el flog de la Cata. \"Patio de luz\". Es bonita."]
	else:
		frases = ["Traje la batería en un carro de feria. Me paró un paco a preguntar si vendía paltas.",
			"Mi hermano vino a la tocata del 2001. Dice que se acuerda del sonido. No me quiso decir de qué.",
			"Si se moja el piso, avísame, que yo toco a pata pelada."]
	if fase == Fase.BANDA:
		frases = ["Al living, Nico. Con cuidado que el bombo es prestado."] if not fabi else ["El ampli, porfa. La guitarra la llevo yo."]
	await _linea(b.nombre, frases[_sin_repetir(frases[0], frases.size())], b)
	_terminar_dialogo()


# ================================================================ prueba de sonido

func _on_tablero() -> void:
	if apagon:
		await _revisar_tablero()
		return
	if _cable_mojado:
		# Con el agua en el cable el automático vuelve a saltar al tiro.
		sonido.efecto("chispa_electrica", tablero.global_position, -4.0, 1.0, 4.0)
		hud.decir("Nico", "Salta de nuevo. Hay agua en el alargador: primero hay que secarlo.")
		return
	luz = true
	tablero.activo = false
	_aplicar_luces(true, enchufado)
	match fase:
		Fase.PRUEBA:
			if not enchufado:
				hud.decir("Nico", "Luz. Ahora el alargador hasta el living.")
				zapatilla.activo = true
				zapatilla.texto = "Tender el alargador nuevo" if alargador_nuevo else "Tender el alargador naranjo"
		Fase.TOCATA, Fase.TOCATA2:
			hud.decir("Público", "¡Eeeeh! ¡Volvió la luz!")
			_actualizar_musica()


func _on_zapatilla() -> void:
	_empezar_dialogo()
	if alargador_nuevo:
		await _linea("Nico", "El nuevo, con tierra. Desde el enchufe de la cocina, por el pasillo, hasta el living.")
	else:
		await _linea("", "El alargador naranjo. La punta quemada. La cinta aislante.")
		var e := await _elegir(["Tenderlo igual.", "Buscar otro en la bodega."])
		if e == 1:
			_terminar_dialogo()
			hud.decir("Nico", "En la bodega, en la caja de cables, tiene que haber otro.")
			return
	_terminar_dialogo()
	mudanza.tender_alargador(alargador_nuevo)
	enchufado = true
	zapatilla.activo = false
	_aplicar_luces(true, true)
	# Los Picaflores suben a probar (por el borde de la tarima); entraron estilando y dejaron el
	# primer charco.
	var instr := [Asistente.Instrumento.BATERIA, Asistente.Instrumento.GUITARRA]
	for k in picaflores.size():
		var b: Node3D = picaflores[k]
		b.ir_a(mudanza.ruta_tarima(k, true))
		b.llego.connect(_subir_picaflor.bind(b, k, instr[k]), CONNECT_ONE_SHOT)
	await _esperar(1.5)
	_nuevo_charco(true)
	hud.decir("Tomi", "Oye... ¿eso es agua al lado del cable? Perdón, entramos estilando.")
	hud.decir("Nico", "El trapero está en la cocina, al lado del refri.")
	hud.aviso("Toma el trapero y seca el charco antes que alcance el alargador.", 5.0)


func _subir_picaflor(b: Node3D, k: int, instr: int) -> void:
	b.rotation.y = mudanza.BANDA_LIVING[k][1]
	b.instrumento = instr
	b.mirar_a = null
	b.sentado = instr == Asistente.Instrumento.BATERIA


func _prueba_de_sonido() -> void:
	banda.position = _centro_escenario() + Vector3(0, 1.2, 0)
	banda.repertorio = "picaflores"
	banda.sonando = true
	hud.decir("Fabi", "Probando. ...Siete. Uno, dos, tres, uno, dos, uno, dos.")
	hud.decir("Tomi", "¡Suena como adentro de una guitarra, weón! ¡La raja!")
	await _esperar(16.0)
	banda.sonando = false
	hud.decir("Fabi", "Está bien. Vamos a secarnos. Volvemos a las diez.")
	await _esperar(3.0)
	for b in picaflores:
		b.instrumento = Asistente.Instrumento.NINGUNO
		b.sentado = false
		b.tocando = false
	await hud.fundido(1.0, 1.5)
	_empezar_cena()
	await hud.fundido(0.0, 2.0)


# ================================================================ charcos

## Un charco nuevo: en la entrada (al lado de la puerta) o sobre la ruta del alargador.
func _nuevo_charco(en_cable := false) -> void:
	if charcos.size() >= 4:
		return
	# Los que van a la cocina pasan por el pasillo, justo por donde va el cable.
	var pos: Vector3
	if en_cable:
		pos = mudanza.punto_del_cable(randf_range(0.15, 0.85)) + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
	else:
		pos = PUERTA_ADENTRO + Vector3(randf_range(-0.3, 0.4), 0, randf_range(0.1, 0.7))
	pos.y = mudanza.PB
	var nodo: Node3D = mudanza.crear_charco(pos, 0.42, 0.3, 0.0)
	var i := Interactuable.new()
	i.tam = Vector3(0.9, 0.25, 0.9)
	i.texto = "Secar el charco"
	i.position = pos + Vector3(0, 0.1, 0)
	main.add_child(i)
	var c := {"nodo": nodo, "inter": i, "en_cable": en_cable or mudanza.charco_toca_cable(nodo), "tam": 0.3}
	i.usado.connect(_secar.bind(c))
	charcos.append(c)
	_asegurar_trapero()


## Si el trapero se perdió (no está en la mano ni en el suelo, o quedó donde no se alcanza: bajo
## el piso, fuera de la casa por un muro), vuelve a su lugar en la cocina junto al balde.
func _asegurar_trapero() -> void:
	if jugador.cargado and _carga_tipo == "trapero":
		return
	for g in get_tree().get_nodes_in_group("cargables"):
		if is_instance_valid(g) and not g.is_queued_for_deletion() and str(g.get_meta("tipo", "")) == "trapero":
			var y: float = g.global_position.y - 0.4
			if y > mudanza.PB - 0.5 and y < 6.0:
				return
			g.queue_free()
	_modo_trapero = "apoyado"
	var t := _cargable("trapero", mudanza.TRAPERO_LUGAR, mudanza.TRAPERO_ROT_Y)
	t.texto = "Tomar el trapero"


func _charco_cerca(p: Vector3, dist: float):
	var mejor = null
	var md := dist
	for c in charcos:
		var d: float = Vector2(p.x, p.z).distance_to(Vector2(c["nodo"].global_position.x, c["nodo"].global_position.z))
		if d < md:
			md = d
			mejor = c
	return mejor


func _secar(c: Dictionary) -> void:
	if not c in charcos:
		return
	if not (jugador.cargado and _carga_tipo == "trapero"):
		_asegurar_trapero()
		hud.aviso("Necesitas el trapero (sigue la flecha verde).", 3.0)
		return
	charcos.erase(c)
	charcos_secados += 1
	if is_instance_valid(c["inter"]):
		c["inter"].queue_free()
	var n: Node3D = c["nodo"]
	if n.has_method("secar"):
		n.secar()
	else:
		n.queue_free()
	sonido.efecto("bolsa_basura", c["nodo"].global_position + Vector3(0, 0.2, 0), -10.0, 0.7)
	hud.aviso("Charco seco.")
	_revisar_cable()
	# El primer charco era el de la prueba: secado, se prueba sonido.
	if fase == Fase.PRUEBA and enchufado and charcos.is_empty() and not _prueba_hecha:
		_prueba_hecha = true
		hud.decir("Tomi", "¡Seco! Ya, ahora sí. Probemos.")
		_prueba_de_sonido()


func _revisar_cable() -> void:
	var mojado := false
	for c in charcos:
		if c["en_cable"] and c["tam"] >= CHARCO_PELIGRO:
			mojado = true
	_cable_mojado = mojado


func _proceso_charcos(delta: float) -> void:
	for c in charcos:
		c["tam"] = minf(1.0, c["tam"] + CRECE_CHARCO * delta / _k)
		c["nodo"].set("tam", c["tam"])
		# Un charco grande de la entrada se corre hacia el cable.
		if not c["en_cable"] and c["tam"] >= 1.0 and fase in [Fase.TOCATA, Fase.TOCATA2]:
			c["en_cable"] = true
			hud.decir("Público", "¡Nico, el agua está llegando al cable, weón!")
		elif not c["en_cable"] and mudanza.charco_toca_cable(c["nodo"]):
			c["en_cable"] = true
	var antes := _cable_mojado
	_revisar_cable()
	if _cable_mojado and not antes:
		hud.decir("Nico", "Chucha. El agua llegó al alargador.")
	# Con el cable mojado, a los pocos segundos salta el automático.
	if _cable_mojado and luz and fase in [Fase.TOCATA, Fase.TOCATA2] and not apagon:
		_t_recorte += delta
		if _t_recorte > 6.0 * _k:
			_t_recorte = 0.0
			_cortar_luz()
			hud.decir("Público", "¡Uuuuh! ¡Se cortó la luz, weón!")
			hud.decir("Nico", "El agua. Primero el trapero, después el automático.")
	else:
		_t_recorte = 0.0


# ================================================================ la once

func _empezar_cena() -> void:
	fase = Fase.CENA
	t_fase = 0.0
	reloj = 21.0 * 60.0
	ambiente.hora = 1
	_aplicar_luces(true, false)
	_llover(true)
	lluvia.volumen_db = 0.0
	for b in picaflores:
		b.visible = false
		b.interactuable.activo = false
	# El Kevin de la tarde se fue a su casa (vuelve en la noche, a la fila).
	if _kevin and is_instance_valid(_kevin):
		_kevin.queue_free()
		_kevin = null
	abuela.interactuable.texto = "Tomar once con la abuela"
	hud.decir("", "Más tarde. Llueve fuerte.")
	_crear_sombras()
	_guardar("n2_noche", "Noche 2 · La once (21:00)")
	sonido.efecto("tetera", Vector3(3.3, 1.4, -1.5), -6.0, 1.0, 2.5)


# ================================================================ la tocata en el living

func _on_porton() -> void:
	porton.queue_free()
	porton = null
	if not _puerta_abierta:
		_on_puerta_calle()
	sonido.multitud(0.35)
	fase = Fase.TOCATA
	t_fase = 0.0
	reloj = 22.0 * 60.0
	_llegadas_hechas = 0
	_cortes_hechos = 0
	_prox_pedido = 60.0
	ampli.activo = true
	hud.mostrar_stats(true)
	_tolerancia = _tolerancia_base * (0.75 if vecina_amiga else 1.0)
	var esc: Array = mudanza.BANDA_LIVING
	var instr := [Asistente.Instrumento.BATERIA, Asistente.Instrumento.GUITARRA]
	for k in picaflores.size():
		var b: Node3D = picaflores[k]
		b.visible = true
		b.position = esc[k][0]
		_subir_picaflor(b, k, instr[k])
		b.interactuable.activo = false
	banda.position = _centro_escenario() + Vector3(0, 1.2, 0)
	banda.repertorio = "picaflores"
	_set_volumen(true)
	luz = true
	_actualizar_musica()
	hud.decir("Nico", "Se abrió la tocata. Una luca. Y ojo con el agua.")
	hud.decir("Tomi", "¡Buenas noches, living! ¡Somos los Picaflores y esto está en siete!")


func _process(delta: float) -> void:
	super(delta)
	if fase in [Fase.PRUEBA, Fase.TOCATA, Fase.ENTRETIEMPO, Fase.TOCATA2]:
		_proceso_charcos(delta)
	var suena: bool = banda.sonando and fase == Fase.TOCATA2
	if suena and _canaleta_estado == 5:
		_t_set_sonando += delta
	for b in canaleta:
		if is_instance_valid(b) and b.instrumento != Asistente.Instrumento.NINGUNO:
			b.tocando = suena
	# La lluvia se oye menos adentro de la casa, y ahogada (sin agudos), como a través del techo.
	var p := jugador.global_position
	var adentro_casa := p.x > -5.7 and p.x < 3.9 and p.z > -10.0 and p.z < 0.0 and p.y > 0.3
	if lluvia.sonando and fase != Fase.RECUERDO:
		var objetivo := -11.0 if adentro_casa else -2.0
		lluvia.volumen_db = lerpf(lluvia.volumen_db, objetivo, minf(1.0, delta * 2.0))
	_ahogar_lluvia(adentro_casa and fase != Fase.RECUERDO, delta)
	_musica_por_pieza(p, delta)


## La banda en el living suena a pieza chica: el tope de volumen cercano (max_db del reproductor
## 3D, que no toca el ruido ni el volumen del ampli) baja según dónde está Nico. Fuera del living
## la música llega a través de muros y del piso. Así las voces quedan sobre la música como en la
## Noche 1 (6 a 11 dB; tools/medir_voces_n2.gd). "normal" es el tope de siempre (sintetizador.gd).
const MUSICA_TOPE_DB := {"living": -1.0, "cocina": 1.5, "abajo": 0.0, "arriba": -1.0, "afuera": -2.0, "normal": 4.0}


func _musica_por_pieza(p: Vector3, delta: float) -> void:
	var r := banda._reproductor as AudioStreamPlayer3D if banda else null
	if r == null:
		return
	var pieza := "afuera"
	if banda.position.distance_to(_centro_escenario()) > 2.0 or fase == Fase.RECUERDO:
		pieza = "normal"                      # la radio del Tata o el recuerdo: como siempre
	elif p.y > 2.8:
		pieza = "arriba"
	elif p.x > -5.7 and p.x < 1.0 and p.z > -10.0 and p.z < -5.1:
		pieza = "living"
	elif p.x > 0.2 and p.x < 3.8 and p.z > -4.0 and p.z < 0.0:
		pieza = "cocina"                      # lejos de la banda: con el tope del pasillo, la voz quedaba +12 dB
	elif p.x > -5.7 and p.x < 3.9 and p.z > -10.0 and p.z < 0.0:
		pieza = "abajo"                        # el pasillo
	r.max_db = lerpf(r.max_db, MUSICA_TOPE_DB[pieza], minf(1.0, delta * 2.0))


## Pasabajos del bus "Lluvia" (sale a Ambiente): se cierra adentro de la casa y se abre afuera.
var _pasabajos_lluvia: AudioEffectLowPassFilter
const LLUVIA_CORTE_AFUERA := 16000.0
const LLUVIA_CORTE_ADENTRO := 700.0


func _ahogar_lluvia(adentro_casa: bool, delta: float) -> void:
	if _pasabajos_lluvia == null:
		var i := AudioServer.get_bus_index("Lluvia")
		if i < 0:
			AudioServer.add_bus()
			i = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, "Lluvia")
			AudioServer.set_bus_send(i, "Ambiente" if AudioServer.get_bus_index("Ambiente") >= 0 else "Master")
			AudioServer.add_bus_effect(i, AudioEffectLowPassFilter.new())
		_pasabajos_lluvia = AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter
		_pasabajos_lluvia.cutoff_hz = LLUVIA_CORTE_AFUERA
		if lluvia._reproductor:
			lluvia._reproductor.bus = "Lluvia"
	# El corte se mueve en escala logarítmica (de oído), en ~1 s al cruzar la puerta.
	var objetivo := log(LLUVIA_CORTE_ADENTRO if adentro_casa else LLUVIA_CORTE_AFUERA)
	var actual := log(_pasabajos_lluvia.cutoff_hz)
	_pasabajos_lluvia.cutoff_hz = exp(lerpf(actual, objetivo, minf(1.0, delta * 3.0)))


func _actualizar_hud() -> void:
	super()
	var t: String = inter["cooler"].texto
	if t == "Cooler":
		inter["cooler"].texto = "Refrigerador"
	elif t == "Echar al cooler":
		inter["cooler"].texto = "Guardar en el refri"
	if fase in [Fase.TOCATA, Fase.ENTRETIEMPO, Fase.TOCATA2]:
		hud.stats("$%s" % _miles(plata), "%02d:%02d" % [(int(reloj) / 60) % 24, int(reloj) % 60], ruido,
			"chelas %d · adentro %d" % [chelas, adentro.size()])


## Cuánto hay que gritar: la banda está en el living.
func _nivel_grito() -> float:
	if banda == null or not banda.sonando or fase == Fase.RECUERDO:
		return 0.0
	var p := jugador.global_position
	var lugar := 0.3
	if p.y > 2.8:
		lugar = 0.1
	elif p.x > -5.7 and p.x < 1.0 and p.z > -10.0 and p.z < -5.1:
		lugar = 1.0                            # living
	elif p.x > -5.7 and p.x < 3.9 and p.z > -5.1 and p.z < 0.0:
		lugar = 0.65                            # el pasillo
	var vol := 1.0 if banda.volumen_db > -7.0 else 0.6
	return lugar * vol


func _reordenar_fila() -> void:
	for i in fila.size():
		fila[i].ir_a([FILA_N2[mini(i, FILA_N2.size() - 1)]])
		fila[i].interactuable.activo = i == 0


func _llegadas_del_set() -> Array[float]:
	return LLEGADAS_N2_1 if fase == Fase.TOCATA else LLEGADAS_N2_2


func _cortes_del_set() -> Array[float]:
	return []  # esta noche el automático salta por el agua (charcos), no por reloj


## La gente llena el living, después la cocina y el pasillo.
func _ruta_al_publico() -> Array:
	var ruta: Array = [PUERTA_AFUERA, PUERTA_ADENTRO]
	var n_l: int = mudanza.LUGARES_LIVING.size()
	var n_p: int = mudanza.LUGARES_PASILLO.size()
	var n_c: int = mudanza.LUGARES_COCINA.size()
	var i := _lugar_libre % (n_l + n_p + n_c)
	var jit := Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))
	if i < n_l:
		ruta.append(mudanza.LUGARES_LIVING[i] + jit)
	elif i < n_l + n_p:
		ruta.append(RUTA_COCINA[0])
		ruta.append(mudanza.LUGARES_PASILLO[i - n_l])  # sin correrlo: va pegado al muro
	else:
		ruta.append_array(RUTA_COCINA)
		ruta.append(mudanza.LUGARES_COCINA[i - n_l - n_p] + jit)
	return ruta


func _cobrar(a: Node3D) -> void:
	if fila.is_empty() or fila[0] != a:
		return
	super(a)
	var destino: Vector3 = a._ruta.back() if not a._ruta.is_empty() else a.position
	a.mirar_a = mudanza.mirar_desde(destino)
	# La frase de la Noche 1 se cambia por una de esta noche.
	hud.limpiar_subtitulos()
	if a.has_meta("pareja"):
		escenas_n2.al_cobrar(a)
	else:
		match a.get("nombre"):
			"Cata":
				hud.decir("Cata", "¡Hola, Nico! Toma la luca. Hoy pago, pa que no digan.")
			"Kevin":
				hud.decir("Kevin", "Ya, toma la luca. Pero lo anoto en el expediente.")
			"Vale":
				hud.decir("Vale", "Hola, Nico. Vine igual. Después hablamos, ¿ya?")
			_:
				hud.decir("Asistente", FRASES_COBRO_N2[_sin_repetir("cobro", FRASES_COBRO_N2.size())], -1.0, a.mujer)
	# Entró mojado: a veces deja un charco.
	if randf() < 0.55:
		_nuevo_charco(randf() < 0.3)


func _usar_persona(a: Node3D) -> void:
	if a in fila or a in pedidos:
		super(a)
	elif a in canaleta:
		await _hablar_canaleta(a)
	elif a.has_meta("pareja"):
		await escenas_n2.hablar(a)
	elif a == _vale2:
		await _hablar_vale_n2()
	elif a == _cata:
		await _hablar_cata_n2()
	elif a.has_meta("jauria"):
		await _hablar_jauria(a)
	elif a == _kevin:
		_empezar_dialogo(a)
		await _linea("Kevin", ["¡Pogo con muletas, weón! ¡Pogo con muletas!", "Entrada liberada. Lo dijo mi abogado.",
			"Este baile en siete me tiene el pie bueno igual de malo que el otro."][randi() % 3], a)
		_terminar_dialogo()
	else:
		_empezar_dialogo(a)
		await _linea("Público", CONVERSAS_N2[_sin_repetir("conversas", CONVERSAS_N2.size())], a)
		_terminar_dialogo()


func _eventos_tocata(t: float) -> void:
	if fase == Fase.TOCATA:
		if not _evento_jauria and t >= 60.0 * _k:
			_evento_jauria = true
			_llega_jauria_invitada()
		if not _evento_cata and t >= 120.0 * _k:
			_evento_cata = true
			_llega_cata_n2()
		if not _evento_kevin and t >= 200.0 * _k and fila.size() < FILA_N2.size():
			_evento_kevin = true
			_llega_kevin_n2()
	if fase == Fase.TOCATA2 and not apagon:
		var tema: String = banda.tema_actual()
		var seg: float = banda.posicion()
		# La Fabi escucha la instrumental de "Siete cuadras" (1:47) y cuenta.
		if not _fabi_74 and tema == "canaleta_2" and seg >= 108.0 and picaflores.size() > 1:
			_fabi_74 = true
			hud.decir("Fabi", "Eso es un 7/4.")
			hud.decir("Joaco", "...¿Se nota mucho?")
			hud.decir("Fabi", "Se nota bonito.")
		# El apagón cae en el coro final de "Velas". En la prueba rápida (x12) la música no se
		# acelera: ahí cae por reloj, como antes.
		var cae := t >= T_APAGON_MAXIMO * _k
		if rapido or _canaleta_estado != 5:
			cae = t >= T_APAGON * _k
		elif tema == "canaleta_5" and seg >= CORO_FINAL_VELAS or _t_set_sonando >= SET_HASTA_CORO_VELAS:
			cae = true
		if cae:
			_empezar_apagon()


## La Jauría llega a mirar (entra sin pagar, son de la casa).
func _llega_jauria_invitada() -> void:
	var datos := [
		[Asistente.Estilo.POLERON, "Feña", false, "fena"],
		[Asistente.Estilo.METALERO, "Mono", false, "mono"],
		[Asistente.Estilo.EMO, "Coca", true, "coca"],
	]
	var lugares: Array = mudanza.LUGARES_JAURIA_COCINA
	for k in datos.size():
		var d: Array = datos[k]
		var b := _persona(d[0], d[1], LLEGADA, PI, d[2], d[3])
		b.set_meta("jauria", true)
		var ruta: Array = [PUERTA_AFUERA, PUERTA_ADENTRO]
		ruta.append_array(RUTA_COCINA)
		ruta.append(lugares[k % lugares.size()])
		b.ir_a(ruta)
		b.mirar_a = mudanza.MESA_COCINA
		b.interactuable.activo = true
		b.interactuable.texto = "Hablar con %s" % ("el Feña" if k == 0 else ("el Mono" if k == 1 else "la Coca"))
		b.interactuable.usado.connect(_usar_persona.bind(b))
		jauria.append(b)
	hud.decir("Feña", "¡Nico! Pasamos directo, ¿ya? Somos de la casa. Vamos a la cocina, que hay sopaipillas.")


func _hablar_jauria(b: Node3D) -> void:
	_empezar_dialogo(b)
	match b.nombre:
		"Feña":
			if not fena_demo:
				fena_demo = true
				await _linea("Feña", "Oye, Nico. Tengo una idea, weón. Antes que se venda la casa...", b)
				await _linea("Feña", "Grabemos un demo aquí. En el patio. Con la Jauría. Los temas viejos del Pato.", b)
				await _linea("Feña", "El Mono tiene un cuatro pistas. Y dice que este patio suena como ninguna sala.", b)
				var e := await _elegir(["Hagámoslo.", "No sé si estoy listo, Feña."])
				if e == 0:
					await _linea("Feña", "¡Eso, weón! El penúltimo fin de semana. Antes que se lleven todo.", b)
				else:
					await _linea("Feña", "Nadie está listo, weón. Por eso hay que grabarlo.", b)
			else:
				await _linea("Feña", "Los Picaflores tocan como si contaran plata. Me encanta.", b)
		"Mono":
			await _linea("Mono", ["Esto suena más que el patio. La madera, culiao.",
				"¿Cachaste el flog? El de atrás tuyo tiene la polera de nosotros. La vieja. La que hizo el Pato."][randi() % 2], b)
		_:
			await _linea("Coca", ["La oveja está en el flog de la Cata también. Hi, I'm new. Otra vez.",
				"Hay una caja que dice PATO. No la abrí. Quería. No la abrí."][randi() % 2], b)
	_terminar_dialogo()


func _llega_cata_n2() -> void:
	_cata = _persona(Asistente.Estilo.EMO, "Cata", LLEGADA, PI, true, "cata")
	_cata.set_meta("n2", true)
	_cata.interactuable.texto = "Cobrar entrada ($1.000)"
	_cata.interactuable.usado.connect(_usar_persona.bind(_cata))
	fila.append(_cata)
	_reordenar_fila()


func _hablar_cata_n2() -> void:
	_empezar_dialogo(_cata)
	if _cata.get_meta("hablo", false):
		await _linea("Cata", ["Hoy no saco fotos. ...Bueno, una. Pero de la banda.", "Ya van 61 firmas. Y la del patio_de_luz no la ha visto nadie más que nosotros."][randi() % 2], _cata)
		_terminar_dialogo()
		return
	_cata.set_meta("hablo", true)
	await _linea("Cata", "¿La viste? ¿La firma? Yo la quise borrar y el flog no me dejó. Dice \"error\".", _cata)
	await _linea("Cata", "Y la fecha, Nico. Dos mil uno. El flog ni existía en el dos mil uno.", _cata)
	var e := await _elegir(["Debe ser un virus.", "Déjala. No la borres."])
	if e == 0:
		await _linea("Cata", "Un virus que sabe cómo se llamaba el tema de tu amigo. Ya po.", _cata)
	else:
		await _linea("Cata", "...Ya. No la borro. Pero hoy no te saco fotos.", _cata)
	_terminar_dialogo()


func _llega_kevin_n2() -> void:
	var k := _persona(Asistente.Estilo.POLERON, "Kevin", LLEGADA, PI, false, "kevin")
	k.set_meta("n2", true)
	k.interactuable.texto = "Cobrar entrada ($1.000)"
	k.interactuable.usado.connect(_usar_persona.bind(k))
	fila.append(k)
	_reordenar_fila()
	_kevin = k
	hud.decir("Kevin", "¡Abran, que vengo lesionado! ¡Entrada liberada, lo dice la ley!")


func _fin_set_1() -> void:
	fase = Fase.ENTRETIEMPO
	t_fase = 0.0
	banda.sonando = false
	hud.decir("Tomi", "¡Gracias, living! ¡Nos vamos a secar las patas!")
	hud.decir("", "Entretiempo.")
	for k in picaflores.size():
		var b: Node3D = picaflores[k]
		b.instrumento = Asistente.Instrumento.NINGUNO
		b.sentado = false
		b.tocando = false
		b.pose = 3
		b.ir_a(mudanza.ruta_tarima(k, false) + [ESPERA_PICAFLORES[k]])
	# Llega la Vale.
	_vale2 = Asistente.new()
	_vale2.estilo = Asistente.Estilo.EMO
	_vale2.ficha = "vale"
	_vale2.mujer = true
	_vale2.nombre = "Vale"
	_vale2.paciencia = 9999.0
	_vale2.set_meta("n2", true)
	_vale2.position = LLEGADA
	main.add_child(_vale2)
	_vale2.interactuable.texto = "Cobrar entrada ($1.000)"
	_vale2.interactuable.usado.connect(_usar_persona.bind(_vale2))
	fila.append(_vale2)
	_reordenar_fila()
	await _esperar(6.0)
	if fase == Fase.ENTRETIEMPO:
		hud.decir("Feña", "¡Pongan algo, weón! ...¿Esta radio funciona? Tiene un cassette adentro.")
		_poner_cassette()


## El cassette de la Jauría en la radio del Tata: suena solo en el entretiempo.
func _poner_cassette() -> void:
	_cassette = true
	banda.position = RADIO_TATA
	banda.repertorio = "jauria"
	_actualizar_musica()
	hud.decir("Feña", "¡Es un cassette de la Jauría! ¡El demo del 2000, weón! ¡Con el Pato cantando!")


func _actualizar_musica() -> void:
	if fase == Fase.ENTRETIEMPO:
		banda.sonando = _cassette and luz and not _musica_bloqueada
		return
	super()


func _proceso_entretiempo(delta: float) -> void:
	_proceso_pedidos(delta)
	ruido = maxf(0.0, ruido - 6.0 * delta / _k)
	_senal_ruido()
	var t := t_fase
	match _canaleta_estado:
		0:
			# Espera que no venga pasando un auto por el pasaje (le pasaría por encima).
			if t >= T_LLEGA_CANALETA * _k and sonido._auto == null and not _auto_llegando:
				_llega_canaleta()
		1:
			if t >= DURACION_ENTRETIEMPO_N2 * _k and _en_dialogo == 0:
				_empujar_auto(false)  # nadie fue: empujan ellos, con el Tomi
		3:
			if t - _t_canaleta >= T_ENTRAN_SOLOS * _k and _en_dialogo == 0:
				_entran_solos()
		4:
			if t - _t_canaleta >= T_ARMAR_CANALETA * _k and t >= T_MIN_SET_CANALETA * _k and _en_dialogo == 0:
				_empezar_fiesta()


# ================================================================ Canaleta Rota

## Llega el auto del papá del Pelusa por el pasaje y se queda pegado en el charco de la pista de
## la botillería. Desde ahí no pasan más autos por el pasaje esta noche (lo tapa).
func _llega_canaleta() -> void:
	_auto_llegando = true
	sonido._t_auto = 1.0e9
	_auto_canaleta = Node3D.new()
	_auto_canaleta.name = "Auto_Canaleta"
	_auto_canaleta.position = AUTO_CANALETA + Vector3(40.0, 0, 0)
	main.add_child(_auto_canaleta)
	var barrio := main.get_node_or_null("Barrio")
	if barrio and barrio.has_method("_auto"):
		barrio.call("_auto", _auto_canaleta, Vector3.ZERO, -PI * 0.5, false)
	# Los focos (sin sombra: regla anti-parpadeo). Se apagan con la cuadra en el apagón.
	var foco := SpotLight3D.new()
	foco.light_color = Color(1.0, 0.92, 0.75)
	foco.light_energy = 2.2
	foco.spot_range = 12.0
	foco.spot_angle = 30.0
	foco.shadow_enabled = false
	foco.position = Vector3(-2.3, 0.7, 0)
	foco.rotation = Vector3(0, PI * 0.5, 0)
	foco.rotate_object_local(Vector3.RIGHT, -0.12)
	_auto_canaleta.add_child(foco)
	_charco_auto = mudanza.crear_charco(Vector3(AUTO_CANALETA.x + 0.4, 0.02, AUTO_CANALETA.z), 1.7, 1.0)
	sonido.efecto("auto_pasa", AUTO_CANALETA + Vector3(20, 1, 0), -2.0, 0.9, 14.0)
	var tw := create_tween()
	tw.tween_property(_auto_canaleta, "position:x", AUTO_CANALETA.x, 4.0 * maxf(_k, 0.2)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	sonido.efecto("frenazo", AUTO_CANALETA + Vector3(0, 0.5, 0), -4.0, 1.1, 10.0)
	sonido.efecto("bocina_micro", AUTO_CANALETA + Vector3(-1.5, 1.0, 0), 0.0, 1.35, 14.0)
	# Bajan los cuatro, a los dos lados del auto (la pista de las micros queda libre).
	var datos := [
		[Asistente.Estilo.PUNK, "Pelusa", "pelusa", false, Vector3(-0.6, 0, 1.25)],
		[Asistente.Estilo.POLERON, "Joaco", "joaco", false, Vector3(0.6, 0, 1.3)],
		[Asistente.Estilo.EMO, "Ro", "ro", true, Vector3(1.4, 0, 1.2)],
		[Asistente.Estilo.NORMAL, "Coni", "coni", true, Vector3(-1.6, 0, 1.2)],
	]
	for d in datos:
		var b := _persona(d[0], d[1], AUTO_CANALETA + d[4], 0.0, d[3], d[2])
		b.sin_interaccion = false
		b.mirar_a = AUTO_CANALETA + Vector3(0, 0.8, 0)
		b.interactuable.activo = true
		b.interactuable.texto = "Hablar con %s" % ("la " + d[1] if d[3] else "el " + d[1])
		b.interactuable.usado.connect(_usar_persona.bind(b))
		canaleta.append(b)
	_inter("auto_canaleta", AUTO_CANALETA + Vector3(2.35, 0.75, 0), Vector3(0.5, 1.1, 1.9), "Empujar el auto", _on_auto_canaleta)
	_canaleta_estado = 1
	_t_canaleta = t_fase
	hud.decir("Pelusa", "(desde el pasaje) ¡NICOOO! ¡Somos Canaleta Rota! ¡Nos quedamos pegados en un charco, weón!")
	hud.decir("Coni", "Pelusa. Te dije que no te metierai al charco.")
	if picaflores.size() > 0 and is_instance_valid(picaflores[0]):
		hud.decir("Tomi", "¿Esos son los de La Florida? Pobres. Vienen más mojados que nosotros.")
	hud.aviso("Llegó Canaleta Rota: su auto se quedó pegado en el pasaje.", 4.0)


## Nico va a empujar: un par de líneas y empujan entre todos (el Kevin incluido, si está adentro).
func _on_auto_canaleta() -> void:
	if _canaleta_estado != 1 or _en_dialogo > 0:
		return
	var pelusa: Node3D = canaleta[0]
	var ro: Node3D = canaleta[2]
	_empezar_dialogo(pelusa)
	await _linea("Pelusa", "¡Nico! Pelusa, batería. El auto es de mi papá. El charco es de ustedes.", pelusa)
	await _linea("Ro", "Hola... perdón. Somos Canaleta Rota. ¿Tú eres el Nico? Perdón por el auto.", ro)
	var kevin := _kevin_para_empujar()
	if kevin == null and _kevin and is_instance_valid(_kevin) and _kevin in fila:
		await _linea("Kevin", "(desde la fila) ¡Yo empujaría, Nico, pero no pierdo mi puesto en la fila!", _kevin)
	elif kevin:
		await _linea("Kevin", "¡Permiso, permiso! ¡Con muletas, pero empujo igual, weón!", kevin)
		var e := await _elegir(["A la cuenta de tres. ¡Uno, dos...!", "Kevin, tú no empujes. Sujeta las muletas."])
		if e == 1:
			await _linea("Kevin", "Las muletas se sujetan solas, Nico. Son de aluminio.", kevin)
	_terminar_dialogo()
	await _empujar_auto(true, kevin)


## El Kevin que empuja: el de adentro (sale a la calle) o, si no ha llegado, uno que viene llegando.
## null si está esperando en la fila (no pierde su puesto).
func _kevin_para_empujar() -> Node3D:
	var lugar := AUTO_CANALETA + Vector3(2.5, 0, 1.05)
	if _kevin and is_instance_valid(_kevin):
		if _kevin in fila:
			return null
		_kevin.set_meta("volver", _kevin.position)
		_kevin.position = lugar  # sale corriendo (con muletas) mientras Nico habla
		return _kevin
	var k := _persona(Asistente.Estilo.POLERON, "Kevin", lugar, -PI * 0.5, false, "kevin")
	k.set_meta("n2", true)
	k.set_meta("volver", mudanza.LUGARES_LIVING[mudanza.LUGARES_LIVING.size() - 1])
	k.interactuable.texto = "Conversar con el Kevin"
	k.interactuable.activo = true
	k.interactuable.usado.connect(_usar_persona.bind(k))
	adentro.append(k)
	_kevin = k
	return k


## Sacan el auto del charco: 3,4 m hacia la botillería. con_nico: Nico empuja (la cámara va con el
## auto); si no, empujaron ellos con el Tomi mientras Nico estaba adentro.
func _empujar_auto(con_nico: bool, kevin: Node3D = null) -> void:
	if _canaleta_estado != 1:
		return
	_canaleta_estado = 2
	if inter.has("auto_canaleta") and is_instance_valid(inter["auto_canaleta"]):
		inter["auto_canaleta"].activo = false
	var dur := 2.6 * maxf(_k, 0.2)
	for k in canaleta.size():
		var b: Node3D = canaleta[k]
		b.position = AUTO_CANALETA + Vector3(2.45, 0, -0.75 + k * 0.5)
		b.rotation.y = -PI * 0.5
		b.mirar_a = null
	if con_nico:
		jugador.bloqueado = true
		jugador.global_position = Vector3(AUTO_CANALETA.x + 2.85, jugador.global_position.y, AUTO_CANALETA.z + 0.2)
		jugador.rotation.y = PI * 0.5
		var tj := create_tween()
		tj.tween_property(jugador, "global_position:x", AUTO_CANALETA.x + 2.85 - EMPUJE, dur).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	if kevin and is_instance_valid(kevin):
		kevin.ir_a([kevin.position - Vector3(EMPUJE, 0, 0)])
	for b in canaleta:
		b.velocidad = EMPUJE / dur
		b.ir_a([b.position - Vector3(EMPUJE, 0, 0)])
	hud.decir("Pelusa", "¡Uno, dos, tres! ¡EMPUJEN!")
	sonido.efecto("bolsa_basura", AUTO_CANALETA + Vector3(0, 0.3, 0), 2.0, 0.5, 10.0)
	var tw := create_tween()
	tw.tween_property(_auto_canaleta, "position:x", AUTO_CANALETA.x - EMPUJE, dur).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if con_nico:
		jugador.bloqueado = false
		if kevin:
			hud.decir("Kevin", "¡Salió! ¡Salió, weón! ...Me mojé el yeso.")
		else:
			hud.decir("Joaco", "¡Salió! Gracias, Nico. El estuche no se mojó, que es lo importante.")
	else:
		hud.decir("", "Afuera, entre gritos, Canaleta Rota sacó el auto del charco. El Tomi volvió estilando.")
	for b in canaleta:
		b.velocidad = 1.3
	if kevin and is_instance_valid(kevin):
		kevin.ir_a([PUERTA_AFUERA, PUERTA_ADENTRO, kevin.get_meta("volver", PUERTA_ADENTRO)])
		kevin.mirar_a = mudanza.mirar_desde(kevin.get_meta("volver", PUERTA_ADENTRO))
	_bajan_equipos()


## Bajan los equipos a la pista (el lado de la casa del auto). El Joaco no suelta el estuche.
func _bajan_equipos() -> void:
	_canaleta_estado = 3
	_t_canaleta = t_fase
	var x := AUTO_CANALETA.x - EMPUJE
	var a := _cargable("ampli", Vector3(x + 1.2, 0, AUTO_CANALETA.z + 1.4), 0.3)
	a.texto = "Tomar el ampli de la Ro"
	var b := _cargable("bombo", Vector3(x - 0.2, 0, AUTO_CANALETA.z + 1.45), -0.2)
	b.texto = "Tomar el bombo del Pelusa (tiene un tarro adentro)"
	hud.decir("Joaco", "El estuche lo llevo yo. Nada personal, Nico. No lo suelto ni en la micro.")
	hud.decir("Ro", "¿Nos ayudai con el ampli? Y el bombo. Va envuelto en bolsa de basura, es a propósito.")
	# Entran a la casa y esperan junto a la tarima (los de la tarima, en el borde).
	for k in canaleta.size():
		var m: Node3D = canaleta[k]
		var lugar: Vector3 = mudanza.BORDE_BANDA[k][0]
		m.ir_a([PUERTA_AFUERA + Vector3(k * 0.3, 0, 0), PUERTA_ADENTRO, lugar])
		m.mirar_a = Vector3(-0.2, 1.4, -8.0)
	# Entran estilando: un charco en la entrada.
	_nuevo_charco(false)


func _entregar_equipo_canaleta() -> void:
	equipos_canaleta += 1
	hud.aviso("Equipo de Canaleta Rota en el living (%d/2)" % equipos_canaleta)
	if equipos_canaleta >= 2:
		_armar_canaleta()


## Pasó el rato y Nico no entró nada: lo entran ellos.
func _entran_solos() -> void:
	if _canaleta_estado != 3:
		return
	for n in get_tree().get_nodes_in_group("cargables"):
		if str(n.get_meta("tipo", "")) in ["bombo", "ampli"]:
			n.queue_free()
	if jugador.cargado and _carga_tipo in ["bombo", "ampli"]:
		jugador.soltar(main, jugador.punto_al_frente()).queue_free()
		_carga_tipo = ""
	hud.decir("Pelusa", "¡Ya, nosotros lo entramos, Nico! ¡Si ya estamos mojados!")
	_armar_canaleta()


func _armar_canaleta() -> void:
	_canaleta_estado = 4
	_t_canaleta = t_fase
	for v in _equipos_sueltos:
		if is_instance_valid(v):
			v.queue_free()
	_equipos_sueltos.clear()
	mudanza.armar_canaleta()
	hud.decir("Ro", "¿Puedo poner el ampli arriba del sofá? ...¿Hay un sofá ahí adentro?")
	hud.decir("Coni", "Nico, ¿dónde está el automático? Antes de enchufar nada, quiero verlo.")
	hud.decir("Nico", "En la cocina. Es viejo.")
	hud.decir("Coni", "...Ya. Igual voy a contar los enchufes.")
	if picaflores.size() > 0:
		hud.decir("Tomi", "Pelusa, usa mi batería. La tuya viene con agua adentro.")
		hud.decir("Pelusa", "¡Es el tarro de pintura, weón! ¡Es parte del sonido!")


func _hablar_canaleta(b: Node3D) -> void:
	_empezar_dialogo(b)
	match b.nombre:
		"Pelusa":
			if _canaleta_estado == 1:
				await _linea("Pelusa", "¡Empuja, Nico! ¡Por detrás del auto!", b)
			else:
				await _linea("Pelusa", FRASES_PELUSA[_sin_repetir("pelusa", FRASES_PELUSA.size())], b)
		"Joaco":
			await _linea("Joaco", FRASES_JOACO[_sin_repetir("joaco", FRASES_JOACO.size())], b)
		"Ro":
			await _linea("Ro", FRASES_RO[_sin_repetir("ro", FRASES_RO.size())], b)
		_:
			await _linea("Coni", FRASES_CONI[_sin_repetir("coni", FRASES_CONI.size())], b)
	_terminar_dialogo()


func _subir_canaleta(b: Node3D, k: int) -> void:
	var instr := [Asistente.Instrumento.BATERIA, Asistente.Instrumento.GUITARRA, Asistente.Instrumento.GUITARRA, Asistente.Instrumento.BAJO]
	b.position = mudanza.CANALETA_LIVING[k][0]
	b.rotation.y = mudanza.CANALETA_LIVING[k][1]
	b.instrumento = instr[k]
	b.mirar_a = null
	b.sentado = k == 0
	b.interactuable.activo = false


func _hablar_vale_n2() -> void:
	_empezar_dialogo(_vale2)
	if vale_carta:
		await _linea("Vale", "Guárdala tú. Yo ya me la sé de memoria.", _vale2)
		_terminar_dialogo()
		return
	vale_carta = true
	await _linea("Vale", "Vine igual. Con lluvia. Pensé que no iba a ser capaz.", _vale2)
	await _linea("Vale", "Traje la carta. La del Pato. La que te conté.", _vale2)
	await _linea("Vale", "\"El tema nuevo es pal Nico. Por el patio. Pero no le digas, que se pone a llorar.\"", _vale2)
	await _linea("Vale", "Hay una parte más. Dice que tu Tata le había dicho algo de la luz del patio. Que no aguantaba.", _vale2)
	await _linea("Vale", "No sé qué significa. Pensé que tú sabrías.", _vale2)
	var e := await _elegir(["No sé, Vale.", "Mi Tata murió el 98. Antes de las tocatas."])
	if e == 1:
		await _linea("Vale", "Entonces se lo dijo antes. Cuando eran chicos.", _vale2)
	await _linea("Vale", "Te la dejo a ti. Léela cuando no haya nadie.", _vale2)
	bolsillo.append("carta del Pato")
	_terminar_dialogo()


## El segundo set: Canaleta Rota en el living. Alguien saca el cassette y todos cantan.
func _empezar_fiesta() -> void:
	if fase != Fase.ENTRETIEMPO:
		return
	fase = Fase.TOCATA2
	t_fase = 0.0
	_llegadas_hechas = 0
	_cassette = false
	if _canaleta_estado < 4:
		_entran_solos()  # (no pasa en el juego: el set espera a que armen)
	_canaleta_estado = 5
	# Suben a su lugar por el borde de la tarima si están ahí; si no (venían atrasados), ya.
	for k in canaleta.size():
		var b: Node3D = canaleta[k]
		if not is_instance_valid(b):
			continue
		if b.position.distance_to(mudanza.BORDE_BANDA[k][0]) < 1.0:
			b.ir_a(mudanza.ruta_tarima(k, true, mudanza.CANALETA_LIVING[k][0]))
			b.llego.connect(_subir_canaleta.bind(b, k), CONNECT_ONE_SHOT)
		else:
			b.ir_a([])
			_subir_canaleta(b, k)
	banda.position = _centro_escenario() + Vector3(0, 1.2, 0)
	banda.repertorio = "canaleta_living"
	_actualizar_musica()
	hud.decir("", "Alguien saca el cassette de la radio. Canaleta Rota está lista.")
	hud.decir("Ro", "Hola... somos Canaleta Rota. Venimos de La Florida. Esta se llama \"Siete cuadras\".")
	hud.decir("Pelusa", "¡Uno, dos! ¡Uno, dos, tres, cuatro!")


# ================================================================ el apagón

## Se corta la luz en toda la cuadra, como en 2001: faroles, ventanas, todo.
func _empezar_apagon() -> void:
	apagon = true
	luz = false
	_musica_bloqueada = true
	sonido.efecto("corte_luz", jugador.global_position + Vector3(0, 2, 0), 2.0, 0.8, 10.0)
	_aplicar_luces(false, false)
	_apagar_barrio(true)
	_actualizar_musica()
	lluvia.volumen_db = 2.0
	hud.limpiar_subtitulos()
	hud.decir("Público", "¡Uuuuuh! ¡Se cortó en toda la cuadra, weón!")
	if _canaleta_estado == 5:
		await _a_capela_velas()
	else:
		await _esperar(2.0)
		hud.decir("Feña", "...Igual que esa vez.")
		_encender_velas()
	_dar_linterna(true)
	await _esperar(4.0)
	_lucho_n2 = _persona(Asistente.Estilo.VENDEDOR, "Don Lucho", PUERTA_AFUERA, 0.0, false, "don_lucho")
	_lucho_n2.ir_a([LUCHO_PUERTA])
	_lucho_n2.interactuable.activo = true
	_lucho_n2.interactuable.texto = "Hablar con Don Lucho"
	_lucho_n2.interactuable.usado.connect(_on_lucho_velas)
	hud.decir("Don Lucho", "¡Nico! Les traje velas. Se cortó en toda la cuadra.")


## Se cortó en el coro final de "Velas": la Ro sigue cantando sin micrófono y el living termina
## el tema a capela, con encendedores y velas.
func _a_capela_velas() -> void:
	_a_capela = true
	await _esperar(1.5)
	_encender_velas()
	hud.decir("", "Silencio. Solo la lluvia. Alguien prende un encendedor. Después otro.")
	var ro: Node3D = canaleta[2] if canaleta.size() > 2 and is_instance_valid(canaleta[2]) else null
	var cantan: Array = [ro] if ro else []
	for a in adentro:
		if is_instance_valid(a) and a.global_position.z < -5.0 and a.global_position.x < 1.0:
			cantan.append(a)
	for a in cantan:
		a.hablando = true
		a.mirar_a = _centro_escenario() + Vector3(0, 1.0, 0) if a != ro else Vector3(-0.2, 1.4, -8.5)
	hud.decir("Ro", "♪ Y si se apaga todo... ♪")
	hud.decir("Público", "♪ ...¡prendemos una vela! ♪")
	hud.decir("Público", "♪ ¡Aquí nadie se va, aquí nadie se va! ♪")
	hud.decir("Ro", "♪ Que se apague la cuadra entera... ♪")
	hud.decir("Público", "♪ ...¡que el living siga cantando! ♪")
	await _esperar(13.0)
	for a in cantan:
		if is_instance_valid(a):
			a.hablando = false
	hud.decir("Público", "¡Eeeeeeh! ¡Canaleta, Canaleta, Canaleta!")
	hud.decir("Ro", "(sin micrófono) ...Gracias. No sabíamos que se la sabían.")
	await _esperar(4.0)
	hud.decir("Feña", "...Igual que esa vez.")
	_a_capela = false


func _on_lucho_velas() -> void:
	_empezar_dialogo(_lucho_n2)
	await _linea("Don Lucho", "Toma. Velas de la botillería. Pa que no se queden a oscuras los cabros.", _lucho_n2)
	await _linea("Don Lucho", "Es la cuadra entera, mijo. No es tu casa. Esta vez no es tu casa.", _lucho_n2)
	await _linea("Nico", "¿Esta vez?")
	await _linea("Don Lucho", "...Revisa el tablero igual. Por si acaso. Yo te alumbro.", _lucho_n2)
	_lucho_n2.interactuable.activo = false
	tablero.activo = true
	tablero.texto = "Revisar el tablero con la linterna"
	_lucho_n2.ir_a([Vector3(-0.6, 0.42, -5.8), Vector3(-0.6, 0.42, -1.8), Vector3(2.9, 0.42, -1.4)])
	_terminar_dialogo()


func _revisar_tablero() -> void:
	tablero.activo = false
	_empezar_dialogo(_lucho_n2)
	await _linea("", "Abres la tapa del tablero. Los fusibles viejos, de loza, de los que se atornillan.")
	await _linea("", "Uno no es un fusible. Es un tapón vacío con un alambre de cobre enrollado adentro.")
	await _linea("Nico", "Un puente. Alguien puenteó el fusible. Pa que no saltara nunca.")
	await _linea("Nico", "¿Desde cuándo está esto así?")
	await _linea("", "Don Lucho no contesta. La luz de la linterna le tiembla en la mano.")
	await _linea("Don Lucho", "...Desde el dos mil, mijo.", _lucho_n2)
	_terminar_dialogo()
	_recuerdo()


func _apagar_barrio(si: bool) -> void:
	if si:
		_apagados.clear()
		# Todo el mundo menos el jugador (la linterna) y las velas, que se prenden después.
		for l in main.find_children("*", "Light3D", true, false):
			if l is DirectionalLight3D or jugador.is_ancestor_of(l):
				continue
			_apagados.append([l, l.visible])
			l.visible = false
		# Ventanas, letreros y focos que brillan: se apaga la emisión de sus materiales
		# (son compartidos, así que basta una vez por material).
		var vistos := {}
		for m in main.find_children("*", "GeometryInstance3D", true, false):
			var mat = (m as GeometryInstance3D).material_override
			if mat == null and m is CSGPrimitive3D:
				mat = (m as CSGPrimitive3D).material  # los focos de los faroles son CSG
			if mat == null or vistos.has(mat):
				continue
			vistos[mat] = true
			if mat is ShaderMaterial:
				for param in ["energia_emision", "emision_textura"]:
					var e = mat.get_shader_parameter(param)
					if (e is float or e is int) and float(e) > 0.0:
						_apagados.append([mat, param, e])
						mat.set_shader_parameter(param, 0.0)
			elif mat is StandardMaterial3D and mat.emission_enabled:
				_apagados.append([mat, "emission_enabled", true])
				mat.emission_enabled = false
	else:
		for a in _apagados:
			if a.size() == 2:
				if is_instance_valid(a[0]):
					a[0].visible = a[1]
			elif a[0] is ShaderMaterial:
				a[0].set_shader_parameter(a[1], a[2])
			else:
				a[0].set(a[1], a[2])
		_apagados.clear()


func _encender_velas() -> void:
	var lugares := [_centro_escenario() + Vector3(0.9, 0.6, 0.6), Vector3(-0.3, 1.0, -9.3),
		Vector3(3.3, 1.32, -2.55), Vector3(-0.9, 0.95, -5.4)]  # la tercera, sobre el mesón
	for p in lugares:
		var v := Node3D.new()
		v.position = p
		main.add_child(v)
		_cil(v, Vector3.ZERO, 0.02, 0.14, _mat(Color(0.95, 0.93, 0.85)))
		_cil(v, Vector3(0, 0.09, 0), 0.008, 0.03, _mat(Color(1.0, 0.7, 0.3), 3.0))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.3)
		l.light_energy = 0.7
		l.omni_range = 3.2
		l.shadow_enabled = false
		l.position = Vector3(0, 0.15, 0)
		v.add_child(l)
		_velas.append(v)


func _dar_linterna(si: bool) -> void:
	if si and _linterna == null:
		var cam := jugador.get_node_or_null("Cabeza/Camara") as Node3D
		_linterna = SpotLight3D.new()
		_linterna.light_color = Color(1.0, 0.92, 0.75)
		_linterna.light_energy = 2.5
		_linterna.spot_range = 9.0
		_linterna.spot_angle = 22.0
		_linterna.shadow_enabled = false
		(cam if cam else jugador).add_child(_linterna)
		_linterna.position = Vector3(0.15, -0.15, 0)
		bolsillo.append("linterna")
	elif not si and _linterna:
		_linterna.queue_free()
		_linterna = null
		bolsillo.erase("linterna")


# ================================================================ recuerdo 2: desde la botillería

func _recuerdo() -> void:
	fase = Fase.RECUERDO
	sonido.activo(false, 3.0)
	sonido.multitud(0.0)
	if jugador.cargado:
		jugador.soltar(main, jugador.punto_al_frente()).queue_free()
		_carga_tipo = ""
	jugador.bloqueado = true
	ampli.activo = false
	hud.mostrar_stats(false)
	hud.limpiar_subtitulos()
	await hud.fundido(1.0, 1.0)
	await _linea("", "14 de julio, 2001. La botillería de la esquina.")

	# Todo lo de hoy desaparece; queda la cuadra a oscuras y el patio iluminado detrás de la casa.
	var escondidos: Array = []
	for a in fila + adentro + pedidos + picaflores + jauria + canaleta + [_lucho_n2, _cata, _vale2, _kevin]:
		if a and is_instance_valid(a) and a.visible:
			a.visible = false
			escondidos.append(a)
	# El auto de Canaleta Rota (con su charco) no estaba en 2001.
	_mostrar_con_colision(_auto_canaleta, false)
	_mostrar_con_colision(_charco_auto, false)
	for v in _velas:
		v.visible = false
	_dar_linterna(false)
	don_lucho.visible = false
	var pos_lucho := DON_LUCHO
	jugador.global_position = pos_lucho
	# Un poco hacia arriba: que entren el techo de la casa y el cable que cruza desde el poste.
	var hacia := Vector3(0.0, 3.6, -9.0) - (pos_lucho + Vector3(0, 1.6, 0))
	jugador.rotation.y = atan2(-hacia.x, -hacia.z)
	var cab := jugador.get_node_or_null("Cabeza") as Node3D
	if cab:
		cab.rotation.x = atan2(hacia.y, Vector2(hacia.x, hacia.z).length())
	post.set_shader_parameter("saturacion", 0.0)
	post.set_shader_parameter("grano", 0.2)
	# Blanco y negro neutro (sin el tinte morado de la noche) y más claro: con el contraste
	# que pivotea en el gris medio, una cuadra a oscuras se iba a negro puro.
	# (restaurar_post() devuelve el tinte y el contraste al terminar.)
	post.set_shader_parameter("contraste", 1.0)
	post.set_shader_parameter("tinte", Color(1.3, 1.3, 1.3))
	# El resplandor del patio por sobre el techo, y el cable que va del poste a la casa.
	var brillo := OmniLight3D.new()
	brillo.light_color = Color(1.0, 0.8, 0.5)
	brillo.light_energy = 14.0
	brillo.omni_range = 18.0
	brillo.shadow_enabled = false
	brillo.position = Vector3(0, 5.5, 4.0)
	main.add_child(brillo)
	# Sobre el techo, el resplandor del patio se ve desde la calle.
	var techo := OmniLight3D.new()
	techo.light_color = Color(1.0, 0.8, 0.5)
	techo.light_energy = 9.0
	techo.omni_range = 13.0
	techo.shadow_enabled = false
	techo.position = Vector3(0, 7.5, -4.0)
	brillo.add_child(techo)
	techo.global_position = Vector3(0, 7.5, -4.0)
	# La luna detrás de las nubes: apenas una luz fría y pareja para que se lean la calle
	# mojada y la fachada (sin sombra, para que nada parpadee).
	var luna := DirectionalLight3D.new()
	luna.light_color = Color(0.75, 0.8, 0.9)
	luna.light_energy = 0.25
	luna.shadow_enabled = false
	brillo.add_child(luna)
	luna.rotation = Vector3(-0.7, 0.4, 0.0)
	# Relámpagos: de a ratos se ve la calle entera, la casa y el cable.
	var relampago := DirectionalLight3D.new()
	relampago.light_color = Color(0.85, 0.9, 1.0)
	relampago.light_energy = 0.0
	relampago.shadow_enabled = false
	brillo.add_child(relampago)
	relampago.rotation = Vector3(-1.1, 2.6, 0.0)  # desde arriba, detrás de la botillería
	_relampaguear(relampago)
	var cable := _cable_colgado(POSTE_CABLE, TECHO_CABLE)
	_llover(true)
	lluvia.volumen_db = 4.0
	var musica := Sintetizador.new()
	musica.position = Vector3(0, 2.0, 3.0)
	main.add_child(musica)
	musica.repertorio = "patio_de_luz"
	musica.volumen_db = -6.0

	await hud.fundido(0.0, 1.5)
	musica.sonando = true
	await _linea("", "Llueve. Toda la cuadra está a oscuras.")
	await _linea("Don Lucho", "Se cortó en toda la cuadra. En todas las casas.")
	await _linea("Don Lucho", "Menos donde la señora Elena. Ahí el patio seguía prendido. Y los cabros tocando.")
	await _linea("", "Del poste de la esquina sale un cable. Cruza la calle colgando y se pierde en el techo de la casa.")
	await _linea("Don Lucho", "Yo hice esa instalación. Yo puenteé el fusible. \"Pa que no salte, Lucho\", me dijeron.")
	await _linea("Don Lucho", "...Pero ese cable del poste no lo puse yo.")
	await _esperar(3.0)
	hud.destello()
	musica.sonando = false
	brillo.visible = false
	await hud.fundido(1.0, 0.05)
	sonidos.reproducir("amb_sirena_lejana", -4.0, false)
	await _linea("Don Lucho", "Después, la sirena.")
	await _esperar(1.5)
	musica.queue_free()
	brillo.queue_free()
	cable.queue_free()

	# De vuelta: vuelve la luz en la cuadra.
	ambiente.restaurar_post()
	_apagar_barrio(false)
	_mostrar_con_colision(_auto_canaleta, true)
	_mostrar_con_colision(_charco_auto, true)
	for a in escondidos:
		if is_instance_valid(a):
			a.visible = true
	for v in _velas:
		v.visible = true
	don_lucho.visible = true
	apagon = false
	luz = true
	_musica_bloqueada = false
	_aplicar_luces(true, true)
	jugador.global_position = Vector3(2.4, 0.42, -1.9)
	jugador.rotation.y = atan2(-(TABLERO_N2.x - 2.4), -(TABLERO_N2.z + 1.9))
	if cab:
		cab.rotation.x = 0.0
	sonido.activo(true, 3.0)
	fase = Fase.FINAL
	await hud.fundido(0.0, 2.0)
	hud.decir("Público", "¡Volvió la luz!")
	await _confesion()


const TABLERO_N2 := Vector3(3.66, 1.7, -1.2)
## Donde esperan los Picaflores mientras no tocan: frente a la tarima, del lado del living
## (detrás de la tarima, en +z, está el muro de la pieza del fondo).
## Donde esperan los Picaflores fuera de la tarima (antes de probar y en el entretiempo): atrás
## del público, junto a la ventana de la calle, sin pisar LUGARES_LIVING ni el paso a la escalera.
const ESPERA_PICAFLORES := [Vector3(-2.75, 0.42, -9.45), Vector3(-3.45, 0.42, -9.45)]


## Un relámpago cada pocos segundos mientras dure el recuerdo (la luz se borra con `brillo`).
func _relampaguear(l: Light3D) -> void:
	await _esperar(1.5)
	while is_instance_valid(l) and fase == Fase.RECUERDO:
		for golpe in [2.2, 0.0, 1.4, 0.0]:
			if not is_instance_valid(l):
				return
			l.light_energy = golpe * 0.7
			await get_tree().create_timer(0.06).timeout
		await get_tree().create_timer(randf_range(3.0, 5.5) * maxf(_k, 0.3)).timeout


## Una línea de cable colgando entre dos puntos (una catenaria de tramos rectos).
func _cable_colgado(a: Vector3, b: Vector3) -> Node3D:
	var n := Node3D.new()
	main.add_child(n)
	var tramos := 14
	var prev := a
	for i in range(1, tramos + 1):
		var t := float(i) / tramos
		var p := a.lerp(b, t) + Vector3(0, -1.2 * 4.0 * t * (1.0 - t), 0)
		var largo := prev.distance_to(p)
		# Gris claro y más grueso que un cable real: mojado, brilla contra el cielo oscuro.
		var seg := _cil(n, (prev + p) * 0.5, 0.03, largo, _mat(Color(0.6, 0.6, 0.6), 0.6))
		seg.look_at_from_position((prev + p) * 0.5, p, Vector3.UP if absf((p - prev).normalized().y) < 0.99 else Vector3.RIGHT)
		seg.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		prev = p
	return n


## Si en la confesión Nico le preguntó por el cable del poste (ni lo encaró ni lo perdonó).
var lucho_cable := false


func _confesion() -> void:
	_empezar_dialogo(_lucho_n2)
	await _linea("Don Lucho", "El dos mil, tu abuelo ya no estaba. Tú me pediste la luz pal patio. Pa las tocatas.", _lucho_n2)
	await _linea("Don Lucho", "Te cobré poquito. Lo hice en una tarde. Sin tierra. Y el fusible saltaba, saltaba...", _lucho_n2)
	await _linea("Don Lucho", "Así que lo puenteé. Así se hacía. Así lo hacíamos todos.", _lucho_n2)
	await _linea("Don Lucho", "Cinco años vendiéndote chelas sin decírtelo, mijo.", _lucho_n2)
	var e := await _elegir(["Usted sabía que no aguantaba.", "Era lo que se hacía, don Lucho.", "...¿Y el cable del poste?"])
	match e:
		0:
			lucho_encarado = true
			await _linea("Nico", "Usted sabía. Y nunca dijo nada.")
			await _linea("Don Lucho", "Sí. Sabía. Y tú también lo vas a saber ahora, que es peor.", _lucho_n2)
		1:
			await _linea("Nico", "Era lo que se hacía. Yo se lo pedí.")
			await _linea("Don Lucho", "No me la hagas fácil, Nico. No me la merezco.", _lucho_n2)
		_:
			lucho_cable = true
			await _linea("Nico", "Usted dijo que ese cable no lo puso usted. ¿Quién lo puso?")
			await _linea("Don Lucho", "Esa noche no había luz en ninguna casa, mijo. Alguien se colgó del poste pa que siguieran tocando.", _lucho_n2)
			await _linea("Don Lucho", "Pregúntale a tus amigos. A los que estaban esa noche. Yo estaba cerrando.", _lucho_n2)
	await _linea("Don Lucho", "Mañana vengo a cambiarte ese tablero. Gratis. Es lo menos.", _lucho_n2)
	_terminar_dialogo()
	# Sale de la cocina por el pasillo (RUTA_COCINA al revés); en línea recta cruzaba los muros.
	var salida: Array = []
	for i in range(RUTA_COCINA.size() - 1, -1, -1):
		salida.append(RUTA_COCINA[i])
	salida.append_array([PUERTA_ADENTRO, PUERTA_AFUERA, LLEGADA])
	_lucho_n2.ir_a(salida)
	_lucho_n2.llego.connect(_lucho_n2.queue_free, CONNECT_ONE_SHOT)
	await _esperar(2.0)
	await _se_va_la_gente()


func _se_va_la_gente() -> void:
	banda.sonando = false
	hud.decir("", "La gente se va de a poco. Canaleta Rota carga el auto bajo la lluvia. Nadie se despide fuerte.")
	await hud.fundido(1.0, 2.0)
	for a in fila + adentro + pedidos + picaflores + jauria + canaleta + [_cata, _vale2, _kevin]:
		if a and is_instance_valid(a):
			a.queue_free()
	canaleta.clear()
	for n in [_auto_canaleta, _charco_auto]:
		if n and is_instance_valid(n):
			n.queue_free()
	fila.clear()
	adentro.clear()
	pedidos.clear()
	for v in _velas:
		v.queue_free()
	_velas.clear()
	for c in charcos.duplicate():
		if is_instance_valid(c["inter"]):
			c["inter"].queue_free()
		c["nodo"].queue_free()
	charcos.clear()
	_cable_mojado = false
	_llover(true)
	lluvia.volumen_db = -6.0
	reloj = 2.0 * 60.0 + 40.0
	_pizarra.activo = true
	jugador.bloqueado = false
	await hud.fundido(0.0, 2.0)
	hud.decir("Nico", "Las dos y cuarenta. ...Arriba tengo la pizarra.")


# ================================================================ la pizarra

func _crear_pizarra() -> void:
	_pizarra = _inter("pizarra", PIZARRA, Vector3(0.12, 0.8, 1.1), "Escribir en la pizarra", _on_pizarra, false)
	# Corcho con papeles, en el muro oriente de la pieza de Nico (mira hacia -x).
	_caja(_pizarra, Vector3.ZERO, Vector3(0.02, 0.7, 1.0), _mat(Color(0.55, 0.4, 0.25)))
	var papeles := [[Vector3(-0.015, 0.15, -0.25), Color(0.95, 0.93, 0.85)], [Vector3(-0.015, -0.12, 0.2), Color(0.9, 0.85, 0.55)],
		[Vector3(-0.015, 0.18, 0.28), Color(0.8, 0.85, 0.95)]]
	for pp in papeles:
		_caja(_pizarra, pp[0], Vector3(0.004, 0.2, 0.15), _mat(pp[1]))
	_rotulo(_pizarra, "14/07/01", Vector3(-0.02, 0.27, -0.05), 0.0016, Color(0.1, 0.1, 0.1)).rotation.y = -PI * 0.5


func _on_pizarra() -> void:
	_pizarra.activo = false
	_empezar_dialogo()
	await _linea("", "La pizarra de corcho. Una foto del patio, una entrada de la tocata del 2001 y una fecha.")
	await _linea("", "Agarras el plumón. ¿Qué escribes debajo de la fecha?")
	var e := await _elegir(["\"Fue mi culpa.\"", "\"Fue la instalación. Fue Don Lucho.\"", "\"No fue una sola cosa.\""])
	pizarra_2 = e
	match e:
		0:
			await _linea("Nico", "Yo enchufé. Yo le dije que aguantara. Lo demás son excusas.")
		1:
			await _linea("Nico", "Un alambre en un fusible. Eso fue. Un alambre.")
		_:
			await _linea("Nico", "Un alargador. Un alambre. Un cable del poste. Una más. ...Falta algo todavía.")
	if "carta del Pato" in bolsillo:
		await _linea("", "Clavas la carta del Pato al lado. \"Tu Tata le había dicho algo de la luz del patio.\"")
	_terminar_dialogo()
	await _final()


func _final() -> void:
	fase = Fase.TERMINADO
	jugador.bloqueado = true
	await hud.fundido(1.0, 1.5)
	hud.limpiar_subtitulos()
	await _esperar(1.0)
	var escrito: String = ["fue mi culpa", "fue Don Lucho", "no fue una sola cosa"][maxi(pizarra_2, 0)]
	var lineas := PackedStringArray(["LE TOCATA", "", "Noche 2 de 5", "",
		"Entradas: $%s   ·   Chelas: $%s" % [_miles(recaudado_entradas), _miles(recaudado_chelas)],
		"Charcos secados: %d" % charcos_secados,
		"Don Lucho: %s" % ("encarado" if lucho_encarado else ("le preguntaste por el cable" if lucho_cable else "perdonado")),
		"La carta del Pato: %s" % ("contigo" if vale_carta else "con la Vale"),
		"En la pizarra: \"%s\"" % escrito,
		"", "CONTINUARÁ"])
	hud.cartel("\n".join(lineas))
	_guardar_fin()
	await _esperar(3.0)
	_puede_reiniciar = true
	hud.prompt("[E] Volver al menú")


func _guardar_fin() -> void:
	var cfg := get_node_or_null("/root/Config")
	if cfg == null or rapido or _retomar.get("atajo", false):
		return
	var d := {"punto": "n2_fin", "lugar": "Noche 2 · Terminada", "noche": 2}
	for k in _claves_partida():
		d[k] = get(k)
	cfg.guardar_partida(d)


func _cartel_fin() -> void:
	_cargar_claves()
	jugador.bloqueado = true
	fase = Fase.TERMINADO
	hud.fundido(1.0, 0.0)
	hud.cartel("LE TOCATA\n\nNoche 2 de 5: terminada\n\nLa Noche 3 todavía no existe.\nCONTINUARÁ")
	_puede_reiniciar = true
	hud.prompt("[E] Volver al menú")


func _reiniciar() -> void:
	if fase == Fase.TERMINADO and (_pizarra == null or pizarra_2 >= 0 or str(_retomar.get("punto", "")) == "n2_fin"):
		get_tree().change_scene_to_file("res://escenas/menu.tscn")
		return
	var cfg := get_node_or_null("/root/Config")
	if cfg and not _seguir:
		# Perdió: vuelve al último guardado de la Noche 2 (nunca a la Noche 1).
		cfg.pendiente = _partida_reintento()
		cfg.abrir_juego(get_tree())
		return
	super()


## Desde dónde se reintenta al perder: el último guardado de esta noche en el slot; si no hay
## (o es un atajo), como empezó esta noche.
func _partida_reintento() -> Dictionary:
	var d: Dictionary = _retomar.duplicate()
	var cfg := get_node_or_null("/root/Config")
	if cfg and not _retomar.get("atajo", false):
		var g: Dictionary = cfg.info_partida(cfg.slot)
		if int(g.get("noche", 1)) == noche and str(g.get("punto", "")) in ["n2_tarde", "n2_noche"]:
			d = g
	d["noche"] = noche
	if not str(d.get("punto", "")).begins_with("n2_"):
		d["punto"] = "n2_tarde"
		d["lugar"] = "Noche 2 · El despertar (13:00)"
	return d


## Si los carabineros ya vinieron una vez esta noche (al perder, "volvieron").
var _pacos_vinieron := false


func _llegan_pacos() -> void:
	if fase not in [Fase.TOCATA, Fase.TOCATA2, Fase.ENTRETIEMPO]:
		return
	super()
	_pacos_vinieron = true
	# Esta noche la tocata es en el living: el carabinero va a la puerta de la calle, no al portón.
	for i in range(main.get_child_count() - 1, -1, -1):
		var n := main.get_child(i)
		if n.get("nombre") == "Carabinero" and n.has_method("ir_a"):
			n.ir_a([PUERTA_AFUERA])
			break


func _perder() -> void:
	fase = Fase.TERMINADO
	banda.sonando = false
	jugador.bloqueado = true
	if jugador.cargado:
		jugador.soltar(main, jugador.punto_al_frente()).queue_free()
		_carga_tipo = ""
	hud.mostrar_stats(false)
	hud.limpiar_subtitulos()
	hud.decir("", "Se escuchan sirenas. Esta vez golpean la puerta de la calle.")
	await hud.fundido(1.0, 2.5)
	var lugar := str(_partida_reintento().get("lugar", "")).trim_prefix("Noche 2 · ")
	hud.cartel("%s los carabineros.\nTres reclamos de la vecina: se acabó la tocata en el living.\n\nRecaudado: $%s\n\nSe vuelve a: %s" % [
		"Volvieron" if _pacos_vinieron else "Llegaron", _miles(recaudado_entradas + recaudado_chelas), lugar])
	await _esperar(3.0)
	_puede_reiniciar = true
	_seguir = false
	pizarra_2 = -1
	hud.prompt("[E] Intentar de nuevo")


# ================================================================ partidas

func _claves_partida() -> Array:
	return super() + ["cajas_movidas", "vio_fotolog", "hablo_cata_tel", "kevin_pagado", "lucho_encarado", "lucho_cable",
		"pizarra_2", "vale_carta", "fena_demo", "charcos_secados", "pareja_n2"]


func _guardar(punto: String, lugar: String) -> void:
	if _retomar.get("atajo", false):
		return
	super(punto, lugar)


## Retoma en la once: la tarde, la llegada de los Picaflores y la prueba ya pasaron.
func _retomar_noche_n2() -> void:
	_cargar_claves()
	_tarde_hecha()
	hud.fundido(1.0, 0.0)
	_empezar_cena()
	jugador.global_position = INICIO_JUGADOR
	jugador.rotation.y = atan2(INICIO_JUGADOR.x - ABUELA_SILLA.x, INICIO_JUGADOR.z - ABUELA_SILLA.z)
	hud.fundido(0.0, 1.5)


func _tarde_hecha() -> void:
	tiene_pan = false
	pan_entregado = true
	abuela.set_meta("hablo_n2", true)
	for i in BASURA.size():
		if inter.has("basura_%d" % i):
			inter["basura_%d" % i].queue_free()
			inter.erase("basura_%d" % i)
	basura_recogida = BASURA.size()
	basura_botada = true
	for g in get_tree().get_nodes_in_group("cargables"):
		if str(g.get_meta("tipo", "")) == "caja":
			g.queue_free()
	for i in mudanza.CAJAS_LIVING.size():
		mudanza.apilar_caja(i)
	cajas_movidas = mudanza.CAJAS_LIVING.size()
	mudanza.armar_escenario()
	vio_fotolog = true
	hablo_cata_tel = true
	chelas_compradas = true
	cooler_listo = 2
	chelas = 24
	hielo = true
	fase = Fase.BANDA
	_llegan_picaflores()
	hud.limpiar_subtitulos()
	for n in get_tree().get_nodes_in_group("cargables"):
		if str(n.get_meta("tipo", "")) in ["bombo", "ampli", "estuche"]:
			n.queue_free()
	for tipo in ["bombo", "ampli", "estuche"]:
		_entregar_equipo(tipo)
	for k in picaflores.size():
		picaflores[k].position = ESPERA_PICAFLORES[k]
		picaflores[k].ir_a([])
	luz = true
	tablero.activo = false
	mudanza.tender_alargador(alargador_nuevo)
	enchufado = true
	zapatilla.activo = false
	hud.limpiar_subtitulos()
	fase = Fase.PRUEBA


## Atajo (noche2.bat --tocata): la tocata del living empieza al tiro. No guarda partida.
func _atajo_tocata_n2() -> void:
	_cargar_claves()
	_tarde_hecha()
	_empezar_cena()
	abuela.position = Vector3(2.3, 0.47, -6.45)
	abuela.rotation.y = 0.0
	abuela.mirar_jugador = false
	abuela.interactuable.texto = "Abuela"
	hud.limpiar_subtitulos()
	_on_porton()
	jugador.global_position = Vector3(-0.2, 0.45, -8.6)
	jugador.rotation.y = 0.0
