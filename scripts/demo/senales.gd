extends Node
## Señales de qué hacer: flechas verdes (como la terminal) que flotan sobre lo que hay que tomar
## y sobre dónde dejarlo, según la tarea y lo que Nico lleva en las manos. Se ven a través de
## los muros. Cuando hay un solo destino, además dicen qué es y a cuántos metros está.
## No son luces (no tocan las reglas anti-parpadeo). La crea juego.gd (senales.juego = self).

const VERDE := Color(0.35, 1.0, 0.42)

var juego: Node
var _flechas: Array[MeshInstance3D] = []
var _rotulo: Label3D
var _mat: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = VERDE
	_mat.no_depth_test = true
	_mat.disable_fog = true
	_mat.render_priority = 10
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.fixed_size = true
	_rotulo.pixel_size = 0.0018
	_rotulo.font_size = 22
	_rotulo.outline_size = 6
	_rotulo.modulate = VERDE
	_rotulo.outline_modulate = Color(0, 0, 0, 0.8)
	_rotulo.render_priority = 11
	_rotulo.outline_render_priority = 10
	_rotulo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_rotulo.visible = false
	add_child(_rotulo)


func _flecha(i: int) -> MeshInstance3D:
	while _flechas.size() <= i:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.15
		c.bottom_radius = 0.0
		c.height = 0.26
		c.radial_segments = 4
		c.rings = 1
		m.mesh = c
		m.material_override = _mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_flechas.append(m)
	return _flechas[i]


func _process(delta: float) -> void:
	_t += delta
	var lista: Array = []
	if juego != null and juego.jugador != null and juego._en_dialogo == 0 and not juego.jugador.bloqueado:
		lista = _objetivos()
	for i in maxi(lista.size(), _flechas.size()):
		if i >= lista.size():
			_flechas[i].visible = false
			continue
		var f := _flecha(i)
		var p: Vector3 = lista[i][0]
		f.visible = true
		f.global_position = p + Vector3(0, 0.75 + sin(_t * 3.0 + i) * 0.07, 0)
		f.rotation.y = _t * 1.5
		# Las lejanas crecen para que se vean igual (los postes de enfrente quedan a 20-40 m).
		var d: float = juego.jugador.global_position.distance_to(p)
		f.scale = Vector3.ONE * clampf(d * 0.07, 1.0, 3.5)
	# Rótulo con nombre y distancia si hay un solo destino.
	if lista.size() == 1 and lista[0][1] != "":
		var p: Vector3 = lista[0][0]
		var d: float = juego.jugador.global_position.distance_to(p)
		_rotulo.visible = d > 3.0
		_rotulo.text = "%s · %d m" % [lista[0][1], roundi(d)]
		_rotulo.global_position = p + Vector3(0, 1.15 + sin(_t * 3.0) * 0.07, 0)
	else:
		_rotulo.visible = false


## [posición, rótulo] de cada cosa a marcar ahora.
func _objetivos() -> Array:
	var g: Node = juego
	# Las otras noches tienen sus propias tareas (noche2.gd: objetivos_noche()).
	if g.has_method("objetivos_noche"):
		return g.objetivos_noche()
	var F = g.Fase
	var lleva: String = g._carga_tipo if g.jugador.cargado else ""
	var r: Array = []
	if g.fase == F.TARDE:
		if lleva == "basura":
			return [[g.TARRO + Vector3(0, 0.8, 0), "TARRO DE BASURA"]]
		if lleva in ["pack", "hielo"]:
			return [[g.COOLER + Vector3(0, 0.4, 0), "COOLER"]]
		if lleva == "silla":
			return []  # se deja en cualquier parte del patio
		match g._etapa_tarde():
			0:
				if not g.tiene_pan:
					r.append([g.DON_TITO + Vector3(0, 1.4, 0), "DON TITO (PAN)"])
				elif not g.pan_entregado and g.abuela and is_instance_valid(g.abuela):
					r.append([g.abuela.global_position + Vector3(0, 1.2, 0), "ABUELA"])
			1:
				if g.sillas_puestas < 6:
					r.append([g.PILA_SILLAS + Vector3(0, 1.0, 0), ""])
				for k in g.BASURA.size():
					if g.inter.has("basura_%d" % k):
						r.append([g.BASURA[k] + Vector3(0, 0.2, 0), ""])
				_cargables(r, ["basura"])
			2:
				if g.inter.has("flyers"):
					r.append([g.inter["flyers"].global_position, "FLYERS"])
				elif g.flyers_en_mano > 0:
					for k in g.POSTES_FLYER.size():
						var poste = g.inter.get("poste_%d" % k)
						if poste and poste.activo:
							r.append([g.POSTES_FLYER[k] + Vector3(0, 0.4, 0), ""])
			3:
				if not g.chelas_compradas:
					r.append([g.DON_LUCHO + Vector3(0, 1.4, 0), "DON LUCHO (CHELAS)"])
				else:
					_cargables(r, ["pack", "hielo"])
	elif g.fase in [F.TOCATA, F.TOCATA2] and g.ruido >= 72.0 and g.volumen_alto and lleva == "":
		return [[g.ampli.global_position + Vector3(0, 0.3, 0), "AMPLI · BAJAR VOLUMEN"]]
	elif g.fase == F.BANDA:
		if lleva in ["bombo", "ampli", "estuche"]:
			return [[g.ESCENARIO + Vector3(0, 0.3, 0), "ESCENARIO"]]
		_cargables(r, ["bombo", "ampli", "estuche"])
	# Con un solo objetivo de lista, que diga qué es.
	if r.size() == 1 and r[0][1] == "":
		r[0][1] = _nombre(g)
	return r


func _cargables(r: Array, tipos: Array) -> void:
	for n in get_tree().get_nodes_in_group("cargables"):
		if is_instance_valid(n) and n.is_inside_tree() and n.get_meta("tipo", "") in tipos:
			r.append([(n as Node3D).global_position, ""])


func _nombre(g: Node) -> String:
	match g._etapa_tarde() if g.fase == g.Fase.TARDE else -1:
		1:
			return "BASURA" if g.sillas_puestas >= 6 else "SILLAS"
		2:
			return "POSTE"
		3:
			return "CHELAS"
	return ""
