extends SceneTree
## Fotos del recuerdo de la Noche 2 (2001, desde la botillería) sin jugar toda la noche:
## carga la Noche 2, pasa directo al apagón y al recuerdo, saca fotos y mide el brillo medio.
## Uso: godot --path . --resolution 640x480 -s res://tools/captura_recuerdo_n2.gd -- salida=capturas/recuerdo_n2
## Imprime "BRILLO <foto> media=.. p90=.." por foto y "RECUERDO N2 OK" al final.

var main: Node
var juego: Node
var salida := "capturas/recuerdo_n2"
var _n := 0


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	main = load("res://main.tscn").instantiate()
	juego = main.get_node("Juego")
	juego.set_script(load("res://scripts/demo/noche2.gd"))
	juego.rapido = true
	juego._retomar = {"alargador_nuevo": true, "cuaderno": true, "vecina_amiga": true, "tomadas": 0,
		"rata_trato": 1, "cata_foto": false, "plata": 9000}
	root.add_child(main)
	current_scene = main
	juego.hud.auto_avanzar = true
	while juego.fase != juego.Fase.TARDE:
		await _seg(0.25)
	juego.ambiente.hora = 1
	juego._empezar_apagon()
	await _seg(1.0)
	juego.hud.escala_tiempo = 1.0
	juego._recuerdo()
	while float(juego.post.get_shader_parameter("saturacion")) != 0.0:
		await process_frame
	var medias: Array[float] = []
	for k in 6:
		await _seg(0.9)
		medias.append(await _foto("recuerdo_%d" % k))
	medias.sort()
	print("BRILLO mediana=%.1f" % medias[medias.size() / 2])
	print("RECUERDO N2 OK")
	quit(0)


func _seg(s: float) -> void:
	await create_timer(s).timeout


## Guarda la foto y devuelve el brillo medio (0..255, sin contar la caja de diálogo).
func _foto(nombre: String) -> float:
	for i in 6:
		await process_frame
	_n += 1
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://%s/%02d_%s.png" % [salida, _n, nombre]))
	# Solo la mitad de arriba: abajo va la caja de diálogo.
	var suma := 0.0
	var valores: Array[float] = []
	var w := img.get_width()
	var h := img.get_height() / 2
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var v := img.get_pixel(x, y).get_luminance() * 255.0
			suma += v
			valores.append(v)
	valores.sort()
	var media := suma / valores.size()
	print("BRILLO %s media=%.1f p90=%.1f" % [nombre, media, valores[int(valores.size() * 0.9)]])
	return media
