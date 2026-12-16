extends RefCounted
## Accesorios (los ids de receta.accesorios) e instrumentos. Se cuelgan de los pivotes de la
## persona (a._cabeza, a._torso, a._codo_d...), así se mueven con la animación.

const Asistente := preload("res://scripts/demo/asistente.gd")


static func armar(a, r: Dictionary) -> void:
	var mujer: bool = a.mujer
	var z_pecho := 0.128 if mujer else 0.117
	for id in r.accesorios:
		match id:
			"tubos":  # tubos de peinado de la vecina
				for i in 5:
					a._cil(a._cabeza, Vector3(-0.06 + i * 0.03, 0.235, 0.01 - (i % 2) * 0.03), 0.016, 0.016, 0.06,
						a._mat(Color(0.95, 0.45, 0.6)), 6, Vector3(0, 0, PI * 0.5))
			"chapitas":  # chapitas en la chaqueta punk
				for i in 4:
					a._caja(a._torso, Vector3(-0.1 + (i % 2) * 0.03, 0.42 - i * 0.05, z_pecho + 0.02), Vector3(0.02, 0.02, 0.01), a._mat(Color(0.8, 0.8, 0.78)))
			"insignia_carabinero":
				a._caja(a._torso, Vector3(-0.09, 0.38, z_pecho + 0.02), Vector3(0.05, 0.06, 0.01), a._mat(Color(0.75, 0.65, 0.3)))
				a._caja(a._cabeza, Vector3(0, 0.215, 0.07), Vector3(0.05, 0.03, 0.01), a._mat(Color(0.75, 0.65, 0.3)))
			_:
				push_warning("Accesorio sin implementar: %s" % id)


## Guitarra o bajo colgado del torso. Devuelve las piezas (para sacarlas al cambiar de instrumento).
static func instrumento(a, bajo: bool) -> Array[Node3D]:
	var piezas: Array[Node3D] = []
	var g: Node3D = a._pivote(a._torso, Vector3(-0.02, 0.17, 0.16))
	piezas.append(g)
	g.rotation.z = 0.5
	var cuerpo: Material = a._mat(Color(0.55, 0.06, 0.08) if not bajo else Color(0.08, 0.08, 0.1))
	a._caja(g, Vector3(-0.08, 0, 0), Vector3(0.3, 0.34 if not bajo else 0.38, 0.06), cuerpo)
	a._caja(g, Vector3(-0.08, 0, 0.032), Vector3(0.1, 0.07, 0.005), a._mat(Color(0.85, 0.85, 0.82)))
	a._caja(g, Vector3(0.35, 0, 0), Vector3(0.6 if not bajo else 0.74, 0.05, 0.035), a._mat(Color(0.35, 0.22, 0.12)))
	a._caja(g, Vector3(0.69 if not bajo else 0.76, 0, 0), Vector3(0.12, 0.075, 0.035), a._mat(Color(0.1, 0.1, 0.1)))
	piezas.append(a._caja(a._torso, Vector3(0, 0.32, 0.125), Vector3(0.05, 0.48, 0.008), a._mat(Color(0.05, 0.05, 0.05)), Vector3(0, 0, -0.75)))  # correa
	return piezas
