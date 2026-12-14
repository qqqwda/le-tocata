extends SceneTree
## Inspección del mundo: busca lugares por donde el jugador debería poder pasar y no puede,
## personas metidas dentro de muros u objetos, y saca fotos de cada persona y de la abuela.
## Uso: godot --path . --resolution 640x480 -s res://tools/inspeccion.gd -- salida=capturas/inspeccion [punto=tarde|noche]
## Imprime "BLOQUEO x z (colisionador)" por cada punto bloqueado de las rutas y
## "ENCERRADA nombre (colisionador)" por cada persona que choca con algo.

var salida := "capturas/inspeccion"
var punto := "noche"
var _cam: Camera3D


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
		elif arg.begins_with("punto="):
			punto = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var cfg := root.get_node_or_null("Config")
	cfg.pendiente = {"punto": punto, "lugar": "inspección", "plata": 4200, "alargador_nuevo": true,
		"cuaderno": false, "vecina_amiga": false, "bolsillo": []}
	cfg.slot = 3
	var antes: Dictionary = cfg.info_partida(3)
	change_scene_to_file("res://main.tscn")
	await _seg(5.0)
	var escena := current_scene
	var juego := escena.get_node("Juego")
	var jugador: Node3D = escena.get_node("Jugador")
	var espacio := (escena as Node3D).get_world_3d().direct_space_state

	# 1) Rutas por donde se debería caminar.
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsula
	q.collision_mask = 1
	q.exclude = [jugador.get_rid()] if jugador is CollisionObject3D else []
	var rutas := []
	for z in [-11.0, -14.5, -18.0, 36.5]:
		rutas.append(["calle z=%s" % z, Vector3(-112, 0, z), Vector3(112, 0, z)])
	for x in [-75.0, 75.0]:
		rutas.append(["transversal x=%s" % x, Vector3(x, 0, -44), Vector3(x, 0, 39)])
	rutas.append(["plaza oeste-este", Vector3(-109, 0, -3), Vector3(-79, 0, -3)])
	rutas.append(["plaza sur-norte", Vector3(-94, 0, -9.5), Vector3(-94, 0, 3.5)])
	rutas.append(["pasillo", Vector3(4.75, 0, -10.5), Vector3(4.75, 0, 0.5)])
	var bloqueos := 0
	for r in rutas:
		var a: Vector3 = r[1]
		var b: Vector3 = r[2]
		var pasos := int(a.distance_to(b) / 0.5)
		var ultimo := ""
		for i in pasos + 1:
			var p := a.lerp(b, float(i) / pasos)
			q.transform = Transform3D(Basis(), p + Vector3(0, 1.05, 0))
			var res := espacio.intersect_shape(q, 4)
			var nombres := []
			for h in res:
				var c: Object = h.collider
				if c == jugador:
					continue
				nombres.append(_ruta_nodo(c))
			var clave := ",".join(nombres)
			if not nombres.is_empty() and clave != ultimo:
				print("BLOQUEO %s  x=%.1f z=%.1f  %s" % [r[0], p.x, p.z, clave])
				bloqueos += 1
			ultimo = clave
	print("bloqueos: ", bloqueos)

	# 2) Personas metidas en algo.
	var personas := escena.find_children("*", "CharacterBody3D", true, false)
	for n in escena.find_children("*", "", true, false):
		if n.get_script() and str(n.get_script().resource_path).ends_with("asistente.gd") and not personas.has(n):
			personas.append(n)
	var chica := CapsuleShape3D.new()
	chica.radius = 0.18
	chica.height = 1.2
	q.shape = chica
	for pe in personas:
		if pe == jugador or not pe.is_inside_tree() or not pe.visible:
			continue
		var excl := [pe.get_rid()] if pe is CollisionObject3D else []
		if jugador is CollisionObject3D:
			excl.append(jugador.get_rid())
		q.exclude = excl
		q.transform = Transform3D(Basis(), pe.global_position + Vector3(0, 0.9, 0))
		var res := espacio.intersect_shape(q, 4)
		var nombres := []
		for h in res:
			if h.collider is CharacterBody3D:
				continue
			nombres.append(_ruta_nodo(h.collider))
		var nom := str(pe.get("nombre")) if pe.get("nombre") else str(pe.name)
		print("persona %s en %s %s" % [nom, pe.global_position.snapped(Vector3.ONE * 0.1), ("ENCERRADA " + ",".join(nombres)) if not nombres.is_empty() else ""])

	# 3) Fotos.
	_cam = Camera3D.new()
	_cam.fov = 70
	escena.add_child(_cam)
	_cam.make_current()
	jugador.set_process(false)
	jugador.set_physics_process(false)
	var abuela: Node3D = juego.abuela
	if abuela:
		var ab := abuela.global_position
		await _foto("abuela_frente", ab + Vector3(1.6, 1.2, 0.6), ab + Vector3(0, 0.7, 0))
		await _foto("abuela_lado", ab + Vector3(0.2, 1.1, 1.7), ab + Vector3(0, 0.7, 0))
		await _foto("abuela_atras", ab + Vector3(-0.2, 1.4, -1.0), ab + Vector3(0.3, 0.6, 0))
	var k := 0
	for pe in personas:
		if pe == jugador or not pe.visible or pe.global_position.y < -5:
			continue
		var pos: Vector3 = pe.global_position
		var adelante := Vector3(sin(pe.global_rotation.y), 0, cos(pe.global_rotation.y))
		var nom := str(pe.get("nombre")) if pe.get("nombre") else str(pe.name)
		await _foto("p%02d_%s" % [k, nom.to_lower().replace(" ", "_")], pos + adelante * 3.0 + Vector3(0.6, 1.5, 0), pos + Vector3(0, 1.0, 0))
		k += 1
	if antes.is_empty():
		cfg.borrar_partida(3)
	else:
		cfg.guardar_partida(antes, 3)
	print("INSPECCION LISTA")
	quit()


func _ruta_nodo(o: Object) -> String:
	if o is Node:
		var n: Node = o
		var s := str(n.name)
		var p := n.get_parent()
		for i in 3:
			if p == null:
				break
			s = str(p.name) + "/" + s
			p = p.get_parent()
		return s + " @" + str((n as Node3D).global_position.snapped(Vector3.ONE * 0.1)) if n is Node3D else s
	return str(o)


func _seg(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _foto(nombre: String, desde: Vector3, hacia: Vector3) -> void:
	_cam.global_position = desde
	_cam.look_at(hacia)
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [salida, nombre]))
