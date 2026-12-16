extends SceneTree
## ¿Se alcanza todo en la Noche 2? Juega la noche sola (como tools/prueba_noche2.gd) y en cada
## momento importante revisa, para cada interactuable activo (cosas de la casa, cargables, personas
## quietas, el refri, el tablero, la zapatilla, los charcos, la pizarra...), que haya un punto
## alcanzable desde donde el rayo de interacción del jugador lo toque primero, sin que un muro, un
## mueble u otro interactuable lo tape. Revisa también los destinos donde se sueltan las cargas
## (la pieza del fondo para las cajas, el escenario para los equipos).
##
## - Alcanzable: relleno por inundación (BFS) desde la puerta de la calle sobre una grilla de
##   10 cm, con la cápsula del jugador (radio 0,3). Entre una celda y la siguiente se sube a lo
##   más SUBIDA en un escalón (lo que sube el CharacterBody3D real: uno de 10 cm ya lo frena) o
##   SUBIDA_RAMPA si se llega a una rampa (hasta 45°, como floor_max_angle), y se baja lo que sea. Las personas no estorban al caminar (no tienen colisión); la puerta de la calle
##   tampoco (se abre con E).
## - Usable: desde los ojos (1,6 m sobre el piso) un rayo de 2,5 m con máscara 1+2, como
##   Rayo_Interaccion, cuyo primer choque sea el interactuable. Primero sin contar a las personas
##   (si falla: NO SE PUEDE USAR); después contándolas (si solo falla así: AVISO, tapado por gente).
##
## Uso: godot --path . --resolution 640x480 -s res://tools/alcance_n2.gd -- salida=capturas/alcance_n2
## Imprime "ALCANCE OK" o "ALCANCE FALLÓ: ..." con la lista de lo que no se puede usar, y guarda un
## mapa de la casa por momento (<salida>/<momento>.png: verde = se camina, rojo = no se puede usar,
## amarillo = tapado por gente, celeste = ok).

enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }

const INTER := preload("res://scripts/demo/interactuable.gd")
const PASO := 0.1
const RADIO := 0.3
const ALTO := 1.75
const OJOS := 1.6
const LARGO_RAYO := 2.5
## Lo que el CharacterBody3D del jugador alcanza a subir de una celda a la siguiente (medido:
## escalones de 8 cm los sube, de 10 cm no).
const SUBIDA := 0.08
## En una rampa (normal no vertical) se sube más por celda: la escalera sube 7,3 cm cada 10 cm y
## al empezar hay 2 cm de más (el piso de colisión está a 0,40 y la rampa parte en 0,42).
const SUBIDA_RAMPA := 0.13
## Zona revisada (x y z mínimos y máximos): la casa, el patio, la cuadra hasta Don Tito y la Carmen.
const ZONA_MIN := Vector2(-31.0, -22.0)
const ZONA_MAX := Vector2(25.0, 16.0)
## Recorte de la casa para el mapa.
const CASA_MIN := Vector2(-6.3, -11.0)
const CASA_MAX := Vector2(4.5, 1.0)
## Desde dónde empieza el relleno: recién entrando al living.
const INICIO := Vector3(0.1, 0.42, -9.35)

var main: Node
var juego: Node
var jugador: CharacterBody3D
var salida := "capturas/alcance_n2"
var _espacio: PhysicsDirectSpaceState3D
var _q := PhysicsShapeQueryParameters3D.new()
var _rayo := PhysicsRayQueryParameters3D.new()
var _excluir_mundo: Array[RID] = []
var _gente: Array[RID] = []
var _nx := 0
var _nz := 0
var _alcanzable := {}  # Vector2i(columna) -> Array[float]: los pisos alcanzados
## Lo que ya se revisó: nombre -> "ok" / "aviso" / "falla" (lo peor que salió en algún momento).
var _resultado := {}
var _fallas: Array[String] = []
var _avisos: Array[String] = []
var _fallo_juego := false


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	main = load("res://main.tscn").instantiate()
	juego = main.get_node("Juego")
	juego.set_script(load("res://scripts/demo/noche2.gd"))
	juego.rapido = true
	juego._retomar = {"alargador_nuevo": true, "cuaderno": true, "vecina_amiga": true, "tomadas": 0,
		"rata_trato": 1, "cata_foto": false, "plata": 9000}
	root.add_child(main)
	current_scene = main
	jugador = main.get_node("Jugador")
	juego.hud.auto_avanzar = true
	var capsula := CapsuleShape3D.new()
	capsula.radius = RADIO
	capsula.height = ALTO - 0.25
	_q.shape = capsula
	_q.collision_mask = 1
	_nx = int((ZONA_MAX.x - ZONA_MIN.x) / PASO)
	_nz = int((ZONA_MAX.y - ZONA_MIN.y) / PASO)

	# ---------------------------------------------------------------- la tarde
	await _hasta(func(): return juego.fase == F.TARDE, 60.0, "no terminó el despertar")
	await _momento("tarde_despertar")
	await juego._on_abuela()
	for i in juego.BASURA.size():
		juego._on_basura(i)
	await _cuadros(2)
	await _momento("tarde_bolsa_basura")
	_tomar("basura")
	juego._on_tarro()
	await _cuadros(2)
	await _momento("tarde_cajas", [["pieza del fondo (dejar la caja)", juego.mudanza.DESTINO_CAJAS, 1.9]])
	var dest: Vector3 = juego.mudanza.DESTINO_CAJAS
	for i in juego.mudanza.CAJAS_LIVING.size():
		_tomar("caja")
		await _cuadros(2)
		_mirar(dest + Vector3(0.9, 1.6, 0.0), dest)
		await _cuadros(3)
		juego._on_accion_libre()
	await _hasta(func(): return juego._telefono_suena, 10.0, "no sonó el teléfono")
	await _momento("tarde_telefono")
	await juego._on_cosa_casa("telefono")
	await _momento("tarde_fotolog")
	await juego._on_cosa_casa("compu_nico")
	await _cuadros(2)
	await _momento("tarde_chelas")
	await juego._on_don_lucho()
	await _cuadros(2)
	await _momento("tarde_refri")
	if juego._kevin:
		await juego._on_kevin()
	for tipo in ["pack", "hielo"]:
		_tomar(tipo)
		juego._on_cooler()
	_revisar(juego.fase == F.BANDA, "no llegaron los Picaflores (fase %d)" % juego.fase)

	# ---------------------------------------------------------------- banda y prueba
	await _hasta(func(): return not juego.picaflores.is_empty() and not juego.picaflores[0].caminando(), 20.0, "los Picaflores no llegaron")
	await _momento("banda_equipos", [["escenario (dejar los equipos)", juego._centro_escenario(), 2.6]])
	var esc: Vector3 = juego._centro_escenario()
	for tipo in ["bombo", "ampli", "estuche"]:
		_tomar(tipo)
		_mirar(esc + Vector3(0.3, 1.6, 1.6), esc + Vector3(0, 0.3, 0))
		await _cuadros(2)
		juego._on_accion_libre()
	_revisar(juego.fase == F.PRUEBA, "no pasó a la prueba (equipos %d)" % juego.equipos)
	await _momento("prueba_tablero")
	juego._on_tablero()
	await _momento("prueba_alargador")
	await juego._on_zapatilla()
	await _hasta(func(): return not juego.charcos.is_empty(), 10.0, "no apareció el primer charco")
	await _momento("prueba_charco")
	await _secar_todo()
	await _hasta(func(): return juego.fase == F.CENA, 40.0, "no llegó la cena")
	await _seg(1.0)
	await _momento("cena")
	await juego._on_abuela()
	await _momento("antes_de_la_tocata")

	# ---------------------------------------------------------------- tocata
	juego._on_porton()
	var hechos := {}
	var t := 0.0
	while t < 500.0 and not juego.apagon:
		await _seg(0.5)
		t += 0.5
		if not juego.fila.is_empty() and not juego.fila[0].caminando():
			if not hechos.has("fila"):
				hechos["fila"] = true
				await _momento("tocata_fila")
			juego._usar_persona(juego.fila[0])
		if not juego.charcos.is_empty() and juego._en_dialogo == 0:
			await _secar_todo()
		if not juego.luz and juego.tablero.activo and not juego.apagon:
			if not hechos.has("corte"):
				hechos["corte"] = true
				await _momento("tocata_corte")
			juego._on_tablero()
		if juego.ruido > 75.0 and juego.volumen_alto:
			juego._on_ampli()
		elif juego.ruido < 25.0 and not juego.volumen_alto:
			juego._on_ampli()
		if not juego.pedidos.is_empty() and juego.chelas > 0 and juego._en_dialogo == 0:
			if not hechos.has("pedido"):
				hechos["pedido"] = true
				await _momento("tocata_pedido")
			if not jugador.cargado:
				juego._on_cooler()
			if jugador.cargado and juego._carga_tipo == "lata":
				juego._entregar_chela(juego.pedidos[0])
		for a in juego.jauria + [juego._cata, juego._vale2]:
			if a and is_instance_valid(a) and a in juego.adentro + juego.jauria and juego._en_dialogo == 0 and not a.caminando() and not a.has_meta("probado"):
				a.set_meta("probado", true)
				await juego._usar_persona(a)
		if juego.fase == F.TOCATA and juego.adentro.size() >= 6 and not hechos.has("llena"):
			hechos["llena"] = true
			await _momento("tocata_llena")
		if juego.fase == F.ENTRETIEMPO and juego._canaleta_estado == 1 and juego._en_dialogo == 0 and not hechos.has("auto"):
			hechos["auto"] = true
			await _momento("entretiempo_auto_canaleta")
			await juego._on_auto_canaleta()
		if juego.fase == F.ENTRETIEMPO and juego._canaleta_estado == 3 and juego._en_dialogo == 0 and not jugador.cargado:
			if not hechos.has("equipos_canaleta"):
				hechos["equipos_canaleta"] = true
				await _momento("entretiempo_equipos_canaleta", [["escenario (equipos de Canaleta)", juego._centro_escenario(), 2.6]])
			var esc2: Vector3 = juego._centro_escenario()
			for tipo in ["ampli", "bombo"]:
				_tomar(tipo)
				_mirar(esc2 + Vector3(0.3, 1.6, -1.0), esc2 + Vector3(0, 0.3, 0))
				await _cuadros(2)
				juego._on_accion_libre()
		if juego.fase == F.TOCATA2 and not hechos.has("fiesta"):
			hechos["fiesta"] = true
			await _seg(2.0)
			await _momento("fiesta")
	_revisar(juego.apagon, "no llegó el apagón (fase %d)" % juego.fase)
	if _fallo_juego:
		_terminar()
		return

	# ---------------------------------------------------------------- apagón y final
	await _hasta(func(): return juego._lucho_n2 != null and juego._lucho_n2.interactuable.activo and not juego._lucho_n2.caminando(), 30.0, "no llegó Don Lucho con velas")
	await _momento("apagon_don_lucho")
	await juego._on_lucho_velas()
	await _momento("apagon_tablero")
	juego.hud.escala_tiempo = 0.04
	juego._on_tablero()
	await _hasta(func(): return juego._pizarra.activo, 160.0, "no se activó la pizarra")
	await _momento("final_pizarra")
	_terminar()


func _terminar() -> void:
	print("--- resumen")
	for n in _resultado:
		if _resultado[n] == "ok":
			print("  ok      ", n)
	for a in _avisos:
		print("  AVISO   ", a)
	for f in _fallas:
		print("  FALLA   ", f)
	if _fallo_juego:
		print("ALCANCE FALLÓ: la noche no se pudo jugar entera (ver arriba)")
		quit(1)
	elif _fallas.is_empty():
		print("ALCANCE OK")
		quit(0)
	else:
		print("ALCANCE FALLÓ: ", ", ".join(_fallas))
		quit(1)


# ================================================================ la revisión

## Revisa todo lo que está activo ahora. `destinos`: [nombre, punto, radio] donde se suelta algo.
func _momento(etiqueta: String, destinos := []) -> void:
	await _cuadros(3)
	var t0 := Time.get_ticks_msec()
	_espacio = main.get_world_3d().direct_space_state
	_preparar_exclusiones()
	_rellenar()
	var marcas := []  # [Vector3, Color]
	var revisados := 0
	for i in _interactuables():
		revisados += 1
		var nombre: String = i[0]
		var nodo: Node3D = i[1]
		var r := _revisar_uno(nodo)
		var clave := "%s @%s" % [nombre, _txt(nodo.global_position)]
		if r[0] == "ok":
			marcas.append([nodo.global_position, Color(0.4, 0.8, 1.0)])
			if not _resultado.has(clave):
				_resultado[clave] = "ok"
		elif r[0] == "aviso":
			marcas.append([nodo.global_position, Color(1.0, 0.85, 0.1)])
			_avisos.append("[%s] %s: solo se usa sin gente delante (%s)" % [etiqueta, clave, r[1]])
			_resultado[clave] = "aviso"
		else:
			marcas.append([nodo.global_position, Color(1.0, 0.1, 0.1)])
			_fallas.append("[%s] %s: %s" % [etiqueta, clave, r[1]])
			_resultado[clave] = "falla"
	for d in destinos:
		var ok := _destino_alcanzable(d[1], d[2])
		var clave := "destino %s" % d[0]
		marcas.append([d[1], Color(0.4, 0.8, 1.0) if ok else Color(1.0, 0.1, 0.1)])
		if ok:
			_resultado[clave] = "ok"
		else:
			_fallas.append("[%s] %s: ningún punto alcanzable a %.1f m" % [etiqueta, clave, d[2]])
	print("momento %-22s %3d interactuables, %6d celdas, %d ms" % [etiqueta, revisados, _contar_celdas(), Time.get_ticks_msec() - t0])
	_mapa(etiqueta, marcas)


## Cuerpos que no cuentan: el jugador, lo que se mueve (micro, autos) y la hoja de la puerta de la
## calle (se abre con E). Las personas no tienen colisión en la capa 1; sus interactuables (capa 2)
## van aparte (_gente) porque se mueven: tapan el rayo solo en la segunda pasada.
func _preparar_exclusiones() -> void:
	_excluir_mundo.clear()
	_gente.clear()
	for n in main.find_children("*", "PhysicsBody3D", true, false):
		if not (n is StaticBody3D):
			_excluir_mundo.append((n as CollisionObject3D).get_rid())
	var puerta := main.get_node_or_null("Detalles_Casa/_gen_casa/Fachada/Puerta_Calle")
	if puerta:
		for n in puerta.find_children("*", "StaticBody3D", true, false):
			_excluir_mundo.append((n as CollisionObject3D).get_rid())
	for n in main.find_children("*", "StaticBody3D", true, false):
		if n.get_script() == INTER and _es_persona(n.get_parent()):
			_gente.append((n as CollisionObject3D).get_rid())
	_q.exclude = _excluir_mundo


func _es_persona(n: Node) -> bool:
	return n != null and n.has_method("caminando") and n.get("interactuable") != null


## [nombre, nodo] de cada interactuable activo (personas solo si están quietas y a la vista).
func _interactuables() -> Array:
	var res := []
	for n in main.find_children("*", "StaticBody3D", true, false):
		if n.get_script() != INTER or not n.activo or n.is_queued_for_deletion() or not n.is_inside_tree():
			continue
		var p := n.get_parent()
		var nombre := str(n.name)
		if _es_persona(p):
			if p.caminando() or not p.is_visible_in_tree():
				continue
			nombre = "persona %s (%s)" % [str(p.get("nombre")) if str(p.get("nombre")) != "" else str(p.name), n.texto]
		elif n.has_meta("tipo"):
			nombre = "cargable %s" % n.get_meta("tipo")
		elif n.texto != "":
			nombre = "%s (%s)" % [nombre, n.texto]
		var g: Vector3 = n.global_position
		if g.x < ZONA_MIN.x or g.x > ZONA_MAX.x or g.z < ZONA_MIN.y or g.z > ZONA_MAX.y:
			continue  # fuera de la zona revisada (el barrio lejano ya lo revisa tools/inspeccion.gd)
		res.append([nombre, n])
	return res


## Relleno por inundación desde INICIO. Deja en _alcanzable los pisos alcanzados por columna.
func _rellenar() -> void:
	_alcanzable.clear()
	var columnas := {}
	for ix in _nx:
		for iz in _nz:
			var x := ZONA_MIN.x + (ix + 0.5) * PASO
			var z := ZONA_MIN.y + (iz + 0.5) * PASO
			var sup := _superficies(x, z)
			if not sup.is_empty():
				columnas[Vector2i(ix, iz)] = sup
	var inicio := _celda_cercana(columnas, INICIO)
	var visto := {inicio: true}
	var cola := [inicio]
	var malas := {}
	var cab := 0
	while cab < cola.size():
		var c: Vector3i = cola[cab]
		cab += 1
		var y0 := c.z / 100.0
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var col := Vector2i(c.x + d.x, c.y + d.y)
			if not columnas.has(col):
				continue
			for sup in columnas[col]:
				var y: float = sup.x
				var tope := SUBIDA_RAMPA if sup.y < 0.98 else SUBIDA
				if y - y0 > tope or y0 - y > 1.2:
					continue
				var k := Vector3i(col.x, col.y, int(roundf(y * 100.0)))
				if visto.has(k) or malas.has(k):
					continue
				if _choca(ZONA_MIN.x + (col.x + 0.5) * PASO, y, ZONA_MIN.y + (col.y + 0.5) * PASO):
					malas[k] = true
					continue
				visto[k] = true
				cola.append(k)
	for k in visto:
		var col := Vector2i(k.x, k.y)
		if not _alcanzable.has(col):
			_alcanzable[col] = []
		_alcanzable[col].append(k.z / 100.0)


func _contar_celdas() -> int:
	var n := 0
	for col in _alcanzable:
		n += _alcanzable[col].size()
	return n


func _superficies(x: float, z: float) -> Array:
	var res := []
	var desde := 6.2
	_rayo.collision_mask = 1
	_rayo.exclude = _excluir_mundo
	for i in 8:
		_rayo.from = Vector3(x, desde, z)
		_rayo.to = Vector3(x, -0.6, z)
		var h := _espacio.intersect_ray(_rayo)
		if h.is_empty():
			break
		var y: float = h.position.y
		if h.normal.y > 0.6:
			res.append(Vector2(y, h.normal.y))
		desde = y - 0.03
	res.sort()
	var libres := []
	for i in res.size():
		var arriba: float = res[i + 1].x if i + 1 < res.size() else 99.0
		if arriba - res[i].x > 1.0:
			libres.append(res[i])
	return libres


func _choca(x: float, y: float, z: float) -> bool:
	_q.transform = Transform3D(Basis(), Vector3(x, y + 0.25 + (ALTO - 0.25) * 0.5, z))
	return not _espacio.intersect_shape(_q, 1).is_empty()


func _celda_cercana(columnas: Dictionary, p: Vector3) -> Vector3i:
	var col := _columna(p)
	var mejor := 99.0
	for s in columnas.get(col, []):
		if absf(s.x - p.y) < absf(mejor - p.y):
			mejor = s.x
	return Vector3i(col.x, col.y, int(roundf(mejor * 100.0)))


func _columna(p: Vector3) -> Vector2i:
	return Vector2i(int((p.x - ZONA_MIN.x) / PASO), int((p.z - ZONA_MIN.y) / PASO))


## ["ok" | "aviso" | "falla", detalle].
func _revisar_uno(nodo: CollisionObject3D) -> Array:
	var puntos := _puntos_de(nodo)
	var centro: Vector3 = puntos[0]
	# Ojos candidatos: celdas alcanzadas a menos de 2,5 m (+ el tamaño del objeto), por distancia.
	var cand := []
	var r := LARGO_RAYO + 0.6
	var c0 := _columna(centro)
	var nr := int(r / PASO) + 1
	for dx in range(-nr, nr + 1):
		for dz in range(-nr, nr + 1):
			var col := Vector2i(c0.x + dx, c0.y + dz)
			if not _alcanzable.has(col):
				continue
			var x := ZONA_MIN.x + (col.x + 0.5) * PASO
			var z := ZONA_MIN.y + (col.y + 0.5) * PASO
			for y in _alcanzable[col]:
				var ojo := Vector3(x, y + OJOS, z)
				var dist := ojo.distance_to(centro)
				if dist <= r:
					cand.append([dist, ojo])
	if cand.is_empty():
		return ["falla", "no hay ningún punto alcanzable a menos de %.1f m" % r]
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var paso := maxi(1, cand.size() / 600)
	var excluir_sin_gente := _excluir_mundo.duplicate()
	for g in _gente:
		if g != nodo.get_rid():
			excluir_sin_gente.append(g)
	var sin_gente := false
	var tapa := ""
	for i in range(0, cand.size(), paso):
		var ojo: Vector3 = cand[i][1]
		for p in puntos:
			var h := _primer_choque(ojo, p, excluir_sin_gente)
			if h.is_empty():
				continue
			if h.collider == nodo:
				sin_gente = true
				var h2 := _primer_choque(ojo, p, _excluir_mundo)
				if not h2.is_empty() and h2.collider == nodo:
					return ["ok", ""]
				tapa = _nombre(h2.collider) if not h2.is_empty() else ""
			elif tapa == "" and i == 0:
				tapa = _nombre(h.collider)
	if sin_gente:
		return ["aviso", "tapa " + tapa]
	# Diagnóstico: el punto alcanzable más cercano y qué tapa el rayo desde ahí.
	var ojo0: Vector3 = cand[0][1]
	var h0 := _primer_choque(ojo0, centro, excluir_sin_gente)
	var que := "nada (queda a más de %.1f m)" % LARGO_RAYO if h0.is_empty() else _nombre(h0.collider)
	return ["falla", "desde el punto más cercano (%s, a %.2f m) el rayo choca con %s" % [_txt(ojo0 - Vector3(0, OJOS, 0)), cand[0][0], que]]


## Hacia dónde puede apuntar el jugador: el centro de cada forma y puntos cerca de sus caras.
func _puntos_de(nodo: Node3D) -> Array:
	var res := []
	for ch in nodo.get_children():
		if not (ch is CollisionShape3D) or ch.disabled or ch.shape == null:
			continue
		var t: Transform3D = (ch as Node3D).global_transform
		res.append(t.origin)
		var sh: Shape3D = ch.shape
		if sh is BoxShape3D:
			var m: Vector3 = (sh as BoxShape3D).size * 0.4
			for v in [Vector3(m.x, 0, 0), Vector3(-m.x, 0, 0), Vector3(0, m.y, 0), Vector3(0, -m.y, 0), Vector3(0, 0, m.z), Vector3(0, 0, -m.z)]:
				res.append(t * v)
		elif sh is CapsuleShape3D:
			var h: float = (sh as CapsuleShape3D).height * 0.35
			res.append(t * Vector3(0, h, 0))
			res.append(t * Vector3(0, -h, 0))
	if res.is_empty():
		res.append(nodo.global_position)
	return res


func _primer_choque(ojo: Vector3, p: Vector3, excluir: Array[RID]) -> Dictionary:
	var dir := p - ojo
	if dir.length() < 0.01:
		return {}
	_rayo.from = ojo
	_rayo.to = ojo + dir.normalized() * LARGO_RAYO
	_rayo.collision_mask = 1 | 2
	_rayo.exclude = excluir
	return _espacio.intersect_ray(_rayo)


## Hay un punto alcanzable (al piso del destino) desde donde soltar la carga a menos de `radio`.
## El jugador suelta 0,9 m adelante; se pide estar a radio + 0,5 para no contar con eso.
func _destino_alcanzable(p: Vector3, radio: float) -> bool:
	var c0 := _columna(p)
	var nr := int((radio + 0.5) / PASO) + 1
	for dx in range(-nr, nr + 1):
		for dz in range(-nr, nr + 1):
			var col := Vector2i(c0.x + dx, c0.y + dz)
			if not _alcanzable.has(col):
				continue
			var x := ZONA_MIN.x + (col.x + 0.5) * PASO
			var z := ZONA_MIN.y + (col.y + 0.5) * PASO
			if Vector2(x, z).distance_to(Vector2(p.x, p.z)) > radio + 0.5:
				continue
			for y in _alcanzable[col]:
				if absf(y - p.y) < 0.4:
					return true
	return false


func _nombre(o: Object) -> String:
	if not (o is Node):
		return str(o)
	var n: Node = o
	var s := str(n.name)
	var p := n.get_parent()
	for i in 2:
		if p == null:
			break
		s = str(p.name) + "/" + s
		p = p.get_parent()
	return s + (" @" + _txt((n as Node3D).global_position) if n is Node3D else "")


func _txt(v: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [v.x, v.y, v.z]


## Mapa de la casa (piso 1 a la izquierda, piso 2 a la derecha) con lo alcanzado y las marcas.
func _mapa(etiqueta: String, marcas: Array) -> void:
	var esc := 4
	var ax := int((CASA_MAX.x - CASA_MIN.x) / PASO)
	var az := int((CASA_MAX.y - CASA_MIN.y) / PASO)
	var img := Image.create(ax * 2 + 2, az, false, Image.FORMAT_RGB8)
	img.fill(Color(0.06, 0.06, 0.06))
	var c0 := _columna(Vector3(CASA_MIN.x, 0, CASA_MIN.y))
	for col in _alcanzable:
		var px: int = col.x - c0.x
		var pz: int = col.y - c0.y
		if px < 0 or px >= ax or pz < 0 or pz >= az:
			continue
		for y in _alcanzable[col]:
			var arriba: bool = y > 2.0
			var tono := Color(0.2, 0.55, 0.25) if not arriba else Color(0.3, 0.7, 0.4)
			if not arriba and y > 0.5:
				tono = Color(0.55, 0.75, 0.2)  # tarima y rampas
			img.set_pixel(px + (ax + 2 if arriba else 0), az - 1 - pz, tono)
	for m in marcas:
		var p: Vector3 = m[0]
		var col := _columna(p)
		var px: int = col.x - c0.x + (ax + 2 if p.y > 2.6 else 0)
		var pz: int = az - 1 - (col.y - c0.y)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var x := px + dx
				var z := pz + dz
				if x >= 0 and x < img.get_width() and z >= 0 and z < az:
					img.set_pixel(x, z, m[1])
	img.resize(img.get_width() * esc, az * esc, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [salida, etiqueta]))


# ================================================================ jugar (como prueba_noche2.gd)

func _secar_todo() -> void:
	if jugador.cargado and juego._carga_tipo != "trapero":
		return
	if not jugador.cargado:
		_tomar("trapero")
	for c in juego.charcos.duplicate():
		juego._secar(c)
	await _cuadros(2)
	if jugador.cargado and juego._carga_tipo == "trapero":
		jugador.global_position = Vector3(2.2, 0.45, -2.6)
		juego._on_accion_libre()


func _tomar(tipo: String) -> void:
	for n in juego.get_tree().get_nodes_in_group("cargables"):
		if is_instance_valid(n) and not n.is_queued_for_deletion() and str(n.get_meta("tipo", "")) == tipo:
			juego._tomar(n, tipo)
			return
	_revisar(false, "no encontré el cargable " + tipo)


func _revisar(cond: bool, msg: String) -> void:
	if not cond:
		_fallo_juego = true
		print("ALCANCE: la noche se trabó: ", msg)


func _hasta(cond: Callable, max_seg: float, msg: String) -> void:
	var t := 0.0
	while not cond.call() and t < max_seg:
		await _seg(0.25)
		t += 0.25
	_revisar(cond.call(), msg)


func _seg(s: float) -> void:
	await create_timer(s).timeout


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _mirar(desde: Vector3, hacia: Vector3) -> void:
	jugador.global_position = desde - Vector3(0, 1.6, 0)
	var d := hacia - desde
	jugador.rotation.y = atan2(-d.x, -d.z)
