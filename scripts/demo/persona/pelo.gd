extends RefCounted
## Peinados y gorros: se cuelgan del pivote a._cabeza. Lee de la receta: pelo (tipo), color_pelo,
## color_lana, color_tomate y gorra (jockey, Color o null).
##
## Tipos: corto, largo, chasquilla, tomate, bob, moño, gorro, pelado, canoso.

const Asistente := preload("res://scripts/demo/asistente.gd")


static func armar(a, r: Dictionary) -> void:
	var E = Asistente.Estilo
	var cab: Node3D = a._cabeza
	var m: Material = a._mat(r.color_pelo, "pelo")
	match r.pelo:
		"largo":
			a._mi(cab, malla_pelo("largo"), m)
			a._mi(cab, a._malla("melena", [[0.17, 0.07, 0.06, -0.035], [0.05, 0.088, 0.07, -0.04],
				[-0.08, 0.095, 0.065, -0.05], [-0.17, 0.08, 0.05, -0.06]], 10), m)
		"chasquilla":
			a._mi(cab, malla_pelo("chasquilla"), m)
			a._caja(cab, Vector3(0.025, 0.17, 0.088), Vector3(0.12, 0.05, 0.02), m, Vector3(-0.2, 0, 0.3))
			if a.mujer:
				a._mi(cab, a._malla("melena", [[0.17, 0.07, 0.06, -0.035], [0.05, 0.088, 0.07, -0.04],
					[-0.08, 0.095, 0.065, -0.05], [-0.17, 0.08, 0.05, -0.06]], 10), m)
		"tomate":
			a._mi(cab, malla_pelo("moño"), m)
			var cola: Node3D = a._pivote(cab, Vector3(0, 0.17, -0.1))
			cola.rotation.x = 0.5
			a._cil(cola, Vector3(0, -0.1, 0), 0.03, 0.018, 0.22, m, 6)
			a._cil(cab, Vector3(0, 0.17, -0.095), 0.03, 0.03, 0.025, a._mat(r.color_tomate), 6, Vector3(PI * 0.5, 0, 0))
		"bob":
			a._mi(cab, malla_pelo("bob"), m)
			a._caja(cab, Vector3(0, 0.185, 0.085), Vector3(0.14, 0.04, 0.02), m, Vector3(-0.25, 0, 0))
		"moño":
			a._mi(cab, malla_pelo("moño"), m)
			a._esfera(cab, Vector3(0, 0.2, -0.085), 0.045, m)
		"gorro":
			a._mi(cab, malla_pelo("gorro"), a._mat(r.color_lana, "tela_lana"))
		_:
			a._mi(cab, malla_pelo(r.pelo), m)
	if r.gorra != null:
		var mg: Material = a._mat(r.gorra, "tela_algodon")
		a._mi(cab, malla_pelo("jockey"), mg)
		var visera: MeshInstance3D = a._caja(cab, Vector3(0, 0.17, 0.12), Vector3(0.15, 0.012, 0.09), mg, Vector3(0.12, 0, 0))
		if a.estilo == E.CARABINERO:
			visera.position = Vector3(0, 0.175, 0.105)


## Casquete de pelo: la misma forma de la cabeza un poco más grande; bajo la línea del pelo
## los vértices se meten dentro de la cabeza y no se ven.
static func malla_pelo(tipo: String) -> ArrayMesh:
	var clave := "pelo_" + tipo
	if Asistente._mallas.has(clave):
		return Asistente._mallas[clave]
	# Línea del pelo: [frente, costado, nuca] en v, y cuánto sobresale.
	var lim := {
		"corto": [0.27, 0.5, 0.7, 1.07], "largo": [0.26, 0.62, 0.85, 1.08],
		"chasquilla": [0.4, 0.62, 0.82, 1.08], "moño": [0.24, 0.48, 0.62, 1.06],
		"gorro": [0.3, 0.42, 0.55, 1.13], "jockey": [0.32, 0.4, 0.46, 1.1],
		"pelado": [0.3, 0.5, 0.66, 1.012], "canoso": [0.3, 0.52, 0.7, 1.05],
	}
	var l: Array = lim.get(tipo, lim["corto"])
	var lados := 16
	var anillos := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in anillos + 1:
		var v := float(i) / anillos
		for j in lados + 1:
			var th := -PI + TAU * j / lados
			var a := absf(th)
			var limite: float = lerpf(l[0], l[1], a / (PI * 0.5)) if a < PI * 0.5 else lerpf(l[1], l[2], (a - PI * 0.5) / (PI * 0.5))
			var f := lerpf(l[3], 0.86, clampf((v - limite) / 0.05, 0.0, 1.0))
			st.set_uv(Vector2(float(j) / lados * 2.0, v * 2.0))
			st.add_vertex(Asistente._punto_cabeza(th, v, f) + Vector3(0, 0.004, -0.003))
	Asistente._unir_anillos(st, anillos + 1, lados)
	st.generate_normals()
	Asistente._mallas[clave] = st.commit()
	return Asistente._mallas[clave]
