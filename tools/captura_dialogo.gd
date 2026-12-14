extends SceneTree
## Saca fotos de la caja de diálogo (una línea con nombre, una narración y una elección).
## Uso: godot --path . --resolution 1280x720 -s res://tools/captura_dialogo.gd -- salida=capturas/dialogo

var salida := "capturas/dialogo"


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
	cfg.pendiente = {"punto": "noche", "lugar": "diálogo", "plata": 4200, "alargador_nuevo": true,
		"cuaderno": false, "vecina_amiga": false, "bolsillo": []}
	change_scene_to_file("res://main.tscn")
	await create_timer(5.0).timeout
	var juego := current_scene.get_node("Juego")
	var hud: Node = juego.hud
	hud.hablar("Abuela", "Siéntate, mijo. Te guardé un pan con palta antes de que lleguen tus amigos.")
	await create_timer(3.0).timeout
	await _foto("linea_abuela")
	hud.saltar()
	hud.saltar()
	await create_timer(0.3).timeout
	hud.hablar("", "La radio de la pieza del fondo está prendida. Nadie la prendió.")
	await create_timer(3.0).timeout
	await _foto("narracion")
	hud.saltar()
	hud.saltar()
	await create_timer(0.3).timeout
	hud.elegir(["Hoy va a ser distinto.", "A mí tampoco.", "(No decir nada)"])
	await create_timer(0.5).timeout
	await _foto("eleccion")
	if antes.is_empty():
		cfg.borrar_partida(3)
	else:
		cfg.guardar_partida(antes, 3)
	quit()


func _foto(nombre: String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [salida, nombre]))
