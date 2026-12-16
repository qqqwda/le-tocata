extends SceneTree
## Imprime lo que dice cada persona de la calle y de la plaza en la Noche 2, de tarde y con
## lluvia, con las decisiones de la Noche 1 en los dos extremos. Avisa si una frase se repite
## dentro de la Noche 2 o si es igual a una de la Noche 1.
##   godot --path . --headless -s res://tools/dialogos_calle.gd

const Calle := preload("res://scripts/demo/calle.gd")

## Un nodo Juego de mentira con lo que calle.gd lee de la partida.
const JUEGO_FALSO := """extends Node
var noche := 2
var fase := 1
var apagon := false
var vecina_amiga := false
var rata_trato := -1
var cata_foto := false
var tomadas := 0
var alargador_nuevo := false
var cuaderno := false
"""


func _init() -> void:
	var guion := GDScript.new()
	guion.source_code = JUEGO_FALSO
	guion.reload()
	var juego: Node = guion.new()
	var calle: Node = Calle.new()
	calle.juego = juego

	var n1 := {}
	for tabla in [Calle.TARDE, Calle.NOCHE]:
		for clave in tabla:
			for charla in tabla[clave]:
				for l in charla:
					n1[l[1]] = true

	var vistas := {}  # texto -> dónde
	var repetidas := 0
	var variantes := [
		{"nombre": "Noche 1 con todo hecho (amiga, alargador nuevo, cuaderno, foto, 4 chelas, Rata se quedó)",
			"vecina_amiga": true, "alargador_nuevo": true, "cuaderno": true, "cata_foto": true, "tomadas": 4, "rata_trato": 1},
		{"nombre": "Noche 1 sin nada (enojada, alargador viejo, sin cuaderno, sin foto, sobrio, Rata echado)",
			"vecina_amiga": false, "alargador_nuevo": false, "cuaderno": false, "cata_foto": false, "tomadas": 0, "rata_trato": 2},
	]
	for v in variantes:
		for k in v:
			if k != "nombre":
				juego.set(k, v[k])
		print("\n######## ", v["nombre"])
		for clave in Calle.GENTE:
			var d: Array = Calle.GENTE[clave]
			if d[7] == "":
				continue  # habla junto con otro (cabra, pokemones de compañía)
			var visible: Array = Calle.GENTE_N2[clave]
			for lluvia in [false, true]:
				var momento := "LLUVIA" if lluvia else "TARDE"
				if not visible[1 if lluvia else 0]:
					print("== %s (%s) — %s: no está" % [d[1], clave, momento])
					continue
				var charlas: Array = calle.charlas_noche2(clave, lluvia)
				print("== %s (%s) — %s: %d conversaciones" % [d[1], clave, momento, charlas.size()])
				for i in charlas.size():
					for l in charlas[i]:
						print("   %d. %s: %s" % [i + 1, l[0], l[1]])
						var dueño := "%s/%s" % [clave, momento]
						if l[0] != "Nico" and vistas.has(l[1]) and vistas[l[1]] != dueño and v == variantes[0]:
							print("      !! REPETIDA (también en %s)" % vistas[l[1]])
							repetidas += 1
						vistas[l[1]] = dueño
						if n1.has(l[1]) and l[0] != "Nico":
							print("      !! IGUAL A LA NOCHE 1")
							repetidas += 1
			if Calle.APAGON_N2.has(clave):
				print("   [apagón] " + " / ".join(Calle.APAGON_N2[clave].map(func(l): return "%s: %s" % [l[0], l[1]])))
	print("\nSe van con la lluvia: ", ", ".join(Calle.SE_VAN_N2.keys()))
	print("En el recuerdo (2001): ", ", ".join(Calle.EN_EL_RECUERDO))
	print("DIALOGOS CALLE %s (%d repetidas)" % ["OK" if repetidas == 0 else "CON REPETIDAS", repetidas])
	calle.free()
	juego.free()
	quit()
