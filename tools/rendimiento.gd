extends SceneTree
## Mide FPS y draw calls desde puntos fijos, sin el director del demo.
## Uso: godot --path . --resolution 640x480 -s res://tools/rendimiento.gd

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
