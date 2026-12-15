extends SceneTree
## Fotos de las señales de ruido (niveles 1, 2 y 3 y después de un reclamo).
## Uso: godot --path . --resolution 854x480 -s res://tools/captura_ruido.gd -- salida=capturas/ruido

var salida := "capturas/ruido"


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
	cfg.pendiente = {"punto": "noche", "lugar": "ruido", "plata": 4200, "alargador_nuevo": true,
		"cuaderno": false, "vecina_amiga": false, "bolsillo": []}
	change_scene_to_file("res://main.tscn")
	await create_timer(5.0).timeout
	var juego := current_scene.get_node("Juego")
	var j: Node3D = juego.jugador
	juego.fase = juego.Fase.TOCATA
	juego.luz = true
	juego.enchufado = true
	juego._actualizar_musica()
	juego.hud.mostrar_stats(true)
	j.global_position = Vector3(2.5, 0.05, 8.5)
	j.rotation.y = 0.35
	for n in [["1_luz_vecina", 60.0], ["2_peligro", 78.0], ["3_critico", 93.0]]:
		juego.ruido = n[1]
		await create_timer(1.2).timeout
		await _foto(n[0])
	juego._reclamo()
	await create_timer(1.0).timeout
	await _foto("4_reclamo")
	if antes.is_empty():
		cfg.borrar_partida(3)
	else:
		cfg.guardar_partida(antes, 3)
	quit()


func _foto(nombre: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [salida, nombre]))
