extends SceneTree
## Fotos de las señales de tarea (flechas verdes): basura, tarro, flyers y postes.
## Uso: godot --path . --resolution 854x480 -s res://tools/captura_senales.gd -- salida=capturas/senales

var salida := "capturas/senales"
var juego: Node
var j: Node3D


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var cfg := root.get_node_or_null("Config")
	var antes: Dictionary = cfg.info_partida(3)
	cfg.slot = 3
	cfg.pendiente = {"punto": "tarde", "lugar": "senales", "plata": 12000, "alargador_nuevo": false,
		"cuaderno": false, "vecina_amiga": false, "bolsillo": []}
	change_scene_to_file("res://main.tscn")
	await create_timer(6.0).timeout
	juego = current_scene.get_node("Juego")
	j = juego.jugador
	juego.hud.auto_avanzar = true
	await create_timer(4.0).timeout
	juego.pan_entregado = true
	juego.sillas_puestas = 6

	# Basura por recoger en el patio.
	_poner(Vector3(4.75, 0.05, -1.0), Vector3(0.0, 0.0, 8.0))
	await create_timer(1.0).timeout
	await _foto("1_basura")
	# Con la bolsa en la mano: el tarro.
	for k in juego.BASURA.size():
		if juego.inter.has("basura_%d" % k):
			juego._on_basura(k)
	await create_timer(0.5).timeout
	for n in current_scene.get_tree().get_nodes_in_group("cargables"):
		juego._tomar(n, "basura")
	_poner(Vector3(4.75, 0.05, -6.0), Vector3(-1.7, 0.5, -10.5))
	await create_timer(1.0).timeout
	await _foto("2_tarro")
	juego._on_tarro()
	await create_timer(1.0).timeout
	# Flyers en la mesa.
	_poner(Vector3(4.6, 0.05, 2.5), Vector3(3.4, 0.8, 6.5))
	await create_timer(1.0).timeout
	await _foto("3_flyers")
	juego._on_tomar_flyers()
	_poner(Vector3(2.0, 0.05, -12.0), Vector3(0.0, 1.5, -18.5))
	await create_timer(1.0).timeout
	await _foto("4_postes")
	# El poste de la oveja, de cerca.
	juego._flyer_pegado(0)
	_poner(Vector3(-1.2, 0.05, -17.4), Vector3(0.0, 1.75, -18.6))
	await create_timer(0.8).timeout
	await _foto("4b_oveja")
	_poner(Vector3(-42.8, 0.05, -17.4), Vector3(-44.0, 1.7, -18.6))
	await create_timer(0.8).timeout
	await _foto("4c_flyer_pegado")
	# Las chelas (Baltazar) en la vereda y una lata en la mano.
	juego.chelas_compradas = true
	juego._cargable("pack", Vector3(3.3, 0, -18.3), 0.0)
	_poner(Vector3(3.3, 0.05, -17.2), Vector3(3.3, 0.3, -18.3))
	await create_timer(1.0).timeout
	await _foto("5_pack")
	var lata: Node3D = juego._visual_carga("lata")
	juego.main.add_child(lata)
	j.tomar(lata)
	juego._carga_tipo = "lata"
	_poner(Vector3(2.0, 0.05, 8.0), Vector3(0.0, 1.0, 2.0))
	await create_timer(1.0).timeout
	await _foto("6_lata")

	if antes.is_empty():
		cfg.borrar_partida(3)
	else:
		cfg.guardar_partida(antes, 3)
	quit()


func _poner(pos: Vector3, mirar: Vector3) -> void:
	j.global_position = pos
	var d := mirar - (pos + Vector3(0, 1.6, 0))
	j.rotation.y = atan2(-d.x, -d.z)
	j.get_node("Cabeza").rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func _foto(nombre: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [salida, nombre]))
