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
	_interior()
	_bodega()
	_furgon()
	_basurero()
	_ovejas()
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
	# Marco (jambas y dintel) y la puerta en un pivote: juego.gd la abre y la cierra.
	for sx in [-0.555, 0.555]:
		_caja(f, Vector3(sx, 1.2, z - 0.03), Vector3(0.11, 2.4, 0.08), marco)
	_caja(f, Vector3(0, 2.45, z - 0.03), Vector3(1.22, 0.12, 0.08), marco)
	var bisagra := Node3D.new()
	bisagra.name = "Puerta_Calle"
	bisagra.position = Vector3(-0.475, 0, z - 0.05)
	f.add_child(bisagra)
	var hoja := _caja(bisagra, Vector3(0.475, 1.47, 0.0), Vector3(0.95, 2.1, 0.05), _m_color(Color(0.3, 0.2, 0.13)), true)
	hoja.name = "Hoja"
	_quad(bisagra, Vector3(0.475, 1.42, -0.03), Vector2(0.95, 2.1), _m_uv("puerta_madera"))
	_quad(bisagra, Vector3(0.475, 1.42, 0.03), Vector2(0.95, 2.1), _m_uv("puerta_madera"), 0.0)
	_quad(bisagra, Vector3(0.475, 1.42, -0.1), Vector2(1.0, 2.15), _m_recorte("puerta_reja", Color(0.16, 0.3, 0.2)))
	_cilindro(bisagra, Vector3(0.85, 1.4, 0.04), 0.03, 0.03, 0.02, M_METAL, 6, false, Vector3(PI * 0.5, 0, 0))
	# Rampa invisible del escalón a la casa (el piso de adentro está a 0.42).
	var rampa := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.0, 0.1, 1.0)
	forma.shape = bx
	rampa.add_child(forma)
	rampa.position = Vector3(0, 0.18, z - 0.35)
	rampa.rotation.x = 0.42
	f.add_child(rampa)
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
	for dx in [-0.72, 0.72]:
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


## Bodega de zinc en la esquina del fondo del patio, abierta hacia el patio (+x). Adentro: las
## sillas plásticas apiladas, la caja de cables y la caja con las cosas del Pato.
## juego.gd pone los interactuables en BODEGA_* (ver ahí).
func _bodega() -> void:
	var b := Node3D.new()
	b.name = "Bodega"
	_raiz.add_child(b)
	var zinc := _m_tri("zinc", Color(0.55, 0.58, 0.6), Vector2.ONE, false, 0.5)
	var x0 := -6.45
	var x1 := -4.45
	var z0 := 13.0
	var z1 := 14.95
	var alto := 2.3
	_caja(b, Vector3((x0 + x1) * 0.5, alto * 0.5, z0), Vector3(x1 - x0, alto, 0.05), zinc, true)
	_caja(b, Vector3((x0 + x1) * 0.5, alto * 0.5, z1 - 0.03), Vector3(x1 - x0, alto, 0.05), zinc, true)
	_caja(b, Vector3(x0 + 0.03, alto * 0.5, (z0 + z1) * 0.5), Vector3(0.05, alto, z1 - z0), zinc, true)
	_caja(b, Vector3((x0 + x1) * 0.5, alto + 0.05, (z0 + z1) * 0.5), Vector3(x1 - x0 + 0.3, 0.04, z1 - z0 + 0.2),
		_m_tri("zinc", Color(0.5, 0.45, 0.42), Vector2.ONE, true), false, Vector3(0, 0, -0.12))
	# Puerta de zinc abierta hacia el patio.
	_caja(b, Vector3(x1 + 0.45, 1.0, z0 + 0.05), Vector3(0.9, 1.95, 0.03), zinc, true, Vector3(0, -0.3, 0))
	_caja(b, Vector3((x0 + x1) * 0.5, 0.035, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.03, z1 - z0), _m_tri("concreto", Color(0.5, 0.5, 0.48)))
	# Repisa del fondo con tarros de pintura y herramientas.
	var madera := _m_tri("madera", Color(0.6, 0.5, 0.4))
	for y in [0.9, 1.5]:
		_caja(b, Vector3(x0 + 0.25, y, (z0 + z1) * 0.5), Vector3(0.4, 0.03, 1.7), madera)
	for i in 4:
		_cilindro(b, Vector3(x0 + 0.25, 1.05, z0 + 0.3 + i * 0.4), 0.09, 0.09, 0.2, _m_color([Color(0.8, 0.8, 0.75), Color(0.3, 0.4, 0.7), Color(0.7, 0.2, 0.15), Color(0.85, 0.75, 0.3)][i]), 8)
	_caja(b, Vector3(x0 + 0.25, 1.6, z0 + 0.5), Vector3(0.3, 0.15, 0.4), _m_color(Color(0.65, 0.5, 0.3)))
	# Sillas plásticas apiladas (las saca el jugador; juego.gd las esconde de a una).
	var pila := Node3D.new()
	pila.name = "Pila_Sillas"
	pila.position = Vector3(-5.2, 0, 14.4)
	b.add_child(pila)
	for i in 6:
		var s := _silla_plastica(Color(0.92, 0.92, 0.9))
		s.position = Vector3(0, i * 0.09, 0)
		s.name = "Silla_%d" % i
		pila.add_child(s)
	# Caja de cables y la caja del Pato.
	_caja(b, Vector3(-5.85, 0.2, 13.4), Vector3(0.5, 0.4, 0.4), _m_color(Color(0.55, 0.4, 0.25)))
	for i in 3:
		_cilindro(b, Vector3(-5.85 + (i - 1) * 0.12, 0.42, 13.4), 0.06, 0.06, 0.05, _m_color([Color(0.85, 0.5, 0.1), Color(0.1, 0.1, 0.1), Color(0.9, 0.9, 0.9)][i]), 8)
	_caja(b, Vector3(-5.9, 1.15, 14.3), Vector3(0.45, 0.32, 0.4), _m_color(Color(0.62, 0.5, 0.34)))
	var rotulo := Label3D.new()
	rotulo.text = "PATO"
	rotulo.font_size = 40
	rotulo.pixel_size = 0.004
	rotulo.modulate = Color(0.12, 0.1, 0.1)
	rotulo.outline_size = 0
	rotulo.position = Vector3(-5.67, 1.17, 14.3)
	rotulo.rotation.y = PI * 0.5
	rotulo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	b.add_child(rotulo)
	# Ampolleta colgando (apagada).
	_cilindro(b, Vector3(-5.4, 2.15, 14.0), 0.005, 0.005, 0.25, _m_color(Color(0.05, 0.05, 0.05)), 3)
	_cilindro(b, Vector3(-5.4, 2.0, 14.0), 0.03, 0.03, 0.06, _m_color(Color(0.9, 0.85, 0.6), 0.5), 6)


## Silla plástica blanca de terraza (la que hay en toda tocata).
func _silla_plastica(col: Color) -> Node3D:
	var s := Node3D.new()
	var m := _m_color(col)
	_caja(s, Vector3(0, 0.44, 0), Vector3(0.44, 0.04, 0.42), m)
	_caja(s, Vector3(0, 0.72, -0.2), Vector3(0.44, 0.5, 0.04), m, false, Vector3(-0.12, 0, 0))
	for x in [-0.19, 0.19]:
		for z in [-0.18, 0.18]:
			_caja(s, Vector3(x, 0.22, z), Vector3(0.04, 0.44, 0.04), m, false, Vector3(z * 0.4, 0, -x * 0.4))
	for x in [-0.21, 0.21]:
		_caja(s, Vector3(x, 0.58, -0.02), Vector3(0.03, 0.03, 0.36), m)
	return s


## Furgón de la banda (aparece cuando llega la Jauría). Va en la pista de enfrente.
func _furgon() -> void:
	var f := Node3D.new()
	f.name = "Furgon_Banda"
	f.position = Vector3(9.0, 0, -16.1)
	f.rotation.y = -PI * 0.5
	f.visible = false
	_raiz.add_child(f)
	var blanco := _m_color(Color(0.82, 0.82, 0.78))
	var negro := _m_color(Color(0.05, 0.05, 0.06))
	_caja(f, Vector3(0, 1.2, -0.3), Vector3(1.9, 1.9, 3.6), blanco, true)
	_caja(f, Vector3(0, 0.85, 1.9), Vector3(1.85, 1.15, 0.9), blanco, true)
	_caja(f, Vector3(0, 1.45, 1.75), Vector3(1.75, 0.5, 0.7), M_VIDRIO, false, Vector3(-0.35, 0, 0))
	for s in [-0.96, 0.96]:
		_caja(f, Vector3(s, 1.45, 1.4), Vector3(0.02, 0.45, 0.6), M_VIDRIO)
		for z in [-1.4, 1.5]:
			_cilindro(f, Vector3(s * 0.92, 0.34, z), 0.34, 0.34, 0.24, negro, 10, false, Vector3(0, 0, PI * 0.5))
	_caja(f, Vector3(0, 0.3, -0.3), Vector3(1.92, 0.2, 4.4), _m_color(Color(0.3, 0.3, 0.32)))
	for s in [-0.7, 0.7]:
		_caja(f, Vector3(s, 0.85, 2.36), Vector3(0.25, 0.14, 0.02), M_FARO)
	# Nombre pintado a mano en el costado (los dos lados).
	for lado in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "JAURÍA\nfletes y mudanzas"
		l.font_size = 64
		l.pixel_size = 0.006
		l.modulate = Color(0.55, 0.1, 0.1)
		l.outline_size = 0
		l.position = Vector3(0.962 * lado, 1.35, -0.4)
		l.rotation.y = PI * 0.5 * lado
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		f.add_child(l)


## Tarro de basura en nuestra vereda (fuera de la ruta del público).
func _basurero() -> void:
	var t := Node3D.new()
	t.name = "Tarro_Basura"
	t.position = Vector3(-1.7, 0, -10.55)
	_raiz.add_child(t)
	var verde := _m_color(Color(0.15, 0.32, 0.2))
	_caja(t, Vector3(0, 0.5, 0), Vector3(0.6, 1.0, 0.62), verde, true)
	_caja(t, Vector3(0, 1.03, -0.05), Vector3(0.64, 0.06, 0.7), verde, false, Vector3(-0.1, 0, 0))
	for x in [-0.22, 0.22]:
		_cilindro(t, Vector3(x, 0.08, -0.3), 0.08, 0.08, 0.05, _m_color(Color(0.05, 0.05, 0.05)), 8, false, Vector3(0, 0, PI * 0.5))


## La oveja meme ("hi... im new"): alguien la pegó por todo el barrio.
## El papel se lee derecho desde el lado de la normal del quad (rot_y = 0 → se lee desde +z).
func _ovejas() -> void:
	var m: Material = load("res://materiales/flyers/flyer_11_oveja.tres")
	var o := Node3D.new()
	o.name = "Ovejas"
	_raiz.add_child(o)
	var lugares := [
		# Poste frente a la botillería: al costado poniente del poste (el frente lo tapa el farol).
		[Vector3(sin(-1.0) * 0.2, 1.75, -18.7 + cos(-1.0) * 0.2), -1.0],
		[Vector3(-3.3, 1.55, 0.03), 0.0],      # muro del patio junto al escenario
		[Vector3(-10.5, 1.3, -18.55), 0.0],    # paradero
		[Vector3(-23.97, 1.75, -8.0), PI * 0.5],  # muro del vecino
		[Vector3(-5.35, 1.4, 13.03), PI],      # bodega, por dentro
	]
	for l in lugares:
		var q := _quad(o, l[0], Vector2(0.3, 0.41), m, l[1], rng.randf_range(-0.08, 0.08))
		q.material_override = m



# ================================================================ interior de la casa
## Planta (ver Hueco_* en casa.tscn): primer piso con living-comedor, pieza de la abuela,
## pasillo, baño, pieza del fondo y cocina; escalera junto al muro poniente; segundo piso con la
## pieza de Nico, la pieza donde se quedaba el Pato y la pieza del abuelo (cerrada).
## Piso de abajo a y=0.42; piso de arriba a y=3.22.

const PB := 0.42
const P2 := 3.22


func _interior() -> void:
	var c := Node3D.new()
	c.name = "Interior"
	_raiz.add_child(c)
	var parquet := _m_tri("parquet", Color(0.95, 0.9, 0.85))
	var baldosa := _m_tri("baldosa", Color(0.9, 0.9, 0.9))
	var cielo := _m_tri("estuco", Color(0.93, 0.92, 0.88))
	# Pisos y cielos (2 cm sobre las caras del hueco, para que no peleen).
	var piezas := [
		[Vector3(-1.45, 0, -7.5), Vector2(4.7, 4.6), parquet, PB], [Vector3(2.45, 0, -7.0), Vector2(2.7, 5.6), parquet, PB],
		[Vector3(-0.6, 0, -2.6), Vector2(1.2, 4.8), parquet, PB], [Vector3(-2.6, 0, -1.3), Vector2(2.4, 2.2), baldosa, PB],
		[Vector3(-2.6, 0, -3.8), Vector2(2.4, 2.4), parquet, PB],
		[Vector3(-1.9, 0, -2.4), Vector2(3.8, 4.4), parquet, P2], [Vector3(-1.45, 0, -7.3), Vector2(2.9, 5.0), parquet, P2],
		[Vector3(-3.35, 0, -8.7), Vector2(0.9, 2.2), parquet, P2],
	]
	for pz in piezas:
		var cen: Vector3 = pz[0]
		var tam: Vector2 = pz[1]
		var y: float = pz[3]
		_caja(c, Vector3(cen.x, y - 0.01, cen.z), Vector3(tam.x, 0.02, tam.y), pz[2])
		_caja(c, Vector3(cen.x, y + 2.57, cen.z), Vector3(tam.x, 0.02, tam.y), cielo)
	# Guardapolvos de madera en el living.
	var madera := _m_tri("madera", Color(0.55, 0.38, 0.25))
	_escalera(c)
	_living(c, madera)
	_pieza_abuela(c, madera)
	_pasillo_bano_fondo(c, madera)
	_piezas_arriba(c, madera)


func _escalera(c: Node3D) -> void:
	# Rampa de colisión (de z -8.8 a -4.0, de PB a P2) y peldaños visibles.
	var largo := Vector2(4.8, P2 - PB).length()
	var ang := atan2(P2 - PB, 4.8)
	var rampa := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.88, 0.1, largo)
	forma.shape = bx
	rampa.add_child(forma)
	rampa.position = Vector3(-3.35, (PB + P2) * 0.5 - 0.05, -6.4)
	rampa.rotation.x = -ang
	c.add_child(rampa)
	var madera := _m_tri("madera", Color(0.5, 0.33, 0.2))
	var pasos := 16
	for i in pasos:
		var t := (i + 0.5) / pasos
		var y := PB + (P2 - PB) * t
		var zz := -8.8 + 4.8 * t
		_caja(c, Vector3(-3.35, y - 0.09, zz), Vector3(0.88, 0.18, 4.8 / pasos + 0.02), madera)
	# Baranda arriba, alrededor del hueco de la escalera (con colisión para no caerse).
	var fierro := _m_color(Color(0.2, 0.15, 0.12))
	_caja(c, Vector3(-2.88, P2 + 0.45, -6.2), Vector3(0.05, 0.9, 2.8), fierro, true)
	_caja(c, Vector3(-2.88, P2 + 0.9, -6.2), Vector3(0.08, 0.05, 2.8), madera)
	_caja(c, Vector3(-3.35, P2 + 0.45, -7.62), Vector3(0.9, 0.9, 0.05), fierro, true)
	# Pasamanos de abajo.
	_caja(c, Vector3(-2.92, (PB + P2) * 0.5 + 0.85, -6.4), Vector3(0.05, 0.05, largo), madera, false, Vector3(-ang, 0, 0))


func _living(c: Node3D, madera: Material) -> void:
	var l := Node3D.new()
	l.name = "Living"
	c.add_child(l)
	# Alfombra.
	_caja(l, Vector3(-1.4, PB + 0.005, -7.5), Vector3(2.2, 0.01, 1.6), _m_tri("alfombra", Color.WHITE, Vector2(0.5, 0.71)))
	# Sofá con cubrecama tejido, contra el muro del fondo, mirando a la tele.
	# Corrido al poniente: deja libre la puerta al pasillo (x -0.6) y no toca la escalera (x < -2.9).
	var tapiz := _m_tri("tela_lana", Color(0.42, 0.3, 0.22), Vector2(2, 2))
	_caja(l, Vector3(-1.95, PB + 0.22, -5.62), Vector3(1.6, 0.44, 0.8), tapiz, true)
	_caja(l, Vector3(-1.95, PB + 0.6, -5.3), Vector3(1.6, 0.6, 0.22), tapiz)
	for sx in [-0.8, 0.8]:
		_caja(l, Vector3(-1.95 + sx, PB + 0.5, -5.62), Vector3(0.18, 0.35, 0.8), tapiz)
	_caja(l, Vector3(-1.95, PB + 0.47, -5.58), Vector3(1.25, 0.04, 0.7), _m_tri("cubrecama", Color(0.95, 0.85, 0.8), Vector2(2, 2)))
	_quad(l, Vector3(-1.95, PB + 0.86, -5.4), Vector2(0.4, 0.3), _m_recorte("crochet"), PI)
	# Mesa de centro con carpeta de crochet, cenicero y control remoto.
	_caja(l, Vector3(-1.4, PB + 0.4, -7.4), Vector3(1.0, 0.04, 0.55), madera)
	for sx in [-0.45, 0.45]:
		for sz in [-0.22, 0.22]:
			_caja(l, Vector3(-1.4 + sx, PB + 0.2, -7.4 + sz), Vector3(0.04, 0.4, 0.04), madera)
	var carpeta := _quad(l, Vector3(-1.4, PB + 0.425, -7.4), Vector2(0.45, 0.45), _m_recorte("crochet"), 0.0)
	carpeta.rotation.x = -PI * 0.5
	_cilindro(l, Vector3(-1.25, PB + 0.44, -7.35), 0.06, 0.05, 0.03, _m_color(Color(0.5, 0.65, 0.55)), 8)
	_caja(l, Vector3(-1.6, PB + 0.435, -7.5), Vector3(0.05, 0.02, 0.16), _m_color(Color(0.1, 0.1, 0.1)))
	# Mueble con la tele de tubo y antena de conejo.
	_caja(l, Vector3(-1.4, PB + 0.3, -9.5), Vector3(1.3, 0.6, 0.45), madera, true)
	_caja(l, Vector3(-1.4, PB + 0.83, -9.5), Vector3(0.62, 0.5, 0.48), _m_color(Color(0.12, 0.11, 0.1)))
	var pantalla := _caja(l, Vector3(-1.4, PB + 0.84, -9.255), Vector3(0.46, 0.36, 0.01), _m_color(Color(0.35, 0.45, 0.55), 1.2))
	pantalla.name = "Pantalla_Tele"
	for a in [-0.4, 0.4]:
		_cilindro(l, Vector3(-1.4 + a * 0.25, PB + 1.25, -9.55), 0.004, 0.004, 0.5, M_METAL, 3, false, Vector3(0, 0, a))
	_luz_interior(l, Vector3(-1.4, PB + 0.9, -8.9), Color(0.5, 0.65, 1.0), 0.6, 3.0, true)
	# Vitrina con la loza buena y figuritas.
	_caja(l, Vector3(0.66, PB + 0.95, -9.0), Vector3(0.45, 1.9, 1.2), madera, true)
	_caja(l, Vector3(0.43, PB + 1.3, -9.0), Vector3(0.01, 0.9, 1.05), M_VIDRIO)
	for k in 6:
		_cilindro(l, Vector3(0.6, PB + 1.0 + (k / 3) * 0.4, -9.4 + (k % 3) * 0.35), 0.07, 0.05, 0.03, _m_color(Color(0.92, 0.9, 0.85)), 8)
	_esfera(l, Vector3(0.6, PB + 1.95, -9.2), 0.06, _m_color(Color(0.7, 0.55, 0.3)))
	# Estufa a parafina (con su resplandor) y un tarro de parafina, junto al muro oriente,
	# fuera del paso entre la puerta de la calle, la del pasillo y la de la abuela.
	_cilindro(l, Vector3(0.45, PB + 0.3, -6.55), 0.17, 0.17, 0.6, _m_color(Color(0.3, 0.3, 0.32)), 10, true)
	_cilindro(l, Vector3(0.45, PB + 0.45, -6.55), 0.172, 0.172, 0.12, _m_color(Color(1.0, 0.45, 0.15), 3.0), 10)
	_luz_interior(l, Vector3(0.4, PB + 0.7, -6.55), Color(1.0, 0.5, 0.2), 0.8, 2.5)
	_caja(l, Vector3(0.6, PB + 0.2, -6.95), Vector3(0.25, 0.4, 0.2), _m_color(Color(0.2, 0.35, 0.65)))
	# Cajas de mudanza (se vende la casa).
	for k in 3:
		_caja(l, Vector3(0.55, PB + 0.2 + k * 0.38, -5.55 + (k % 2) * 0.05), Vector3(0.55, 0.38, 0.45), _m_color(Color(0.62, 0.5, 0.33)))
	# Cuadros: la Última Cena sobre el sofá y fotos familiares.
	_cuadro(l, Vector3(-1.95, PB + 1.65, -5.22), Vector2(0.9, 0.45), PI, Color(0.45, 0.3, 0.2))
	for k in 3:
		_cuadro(l, Vector3(-3.0 + k * 0.4, PB + 1.5 + (k % 2) * 0.12, -9.78), Vector2(0.22, 0.28), 0.0, Color(0.7, 0.65, 0.55))
	_quad(l, Vector3(-0.6, PB + 2.0, -9.78), Vector2(0.28, 0.28), _m_recorte("reloj"), 0.0)
	# Luz de techo (lámpara de lágrimas, cálida).
	_luz_interior(l, Vector3(-1.4, PB + 2.3, -7.4), Color(1.0, 0.78, 0.5), 0.9, 5.5)
	_cilindro(l, Vector3(-1.4, PB + 2.45, -7.4), 0.25, 0.1, 0.15, _m_color(Color(0.9, 0.85, 0.7), 1.0), 8)


func _pieza_abuela(c: Node3D, madera: Material) -> void:
	var p := Node3D.new()
	p.name = "Pieza_Abuela"
	c.add_child(p)
	# Cama de dos plazas con cubrecama de chenille, cabecera contra el muro oriente.
	_caja(p, Vector3(2.85, PB + 0.25, -7.2), Vector3(1.9, 0.5, 1.45), _m_tri("cubrecama", Color.WHITE, Vector2(2, 2)), true)
	_caja(p, Vector3(3.72, PB + 0.6, -7.2), Vector3(0.08, 1.2, 1.5), madera)
	for sz in [-0.35, 0.35]:
		_caja(p, Vector3(3.5, PB + 0.56, -7.2 + sz), Vector3(0.3, 0.12, 0.55), _m_color(Color(0.95, 0.93, 0.9)))
	# Veladores con lámpara, foto y rosario.
	for sz in [-1.05, 1.05]:
		_caja(p, Vector3(3.55, PB + 0.28, -7.2 + sz), Vector3(0.4, 0.56, 0.4), madera, true)
	_cilindro(p, Vector3(3.55, PB + 0.75, -8.25), 0.12, 0.08, 0.22, _m_color(Color(0.95, 0.85, 0.6), 1.2), 8)
	_luz_interior(p, Vector3(3.5, PB + 0.95, -8.2), Color(1.0, 0.75, 0.45), 0.7, 3.5)
	_cuadro(p, Vector3(3.55, PB + 0.68, -6.15), Vector2(0.14, 0.18), PI * 0.5, Color(0.6, 0.55, 0.5), true)
	# Crucifijo sobre la cama y la Virgen.
	_caja(p, Vector3(3.79, PB + 1.7, -7.2), Vector3(0.02, 0.4, 0.05), madera)
	_caja(p, Vector3(3.79, PB + 1.78, -7.2), Vector3(0.02, 0.05, 0.25), madera)
	_quad(p, Vector3(3.79, PB + 1.6, -8.4), Vector2(0.3, 0.38), _m_uv("cuadro_virgen"), -PI * 0.5)
	# Ropero con espejo.
	_caja(p, Vector3(2.4, PB + 1.0, -4.5), Vector3(1.4, 2.0, 0.55), madera, true)
	_caja(p, Vector3(2.4, PB + 1.1, -4.77), Vector3(0.45, 1.3, 0.01), M_VIDRIO)
	_caja(p, Vector3(2.4, PB + 2.15, -4.5), Vector3(1.0, 0.3, 0.5), _m_color(Color(0.62, 0.5, 0.33)))  # cajas arriba
	# Cómoda con fotos y el contrato de la casa.
	_caja(p, Vector3(2.6, PB + 0.45, -9.5), Vector3(1.1, 0.9, 0.45), madera, true)
	for k in 4:
		_cuadro(p, Vector3(2.2 + k * 0.25, PB + 1.02, -9.55), Vector2(0.12, 0.15), 0.0, Color(0.7, 0.65, 0.5), true)
	_caja(p, Vector3(2.9, PB + 0.91, -9.4), Vector3(0.22, 0.005, 0.3), _m_color(Color(0.95, 0.95, 0.92)))
	# Máquina de coser vieja.
	_caja(p, Vector3(1.5, PB + 0.4, -9.4), Vector3(0.5, 0.8, 0.4), madera)
	_caja(p, Vector3(1.5, PB + 0.92, -9.4), Vector3(0.35, 0.22, 0.15), _m_color(Color(0.1, 0.1, 0.1)))


func _pasillo_bano_fondo(c: Node3D, madera: Material) -> void:
	var p := Node3D.new()
	p.name = "Pasillo_Bano_Fondo"
	c.add_child(p)
	# Pasillo: perchero con chaquetas, mesita con teléfono de disco, cuadros.
	_cilindro(p, Vector3(-1.0, PB + 0.9, -4.6), 0.02, 0.02, 1.8, madera, 6)
	for k in 3:
		_caja(p, Vector3(-1.0 + (k - 1) * 0.1, PB + 1.4, -4.6 + (k % 2) * 0.08), Vector3(0.3, 0.6, 0.12), _m_tri("tela_lana", [Color(0.3, 0.25, 0.2), Color(0.15, 0.2, 0.35), Color(0.5, 0.15, 0.15)][k], Vector2(2, 2)))
	_caja(p, Vector3(-0.17, PB + 0.4, -3.0), Vector3(0.3, 0.8, 0.45), madera, true)
	_caja(p, Vector3(-0.17, PB + 0.86, -3.0), Vector3(0.2, 0.1, 0.22), _m_color(Color(0.1, 0.1, 0.1)))
	_cilindro(p, Vector3(-0.17, PB + 0.92, -3.0), 0.04, 0.04, 0.03, _m_color(Color(0.85, 0.85, 0.8)), 10)
	_cuadro(p, Vector3(-0.02, PB + 1.6, -2.0), Vector2(0.3, 0.4), -PI * 0.5, Color(0.5, 0.55, 0.45))
	_luz_interior(p, Vector3(-0.6, PB + 2.4, -2.6), Color(1.0, 0.85, 0.6), 0.5, 3.5)
	# Baño: tina, WC, lavamanos con botiquín, calefón con su llama piloto azul.
	var loza := _m_color(Color(0.92, 0.92, 0.9))
	_caja(p, Vector3(-2.75, PB + 0.28, -0.6), Vector3(1.6, 0.56, 0.7), loza, true)
	_caja(p, Vector3(-2.75, PB + 0.5, -0.6), Vector3(1.45, 0.1, 0.55), _m_color(Color(0.65, 0.75, 0.8)))
	_caja(p, Vector3(-3.3, PB + 1.35, -0.96), Vector3(0.55, 1.4, 0.03), _m_tri("tela_algodon", Color(0.55, 0.75, 0.6), Vector2(2, 2)))  # cortina corrida
	_cilindro(p, Vector3(-2.75, PB + 2.07, -0.96), 0.01, 0.01, 1.6, M_METAL, 4, false, Vector3(0, 0, PI * 0.5))
	_caja(p, Vector3(-3.55, PB + 0.2, -1.8), Vector3(0.4, 0.4, 0.5), loza, true)
	_caja(p, Vector3(-3.7, PB + 0.65, -1.8), Vector3(0.18, 0.5, 0.4), loza)
	_caja(p, Vector3(-2.3, PB + 0.8, -2.2), Vector3(0.5, 0.15, 0.35), loza, true)
	_cilindro(p, Vector3(-2.3, PB + 0.4, -2.25), 0.06, 0.08, 0.75, loza, 8)
	_caja(p, Vector3(-2.3, PB + 1.5, -2.37), Vector3(0.45, 0.55, 0.06), _m_color(Color(0.85, 0.85, 0.82)))
	_caja(p, Vector3(-2.3, PB + 1.5, -2.335), Vector3(0.38, 0.45, 0.01), M_VIDRIO)
	_caja(p, Vector3(-3.72, PB + 1.9, -1.0), Vector3(0.2, 0.7, 0.4), _m_color(Color(0.9, 0.9, 0.88)))
	_caja(p, Vector3(-3.61, PB + 1.7, -1.0), Vector3(0.01, 0.06, 0.06), _m_color(Color(0.3, 0.55, 1.0), 4.0))
	_caja(p, Vector3(-1.6, PB + 1.3, -0.25), Vector3(0.5, 0.7, 0.03), _m_tri("tela_algodon", Color(0.4, 0.6, 0.75), Vector2(2, 2)))  # toalla
	_luz_interior(p, Vector3(-2.6, PB + 2.4, -1.3), Color(0.8, 0.92, 1.0), 0.6, 3.5)
	# Pieza del fondo (la levantó el abuelo): costura, cajas de mudanza, radio.
	_caja(p, Vector3(-2.0, PB + 0.38, -3.3), Vector3(1.0, 0.04, 0.6), madera)
	for sx in [-0.45, 0.45]:
		for sz in [-0.25, 0.25]:
			_caja(p, Vector3(-2.0 + sx, PB + 0.18, -3.3 + sz), Vector3(0.04, 0.36, 0.04), madera)
	for k in 4:
		_caja(p, Vector3(-2.4 + (k % 2) * 0.6, PB + 0.2 + (k / 2) * 0.4, -4.6), Vector3(0.55, 0.4, 0.45), _m_color(Color(0.6, 0.48, 0.32)))
	_caja(p, Vector3(-1.75, PB + 0.48, -3.2), Vector3(0.28, 0.16, 0.12), _m_color(Color(0.25, 0.2, 0.18)))  # radio a pilas
	_luz_interior(p, Vector3(-2.2, PB + 2.3, -3.6), Color(1.0, 0.8, 0.55), 0.45, 3.5)


func _piezas_arriba(c: Node3D, madera: Material) -> void:
	var p := Node3D.new()
	p.name = "Segundo_Piso"
	c.add_child(p)
	# Pieza donde se quedaba el Pato: colchón en el suelo, ampli viejo, afiches.
	_caja(p, Vector3(-1.2, P2 + 0.1, -1.0), Vector3(1.0, 0.2, 1.9), _m_tri("cubrecama", Color(0.7, 0.75, 0.85), Vector2(2, 2)), true)
	_caja(p, Vector3(-1.2, P2 + 0.25, -1.75), Vector3(0.5, 0.1, 0.3), _m_color(Color(0.9, 0.9, 0.88)))
	_caja(p, Vector3(-0.3, P2 + 0.3, -3.8), Vector3(0.5, 0.6, 0.3), _m_color(Color(0.1, 0.1, 0.1)), true)
	_caja(p, Vector3(-0.3, P2 + 0.35, -3.645), Vector3(0.4, 0.4, 0.01), _m_color(Color(0.22, 0.2, 0.2)))
	for k in _flyers.size():
		if k > 3:
			break
		var q := _quad(p, Vector3(-3.78, P2 + 1.5, -3.6 + k * 0.6), Vector2(0.4, 0.55), _flyers[k], PI * 0.5)
		q.rotation.z = rng.randf_range(-0.05, 0.05)
	_caja(p, Vector3(-2.2, P2 + 0.2, -0.45), Vector3(0.6, 0.4, 0.4), _m_color(Color(0.6, 0.48, 0.32)))
	_luz_interior(p, Vector3(-1.9, P2 + 2.3, -2.2), Color(1.0, 0.72, 0.42), 0.7, 4.5)
	# Puerta cerrada de la pieza del abuelo (muro oriente).
	_caja(p, Vector3(-0.03, P2 + 1.05, -2.0), Vector3(0.05, 2.1, 0.9), _m_color(Color(0.32, 0.22, 0.15)))
	_quad(p, Vector3(-0.06, P2 + 1.05, -2.0), Vector2(0.9, 2.1), _m_uv("puerta_madera"), -PI * 0.5)
	# Pieza de Nico: cama de una plaza, escritorio con el computador, afiches, guitarra.
	_caja(p, Vector3(-0.55, P2 + 0.22, -8.6), Vector3(0.95, 0.44, 1.95), _m_tri("cubrecama", Color(0.55, 0.6, 0.75), Vector2(2, 2)), true)
	_caja(p, Vector3(-0.55, P2 + 0.47, -9.4), Vector3(0.6, 0.1, 0.3), _m_color(Color(0.9, 0.9, 0.88)))
	_caja(p, Vector3(-2.1, P2 + 0.72, -9.5), Vector3(1.2, 0.04, 0.55), madera, true)
	for sx in [-0.55, 0.55]:
		_caja(p, Vector3(-2.1 + sx, P2 + 0.36, -9.5), Vector3(0.04, 0.72, 0.5), madera)
	_caja(p, Vector3(-2.2, P2 + 0.98, -9.55), Vector3(0.42, 0.38, 0.4), _m_color(Color(0.85, 0.83, 0.76)))
	_caja(p, Vector3(-2.2, P2 + 1.0, -9.344), Vector3(0.32, 0.25, 0.01), _m_color(Color(0.2, 0.35, 0.3), 1.0))
	_caja(p, Vector3(-2.15, P2 + 0.75, -9.3), Vector3(0.42, 0.02, 0.14), _m_color(Color(0.85, 0.83, 0.76)))
	_caja(p, Vector3(-1.65, P2 + 0.85, -9.5), Vector3(0.3, 0.2, 0.25), _m_color(Color(0.15, 0.15, 0.17)))  # radio-cassette
	for k in _flyers.size():
		if k < 4 or k > 8:
			continue
		var q := _quad(p, Vector3(-1.0 + (k - 4) * 0.5, P2 + 1.7, -4.82), Vector2(0.4, 0.55), _flyers[k], PI)
		q.rotation.z = rng.randf_range(-0.06, 0.06)
	# Guitarra acústica apoyada en la pared.
	var g := Node3D.new()
	g.position = Vector3(-0.15, P2, -6.2)
	g.rotation = Vector3(0, -PI * 0.5, 0.2)
	p.add_child(g)
	_caja(g, Vector3(0, 0.3, 0), Vector3(0.38, 0.5, 0.1), _m_color(Color(0.75, 0.5, 0.25)))
	_caja(g, Vector3(0, 0.85, 0), Vector3(0.06, 0.65, 0.04), _m_color(Color(0.3, 0.2, 0.12)))
	_cilindro(g, Vector3(0, 0.38, 0.051), 0.06, 0.06, 0.005, _m_color(Color(0.1, 0.08, 0.06)), 10, false, Vector3(PI * 0.5, 0, 0))
	# Ropa en el suelo.
	for k in 3:
		_caja(p, Vector3(-1.4 + k * 0.4, P2 + 0.03, -7.0 + k * 0.3), Vector3(0.45, 0.05, 0.35), _m_tri("tela_algodon", [Color(0.1, 0.1, 0.12), Color(0.5, 0.1, 0.1), Color(0.2, 0.25, 0.4)][k], Vector2(2, 2)), false, Vector3(0, k, 0))
	_luz_interior(p, Vector3(-1.4, P2 + 2.3, -7.3), Color(1.0, 0.85, 0.65), 0.6, 4.5)


func _luz_interior(padre: Node3D, pos: Vector3, col: Color, energia: float, alcance: float, parpadea := false) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	l.add_to_group("luces_casa")
	if parpadea:
		l.set_script(load("res://scripts/parpadeo.gd"))
	padre.add_child(l)


## Cuadro con marco (foto o pintura). de_pie: portarretratos sobre un mueble.
func _cuadro(padre: Node3D, pos: Vector3, tam: Vector2, rot_y: float, col: Color, de_pie := false) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	if de_pie:
		n.rotation.x = -0.15
	padre.add_child(n)
	_caja(n, Vector3.ZERO, Vector3(tam.x + 0.05, tam.y + 0.05, 0.02), _m_color(Color(0.4, 0.28, 0.15)))
	var imagen := _caja(n, Vector3(0, 0, 0.011), Vector3(tam.x, tam.y, 0.005), _m_color(col))
	imagen.name = "Imagen"
