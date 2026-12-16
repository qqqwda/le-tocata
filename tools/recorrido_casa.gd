extends SceneTree
## ¿Se puede recorrer la casa entera? Hace un relleno por inundación (BFS) desde la puerta de
## la calle sobre una grilla de 10 cm, con la cápsula del jugador (radio 0,3), en los dos pisos y
## la escalera. Al final dice qué piezas quedaron sin alcanzar y qué colisionadores tapan las
## puertas y los pasos.
## Uso: godot --path . --resolution 640x480 -s res://tools/recorrido_casa.gd -- salida=capturas/recorrido
## Imprime "CASA OK" si se llega a todas las piezas, o "CASA BLOQUEADA: ..." si no.

const PASO := 0.1
const RADIO := 0.3
const MIN_X := -6.0
const MAX_X := 4.0
const MIN_Z := -10.4
const MAX_Z := 0.6
const ALTO_LIBRE := 1.75
const SUBIDA := 0.22  # lo que la cápsula alcanza a subir de un paso a otro

## Puntos que hay que poder pisar: [nombre, x, y del piso, z].
const PIEZAS := [
	["living", -1.45, 0.42, -7.5],
	["frente al sofá", -2.2, 0.42, -6.5],
	["pieza abuela", 2.0, 0.42, -6.0],
	["pasillo", -0.6, 0.42, -3.0],
	["baño", -2.4, 0.42, -1.4],
	["pieza del fondo", -2.6, 0.42, -3.6],
	["cocina", 1.8, 0.42, -1.4],
	["salida al patio", 0.8, 0.42, -0.35],
	["living ampliado", -4.0, 0.42, -8.2],
	["pie de la escalera", -5.15, 0.42, -9.4],
	["mitad de la escalera", -5.15, 1.8, -7.15],
	["llegada de la escalera", -5.15, 3.22, -4.8],
	["pasillo de arriba", -1.0, 3.22, -4.8],
	["pieza de Nico", -1.4, 3.22, -7.0],
	["pieza del Pato", -1.9, 3.22, -2.4],
]

var salida := "capturas/recorrido"
var _espacio: PhysicsDirectSpaceState3D
var _q: PhysicsShapeQueryParameters3D
var _rayo := PhysicsRayQueryParameters3D.new()
var _excluir: Array[RID] = []


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var cfg := root.get_node_or_null("Config")
	var antes: Dictionary = cfg.info_partida(3)
	cfg.slot = 3
	cfg.pendiente = {"punto": "tarde", "lugar": "recorrido", "plata": 4200, "alargador_nuevo": false,
		"cuaderno": false, "vecina_amiga": false, "bolsillo": []}
	change_scene_to_file("res://main.tscn")
	await create_timer(4.0).timeout
	var escena: Node3D = current_scene
	var jugador: Node = escena.get_node("Jugador")
	# Las personas no cuentan (se mueven o se apartan); solo muebles y muros.
	for n in escena.find_children("*", "CharacterBody3D", true, false):
		_excluir.append((n as CollisionObject3D).get_rid())
	_espacio = escena.get_world_3d().direct_space_state
	var capsula := CapsuleShape3D.new()
	capsula.radius = RADIO
	capsula.height = ALTO_LIBRE - 0.25
	_q = PhysicsShapeQueryParameters3D.new()
	_q.shape = capsula
	_q.exclude = _excluir
	_q.collision_mask = 1  # lo mismo que choca con el jugador (los interactuables van en la capa 2)
	_rayo.exclude = _excluir
	_rayo.collision_mask = 1

	# Superficies pisables por columna.
	var nx := int((MAX_X - MIN_X) / PASO)
	var nz := int((MAX_Z - MIN_Z) / PASO)
	var celdas := {}  # Vector3i(ix, iz, cm) -> true si la cápsula cabe
	var por_columna := {}  # Vector2i -> Array[float]
	for ix in nx:
		for iz in nz:
			var x := MIN_X + (ix + 0.5) * PASO
			var z := MIN_Z + (iz + 0.5) * PASO
			var sup := _superficies(x, z)
			por_columna[Vector2i(ix, iz)] = sup
	# BFS desde adentro de la puerta de la calle.
	var inicio := _celda_cercana(por_columna, 0.0, 0.42, -9.3)
	var visto := {inicio: true}
	var cola := [inicio]
	var bloqueadas := {}  # celdas con piso pero donde la cápsula choca -> colisionador
	while not cola.is_empty():
		var c: Vector3i = cola.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var col := Vector2i(c.x + d.x, c.y + d.y)
			if not por_columna.has(col):
				continue
			var y0 := c.z / 100.0
			for y in por_columna[col]:
				if absf(y - y0) > SUBIDA:
					continue
				var k := Vector3i(col.x, col.y, int(roundf(y * 100.0)))
				if visto.has(k) or bloqueadas.has(k):
					continue
				var choque := _choca(MIN_X + (col.x + 0.5) * PASO, y, MIN_Z + (col.y + 0.5) * PASO)
				if choque != "":
					bloqueadas[k] = choque
					continue
				visto[k] = true
				cola.append(k)
	print("celdas alcanzadas: ", visto.size())
	var fallas := []
	for p in PIEZAS:
		var ok := false
		var cx := int((p[1] - MIN_X) / PASO)
		var cz := int((p[3] - MIN_Z) / PASO)
		for k in visto:
			if absi(k.x - cx) <= 4 and absi(k.y - cz) <= 3 and absf(k.z / 100.0 - p[2]) < 0.5:
				ok = true
				break
		print("%s %s" % ["  ok " if ok else "FALTA", p[0]])
		if not ok:
			fallas.append(p[0])
	# Qué colisionadores bordean lo alcanzado (los que cierran el paso).
	var frontera := {}
	for k in bloqueadas:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			for dy in [-2, -1, 0, 1, 2]:
				if visto.has(Vector3i(k.x + d.x, k.y + d.y, k.z + dy * 10)):
					frontera[bloqueadas[k]] = frontera.get(bloqueadas[k], 0) + 1
					break
	if frontera.is_empty():
		for k in bloqueadas:
			frontera[bloqueadas[k]] = frontera.get(bloqueadas[k], 0) + 1
	var lista := frontera.keys()
	lista.sort_custom(func(a, b): return frontera[a] > frontera[b])
	print("--- colisionadores en el borde de lo alcanzable (más celdas = más presente):")
	for n in lista.slice(0, 40):
		print("  %4d  %s" % [frontera[n], n])
	_mapa(visto, bloqueadas, por_columna, nx, nz)
	if antes.is_empty():
		cfg.borrar_partida(3)
	else:
		cfg.guardar_partida(antes, 3)
	print("CASA OK" if fallas.is_empty() else "CASA BLOQUEADA: " + ", ".join(fallas))
	quit()


func _superficies(x: float, z: float) -> Array:
	var res := []
	var desde := 6.2
	for i in 8:
		_rayo.from = Vector3(x, desde, z)
		_rayo.to = Vector3(x, 0.2, z)
		var h := _espacio.intersect_ray(_rayo)
		if h.is_empty():
			break
		var y: float = h.position.y
		if h.normal.y > 0.6 and y > 0.3:
			res.append(y)
		desde = y - 0.03
	# Solo las que tienen techo libre suficiente.
	var libres := []
	res.sort()
	for i in res.size():
		var arriba: float = res[i + 1] if i + 1 < res.size() else 99.0
		if arriba - res[i] > 1.0:
			libres.append(res[i])
	return libres


func _crudas(x: float, z: float) -> Array:
	var res := []
	var desde := 6.2
	for i in 10:
		_rayo.from = Vector3(x, desde, z)
		_rayo.to = Vector3(x, 0.0, z)
		var h := _espacio.intersect_ray(_rayo)
		if h.is_empty():
			break
		res.append([snappedf(h.position.y, 0.01), snappedf(h.normal.y, 0.1), str(h.collider.name)])
		desde = h.position.y - 0.03
	return res


func _choca(x: float, y: float, z: float) -> String:
	_q.transform = Transform3D(Basis(), Vector3(x, y + 0.25 + (ALTO_LIBRE - 0.25) * 0.5, z))
	var res := _espacio.intersect_shape(_q, 2)
	if res.is_empty():
		return ""
	return _nombre(res[0].collider)


func _nombre(o: Object) -> String:
	if not (o is Node):
		return str(o)
	var n: Node = o
	var s := str(n.name)
	var p := n.get_parent()
	for i in 3:
		if p == null:
			break
		s = str(p.name) + "/" + s
		p = p.get_parent()
	var g := (n as Node3D).global_position if n is Node3D else Vector3.ZERO
	var forma := ""
	for ch in n.get_children():
		if ch is CollisionShape3D:
			var sh = ch.shape
			if sh is BoxShape3D:
				forma = " caja %s @%s" % [sh.size.snapped(Vector3.ONE * 0.01), (ch as Node3D).global_position.snapped(Vector3.ONE * 0.01)]
			break
	return s + " @" + str(g.snapped(Vector3.ONE * 0.01)) + forma


func _celda_cercana(por_columna: Dictionary, x: float, y: float, z: float) -> Vector3i:
	var col := Vector2i(int((x - MIN_X) / PASO), int((z - MIN_Z) / PASO))
	var mejor := 99.0
	for s in por_columna.get(col, []):
		if absf(s - y) < absf(mejor - y):
			mejor = s
	return Vector3i(col.x, col.y, int(roundf(mejor * 100.0)))


## Mapa PNG desde arriba: verde = alcanzable (piso 1 oscuro, piso 2 claro), rojo = choca, gris = piso.
func _mapa(visto: Dictionary, bloqueadas: Dictionary, por_columna: Dictionary, nx: int, nz: int) -> void:
	var img := Image.create(nx * 2, nz, false, Image.FORMAT_RGB8)
	img.fill(Color(0.05, 0.05, 0.05))
	for col in por_columna:
		for y in por_columna[col]:
			var lado := 0 if y < 2.0 else nx
			img.set_pixel(col.x + lado, nz - 1 - col.y, Color(0.3, 0.3, 0.3))
	for k in bloqueadas:
		var lado := 0 if k.z < 200 else nx
		img.set_pixel(k.x + lado, nz - 1 - k.y, Color(0.8, 0.15, 0.1))
	for k in visto:
		var lado := 0 if k.z < 200 else nx
		img.set_pixel(k.x + lado, nz - 1 - k.y, Color(0.2, 0.8, 0.3) if k.z < 200 else Color(0.5, 1.0, 0.6))
	img.resize(nx * 8, nz * 4, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path("res://%s/mapa_casa.png" % salida))
