@tool
extends "res://scripts/barrio.gd"
## Detalles de la casa de la abuela y del patio: protecciones en las ventanas, visillos,
## el letrero de SE VENDE (la casa se vende en un mes), medidor, balón de gas, antena,
## tendedero con ropa, lavadero, parrón, maceteros y el quiltro de la casa.
## Reutiliza los constructores de barrio.gd. Nada aquí tiene lógica de juego.


func _reconstruir() -> void:
	_pendiente = false
	for hijo in get_children():
		if hijo.name.begins_with("_gen"):
			remove_child(hijo)
			hijo.queue_free()
	rng.seed = 430
	_cargar_flyers()
	_raiz = Node3D.new()
	_raiz.name = "_gen_casa"
	add_child(_raiz)
	_fachada_casa()
	_pasillo()
	_patio()


func _fachada_casa() -> void:
	var f := Node3D.new()
	f.name = "Fachada"
	_raiz.add_child(f)
	var z := -10.0
	var reja := _m_recorte("reja_ventana", Color(0.16, 0.3, 0.2))
	var marco := _m_color(Color(0.92, 0.9, 0.85))
	# Ventanas del primer piso: visillo de la abuela y cortina, con protección de fierro.
	var ventanas := [[Vector3(-2.5, 1.9, z), "ventana_visillo", 0.7, true], [Vector3(2.5, 1.9, z), "ventana_cortina_verde", 0.5, true],
		[Vector3(-2.0, 4.5, z), "ventana_oscura", 0.0, false], [Vector3(2.0, 4.5, z), "ventana_visillo", 0.4, false]]
	for v in ventanas:
		var p: Vector3 = v[0]
		_caja(f, p + Vector3(0, 0, -0.03), Vector3(1.22, 1.42, 0.06), marco)
		_quad(f, p + Vector3(0, 0, -0.07), Vector2(1.0, 1.25), _m_uv(v[1], Color.WHITE, v[2]))
		_caja(f, p + Vector3(0, -0.72, -0.12), Vector3(1.4, 0.07, 0.2), _m_color(Color(0.78, 0.76, 0.7)))
		if v[3]:
			_quad(f, p + Vector3(0, 0, -0.2), Vector2(1.2, 1.4), reja)
	# Puerta con puerta de reja, escalón y número.
	_caja(f, Vector3(0, 1.15, z - 0.03), Vector3(1.22, 2.36, 0.06), marco)
	_quad(f, Vector3(0, 1.12, z - 0.07), Vector2(0.98, 2.18), _m_uv("puerta_madera"))
	_quad(f, Vector3(0, 1.12, z - 0.16), Vector2(1.05, 2.2), _m_recorte("puerta_reja", Color(0.16, 0.3, 0.2)))
	_caja(f, Vector3(0, 0.06, z - 0.35), Vector3(1.6, 0.12, 0.6), _m_tri("concreto", Color(0.66, 0.64, 0.6)))
	_quad(f, Vector3(0.95, 2.05, z - 0.05), Vector2(0.34, 0.13), _m_uv("numero_3"))
	# La casa se vende: letrero amarrado a la reja de la ventana.
	_quad(f, Vector3(-2.5, 1.55, z - 0.24), Vector2(0.8, 0.4), _m_recorte("letrero_se_vende"), PI, 0.04)
	# Zócalo y cornisa entre pisos.
	_caja(f, Vector3(0, 0.35, z - 0.02), Vector3(8.04, 0.7, 0.05), _m_tri("estuco", Color(0.55, 0.42, 0.33), Vector2.ONE, false, 0.5))
	_caja(f, Vector3(0, 3.2, z - 0.06), Vector3(8.1, 0.16, 0.14), _m_tri("estuco", Color(0.92, 0.84, 0.7)))
	_caja(f, Vector3(0, 5.94, z - 0.08), Vector3(8.2, 0.12, 0.18), _m_tri("estuco", Color(0.92, 0.84, 0.7)))
	# Medidor de luz y caja del teléfono junto al pasillo.
	_caja(f, Vector3(3.55, 1.6, z - 0.1), Vector3(0.34, 0.46, 0.16), _m_color(Color(0.55, 0.57, 0.6)))
	_caja(f, Vector3(3.55, 1.65, z - 0.185), Vector3(0.18, 0.18, 0.01), _m_color(Color(0.15, 0.18, 0.2)))
	_caja(f, Vector3(3.55, 2.4, z - 0.06), Vector3(0.2, 0.26, 0.08), _m_color(Color(0.8, 0.78, 0.72)))
	# Rayado viejo medio borrado y un flyer de la tocata en la fachada.
	_quad(f, Vector3(-3.3, 0.9, z - 0.04), Vector2(1.2, 0.6), _m_recorte("rayado_1"), PI, 0.05)
	if not _flyers.is_empty():
		_quad(f, Vector3(1.0, 1.45, z - 0.045), Vector2(0.3, 0.42), _flyers[1 % _flyers.size()], PI, -0.06)
	# Antena en el techo.
	_cilindro(f, Vector3(1.2, 8.6, -7.5), 0.025, 0.025, 2.6, M_METAL, 4)
	for k in 3:
		_caja(f, Vector3(1.2, 9.2 + k * 0.28, -7.5), Vector3(1.0 - k * 0.22, 0.025, 0.025), M_METAL, false, Vector3(0, 0.3, 0))
	# Manchas de humedad en la vereda frente a la puerta y bolsas de basura afuera.
	_calco(f, Vector3(-1.5, 0.03, -11.0), 1.2, "mancha_3", 0.5)
	_canastillo(f, Vector3(-3.4, 0, -11.75))


func _pasillo() -> void:
	var p := Node3D.new()
	p.name = "Pasillo"
	_raiz.add_child(p)
	# Balón de gas y medidor contra el muro (lejos del centro del pasillo por donde pasa la gente).
	_balon_gas(p, Vector3(4.22, 0, -7.8))
	_balon_gas(p, Vector3(4.22, 0, -7.35))
	_caja(p, Vector3(4.05, 0.012, -5.0), Vector3(0.05, 0.02, 0.05), M_METAL)
	_calco(p, Vector3(4.75, 0.02, -3.5), 1.0, "mancha_2", 0.45)
	_calco(p, Vector3(4.75, 0.02, -8.8), 0.9, "hojarasca", 1.0)
	# Bicicleta apoyada en la pandereta del pasillo.
	var b := Node3D.new()
	b.position = Vector3(5.32, 0, -4.2)
	p.add_child(b)
	_bicicleta(b, Vector3.ZERO)
	b.get_child(0).rotation = Vector3(0, 0, -0.18)


func _patio() -> void:
	var p := Node3D.new()
	p.name = "Patio"
	_raiz.add_child(p)
	_tendedero(p, Vector3(-5.9, 0, 6.0), Vector3(-5.9, 0, 13.0))
	_parron(p, Vector2(1.2, 11.2), Vector2(5.4, 14.9))
	# Lavadero de cemento junto al muro de la casa.
	var cemento := _m_tri("concreto", Color(0.68, 0.66, 0.62))
	_caja(p, Vector3(-5.6, 0.45, 0.6), Vector3(0.8, 0.9, 0.9), cemento, true)
	_caja(p, Vector3(-5.6, 0.93, 0.6), Vector3(0.7, 0.06, 0.8), _m_color(Color(0.3, 0.32, 0.35)))
	_cilindro(p, Vector3(-5.6, 1.25, 0.15), 0.02, 0.02, 0.4, M_METAL, 4)
	_caja(p, Vector3(-5.85, 0.95, 0.75), Vector3(0.2, 0.12, 0.28), _m_color(Color(0.9, 0.3, 0.45)))  # escobilla y jabón
	_cilindro(p, Vector3(-5.1, 0.22, 1.25), 0.2, 0.17, 0.44, _m_color(Color(0.2, 0.4, 0.8)), 8)  # balde
	# Maceteros con plantas a lo largo de la pandereta izquierda.
	var greda := _m_color(Color(0.62, 0.34, 0.22))
	for i in 5:
		var z := 2.2 + i * 0.75
		_cilindro(p, Vector3(-6.2, 0.18, z), 0.19, 0.14, 0.36, greda if i % 2 == 0 else _m_color(_color(PALETA_MUROS)), 6)
		_esfera(p, Vector3(-6.2, 0.48, z), 0.26, _m_tri("hojas", _color(PALETA_COPAS)), Vector3(1, rng.randf_range(0.8, 1.6), 1))
	# Balón de gas de la parrilla, sacos de carbón y el quiltro de la casa bajo la mesa.
	_balon_gas(p, Vector3(5.1, 0, 11.4))
	_caja(p, Vector3(5.0, 0.22, 9.6), Vector3(0.45, 0.44, 0.25), _m_color(Color(0.75, 0.68, 0.5)), false, Vector3(0, 0.3, 0.1))
	var q := QUILTRO.new()
	q.position = Vector3(3.3, 0.03, 6.9)
	q.rotation.y = 2.2
	q.pose = 0
	q.color_pelo = Color(0.68, 0.5, 0.28)
	q.tamano = 1.1
	p.add_child(q)
	# Bicicleta vieja contra la pandereta del fondo.
	var b := Node3D.new()
	b.position = Vector3(-3.0, 0, 14.7)
	p.add_child(b)
	_bicicleta(b, Vector3.ZERO)
	# Hojas secas y manchas en el pasto.
	for i in 8:
		_calco(p, Vector3(rng.randf_range(-5.5, 4.5), 0.03, rng.randf_range(4.0, 14.0)), rng.randf_range(0.7, 1.4), "hojarasca", 1.0)
	for i in 3:
		_calco(p, Vector3(rng.randf_range(-4.0, 4.0), 0.03, rng.randf_range(5.0, 12.0)), rng.randf_range(1.0, 1.8), "mancha_1", 0.45)


func _tendedero(padre: Node3D, a: Vector3, b: Vector3) -> void:
	var fierro := _m_color(Color(0.35, 0.37, 0.4))
	for p in [a, b]:
		_cilindro(padre, p + Vector3(0, 1.05, 0), 0.03, 0.03, 2.1, fierro, 4, true)
		_caja(padre, p + Vector3(0.0, 2.05, 0), Vector3(0.9, 0.04, 0.04), fierro)
	var colores: Array[Color] = [Color(0.85, 0.85, 0.82), Color(0.8, 0.25, 0.25), Color(0.25, 0.35, 0.7), Color(0.9, 0.75, 0.3),
		Color(0.3, 0.55, 0.4), Color(0.12, 0.12, 0.14), Color(0.85, 0.55, 0.65)]
	var lineas := PackedVector3Array()
	for dx in [-0.35, 0.0, 0.35]:
		var pa := a + Vector3(dx, 2.03, 0)
		var pb := b + Vector3(dx, 2.03, 0)
		_catenaria(lineas, pa, pb, 0.18)
		# Ropa colgada (poleras, calcetines, una sábana).
		var t := 0.08
		while t < 0.92:
			if rng.randf() < 0.55:
				var pos := pa.lerp(pb, t) - Vector3(0, 0.18 * 4.0 * t * (1.0 - t), 0)
				var tam := Vector2(rng.randf_range(0.3, 0.6), rng.randf_range(0.35, 0.7))
				if rng.randf() < 0.15:
					tam = Vector2(1.2, 1.1)  # sábana
				var prenda := _quad(padre, pos - Vector3(0, tam.y * 0.5, 0), tam, _m_color(colores[rng.randi() % colores.size()]),
					PI * 0.5, rng.randf_range(-0.05, 0.05))
				prenda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				prenda.material_override = _m_doble(colores[rng.randi() % colores.size()], "")
				t += tam.x / (b - a).length() + 0.03
			else:
				t += 0.08
	var malla := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = lineas
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.55, 0.55, 0.5)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = mat
	padre.add_child(mi)


## Material de doble cara (ropa, hojas del parrón).
func _m_doble(col: Color, tex := "hojas") -> Material:
	var clave := "doble|%s|%s" % [col, tex]
	if not _mats.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		if tex != "":
			m.albedo_texture = _tex(tex)
			m.uv1_scale = Vector3(0.6, 0.6, 1)
		_mats[clave] = m
	return _mats[clave]


## Parrón: postes de madera, vigas y una parra encima (cajas de hojas con huecos).
func _parron(padre: Node3D, desde: Vector2, hasta: Vector2) -> void:
	var madera := _m_tri("madera", Color(0.8, 0.75, 0.7))
	var alto := 2.45
	for x in [desde.x, hasta.x]:
		for z in [desde.y, hasta.y]:
			_caja(padre, Vector3(x, alto * 0.5, z), Vector3(0.1, alto, 0.1), madera, true)
	var z := desde.y
	while z <= hasta.y + 0.01:
		_caja(padre, Vector3((desde.x + hasta.x) * 0.5, alto + 0.04, z), Vector3(hasta.x - desde.x + 0.3, 0.07, 0.07), madera)
		z += 0.9
	for x in [desde.x, hasta.x]:
		_caja(padre, Vector3(x, alto + 0.1, (desde.y + hasta.y) * 0.5), Vector3(0.08, 0.08, hasta.y - desde.y + 0.3), madera)
	var hoja := _m_tri("hojas", Color(0.32, 0.5, 0.2), Vector2(2.0, 2.0))
	for i in 14:
		var px := rng.randf_range(desde.x, hasta.x)
		var pz := rng.randf_range(desde.y, hasta.y)
		_caja(padre, Vector3(px, alto + 0.18, pz), Vector3(rng.randf_range(0.8, 1.6), 0.18, rng.randf_range(0.6, 1.2)), hoja)
	# Racimos colgando y la parra subiendo por un poste.
	var uva := _m_color(Color(0.3, 0.12, 0.25))
	for i in 6:
		_esfera(padre, Vector3(rng.randf_range(desde.x, hasta.x), alto - 0.12, rng.randf_range(desde.y, hasta.y)), 0.09, uva, Vector3(1, 1.5, 1))
	_cilindro(padre, Vector3(desde.x + 0.12, alto * 0.5, hasta.y - 0.1), 0.04, 0.06, alto, _m_tri("corteza"), 4, false, Vector3(0, 0, 0.08))
