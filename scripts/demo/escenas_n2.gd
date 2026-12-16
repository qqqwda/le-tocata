extends Node
## Escenas de la Noche 2, con su toque de comedia (como escenas_tocata.gd y absurdos.gd en la
## Noche 1). La crea noche2.gd (escenas_n2.juego = self).
## - Vuelven la Fran y el Bastián (primer set, los Picaflores). Cómo llegan depende de cómo terminó
##   su pelea del pasillo en la Noche 1 (juego.pareja): 0 Nico los calmó → llegan juntos y
##   reconciliados; 1 le dio la razón a la Fran (o no se metió) → cada uno por su lado, ella con el
##   Cristóbal; 2 les pasó una chela → el Bastián llega solo y curao. Nico tiene tres respuestas con
##   consecuencias chicas (una luca, un taxi, una conversación bajo el alero, el Bastián en la
##   escalera). Sin dato (el atajo) es como 1.
## - El stage dive desde la escalera (segundo set, Canaleta Rota, en "Paraguas dado vuelta"): un
##   cabro del público sube la escalera del living y se tira en cámara lenta (como el vuelo del
##   Kevin). Si hay gente debajo, lo atajan y lo pasean en andas; si no, cae de guata en las cajas
##   de la mudanza. Si el Bastián quedó curao al pie de la escalera, se tira él. Una vez por noche.

const Asistente := preload("res://scripts/demo/asistente.gd")

## Copia de juego.Fase (mismo orden).
enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }

const T_PAREJA := 150.0         # s del primer set en que llegan a la puerta
const T_BASTIAN_SOLO := 235.0   # separados: el Bastián llega después, solo
## Bajo el alero, al poniente de la puerta (lejos de la fila y del tarro): donde conversan si se
## arreglan.
const ALERO := [Vector3(-2.75, 0, -10.75), Vector3(-2.3, 0, -10.8)]
## Al pie de la escalera del living.
const PIE_ESCALERA := Vector3(-5.05, 0.42, -9.35)
## La escalera (casa_chilena.gd): x -5,15 al centro, la primera huella empieza en z -9,04 + 0,24 y
## cada peldaño sube 17,5 cm. Se tira desde el quinto (1,3 m), del lado de la baranda.
const ESC_X := -5.15
const ESC_Z0 := -9.04
const ESC_HUELLA := 0.24
const ESC_ALTO := 0.175
const PELDANO_SALTO := 5
## Donde lo atajan (el público frente a la tarima) y las cajas donde cae si no (ROPA ABUELA y
## NO ABRIR, contra la escalera: 76 cm de alto).
const ATERRIZAJE := Vector3(-3.45, 0.42, -7.75)
const CAJAS_ESCALERA := Vector3(-4.42, 0.42 + 0.76, -7.95)
## Cuándo: en "Paraguas dado vuelta" (canaleta_4), después del primer coro (0:35).
const T_DIVE_EN_TEMA := 35.0
const T_DIVE_RAPIDO := 120.0  # en la prueba rápida, por reloj del set

var juego: Node
var fran: Node3D
var bastian: Node3D
var cristobal: Node3D
## El Bastián curao quedó al pie de la escalera (de ahí sale el stage dive, ver abajo).
var bastian_escalera := false
var stage_dive_hecho := false
var en_el_aire := false
## Resultado del stage dive: "" no pasó, "atajado" o "cajas".
var stage_dive := ""
var buceador: Node3D
## Para las pruebas: -1 decide la gente que hay debajo, 0 nadie lo ataja, 1 lo atajan.
var atajan_forzado := -1
var _hecho := {}


func _k() -> float:
	return juego._k


## Cómo terminó la pelea de la Noche 1 (sin dato, como si se hubieran separado).
func estado() -> int:
	return juego.pareja if juego.pareja in [0, 1, 2] else 1


func _process(_delta: float) -> void:
	if juego == null:
		return
	if juego.fase == F.TOCATA2:
		_quizas_stage_dive()
	if juego.fase != F.TOCATA:
		return
	var t: float = juego.t_fase
	match estado():
		0:
			if not _hecho.has("juntos") and t >= T_PAREJA * _k():
				_hecho["juntos"] = true
				fran = _a_la_fila("fran", "Fran", Asistente.Estilo.PUNK, true)
				bastian = _a_la_fila("bastian", "Bastián", Asistente.Estilo.EMO, false)
				juego.hud.decir("Fran", "¡Nico! ¡Llegamos! ¡Juntos!")
		1:
			if not _hecho.has("fran") and t >= T_PAREJA * _k():
				_hecho["fran"] = true
				fran = _a_la_fila("fran", "Fran", Asistente.Estilo.PUNK, true)
				cristobal = _a_la_fila("cristobal", "Cristóbal", Asistente.Estilo.NORMAL, false)
			if not _hecho.has("bastian") and _hecho.has("fran") and t >= T_BASTIAN_SOLO * _k():
				_hecho["bastian"] = true
				bastian = _a_la_fila("bastian", "Bastián", Asistente.Estilo.EMO, false)
		2:
			if not _hecho.has("curao") and t >= T_PAREJA * _k():
				_hecho["curao"] = true
				bastian = _a_la_fila("bastian", "Bastián", Asistente.Estilo.EMO, false)
				bastian.velocidad = 0.85
				juego.hud.decir("Bastián", "(curao) ¡Nicooo! ¡Hermanooo! ¡Ábreme, que llueve pa adentro!")


func _a_la_fila(ficha: String, nombre: String, estilo: int, mujer: bool) -> Node3D:
	var a := Asistente.new()
	a.ficha = ficha
	a.estilo = estilo
	a.nombre = nombre
	a.mujer = mujer
	a.paciencia = 9999.0
	a.position = juego.LLEGADA
	a.set_meta("n2", true)
	a.set_meta("pareja", true)
	juego.main.add_child(a)
	a.interactuable.texto = "Cobrar entrada ($1.000)"
	a.interactuable.usado.connect(juego._usar_persona.bind(a))
	juego.fila.append(a)
	juego._reordenar_fila()
	return a


## Lo que dicen al pagar (noche2.gd _cobrar, en vez de la frase de la fila).
func al_cobrar(a: Node3D) -> void:
	var hud: Node = juego.hud
	match a.nombre:
		"Fran":
			if estado() == 0:
				hud.decir("Fran", "Toma, Nico. La luca. Hoy invita el Basti, pero la plata es mía.")
			else:
				hud.decir("Fran", "Hola, Nico. Vengo con alguien. ...No, no es el Bastián.")
		"Cristóbal":
			hud.decir("Cristóbal", "Buenas noches. ¿Me da boleta? ...Ya, no importa. Para el control de gastos.")
		_:
			if estado() == 2:
				hud.decir("Bastián", "(curao) Toma, Nico. La Fran se fue donde su mamá. Con la chela. ...Digo, sin mí.")
			elif estado() == 1:
				hud.decir("Bastián", "(sollozando) Hola, Nico. Vine igual. Pa demostrarle que estoy bien.")
			else:
				hud.decir("Bastián", "Hola, Nico. Gracias por lo del otro día, weón. En serio.")
	a.interactuable.texto = "Hablar con %s" % ("la Fran" if a.nombre == "Fran" else "el " + a.nombre)


## Nico les habla (noche2.gd _usar_persona).
func hablar(a: Node3D) -> void:
	if juego._en_dialogo > 0:
		return
	if a.has_meta("hablo"):
		await _otra_vez(a)
		return
	a.set_meta("hablo", true)
	match estado():
		0:
			await _juntos(a)
		1:
			if a == bastian:
				await _bastian_solo()
			else:
				await _fran_y_cristobal(a)
		_:
			await _bastian_curao()


# ---------------------------------------------------------------- 0: juntos (Nico los calmó)

func _juntos(a: Node3D) -> void:
	var j := juego
	fran.set_meta("hablo", true)
	bastian.set_meta("hablo", true)
	j._empezar_dialogo(a)
	await j._linea("Fran", "¡Nico! Estamos bien, ¿cachai? Gracias a ti. Bueno, a la tocata. Bueno, a ti.", fran)
	await j._linea("Bastián", "Nos pusimos el mismo nick en el Messenger. \"Fran y Basti x siempre\". Con estrellitas.", bastian)
	await j._linea("Fran", "Y con corazón. De pololos. No de amigos.", fran)
	var e: int = await j._elegir(["Me alegro harto. En serio.", "¿Y el flog de la Cata?", "Ya, a bailar, que pa eso vinieron."])
	juego.pareja_n2 = e
	match e:
		0:
			await j._linea("Bastián", "Te vamos a invitar al matri, Nico. En el 2015, más o menos.", bastian)
			await j._linea("Fran", "Toma. La chela de hoy la pagamos nosotros. Por la del otro día.", fran)
			j.plata += j.PRECIO_CHELA
			j.recaudado_chelas += j.PRECIO_CHELA
			j.hud.aviso("+$1.000 (la Fran y el Bastián)")
		1:
			await j._linea("Fran", "...¿Qué pasa con el flog de la Cata, Bastián?", fran)
			await j._linea("Bastián", "¡NADA! ¡Nico, weón! ¡¿Por qué hací eso?!", bastian)
			await j._linea("Fran", "Era broma, tonto. ...¿Era broma, Nico?", fran)
			for p in [fran, bastian]:
				p.enojada = true
			get_tree().create_timer(4.0 * maxf(_k(), 0.3)).timeout.connect(_desenojar)
		_:
			await j._linea("Bastián", "¡A bailar en siete! ...¿Cómo se baila en siete, Fran?", bastian)
			await j._linea("Fran", "Con los ojos cerrados, Basti. Como todo.", fran)
	j._terminar_dialogo()


func _desenojar() -> void:
	for p in [fran, bastian]:
		if p and is_instance_valid(p):
			p.enojada = false
	if fran and is_instance_valid(fran):
		juego.hud.decir("Fran", "...Ya, ya. Te perdono. Pero me firmai el flog a mí. Con DOS corazones.")


# ---------------------------------------------------------------- 1: separados (razón a la Fran)

func _fran_y_cristobal(a: Node3D) -> void:
	var j := juego
	j._empezar_dialogo(a)
	if a == cristobal:
		await j._linea("Cristóbal", "Mucho gusto. Cristóbal. Estudio contabilidad. Traje paraguas para los dos. Y uno de repuesto.", cristobal)
		await j._linea("Cristóbal", "La Fran dice que tú le diste la razón con el otro. Gracias, supongo.", cristobal)
		j._terminar_dialogo()
		a.remove_meta("hablo")  # la conversación de verdad es con la Fran
		return
	cristobal.set_meta("hablo", true)
	await j._linea("Fran", "Hola, Nico. Él es el Cristóbal. Estudia contabilidad. Es muy estable.", fran)
	await j._linea("Cristóbal", "Buenas. Lindo living. ¿Es propio o arrendado?", cristobal)
	var e: int = await j._elegir(["Mucho gusto, Cristóbal.", "¿Y el Bastián, Fran?", "¿Contabilidad? ¿En una tocata?"])
	match e:
		0:
			await j._linea("Cristóbal", "Igualmente. Si necesitai ayuda con las cuentas de la tocata, avísame. Sin cobrar.", cristobal)
		1:
			await j._linea("Fran", "No sé. Ni me importa. ...¿Viene? ¿Te dijo si venía?", fran)
		_:
			await j._linea("Cristóbal", "Alguien tiene que llevar las cuentas, po. ¿Cuánto llevai recaudado? ¿Con o sin IVA?", cristobal)
			await j._linea("Fran", "...Es tierno. Te juro que es tierno.", fran)
	j._terminar_dialogo()


func _bastian_solo() -> void:
	var j := juego
	j._empezar_dialogo(bastian)
	await j._linea("Bastián", "(sollozando) ¿Ese es el nuevo? ¿El del paraguas? ...Tiene un paraguas de repuesto, weón.", bastian)
	await j._linea("Bastián", "(sollozando) Yo nunca he tenido un paraguas de repuesto. Ni uno normal.", bastian)
	var con_chela: bool = j.jugador.cargado != null and j._carga_tipo == "lata"
	var opciones := ["Hay más peces en el mar, Bastián.", "Anda a hablarle. Ahora."]
	opciones.append("(Pasarle la chela)" if con_chela else "(Mejor no meterse)")
	var e: int = await j._elegir(opciones)
	juego.pareja_n2 = e
	match e:
		0:
			await j._linea("Bastián", "Yo no quiero peces, Nico. Quiero a la Fran. ...Y un completo.", bastian)
			j._terminar_dialogo()
		1:
			await j._linea("Bastián", "...Ya. Ya. Si me muero, ponle un tema de Tronic a mi flog.", bastian)
			j._terminar_dialogo()
			_a_conversar()
		_:
			if con_chela:
				var v: Node3D = j.jugador.soltar(j.main, bastian.global_position)
				v.queue_free()
				j._carga_tipo = ""
				j.sonido.efecto("lata_abre", bastian.global_position + Vector3(0, 1.2, 0), -2.0, 1.0, 2.0)
				bastian.con_chela = true
				await j._linea("Bastián", "Gracias. ...Está tibia. Como mi corazón.", bastian)
			else:
				await j._linea("Bastián", "...Igual gracias por preguntar, Nico. Eres el único.", bastian)
			j._terminar_dialogo()


## El Bastián va donde la Fran y salen a conversar bajo el alero. El Cristóbal les presta el
## paraguas de repuesto.
func _a_conversar() -> void:
	var j := juego
	if fran == null or not is_instance_valid(fran):
		return
	bastian.ir_a([fran.global_position + Vector3(0.5, 0, -0.3)])
	await bastian.llego
	if not is_instance_valid(fran) or j.fase >= F.RECUERDO:
		return
	j.hud.decir("Bastián", "Fran... ¿hablamos? Cinco minutos.")
	j.hud.decir("Fran", "...Cinco. Afuera, bajo el alero.")
	if cristobal and is_instance_valid(cristobal):
		j.hud.decir("Cristóbal", "Lleven el paraguas de repuesto. Para eso es.")
	var k := 0
	for p in [fran, bastian]:
		p.mirar_a = null
		p.ir_a([j.PUERTA_ADENTRO, j.PUERTA_AFUERA, ALERO[k]])
		p.llego.connect(_bajo_el_alero.bind(p, k), CONNECT_ONE_SHOT)
		k += 1


func _bajo_el_alero(p: Node3D, k: int) -> void:
	if not is_instance_valid(p):
		return
	var otro: Vector3 = ALERO[1 - k]
	p.mirar_hacia(otro + Vector3(0, p.global_position.y, 0))
	p.mirar_a = otro + Vector3(0, 1.5, 0)


# ---------------------------------------------------------------- 2: el Bastián curao (la chela)

func _bastian_curao() -> void:
	var j := juego
	j._empezar_dialogo(bastian)
	await j._linea("Bastián", "(curao) Nico. Nico. ¿Sabíai que la chela que nos pasaste fue la primera de muchas?", bastian)
	await j._linea("Bastián", "(curao) La Fran se aburrió a la cuarta. Yo seguí solo. Por los dos. Por el amor.", bastian)
	var e: int = await j._elegir(["Toma agua, Bastián. Del refri.", "Siéntate un rato en la escalera.", "Te pido un taxi. ($2.000)"])
	juego.pareja_n2 = e
	match e:
		0:
			await j._linea("Bastián", "(curao) El agua es la chela de los pobres, Nico. ...Ya. Tráeme. Con hielo.", bastian)
			bastian.con_chela = false
			bastian.velocidad = 1.1
			j._terminar_dialogo()
		1:
			await j._linea("Bastián", "(curao) La escalera. Sí. Desde arriba se ve todo, Nico. Todo.", bastian)
			j._terminar_dialogo()
			bastian_escalera = true
			bastian.mirar_a = null
			bastian.ir_a([Vector3(-4.25, 0.42, -9.3), PIE_ESCALERA])
			bastian.mirar_a = Vector3(-2.8, 1.4, -6.5)
			bastian.pose = 2
		_:
			if j.plata >= 2000:
				j.plata -= 2000
				await j._linea("Bastián", "(curao) Un taxi... como los ricos. Te quiero, Nico. Te quiero harto.", bastian)
			else:
				await j._linea("Bastián", "(curao) No tení plata, Nico. Yo tampoco. Somos iguales. ...Me voy a pata.", bastian)
			j._terminar_dialogo()
			_se_va(bastian)


func _se_va(a: Node3D) -> void:
	var j := juego
	j.adentro.erase(a)
	j.pedidos.erase(a)
	a.interactuable.activo = false
	a.ir_a([j.PUERTA_ADENTRO, j.PUERTA_AFUERA, j.LLEGADA + Vector3(6, 0, 0)])
	a.llego.connect(a.queue_free, CONNECT_ONE_SHOT)


# ---------------------------------------------------------------- el stage dive desde la escalera

func _quizas_stage_dive() -> void:
	var j := juego
	if stage_dive_hecho or j.apagon or not j.luz or not j.banda.sonando or j._en_dialogo > 0 or j._canaleta_estado != 5:
		return
	var toca := false
	if j.rapido:
		toca = j.t_fase >= T_DIVE_RAPIDO * _k()
	else:
		toca = (j.banda.tema_actual() == "canaleta_4" and j.banda.posicion() >= T_DIVE_EN_TEMA) \
			or j._t_set_sonando >= 199.5 + T_DIVE_EN_TEMA
	if not toca:
		return
	var a := _elegir_buceador()
	if a == null:
		return
	stage_dive_hecho = true
	_stage_dive(a)


## El Bastián si quedó curao al pie de la escalera; si no, alguien del living que esté quieto.
func _elegir_buceador() -> Node3D:
	if bastian_escalera and bastian and is_instance_valid(bastian) and bastian in juego.adentro:
		return bastian
	var candidatos: Array = []
	for a in juego.adentro:
		if not is_instance_valid(a) or a.caminando() or a in juego.pedidos or a.has_meta("pareja") or a.especial:
			continue
		if a == juego._kevin or a == juego._cata or a == juego._vale2 or a.has_meta("jauria"):
			continue
		var p: Vector3 = a.global_position
		if p.x < 0.5 and p.z < -6.8 and p.z > -9.0 and p.y < 1.0:
			candidatos.append(a)
	if candidatos.is_empty():
		return null
	return candidatos[randi() % candidatos.size()]


func _nombre_buceador(a: Node3D) -> String:
	return "Bastián" if a == bastian else "Cabro"


func _stage_dive(a: Node3D) -> void:
	var j := juego
	buceador = a
	var k := maxf(_k(), 0.8)  # en la prueba rápida igual se ve
	var antes: Vector3 = a.position
	var mirar_antes = a.mirar_a
	a.bailando = false
	a.mirar_a = null
	a.set_meta("buceando", true)
	if a == bastian:
		j.hud.decir("Público", "¡Uuuh! ¡El curao se está subiendo a la escalera, weón!")
	else:
		j.hud.decir("Público", "¡Uuuh! ¡Se subió a la escalera el weón! ¡Se va a tirar!")
	# Sube peldaño por peldaño (asistente.gd camina plano y sube al llegar a cada punto).
	var ruta: Array = []
	if a.position.distance_to(PIE_ESCALERA) > 0.3:
		ruta.append(Vector3(-4.25, PIE_ESCALERA.y, -9.3))
		ruta.append(PIE_ESCALERA)
	for i in range(1, PELDANO_SALTO + 1):
		ruta.append(Vector3(ESC_X, PIE_ESCALERA.y + i * ESC_ALTO, ESC_Z0 + i * ESC_HUELLA + ESC_HUELLA * 0.5))
	a.velocidad = 1.5
	a.ir_a(ruta)
	await a.llego
	if not is_instance_valid(a) or j.fase != F.TOCATA2 or j.apagon:
		_terminar_dive(a, antes, mirar_antes)
		return
	a.rotation.y = PI * 0.5  # mira al living (+x)
	a.hablando = true
	if a == bastian:
		j.hud.decir("Bastián", "(curao) ¡¡FRAAAN!! ¡¡ESTO ES POR TIIIII!!")
	else:
		j.hud.decir("Cabro", "¡¡ATÁJENMEEEE!!")
	await get_tree().create_timer(1.1 * k).timeout
	if not is_instance_valid(a):
		return
	a.hablando = false
	# ¿Hay gente debajo? Con dos o más cerca del aterrizaje, lo atajan.
	var debajo := 0
	for p in j.adentro:
		if is_instance_valid(p) and p != a and Vector2(p.global_position.x - ATERRIZAJE.x, p.global_position.z - ATERRIZAJE.z).length() < 1.3:
			debajo += 1
	var atajan := debajo >= 2 if atajan_forzado < 0 else atajan_forzado == 1
	# Cámara lenta: Nico lo sigue con la mirada si está en el living, y la banda se arrastra un poco.
	var mira: bool = _nico_en_living()
	if mira:
		j.jugador.bloqueado = true
	j.banda.velocidad = 0.88
	var c0: Vector3 = a.global_position + Vector3(0, 0.9, 0)
	var c1: Vector3 = (ATERRIZAJE + Vector3(0, 1.5, 0)) if atajan else (CAJAS_ESCALERA + Vector3(0, 0.14, 0))
	var giro_fin := PI if atajan else TAU  # de espaldas en andas, o de guata en las cajas
	var dur := 2.6 * k
	var t := 0.0
	en_el_aire = true
	while t < 1.0 and is_instance_valid(a):
		t = minf(t + get_process_delta_time() / dur, 1.0)
		var s := t - sin(TAU * t) / TAU * 0.75  # lento arriba: el momento dramático dura
		var centro := c0.lerp(c1, s) + Vector3(0, sin(s * PI) * (0.35 if atajan else 0.2), 0)
		var b := Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5 * minf(1.0, s * 2.5)) * Basis(Vector3.UP, giro_fin * s)
		a.global_transform = Transform3D(b, centro - b.y * 0.85 * a.altura)
		if mira:
			_seguir_con_la_mirada(centro, get_process_delta_time())
		await get_tree().process_frame
	en_el_aire = false
	j.banda.velocidad = 1.0
	if mira and j._en_dialogo == 0 and j.fase == F.TOCATA2:
		j.jugador.bloqueado = false
	if not is_instance_valid(a):
		return
	var son: Node = j.sonido
	if atajan:
		stage_dive = "atajado"
		j.hud.decir("Público", "¡¡EEEEEEEH!! ¡¡LO ATAJAMOS!!")
		# En andas un par de metros hacia la puerta, y abajo.
		var b2: Basis = a.global_transform.basis
		var t2 := 0.0
		var dur2 := 2.2 * k
		while t2 < 1.0 and is_instance_valid(a):
			t2 = minf(t2 + get_process_delta_time() / dur2, 1.0)
			var centro2 := c1.lerp(c1 + Vector3(0.5, 0, -0.8), t2) + Vector3(0, sin(t2 * TAU * 2.0) * 0.05, 0)
			a.global_transform = Transform3D(b2, centro2 - b2.y * 0.85 * a.altura)
			await get_tree().process_frame
		if a == bastian:
			j.hud.decir("Bastián", "(curao) ¡Me atajaron! ¡La gente me quiere, Nico! ...Dile a la Fran.")
		else:
			j.hud.decir("Cabro", "¡Me atajaron, weón! ¡Me atajaron! ¡Esto en el patio no pasaba!")
	else:
		stage_dive = "cajas"
		if son:
			son.efecto("golpe_seco", CAJAS_ESCALERA + Vector3(0, 0.3, 0), 0.0, 0.8, 8.0)
			son.efecto("bolsa_basura", CAJAS_ESCALERA + Vector3(0, 0.3, 0), -4.0, 0.6, 8.0)
		j.hud.decir("", "Nadie lo atajó. Cae de guata en las cajas de la mudanza.")
		j.hud.decir("Público", "¡Uuuuuuh! ¡Las cajas de la abuela, weón!")
		if a == bastian:
			j.hud.decir("Bastián", "(desde las cajas) ...Estoy bien. Se me pasó la curadera. Huele a naftalina.")
		else:
			j.hud.decir("Cabro", "(desde las cajas) ...Estoy bien, weón. Dice \"ROPA ABUELA\". Huele a naftalina.")
		await get_tree().create_timer(2.5 * k).timeout
	_terminar_dive(a, antes, mirar_antes)


## Lo pone de pie y lo devuelve a su lugar.
func _terminar_dive(a: Node3D, antes: Vector3, mirar_antes) -> void:
	en_el_aire = false
	juego.banda.velocidad = 1.0
	if not is_instance_valid(a):
		return
	a.remove_meta("buceando")
	var piso: Vector3 = a.global_position
	piso.y = 0.42
	if piso.x < -4.65:
		piso = Vector3(-4.2, 0.42, -9.2)  # al lado de las cajas, no dentro de la escalera
	a.global_transform = Transform3D(Basis(Vector3.UP, PI), piso)
	a.velocidad = 1.3
	if a == bastian:
		bastian_escalera = false
		a.pose = -1
	a.mirar_a = mirar_antes
	a.ir_a([antes if a != bastian else Vector3(-1.05, 0.42, -8.75)])


func _nico_en_living() -> bool:
	var p: Vector3 = juego.jugador.global_position
	return p.x > -5.7 and p.x < 1.0 and p.z > -10.0 and p.z < -5.0 and p.y < 2.8


## Mientras vuela, la cabeza de Nico lo sigue (como el vuelo del Kevin, absurdos.gd).
func _seguir_con_la_mirada(p: Vector3, dt: float) -> void:
	var jg: Node3D = juego.jugador
	var d := p - (jg.global_position + Vector3(0, 1.6, 0))
	var f := clampf(dt * 6.0, 0.0, 1.0)
	jg.rotation.y = lerp_angle(jg.rotation.y, atan2(-d.x, -d.z), f)
	var cab: Node3D = jg.get_node_or_null("Cabeza")
	if cab:
		cab.rotation.x = lerpf(cab.rotation.x, clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.2, 1.2), f)


# ---------------------------------------------------------------- después

func _otra_vez(a: Node3D) -> void:
	var j := juego
	j._empezar_dialogo(a)
	match a.nombre:
		"Fran":
			if estado() == 0:
				await j._linea("Fran", ["Si el Basti se pone a llorar con la banda, no es pena. Es que es sensible.",
					"Le dije a la Cata que me firmara el flog a mí. Pa equilibrar."][randi() % 2], a)
			else:
				await j._linea("Fran", ["El Cristóbal baila como si estuviera sacando la cuenta. Es tierno.",
					"¿El Bastián está bien? ...No le digai que pregunté."][randi() % 2], a)
		"Cristóbal":
			await j._linea("Cristóbal", ["¿Esto es math rock? Yo escucho más que nada a Cristián Castro.",
				"Llevai como veinte lucas en entradas. Sin contar las chelas. Te lo anoto, si querí."][randi() % 2], a)
		_:
			if estado() == 2:
				await j._linea("Bastián", ["(curao) ...¿Esa es la Fran? No. Es una lámpara. Una lámpara linda.",
					"(curao) Nico. Te quiero harto. ¿Te lo había dicho? Te quiero harto."][randi() % 2], a)
			elif estado() == 1:
				await j._linea("Bastián", ["(sollozando) Voy a poner una de Tronic en mi nick. Una triste.",
					"Si la Fran me mira, avísame. No mires. Avísame igual."][randi() % 2], a)
			else:
				await j._linea("Bastián", ["La Fran me prestó su delineador. ¿Se nota?",
					"Ahora en el Messenger me tiene en \"Disponible\". Siempre."][randi() % 2], a)
	j._terminar_dialogo()
