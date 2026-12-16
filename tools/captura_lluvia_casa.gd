extends SceneTree
## Revisa que la lluvia de la Noche 2 no caiga dentro de la casa: abre la tocata del living con
## lluvia y saca fotos desde la cocina, el pasillo, el living y la puerta del patio.
## Uso: godot --path . --resolution 640x480 -s res://tools/captura_lluvia_casa.gd -- salida=capturas/lluvia_casa

var salida := "capturas/lluvia_casa"


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var cfg := root.get_node("Config")
	cfg.pendiente = {"punto": "n2_tocata", "noche": 2, "atajo": true, "alargador_nuevo": true}
	cfg.abrir_juego(self)
	await create_timer(4.0).timeout
	var j: CharacterBody3D = current_scene.get_node("Jugador")
	var vistas := {
		"cocina": [Vector3(2.8, 2.0, -3.4), Vector3(0.8, 1.2, -0.2)],
		"puerta_patio": [Vector3(0.8, 2.0, -2.2), Vector3(0.8, 1.2, 3.0)],
		"pasillo": [Vector3(-0.6, 2.0, -0.6), Vector3(-0.6, 1.2, -5.0)],
		"living_a_la_calle": [Vector3(-1.8, 2.0, -6.4), Vector3(0.0, 1.4, -11.0)],
		"pieza_fondo": [Vector3(-1.4, 2.0, -3.0), Vector3(-3.4, 1.2, -4.4)],
	}
	for nombre in vistas:
		var desde: Vector3 = vistas[nombre][0]
		var hacia: Vector3 = vistas[nombre][1]
		j.global_position = desde - Vector3(0, 1.6, 0)
		var d := hacia - desde
		j.rotation.y = atan2(-d.x, -d.z)
		(j.get_node("Cabeza") as Node3D).rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
		for i in 12:
			await process_frame
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [salida, nombre]))
		print("foto: ", nombre)
	quit()
