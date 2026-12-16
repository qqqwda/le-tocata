extends SceneTree
## Abre la Noche 2 directo, con las decisiones de la Noche 1 por defecto (alargador nuevo,
## cuaderno, vecina amiga, la foto de la Cata). Lo usa noche2.bat. No toca las partidas guardadas.
## Uso: godot --path . -s res://tools/atajo_noche2.gd [-- tocata]   (tocata: empieza en la tocata)

func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var punto := "n2_tarde"
	for arg in OS.get_cmdline_user_args():
		if arg == "tocata":
			punto = "n2_tocata"
		elif arg == "once":
			punto = "n2_noche"
	var cfg := root.get_node_or_null("Config")
	cfg.pendiente = {"punto": punto, "noche": 2, "atajo": true, "lugar": "Atajo · Noche 2", "plata": 9000,
		"alargador_nuevo": true, "cuaderno": true, "vecina_amiga": true, "hablo_con_carmen": false,
		"vio_caja_pato": true, "vio_oveja": true, "rata_trato": 1, "cata_foto": false, "tomadas": 3}
	cfg.abrir_juego(self)
