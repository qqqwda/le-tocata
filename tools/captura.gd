extends SceneTree
## Saca capturas del juego desde puntos de vista fijos, sin la lógica del demo.
## Uso (desde la carpeta del proyecto):
##   godot --path . -s res://tools/captura.gd -- salida=capturas/ahora horas=noche,atardecer vistas=calle,porton
## Sin "vistas" saca todas. Escribe <salida>/<hora>_<vista>.png y termina.

const VISTAS := {
	"calle": [Vector3(2, 1.6, -16.5), Vector3(1, 2.2, -8)],
	"calle_este": [Vector3(6, 1.7, -13.8), Vector3(40, 2.0, -14.5)],
	"calle_oeste": [Vector3(-3, 1.7, -15.2), Vector3(-40, 2.0, -14.5)],
	"enfrente": [Vector3(1, 1.6, -11.2), Vector3(0, 2.2, -24)],
	"porton": [Vector3(4.75, 1.6, -12.8), Vector3(4.75, 1.3, -9)],
	"patio": [Vector3(0, 1.7, 12.5), Vector3(0, 1.4, 2)],
	"aerea": [Vector3(22, 16, -34), Vector3(2, 0, -8)],
	"cielo": [Vector3(0, 1.7, -13), Vector3(-30, 9, -60)],
}


func _initialize() -> void:
	_correr.call_deferred()


func _argumentos() -> Dictionary:
	var a := {"salida": "capturas/ahora", "horas": "noche,atardecer", "vistas": ",".join(VISTAS.keys())}
	for arg in OS.get_cmdline_user_args():
		var partes := arg.split("=", true, 1)
		if partes.size() == 2:
			a[partes[0]] = partes[1]
	return a


func _correr() -> void:
	var args := _argumentos()
	var salida := ProjectSettings.globalize_path("res://" + args["salida"])
	DirAccess.make_dir_recursive_absolute(salida)

	var main: Node = load("res://main.tscn").instantiate()
	var juego := main.get_node_or_null("Juego")
	if juego:
		main.remove_child(juego)
		juego.free()
	root.add_child(main)
	var jugador := main.get_node_or_null("Jugador")
	if jugador:
		jugador.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 300.0
	main.add_child(cam)
	cam.make_current()

	var ambiente := main.get_node("Ambiente")
	for hora in str(args["horas"]).split(",", false):
		ambiente.hora = 1 if hora == "noche" else 0
		for vista in str(args["vistas"]).split(",", false):
			if not VISTAS.has(vista):
				printerr("Vista desconocida: ", vista)
				continue
			cam.look_at_from_position(VISTAS[vista][0], VISTAS[vista][1])
			for i in 40:
				await process_frame
			var img := root.get_texture().get_image()
			var ruta := "%s/%s_%s.png" % [salida, hora, vista]
			img.save_png(ruta)
			print("captura: ", ruta)
	quit()
