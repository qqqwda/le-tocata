extends SceneTree
## Saca capturas del juego desde puntos de vista fijos, sin la lógica del demo.
## Uso (desde la carpeta del proyecto):
##   godot --path . -s res://tools/captura.gd -- salida=capturas/ahora horas=noche,atardecer vistas=calle,porton
## Sin "vistas" saca todas. Escribe <salida>/<hora>_<vista>.png y termina.

const VISTAS := {
	"galeria": [Vector3(-0.4, 1.45, 9.6), Vector3(-0.4, 1.15, 6.0)],
	"retrato": [Vector3(-1.1, 1.62, 7.05), Vector3(-1.1, 1.55, 6.0)],
	"plaza": [Vector3(-80.0, 1.7, -13.0), Vector3(-94.0, 1.0, 2.0)],
	"plaza_juegos": [Vector3(-96.0, 1.6, 3.0), Vector3(-104.0, 1.0, 9.0)],
	"fin_oeste": [Vector3(-60.0, 1.7, -14.0), Vector3(-130.0, 3.0, -14.5)],
	"fin_este": [Vector3(55.0, 1.7, -11.2), Vector3(130.0, 3.0, -14.5)],
	"esquina_este": [Vector3(75.0, 1.7, -12.5), Vector3(75.0, 1.0, -50.0)],
	"aerea_amplia": [Vector3(-60.0, 30.0, -50.0), Vector3(-85.0, 0.0, 0.0)],
	"living": [Vector3(0.3, 2.1, -5.6), Vector3(-1.6, 1.0, -9.6)],
	"pieza_abuela": [Vector3(1.4, 2.0, -5.0), Vector3(3.6, 1.0, -8.0)],
	"escalera": [Vector3(-1.5, 2.0, -9.4), Vector3(-5.15, 2.6, -5.0)],
	"living_ampliado": [Vector3(0.0, 2.0, -9.5), Vector3(-4.5, 1.0, -6.0)],
	"pieza_nico": [Vector3(-3.3, 4.9, -5.2), Vector3(-1.0, 3.6, -9.6)],
	"pieza_pato": [Vector3(-0.5, 4.9, -4.3), Vector3(-2.8, 3.4, -0.6)],
	"bano": [Vector3(-1.5, 2.1, -2.2), Vector3(-3.4, 1.0, -0.6)],
	"puerta_calle": [Vector3(0, 1.7, -13.0), Vector3(0, 1.3, -9.0)],
	"calle": [Vector3(2, 1.6, -16.5), Vector3(1, 2.2, -8)],
	"calle_este": [Vector3(6, 1.7, -13.8), Vector3(40, 2.0, -14.5)],
	"calle_oeste": [Vector3(-3, 1.7, -15.2), Vector3(-40, 2.0, -14.5)],
	"enfrente": [Vector3(1, 1.6, -11.2), Vector3(0, 2.2, -24)],
	"porton": [Vector3(4.75, 1.6, -12.8), Vector3(4.75, 1.3, -9)],
	"patio": [Vector3(0, 1.7, 12.5), Vector3(0, 1.4, 2)],
	"aerea": [Vector3(22, 16, -34), Vector3(2, 0, -8)],
	"cielo": [Vector3(0, 1.7, -13), Vector3(-30, 9, -60)],
	"escenario": [Vector3(2.9, 1.9, 4.3), Vector3(-0.5, 1.2, 1.3)],
	"publico": [Vector3(2.6, 1.5, 4.2), Vector3(-1.0, 1.0, 8.0)],
	"fila": [Vector3(6.6, 1.6, -13.4), Vector3(4.5, 1.0, -11.2)],
	"desde_botilleria": [Vector3(0.5, 1.7, -17.5), Vector3(-1.5, 2.6, -9.0)],
	"aerea_casa": [Vector3(-3.0, 18.0, -19.0), Vector3(-3.0, 0.0, -4.0)],
}

const Asistente := preload("res://scripts/demo/asistente.gd")


func _initialize() -> void:
	_correr.call_deferred()


func _argumentos() -> Dictionary:
	var a := {"salida": "capturas/ahora", "horas": "noche,atardecer", "vistas": ",".join(VISTAS.keys())}
	for arg in OS.get_cmdline_user_args():
		if arg == "gente":
			a["gente"] = true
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

	if args.has("gente"):
		_poner_gente(main)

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


## Público bailando, gente en la fila y la banda tocando (para revisar los NPCs).
func _poner_gente(main: Node) -> void:
	seed(7)
	var lugares := [Vector3(-1.5, 0, 5.0), Vector3(0.5, 0, 5.4), Vector3(-0.4, 0, 6.8), Vector3(1.4, 0, 8.0),
		Vector3(-2.6, 0, 7.4), Vector3(-1.2, 0, 9.0), Vector3(0.8, 0, 9.8), Vector3(-3.0, 0, 10.6)]
	if OS.get_cmdline_user_args().has("galeria"):
		# Una fila con todos los tipos, mirando a la cámara (vistas galeria y retrato).
		var estilos := [Asistente.Estilo.METALERO, Asistente.Estilo.PUNK, Asistente.Estilo.EMO, Asistente.Estilo.POLERON,
			Asistente.Estilo.NORMAL, Asistente.Estilo.ABUELA, Asistente.Estilo.VECINA, Asistente.Estilo.VENDEDOR, Asistente.Estilo.CARABINERO]
		for i in estilos.size():
			var g := Asistente.new()
			g.estilo = estilos[i]
			g.position = Vector3(-4.0 + i * 0.9, 0, 6.0)
			g.mirar_jugador = false
			if i == 2:
				g.mujer = true
			if i == 4:
				g.con_chela = true
			main.add_child(g)
		return
	for p in lugares:
		var a := Asistente.new()
		a.position = p
		a.bailando = true
		a.mirar_a = Vector3(0, 0, 1.6)
		a.rotation.y = PI
		a.color_ropa = [Color(0.12, 0.12, 0.14), Color(0.45, 0.1, 0.12), Color(0.2, 0.28, 0.45), Color(0.35, 0.33, 0.3)][randi() % 4]
		main.add_child(a)
	for i in 3:
		var a := Asistente.new()
		a.position = [Vector3(4.75, 0, -10.7), Vector3(4.75, 0, -11.5), Vector3(4.75, 0, -12.3)][i]
		a.rotation.y = 0.0
		a.paciencia = 10.0
		main.add_child(a)
	var banda := [[Asistente.Instrumento.BATERIA, Vector3(-0.6, 0.4, 0.2), Asistente.Estilo.POLERON, 0.0],
		[Asistente.Instrumento.GUITARRA, Vector3(0.2, 0.4, 2.0), Asistente.Estilo.METALERO, 0.0],
		[Asistente.Instrumento.BAJO, Vector3(-1.75, 0.4, 1.65), Asistente.Estilo.PUNK, 0.35]]
	for d in banda:
		var b := Asistente.new()
		b.instrumento = d[0]
		b.estilo = d[2]
		b.sin_interaccion = true
		b.tocando = true
		b.position = d[1]
		b.rotation.y = d[3]
		main.add_child(b)
