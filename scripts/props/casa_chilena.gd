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
	_vecinos()
	_cocina()
	for foco in [Vector3(-7, 4.7, -12.7), Vector3(9, 4.7, -12.7), Vector3(-3, 4.2, 15.4)]:
		_polillas(foco)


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


## Casas vecinas de patio.tscn (cajas lisas): ventanas, protecciones, puertas, antenas y bajadas
## de agua. Coordenadas de mundo: izquierda x -17..-9, z 3.5..10.5 (alto 5.5);
## derecha x 8.5..15.5, z 1..9 (alto 5).
func _vecinos() -> void:
	var v := Node3D.new()
	v.name = "Vecinos"
	_raiz.add_child(v)
	var reja := Color(0.38, 0.1, 0.12)
	# Izquierda: lado que da al patio (+X) y frente a la calle (-Z).
	_ventana(v, Vector3(-8.99, 4.0, 5.2), Vector2(1.0, 1.1), true, reja, false, 1.0)
	_ventana(v, Vector3(-8.99, 1.6, 6.0), Vector2(1.0, 1.0), true, reja, false, 1.0)
	_cilindro(v, Vector3(-8.93, 2.75, 10.3), 0.05, 0.05, 5.5, _m_color(Color(0.5, 0.52, 0.5)), 5)
	_caja(v, Vector3(-8.95, 0.35, 7.0), Vector3(0.06, 0.7, 7.0), _m_tri("estuco", Color(0.38, 0.42, 0.48), Vector2.ONE, false, 0.4))
	_ventana(v, Vector3(-15.3, 1.6, 3.5), Vector2(1.3, 1.15), true, reja, true)
	_ventana(v, Vector3(-10.7, 1.6, 3.5), Vector2(1.3, 1.15), true, reja, false)
	_ventana(v, Vector3(-13.0, 4.1, 3.5), Vector2(1.3, 1.15), false, reja, false)
	_caja(v, Vector3(-13.0, 1.1, 3.47), Vector3(1.15, 2.2, 0.05), _m_color(Color(0.82, 0.8, 0.76)))
	_quad(v, Vector3(-13.0, 1.05, 3.44), Vector2(0.95, 2.05), _m_uv("puerta_azul"))
	_quad(v, Vector3(-13.0, 1.05, 3.36), Vector2(1.0, 2.1), _m_recorte("puerta_reja", reja))
	_caja(v, Vector3(-13.0, 0.08, 3.0), Vector3(1.5, 0.16, 0.9), _m_tri("concreto", Color(0.66, 0.64, 0.6)))
	_balon_gas(v, Vector3(-11.8, 0, 3.2))
	_cilindro(v, Vector3(-14.5, 7.0, 7.0), 0.025, 0.025, 2.4, M_METAL, 4)
	for k in 3:
		_caja(v, Vector3(-14.5, 7.5 + k * 0.28, 7.0), Vector3(0.95 - k * 0.2, 0.025, 0.025), M_METAL, false, Vector3(0, 0.5, 0))
	# Derecha: lado que da al patio (-X) y frente.
	var reja2 := Color(0.85, 0.85, 0.82)
	_ventana(v, Vector3(8.49, 3.8, 3.2), Vector2(1.0, 1.1), true, reja2, false, -1.0)
	_ventana(v, Vector3(8.49, 1.6, 4.5), Vector2(0.9, 0.9), true, reja2, false, -1.0)
	_cilindro(v, Vector3(8.43, 2.5, 1.2), 0.05, 0.05, 5.0, _m_color(Color(0.5, 0.52, 0.5)), 5)
	_caja(v, Vector3(8.47, 0.35, 5.0), Vector3(0.06, 0.7, 8.0), _m_tri("estuco", Color(0.38, 0.42, 0.48), Vector2.ONE, false, 0.4))
	_ventana(v, Vector3(10.2, 1.6, 1.0), Vector2(1.3, 1.15), true, reja2, true)
	_ventana(v, Vector3(14.2, 3.9, 1.0), Vector2(1.3, 1.15), false, reja2, false)
	_caja(v, Vector3(12.8, 1.1, 0.97), Vector3(1.15, 2.2, 0.05), _m_color(Color(0.82, 0.8, 0.76)))
	_quad(v, Vector3(12.8, 1.05, 0.94), Vector2(0.95, 2.05), _m_uv("puerta_verde"))
	_caja(v, Vector3(12.8, 0.08, 0.5), Vector3(1.5, 0.16, 0.9), _m_tri("concreto", Color(0.66, 0.64, 0.6)))
	# Ampliación de zinc en el segundo piso del vecino de la derecha (se ve desde el patio).
	_caja(v, Vector3(9.6, 6.1, 6.5), Vector3(2.2, 2.2, 3.0), _m_tri("zinc", Color(0.62, 0.3, 0.22)), true)
	_caja(v, Vector3(9.6, 7.25, 6.5), Vector3(2.6, 0.06, 3.4), _m_tri("zinc", Color(0.7, 0.72, 0.75), Vector2.ONE, true), false, Vector3(0, 0, 0.08))
	_ventana(v, Vector3(8.49, 6.1, 6.5), Vector2(0.8, 0.7), false, reja2, false, -1.0)


## Cocina de la abuela (hueco x 0.2..3.8, y 0.4..3.0, z -4.0..-0.2). Se entra por la puerta del
## patio (x≈0.8, z=0) y el tablero está en la pared x=3.76, z=-1.2: ese camino queda libre.
func _cocina() -> void:
	var k := Node3D.new()
	k.name = "Cocina"
	_raiz.add_child(k)
	var piso := 0.42
	# Cielo raso de estuco y guardapolvo.
	_caja(k, Vector3(2.0, 2.98, -2.1), Vector3(3.58, 0.03, 3.78), _m_tri("estuco", Color(0.92, 0.9, 0.84)))
	# Cocina a gas con su balón al lado.
	var esmalte := _m_color(Color(0.9, 0.89, 0.85))
	_caja(k, Vector3(3.48, piso + 0.43, -1.7), Vector3(0.6, 0.86, 0.55), esmalte, true)
	_caja(k, Vector3(3.18, piso + 0.38, -1.7), Vector3(0.02, 0.5, 0.45), _m_color(Color(0.15, 0.15, 0.17)))  # vidrio del horno
	for dz in [-0.13, 0.13]:
		for dx in [-0.13, 0.13]:
			_cilindro(k, Vector3(3.48 + dx, piso + 0.875, -1.7 + dz), 0.07, 0.07, 0.02, _m_color(Color(0.08, 0.08, 0.08)), 8)
	_cilindro(k, Vector3(3.42, piso + 0.98, -1.83), 0.11, 0.1, 0.2, _m_color(Color(0.55, 0.55, 0.58)), 8)  # olla
	_cilindro(k, Vector3(3.55, piso + 0.96, -1.57), 0.08, 0.09, 0.16, _m_color(Color(0.75, 0.15, 0.12)), 8)  # tetera
	_balon_gas(k, Vector3(3.55, piso, -1.05))
	# Cosas sobre el mesón (top en y≈1.3).
	var top := 1.31
	_cilindro(k, Vector3(3.45, top + 0.11, -2.3), 0.08, 0.09, 0.22, _m_color(Color(0.85, 0.85, 0.82)), 8)  # hervidor
	_caja(k, Vector3(3.6, top + 0.08, -2.75), Vector3(0.18, 0.16, 0.32), _m_color(Color(0.18, 0.18, 0.2)))  # radio
	_cilindro(k, Vector3(3.6, top + 0.35, -2.85), 0.006, 0.006, 0.4, M_METAL, 3, false, Vector3(0.4, 0, 0))
	_caja(k, Vector3(3.55, top + 0.08, -2.62), Vector3(0.06, 0.08, 0.01), _m_color(Color(0.7, 0.6, 0.3), 0.6))
	for i in 3:
		_cilindro(k, Vector3(3.35 + i * 0.1, top + 0.05, -3.2), 0.035, 0.03, 0.09, _m_color([Color(0.85, 0.3, 0.2), Color(0.9, 0.9, 0.85), Color(0.3, 0.5, 0.75)][i]), 6)
	_esfera(k, Vector3(3.5, top + 0.06, -3.6), 0.09, _m_color(Color(0.85, 0.65, 0.35)), Vector3(1.3, 0.6, 0.9))  # marraquetas
	_esfera(k, Vector3(3.42, top + 0.06, -3.72), 0.09, _m_color(Color(0.82, 0.62, 0.33)), Vector3(1.3, 0.6, 0.9))
	_caja(k, Vector3(3.5, top + 0.02, -3.65), Vector3(0.4, 0.03, 0.3), _m_color(Color(0.92, 0.9, 0.82)))  # bolsa de papel
	# Repisa con frascos sobre el mesón.
	_caja(k, Vector3(3.68, 2.05, -3.0), Vector3(0.22, 0.03, 1.4), _m_tri("madera"))
	for i in 6:
		var col: Color = [Color(0.8, 0.6, 0.3), Color(0.9, 0.85, 0.7), Color(0.4, 0.25, 0.15), Color(0.85, 0.2, 0.15)][i % 4]
		_cilindro(k, Vector3(3.68, 2.15, -3.55 + i * 0.22), 0.05, 0.05, 0.17, _m_color(col), 6)
	# Mesa con mantel de hule y dos sillas.
	var mesa := Vector3(1.6, piso, -3.05)
	_caja(k, mesa + Vector3(0, 0.74, 0), Vector3(0.95, 0.04, 0.75), _m_tri("hule", Color.WHITE, Vector2(2.0, 2.0)), true)
	for dx in [-0.42, 0.42]:
		for dz in [-0.32, 0.32]:
			_caja(k, mesa + Vector3(dx, 0.36, dz), Vector3(0.04, 0.72, 0.04), _m_tri("madera"))
	_cilindro(k, mesa + Vector3(0.15, 0.8, 0.1), 0.04, 0.035, 0.09, _m_color(Color(0.9, 0.88, 0.85)), 6)  # taza
	_cilindro(k, mesa + Vector3(-0.2, 0.78, -0.1), 0.14, 0.14, 0.02, _m_color(Color(0.92, 0.92, 0.9)), 10)  # plato
	_caja(k, mesa + Vector3(-0.25, 0.77, 0.18), Vector3(0.2, 0.02, 0.28), _m_color(Color(0.85, 0.82, 0.75)))  # diario
	for dx in [-0.55, 0.55]:
		var silla := Node3D.new()
		silla.position = mesa + Vector3(dx, 0, 0.1)
		k.add_child(silla)
		_caja(silla, Vector3(0, 0.45, 0), Vector3(0.4, 0.04, 0.4), _m_tri("madera"))
		_caja(silla, Vector3(-signf(dx) * -0.18, 0.75, 0), Vector3(0.04, 0.6, 0.4), _m_tri("madera"))
		for px in [-0.17, 0.17]:
			for pz in [-0.17, 0.17]:
				_caja(silla, Vector3(px, 0.22, pz), Vector3(0.035, 0.45, 0.035), _m_tri("madera"))
	# En las paredes: calendario, cuadro de la Virgen y reloj.
	_quad(k, Vector3(0.22, 1.75, -2.75), Vector2(0.32, 0.48), _m_uv("calendario"), PI * 0.5)
	_quad(k, Vector3(2.0, 2.15, -3.98), Vector2(0.34, 0.42), _m_uv("cuadro_virgen"), 0.0)
	_quad(k, Vector3(1.2, 2.45, -3.98), Vector2(0.28, 0.28), _m_recorte("reloj"), 0.0)
	_caja(k, Vector3(2.0, 2.15, -3.995), Vector3(0.4, 0.48, 0.01), _m_color(Color(0.5, 0.35, 0.15)))
	# Ampolleta pelada colgando del cable (la luz ya existe en casa.tscn).
	_cilindro(k, Vector3(2.0, 2.92, -2.1), 0.006, 0.006, 0.12, _m_color(Color(0.05, 0.05, 0.05)), 3)
	_cilindro(k, Vector3(2.0, 2.84, -2.1), 0.025, 0.025, 0.05, _m_color(Color(0.2, 0.2, 0.2)), 6)
	_esfera(k, Vector3(2.0, 2.77, -2.1), 0.05, _m_color(Color(1.0, 0.95, 0.8), 2.0), Vector3(1, 1.2, 1))
	# Paño de cocina colgando del horno y un matamoscas.
	_caja(k, Vector3(3.17, piso + 0.6, -1.85), Vector3(0.01, 0.3, 0.18), _m_tri("hule", Color(0.9, 0.9, 0.95), Vector2(3, 3)))


## Polillas dando vueltas bajo un foco (partículas baratas en CPU).
func _polillas(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 14
	p.lifetime = 1.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.direction = Vector3(0, 0, 1)
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.tangential_accel_min = 2.0
	p.tangential_accel_max = 4.0
	p.radial_accel_min = -2.5
	p.radial_accel_max = -1.5
	p.damping_min = 0.5
	p.damping_max = 1.0
	var b := BoxMesh.new()
	b.size = Vector3(0.035, 0.01, 0.025)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.9, 0.7)
	b.material = m
	p.mesh = b
	_raiz.add_child(p)
