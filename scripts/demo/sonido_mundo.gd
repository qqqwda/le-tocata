extends Node
## Sonido del mundo con grabaciones reales (audio/sfx/*.ogg, ver audio/sfx/LICENCIAS.md):
## - Ambiente según la hora: pajaritos de tarde, grillos de noche, la ciudad a lo lejos siempre.
## - Perros que ladran de vez en cuando desde donde hay quiltros (y a veces otro les responde).
## - Autos que pasan de verdad por el pasaje (con focos de noche) y otros que solo se oyen lejos.
## - Pasos del jugador según el suelo (concreto, pasto, madera, baldosa).
## - efecto(): sonidos sueltos para juego.gd y absurdos.gd (latas, sillas, portón, golpes...).
## Si falta un archivo, ese sonido simplemente no suena (sin avisos).
## La crea juego.gd: sonido.juego = self; add_child(sonido).

const CARPETA := "res://audio/sfx/"
const SIN_SONIDO := -60.0

var juego: Node
var jugador: CharacterBody3D
var ambiente: Node
var barrio: Node

var _camas := {}  # nombre -> AudioStreamPlayer de ambiente en loop
var _quiltros: Array[Node3D] = []
var _t_perro := 14.0
var _t_auto := 25.0
var _t_auto_lejos := 9.0
var _auto: Node3D
var _auto_dir := 1.0
var _auto_vel := 0.0
var _auto_sono := false
var _auto_bocina := 0.0
var _paso_dist := 0.0
var _paso_par := false
var _paso_reproductor: AudioStreamPlayer
var _variantes := {}  # nombre -> Array[AudioStream]
var _multitud: AudioStreamPlayer3D
var _activo := true


func _ready() -> void:
	_paso_reproductor = AudioStreamPlayer.new()
	_paso_reproductor.bus = "Efectos"
	_paso_reproductor.volume_db = -13.0
	_paso_reproductor.max_polyphony = 2
	add_child(_paso_reproductor)
	_buscar_quiltros.call_deferred()


func _buscar_quiltros() -> void:
	var raiz := get_tree().current_scene
	if raiz == null:
		return
	for n in raiz.find_children("*", "Node3D", true, false):
		var sc: Script = n.get_script()
		if sc and sc.resource_path.ends_with("quiltro.gd"):
			_quiltros.append(n)


## Pausa todo el ambiente (por ejemplo, durante el recuerdo, que tiene su propia lluvia).
func activo(si: bool, fundido := 2.0) -> void:
	_activo = si
	for nombre in _camas:
		_fundir(_camas[nombre], _volumen_cama(nombre) if si else SIN_SONIDO, fundido)


# ---------------------------------------------------------------- cargar

func _stream(nombre: String) -> AudioStream:
	var ruta := CARPETA + nombre + ".ogg"
	if ResourceLoader.exists(ruta):
		return load(ruta)
	return null


## Devuelve una de las variantes `nombre_1`, `nombre_2`... (o `nombre` solo si no hay variantes).
func _una(nombre: String) -> AudioStream:
	if not _variantes.has(nombre):
		var lista: Array[AudioStream] = []
		for i in range(1, 9):
			var s := _stream("%s_%d" % [nombre, i])
			if s:
				lista.append(s)
		if lista.is_empty():
			var s := _stream(nombre)
			if s:
				lista.append(s)
		_variantes[nombre] = lista
	var l: Array = _variantes[nombre]
	return null if l.is_empty() else l[randi() % l.size()]


func hay(nombre: String) -> bool:
	return _una(nombre) != null


# ---------------------------------------------------------------- efectos sueltos

## Suena una vez. Con `pos` es 3D (se oye desde ahí); sin pos, en la cabeza del jugador.
func efecto(nombre: String, pos: Variant = null, volumen_db := 0.0, tono := 1.0, alcance := 4.0) -> Node:
	var s := _una(nombre)
	if s == null:
		return null
	var r: Node
	if pos is Vector3:
		var r3 := AudioStreamPlayer3D.new()
		r3.unit_size = alcance
		r3.max_distance = alcance * 30.0
		r3.attenuation_filter_cutoff_hz = 6000.0
		get_tree().current_scene.add_child(r3)
		r3.global_position = pos
		r = r3
	else:
		r = AudioStreamPlayer.new()
		add_child(r)
	if s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop:
		s = s.duplicate()
		s.loop = false
	r.stream = s
	r.bus = "Efectos"
	r.volume_db = volumen_db
	r.pitch_scale = tono * randf_range(0.96, 1.04)
	r.finished.connect(r.queue_free)
	r.play()
	return r


## Sonido en loop pegado a un nodo (motor de la micro, la multitud...).
func loop_en(nombre: String, padre: Node3D, volumen_db := 0.0, alcance := 6.0, bus := "Efectos") -> AudioStreamPlayer3D:
	var s := _stream(nombre)
	if s == null:
		return null
	if s is AudioStreamOggVorbis and not (s as AudioStreamOggVorbis).loop:
		s = s.duplicate()
		s.loop = true
	var r := AudioStreamPlayer3D.new()
	r.stream = s
	r.bus = bus
	r.unit_size = alcance
	r.max_distance = alcance * 25.0
	r.volume_db = volumen_db
	r.autoplay = true
	padre.add_child(r)
	return r


# ---------------------------------------------------------------- camas de ambiente

func _volumen_cama(nombre: String) -> float:
	match nombre:
		"amb_pajaros_dia": return -10.0
		"amb_grillos_noche": return -13.0
		"amb_ciudad_lejana": return -20.0
	return -14.0


func _cama(nombre: String, sonar: bool) -> void:
	if not _camas.has(nombre):
		if not sonar:
			return
		var s := _stream(nombre)
		if s == null:
			_camas[nombre] = null
			return
		if s is AudioStreamOggVorbis:
			s = s.duplicate()
			s.loop = true
		var r := AudioStreamPlayer.new()
		r.stream = s
		r.bus = "Ambiente"
		r.volume_db = SIN_SONIDO
		add_child(r)
		r.play(randf() * maxf(0.0, s.get_length() - 1.0))
		_camas[nombre] = r
	var r: AudioStreamPlayer = _camas[nombre]
	if r == null:
		return
	var destino := _volumen_cama(nombre) if sonar and _activo else SIN_SONIDO
	if absf(r.get_meta("destino", 999.0) - destino) > 0.1:
		r.set_meta("destino", destino)
		_fundir(r, destino, 6.0)


func _fundir(r: Node, destino: float, segundos: float) -> void:
	if r == null:
		return
	var tw := create_tween()
	tw.tween_property(r, "volume_db", destino, segundos)


## La multitud de la tocata, desde el centro del patio. 0 = apagada.
func multitud(intensidad: float) -> void:
	if _multitud == null:
		var centro := Node3D.new()
		centro.position = Vector3(0.0, 1.4, 6.0)
		get_tree().current_scene.add_child(centro)
		_multitud = loop_en("amb_multitud", centro, SIN_SONIDO, 7.0, "Ambiente")
		if _multitud == null:
			return
	_fundir(_multitud, SIN_SONIDO if intensidad <= 0.0 else lerpf(-16.0, -4.0, clampf(intensidad, 0.0, 1.0)), 4.0)


# ---------------------------------------------------------------- cada cuadro

func _process(delta: float) -> void:
	if jugador == null:
		return
	var noche := ambiente != null and int(ambiente.get("hora")) == 1
	_cama("amb_pajaros_dia", not noche)
	_cama("amb_grillos_noche", noche)
	_cama("amb_ciudad_lejana", true)
	if not _activo:
		return
	_perros(delta, noche)
	_autos_lejanos(delta)
	_auto_del_pasaje(delta, noche)


func _physics_process(delta: float) -> void:
	if jugador == null or not jugador.is_on_floor() or jugador.bloqueado:
		_paso_dist = 0.0
		return
	var v := Vector2(jugador.velocity.x, jugador.velocity.z).length()
	if v < 0.6:
		_paso_dist = 0.35  # el primer paso suena luego al arrancar
		return
	_paso_dist += v * delta
	var largo := 0.95 if v > 4.0 else 0.72
	if _paso_dist >= largo:
		_paso_dist -= largo
		var s := _una("pasos_" + _suelo(jugador.global_position))
		if s == null:
			s = _una("pasos_concreto")
		if s:
			_paso_par = not _paso_par
			_paso_reproductor.stream = s
			_paso_reproductor.pitch_scale = (1.02 if _paso_par else 0.97) * randf_range(0.95, 1.05)
			_paso_reproductor.volume_db = -11.0 if v > 4.0 else -14.0
			_paso_reproductor.play()


## Qué hay bajo los pies (por zonas: la casa, el patio, la plaza y el resto).
func _suelo(p: Vector3) -> String:
	if p.y > 0.3 and p.x > -3.9 and p.x < 3.9 and p.z > -9.95 and p.z < 0.0:
		if p.y < 2.0:
			if p.x > 0.2 and p.z > -4.0:
				return "baldosa"  # cocina
			if p.x < -1.4 and p.z > -2.4:
				return "baldosa"  # baño
		return "madera"
	if p.x > -6.5 and p.x < 5.5 and p.z > 0.3 and p.z < 15.0:
		# El escenario es de tablas.
		if p.y > 0.25:
			return "madera"
		return "pasto"
	if p.x > -110.0 and p.x < -78.0 and p.z > -10.0 and p.z < 15.0:
		return "pasto"
	return "concreto"


# ---------------------------------------------------------------- perros

func _perros(delta: float, noche: bool) -> void:
	_t_perro -= delta
	if _t_perro > 0.0:
		return
	_t_perro = randf_range(18.0, 45.0) if noche else randf_range(28.0, 70.0)
	var pos := _lugar_perro(Vector3.INF)
	efecto("perro_ladra", pos, randf_range(-6.0, 0.0), randf_range(0.9, 1.1), 6.0)
	# A veces otro perro le contesta, más lejos.
	if randf() < 0.45:
		var otro := _lugar_perro(pos)
		get_tree().create_timer(randf_range(0.8, 2.5)).timeout.connect(
			func(): efecto("perro_ladra", otro, randf_range(-10.0, -4.0), randf_range(0.85, 1.15), 6.0))
	elif noche and randf() < 0.12:
		get_tree().create_timer(randf_range(2.0, 4.0)).timeout.connect(
			func(): efecto("perro_aullido", _lugar_perro(pos), -8.0, 1.0, 8.0))


func _lugar_perro(evitar: Vector3) -> Vector3:
	var yo := jugador.global_position
	var candidatos: Array[Vector3] = []
	for q in _quiltros:
		if is_instance_valid(q) and q.is_visible_in_tree():
			var d := q.global_position.distance_to(yo)
			if d > 8.0 and d < 70.0 and q.global_position.distance_to(evitar) > 6.0:
				candidatos.append(q.global_position + Vector3(0, 0.5, 0))
	if not candidatos.is_empty():
		return candidatos[randi() % candidatos.size()]
	# Un perro detrás de alguna reja que no se ve.
	var ang := randf() * TAU
	return yo + Vector3(cos(ang), 0, sin(ang)) * randf_range(20.0, 50.0) + Vector3(0, 0.6, 0)


# ---------------------------------------------------------------- autos

## Autos que solo se oyen: por la avenida del fondo o la calle de atrás.
func _autos_lejanos(delta: float) -> void:
	_t_auto_lejos -= delta
	if _t_auto_lejos > 0.0:
		return
	_t_auto_lejos = randf_range(12.0, 30.0)
	var lugares := [Vector3(118, 1, randf_range(-40, 30)), Vector3(-118, 1, randf_range(-40, 30)),
		Vector3(randf_range(-60, 60), 1, 36.5), Vector3(randf_range(-60, 60), 1, -60.0)]
	var cerca: Array = []
	for l in lugares:
		if (l as Vector3).distance_to(jugador.global_position) < 90.0:
			cerca.append(l)
	if cerca.is_empty():
		return
	efecto("auto_pasa", cerca[randi() % cerca.size()], -4.0, randf_range(0.9, 1.1), 14.0)


## Un auto de verdad que cruza el pasaje: frena si el jugador está delante y toca la bocina.
func _auto_del_pasaje(delta: float, noche: bool) -> void:
	if _auto == null:
		_t_auto -= delta
		if _t_auto > 0.0 or barrio == null or not barrio.has_method("_auto"):
			return
		var micro := get_tree().current_scene.find_child("Micro", true, false) as Node3D
		if micro and micro.visible:
			_t_auto = 6.0
			return
		_t_auto = randf_range(50.0, 120.0)
		_crear_auto(noche)
		return
	var objetivo := 10.0
	var rel := jugador.global_position - _auto.global_position
	var adelante := rel.x * _auto_dir
	if adelante > 2.5 and adelante < 9.0 and absf(rel.z) < 1.6:
		objetivo = 0.0
		_auto_bocina -= delta
		if _auto_bocina <= 0.0:
			_auto_bocina = randf_range(2.5, 4.0)
			efecto("bocina_micro", _auto.global_position + Vector3(0, 1, 0), -4.0, 1.35, 6.0)
	_auto_vel = move_toward(_auto_vel, objetivo, delta * (9.0 if objetivo < _auto_vel else 3.0))
	_auto.position.x += _auto_dir * _auto_vel * delta
	# La pasada (grabación con efecto Doppler) se larga para que el punto más fuerte
	# coincida con el momento en que el auto pasa frente al jugador.
	if not _auto_sono and adelante > 0.0 and adelante < 3.2 * _auto_vel + 2.0 and absf(rel.z) < 30.0:
		_auto_sono = true
		efecto("auto_pasa", null, -3.0)
	if absf(_auto.position.x) > 120.0:
		_auto.queue_free()
		_auto = null


func _crear_auto(noche: bool) -> void:
	_auto_dir = 1.0 if randf() < 0.5 else -1.0
	var carril := -15.5 if _auto_dir > 0.0 else -13.5
	var cont := Node3D.new()
	cont.name = "Auto_Pasando"
	cont.position = Vector3(-118.0 * _auto_dir, 0, carril)
	get_tree().current_scene.add_child(cont)
	barrio.call("_auto", cont, Vector3.ZERO, PI * 0.5 * _auto_dir, false)
	# Sin colisión: frena antes de tocar al jugador.
	for n in cont.find_children("*", "CollisionObject3D", true, false):
		(n as CollisionObject3D).collision_layer = 0
		(n as CollisionObject3D).collision_mask = 0
	if noche:
		var foco := SpotLight3D.new()
		foco.light_color = Color(1.0, 0.92, 0.75)
		foco.light_energy = 3.0
		foco.spot_range = 16.0
		foco.spot_angle = 32.0
		foco.shadow_enabled = false
		foco.position = Vector3(2.3 * _auto_dir, 0.7, 0)
		foco.rotation = Vector3(0, -PI * 0.5 * _auto_dir, 0)
		foco.rotate_object_local(Vector3.RIGHT, -0.12)
		cont.add_child(foco)
	_auto = cont
	_auto_vel = 10.0
	_auto_sono = false
	_auto_bocina = 0.0
