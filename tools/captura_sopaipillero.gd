extends SceneTree
## Revisa cómo se va el sopaipillero cuando empieza a llover en la Noche 2: lo sigue con fotos
## desde la vereda de la casa, anota dónde desaparece y si en ese momento se le veía.
## Segunda pasada: Nico lo espera en la esquina, y el sopaipillero no debe desaparecer frente a él.
## Uso: godot --path . --resolution 640x480 -s res://tools/captura_sopaipillero.gd -- salida=capturas/sopaipillero
## Imprime "SOPAIPILLERO OK" o "SOPAIPILLERO FALLÓ: ...".

var main: Node
var juego: Node
var jugador: Node3D
var calle: Node
var salida := "capturas/sopaipillero"
var _n := 0
var _fallo := false


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	main = load("res://main.tscn").instantiate()
	juego = main.get_node("Juego")
	juego.set_script(load("res://scripts/demo/noche2.gd"))
	juego.rapido = true
	juego._retomar = {"alargador_nuevo": true, "cuaderno": true, "vecina_amiga": true, "tomadas": 0,
		"rata_trato": 1, "cata_foto": false, "plata": 9000}
	root.add_child(main)
	current_scene = main
	juego.hud.auto_avanzar = true
	jugador = main.get_node("Jugador")
	while juego.fase != juego.Fase.TARDE:
		await _seg(0.25)
	calle = main.get_node("Gente_Calle")
	await _seg(3.5)
	juego.jugador.bloqueado = true

	# 1) Desde la vereda de la casa, mirando hacia el poniente por la calle.
	var s: Node3D = calle._gente["sopaipillero"]
	_mirar(Vector3(2.0, 1.6, -13.0), Vector3(-40.0, 1.2, -18.0))
	calle._estado_n2("lluvia")
	_revisar(calle._yendo.has("sopaipillero"), "el sopaipillero no se fue")
	Engine.time_scale = 4.0
	var ultima := s.position
	var t := 0.0
	while calle._yendo.has("sopaipillero") and t < 200.0:
		await _seg(1.0)
		t += 1.0
		ultima = s.position
		if s.visible:
			_mirar_a(s.global_position + Vector3(0, 1.2, 0))
			await _foto("se_va_%03d" % int(t))
	Engine.time_scale = 1.0
	_revisar(not s.visible, "el sopaipillero sigue visible al terminar")
	_revisar(not calle._props["sopaipillas"].visible, "el carro sigue visible")
	print("  desaparece en (%.1f, %.1f), a %.1f m de Nico" % [ultima.x, ultima.z, ultima.distance_to(jugador.global_position)])
	_revisar(ultima.x < -72.0 and ultima.z < -30.0, "no dobló la esquina")
	# ¿Se veía desde la casa cuando desapareció? Un rayo desde los ojos de Nico.
	var ojos := jugador.global_position + Vector3(0, 1.6, 0)
	var q := PhysicsRayQueryParameters3D.create(ojos, ultima + Vector3(0, 1.2, 0))
	var choque := jugador.get_world_3d().direct_space_state.intersect_ray(q)
	print("  ¿tapado al desaparecer? ", "sí, por " + str(choque.collider.get_parent().name) + "/" + str(choque.collider.name) if not choque.is_empty() else "no")
	_revisar(not choque.is_empty(), "desaparece a la vista de Nico")

	# 2) Nico lo espera en la esquina: tiene que seguir caminando, no esfumarse delante.
	calle._yendo.clear()
	calle._mostrar("sopaipillero", true)
	calle._props["sopaipillas"].visible = true
	s.position = Vector3(-60.0, 0.04, -17.7)
	_mirar(Vector3(-73.0, 1.6, -22.0), Vector3(-73.2, 1.2, -30.0))
	calle._irse("sopaipillero")
	Engine.time_scale = 4.0
	while s.position.z > -34.5 + 0.1 or s.position.x > -73.0:
		await _seg(0.5)
	await _seg(1.0)
	_revisar(s.visible and calle._yendo.has("sopaipillero"), "desapareció con Nico al lado")
	_mirar_a(s.global_position + Vector3(0, 1.0, 0))
	await _foto("sigue_de_largo")
	Engine.time_scale = 1.0
	print("SOPAIPILLERO OK" if not _fallo else "SOPAIPILLERO FALLÓ (ver arriba)")
	quit(0 if not _fallo else 1)


func _revisar(cond: bool, msg: String) -> void:
	if not cond:
		_fallo = true
		print("SOPAIPILLERO FALLÓ: ", msg)


func _seg(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _mirar(desde: Vector3, hacia: Vector3) -> void:
	jugador.global_position = desde - Vector3(0, 1.6, 0)
	_mirar_a(hacia)


func _mirar_a(hacia: Vector3) -> void:
	var d := hacia - (jugador.global_position + Vector3(0, 1.6, 0))
	jugador.rotation.y = atan2(-d.x, -d.z)
	var cab := jugador.get_node_or_null("Cabeza") as Node3D
	if cab:
		cab.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func _foto(nombre: String) -> void:
	for i in 4:
		await process_frame
	_n += 1
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%02d_%s.png" % [salida, _n, nombre]))
