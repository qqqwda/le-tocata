extends SceneTree
## Fotos de la pantalla del fotolog (Noche 2): la foto de respaldo sola, el fotolog al abrir, a
## mitad de carga, con todas las firmas y bajando con scroll; al final lo cierra con E.
## No carga main.tscn: el fotolog tapa toda la pantalla y la foto de respaldo tiene mundo propio.
## Uso: godot --path . --resolution 640x480 -s res://tools/captura_fotolog.gd -- salida=capturas/fotolog [ventana=1708x960]
## `ventana=` cambia el tamaño de la ventana al partir (para probar pantallas anchas: 1708x960
## deja la vista en 854x480), porque Config puede volver a fijar el tamaño pedido con --resolution.
## Imprime FOTOLOG OK o FOTOLOG FALLÓ: ...

const Fotolog := preload("res://scripts/demo/fotolog.gd")

var salida := "capturas/fotolog"


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
		elif arg.begins_with("ventana="):
			var p := arg.substr(8).split("x")
			root.size = Vector2i(int(p[0]), int(p[1]))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var escena := Node.new()
	escena.name = "Vacia"
	root.add_child(escena)
	current_scene = escena
	await process_frame

	# 1. La foto de respaldo, sola.
	var tex: Texture2D = await Fotolog.foto_respaldo(escena)
	if tex == null:
		_fallo("foto_respaldo devolvió null")
		return
	tex.get_image().save_png(ProjectSettings.globalize_path("res://%s/foto_respaldo.png" % salida))

	# 2. El fotolog, abierto sin foto (tiene que generar la de respaldo él solo).
	var flog = Fotolog.new()
	escena.add_child(flog)
	var cerrado := [false]
	flog.cerrado.connect(func(): cerrado[0] = true)
	flog.abrir(null)
	await create_timer(0.5).timeout
	await _foto("1_abriendo")
	while flog.firmas_cargadas() < 3:
		await process_frame
	await _foto("2_cargando")
	var t := 0.0
	while not flog.listo and t < 40.0:
		await process_frame
		t += 1.0 / 60.0
	if not flog.listo:
		_fallo("no terminó de cargar")
		return
	await _foto("3_ultima_firma")
	await create_timer(7.0).timeout
	await _foto("4_todas_abajo")
	# Bajando con scroll desde arriba: S apretada medio segundo.
	flog._scroll = 0.0
	await create_timer(0.3).timeout
	await _foto("5_arriba")
	Input.action_press("mover_atras")
	await create_timer(0.9).timeout
	Input.action_release("mover_atras")
	await _foto("6_bajando")
	# Cierra con E.
	var e := InputEventKey.new()
	e.keycode = KEY_E
	e.physical_keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.8).timeout
	if not cerrado[0]:
		_fallo("E no cerró el fotolog")
		return
	print("FOTOLOG OK")
	quit()


func _fallo(motivo: String) -> void:
	print("FOTOLOG FALLÓ: " + motivo)
	quit(1)


func _foto(nombre: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [salida, nombre]))
