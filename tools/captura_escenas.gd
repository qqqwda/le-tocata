extends SceneTree
## Fotos de las escenas de la tocata: atropello de Nico, borrachera, la foto de la Cata y la
## pareja del pasillo. Uso:
## godot --path . --resolution 854x480 -s res://tools/captura_escenas.gd -- salida=capturas/escenas

var salida := "capturas/escenas"
var juego: Node
var j: Node3D


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var cfg := root.get_node_or_null("Config")
	var antes: Dictionary = cfg.info_partida(3)
	cfg.slot = 3
	cfg.pendiente = {"punto": "noche", "lugar": "escenas", "plata": 4200, "alargador_nuevo": true,
		"cuaderno": false, "vecina_amiga": false, "bolsillo": []}
	change_scene_to_file("res://main.tscn")
	await create_timer(5.0).timeout
	juego = current_scene.get_node("Juego")
	j = juego.jugador

	# 1. La pareja en el pasillo.
	juego.escenas._llega_pareja()
	_poner(Vector3(4.75, 0.05, -5.6), Vector3(4.75, 1.4, -2.2))
	await create_timer(1.5).timeout
	await _foto("pareja")

	# 2. La foto de la Cata.
	juego.escenas._llega_cata()
	var cata: Node3D = juego.escenas.cata
	cata.ir_a([])
	cata.global_position = Vector3(2.0, 0, 6.0)
	_poner(Vector3(2.0, 0.05, 4.0), Vector3(2.0, 1.5, 6.0))
	await create_timer(1.0).timeout
	var tex: Texture2D = await juego.escenas._sacar_foto()
	juego.hud.foto(tex)
	tex.get_image().save_png(ProjectSettings.globalize_path("res://%s/foto_cata.png" % salida))
	await create_timer(0.8).timeout
	await _foto("foto_en_hud")
	juego.hud.foto(null)

	# 3. Borrachera.
	juego.borrachera.nivel = 3.2
	_poner(Vector3(2.5, 0.05, 9.0), Vector3(0.0, 1.5, 2.0))
	await create_timer(2.0).timeout
	await _foto("curado")
	juego.borrachera.nivel = 0.0
	await create_timer(0.5).timeout

	# 4. Atropello: Nico en la calle, la micro encima.
	_poner(Vector3(0.0, 0.05, -13.4), Vector3(-10.0, 1.5, -13.4))
	var micro: Node3D = null
	for m in current_scene.find_children("*", "AnimatableBody3D", true, false):
		if m.get_script() == juego.atropello.MICRO:
			micro = m
	micro._andando = true
	micro.visible = true
	micro._dir = 1.0
	micro.rotation.y = 0.0
	micro.position = Vector3(-7.0, 0, -13.4)
	micro._vel_actual = 8.5
	await create_timer(0.25).timeout
	for i in 22:
		await create_timer(0.25).timeout
		await _foto("atropello_%02d" % i)

	if antes.is_empty():
		cfg.borrar_partida(3)
	else:
		cfg.guardar_partida(antes, 3)
	quit()


func _poner(pos: Vector3, mirar: Vector3) -> void:
	j.global_position = pos
	var d := mirar - (pos + Vector3(0, 1.6, 0))
	j.rotation.y = atan2(-d.x, -d.z)
	j.get_node("Cabeza").rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func _foto(nombre: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [salida, nombre]))
