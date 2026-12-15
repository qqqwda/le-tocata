extends SceneTree
## Abre el juego directo en la tocata (primer set), con todo lo opcional hecho.
## Lo usa tocata.bat. No toca las partidas guardadas.

func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var cfg := root.get_node_or_null("Config")
	cfg.pendiente = {"punto": "tocata", "lugar": "Atajo · La tocata", "plata": 5000}
	change_scene_to_file("res://main.tscn")
