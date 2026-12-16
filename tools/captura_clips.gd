extends SceneTree
## Tira de cuadros de cada clip de modelos/personas/*.glb: 6 momentos del ciclo. Filas: hombre de
## lado, hombre de frente, mujer de lado, mujer de frente. Escribe <salida>/<clip>.png. Uso:
## godot --path . --resolution 960x480 --disable-vsync --always-on-top -s res://tools/captura_clips.gd -- salida=capturas/clips [clips=caminar,hablar] [espalda]

const CUADROS := 6

var salida := "capturas/clips"
var solo: PackedStringArray = []
var espalda := false  # la fila "de frente" muestra la espalda


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and kv[0] == "salida":
			salida = kv[1]
		elif arg == "espalda":
			espalda = true
		elif kv.size() == 2 and kv[0] == "clips":
			solo = kv[1].split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(salida))
	_correr.call_deferred()


func _correr() -> void:
	var mundo := Node3D.new()
	root.add_child(mundo)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.17, 0.2)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	mundo.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.6, 0)
	mundo.add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.2
	cam.position = Vector3(3.0, 1.0, 8.0)
	mundo.add_child(cam)
	cam.current = true

	var filas := []
	for archivo in ["hombre", "mujer"]:
		var escena: PackedScene = load("res://modelos/personas/%s.glb" % archivo)
		for vista in [0, 1]:
			for i in CUADROS:
				var m := escena.instantiate()
				mundo.add_child(m)
				var fila: int = vista + (0 if archivo == "hombre" else 2)
				m.position = Vector3(i * 0.95, (3 - fila) * 2.0, 0)
				m.rotation.y = PI * 0.5 if vista == 0 else (PI if espalda else 0.0)
				m.scale = Vector3.ONE * 0.9
				filas.append([m, i])
	cam.position = Vector3((CUADROS - 1) * 0.95 * 0.5, 3.9, 8.0)
	cam.size = 8.2
	var ap: AnimationPlayer = (filas[0][0] as Node).find_children("*", "AnimationPlayer", true, false)[0]
	var nombres := ap.get_animation_list()
	for clip in nombres:
		if not solo.is_empty() and not solo.has(clip):
			continue
		for par in filas:
			var a: AnimationPlayer = (par[0] as Node).find_children("*", "AnimationPlayer", true, false)[0]
			a.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			a.play(clip)
			a.seek(a.current_animation_length * float(par[1]) / CUADROS, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(salida.path_join("%s.png" % clip))
		print("clip ", clip)
	quit()
