extends Node
## Escenas típicas de una tocata, con su toque raro:
## - La Cata, la del fotolog (primer set): saca fotos con flash a la banda. Si Nico se deja
##   sacar una, en la pantallita de la cámara sale alguien detrás de él. Atrás no hay nadie.
##   La figura existe solo para la cámara de la foto (capa de render 20, que la cámara del
##   jugador no ve).
## - La pareja peleando en el pasillo (segundo set): el Bastián le firmó el flog a la Cata con
##   corazón. Nico puede calmarlos, tomar partido o pasarles una chela.
## La crea juego.gd (escenas.juego = self).

const Asistente := preload("res://scripts/demo/asistente.gd")
const CAPA_FOTO := 1 << 19

## Copia de juego.Fase (mismo orden).
enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }

const CATA_LUGAR := Vector3(3.3, 0, 4.4)
const BASTIAN_LUGAR := Vector3(4.3, 0, -2.5)
const FRAN_LUGAR := Vector3(5.2, 0, -2.0)

const PELEA := [
	["Fran", "¡Le firmaste el flog a la Cata, weón! ¡Con corazón! ¡Con CORAZÓN, Bastián!"],
	["Bastián", "¡Era un corazón de amigo, weona! ¡Un <3 de amigo!"],
	["Fran", "¡Y en el Messenger me teníai en 'No disponible' toda la semana, culiao!"],
	["Bastián", "¡Porque estaba haciendo la tarea, po!"],
	["Fran", "¡¿Qué tarea, weón?! ¡Si estamos en toma!"],
	["Bastián", "¡Y tú pusiste una de Gufi en tu nick y era obvio que era pal Seba, po!"],
	["Fran", "¡Era pa ti, weón culiao!"],
]

var juego: Node
var cata: Node3D
var cata_foto := false
var bastian: Node3D
var fran: Node3D
var pareja_hecha := false
## Cómo terminó la pelea (lo guarda juego.gd para la Noche 2): -1 no se vio, 0 Nico los calmó,
## 1 le dio la razón a la Fran o se fueron solos, 2 les pasó una chela.
var pareja_resultado := -1
var _t_flash := 6.0
var _i_pelea := 0
var _t_pelea := 0.0
var _t_sola := 0.0


func _k() -> float:
	return juego._k


func _process(delta: float) -> void:
	if juego == null:
		return
	var f: int = juego.fase
	if f == F.TOCATA and cata == null and juego.t_fase > 110.0 * _k():
		_llega_cata()
	if f == F.TOCATA2 and bastian == null and not pareja_hecha and juego.t_fase > 40.0 * _k():
		_llega_pareja()
	if f >= F.RECUERDO:
		_salir_todos()
		return
	_proceso_cata(delta)
	_proceso_pareja(delta)


# ================================================================ la Cata del fotolog

func _llega_cata() -> void:
	var a := Asistente.new()
	a.estilo = Asistente.Estilo.EMO
	a.nombre = "Cata"
	a.ficha = "cata"
	a.mujer = true
	a.color_ropa = Color(0.12, 0.1, 0.12)
	a.paciencia = 9999.0
	a.position = juego.LLEGADA
	juego.main.add_child(a)
	_camara_en_mano(a)
	a.interactuable.texto = "Hablar con la del fotolog"
	a.interactuable.activo = true
	a.interactuable.usado.connect(_hablar_cata)
	var ruta: Array = juego.PASILLO.duplicate()
	ruta.append(CATA_LUGAR)
	a.ir_a(ruta)
	a.mirar_a = juego.MIRAR_ESCENARIO
	cata = a
	juego.hud.decir("Cata", "¡Vengo con los Cables, po! ¡Soy la del flog! ¡No cobro!")


## Una camarita digital plateada en la mano derecha.
func _camara_en_mano(a: Node3D) -> void:
	var brazo: Node3D = a.get("_codo_d")
	if brazo == null:
		return
	var c := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.1, 0.06, 0.03)
	c.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.73, 0.76)
	m.metallic = 0.6
	c.material_override = m
	brazo.add_child(c)
	c.position = Vector3(0, -0.28, 0.05)


func _proceso_cata(delta: float) -> void:
	if cata == null or not is_instance_valid(cata) or cata.caminando() or juego._en_dialogo > 0:
		return
	_t_flash -= delta
	if _t_flash <= 0.0:
		_t_flash = randf_range(8.0, 16.0)
		var frente: Vector3 = (juego.MIRAR_ESCENARIO - cata.global_position).normalized()
		_flash(cata.global_position + Vector3(0, 1.5, 0) + frente * 0.4)


## Un flash: luz blanca de un instante y el clic con el zumbido de carga.
func _flash(pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(0.92, 0.95, 1.0)
	l.light_energy = 7.0
	l.omni_range = 7.0
	l.shadow_enabled = false
	juego.main.add_child(l)
	l.global_position = pos
	_clic(pos)
	await get_tree().create_timer(0.07).timeout
	l.queue_free()


func _clic(pos: Vector3) -> void:
	var mix := 22050
	var n := int(mix * 0.5)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	for i in n:
		var t := float(i) / mix
		var v := 0.0
		if t < 0.03:
			v = (randf() * 2.0 - 1.0) * exp(-t * 160.0)  # clic del obturador
		v += sin(TAU * (2400.0 + 2600.0 * t) * t) * 0.12 * smoothstep(0.05, 0.12, t) * (1.0 - t / 0.5)  # carga del flash
		datos.encode_s16(i * 2, int(clampf(v * 0.6, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = mix
	w.data = datos
	var r := AudioStreamPlayer3D.new()
	r.stream = w
	r.unit_size = 4.0
	r.volume_db = -4.0
	r.bus = "Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else "Master"
	juego.main.add_child(r)
	r.global_position = pos
	r.play()
	r.finished.connect(r.queue_free)


func _hablar_cata() -> void:
	if juego._en_dialogo > 0 or not is_instance_valid(cata):
		return
	juego._empezar_dialogo(cata)
	if cata_foto:
		var frases := ["La subí. Ya tiene 12 comentarios. Todos preguntan por el de atrás tuyo.",
			"¿Me firmai el flog? Pon \"pasa x el mío\" con carita.",
			"Le saqué 80 fotos a la baterista. Salió como el pico en todas. Igual las subo."]
		await juego._linea("Cata", frases[randi() % frases.size()], cata)
		juego._terminar_dialogo()
		return
	await juego._linea("Cata", "¡Nico! ¿Me dejai sacarte una pal flog? La de ayer ya tiene 43 firmas.", cata)
	var e: int = await juego._elegir(["Ya, dale.", "No, salgo mal en todas.", "¿Me firmai el mío?"])
	match e:
		1:
			await juego._linea("Cata", "Por eso po. Pa que salgai bien una vez.", cata)
		2:
			await juego._linea("Cata", "Si me dejai sacarte una, te firmo con \"pasa x mi flog ;)\".", cata)
	await juego._linea("Cata", "Ya, mira la cámara. Uno, dos...", cata)
	var tex := await _sacar_foto()
	_guardar_foto(tex)
	juego.hud.foto(tex)
	await juego._linea("Cata", "Salió la raja. Mira.", cata)
	await juego._linea("Cata", "...Oye. ¿Quién es el de atrás tuyo?", cata)
	juego.hud.foto(null)
	await juego._linea("Nico", "¿Qué? No hay nadie.")
	await juego._linea("Cata", "...Debe ser el flash. Igual la subo.", cata)
	cata_foto = true
	juego._terminar_dialogo()


## La foto queda guardada con la partida: en la Noche 2 la Cata la sube a su fotolog.
static func ruta_foto(slot: int) -> String:
	return "user://foto_cata_%d.png" % slot


func _guardar_foto(tex: Texture2D) -> void:
	var cfg := get_node_or_null("/root/Config")
	if cfg == null or juego.rapido or tex == null:
		return
	tex.get_image().save_png(ruta_foto(cfg.slot))


## Saca la foto desde los ojos de la Cata: Nico de frente y, detrás, una figura que solo
## ve esta cámara. Devuelve la imagen (320x240).
func _sacar_foto() -> Texture2D:
	var j: Node3D = juego.jugador
	var ojo: Vector3 = cata.global_position + Vector3(0, 1.5 * cata.altura, 0)
	var cara: Vector3 = j.global_position + Vector3(0, 1.45, 0)
	var hacia := cara - ojo
	hacia.y = 0.0
	hacia = hacia.normalized()
	var suelo := Vector3(j.global_position.x, j.global_position.y, j.global_position.z)
	# Nico no tiene cuerpo en primera persona: para la foto posa un doble que solo ve esta cámara.
	var nico := Asistente.new()
	nico.estilo = Asistente.Estilo.POLERON
	nico.nombre = "Nico"
	nico.ficha = "nico"
	nico.mujer = false
	nico.color_ropa = Color(0.14, 0.15, 0.18)
	nico.sin_interaccion = true
	nico.mirar_jugador = false
	nico.pose = 1
	nico.position = suelo
	juego.main.add_child(nico)
	nico.mirar_hacia(ojo)
	# La figura: el Pato, justo detrás de Nico, asomado por sobre su hombro.
	var fig: Node3D = juego._crear_figura()
	fig.mirar_jugador = false
	fig.global_position = suelo + hacia * 0.85 + hacia.cross(Vector3.UP) * 0.38
	fig.mirar_hacia(ojo)
	await get_tree().process_frame
	for p in [nico, fig]:
		for n in p.find_children("*", "VisualInstance3D", true, false):
			(n as VisualInstance3D).layers = CAPA_FOTO
	var cam_j: Camera3D = j.get_node("Cabeza/Camara")
	cam_j.cull_mask &= ~CAPA_FOTO
	# La cámara de la foto.
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 240)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.05
	cam.far = 120.0
	vp.add_child(cam)
	juego.main.add_child(vp)
	cam.global_position = ojo + hacia * 0.3
	cam.look_at(cara + Vector3(0, -0.1, 0))
	_flash(ojo + hacia * 0.35)
	juego.hud.destello()
	var l := OmniLight3D.new()
	l.light_energy = 5.0
	l.omni_range = 8.0
	l.shadow_enabled = false
	vp.add_child(l)
	l.global_position = ojo + hacia * 0.3
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	fig.queue_free()
	nico.queue_free()
	return ImageTexture.create_from_image(img)


# ================================================================ la pareja del pasillo

func _llega_pareja() -> void:
	bastian = Asistente.new()
	bastian.estilo = Asistente.Estilo.EMO
	bastian.nombre = "Bastián"
	bastian.ficha = "bastian"
	bastian.mujer = false
	bastian.paciencia = 9999.0
	bastian.position = BASTIAN_LUGAR
	juego.main.add_child(bastian)
	fran = Asistente.new()
	fran.estilo = Asistente.Estilo.PUNK
	fran.nombre = "Fran"
	fran.ficha = "fran"
	fran.mujer = true
	fran.paciencia = 9999.0
	fran.position = FRAN_LUGAR
	juego.main.add_child(fran)
	for a in [bastian, fran]:
		a.enojada = true
		a.mirar_jugador = false
		a.interactuable.texto = "Meterse en la pelea"
		a.interactuable.activo = true
		a.interactuable.usado.connect(_meterse)
	bastian.mirar_hacia(fran.global_position)
	fran.mirar_hacia(bastian.global_position)
	_t_pelea = 1.0


func _proceso_pareja(delta: float) -> void:
	if pareja_hecha or bastian == null or not is_instance_valid(bastian) or juego._en_dialogo > 0:
		return
	_t_pelea -= delta
	_t_sola += delta
	# Si nadie se mete, a los ~3 minutos se van cada uno por su lado.
	if _t_sola > 180.0 * _k():
		_fran_se_va()
		return
	if _t_pelea > 0.0:
		return
	_t_pelea = randf_range(4.5, 7.0)
	if juego.jugador.global_position.distance_to(bastian.global_position) > 12.0:
		return
	var l: Array = PELEA[_i_pelea % PELEA.size()]
	_i_pelea += 1
	var quien: Node3D = fran if l[0] == "Fran" else bastian
	quien.hablando = true
	get_tree().create_timer(2.5).timeout.connect(_callar.bind(quien))
	juego.hud.decir(l[0], l[1], 3.5)


func _meterse() -> void:
	if pareja_hecha or juego._en_dialogo > 0:
		return
	pareja_hecha = true
	for a in [bastian, fran]:
		a.interactuable.activo = false
		a.enojada = false
	juego._empezar_dialogo(fran)
	await juego._linea("Fran", "¡Nico! ¡Dile tú a este weón! ¡Le firmó el flog a la Cata con corazón!", fran)
	await juego._linea("Bastián", "¡Un corazón de amigo, Nico! ¡Tú sabí que existen, weón!", bastian)
	var opciones := ["Ya, cálmense. Es una tocata, no una teleserie.", "Bastián, el corazón es corazón."]
	var con_chela: bool = juego.jugador.cargado != null and juego._carga_tipo == "lata"
	opciones.append("(Pasarles la chela)" if con_chela else "(Mejor no meterse)")
	var e: int = await juego._elegir(opciones)
	match e:
		0:
			await juego._linea("Fran", "...Tiene razón el Nico.", fran)
			await juego._linea("Bastián", "...¿Bailamos?", bastian)
			pareja_resultado = 0
			juego._terminar_dialogo()
			juego.hud.decir("Público", "¡Ooooooh!")
			_a_bailar()
		1:
			await juego._linea("Bastián", "¿Y tú de qué lado estai, weón?", bastian)
			await juego._linea("Fran", "¡¿Ves, culiao?! ¡Hasta el Nico sabe!", fran)
			juego._terminar_dialogo()
			_fran_se_va()
		2:
			if con_chela:
				var v: Node3D = juego.jugador.soltar(juego.main, fran.global_position)
				v.queue_free()
				juego._carga_tipo = ""
				juego.sonido.efecto("lata_abre", fran.global_position + Vector3(0, 1.2, 0), -2.0, 1.0, 2.0)
				await juego._linea("Fran", "...¿Una pa los dos?", fran)
				await juego._linea("Bastián", "Ya. Pero yo tomo primero.", bastian)
				await juego._linea("Fran", "BASTIÁN.", fran)
				await juego._linea("Bastián", "...Tú primero.", bastian)
				fran.con_chela = true
				pareja_resultado = 2
				juego._terminar_dialogo()
				_a_bailar()
			else:
				await juego._linea("Nico", "...Yo no vi nada.")
				juego._terminar_dialogo()
				pareja_hecha = false
				_t_pelea = 2.0
				for a in [bastian, fran]:
					a.enojada = true
					a.interactuable.activo = true


func _a_bailar() -> void:
	var destinos := [Vector3(2.4, 0, 9.4), Vector3(3.0, 0, 9.0)]
	var i := 0
	for a in [bastian, fran]:
		a.mirar_jugador = true
		var ruta: Array = [Vector3(4.75, 0, 0.8), destinos[i]]
		a.ir_a(ruta)
		a.mirar_a = juego.MIRAR_ESCENARIO
		a.llego.connect(_a_la_pista.bind(a), CONNECT_ONE_SHOT)
		i += 1


## La Fran se va llorando por el portón; el Bastián se queda llorando en el lavadero.
func _fran_se_va() -> void:
	pareja_hecha = true
	if pareja_resultado < 0:
		pareja_resultado = 1
	fran.enojada = false
	bastian.enojada = false
	fran.velocidad = 1.8
	fran.ir_a([Vector3(4.75, 0, -9.0), Vector3(4.75, 0, -11.4), Vector3(30.0, 0, -11.4)])
	fran.llego.connect(fran.queue_free, CONNECT_ONE_SHOT)
	juego.hud.decir("Fran", "¡No me sigai, weón!", 2.5)
	bastian.ir_a([Vector3(4.75, 0, 0.8), Vector3(4.6, 0, 2.4)])
	bastian.mirar_a = Vector3(6.0, 0, 2.4)
	bastian.pose = 2
	bastian.interactuable.texto = "Hablar con el Bastián"
	for c in bastian.interactuable.usado.get_connections():
		bastian.interactuable.usado.disconnect(c["callable"])
	bastian.interactuable.usado.connect(_bastian_llora)
	bastian.llego.connect(_bastian_en_lavadero, CONNECT_ONE_SHOT)


func _bastian_llora() -> void:
	if juego._en_dialogo > 0:
		return
	juego._empezar_dialogo(bastian)
	var frases := ["(sollozando) Voy a poner una canción de Tronic en mi nick. Una triste.",
		"(sollozando) ¿Tú creí que me vuelva a agregar al Messenger?",
		"(sollozando) Lo peor es que ni conozco a la Cata, weón."]
	await juego._linea("Bastián", frases[randi() % frases.size()], bastian)
	juego._terminar_dialogo()


func _salir_todos() -> void:
	for a in [cata, bastian, fran]:
		if a != null and is_instance_valid(a):
			a.queue_free()
	cata = null
	bastian = null
	fran = null
	pareja_hecha = true


func _callar(a: Node3D) -> void:
	if is_instance_valid(a):
		a.hablando = false


func _a_la_pista(a: Node3D) -> void:
	if is_instance_valid(a):
		a.bailando = true


func _bastian_en_lavadero() -> void:
	if is_instance_valid(bastian):
		bastian.interactuable.activo = true
