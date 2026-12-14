extends SceneTree
## Mide el parpadeo al caminar: mueve la cámara 2 cm por cuadro (como caminar despacio) y
## guarda la diferencia media entre cuadros seguidos. Un piso estable cambia poco y de forma
## pareja; el parpadeo (sombras que se arrastran, vértices que saltan) da picos.
## Uso: godot --path . --resolution 640x480 -s res://tools/parpadeo.gd -- salida=capturas/parpadeo
## Imprime "PARPADEO <vista>: media X, picos Y" y guarda el mapa de diferencias como PNG.

const RECORRIDOS := {
	"patio": [Vector3(-2.0, 1.6, 12.0), Vector3(-1.0, 1.6, 7.0), Vector3(-0.5, 0.3, 2.0)],
	"calle": [Vector3(2.0, 1.6, -11.2), Vector3(8.0, 1.6, -11.2), Vector3(14.0, 0.2, -12.0)],
	"pasillo": [Vector3(4.75, 1.6, -9.0), Vector3(4.75, 1.6, -4.0), Vector3(4.75, 0.3, 2.0)],
	# Girar la cabeza en el patio, bajo las guirnaldas: aquí se notaban las sombras raras.
	"giro_patio": [Vector3(0.5, 1.6, 8.0), Vector3(0.5, 1.6, 8.0), Vector3(-3.0, 0.8, 5.0), Vector3(0.12, 0, 0.0)],
	"casa": [Vector3(0.3, 2.0, -5.6), Vector3(-1.0, 2.0, -6.6), Vector3(-1.6, 1.0, -9.6)],
}
const CUADROS := 40


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var salida := "capturas/parpadeo"
	var hora := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
		if arg == "atardecer":
			hora = 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var main: Node = load("res://main.tscn").instantiate()
	var juego := main.get_node_or_null("Juego")
	if juego:
		main.remove_child(juego)
		juego.free()
	root.add_child(main)
	main.get_node("Ambiente").hora = hora
	var post := (main.get_node("Ambiente/Post_Proceso/Filtro") as ColorRect).material as ShaderMaterial
	post.set_shader_parameter("grano", 0.0)
	main.get_node("Jugador").process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 75.0
	main.add_child(cam)
	cam.make_current()
	for nombre in RECORRIDOS:
		var r: Array = RECORRIDOS[nombre]
		var desde: Vector3 = r[0]
		var hasta: Vector3 = r[1]
		var mirar: Vector3 = r[2]
		var paso := (hasta - desde).normalized() * 0.02
		var giro: Vector3 = r[3] if r.size() > 3 else Vector3.ZERO
		cam.look_at_from_position(desde, mirar)
		for i in 30:
			await process_frame
		var anterior: Image = null
		var suma := PackedFloat32Array()
		var w := 0
		var h := 0
		var medias: Array[float] = []
		for f in CUADROS:
			cam.look_at_from_position(desde + paso * f, mirar + paso * f + giro * f)
			await process_frame
			await process_frame
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if anterior:
				if suma.is_empty():
					w = img.get_width()
					h = img.get_height()
					suma.resize(w * h)
				var total := 0.0
				var a := img.get_data()
				var b := anterior.get_data()
				for y in range(0, h, 2):
					for x in range(0, w, 2):
						var k := (y * w + x) * 3
						var d := (absf(a[k] - b[k]) + absf(a[k + 1] - b[k + 1]) + absf(a[k + 2] - b[k + 2])) / 765.0
						suma[y * w + x] += d
						total += d
				medias.append(total / (w * h / 4.0))
			anterior = img
		medias.sort()
		var media := 0.0
		for m in medias:
			media += m
		media /= medias.size()
		# Umbral medido después de apagar el snapping del mundo y arreglar las calcomanías (ver
		# CLAUDE.md): si una vista lo pasa, algo volvió a pelear con el piso o a temblar.
		var estado := "OK" if media < 0.0145 else "ALERTA (revisa z-fighting, snapping o sombras)"
		print("PARPADEO %s: media %.4f, peor %.4f -> %s" % [nombre, media, medias[medias.size() - 1], estado])
		# Mapa de diferencias acumuladas (blanco = mucho cambio entre cuadros).
		var mapa := Image.create(w, h, false, Image.FORMAT_L8)
		for y in range(0, h, 2):
			for x in range(0, w, 2):
				var v := clampf(suma[y * w + x] / CUADROS * 6.0, 0.0, 1.0)
				for dy in 2:
					for dx in 2:
						mapa.set_pixel(x + dx, y + dy, Color(v, v, v))
		mapa.save_png(ProjectSettings.globalize_path("res://%s/%s_diferencia.png" % [salida, nombre]))
		anterior.save_png(ProjectSettings.globalize_path("res://%s/%s_cuadro.png" % [salida, nombre]))
	quit()
