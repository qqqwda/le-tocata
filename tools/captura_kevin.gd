extends SceneTree
## Saca una secuencia de fotos del atropello del Kevin y su vuelo (cinemática).
## Uso: godot --path . --resolution 854x480 -s res://tools/captura_kevin.gd -- salida=capturas/kevin

var salida := "capturas/kevin"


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
	cfg.pendiente = {"punto": "noche", "lugar": "kevin", "plata": 4200, "alargador_nuevo": true,
		"cuaderno": false, "vecina_amiga": false, "bolsillo": []}
	change_scene_to_file("res://main.tscn")
	await create_timer(5.0).timeout
	var juego := current_scene.get_node("Juego")
	var j: Node3D = juego.jugador
	juego.pausa.set_process_unhandled_input(false)  # que un Esc no pause la captura
	j.global_position = Vector3(4.75, 0.1, -10.2)
	j.rotation.y = 0.0
	juego.absurdos._llega_colado()
	var a: Node3D = juego.absurdos.colado
	a.ir_a([])
	a.global_position = Vector3(7.0, 0, -13.4)
	juego.fila.erase(a)
	a.marca(false)
	juego.absurdos._en_la_calle(a)
	var t := 0.0
	var n := 0
	while t < 20.0:
		await create_timer(0.5).timeout
		t += 0.5
		await _foto("vuelo_%02d" % n)
		n += 1
	if antes.is_empty():
		cfg.borrar_partida(3)
	else:
		cfg.guardar_partida(antes, 3)
	quit()


func _foto(nombre: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [salida, nombre]))
