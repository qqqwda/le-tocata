extends SceneTree
## Prueba automática del demo completo: juega la Noche 1 sola (a velocidad x3) llamando a las
## mismas funciones que los interactuables, y saca capturas desde la cámara del jugador.
## Uso: godot --path . --resolution 640x480 -s res://tools/prueba.gd -- salida=capturas/prueba
## Termina con "PRUEBA OK" o "PRUEBA FALLÓ: ..." en la consola.

const VELOCIDAD := 3.0

var main: Node
var juego: Node
var jugador: CharacterBody3D
var salida := "capturas/prueba"
var _n := 0


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	juego = main.get_node("Juego")
	jugador = main.get_node("Jugador")
	Engine.time_scale = VELOCIDAD

	await _seg(10.0)
	_revisar(juego.fase == 1, "no llegó a PREPARACION")
	_mirar(Vector3(2.2, 1.6, -0.2), Vector3(3.7, 1.6, -1.2))
	await _foto("preparacion_cocina")
	juego._on_tablero()
	await _seg(1.0)
	juego._on_zapatilla()
	await _seg(1.0)
	_revisar(juego.banda.sonando, "la banda no suena tras enchufar")
	_mirar(Vector3(0.8, 1.6, 6.5), Vector3(0, 1.2, 1.5))
	await _foto("banda_probando")
	juego._on_porton()
	_revisar(juego.fase == 2, "no empezó la TOCATA")

	# Mirar la fila desde el pasillo y cobrar a medida que llegan.
	_mirar(Vector3(4.75, 1.6, -7.5), Vector3(4.75, 1.1, -11.5))
	var fotos_fila := false
	var t := 0.0
	while juego.fase == 2 and t < 140.0:
		await _seg(1.0)
		t += 1.0
		if juego.fila.size() >= 1 and not fotos_fila and t > 4.0:
			fotos_fila = true
			await _foto("fila_porton")
		if not juego.fila.is_empty() and int(t) % 3 == 0:
			var a = juego.fila[0]
			if not a.caminando():
				juego._cobrar(a)
		if not juego.luz and juego.tablero.activo:
			await _foto("corte_de_luz")
			juego._on_tablero()
		if juego.reclamos == 0 and t > 20.0 and t < 22.0:
			# Forzar un reclamo para ver a la vecina en la ventana.
			juego._reclamo()
			_mirar(Vector3(1.5, 1.7, 9.0), Vector3(8.3, 3.7, 6.8))
			await _foto("vecina_reclama")
			_mirar(Vector3(4.75, 1.6, -7.5), Vector3(4.75, 1.1, -11.5))
		if juego.ruido > 80.0 and juego.volumen_alto:
			juego._on_ampli()
		elif juego.ruido < 30.0 and not juego.volumen_alto:
			juego._on_ampli()
		if int(t) == 45:
			_mirar(Vector3(2.5, 1.6, 11.5), Vector3(-0.5, 1.2, 4.0))
			await _foto("tocata_publico")
			_rendimiento("patio")
			_mirar(Vector3(4.0, 1.6, -13.5), Vector3(30, 1.5, -14.5))
			await _foto("calle_de_noche")
			_rendimiento("calle")
			_mirar(Vector3(4.75, 1.6, -7.5), Vector3(4.75, 1.1, -11.5))
		if juego.flyer and is_instance_valid(juego.flyer):
			break
	_revisar(juego.plata > 0, "no se cobró ninguna entrada")
	_revisar(juego.flyer != null and is_instance_valid(juego.flyer), "no apareció el flyer (el cabro no llegó al escenario)")
	_mirar(Vector3(1.0, 1.6, 3.2), Vector3(1.0, 0.45, 0.95))
	await _foto("flyer_en_escenario")
	juego._recuerdo()
	await _seg(9.0)
	_mirar(Vector3(0.6, 1.6, 6.5), Vector3(0.2, 1.3, 2.0))
	await _foto("recuerdo")
	var espera := 0.0
	while juego.fase != 4 and espera < 60.0:
		await _seg(1.0)
		espera += 1.0
	_revisar(juego.fase == 4, "no llegó al FINAL")
	await _seg(3.0)
	_mirar(Vector3(0.6, 1.6, 6.5), Vector3(0.2, 1.3, 2.0))
	await _foto("final")
	print("PRUEBA OK — recaudado $", juego.plata)
	quit()


func _rendimiento(donde: String) -> void:
	print("RENDIMIENTO %s: %d fps, %d draw calls, %d objetos, %d nodos" % [donde,
		Performance.get_monitor(Performance.TIME_FPS),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])


func _revisar(cond: bool, msg: String) -> void:
	if not cond:
		printerr("PRUEBA FALLÓ: ", msg)


func _mirar(desde: Vector3, hacia: Vector3) -> void:
	# Mueve al jugador y orienta su cabeza (yaw en el cuerpo, pitch en la cabeza).
	jugador.global_position = desde - Vector3(0, 1.6, 0)
	jugador.velocity = Vector3.ZERO
	var d := hacia - desde
	jugador.rotation.y = atan2(-d.x, -d.z)
	var cabeza: Node3D = jugador.get_node("Cabeza")
	cabeza.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func _seg(s: float) -> void:
	await create_timer(s).timeout


func _foto(nombre: String) -> void:
	for i in 12:
		await process_frame
	_n += 1
	var ruta := ProjectSettings.globalize_path("res://%s/%02d_%s.png" % [salida, _n, nombre])
	root.get_texture().get_image().save_png(ruta)
	print("foto: ", ruta)
