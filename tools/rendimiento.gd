extends SceneTree
## Mide FPS y draw calls desde puntos fijos, sin el director del demo.
## Uso: godot --path . --resolution 640x480 --disable-vsync -s res://tools/rendimiento.gd -- [gente=40] [cajas]
##   gente=N  pone N personas bailando en el patio (sin director no hay público).
##   cajas    usa el cuerpo de cajas (persona/cuerpo.gd) en vez del de Blender, para comparar.
##   noche=2  la Noche 2 en plena tocata (con su director: lluvia, luces del living y los Picaflores
##            tocando), con gente=N personas bailando adentro de la casa (living, pasillo y cocina;
##            18 por defecto). Mide desde el living, la cocina, el pasillo y la calle con lluvia.
##   noche=1  lo mismo con la Noche 1 (atajo de la tocata, gente en el patio): la base justa para
##            comparar con noche=2, porque las vistas de arriba van sin director.

const Asistente := preload("res://scripts/demo/asistente.gd")

const VISTAS := {
	"patio": [Vector3(2.5, 1.6, 11.5), Vector3(-0.5, 1.2, 4.0)],
	"calle": [Vector3(4.0, 1.6, -13.5), Vector3(30, 1.5, -14.5)],
	"enfrente": [Vector3(1, 1.6, -11.2), Vector3(0, 2.2, -24)],
}
const VISTAS_N2 := {
	"living": [Vector3(0.3, 2.0, -9.4), Vector3(-2.0, 1.2, -5.8)],
	"cocina": [Vector3(2.2, 2.0, -0.6), Vector3(0.6, 1.0, -3.0)],
	"pasillo": [Vector3(-0.6, 2.0, -1.0), Vector3(-0.8, 1.2, -6.5)],
	"calle_lluvia": [Vector3(4.0, 1.6, -13.5), Vector3(-2.0, 2.0, -9.5)],
}


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	print("GPU: ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_current_rendering_driver_name())
	for n in [1, 2]:
		if OS.get_cmdline_user_args().has("noche=%d" % n):
			await _con_director(n)
			quit()
			return
	var main: Node = load("res://main.tscn").instantiate()
	var juego := main.get_node_or_null("Juego")
	if juego:
		main.remove_child(juego)
		juego.free()
	root.add_child(main)
	main.get_node("Jugador").process_mode = Node.PROCESS_MODE_DISABLED
	# Config aplica el vsync y el límite de fps guardados: aquí se miden sin tope.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var gente := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("gente="):
			gente = int(arg.substr(6))
	Asistente.usar_modelo = not OS.get_cmdline_user_args().has("cajas")
	seed(11)
	for i in gente:
		var a := Asistente.new()
		a.position = Vector3(-4.0 + (i % 8) * 1.0, 0, 4.5 + (i / 8) * 1.1)
		a.bailando = true
		a.rotation.y = PI
		main.add_child(a)
	if gente > 0:
		print("personas: %d (%s)" % [gente, "Blender" if Asistente.usar_modelo else "cajas"])
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.make_current()
	await _medir(cam, VISTAS)
	quit()


## Por vista: ms por cuadro (reloj), y el desglose promedio de la GPU, el render en la CPU y los
## scripts (_process) y la física, para saber qué pesa. Si hay otro Godot usando la GPU, el reloj
## y la GPU salen inflados: compara siempre contra una medición de la Noche 1 hecha al lado.
func _medir(cam: Camera3D, vistas: Dictionary) -> void:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for v in vistas:
		cam.look_at_from_position(vistas[v][0], vistas[v][1])
		await create_timer(3.0).timeout
		var gpu := 0.0
		var cpu := 0.0
		var scripts := 0.0
		var fisica := 0.0
		var t0 := Time.get_ticks_usec()
		for i in 60:
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			scripts += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			fisica += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var ms := (Time.get_ticks_usec() - t0) / 60000.0
		print("RENDIMIENTO %s: %.1f ms/cuadro (%.0f fps), %d draw calls, %d objetos | gpu %.1f, render cpu %.1f, scripts %.1f, física %.1f ms" % [
			v, ms, 1000.0 / ms,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			gpu / 60.0, cpu / 60.0, scripts / 60.0, fisica / 60.0])


## La tocata con su director, como la abren tocata.bat y noche2.bat tocata, con la gente puesta.
func _con_director(noche: int) -> void:
	var gente := 18
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("gente="):
			gente = int(arg.substr(6))
	Asistente.usar_modelo = not OS.get_cmdline_user_args().has("cajas")
	var cfg := root.get_node_or_null("Config")
	if noche == 2:
		cfg.pendiente = {"punto": "n2_tocata", "noche": 2, "atajo": true, "lugar": "Rendimiento", "plata": 9000,
			"alargador_nuevo": true, "cuaderno": true, "vecina_amiga": true, "rata_trato": 1, "cata_foto": false}
	else:
		cfg.pendiente = {"punto": "tocata", "lugar": "Rendimiento", "plata": 5000}
	var main: Node = load("res://main.tscn").instantiate()
	var juego: Node = main.get_node("Juego")
	if noche == 2:
		juego.set_script(load("res://scripts/demo/noche2.gd"))
	root.add_child(main)
	current_scene = main
	juego.hud.auto_avanzar = true
	await create_timer(1.0).timeout
	main.get_node("Jugador").process_mode = Node.PROCESS_MODE_DISABLED
	# Que no llegue nadie más mientras se mide: la cuenta de personas queda fija.
	juego._llegadas_hechas = 1000
	juego.absurdos.set_process(false)
	juego.escenas.set_process(false)
	for k in ["_evento_jauria", "_evento_cata", "_evento_kevin"]:
		juego.set(k, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var lugares: Array = []
	var centro: Vector3 = juego.ESCENARIO
	if noche == 2:
		lugares.append_array(juego.mudanza.LUGARES_LIVING)
		lugares.append_array(juego.mudanza.LUGARES_PASILLO)
		lugares.append_array(juego.mudanza.LUGARES_COCINA)
		centro = juego._centro_escenario()
	else:
		lugares.append_array(juego.LUGARES)
		for i in 12:  # más allá de los 16 lugares, una fila más atrás
			lugares.append(juego.LUGARES[i] + Vector3(0.45, 0, 0.5))
	seed(11)
	for i in mini(gente, lugares.size()):
		var a := Asistente.new()
		a.position = lugares[i]
		a.bailando = true
		main.add_child(a)
		a.look_at_from_position(a.position, centro * Vector3(1, 0, 1) + Vector3(0, a.position.y, 0), Vector3.UP, true)
	var personas := 0
	for n in main.find_children("*", "", true, false):
		if n is Asistente:
			personas += 1
	var luces := 0
	for l in main.find_children("*", "Light3D", true, false):
		if l.is_visible_in_tree():
			luces += 1
	print("NOCHE %d · tocata: %d puestas, %d personas en total (banda y calle incluidas), %d luces prendidas, lluvia %s" % [
		noche, mini(gente, lugares.size()), personas, luces, "sí" if juego.lluvia.sonando else "no"])
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.make_current()
	await _medir(cam, VISTAS_N2 if noche == 2 else VISTAS)
