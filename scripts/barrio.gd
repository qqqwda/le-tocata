@tool
extends Node3D
## Genera el suburbio alrededor de la casa: casas vecinas con antejardín, entradas de auto,
## autos, árboles, cercos, setos, buzones, basureros, grifos, postes con cables y faroles.
## Determinista según `semilla`. Cambia la semilla para otro barrio.

@export var semilla: int = 1997:
	set(v): semilla = v; _pedir()
## Marca esta casilla en el editor para regenerar.
@export var regenerar: bool = false:
	set(v): _pedir()
@export var flyers_en_postes: bool = true:
	set(v): flyers_en_postes = v; _pedir()

const LOTE := 16.0
const FAROL := preload("res://scripts/farol.gd")
const PARPADEO := preload("res://scripts/parpadeo.gd")

const M_CASA := preload("res://materiales/casa_base.tres")
const M_TECHO := preload("res://materiales/techo_vecino.tres")
const M_AUTO := preload("res://materiales/auto_base.tres")
const M_PASTO := preload("res://materiales/pasto.tres")
const M_CONCRETO := preload("res://materiales/concreto.tres")
const M_PUERTA := preload("res://materiales/puerta.tres")
const M_MARCO := preload("res://materiales/madera_blanca.tres")
const M_VIDRIO := preload("res://materiales/vidrio_oscuro.tres")
const M_CALIDA := preload("res://materiales/ventana_calida.tres")
const M_TV := preload("res://materiales/ventana_tv.tres")
const M_FRIA := preload("res://materiales/ventana_fria.tres")
const M_PORTON := preload("res://materiales/porton.tres")
const M_CERCO := preload("res://materiales/cerco.tres")
const M_SETO := preload("res://materiales/seto.tres")
const M_TRONCO := preload("res://materiales/tronco.tres")
const M_COPA := preload("res://materiales/copa_arbol.tres")
const M_NEGRO := preload("res://materiales/ampli.tres")
const M_FARO := preload("res://materiales/cooler_tapa.tres")
const M_TRASERA := preload("res://materiales/luz_trasera.tres")
const M_BUZON := preload("res://materiales/buzon.tres")
const M_BASURERO := preload("res://materiales/basurero.tres")
const M_HIDRANTE := preload("res://materiales/hidrante.tres")
const M_PINTURA := preload("res://materiales/pintura_calle.tres")
const M_AMPOLLETA := preload("res://materiales/ampolleta.tres")
const M_METAL := preload("res://materiales/metal.tres")

const PALETA_CASAS: Array[Color] = [
	Color(0.55, 0.6, 0.62), Color(0.7, 0.66, 0.55), Color(0.5, 0.55, 0.45), Color(0.74, 0.72, 0.68),
	Color(0.6, 0.45, 0.38), Color(0.45, 0.5, 0.6), Color(0.68, 0.6, 0.42), Color(0.58, 0.52, 0.56),
]
const PALETA_TECHOS: Array[Color] = [
	Color(0.18, 0.18, 0.22), Color(0.3, 0.16, 0.13), Color(0.22, 0.2, 0.18), Color(0.15, 0.2, 0.25),
]
const PALETA_AUTOS: Array[Color] = [
	Color(0.5, 0.08, 0.08), Color(0.1, 0.15, 0.35), Color(0.6, 0.6, 0.62), Color(0.08, 0.08, 0.09),
	Color(0.75, 0.72, 0.6), Color(0.15, 0.3, 0.2), Color(0.55, 0.4, 0.15),
]
const PALETA_PASTO: Array[Color] = [
	Color(0.3, 0.5, 0.2), Color(0.25, 0.42, 0.16), Color(0.42, 0.42, 0.2), Color(0.35, 0.48, 0.22),
]

var rng := RandomNumberGenerator.new()
var _raiz: Node3D
var _pendiente := false
var _mats := {}
var _mallas := {}
var _acometidas: Array[Vector3] = []
var _entradas: Array[float] = []
var _flyers: Array[Material] = []


func _ready() -> void:
	_reconstruir()


func _pedir() -> void:
	if not is_inside_tree() or _pendiente:
		return
	_pendiente = true
	_reconstruir.call_deferred()


func _reconstruir() -> void:
	_pendiente = false
	for hijo in get_children():
		if hijo.name.begins_with("_gen"):
			remove_child(hijo)
			hijo.queue_free()
	rng.seed = semilla
	_acometidas.clear()
	_entradas.clear()
	_cargar_flyers()
	_raiz = Node3D.new()
	_raiz.name = "_gen_barrio"
	add_child(_raiz)

	_calles()
	# Nuestro lado de la calle (vereda en z = -10, los lotes crecen hacia +z).
	for x in [-48.0, -32.0, 32.0, 48.0]:
		_lote(Vector3(x, 0, -10), 0.0, true, 0.0, 25.0)
	# Lotes de los vecinos que ya existen (solo antejardín).
	_lote(Vector3(-16, 0, -10), 0.0, false, -5.0, 25.0)
	_lote(Vector3(16, 0, -10), 0.0, false, 4.0, 25.0)
	# Vereda de enfrente (z = -19, los lotes crecen hacia -z).
	for x in [-48.0, -32.0, -16.0, 0.0, 16.0, 32.0, 48.0]:
		_lote(Vector3(x, 0, -19), PI, true, 0.0, 24.0)
	# Fila de atrás (dan a la calle trasera en z = 32; sus patios llegan al callejón).
	for x in [-48.0, -32.0, -16.0, 16.0, 32.0, 48.0]:
		_lote(Vector3(x, 0, 32), PI, true, 0.0, 16.0)

	_autos_en_calle()
	_faroles()
	_postes_y_cables()
	_arboles_lejanos()


# ---------------------------------------------------------------- utilidades

func _mat(base: Material, color: Color) -> Material:
	var clave := "%s|%s" % [base.resource_path, color]
	if not _mats.has(clave):
		var m := base.duplicate() as ShaderMaterial
		m.set_shader_parameter("color_base", color)
		_mats[clave] = m
	return _mats[clave]


func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material, colision := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var clave := "caja%s" % tam
	if not _mallas.has(clave):
		var b := BoxMesh.new()
		b.size = tam
		_mallas[clave] = b
	var mi := MeshInstance3D.new()
	mi.mesh = _mallas[clave]
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	padre.add_child(mi)
	if colision:
		var cuerpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = tam
		forma.shape = caja
		cuerpo.add_child(forma)
		mi.add_child(cuerpo)
	return mi


func _cilindro(padre: Node3D, pos: Vector3, radio_sup: float, radio_inf: float, alto: float, mat: Material, lados := 7, colision := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var clave := "cil%s_%s_%s_%s" % [radio_sup, radio_inf, alto, lados]
	if not _mallas.has(clave):
		var c := CylinderMesh.new()
		c.top_radius = radio_sup
		c.bottom_radius = radio_inf
		c.height = alto
		c.radial_segments = lados
		c.rings = 1
		_mallas[clave] = c
	var mi := MeshInstance3D.new()
	mi.mesh = _mallas[clave]
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	padre.add_child(mi)
	if colision:
		var cuerpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var cil := CylinderShape3D.new()
		cil.radius = max(radio_sup, radio_inf)
		cil.height = alto
		forma.shape = cil
		cuerpo.add_child(forma)
		mi.add_child(cuerpo)
	return mi


func _esfera(padre: Node3D, pos: Vector3, radio: float, mat: Material, escala := Vector3.ONE) -> MeshInstance3D:
	var clave := "esf%s" % radio
	if not _mallas.has(clave):
		var e := SphereMesh.new()
		e.radius = radio
		e.height = radio * 2.0
		e.radial_segments = 7
		e.rings = 4
		_mallas[clave] = e
	var mi := MeshInstance3D.new()
	mi.mesh = _mallas[clave]
	mi.material_override = mat
	mi.position = pos
	mi.scale = escala
	padre.add_child(mi)
	return mi


func _luz(padre: Node3D, pos: Vector3, color: Color, energia: float, alcance: float, tv := false) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energia
	l.omni_range = alcance
	l.light_volumetric_fog_energy = 0.8
	if tv:
		l.set_script(PARPADEO)
		l.set("temblor", 0.6)
		l.set("velocidad", 9.0)
	padre.add_child(l)


func _tramos(desde: float, hasta: float, huecos: Array) -> Array:
	# Parte el intervalo [desde, hasta] dejando huecos [centro, medio_ancho].
	var res := []
	var inicio := desde
	huecos.sort_custom(func(a, b): return a[0] < b[0])
	for h in huecos:
		var a: float = h[0] - h[1]
		var b: float = h[0] + h[1]
		if a > inicio:
			res.append([inicio, min(a, hasta)])
		inicio = max(inicio, b)
	if inicio < hasta:
		res.append([inicio, hasta])
	return res


func _cargar_flyers() -> void:
	_flyers.clear()
	var dir := "res://materiales/flyers/"
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			_flyers.append(load(dir + f))


func _flyer(padre: Node3D, pos: Vector3, rot_y: float, tam := Vector2(0.3, 0.42)) -> void:
	if _flyers.is_empty():
		return
	var clave := "quad%s" % tam
	if not _mallas.has(clave):
		var q := QuadMesh.new()
		q.size = tam
		_mallas[clave] = q
	var mi := MeshInstance3D.new()
	mi.mesh = _mallas[clave]
	mi.material_override = _flyers[rng.randi() % _flyers.size()]
	mi.position = pos
	mi.rotation = Vector3(0, rot_y, rng.randf_range(-0.12, 0.12))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)


# ---------------------------------------------------------------- calles

func _calles() -> void:
	var c := Node3D.new()
	c.name = "Calles"
	_raiz.add_child(c)
	# Vereda de enfrente y calle trasera.
	_caja(c, Vector3(0, 0.02, -18), Vector3(140, 0.04, 2), M_CONCRETO, true)
	_caja(c, Vector3(0, 0.02, 33), Vector3(140, 0.04, 2), M_CONCRETO, true)
	_caja(c, Vector3(0, 0.01, 36.5), Vector3(140, 0.02, 5), preload("res://materiales/asfalto.tres"), true)
	# Soleras (solo visuales, para no trabar al jugador).
	for z in [-12.05, -16.95]:
		_caja(c, Vector3(0, 0.05, z), Vector3(140, 0.1, 0.12), M_CONCRETO)
	# Línea central segmentada.
	var x := -68.0
	while x < 68.0:
		_caja(c, Vector3(x, 0.025, -14.5), Vector3(2.0, 0.01, 0.12), M_PINTURA)
		x += 5.0
	# Callejón trasero: cerco largo detrás de todos los patios (deja libre nuestro patio).
	for tramo in [[-64.0, -6.6], [5.6, 64.0]]:
		var largo: float = tramo[1] - tramo[0]
		_caja(c, Vector3((tramo[0] + tramo[1]) * 0.5, 0.9, 15.05), Vector3(largo, 1.8, 0.1), M_CERCO, true)


# ---------------------------------------------------------------- lotes

func _lote(origen: Vector3, rot: float, con_casa: bool, entrada_x: float, profundidad: float) -> void:
	var lote := Node3D.new()
	lote.name = "Lote_%d_%d" % [int(origen.x), int(origen.z)]
	lote.position = origen
	lote.rotation.y = rot
	_raiz.add_child(lote)

	var retiro := rng.randf_range(4.0, 7.0)
	var lado := -1.0 if rng.randf() < 0.5 else 1.0
	var x_entrada := entrada_x
	var largo_entrada := 12.0
	var x_puerta := 0.0
	var fondo_casa := 0.0
	var con_garage := false

	if con_casa:
		var ancho := rng.randf_range(7.0, 9.5)
		var fondo := rng.randf_range(7.5, 10.0)
		fondo_casa = retiro + fondo
		var cx := rng.randf_range(-1.2, 1.2) - lado * 1.0
		# Que la entrada/garage no se pase al lote vecino.
		var limite := 4.3 - ancho * 0.5
		if lado * cx > limite:
			cx = lado * limite
		x_puerta = _casa(lote, Vector3(cx, 0, retiro + fondo * 0.5), ancho, fondo)
		con_garage = rng.randf() < 0.45
		if con_garage:
			x_entrada = cx + lado * (ancho * 0.5 + 1.7)
			_garage(lote, Vector3(x_entrada, 0, retiro + 2.8))
			largo_entrada = retiro
		else:
			x_entrada = cx + lado * (ancho * 0.5 + 1.7)
			largo_entrada = retiro + 4.0
		# Caminito a la puerta.
		_caja(lote, Vector3(x_puerta, 0.015, retiro * 0.5), Vector3(1.0, 0.03, retiro), M_CONCRETO)
	else:
		lado = signf(entrada_x)

	# Pasto del antejardín (cada uno de un verde distinto; algunos medio secos).
	var prof_pasto := retiro if con_casa else 12.0
	_caja(lote, Vector3(0, 0.01, prof_pasto * 0.5), Vector3(LOTE - 0.4, 0.02, prof_pasto),
		_mat(M_PASTO, PALETA_PASTO[rng.randi() % PALETA_PASTO.size()]))
	# Entrada de autos.
	_caja(lote, Vector3(x_entrada, 0.015, largo_entrada * 0.5), Vector3(2.8, 0.03, largo_entrada), M_CONCRETO)
	_entradas.append(lote.to_global(Vector3(x_entrada, 0, 0)).x)
	if rng.randf() < 0.6:
		var rot_auto := 0.0 if rng.randf() < 0.5 else PI
		var z_auto := 2.7 + rng.randf_range(0.0, 0.6)
		if con_garage:
			z_auto = minf(z_auto, retiro - 2.3)
		_auto(lote, Vector3(x_entrada, 0, z_auto), rot_auto)

	# Buzón y basurero junto a la entrada.
	var xb := x_entrada - lado * 1.9
	_cilindro(lote, Vector3(xb, 0.5, 0.45), 0.04, 0.04, 1.0, M_CERCO, 4, true)
	_caja(lote, Vector3(xb, 1.08, 0.45), Vector3(0.22, 0.22, 0.42), M_BUZON)
	if rng.randf() < 0.6:
		var xt := x_entrada + lado * 1.9
		_caja(lote, Vector3(xt, 0.5, 0.7), Vector3(0.6, 1.0, 0.65), M_BASURERO, true, Vector3(0, rng.randf_range(-0.3, 0.3), 0))

	# Cerco de madera bajo al frente, o seto.
	var r := rng.randf()
	var huecos := [[x_entrada, 1.6]]
	if con_casa:
		huecos.append([x_puerta, 0.7])
	if r < 0.3:
		for t in _tramos(-LOTE * 0.5 + 0.3, LOTE * 0.5 - 0.3, huecos):
			_caja(lote, Vector3((t[0] + t[1]) * 0.5, 0.45, 0.3), Vector3(t[1] - t[0], 0.9, 0.06), M_PORTON, true)
	elif r < 0.6:
		for t in _tramos(-LOTE * 0.5 + 0.4, LOTE * 0.5 - 0.4, huecos):
			_caja(lote, Vector3((t[0] + t[1]) * 0.5, 0.45, 0.45), Vector3(t[1] - t[0], 0.9, 0.6), M_SETO, true)

	# Cerco alto de madera en un costado, desde la mitad de la casa hasta el fondo.
	var z_cerco := (retiro + 2.0) if con_casa else 2.0
	_caja(lote, Vector3(LOTE * 0.5, 0.9, (z_cerco + profundidad) * 0.5), Vector3(0.1, 1.8, profundidad - z_cerco), M_CERCO, true)
	if flyers_en_postes and rng.randf() < 0.5:
		_flyer(lote, Vector3(LOTE * 0.5 - 0.06, 1.3, z_cerco + 0.6), -PI * 0.5)

	# Árboles en el antejardín, lejos de la entrada y la puerta.
	var n_arboles := rng.randi_range(0, 2)
	for i in n_arboles:
		for intento in 8:
			var ax := rng.randf_range(-7.0, 7.0)
			if absf(ax - x_entrada) > 2.8 and absf(ax - x_puerta) > 1.8:
				var az := rng.randf_range(1.5, maxf(1.6, (retiro if con_casa else 10.0) - 1.0))
				_arbol(lote, Vector3(ax, 0, az), rng.randf_range(0.8, 1.35))
				break

	# Grifo en algunas esquinas.
	if rng.randf() < 0.3:
		_cilindro(lote, Vector3(-lado * 6.5, 0.3, -0.6), 0.11, 0.13, 0.6, M_HIDRANTE, 6, true)
		_esfera(lote, Vector3(-lado * 6.5, 0.62, -0.6), 0.1, M_HIDRANTE)


func _casa(padre: Node3D, pos: Vector3, ancho: float, fondo: float) -> float:
	var n := Node3D.new()
	n.position = pos
	padre.add_child(n)
	var pisos := 1 if rng.randf() < 0.45 else 2
	var alto := 3.0 if pisos == 1 else 5.6
	_caja(n, Vector3(0, alto * 0.5, 0), Vector3(ancho, alto, fondo),
		_mat(M_CASA, PALETA_CASAS[rng.randi() % PALETA_CASAS.size()]), true)

	# Techo a dos aguas: cumbrera a lo largo o a lo ancho.
	var alto_techo := ancho * rng.randf_range(0.22, 0.36)
	var prisma := PrismMesh.new()
	var techo := MeshInstance3D.new()
	if rng.randf() < 0.5:
		prisma.size = Vector3(ancho + 0.7, alto_techo, fondo + 0.7)
	else:
		prisma.size = Vector3(fondo + 0.7, alto_techo, ancho + 0.7)
		techo.rotation.y = PI * 0.5
	techo.mesh = prisma
	techo.material_override = _mat(M_TECHO, PALETA_TECHOS[rng.randi() % PALETA_TECHOS.size()])
	techo.position = Vector3(0, alto + alto_techo * 0.5, 0)
	n.add_child(techo)

	# Puerta, escalón y luz de entrada.
	var xp := rng.randf_range(-ancho * 0.5 + 1.2, ancho * 0.5 - 1.2)
	var zf := -fondo * 0.5
	_caja(n, Vector3(xp, 1.05, zf - 0.03), Vector3(1.0, 2.1, 0.06), M_PUERTA)
	_caja(n, Vector3(xp, 1.1, zf - 0.015), Vector3(1.2, 2.25, 0.03), M_MARCO)
	_caja(n, Vector3(xp, 0.1, zf - 0.6), Vector3(1.8, 0.2, 1.2), M_CONCRETO)
	if rng.randf() < 0.6:
		_caja(n, Vector3(xp + 0.8, 2.3, zf - 0.06), Vector3(0.1, 0.14, 0.1), M_AMPOLLETA)
		_luz(n, Vector3(xp + 0.8, 2.2, zf - 0.6), Color(1.0, 0.75, 0.45), 0.9, 5.0)
	if flyers_en_postes and rng.randf() < 0.25:
		_flyer(n, Vector3(xp - 0.9, 1.5, zf - 0.02), PI)

	# Ventanas: frente y fondo por piso, más una por costado.
	var luz_usada := false
	for piso in pisos:
		var y := 1.6 + piso * 2.6
		var cols := int(ancho / 2.3)
		for c in cols:
			var x := -ancho * 0.5 + (c + 0.5) * ancho / cols
			if piso == 0 and absf(x - xp) < 1.1:
				continue
			luz_usada = _ventana(n, Vector3(x, y, zf - 0.03), Vector3(1.0, 1.2, 0.05), Vector3(0, 0, -1), luz_usada) or luz_usada
			_ventana(n, Vector3(x, y, -zf + 0.03), Vector3(1.0, 1.2, 0.05), Vector3(0, 0, 1), true)
		for s in [-1.0, 1.0]:
			_ventana(n, Vector3(s * (ancho * 0.5 + 0.03), y, rng.randf_range(-1.5, 1.5)), Vector3(0.05, 1.2, 1.0), Vector3(s, 0, 0), true)

	_acometidas.append(n.to_global(Vector3(-xp * 0.3, alto - 0.3, zf - 0.05)))
	return pos.x + xp


func _ventana(padre: Node3D, pos: Vector3, tam: Vector3, normal: Vector3, sin_luz: bool) -> bool:
	var r := rng.randf()
	var mat: Material = M_VIDRIO
	var color_luz := Color.BLACK
	var tv := false
	if r < 0.22:
		mat = M_CALIDA; color_luz = Color(1.0, 0.7, 0.4)
	elif r < 0.29:
		mat = M_TV; color_luz = Color(0.4, 0.55, 1.0); tv = true
	elif r < 0.33:
		mat = M_FRIA; color_luz = Color(0.75, 0.85, 1.0)
	var marco := tam + Vector3(0.16, 0.16, 0.0) * Vector3(1.0 - absf(normal.x), 1.0, 1.0 - absf(normal.z)) \
		+ Vector3(0.0, 0.0, 0.16) * absf(normal.x)
	_caja(padre, pos - normal * 0.01, marco, M_MARCO)
	_caja(padre, pos, tam, mat)
	if mat != M_VIDRIO and not sin_luz:
		_luz(padre, pos + normal * 0.7 + Vector3(0, -0.4, 0), color_luz, 0.6 if not tv else 0.8, 4.5, tv)
		return true
	return false


func _garage(padre: Node3D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	padre.add_child(g)
	_caja(g, Vector3(0, 1.3, 0), Vector3(3.4, 2.6, 5.6), _mat(M_CASA, PALETA_CASAS[rng.randi() % PALETA_CASAS.size()]), true)
	_caja(g, Vector3(0, 2.66, 0), Vector3(3.7, 0.12, 5.9), M_NEGRO)
	_caja(g, Vector3(0, 1.05, -2.83), Vector3(2.7, 2.1, 0.05), M_PORTON)


func _auto(padre: Node3D, pos: Vector3, rot_y: float) -> void:
	var a := Node3D.new()
	a.position = pos
	a.rotation.y = rot_y
	padre.add_child(a)
	var mat := _mat(M_AUTO, PALETA_AUTOS[rng.randi() % PALETA_AUTOS.size()])
	_caja(a, Vector3(0, 0.62, 0), Vector3(1.75, 0.6, 4.3), mat, true)
	_caja(a, Vector3(0, 1.17, 0.25), Vector3(1.55, 0.5, 2.2), M_VIDRIO)
	_caja(a, Vector3(0, 1.44, 0.25), Vector3(1.6, 0.06, 2.1), mat)
	for rx in [-0.82, 0.82]:
		for rz in [-1.35, 1.35]:
			_cilindro(a, Vector3(rx, 0.32, rz), 0.32, 0.32, 0.22, M_NEGRO, 8, false, Vector3(0, 0, PI * 0.5))
	for sx in [-0.6, 0.6]:
		_caja(a, Vector3(sx, 0.8, 2.16), Vector3(0.32, 0.12, 0.02), M_TRASERA)
		_caja(a, Vector3(sx, 0.75, -2.16), Vector3(0.3, 0.12, 0.02), M_FARO)


func _arbol(padre: Node3D, pos: Vector3, escala: float) -> void:
	var t := Node3D.new()
	t.position = pos
	t.scale = Vector3.ONE * escala
	t.rotation.y = rng.randf() * TAU
	padre.add_child(t)
	var copa := _mat(M_COPA, Color(0.12, 0.26, 0.1).lerp(Color(0.2, 0.3, 0.12), rng.randf()))
	if rng.randf() < 0.35:
		# Pino.
		_cilindro(t, Vector3(0, 1.0, 0), 0.12, 0.18, 2.0, M_TRONCO, 5, true)
		for i in 3:
			_cilindro(t, Vector3(0, 2.2 + i * 1.1, 0), 0.0, 1.5 - i * 0.4, 1.8, copa, 7)
	else:
		_cilindro(t, Vector3(0, 1.4, 0), 0.14, 0.22, 2.8, M_TRONCO, 5, true)
		_esfera(t, Vector3(0, 3.3, 0), 1.6, copa, Vector3(1.0, 0.8, 1.0))
		_esfera(t, Vector3(0.7, 4.0, 0.3), 1.6, copa, Vector3(0.75, 0.65, 0.75))
		_esfera(t, Vector3(-0.6, 3.8, -0.4), 1.6, copa, Vector3(0.7, 0.6, 0.7))


# ---------------------------------------------------------------- calle: autos, faroles, postes

func _autos_en_calle() -> void:
	var a := Node3D.new()
	a.name = "Autos_Calle"
	_raiz.add_child(a)
	for carril in [[-12.95, PI * 0.5], [-16.05, -PI * 0.5]]:
		var x := -62.0
		while x < 62.0:
			var libre := absf(x) > 6.0
			for e in _entradas:
				if absf(x - e) < 3.5:
					libre = false
			if libre and rng.randf() < 0.4:
				_auto(a, Vector3(x, 0, carril[0]), carril[1] + rng.randf_range(-0.04, 0.04))
			x += rng.randf_range(7.0, 11.0)


func _faroles() -> void:
	var f := Node3D.new()
	f.name = "Faroles"
	_raiz.add_child(f)
	for x in [-55.0, -33.0, 27.0, 47.0]:
		_farol(f, Vector3(x, 0, -11.7), 0.0, rng.randf() < 0.2)
	for x in [-45.0, -21.0, 18.0, 38.0, 58.0]:
		_farol(f, Vector3(x, 0, -17.3), PI, rng.randf() < 0.2)
	for x in [-40.0, 0.0, 40.0]:
		_farol(f, Vector3(x, 0, 32.3), PI, false)


func _farol(padre: Node3D, pos: Vector3, rot: float, parpadea: bool) -> void:
	var n := Node3D.new()
	n.set_script(FAROL)
	n.position = pos
	n.rotation.y = rot
	n.set("parpadea", parpadea)
	padre.add_child(n)


func _postes_y_cables() -> void:
	var p := Node3D.new()
	p.name = "Postes_Luz"
	_raiz.add_child(p)
	var puntas: Array[Vector3] = []
	var cables := PackedVector3Array()
	var x := -66.0
	var anterior: Array = []
	while x <= 66.0:
		var base := Vector3(x, 0, -18.7)
		_cilindro(p, base + Vector3(0, 4.25, 0), 0.11, 0.15, 8.5, M_CERCO, 6, true)
		_caja(p, base + Vector3(0, 7.8, 0), Vector3(2.0, 0.12, 0.12), M_CERCO)
		var actuales := []
		for dx in [-0.85, 0.0, 0.85]:
			var punto := base + Vector3(dx, 7.92, 0)
			_cilindro(p, punto + Vector3(0, -0.04, 0), 0.03, 0.04, 0.1, M_METAL, 4)
			actuales.append(punto)
		if absf(x) < 1.0:
			_cilindro(p, base + Vector3(0, 6.6, 0.3), 0.32, 0.32, 0.9, M_METAL, 8)
		if flyers_en_postes:
			for i in rng.randi_range(1, 3):
				var ang := rng.randf() * TAU
				_flyer(p, base + Vector3(sin(ang) * 0.17, rng.randf_range(1.2, 1.9), cos(ang) * 0.17), ang)
		if not anterior.is_empty():
			for i in 3:
				_catenaria(cables, anterior[i], actuales[i], 0.7)
		anterior = actuales
		puntas.append(base + Vector3(0, 7.6, 0))
		x += 22.0

	# Acometidas: de cada casa al poste más cercano.
	for punto in _acometidas:
		var mejor := puntas[0]
		for q in puntas:
			if q.distance_to(punto) < mejor.distance_to(punto):
				mejor = q
		if mejor.distance_to(punto) < 34.0:
			_catenaria(cables, mejor, punto, 0.5)
	# Nuestra casa también.
	_catenaria(cables, Vector3(0, 7.6, -18.7), Vector3(2.5, 5.6, -10.05), 0.5)

	var malla := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = cables
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.02, 0.02, 0.03)
	var mi := MeshInstance3D.new()
	mi.name = "Cables"
	mi.mesh = malla
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


func _catenaria(lineas: PackedVector3Array, a: Vector3, b: Vector3, caida: float) -> void:
	var previo := a
	for i in range(1, 13):
		var t := i / 12.0
		var q := a.lerp(b, t) - Vector3(0, caida * 4.0 * t * (1.0 - t), 0)
		lineas.append(previo)
		lineas.append(q)
		previo = q


func _arboles_lejanos() -> void:
	var a := Node3D.new()
	a.name = "Arboles_Lejanos"
	_raiz.add_child(a)
	var x := -66.0
	while x < 66.0:
		_arbol(a, Vector3(x + rng.randf_range(-2, 2), 0, -42.5 + rng.randf_range(-1.5, 1.5)), rng.randf_range(1.3, 2.0))
		_arbol(a, Vector3(x + rng.randf_range(-2, 2), 0, 39.0 + rng.randf_range(-0.8, 0.8)), rng.randf_range(1.3, 2.0))
		x += rng.randf_range(5.0, 9.0)
	var z := -40.0
	while z < 38.0:
		_arbol(a, Vector3(-67.5, 0, z), rng.randf_range(1.3, 2.0))
		_arbol(a, Vector3(67.5, 0, z), rng.randf_range(1.3, 2.0))
		z += rng.randf_range(5.0, 9.0)
