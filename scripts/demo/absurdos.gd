extends Node
## Las cosas ridículas de la noche. El terror va a fuego lento; esto lo corta de vez en cuando.
## - El Colado (primer set, obligatorio): no quiere pagar, arranca, lo atropella un auto y se lo
##   lleva la ambulancia.
##   El jugador lo tiene que atender sí o sí (es el primero de la fila) y la cámara se gira a
##   mirarlo justo antes del choque, para que nadie se lo pierda.
## - Cada tanto, un absurdo al azar: un stage dive que nadie ataja, el pogo que bota la mesa,
##   zapatillas lanzadas al cable, el curao cantando, el perro que se roba una sopaipilla.
## La crea juego.gd (absurdos.juego = self).

const Asistente := preload("res://scripts/demo/asistente.gd")

## Copia de juego.Fase (mismo orden).
enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }

var juego: Node
var colado: Node3D
var colado_hecho := false
var colado_volvio := false
var _hechos := {}
var _prox := 120.0


## Lo más alto que llegó el Kevin volando (lo revisa tools/prueba.gd).
var altura_vuelo := 0.0


func _k() -> float:
	return juego._k


func _process(delta: float) -> void:
	if juego == null or juego._en_dialogo > 0:
		return
	var f: int = juego.fase
	# El colado llega a los ~3 minutos del primer set (antes de la Rata).
	if f == F.TOCATA and colado == null and not colado_hecho and juego.t_fase > 190.0 * _k() and juego.fila.size() < juego.FILA.size():
		_llega_colado()
	if f == F.ENTRETIEMPO and colado_hecho and not colado_volvio and juego.t_fase > 60.0 * _k():
		colado_volvio = true
		_vuelve_colado()
	# Absurdos al azar.
	if f in [F.TARDE, F.TOCATA, F.ENTRETIEMPO, F.TOCATA2]:
		_prox -= delta
		if _prox <= 0.0:
			_prox = randf_range(150.0, 240.0) * _k()
			_absurdo_al_azar()


# ================================================================ el colado

func _llega_colado() -> void:
	var a := Asistente.new()
	a.estilo = Asistente.Estilo.POLERON
	a.nombre = "Kevin"
	a.ficha = "kevin"
	a.mujer = false
	a.color_ropa = Color(0.85, 0.85, 0.82)  # polerón blanco, gorro jockey
	a.altura = 0.98
	a.paciencia = 9999.0
	a.especial = false
	a.position = juego.LLEGADA
	a.set_meta("colado", true)
	juego.main.add_child(a)
	a.interactuable.texto = "Cobrarle al del polerón blanco"
	a.interactuable.usado.connect(_on_colado.bind(a))
	a.marca(true)
	colado = a
	# Se mete primero en la fila (se colea, obvio).
	juego.fila.push_front(a)
	juego._reordenar_fila()
	juego.hud.decir("Público", "¡Oye weón, no te colís! ¡Hay fila!")
	juego.hud.decir("Kevin", "¡Nicoooo! ¡Weón! ¡Ven pa acá!")


func _on_colado(a: Node3D) -> void:
	if colado_hecho or juego._en_dialogo > 0:
		return
	colado_hecho = true
	a.marca(false)
	a.interactuable.activo = false
	juego.fila.erase(a)
	juego._empezar_dialogo(a)
	await juego._linea("Kevin", "¡Nico, weón! ¿Te acordai de mí? Kevin. Del cumpleaños de la prima del Feña.", a)
	await juego._linea("Nico", "...No.")
	await juego._linea("Kevin", "Ya, filo. Oye, yo vengo con la banda, po. Soy el que les carga los cables.", a)
	var e: int = await juego._elegir(["Una luca, como todos.", "¿Cómo se llama el baterista?", "Ya, pasa. Pero no le digai a nadie."])
	match e:
		0:
			await juego._linea("Kevin", "¿Una luca? ¿UNA LUCA? Si los Cables suenan como lavadora, conchetumare.", a)
			await juego._linea("Kevin", "Mira, te pago con esto. Una sopaipilla. Con pebre, weón.", a)
			await juego._linea("Nico", "Kevin.")
		1:
			await juego._linea("Kevin", "El baterista, po. Obvio. Se llama... el Bate. Le decimos el Bate.", a)
			await juego._linea("Nico", "Es mina, weón. Se llama Jota.")
			await juego._linea("Kevin", "...Era talla, po.", a)
		2:
			await juego._linea("Kevin", "¡Sabía! ¡Erís la raja, weón! ...Oye, ¿y me pasai una chela también?", a)
			await juego._linea("Nico", "No.")
			await juego._linea("Kevin", "¿Y media?", a)
	await juego._linea("Kevin", "Oye weón... ¿ese de allá es un paco?", a)
	await juego._linea("Nico", "¿Qué? ¿Dónde, weón?")
	juego._terminar_dialogo()
	juego._reordenar_fila()
	_arranca(a)


func _arranca(a: Node3D) -> void:
	juego.hud.decir("Kevin", "¡¡CHAAAAAO, POLLO!!")
	juego.hud.aviso("¡Se arrancó! ¡Atrápalo!", 3.0)
	a.velocidad = 4.2
	a.ir_a([Vector3(5.6, 0, -12.6), Vector3(7.0, 0, -13.4)])
	a.llego.connect(_en_la_calle.bind(a), CONNECT_ONE_SHOT)


func _en_la_calle(a: Node3D) -> void:
	# Se da vuelta a burlarse en medio del pasaje. Grave error.
	a.mirar_hacia(juego.jugador.global_position)
	a.hablando = true
	juego.hud.decir("Kevin", "¡Nunca me vai a pillar, Ni...")
	# Un auto, a toda velocidad desde el poniente.
	var m := _auto_que_viene(a.global_position.x - 34.0)
	# Que el jugador lo vea sí o sí: Nico sale a la vereda y mira hacia el Kevin.
	_a_la_vereda(a)
	var choque_x := a.global_position.x - 2.3
	var son: Node = juego.get("sonido")
	if son:
		son.efecto("auto_pasa", m.global_position + Vector3(6, 0.8, 0), 2.0, 1.1, 10.0)
		son.efecto("bocina_micro", m.global_position + Vector3(4, 1.0, 0), 2.0, 1.35, 10.0)
		get_tree().create_timer(0.9 * maxf(_k(), 0.2)).timeout.connect(
			func(): son.efecto("frenazo", Vector3(choque_x, 0.5, -13.4), 2.0, 1.0, 10.0))
	var tw := create_tween()
	tw.tween_property(m, "position:x", choque_x, 1.6 * maxf(_k(), 0.2))
	await tw.finished
	juego.hud.limpiar_subtitulos()
	if son:
		son.efecto("golpe_seco", a.global_position + Vector3(0, 1, 0), 4.0, 1.0, 8.0)
	juego.hud.destello()
	var tw2 := create_tween()
	tw2.tween_property(m, "position:x", choque_x + 2.5, 0.6 * maxf(_k(), 0.2)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await _vuela(a)
	# El auto se va recién cuando se llevaron al Kevin.
	var tw3 := create_tween()
	tw3.tween_property(m, "position:x", m.position.x + 120.0, 7.0 * maxf(_k(), 0.2)).set_ease(Tween.EASE_IN)
	tw3.tween_callback(m.queue_free)


## Un auto del barrio (el mismo constructor que los estacionados), sin colisión.
func _auto_que_viene(x: float) -> Node3D:
	var cont := Node3D.new()
	cont.name = "Auto_Kevin"
	cont.position = Vector3(x, 0, -13.4)
	juego.main.add_child(cont)
	var barrio: Node = juego.main.get_node_or_null("Barrio")
	if barrio and barrio.has_method("_auto"):
		barrio.call("_auto", cont, Vector3.ZERO, PI * 0.5, false)
		for n in cont.find_children("*", "CollisionObject3D", true, false):
			(n as CollisionObject3D).collision_layer = 0
			(n as CollisionObject3D).collision_mask = 0
	return cont


## El Kevin sale volando unos pocos metros, dando vueltas en el aire en cámara lenta (lo más
## dramático posible), cae en la calle y llega una ambulancia a buscarlo.
func _vuela(a: Node3D) -> void:
	a.hablando = false
	var k := maxf(_k(), 0.2)
	var inicio: Vector3 = a.global_position
	var fin := Vector3(inicio.x + 6.5, 0.0, -14.3)
	var giro_ini: Vector3 = a.rotation
	juego.hud.decir("Kevin", "¡¡AAAAAAAAAAAAAAAAAAAAAH!!", 2.5)
	var dur := 2.8 * k
	var t := 0.0
	while t < 1.0 and is_instance_valid(a):
		t = minf(t + get_process_delta_time() / dur, 1.0)
		# Más lento arriba: el momento dramático dura.
		var s := t - sin(TAU * t) / TAU * 0.75
		a.global_position = inicio.lerp(fin, s) + Vector3(0, sin(s * PI) * 3.6, 0)
		a.rotation = giro_ini + Vector3(TAU * 3.0, TAU * 1.25, TAU * 0.5) * s
		altura_vuelo = maxf(altura_vuelo, a.global_position.y)
		_seguir_con_la_mirada(a.global_position + Vector3(0, 0.8, 0), get_process_delta_time())
		await get_tree().process_frame
	_soltar_jugador()
	if not is_instance_valid(a):
		return
	# Cae de guata en el pavimento.
	a.global_position = fin + Vector3(0, 0.12, 0)
	a.rotation = Vector3(PI * 0.5, randf() * TAU, 0)
	var son: Node = juego.get("sonido")
	if son:
		son.efecto("golpe_seco", fin + Vector3(0, 0.3, 0), 3.0, 0.8, 8.0)
	await get_tree().create_timer(1.0 * k).timeout
	juego.hud.limpiar_subtitulos()
	juego.hud.decir("Conductor", "¡¿QUÉ TE PASA, CULIAO?! ¡¿NO VEÍ QUE VENÍA EL AUTO?!", 2.5)
	juego.hud.decir("Kevin", "(desde el suelo) ...Estoy bien. ...¿Alguien vio mi gorro, weón?", 2.5)
	await _ambulancia(a, fin, k)
	juego.hud.decir("Público", "¡JAJAJAJA! ¡Se lo llevó la ambulancia, weón!")


## La ambulancia llega por el pasaje con la sirena, dos paramédicos suben al Kevin y se van.
func _ambulancia(a: Node3D, donde: Vector3, k: float) -> void:
	var amb := _hacer_ambulancia()
	juego.main.add_child(amb)
	var carril := -15.4
	amb.position = Vector3(donde.x + 70.0, 0, carril)
	amb.rotation.y = PI  # viene del oriente, avanza hacia -x
	var son: Node = juego.get("sonido")
	var sirena: Node = null
	if son:
		sirena = son.loop_en("sirena_carabineros", amb, 2.0, 12.0)
		if sirena:
			sirena.pitch_scale = 1.12
	var parada := donde.x + 1.5
	var tw := create_tween()
	tw.tween_property(amb, "position:x", parada, 4.0 * k).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	if sirena and is_instance_valid(sirena):
		sirena.volume_db = -10.0
	# Bajan dos paramédicos.
	var paramedicos: Array = []
	for i in 2:
		var p := Asistente.new()
		p.estilo = Asistente.Estilo.NORMAL
		p.nombre = "Paramédico"
		p.mujer = i == 1
		p.ficha = "paramedica" if i == 1 else "paramedico"
		p.color_ropa = Color(0.9, 0.45, 0.12)  # traje naranjo
		p.sin_interaccion = true
		p.mirar_jugador = false
		p.velocidad = 2.0
		p.position = Vector3(parada - 0.6 + i * 1.2, 0, carril + 1.3)
		juego.main.add_child(p)
		p.ir_a([donde + Vector3(-0.5 + i * 1.0, 0, -0.5)])
		paramedicos.append(p)
	await paramedicos[0].llego
	juego.hud.limpiar_subtitulos()
	juego.hud.decir("Paramédico", "A ver, campeón. ¿Cuántos dedos ve?", 2.0)
	juego.hud.decir("Kevin", "...¿Siete?", 1.2)
	juego.hud.decir("Paramédica", "Pa dentro no más.", 1.2)
	await get_tree().create_timer(2.6 * k).timeout
	# Lo suben (a la camilla imaginaria) y vuelven a la ambulancia.
	a.visible = false
	for p in paramedicos:
		if is_instance_valid(p):
			p.ir_a([Vector3(parada, 0, carril + 1.0)])
	await paramedicos[1].llego
	for p in paramedicos:
		if is_instance_valid(p):
			p.queue_free()
	if sirena and is_instance_valid(sirena):
		sirena.volume_db = 2.0
	juego.hud.limpiar_subtitulos()
	juego.hud.decir("Kevin", "(desde la ambulancia) ¡¡NICOOO, GUÁRDAME UNA CHELAAA!!", 2.5)
	var tw2 := create_tween()
	tw2.tween_property(amb, "position:x", parada - 120.0, 7.0 * k).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw2.tween_callback(amb.queue_free)
	await get_tree().create_timer(2.5 * k).timeout


## Furgón blanco de ambulancia con franja naranja, letrero y balizas que parpadean
## (solo emisión, sin luces de verdad: no agrega parpadeo al piso).
func _hacer_ambulancia() -> Node3D:
	var r := Node3D.new()
	r.name = "Ambulancia"
	var blanco := _m(Color(0.92, 0.92, 0.9))
	_bloque(r, Vector3(0, 1.25, 0), Vector3(5.0, 2.1, 2.1), blanco)
	_bloque(r, Vector3(0, 0.95, 1.06), Vector3(5.0, 0.22, 0.02), _m(Color(0.95, 0.45, 0.1)))
	_bloque(r, Vector3(0, 0.95, -1.06), Vector3(5.0, 0.22, 0.02), _m(Color(0.95, 0.45, 0.1)))
	_bloque(r, Vector3(2.05, 1.65, 0), Vector3(0.9, 0.7, 1.9), _m(Color(0.15, 0.2, 0.25)))  # parabrisas
	for x in [-1.7, 1.7]:
		for z in [-1.0, 1.0]:
			_bloque(r, Vector3(x, 0.35, z), Vector3(0.7, 0.7, 0.25), _m(Color(0.05, 0.05, 0.05)))
	for z in [-1.07, 1.07]:
		var l := Label3D.new()
		l.text = "AMBULANCIA"
		l.font_size = 64
		l.pixel_size = 0.006
		l.modulate = Color(0.9, 0.3, 0.1)
		l.shaded = true
		l.position = Vector3(-0.3, 1.55, z)
		l.rotation.y = 0.0 if z > 0.0 else PI
		r.add_child(l)
	var roja := _m(Color(1, 0.1, 0.1), 3.0)
	var azul := _m(Color(0.2, 0.4, 1.0), 3.0)
	var b1 := _bloque(r, Vector3(1.6, 2.4, -0.5), Vector3(0.3, 0.15, 0.5), roja)
	var b2 := _bloque(r, Vector3(1.6, 2.4, 0.5), Vector3(0.3, 0.15, 0.5), azul)
	var tw := r.create_tween().set_loops()
	tw.tween_callback(func(): b1.visible = true; b2.visible = false)
	tw.tween_interval(0.25)
	tw.tween_callback(func(): b1.visible = false; b2.visible = true)
	tw.tween_interval(0.25)
	return r


func _m(c: Color, emision := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if emision > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emision
	return m


func _bloque(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)
	return mi


func _vuelve_colado() -> void:
	# Vuelve en el entretiempo, con un parche en la frente y cojeando, a pagar.
	if not is_instance_valid(colado):
		return
	var a := colado
	a.visible = true
	a.rotation = Vector3.ZERO
	a.global_position = juego.LLEGADA
	a.velocidad = 0.7
	a.interactuable.activo = false
	var parche := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.1, 0.05, 0.02)
	parche.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.93, 0.85)
	parche.material_override = m
	var cabeza: Node3D = a.get("_cabeza")
	if cabeza:
		cabeza.add_child(parche)
		parche.position = Vector3(0.03, 0.17, 0.085)
	a.ir_a([juego.FILA[0]])
	await a.llego
	juego._empezar_dialogo(a)
	await juego._linea("Kevin", "Toma. Tu luca. Y una sopaipilla, pa las disculpas po.", a)
	await juego._linea("Kevin", "La ambulancia me llevó al consultorio. Me pusieron un parche y me cobraron el bono igual, los culiaos.", a)
	await juego._linea("Nico", "...Pasa, Kevin.")
	juego._terminar_dialogo()
	juego.plata += juego.PRECIO
	juego.recaudado_entradas += juego.PRECIO
	var ruta: Array = juego.PASILLO.duplicate()
	ruta.append(Vector3(-3.4, 0, 8.6))
	a.ir_a(ruta)
	a.mirar_a = juego.MIRAR_ESCENARIO
	a.interactuable.texto = "Conversar con el Kevin"
	a.interactuable.activo = true
	for c in a.interactuable.usado.get_connections():
		a.interactuable.usado.disconnect(c["callable"])
	a.interactuable.usado.connect(_charla_kevin.bind(a))


func _charla_kevin(a: Node3D) -> void:
	if juego._en_dialogo > 0:
		return
	juego._empezar_dialogo(a)
	var frases := ["Di como cinco vueltas en el aire, weón. Cinco. Vi la cordillera en cada una.",
		"El caballero del auto me dejó su número. Pal seguro, dijo. Es de una pizzería, el culiao.",
		"No le digai a mi mamá, weón. Le dije que me caí de la bici."]
	await juego._linea("Kevin", frases[randi() % frases.size()], a)
	juego._terminar_dialogo()


## Nico sale solo a la vereda (no se puede mover hasta que el Kevin cae) y lo mira.
func _a_la_vereda(a: Node3D) -> void:
	var j: Node3D = juego.jugador
	j.bloqueado = true
	# Más allá de donde va a caer, en la vereda: ve venir el auto de frente y al Kevin volar hacia él.
	var destino := Vector3(a.global_position.x + 8.5, j.global_position.y, -10.9)
	var tw := create_tween()
	tw.tween_property(j, "global_position", destino, 1.1)
	_mirar(a.global_position + Vector3(-2.0, 1.0, -0.5))


## Mientras vuela, la cabeza de Nico lo sigue.
func _seguir_con_la_mirada(p: Vector3, dt: float) -> void:
	var j: Node3D = juego.jugador
	var d := p - (j.global_position + Vector3(0, 1.6, 0))
	var yaw := atan2(-d.x, -d.z)
	var pitch := atan2(d.y, Vector2(d.x, d.z).length())
	var f := clampf(dt * 6.0, 0.0, 1.0)
	j.rotation.y = lerp_angle(j.rotation.y, yaw, f)
	var cab: Node3D = j.get_node_or_null("Cabeza")
	if cab:
		cab.rotation.x = lerpf(cab.rotation.x, clampf(pitch, -1.2, 1.2), f)


func _soltar_jugador() -> void:
	if juego._en_dialogo == 0 and juego.fase not in [F.RECUERDO, F.TERMINADO, F.INTRO]:
		juego.jugador.bloqueado = false


## Gira al jugador para que mire un punto (pequeña cinemática, ~0,4 s).
func _mirar(p: Vector3) -> void:
	var j: Node3D = juego.jugador
	var d := p - (j.global_position + Vector3(0, 1.6, 0))
	var yaw := atan2(-d.x, -d.z)
	var pitch := atan2(d.y, Vector2(d.x, d.z).length())
	var tw := create_tween().set_parallel(true)
	tw.tween_property(j, "rotation:y", j.rotation.y + wrapf(yaw - j.rotation.y, -PI, PI), 0.4)
	var cab: Node3D = j.get_node_or_null("Cabeza")
	if cab:
		tw.tween_property(cab, "rotation:x", clampf(pitch, -1.2, 1.2), 0.4)


# ================================================================ absurdos al azar

func _absurdo_al_azar() -> void:
	var opciones: Array[String] = []
	match juego.fase:
		F.TARDE:
			opciones = ["zapatillas", "curao_canta"]
		F.TOCATA, F.TOCATA2:
			opciones = ["stage_dive", "pogo_mesa", "curao_canta"]
		F.ENTRETIEMPO:
			opciones = ["curao_canta", "zapatillas"]
	opciones = opciones.filter(func(o): return not _hechos.has(o))
	if opciones.is_empty():
		return
	var o: String = opciones[randi() % opciones.size()]
	_hechos[o] = true
	match o:
		"stage_dive":
			_stage_dive()
		"pogo_mesa":
			_pogo_mesa()
		"zapatillas":
			_zapatillas()
		"curao_canta":
			juego.hud.decir("Don Enrique", "(desde la esquina) ♪ ¡Y VOLVER, VOLVEEEER! ♪")
			juego.hud.decir("Vecino", "¡CÁLLATE, ENRIQUE CULIAO!")
			juego.hud.decir("Don Enrique", "♪ ...volveeer... ♪")


## Un cabro se sube al escenario, se tira de guata... y el público se corre.
func _stage_dive() -> void:
	var candidatos: Array = juego.adentro.filter(func(x): return is_instance_valid(x) and not x.caminando() and not x in juego.pedidos)
	if candidatos.is_empty() or not juego.banda.sonando:
		_hechos.erase("stage_dive")
		return
	var a: Node3D = candidatos[randi() % candidatos.size()]
	var antes: Vector3 = a.global_position
	a.bailando = false
	juego.hud.decir("Público", "¡Uuuh! ¡Se va a tirar el weón! ¡Se va a tirar!")
	a.ir_a([juego.FRENTE_ESCENARIO])
	await a.llego
	if not is_instance_valid(a):
		return
	a.global_position = Vector3(-0.2, 0.45, 2.3)
	a.rotation.y = PI
	await juego.get_tree().create_timer(1.2 * maxf(_k(), 0.2)).timeout
	juego.hud.decir("Cabro", "¡¡ATÁJENMEEEE!!")
	var inicio: Vector3 = a.global_position
	var fin := inicio + Vector3(0, -0.45, 2.2)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(t: float):
		if is_instance_valid(a):
			a.global_position = inicio.lerp(fin, t) + Vector3(0, sin(t * PI) * 0.8, 0)
		, 0.0, 1.0, 0.7)
	tw.tween_property(a, "rotation:x", -PI * 0.5, 0.7)
	await tw.finished
	juego.hud.decir("", "Nadie lo atajó.")
	juego.hud.decir("Cabro", "(con la cara en el pasto) ...estoy bien, weón.")
	await juego.get_tree().create_timer(2.5 * maxf(_k(), 0.2)).timeout
	if is_instance_valid(a):
		a.rotation.x = 0.0
		a.ir_a([antes])


## El pogo empuja la mesa de las chelas: latas volando.
func _pogo_mesa() -> void:
	juego.hud.decir("Público", "¡POGO, POGO, POGO!")
	var base: Vector3 = juego.COOLER + Vector3(0.9, 0.85, -0.1)
	for i in 7:
		var lata := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.033
		c.bottom_radius = 0.033
		c.height = 0.12
		c.radial_segments = 6
		lata.mesh = c
		var m := StandardMaterial3D.new()
		m.albedo_color = [Color(0.75, 0.1, 0.1), Color(0.8, 0.75, 0.2), Color(0.7, 0.7, 0.72)][i % 3]
		lata.material_override = m
		juego.main.add_child(lata)
		var ini := base + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.2, 0.2))
		var fin := ini + Vector3(randf_range(-2.5, 2.5), -0.8, randf_range(-1.5, 2.5))
		var alto := randf_range(1.0, 2.2)
		var tw := create_tween().set_parallel(true)
		tw.tween_method(func(t: float):
			if is_instance_valid(lata):
				lata.global_position = ini.lerp(fin, t) + Vector3(0, sin(t * PI) * alto, 0)
			, 0.0, 1.0, randf_range(0.7, 1.1))
		tw.tween_property(lata, "rotation", Vector3(randf() * 12.0, randf() * 12.0, randf() * 12.0), 1.0)
		get_tree().create_timer(40.0).timeout.connect(lata.queue_free)
	juego.chelas = maxi(0, juego.chelas - 3)
	await juego.get_tree().create_timer(1.2).timeout
	juego.hud.decir("Nico", "¡¡LAS CHELAS, WEÓN!! ¡¿Quién chucha paga eso?!")
	juego.hud.decir("Público", "¡Salud!")


## Los cabros de la esquina tiran unas zapatillas al cable. Quedan colgando, girando.
func _zapatillas() -> void:
	var desde := Vector3(26.0, 1.5, -18.0)
	var cable := Vector3(18.0, 7.3, -18.7)
	var par := Node3D.new()
	juego.main.add_child(par)
	for i in 2:
		var z := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.11, 0.1, 0.28)
		z.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.9, 0.9, 0.88)
		z.material_override = m
		z.position = Vector3(i * 0.2 - 0.1, -0.35, 0)
		par.add_child(z)
	par.global_position = desde
	juego.hud.decir("Cabra", "¡A que no le achuntai al cable, weón!")
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(t: float):
		if is_instance_valid(par):
			par.global_position = desde.lerp(cable, t) + Vector3(0, sin(t * PI) * 3.0, 0)
		, 0.0, 1.0, 1.4)
	tw.tween_property(par, "rotation:z", TAU * 4.0, 1.4)
	await tw.finished
	juego.hud.decir("Cabro", "¡¡QUEDÓ, WEÓN!! ¡¡QUEDÓ!!")
	juego.hud.decir("Cabra", "...Oye, weón. Esas eran mis zapatillas del colegio.")
	var tw2 := create_tween().set_loops(6)
	tw2.tween_property(par, "rotation:z", 0.4, 0.5)
	tw2.tween_property(par, "rotation:z", -0.4, 0.5)
