extends Node
## Las cosas ridículas de la noche. El terror va a fuego lento; esto lo corta de vez en cuando.
## - El Colado (primer set, obligatorio): no quiere pagar, arranca y lo atropella la micro.
##   El jugador lo tiene que atender sí o sí (es el primero de la fila) y la cámara se gira a
##   mirarlo justo antes del choque, para que nadie se lo pierda.
## - Cada tanto, un absurdo al azar: un stage dive que nadie ataja, el pogo que bota la mesa,
##   zapatillas lanzadas al cable, el curao cantando, el perro que se roba una sopaipilla.
## La crea juego.gd (absurdos.juego = self).

const Asistente := preload("res://scripts/demo/asistente.gd")
const MICRO := preload("res://scripts/barrio/micro.gd")

## Copia de juego.Fase (mismo orden).
enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }

var juego: Node
var colado: Node3D
var colado_hecho := false
var colado_volvio := false
var _hechos := {}
var _prox := 120.0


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
	juego.hud.decir("Público", "¡Oye, no te colís! ¡Había fila!")
	juego.hud.decir("Kevin", "¡Nicoooo! ¡Hermano! ¡Ven pa acá!")


func _on_colado(a: Node3D) -> void:
	if colado_hecho or juego._en_dialogo > 0:
		return
	colado_hecho = true
	a.marca(false)
	a.interactuable.activo = false
	juego.fila.erase(a)
	juego._empezar_dialogo(a)
	await juego._linea("Kevin", "¡Nico! ¿Te acordai de mí? Kevin. Del cumpleaños de la prima del Feña.", a)
	await juego._linea("Nico", "...No.")
	await juego._linea("Kevin", "Ya, no importa. Oye, yo vengo con la banda. Soy el que les carga los cables.", a)
	var e: int = await juego._elegir(["Una luca, como todos.", "¿Cómo se llama el baterista?", "Ya, pasa. Pero no le digai a nadie."])
	match e:
		0:
			await juego._linea("Kevin", "¿Una luca? ¿UNA LUCA? Si los Cables suenan como lavadora, hermano.", a)
			await juego._linea("Kevin", "Mira, te pago con esto. Es una sopaipilla. Tiene pebre.", a)
			await juego._linea("Nico", "Kevin.")
		1:
			await juego._linea("Kevin", "El baterista. Obvio. Se llama... el Bate. Le decimos el Bate.", a)
			await juego._linea("Nico", "Es mujer. Se llama Jota.")
			await juego._linea("Kevin", "...Era una talla.", a)
		2:
			await juego._linea("Kevin", "¡Sabía! ¡Erís el mejor! ...Oye, ¿y me pasai una chela también?", a)
			await juego._linea("Nico", "No.")
			await juego._linea("Kevin", "¿Y media?", a)
	await juego._linea("Kevin", "Oye, ¿eso de allá es un paco?", a)
	await juego._linea("Nico", "¿Qué? ¿Dónde?")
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
	# La micro, a toda velocidad desde el poniente.
	var m := MICRO.new()
	m.set_physics_process(false)
	juego.main.add_child(m)
	m.visible = true
	m.position = Vector3(a.global_position.x - 34.0, 0, -13.4)
	m.rotation.y = 0.0
	# Que el jugador lo vea sí o sí: se le gira la cabeza hacia el Kevin.
	_mirar(a.global_position + Vector3(-3.0, 1.0, 0))
	var choque_x := a.global_position.x - 5.2
	var son: Node = juego.get("sonido")
	if son:
		son.loop_en("micro_motor", m, 2.0, 8.0)
		son.efecto("bocina_micro", m.global_position + Vector3(4, 1.5, 0), 4.0, 1.0, 10.0)
		get_tree().create_timer(0.9 * maxf(_k(), 0.2)).timeout.connect(
			func(): son.efecto("frenazo", Vector3(choque_x, 0.5, -13.4), 2.0, 1.0, 10.0))
	var tw := create_tween()
	tw.tween_property(m, "position:x", choque_x, 1.6 * maxf(_k(), 0.2))
	await tw.finished
	_vuela(a)
	if son:
		son.efecto("golpe_seco", a.global_position + Vector3(0, 1, 0), 4.0, 1.0, 8.0)
		son.efecto("micro_frenos", m.global_position + Vector3(0, 1, 0), 0.0, 1.0, 8.0)
	juego.hud.destello()
	var tw2 := create_tween()
	tw2.tween_property(m, "position:x", choque_x + 6.0, 0.8 * maxf(_k(), 0.2)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await tw2.finished
	juego.hud.decir("Chofer", "¡¿QUÉ TE PASA, HUEÓN?! ¡¿NO VEÍ QUE VIENE LA MICRO?!")
	await juego.get_tree().create_timer(2.5 * _k()).timeout
	var tw3 := create_tween()
	tw3.tween_property(m, "position:x", m.position.x + 120.0, 9.0 * maxf(_k(), 0.2)).set_ease(Tween.EASE_IN)
	tw3.tween_callback(m.queue_free)


func _vuela(a: Node3D) -> void:
	a.hablando = false
	var inicio: Vector3 = a.global_position
	# Sale disparado por encima de las casas de enfrente, hacia la cordillera, fuera del mapa.
	var avance := Vector3(28.0, 0, -170.0)
	var dur := 4.2 * maxf(_k(), 0.3)
	var giro_ini: Vector3 = a.rotation
	juego.hud.decir("Kevin", "¡¡AAAAAAAAAAAAAAAAAAAAAH!!")
	var cine := _Cinematica.new(self, a)
	# Una luz suave lo acompaña para que se vea contra el cielo de noche (sin sombra, lejos del jugador).
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.85, 0.65)
	luz.light_energy = 2.5
	luz.omni_range = 5.0
	luz.shadow_enabled = false
	juego.main.add_child(luz)
	var t := 0.0
	while t < 1.0 and is_instance_valid(a):
		var dt := get_process_delta_time()
		t = minf(t + dt / dur, 1.0)
		var h := 60.0 * (1.0 - pow(1.0 - t, 2.2))
		a.global_position = inicio + avance * pow(t, 1.15) + Vector3(0, h, 0)
		a.rotation = giro_ini + Vector3(TAU * 4.0, TAU * 2.5, TAU * 1.5) * t
		luz.global_position = a.global_position + Vector3(-1.2, 1.6, 1.5)
		cine.seguir(a.global_position + Vector3(0, 0.9, 0), dt, t < 0.62)
		await get_tree().process_frame
	# Se pierde en el cielo como una estrellita.
	var ultimo: Vector3 = a.global_position + Vector3(0, 0.9, 0) if is_instance_valid(a) else cine.cam.global_position
	if is_instance_valid(a):
		a.visible = false
	luz.queue_free()
	await cine.estrellita(ultimo)
	cine.terminar()
	juego.hud.decir("", "...")
	juego.hud.decir("Kevin", "(muy, muy a lo lejos) ¡¡ESTOY BIEEEEN!!")
	juego.hud.decir("Público", "¡JAJAJAJAJA! ¡OTRA, OTRA!")


## Cámara que persigue al Kevin por el aire y después devuelve el control al jugador.
class _Cinematica:
	var dueno: Node
	var juego: Node
	var cam: Camera3D
	var cam_jugador: Camera3D
	var _mezcla := 0.15

	func _init(d: Node, a: Node3D) -> void:
		dueno = d
		juego = d.juego
		var j: Node3D = juego.jugador
		j.bloqueado = true
		cam_jugador = j.get_node_or_null("Cabeza/Camara")
		cam = Camera3D.new()
		cam.name = "Camara_Vuelo"
		cam.far = 900.0
		juego.main.add_child(cam)
		if cam_jugador:
			cam.fov = cam_jugador.fov
			cam.global_transform = cam_jugador.global_transform
		cam.current = true
		juego.hud.cine(true)

	## Lo sigue desde atrás y abajo, con algo de retraso, para que se vea subir contra el cielo.
	## Al final (pegado = false) la cámara se queda quieta y lo ve perderse hacia la cordillera.
	func seguir(objetivo: Vector3, dt: float, pegado: bool) -> void:
		if not pegado:
			cam.look_at(objetivo)
			return
		var deseado := objetivo + Vector3(-1.5, -0.5, 2.6)
		deseado.y = maxf(deseado.y, 1.7)
		# Mientras va bajo, la cámara no sale del pasaje (si no, se mete en las casas).
		if deseado.y < 9.0:
			deseado.z = clampf(deseado.z, -15.5, -11.5)
		cam.global_position = cam.global_position.lerp(deseado, _mezcla)
		_mezcla = minf(_mezcla + dt * 2.5, 1.0)
		if cam.global_position.distance_to(objetivo) > 0.5:
			cam.look_at(objetivo)

	func estrellita(pos: Vector3) -> void:
		var e := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		e.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.no_depth_test = true
		m.disable_fog = true
		m.albedo_texture = _textura_estrella()
		e.material_override = m
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		juego.main.add_child(e)
		e.global_position = pos
		var tam := cam.global_position.distance_to(pos) * 0.2
		e.scale = Vector3.ONE * 0.01
		cam.look_at(pos)
		_ting()
		var tw := dueno.create_tween()
		tw.tween_property(e, "scale", Vector3.ONE * tam, 0.15)
		tw.tween_property(e, "scale", Vector3.ONE * tam * 0.6, 0.25)
		tw.tween_property(e, "scale", Vector3.ONE * 0.01, 0.35)
		await tw.finished
		e.queue_free()
		await dueno.get_tree().create_timer(0.6).timeout

	func terminar() -> void:
		juego.hud.cine(false)
		if cam_jugador and is_instance_valid(cam_jugador):
			cam_jugador.current = true
		juego.jugador.bloqueado = false
		cam.queue_free()

	## Destello de 4 puntas, en pixel art.
	func _textura_estrella() -> ImageTexture:
		var img := Image.create(15, 15, false, Image.FORMAT_RGBA8)
		var c := Color(1.0, 0.97, 0.75)
		for i in 15:
			var d := absi(i - 7)
			if d <= 6:
				img.set_pixel(7, i, c)
				img.set_pixel(i, 7, c)
			if d <= 1:
				img.set_pixel(6, i, c if d == 0 else Color(1, 1, 1, 0))
				img.set_pixel(8, i, c if d == 0 else Color(1, 1, 1, 0))
		for p in [Vector2i(6, 6), Vector2i(8, 6), Vector2i(6, 8), Vector2i(8, 8)]:
			img.set_pixelv(p, Color(1, 1, 1))
		img.set_pixel(7, 7, Color(1, 1, 1))
		return ImageTexture.create_from_image(img)

	## "Ting" sintetizado: dos parciales de campanita con caída rápida.
	func _ting() -> void:
		var mix := 22050
		var n := int(mix * 0.9)
		var datos := PackedByteArray()
		datos.resize(n * 2)
		for i in n:
			var t := float(i) / mix
			var v := (sin(TAU * 1975.0 * t) * 0.6 + sin(TAU * 2960.0 * t) * 0.3 + sin(TAU * 3950.0 * t) * 0.1) * exp(-t * 5.5)
			datos.encode_s16(i * 2, int(clampf(v * 0.55, -1.0, 1.0) * 32767.0))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = mix
		w.data = datos
		var r := AudioStreamPlayer.new()
		r.stream = w
		r.volume_db = -8.0
		r.bus = "Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else "Master"
		juego.main.add_child(r)
		r.play()
		r.finished.connect(r.queue_free)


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
	await juego._linea("Kevin", "Toma. Tu luca. Y una sopaipilla, de disculpa.", a)
	await juego._linea("Kevin", "El chofer me llevó al consultorio. Buena onda el caballero. Me cobró el pasaje igual.", a)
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
	var frases := ["Vi una luz blanca, hermano. Y después la cordillera. Desde arriba. Tiene nieve.",
		"Dicen que el próximo año cambian todas las micros. Ojalá las nuevas frenen.",
		"No le digai a mi mamá. Le dije que me caí de la bici."]
	await juego._linea("Kevin", frases[randi() % frases.size()], a)
	juego._terminar_dialogo()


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
			juego.hud.decir("Vecino", "¡CÁLLATE, ENRIQUE!")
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
	juego.hud.decir("Público", "¡Uuuh! ¡Se va a tirar! ¡Se va a tirar!")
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
	juego.hud.decir("Cabro", "(con la cara en el pasto) ...estoy bien.")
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
	juego.hud.decir("Nico", "¡¡LAS CHELAS!! ¡¿Quién paga eso?!")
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
	juego.hud.decir("Cabra", "¡A que no le achuntai al cable!")
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(t: float):
		if is_instance_valid(par):
			par.global_position = desde.lerp(cable, t) + Vector3(0, sin(t * PI) * 3.0, 0)
		, 0.0, 1.0, 1.4)
	tw.tween_property(par, "rotation:z", TAU * 4.0, 1.4)
	await tw.finished
	juego.hud.decir("Cabro", "¡¡QUEDÓ!! ¡¡QUEDÓ!!")
	juego.hud.decir("Cabra", "...Oye. Esas eran mis zapatillas del colegio.")
	var tw2 := create_tween().set_loops(6)
	tw2.tween_property(par, "rotation:z", 0.4, 0.5)
	tw2.tween_property(par, "rotation:z", -0.4, 0.5)
