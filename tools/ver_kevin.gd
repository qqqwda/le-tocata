extends SceneTree
## Abre el juego directo en la escena del Kevin para verla jugando (no se cierra sola).
## Uso: godot --path . -s res://tools/ver_kevin.gd

func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var cfg := root.get_node_or_null("Config")
	cfg.slot = 3
	cfg.pendiente = {"punto": "noche", "lugar": "kevin", "plata": 4200, "alargador_nuevo": true,
		"cuaderno": false, "vecina_amiga": false, "bolsillo": []}
	change_scene_to_file("res://main.tscn")
	await create_timer(4.0).timeout
	var juego := current_scene.get_node("Juego")
	var j: Node3D = juego.jugador
	j.global_position = Vector3(4.75, 0.1, -10.2)
	j.rotation.y = -0.6
	juego.absurdos._llega_colado()
	var a: Node3D = juego.absurdos.colado
	a.ir_a([])
	a.global_position = Vector3(7.0, 0, -13.4)
	juego.fila.erase(a)
	a.marca(false)
	await create_timer(1.0).timeout
	juego.absurdos._en_la_calle(a)
