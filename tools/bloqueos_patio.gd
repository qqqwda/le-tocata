extends SceneTree
## Busca bloques invisibles en el patio: pasa la cápsula del jugador por una grilla,
## agrupa los colisionadores que estorban y marca los que no tienen nada visible encima.
## Uso: godot --path . --resolution 640x480 -s res://tools/bloqueos_patio.gd -- salida=capturas/bloqueos [punto=tocata|tarde]
## Imprime una línea INVISIBLE por cada colisionador que estorba sin nada visible encima.

var salida := "capturas/bloqueos"
var punto := "tocata"

func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
		elif arg.begins_with("punto="):
			punto = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var cfg := root.get_node("Config")
	cfg.slot = 3
	var antes: Dictionary = cfg.info_partida(3)
	cfg.pendiente = {"punto": punto, "lugar": "inspección", "plata": 5000}
	change_scene_to_file("res://main.tscn")
	await create_timer(8.0).timeout
	var escena: Node3D = current_scene
	var jugador: Node3D = escena.get_node("Jugador")
	jugador.global_position = Vector3(0, -50, 0)
	await physics_frame
	var espacio := escena.get_world_3d().direct_space_state
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsula
	q.collision_mask = 1
	var x0 := -9.0; var x1 := 10.0; var z0 := -1.5; var z1 := 16.0; var paso := 0.25
	var nx := int((x1 - x0) / paso) + 1
	var nz := int((z1 - z0) / paso) + 1
	var img := Image.create(nx * 3, nz * 3, false, Image.FORMAT_RGB8)
	img.fill(Color(0.15, 0.4, 0.15))
	var cajas := []
	for m in escena.find_children("*", "GeometryInstance3D", true, false):
		var g3 := m as GeometryInstance3D
		if g3.is_visible_in_tree() and not (g3 is Label3D):
			var bb: AABB = g3.global_transform * g3.get_aabb()
			if bb.size.length() < 60.0:
				cajas.append(bb)
	var grupos := {}
	for iz in nz:
		for ix in nx:
			var p := Vector3(x0 + ix * paso, 0.0, z0 + iz * paso)
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.42 + 0.76 + 0.05, 0))
			var res := espacio.intersect_shape(q, 6)
			var hay := false
			for h in res:
				var c: Object = h.collider
				if c == jugador:
					continue
				hay = true
				var n := _ruta(c)
				var vis := _algo_visible(cajas, p)
				if not vis:
					n = "INVISIBLE " + n
				if not grupos.has(n):
					grupos[n] = {"n": 0, "min": p, "max": p, "visible": vis}
				var g: Dictionary = grupos[n]
				g.n += 1
				g.min = g.min.min(p)
				g.max = g.max.max(p)
				var col := Color(0.6, 0.6, 0.6) if g.visible else Color(1, 0.1, 0.1)
				img.fill_rect(Rect2i(ix * 3, iz * 3, 3, 3), col)
	if antes.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://partida_3.cfg"))
	else:
		cfg.guardar_partida(antes, 3)
	img.save_png(ProjectSettings.globalize_path("res://" + salida + "/mapa_patio.png"))
	var claves := grupos.keys()
	claves.sort_custom(func(a, b): return grupos[a].n > grupos[b].n)
	for k in claves:
		var g: Dictionary = grupos[k]
		if not g.visible: print("%s %5d  x %.1f..%.1f z %.1f..%.1f  %s" % ["INVISIBLE" if not g.visible else "visible  ", g.n, g.min.x, g.max.x, g.min.z, g.max.z, k])
	quit()


## ¿Hay algo visible a menos de 0,35 m del punto, entre 0,45 y 2 m de alto?
func _algo_visible(cajas: Array, p: Vector3) -> bool:
	var zona := AABB(p + Vector3(-0.35, 0.45, -0.35), Vector3(0.7, 1.55, 0.7))
	for bb in cajas:
		if (bb as AABB).intersects(zona):
			return true
	return false


## ¿El colisionador tiene una malla visible cerca (hijo, padre o hermano)?
func _tiene_visual(c: Object) -> bool:
	if not c is Node3D:
		return true
	var n: Node3D = c
	if not n.is_visible_in_tree():
		return false
	for m in n.find_children("*", "VisualInstance3D", true, false):
		if (m as Node3D).is_visible_in_tree():
			return true
	var p := n.get_parent()
	if p is VisualInstance3D or p is CSGShape3D:
		return (p as Node3D).is_visible_in_tree()
	if p:
		for m in p.get_children():
			if m != n and (m is VisualInstance3D or m is CSGShape3D) and (m as Node3D).is_visible_in_tree():
				return true
	return false


func _ruta(o: Object) -> String:
	if o is Node:
		var n: Node = o
		var s := str(n.name)
		var p := n.get_parent()
		for i in 3:
			if p == null:
				break
			s = str(p.name) + "/" + s
			p = p.get_parent()
		return s
	return str(o)
