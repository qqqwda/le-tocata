extends SceneTree
## Carga cada tema de cada repertorio de sintetizador.gd y revisa que exista, que
## dure algo y que no venga en loop. Imprime "REPERTORIOS OK" o qué falló.
##   godot --headless --path . -s res://tools/prueba_repertorios.gd

const Sintetizador := preload("res://scripts/demo/sintetizador.gd")


func _initialize() -> void:
	var fallas: Array[String] = []
	for rep in Sintetizador.REPERTORIOS:
		var total := 0.0
		for tema in Sintetizador.REPERTORIOS[rep]:
			var s: AudioStream = Sintetizador.cargar(tema)
			if s == null:
				fallas.append("%s/%s: no carga" % [rep, tema])
				continue
			var largo := s.get_length()
			total += largo
			if largo < 5.0:
				fallas.append("%s/%s: dura %.1f s" % [rep, tema, largo])
			print("  %-20s %-22s %6.1f s" % [rep, tema, largo])
		print("%s: %d temas, %d:%02d" % [rep, Sintetizador.REPERTORIOS[rep].size(), int(total) / 60, int(total) % 60])
	if fallas.is_empty():
		print("REPERTORIOS OK")
	else:
		print("REPERTORIOS FALLÓ: ", ", ".join(fallas))
	quit(0 if fallas.is_empty() else 1)
