extends Node
## Si a Nico lo pasa a llevar la micro o el auto del pasaje, sale disparado por los cielos
## (la cámara da vueltas) y cae de una forma ridícula: de espaldas mirando las estrellas,
## de guata o de lado. Se levanta, y el barrio comenta; cada vez con menos paciencia.
## La crea juego.gd (atropello.juego = self). No corre en la prueba automática (juego.rapido).

const MICRO := preload("res://scripts/barrio/micro.gd")

const COMENTARIOS := [
	["Sopaipillero", "¡Chuta! ¡¿Está bien, mijo?! ¡Mire pa los lados!"],
	["Cabros", "¡JAJAJAJA! ¡Voló el Nico! ¡Otra, otra!"],
	["Señora Carmen", "¡Ya es la tercera vez, Nico, por la cresta! ¡Le voy a contar a tu abuela!"],
	["Cuidador", "Mijo, la calle no es pa acostarse, po."],
	["Curao", "¡Ese cabro culiao vuela más que yo!"],
]
## Noche 2: la calle ya vio volar al Kevin anoche.
const COMENTARIOS_N2 := [
	["Cuidador", "¡¿Usted también, joven?! ¡Igualito que el cabro del gorro!"],
	["Curao", "¡Volaste más alto que el Kevin, Nicolasito! ¡Diez puntos!"],
	["Señora", "Ay, mijo. Mire pa los lados. Ya tuvimos ambulancia anoche."],
]
const CAIDAS := [
	# [pitch de la cabeza, giro de la cámara (roll), alto de los ojos, frase]
	[1.35, 0.0, 0.22, "...Qué lindas las estrellas. ...Auch."],
	[-1.25, 0.35, 0.16, "Mmmf. ...Sabe a vereda."],
	[0.05, 1.45, 0.24, "...Auch. Auch. Auch."],
]

var juego: Node
var volando := false
var veces := 0


func _physics_process(_delta: float) -> void:
	if volando or juego == null or juego.jugador == null or juego.rapido:
		return
	var j: Node3D = juego.jugador
	if j.bloqueado or juego._en_dialogo > 0:
		return
	for v in _vehiculos():
		var nodo: Node3D = v[0]
		var dir: float = v[1]
		var vel: float = v[2]
		if vel < 2.5:
			continue
		var rel := j.global_position - nodo.global_position
		var adelante := rel.x * dir
		if adelante > v[3] - 0.7 and adelante < v[3] + 0.55 and absf(rel.z) < v[4] + 0.35 and absf(rel.y) < 1.5:
			_atropellar(v)
			return


## [nodo, dirección en x, velocidad, medio largo, medio ancho] de cada vehículo andando.
func _vehiculos() -> Array:
	var lista := []
	for m in juego.main.find_children("*", "AnimatableBody3D", true, false):
		if m.get_script() == MICRO and m.visible and m.get("_andando"):
			lista.append([m, m._dir, m._vel_actual, MICRO.LARGO * 0.5, 1.3])
	var s: Node = juego.sonido
	if s and s._auto != null and is_instance_valid(s._auto):
		lista.append([s._auto, s._auto_dir, s._auto_vel, 2.15, 0.9])
	return lista


func _atropellar(v: Array) -> void:
	volando = true
	veces += 1
	var j: CharacterBody3D = juego.jugador
	var cab: Node3D = j.get_node("Cabeza")
	var cam: Camera3D = j.get_node("Cabeza/Camara")
	var cab_pos := cab.position
	j.bloqueado = true
	j.set_physics_process(false)
	j.velocity = Vector3.ZERO
	# El vehículo frena en seco.
	var nodo: Node3D = v[0]
	if nodo.get_script() == MICRO:
		nodo._vel_actual = 0.0
	else:
		juego.sonido._auto_vel = 0.0
	var son: Node = juego.sonido
	son.efecto("golpe_seco", j.global_position + Vector3(0, 1, 0), 2.0)
	son.efecto("frenazo", nodo.global_position, 0.0, 1.0, 10.0)
	juego.hud.destello()
	juego.hud.limpiar_subtitulos()
	juego.hud.decir("Nico", "¡¡AAAAAAAAH!!", 1.6)

	# Vuelo: sigue la dirección del vehículo y cae en la vereda más cercana.
	var dir: float = v[1]
	var inicio := j.global_position
	var fin := Vector3(clampf(inicio.x + dir * randf_range(9.0, 14.0), -108.0, 108.0), 0.0,
		-10.7 if inicio.z > -14.4 else -17.6)
	fin.y = _suelo(fin)
	var alto := randf_range(10.0, 15.0)
	var dur := 1.9
	var giros := Vector3(TAU * 2.0 * (1.0 if randf() < 0.5 else -1.0), TAU * dir, 0)
	var pitch0 := cab.rotation.x
	var t := 0.0
	while t < 1.0:
		t = minf(t + get_physics_process_delta_time() / dur, 1.0)
		j.global_position = inicio.lerp(fin, t) + Vector3(0, sin(t * PI) * alto, 0)
		cab.rotation.x = pitch0 + giros.x * t
		cam.rotation.z = sin(t * TAU * 1.5) * 0.6
		await get_tree().physics_frame

	# Caída: una pose ridícula al azar.
	var caida: Array = CAIDAS[randi() % CAIDAS.size()]
	cab.rotation.x = caida[0]
	cam.rotation.z = caida[1]
	cab.position = Vector3(0, caida[2], 0)
	son.efecto("golpe_seco", fin + Vector3(0, 0.3, 0), 0.0, 0.8)
	son.efecto("perro_ladra", fin + Vector3(6, 0.5, -4), -4.0, 1.1, 8.0)
	_temblor(cam)
	await get_tree().create_timer(1.4).timeout
	juego.hud.decir("Nico", caida[3], 2.5)
	await get_tree().create_timer(1.8).timeout
	if veces >= 3:
		juego.hud.decir("Señora Carmen", "¡Ya es la %s vez, Nico, por la cresta! ¡Le voy a contar a tu abuela!" % _ordinal(veces))
	else:
		var lista: Array = COMENTARIOS_N2 if int(juego.get("noche")) >= 2 else COMENTARIOS
		var c: Array = lista[randi() % lista.size()]
		if c[0] == "Señora Carmen":
			c = COMENTARIOS[0]
		juego.hud.decir(c[0], c[1])
	juego.hud.decir("Chofer", ["¡¿QUÉ TE PASA, CABRO WEÓN?!", "¡Mira por dónde andai, conchetumare!", "¡La calle es pa los autos, culiao!"][randi() % 3])

	# Se levanta.
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cab, "position", cab_pos, 0.9).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(cab, "rotation:x", 0.0, 0.9)
	tw.tween_property(cam, "rotation:z", 0.0, 0.9)
	await tw.finished
	j.set_physics_process(true)
	if juego._en_dialogo == 0 and juego.fase not in [juego.Fase.RECUERDO, juego.Fase.TERMINADO]:
		j.bloqueado = false
	await get_tree().create_timer(1.0).timeout
	volando = false


func _suelo(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 25, 0), p + Vector3(0, -5, 0), 1)
	q.exclude = [juego.jugador.get_rid()]
	var r: Dictionary = juego.jugador.get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or r.position.y > 0.8:
		return 0.05
	return r.position.y + 0.02


func _temblor(cam: Camera3D) -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(cam, "h_offset", randf_range(-0.04, 0.04), 0.04)
	tw.tween_property(cam, "h_offset", 0.0, 0.05)


func _ordinal(n: int) -> String:
	return ["primera", "segunda", "tercera", "cuarta", "quinta", "sexta", "séptima"][clampi(n - 1, 0, 6)] if n <= 7 else "enésima"
