extends Node
## Escenas de la Noche 2, con su toque de comedia (como escenas_tocata.gd y absurdos.gd en la
## Noche 1). La crea noche2.gd (escenas_n2.juego = self).
## - Vuelven la Fran y el Bastián (primer set, los Picaflores). Cómo llegan depende de cómo terminó
##   su pelea del pasillo en la Noche 1 (juego.pareja): 0 Nico los calmó → llegan juntos y
##   reconciliados; 1 le dio la razón a la Fran (o no se metió) → cada uno por su lado, ella con el
##   Cristóbal; 2 les pasó una chela → el Bastián llega solo y curao. Nico tiene tres respuestas con
##   consecuencias chicas (una luca, un taxi, una conversación bajo el alero, el Bastián en la
##   escalera). Sin dato (el atajo) es como 1.

const Asistente := preload("res://scripts/demo/asistente.gd")

## Copia de juego.Fase (mismo orden).
enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }

const T_PAREJA := 150.0         # s del primer set en que llegan a la puerta
const T_BASTIAN_SOLO := 235.0   # separados: el Bastián llega después, solo
## Bajo el alero, al poniente de la puerta (lejos de la fila y del tarro): donde conversan si se
## arreglan.
const ALERO := [Vector3(-2.75, 0, -10.75), Vector3(-2.3, 0, -10.8)]
## Al pie de la escalera del living.
const PIE_ESCALERA := Vector3(-3.25, 0.42, -9.35)

var juego: Node
var fran: Node3D
var bastian: Node3D
var cristobal: Node3D
## El Bastián curao quedó al pie de la escalera (de ahí sale el stage dive, ver abajo).
var bastian_escalera := false
var _hecho := {}


func _k() -> float:
	return juego._k


## Cómo terminó la pelea de la Noche 1 (sin dato, como si se hubieran separado).
func estado() -> int:
	return juego.pareja if juego.pareja in [0, 1, 2] else 1


func _process(_delta: float) -> void:
	if juego == null or juego.fase != F.TOCATA:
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
			bastian.ir_a([Vector3(-1.9, 0.42, -8.7), PIE_ESCALERA])
			bastian.mirar_a = Vector3(-1.5, 1.4, -7.0)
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
