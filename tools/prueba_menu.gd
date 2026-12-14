extends SceneTree
## Prueba el menú de inicio y las partidas guardadas, y saca capturas.
## Uso: godot --path . --resolution 640x480 -s res://tools/prueba_menu.gd -- salida=capturas/menu
## Termina con "MENU OK" o "MENU FALLÓ: ...".

var salida := "capturas/menu"
var _fallo := false


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var cfg := root.get_node_or_null("Config")
	_revisar(cfg != null, "no está el autoload Config")
	if cfg == null:
		_fin()
		return
	# Guardar en el slot 3 de prueba (se borra al final).
	var antes: Dictionary = cfg.info_partida(3)

	change_scene_to_file("res://escenas/menu.tscn")
	await _seg(3.0)
	await _foto("titulo")
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.physical_keycode = KEY_ENTER
	ev.pressed = true
	root.push_input(ev)
	await _seg(0.5)
	await _foto("menu_principal")
	current_scene._abrir_config()
	await _seg(0.5)
	await _foto("configuracion")

	# Cargar una partida en la once.
	cfg.slot = 3
	cfg.pendiente = {"punto": "noche", "lugar": "Noche 1 · La once (21:00)", "plata": 4200,
		"alargador_nuevo": true, "cuaderno": true, "vecina_amiga": false, "bolsillo": ["alargador nuevo", "cuaderno del Pato"]}
	change_scene_to_file("res://main.tscn")
	await _seg(5.0)
	var juego := current_scene.get_node("Juego")
	_revisar(juego.fase == 4, "la partida cargada no quedó en la once (fase %d)" % juego.fase)
	_revisar(juego.cuaderno and juego.alargador_nuevo, "no se cargaron las decisiones")
	await _foto("partida_cargada")
	juego.pausa.abrir()
	await _seg(0.4)
	await _foto("pausa")
	juego.pausa.cerrar()
	var guardada: Dictionary = cfg.info_partida(3)
	_revisar(guardada.get("punto", "") == "noche", "no se guardó el punto de control")
	if antes.is_empty():
		cfg.borrar_partida(3)
	else:
		cfg.guardar_partida(antes, 3)
	_fin()


func _fin() -> void:
	print("MENU OK" if not _fallo else "MENU FALLÓ (ver arriba)")
	quit(0 if not _fallo else 1)


func _revisar(cond: bool, msg: String) -> void:
	if not cond:
		_fallo = true
		print("MENU FALLÓ: ", msg)


func _seg(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _foto(nombre: String) -> void:
	for i in 6:
		await process_frame
	var ruta := ProjectSettings.globalize_path("res://%s/%s.png" % [salida, nombre])
	root.get_texture().get_image().save_png(ruta)
	print("foto: ", ruta)
