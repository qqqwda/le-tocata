extends SceneTree
## Mide FPS y draw calls desde puntos fijos, sin el director del demo.
## Uso: godot --path . --resolution 640x480 --disable-vsync -s res://tools/rendimiento.gd -- [gente=40] [cajas]
##   gente=N  pone N personas bailando en el patio (sin director no hay público).
##   cajas    usa el cuerpo de cajas (persona/cuerpo.gd) en vez del de Blender, para comparar.

const Asistente := preload("res://scripts/demo/asistente.gd")

const VISTAS := {
	"patio": [Vector3(2.5, 1.6, 11.5), Vector3(-0.5, 1.2, 4.0)],
	"calle": [Vector3(4.0, 1.6, -13.5), Vector3(30, 1.5, -14.5)],
	"enfrente": [Vector3(1, 1.6, -11.2), Vector3(0, 2.2, -24)],
}


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	print("GPU: ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_current_rendering_driver_name())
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
	for v in VISTAS:
		cam.look_at_from_position(VISTAS[v][0], VISTAS[v][1])
		await create_timer(3.0).timeout
		var t0 := Time.get_ticks_usec()
		for i in 60:
			await process_frame
		var ms := (Time.get_ticks_usec() - t0) / 60000.0
		print("RENDIMIENTO %s: %.1f ms/cuadro (%.0f fps), %d draw calls, %d objetos" % [v, ms, 1000.0 / ms,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	quit()
