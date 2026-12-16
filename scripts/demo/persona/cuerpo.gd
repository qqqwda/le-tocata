extends RefCounted
## Arma el cuerpo y la ropa de una persona según su receta (receta.gd): piernas, pelvis, torso,
## brazos, cuello y cabeza, con sus pivotes articulados. Deja en la persona (`a`) los pivotes que
## anima asistente.gd: _cadera, _torso, _muslo_*, _rodilla_*, _brazo_*, _codo_*, _cuello, _cabeza,
## _lata, _malla_cabeza y _mats_cara.
##
## `a` es la persona (asistente.gd); se usan sus constructores: a._mat, a._mat_tex, a._caja,
## a._cil, a._esfera, a._quad, a._malla, a._mi, a._pivote, a._mat_cara.

const Asistente := preload("res://scripts/demo/asistente.gd")


static func armar(a, r: Dictionary) -> void:
	var E = Asistente.Estilo
	var mujer: bool = a.mujer
	var m_ropa: Material = a._mat(r.color_ropa, r.tex_ropa)
	var m_piel: Material = a._mat(r.color_piel)
	var m_pant: Material = a._mat(r.pantalon, r.tex_pant)
	var m_zap: Material = a._mat(r.zapato, "tela_cuero")
	var m_chaq: Material = a._mat(r.chaqueta, r.tex_chaq) if r.chaqueta != null else m_ropa
	var ancho_hombro := 0.17 if mujer else 0.19
	var cadera_x := 0.02 if mujer else 0.0

	# ---------------- piernas
	a._cadera = a._pivote(a._visual, Vector3(0, a._alto_cadera, 0))
	a._mi(a._cadera, a._malla("pelvis%s" % mujer, [
		[0.08, 0.15 + cadera_x * 0.5, 0.095], [0.0, 0.165 + cadera_x, 0.1],
		[-0.07, 0.155 + cadera_x, 0.095], [-0.12, 0.07, 0.07]]), m_pant)
	if r.cinturon:
		var c: MeshInstance3D = a._cil(a._cadera, Vector3(0, 0.06, 0), 0.158 + cadera_x * 0.5, 0.16 + cadera_x * 0.5, 0.035, a._mat(Color(0.05, 0.05, 0.05)), 12)
		c.scale = Vector3(1, 1, 0.62)
		a._caja(a._cadera, Vector3(0, 0.06, 0.1), Vector3(0.05, 0.035, 0.012), a._mat(Color(0.75, 0.75, 0.72)))
	var piernas: Array[Node3D] = []
	var rodillas: Array[Node3D] = []
	for lado in [1.0, -1.0]:  # izquierda del personaje = +x
		var m: Node3D = a._pivote(a._cadera, Vector3(0.088 * lado, -0.02, 0))
		a._cil(m, Vector3(0, -0.21, 0), 0.078, 0.056, 0.42, m_pant)
		var rod: Node3D = a._pivote(m, Vector3(0, -0.42, 0))
		a._cil(rod, Vector3(0, -0.2, 0), 0.055, 0.042, 0.4, m_pant)
		a._caja(rod, Vector3(0, -0.435, 0.04), Vector3(0.095, 0.07, 0.25), m_zap)
		if r.zapato.r > 0.8 or a.estilo == E.POLERON:
			a._caja(rod, Vector3(0, -0.465, 0.04), Vector3(0.1, 0.02, 0.255), a._mat(Color(0.92, 0.92, 0.9)))
		piernas.append(m)
		rodillas.append(rod)
	a._muslo_i = piernas[0]
	a._muslo_d = piernas[1]
	a._rodilla_i = rodillas[0]
	a._rodilla_d = rodillas[1]
	if r.falda != null:
		var largo: float = r.largo_falda
		a._mi(a._cadera, a._malla("falda%.2f" % largo, [[0.08, 0.16, 0.1], [-0.1, 0.19, 0.13], [-largo, 0.22, 0.17]]), a._mat(r.falda, r.tex_falda if r.tex_falda != "" else ("tela_algodon" if a.estilo != E.VECINA else "tela_lana")))

	# ---------------- torso
	a._torso = a._pivote(a._cadera, Vector3(0, 0.05, 0))
	var anillos_torso: Array
	if mujer:
		anillos_torso = [[0.52, 0.055, 0.05], [0.49, 0.13, 0.08], [0.45, 0.175, 0.1], [0.36, 0.16, 0.125, 0.01],
			[0.27, 0.15, 0.11], [0.14, 0.13, 0.09], [0.0, 0.15, 0.095]]
	else:
		anillos_torso = [[0.52, 0.06, 0.05], [0.49, 0.15, 0.09], [0.45, 0.2, 0.105], [0.36, 0.185, 0.115],
			[0.24, 0.165, 0.105], [0.12, 0.15, 0.095], [0.0, 0.155, 0.095]]
	a._mi(a._torso, a._malla("torso%s" % mujer, anillos_torso), m_ropa)
	var z_pecho := 0.128 if mujer else 0.117
	if r.estampado != "":
		var q: MeshInstance3D = a._quad(a._torso, Vector3(0, 0.31, z_pecho + 0.002), Vector2(0.15, 0.15), a._mat_tex(r.estampado))
		q.rotation.x = -0.08
	if r.chaqueta != null:
		# Chaqueta abierta: una capa un poco más grande, con la polera asomando al medio.
		var capa: Array = []
		for an in anillos_torso:
			var b: Array = an.duplicate()
			b[1] = b[1] * 1.08 + 0.004
			b[2] = b[2] * 1.1 + 0.004
			capa.append(b)
		a._mi(a._torso, a._malla("chaqueta%s" % mujer, capa), m_chaq)
		a._caja(a._torso, Vector3(0, 0.25, z_pecho + 0.012), Vector3(0.11, 0.42, 0.01), m_ropa)
		if r.estampado != "":
			a._quad(a._torso, Vector3(0, 0.33, z_pecho + 0.018), Vector2(0.1, 0.1), a._mat_tex(r.estampado))
	if r.capucha:
		a._mi(a._torso, a._malla("capucha", [[0.6, 0.06, 0.04, -0.12], [0.55, 0.13, 0.07, -0.1], [0.48, 0.15, 0.08, -0.08]], 8), m_ropa)
		a._caja(a._torso, Vector3(0, 0.16, 0.112), Vector3(0.2, 0.1, 0.02), a._mat(r.color_ropa.darkened(0.2), "tela_lana"))
		for lado in [-1.0, 1.0]:
			a._caja(a._torso, Vector3(0.045 * lado, 0.38, 0.115), Vector3(0.01, 0.12, 0.01), a._mat(Color(0.85, 0.85, 0.82)))
	if r.mochila:
		a._caja(a._torso, Vector3(0, 0.3, -0.16), Vector3(0.26, 0.32, 0.12), a._mat(r.color_mochila, "tela_algodon"))

	# ---------------- brazos (pivote en el hombro)
	var m_manga: Material = m_chaq if r.chaqueta != null else m_ropa
	var brazos: Array[Node3D] = []
	var codos: Array[Node3D] = []
	for lado in [1.0, -1.0]:
		var b: Node3D = a._pivote(a._torso, Vector3(ancho_hombro * lado, 0.455, 0))
		a._esfera(b, Vector3(0, -0.01, 0), 0.055, m_manga)
		var largo_manga := 0.15 if r.manga_corta and r.chaqueta == null else 0.29
		a._cil(b, Vector3(0, -largo_manga * 0.5, 0), 0.05, 0.045, largo_manga, m_manga)
		if largo_manga < 0.29:
			a._cil(b, Vector3(0, -0.22, 0), 0.04, 0.036, 0.14, m_piel)
		var c: Node3D = a._pivote(b, Vector3(0, -0.29, 0))
		var piel_antebrazo: bool = r.manga_corta and r.chaqueta == null
		a._cil(c, Vector3(0, -0.125, 0), 0.04, 0.032, 0.25, m_piel if piel_antebrazo else m_manga)
		a._caja(c, Vector3(0, -0.29, 0.005), Vector3(0.05, 0.085, 0.028), m_piel)  # mano
		a._caja(c, Vector3(-0.02 * lado, -0.27, 0.02), Vector3(0.016, 0.045, 0.016), m_piel, Vector3(0.4, 0, 0))  # pulgar
		if lado > 0.0 and r.reloj:
			a._cil(c, Vector3(0, -0.22, 0), 0.036, 0.036, 0.025, a._mat(Color(0.75, 0.75, 0.72)))  # reloj
		brazos.append(b)
		codos.append(c)
	a._brazo_i = brazos[0]
	a._brazo_d = brazos[1]
	a._codo_i = codos[0]
	a._codo_d = codos[1]
	# Lata de Baltazar en la mano derecha (la misma del cooler): azul con franja dorada.
	a._lata = a._pivote(a._codo_d, Vector3(0, -0.3, 0.035))
	a._cil(a._lata, Vector3.ZERO, 0.03, 0.03, 0.11, a._mat(Color(0.12, 0.16, 0.42)), 8)
	a._cil(a._lata, Vector3(0, 0.01, 0), 0.031, 0.031, 0.035, a._mat(Color(0.9, 0.75, 0.3)), 8)

	# ---------------- cuello y cabeza
	a._cuello = a._pivote(a._torso, Vector3(0, 0.5, 0.0))
	a._cil(a._cuello, Vector3(0, 0.04, 0), 0.042, 0.05, 0.11, m_piel)
	a._cabeza = a._pivote(a._cuello, Vector3(0, 0.08, 0.01))
	for e in ["normal", "cerrados", "boca"]:
		a._mats_cara.append(a._mat_cara(r.cara, e))
	a._malla_cabeza = a._mi(a._cabeza, Asistente._malla_cabeza_base(), a._mats_cara[0])
	a._caja(a._cabeza, Vector3(0, 0.1, 0.1), Vector3(0.024, 0.04, 0.022), m_piel, Vector3(-0.3, 0, 0))  # nariz
	for lado in [-1.0, 1.0]:
		a._caja(a._cabeza, Vector3(0.076 * lado, 0.115, -0.005), Vector3(0.016, 0.05, 0.034), m_piel)  # orejas
