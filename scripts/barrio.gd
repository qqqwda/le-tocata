@tool
extends Node3D
## Genera la villa alrededor de la casa de la abuela: un pasaje de Santiago en 2006.
## Casas de un piso con ampliaciones a la mala, rejas y panderetas, fachadas continuas,
## la botillería del frente, el almacén, un sitio eriazo, paradero, micro amarilla,
## quiltros, postes de concreto con cables enredados y zapatillas colgando.
## Determinista según `semilla`. Las texturas salen de tools/texturas.py (texturas/gen/).

@export var semilla: int = 1997:
	set(v): semilla = v; _pedir()
## Marca esta casilla en el editor para regenerar.
@export var regenerar: bool = false:
	set(v): _pedir()
@export var flyers_en_postes: bool = true:
	set(v): flyers_en_postes = v; _pedir()
@export var con_micro: bool = true:
	set(v): con_micro = v; _pedir()

const LOTE := 16.0
## Tramo de nuestra vereda que debe quedar libre (por ahí llega el público a la fila).
const VEREDA_LIBRE := Vector2(1.5, 19.5)
const MAX_LUCES_VENTANA := 12

const FAROL := preload("res://scripts/farol.gd")
const PARPADEO := preload("res://scripts/parpadeo.gd")
const QUILTRO := preload("res://scripts/barrio/quiltro.gd")
const MICRO := preload("res://scripts/barrio/micro.gd")
const SH_PSX := preload("res://shaders/psx.gdshader")
const SH_RECORTE := preload("res://shaders/psx_recorte.gdshader")
const SH_MANCHA := preload("res://shaders/psx_mancha.gdshader")
const RUIDO := preload("res://texturas/ruido_suciedad.tres")
const TEX := "res://texturas/gen/%s.png"

const M_AMPOLLETA := preload("res://materiales/ampolleta.tres")
const M_VIDRIO := preload("res://materiales/vidrio_oscuro.tres")
const M_FARO := preload("res://materiales/cooler_tapa.tres")
const M_TRASERA := preload("res://materiales/luz_trasera.tres")
const M_METAL := preload("res://materiales/metal.tres")
const M_PINTURA := preload("res://materiales/pintura_calle.tres")

const PALETA_MUROS: Array[Color] = [
	Color(0.62, 0.78, 0.86), Color(0.93, 0.7, 0.52), Color(0.93, 0.83, 0.47), Color(0.62, 0.82, 0.7),
	Color(0.86, 0.6, 0.6), Color(0.9, 0.88, 0.82), Color(0.76, 0.47, 0.34), Color(0.72, 0.64, 0.82),
	Color(0.92, 0.86, 0.7), Color(0.48, 0.66, 0.8), Color(0.78, 0.84, 0.5), Color(0.95, 0.62, 0.38),
]
const PALETA_REJAS: Array[Color] = [
	Color(0.14, 0.32, 0.18), Color(0.09, 0.09, 0.1), Color(0.38, 0.1, 0.12), Color(0.85, 0.85, 0.82),
	Color(0.15, 0.24, 0.45), Color(0.3, 0.2, 0.12), Color(0.55, 0.55, 0.58),
]
const PALETA_AUTOS: Array[Color] = [
	Color(0.5, 0.08, 0.08), Color(0.1, 0.15, 0.35), Color(0.6, 0.6, 0.62), Color(0.08, 0.08, 0.09),
	Color(0.75, 0.72, 0.6), Color(0.15, 0.3, 0.2), Color(0.55, 0.4, 0.15), Color(0.85, 0.85, 0.83),
]
const PALETA_COPAS: Array[Color] = [
	Color(0.32, 0.5, 0.22), Color(0.25, 0.42, 0.2), Color(0.42, 0.18, 0.28), Color(0.55, 0.5, 0.2),
	Color(0.3, 0.45, 0.25),
]
const PALETA_ZINC: Array[Color] = [
	Color(0.72, 0.74, 0.78), Color(0.6, 0.28, 0.2), Color(0.3, 0.45, 0.35), Color(0.62, 0.62, 0.62),
]
const VENTANAS_LUZ := ["ventana_visillo", "ventana_cortina", "ventana_cortina_verde"]
const LETREROS_REJA := ["letrero_se_vende", "letrero_perro", "letrero_pieza", "letrero_fletes", "letrero_perro"]

var rng := RandomNumberGenerator.new()
var _raiz: Node3D
var _pendiente := false
var _mats := {}
var _mallas := {}
var _texs := {}
var _acometidas: Array[Vector3] = []
var _flyers: Array[Material] = []
var _luces_ventana := 0
var _numero := 0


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
	_luces_ventana = 0
	_numero = 0
	_cargar_flyers()
	_raiz = Node3D.new()
	_raiz.name = "_gen_barrio"
	add_child(_raiz)

	_calles()
	# Nuestro lado del pasaje (vereda en z = -10, los lotes crecen hacia +z).
	_lote(Vector3(-48, 0, -10), 0.0, "villa", 25.0)
	_lote(Vector3(-32, 0, -10), 0.0, "continua", 25.0)
	_lote(Vector3(32, 0, -10), 0.0, "villa", 25.0)
	_lote(Vector3(48, 0, -10), 0.0, "sitio", 25.0)
	# Vecinos de al lado: las casas están en patio.tscn; aquí va su antejardín y su reja.
	_lote(Vector3(-16, 0, -10), 0.0, "frente", 25.0, -5.0)
	_lote(Vector3(16, 0, -10), 0.0, "frente", 25.0, 4.0)
	# Vereda de enfrente (z = -19, los lotes crecen hacia -z).
	var enfrente := {-48.0: "villa", -32.0: "almacen", -16.0: "villa", 0.0: "botilleria",
		16.0: "continua", 32.0: "villa", 48.0: "continua"}
	for x in enfrente:
		_lote(Vector3(x, 0, -19), PI, enfrente[x], 24.0)
	# Fila de atrás (dan a la calle trasera en z = 32; sus patios llegan al callejón).
	for x in [-48.0, -32.0, -16.0, 16.0, 32.0, 48.0]:
		_lote(Vector3(x, 0, 32), PI, "villa" if rng.randf() < 0.7 else "continua", 16.0)

	_autos_en_calle()
	_paradero(Vector3(-10.5, 0, -18.0))
	_letreros_calle()
	_postes_y_cables()
	_faroles()
	_arboles_lejanos()
	_blocks_lejanos()
	if con_micro:
		var m := MICRO.new()
		m.name = "Micro"
		_raiz.add_child(m)


# ================================================================ materiales

func _tex(nombre: String) -> Texture2D:
	if not _texs.has(nombre):
		_texs[nombre] = load(TEX % nombre)
	return _texs[nombre]


## Material PSX con textura proyectada en mundo (ladrillo, estuco, teja...).
func _m_tri(tex: String, col := Color.WHITE, esc := Vector2.ONE, girar := false, suciedad := 0.0) -> ShaderMaterial:
	var clave := "tri|%s|%s|%s|%s|%s" % [tex, col, esc, girar, suciedad]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SH_PSX
		m.set_shader_parameter("color_base", col)
		m.set_shader_parameter("usar_tri", true)
		m.set_shader_parameter("textura_tri", _tex(tex))
		m.set_shader_parameter("escala_tri", esc)
		m.set_shader_parameter("girar_tri_suelo", girar)
		if suciedad > 0.0:
			m.set_shader_parameter("textura_mundo", RUIDO)
			m.set_shader_parameter("intensidad_mundo", 0.2)
			m.set_shader_parameter("escala_mundo", 0.3)
			m.set_shader_parameter("suciedad_base", suciedad)
			m.set_shader_parameter("altura_suciedad", 0.9)
		_mats[clave] = m
	return _mats[clave]


## Material PSX de color plano (opcionalmente emisivo).
func _m_color(col: Color, emision := 0.0) -> ShaderMaterial:
	var clave := "col|%s|%s" % [col, emision]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SH_PSX
		m.set_shader_parameter("color_base", col)
		if emision > 0.0:
			m.set_shader_parameter("color_emision", col)
			m.set_shader_parameter("energia_emision", emision)
		_mats[clave] = m
	return _mats[clave]


## Material PSX con textura por UV (ventanas, puertas, letreros en quads).
func _m_uv(tex: String, col := Color.WHITE, emision := 0.0) -> ShaderMaterial:
	var clave := "uv|%s|%s|%s" % [tex, col, emision]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SH_PSX
		m.set_shader_parameter("color_base", col)
		m.set_shader_parameter("textura", _tex(tex))
		m.set_shader_parameter("emision_textura", emision)
		_mats[clave] = m
	return _mats[clave]


## Recorte por alfa: rejas (mundo) o protecciones, rayados y letreros (UV).
func _m_recorte(tex: String, col := Color.WHITE, mundo := false, tope := 1.8, esc := Vector2(1.0, 0.5556), repetir := false, emision := 0.0) -> ShaderMaterial:
	var clave := "rec|%s|%s|%s|%s|%s|%s|%s" % [tex, col, mundo, tope, esc, repetir, emision]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SH_RECORTE
		m.set_shader_parameter("textura", _tex(tex))
		m.set_shader_parameter("color_base", col)
		m.set_shader_parameter("mapeo_mundo", mundo)
		m.set_shader_parameter("tope", tope)
		m.set_shader_parameter("escala", esc)
		m.set_shader_parameter("repetir_v", repetir)
		m.set_shader_parameter("emision_textura", emision)
		_mats[clave] = m
	return _mats[clave]


func _m_mancha(tex: String, opacidad := 0.8) -> ShaderMaterial:
	var clave := "man|%s|%s" % [tex, opacidad]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SH_MANCHA
		m.set_shader_parameter("textura", _tex(tex))
		m.set_shader_parameter("opacidad", opacidad)
		_mats[clave] = m
	return _mats[clave]


func _color(paleta: Array) -> Color:
	var c: Color = paleta[rng.randi() % paleta.size()]
	return c.darkened(rng.randf_range(0.0, 0.12))


# ================================================================ primitivas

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


## Quad vertical. rot_y = PI lo deja mirando a -Z (hacia la calle en coordenadas de lote).
func _quad(padre: Node3D, pos: Vector3, tam: Vector2, mat: Material, rot_y := PI, rot_z := 0.0) -> MeshInstance3D:
	var clave := "quad%s" % tam
	if not _mallas.has(clave):
		var q := QuadMesh.new()
		q.size = tam
		_mallas[clave] = q
	var mi := MeshInstance3D.new()
	mi.mesh = _mallas[clave]
	mi.material_override = mat
	mi.position = pos
	mi.rotation = Vector3(0, rot_y, rot_z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi


## Calcomanía en el suelo (mancha, hojarasca), con dither.
## Altura de la cara superior del suelo en (x, z) del mundo: las calcomanías van 2 cm encima.
## Si quedan más cerca, pelean con el piso (z-fighting) y "cambian de color" al caminar.
func _suelo_y(x: float, z: float) -> float:
	if z > -12.0 and z < -10.0:
		return 0.04  # nuestra vereda (patio.tscn)
	if z >= -17.0 and z <= -12.0:
		return 0.02  # calle
	if z > -19.0 and z < -17.0:
		return 0.04  # vereda de enfrente
	if z >= 0.0 and z <= 15.0 and x > -6.5 and x < 5.5:
		return 0.02  # pasto del patio
	if z > -10.0 and z < 0.0 and x > 4.0 and x < 5.5:
		return 0.02  # pasillo
	return 0.035  # suelos de los lotes y entradas de autos


func _calco(padre: Node3D, pos: Vector3, tam: float, tex: String, opacidad := 0.8) -> void:
	var g := padre.global_transform * pos if padre.is_inside_tree() else pos
	var y := maxf(pos.y, _suelo_y(g.x, g.z)) + 0.02
	var mi := _quad(padre, Vector3(pos.x, y, pos.z), Vector2(tam, tam), _m_mancha(tex, opacidad), 0.0)
	mi.rotation = Vector3(-PI * 0.5, rng.randf() * TAU, 0)
	# rotation en orden YXZ: primero gira en Y, luego acuesta.
	mi.rotation_order = EULER_ORDER_YXZ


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
	var mi := _quad(padre, pos, tam, _flyers[rng.randi() % _flyers.size()], rot_y, rng.randf_range(-0.12, 0.12))
	mi.material_override = _flyers[rng.randi() % _flyers.size()]


func _rayado(padre: Node3D, pos: Vector3, rot_y: float, escala := 1.0) -> void:
	var t := "rayado_%d" % rng.randi_range(0, 5)
	_quad(padre, pos, Vector2(1.6, 0.8) * escala * rng.randf_range(0.8, 1.3), _m_recorte(t), rot_y, rng.randf_range(-0.08, 0.08))


# ================================================================ calles

func _calles() -> void:
	var c := Node3D.new()
	c.name = "Calles"
	_raiz.add_child(c)
	var concreto := _m_tri("concreto", Color(0.62, 0.61, 0.58))
	var asfalto := _m_tri("asfalto", Color(0.2, 0.2, 0.22), Vector2(0.5, 0.5))
	# Vereda de enfrente, calle y vereda traseras.
	_caja(c, Vector3(0, 0.02, -18), Vector3(140, 0.04, 2), concreto, true)
	_caja(c, Vector3(0, 0.02, 33), Vector3(140, 0.04, 2), concreto, true)
	_caja(c, Vector3(0, 0.01, 36.5), Vector3(140, 0.02, 5), asfalto, true)
	# Soleras (solo visuales, para no trabar al jugador). Algunos tramos pintados de amarillo.
	var solera := _m_tri("concreto", Color(0.7, 0.69, 0.66))
	var amarilla := _m_color(Color(0.85, 0.7, 0.15))
	for z in [-12.05, -16.95]:
		_caja(c, Vector3(0, 0.06, z), Vector3(140, 0.12, 0.14), solera)
	for x in [-34.0, 2.0]:
		_caja(c, Vector3(x, 0.125, -16.95), Vector3(6.0, 0.01, 0.15), amarilla)
	# Línea central segmentada, blanca y gastada.
	var linea := _m_color(Color(0.62, 0.62, 0.58))
	var x := -68.0
	while x < 68.0:
		_caja(c, Vector3(x, 0.025, -14.5), Vector3(rng.randf_range(1.2, 2.0), 0.01, 0.1), linea)
		x += 5.0
	# Lomo de toro.
	_lomo_de_toro(c, -21.0)
	_lomo_de_toro(c, 27.0)
	# Tapas de alcantarilla y cámaras.
	var tapa := _m_color(Color(0.13, 0.13, 0.14))
	for i in 7:
		var tx := rng.randf_range(-60.0, 60.0)
		_cilindro(c, Vector3(tx, 0.025, rng.randf_range(-15.8, -13.2)), 0.38, 0.38, 0.03, tapa, 10)
	for i in 5:
		_caja(c, Vector3(rng.randf_range(-60, 60), 0.045, -18.0), Vector3(0.6, 0.02, 0.6), tapa)
	# Manchas de aceite en la calle y hojarasca contra las soleras.
	for i in 26:
		_calco(c, Vector3(rng.randf_range(-62, 62), 0.0, rng.randf_range(-16.5, -12.5)), rng.randf_range(0.8, 2.2),
			"mancha_%d" % rng.randi_range(0, 3), rng.randf_range(0.4, 0.8))
	for i in 30:
		var lado := -12.35 if rng.randf() < 0.5 else -16.65
		_calco(c, Vector3(rng.randf_range(-62, 62), 0.0, lado), rng.randf_range(0.6, 1.1), "hojarasca", 1.0)
	for i in 16:
		_calco(c, Vector3(rng.randf_range(-62, 62), 0.03, rng.randf_range(-18.8, -17.2)), rng.randf_range(0.5, 1.2),
			"mancha_%d" % rng.randi_range(0, 3), 0.55)
	# Callejón trasero: pandereta larga detrás de todos los patios (deja libre nuestro patio).
	var pand := _m_tri("pandereta", Color(0.68, 0.68, 0.66), Vector2(0.5, 0.5), false, 0.4)
	for tramo in [[-64.0, -6.6], [5.6, 64.0]]:
		var largo: float = tramo[1] - tramo[0]
		_caja(c, Vector3((tramo[0] + tramo[1]) * 0.5, 1.0, 15.05), Vector3(largo, 2.0, 0.12), pand, true)


func _lomo_de_toro(padre: Node3D, x: float) -> void:
	_caja(padre, Vector3(x, 0.04, -14.5), Vector3(0.9, 0.08, 4.8), _m_tri("asfalto", Color(0.3, 0.3, 0.3), Vector2(0.5, 0.5)))
	var amarillo := _m_color(Color(0.85, 0.72, 0.15))
	var z := -16.6
	while z < -12.4:
		_caja(padre, Vector3(x, 0.085, z), Vector3(0.92, 0.01, 0.3), amarillo)
		z += 0.6


# ================================================================ lotes

## tipo: villa, continua, frente (solo antejardín), botilleria, almacen, sitio.
func _lote(origen: Vector3, rot: float, tipo: String, profundidad: float, entrada_x := 0.0) -> void:
	var lote := Node3D.new()
	lote.name = "Lote_%s_%d_%d" % [tipo, int(origen.x), int(origen.z)]
	lote.position = origen
	lote.rotation.y = rot
	_raiz.add_child(lote)

	var z_pandereta := 2.0
	var libres := []  # [x, medio_ancho] en la vereda que deben quedar libres
	match tipo:
		"villa":
			var r := _villa(lote)
			libres = r
			z_pandereta = 0.3
		"frente":
			libres = _solo_frente(lote, entrada_x)
			z_pandereta = 0.3
		"continua":
			libres = _continua(lote)
			z_pandereta = 9.0
		"botilleria":
			libres = _negocio(lote, "letrero_botilleria", true)
			z_pandereta = 9.0
		"almacen":
			libres = _negocio(lote, "letrero_almacen", false)
			z_pandereta = 9.0
		"sitio":
			_sitio(lote, profundidad)
			z_pandereta = 0.3

	# Pandereta lateral (deslinde con el vecino).
	var pand := _m_tri("pandereta", Color(0.68, 0.68, 0.66), Vector2(0.5, 0.5), false, 0.4)
	var largo := profundidad - z_pandereta
	_caja(lote, Vector3(LOTE * 0.5, 1.0, z_pandereta + largo * 0.5), Vector3(0.12, 2.0, largo), pand, true)
	if rng.randf() < 0.55:
		_rayado(lote, Vector3(LOTE * 0.5 - 0.07, 1.1, z_pandereta + rng.randf_range(1.0, 3.0)), -PI * 0.5)
	if flyers_en_postes and rng.randf() < 0.4:
		_flyer(lote, Vector3(LOTE * 0.5 - 0.07, 1.4, z_pandereta + 0.6), -PI * 0.5)

	_vereda(lote, origen, rot, libres)


## Árboles con el tronco pintado con cal, canastillos de basura, quiltros y manchas en la vereda.
func _vereda(lote: Node3D, origen: Vector3, rot: float, libres: Array) -> void:
	var signo := cos(rot)
	var libre := func(lx: float, margen: float) -> bool:
		var wx := origen.x + lx * signo
		if origen.z > -12.0 and origen.z < 0.0 and wx > VEREDA_LIBRE.x and wx < VEREDA_LIBRE.y:
			return false
		if origen.z < -15.0:
			if wx > -13.0 - margen and wx < -8.0 + margen:
				return false  # paradero
			var px := -66.0
			while px <= 66.0:
				if absf(wx - px) < 0.8 + margen:
					return false  # postes
				px += 22.0
		for l in libres:
			if absf(lx - l[0]) < l[1] + margen:
				return false
		return true
	if origen.z > 20.0:
		return  # calle trasera: casi no se ve.
	# Árbol de vereda.
	if rng.randf() < 0.75:
		for intento in 6:
			var ax := rng.randf_range(-6.5, 6.5)
			if libre.call(ax, 1.2):
				_caja(lote, Vector3(ax, 0.03, -1.15), Vector3(1.0, 0.05, 1.0), _m_tri("tierra"))
				_arbol(lote, Vector3(ax, 0, -1.15), rng.randf_range(0.75, 1.1), true)
				libres.append([ax, 0.8])
				break
	# Canastillo de basura con bolsas.
	if rng.randf() < 0.55:
		for intento in 6:
			var bx := rng.randf_range(-7.0, 7.0)
			if libre.call(bx, 0.5):
				_canastillo(lote, Vector3(bx, 0, -0.35))
				libres.append([bx, 0.5])
				break
	# Quiltro.
	if rng.randf() < 0.3:
		for intento in 6:
			var qx := rng.randf_range(-7.0, 7.0)
			if libre.call(qx, 0.6):
				_quiltro(lote, Vector3(qx, 0.04, -rng.randf_range(0.5, 1.6)), rng.randf() * TAU)
				break
	# Manchas y chicles.
	for i in 2:
		_calco(lote, Vector3(rng.randf_range(-7, 7), 0.03, -rng.randf_range(0.3, 1.7)), rng.randf_range(0.5, 1.0),
			"mancha_%d" % rng.randi_range(0, 3), 0.5)


func _villa(lote: Node3D) -> Array:
	var retiro := rng.randf_range(3.6, 6.0)
	var ancho := rng.randf_range(7.0, 9.2)
	var fondo := rng.randf_range(7.5, 10.0)
	var lado := -1.0 if rng.randf() < 0.5 else 1.0
	var cx := -lado * rng.randf_range(0.6, 1.4)
	cx = clampf(cx, -7.6 + ancho * 0.5, 7.6 - ancho * 0.5)
	var x_porton := clampf(cx + lado * (ancho * 0.5 + 1.6), -6.3, 6.3)
	var x_puerta := _casa(lote, Vector3(cx, 0, retiro + fondo * 0.5), ancho, fondo)

	# Suelo del antejardín.
	var suelos := ["baldosa", "tierra", "pasto", "concreto", "baldosa"]
	var suelo: String = suelos[rng.randi() % suelos.size()]
	_caja(lote, Vector3(0, 0.012, retiro * 0.5 + 0.15), Vector3(LOTE - 0.3, 0.025, retiro - 0.3),
		_m_tri(suelo, Color(0.85, 0.85, 0.85) if suelo == "concreto" else Color.WHITE))
	# Entrada de autos y caminito.
	_caja(lote, Vector3(x_porton, 0.02, (retiro + 3.0) * 0.5), Vector3(2.8, 0.03, retiro + 3.0), _m_tri("concreto", Color(0.62, 0.61, 0.58)))
	_caja(lote, Vector3(x_puerta, 0.022, retiro * 0.5), Vector3(1.0, 0.03, retiro), _m_tri("concreto", Color(0.66, 0.64, 0.6)))
	if rng.randf() < 0.6:
		var funda := rng.randf() < 0.2
		_auto(lote, Vector3(x_porton, 0, rng.randf_range(2.4, 3.2) + maxf(0.0, retiro - 4.5)), 0.0 if rng.randf() < 0.5 else PI, funda)
		_calco(lote, Vector3(x_porton, 0.02, 3.0), 1.6, "mancha_0", 0.7)

	_frente(lote, x_porton, x_puerta)
	_antejardin(lote, retiro, x_porton, x_puerta)
	return [[x_porton, 1.6], [x_puerta, 0.7]]


func _solo_frente(lote: Node3D, entrada_x: float) -> Array:
	var suelos := ["baldosa", "tierra", "pasto"]
	_caja(lote, Vector3(0, 0.012, 6.15), Vector3(LOTE - 0.3, 0.025, 12.0), _m_tri(suelos[rng.randi() % suelos.size()]))
	_caja(lote, Vector3(entrada_x, 0.02, 4.0), Vector3(2.8, 0.03, 8.0), _m_tri("concreto", Color(0.62, 0.61, 0.58)))
	var x_puerta := -entrada_x * 0.6
	_caja(lote, Vector3(x_puerta, 0.022, 3.0), Vector3(1.0, 0.03, 6.0), _m_tri("concreto", Color(0.66, 0.64, 0.6)))
	if rng.randf() < 0.7:
		_auto(lote, Vector3(entrada_x, 0, 3.0), 0.0 if rng.randf() < 0.5 else PI, rng.randf() < 0.25)
	_frente(lote, entrada_x, x_puerta)
	_antejardin(lote, 3.2, entrada_x, x_puerta)
	return [[entrada_x, 1.6], [x_puerta, 0.7]]


## Cierre del frente: reja sobre muro bajo, reja sola, muro con portón de planchas, o malla.
func _frente(lote: Node3D, x_porton: float, x_puerta: float) -> void:
	var z := 0.12
	var col_reja := _color(PALETA_REJAS)
	var reja := _m_recorte("reja", col_reja, true, 1.8)
	var estilo := rng.randf()
	var huecos := [[x_porton, 1.45], [x_puerta, 0.55]]
	var mat_muro: Material = _m_tri("ladrillo") if rng.randf() < 0.4 else _m_tri("estuco", _color(PALETA_MUROS), Vector2.ONE, false, 0.5)
	var pilares: Array[float] = [-LOTE * 0.5 + 0.2, x_porton - 1.5, x_porton + 1.5]

	if estilo < 0.62:
		# Reja sobre muro bajo (o sola). La reja cubre todo el ancho; el muro tapa la parte baja.
		_quad(lote, Vector3(0, 0.9, z), Vector2(LOTE - 0.3, 1.8), reja)
		if estilo < 0.45:
			for t in _tramos(-LOTE * 0.5 + 0.15, LOTE * 0.5 - 0.15, huecos):
				_caja(lote, Vector3((t[0] + t[1]) * 0.5, 0.3, z), Vector3(t[1] - t[0], 0.6, 0.22), mat_muro)
		# Portón un poco más oscuro (otra mano de pintura).
		_quad(lote, Vector3(x_porton, 0.9, z - 0.03), Vector2(2.9, 1.8), _m_recorte("reja", col_reja.darkened(0.25), true, 1.8))
		_quad(lote, Vector3(x_puerta, 0.95, z - 0.035), Vector2(1.0, 1.9), _m_recorte("puerta_reja", col_reja))
	elif estilo < 0.85:
		# Muro alto con portón de planchas y puerta de fierro.
		for t in _tramos(-LOTE * 0.5 + 0.15, LOTE * 0.5 - 0.15, huecos):
			_caja(lote, Vector3((t[0] + t[1]) * 0.5, 0.95, z), Vector3(t[1] - t[0], 1.9, 0.2), mat_muro)
			if rng.randf() < 0.35 and t[1] - t[0] > 2.5:
				_rayado(lote, Vector3((t[0] + t[1]) * 0.5, 1.0, z - 0.11), PI)
		_caja(lote, Vector3(x_porton, 0.95, z), Vector3(2.9, 1.9, 0.06), _m_tri("zinc", col_reja.lightened(0.2), Vector2(1.0, 1.0)))
		_caja(lote, Vector3(x_puerta, 0.95, z), Vector3(1.0, 1.9, 0.05), _m_tri("zinc", col_reja.lightened(0.2)))
		pilares.clear()
	else:
		# Malla Acma con postes.
		var malla := _m_recorte("malla", Color(0.7, 0.72, 0.7), true, 1.6, Vector2(2.0, 2.0), true)
		_quad(lote, Vector3(0, 0.8, z), Vector2(LOTE - 0.3, 1.6), malla)
		var px := -LOTE * 0.5 + 0.2
		while px < LOTE * 0.5:
			_cilindro(lote, Vector3(px, 0.85, z), 0.035, 0.035, 1.7, M_METAL, 5)
			px += 2.5
		pilares.clear()
	# Colisión: todo el frente (no se entra a los antejardines ajenos).
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(LOTE - 0.3, 1.8, 0.25)
	forma.shape = caja
	forma.position = Vector3(0, 0.9, z)
	cuerpo.add_child(forma)
	lote.add_child(cuerpo)

	if not pilares.is_empty():
		pilares.append(x_puerta - 0.55)
		pilares.append(x_puerta + 0.55)
		pilares.append(LOTE * 0.5 - 0.2)
		for px in pilares:
			_caja(lote, Vector3(px, 0.95, z), Vector3(0.28, 1.9, 0.28), mat_muro)
			_caja(lote, Vector3(px, 1.93, z), Vector3(0.34, 0.06, 0.34), _m_color(Color(0.6, 0.58, 0.55)))
	# Medidor de luz y número.
	var xm := x_porton + (1.5 if x_porton < 0.0 else -1.5)
	_caja(lote, Vector3(xm, 1.35, z - 0.2), Vector3(0.32, 0.42, 0.14), _m_color(Color(0.55, 0.57, 0.6)))
	_caja(lote, Vector3(xm, 1.4, z - 0.275), Vector3(0.16, 0.16, 0.01), _m_color(Color(0.15, 0.18, 0.2)))
	_quad(lote, Vector3(x_puerta + 0.55, 1.55, z - 0.15), Vector2(0.32, 0.12), _m_uv("numero_%d" % (_numero % 6)))
	_numero += 1
	# Letrero colgado en la reja.
	if rng.randf() < 0.45:
		var t: String = LETREROS_REJA[rng.randi() % LETREROS_REJA.size()]
		var lx := rng.randf_range(-6.0, 6.0)
		if absf(lx - x_porton) > 1.6 and absf(lx - x_puerta) > 0.8:
			var tam := Vector2(0.6, 0.3) if t != "letrero_perro" else Vector2(0.55, 0.22)
			_quad(lote, Vector3(lx, 1.25, z - 0.06), tam, _m_recorte(t), PI, rng.randf_range(-0.06, 0.06))


func _antejardin(lote: Node3D, retiro: float, x_porton: float, x_puerta: float) -> void:
	# Árbol frutal o palto.
	if rng.randf() < 0.6:
		for intento in 8:
			var ax := rng.randf_range(-6.5, 6.5)
			if absf(ax - x_porton) > 2.6 and absf(ax - x_puerta) > 1.6:
				_arbol(lote, Vector3(ax, 0, rng.randf_range(1.4, maxf(1.5, retiro - 1.2))), rng.randf_range(0.6, 0.95))
				break
	# Maceteros (tarros pintados y macetas de greda) junto a la reja.
	var greda := _m_color(Color(0.62, 0.34, 0.22))
	for i in rng.randi_range(1, 4):
		var mx := rng.randf_range(-7.0, 7.0)
		if absf(mx - x_porton) < 1.6 or absf(mx - x_puerta) < 0.8:
			continue
		var mz := rng.randf_range(0.5, 1.0)
		var tarro := rng.randf() < 0.4
		var mat: Material = _m_color(_color(PALETA_MUROS)) if tarro else greda
		_cilindro(lote, Vector3(mx, 0.18, mz), 0.17 if tarro else 0.2, 0.17 if tarro else 0.14, 0.36, mat, 6)
		_esfera(lote, Vector3(mx, 0.45, mz), 0.24, _m_tri("hojas", _color(PALETA_COPAS)), Vector3(1, rng.randf_range(0.7, 1.4), 1))
	# Quiltro de la casa.
	if rng.randf() < 0.3:
		var qx := rng.randf_range(-6.0, 6.0)
		if absf(qx - x_porton) > 1.6:
			_quiltro(lote, Vector3(qx, 0.03, rng.randf_range(1.0, retiro - 0.6)), rng.randf() * TAU)
	# Bicicleta apoyada en la reja.
	if rng.randf() < 0.2:
		_bicicleta(lote, Vector3(rng.randf_range(-6.0, 6.0), 0, 0.45))


# ---------------------------------------------------------------- casas

func _casa(padre: Node3D, pos: Vector3, ancho: float, fondo: float) -> float:
	var n := Node3D.new()
	n.position = pos
	padre.add_child(n)
	var pisos := 1 if rng.randf() < 0.75 else 2
	var alto := 2.7 if pisos == 1 else 5.2
	var col := _color(PALETA_MUROS)
	var muro := _m_tri("estuco", col, Vector2.ONE, false, 0.55)
	_caja(n, Vector3(0, alto * 0.5, 0), Vector3(ancho, alto, fondo), muro, true)
	# Zócalo.
	var zocalo: Material = _m_tri("ladrillo") if rng.randf() < 0.35 else _m_tri("estuco", col.darkened(0.35), Vector2.ONE, false, 0.4)
	_caja(n, Vector3(0, 0.3, 0), Vector3(ancho + 0.04, 0.6, fondo + 0.04), zocalo)

	var zf := -fondo * 0.5
	var ampliacion := pisos == 1 and rng.randf() < 0.4
	_techo(n, ancho, fondo, alto, col, ampliacion)
	if ampliacion:
		_ampliacion(n, ancho, fondo, alto)

	# Puerta, escalón, toldo y luz de entrada.
	var xp := rng.randf_range(-ancho * 0.5 + 1.2, ancho * 0.5 - 1.2)
	var puertas := ["puerta_madera", "puerta_verde", "puerta_azul"]
	_caja(n, Vector3(xp, 1.08, zf - 0.02), Vector3(1.16, 2.22, 0.05), _m_color(Color(0.82, 0.8, 0.76)))
	_quad(n, Vector3(xp, 1.03, zf - 0.05), Vector2(0.95, 2.05), _m_uv(puertas[rng.randi() % puertas.size()]))
	if rng.randf() < 0.45:
		_quad(n, Vector3(xp, 1.03, zf - 0.12), Vector2(1.0, 2.1), _m_recorte("puerta_reja", _color(PALETA_REJAS)))
	_caja(n, Vector3(xp, 0.08, zf - 0.45), Vector3(1.5, 0.16, 0.9), _m_tri("concreto", Color(0.66, 0.64, 0.6)))
	if rng.randf() < 0.4:
		var toldo_col: Color = [Color(0.3, 0.55, 0.4), Color(0.35, 0.45, 0.65), Color(0.7, 0.72, 0.74)][rng.randi() % 3]
		_caja(n, Vector3(xp, 2.45, zf - 0.55), Vector3(1.6, 0.05, 1.1), _m_tri("zinc", toldo_col), false, Vector3(-0.18, 0, 0))
	if rng.randf() < 0.55:
		_caja(n, Vector3(xp + 0.75, 2.25, zf - 0.06), Vector3(0.1, 0.14, 0.1), M_AMPOLLETA)
		if _luces_ventana < MAX_LUCES_VENTANA + 4:
			_luz(n, Vector3(xp + 0.75, 2.1, zf - 0.6), Color(1.0, 0.75, 0.45), 0.8, 4.5)
			_luces_ventana += 1
	# Balón de gas.
	if rng.randf() < 0.55:
		var bx := xp + (1.0 if rng.randf() < 0.5 else -1.0)
		_balon_gas(n, Vector3(clampf(bx, -ancho * 0.5 + 0.3, ancho * 0.5 - 0.3), 0, zf - 0.3))
	if flyers_en_postes and rng.randf() < 0.2:
		_flyer(n, Vector3(xp - 0.8, 1.5, zf - 0.02), PI)

	# Ventanas: frente (con protecciones) y costados.
	var con_rejas := rng.randf() < 0.75
	var col_rejas := _color(PALETA_REJAS)
	var luz_usada := false
	for piso in pisos:
		var y := 1.55 + piso * 2.5
		var cols := maxi(1, int(ancho / 2.6))
		for c in cols:
			var x := -ancho * 0.5 + (c + 0.5) * ancho / cols
			if piso == 0 and absf(x - xp) < 1.2:
				continue
			luz_usada = _ventana(n, Vector3(x, y, zf), Vector2(1.3, 1.15), con_rejas, col_rejas, not luz_usada) or luz_usada
		for s in [-1.0, 1.0]:
			_ventana(n, Vector3(s * ancho * 0.5, y, rng.randf_range(-1.5, 1.5)), Vector2(1.0, 1.0), false, col_rejas, false, s)
	# Medidor y acometida.
	_acometidas.append(n.to_global(Vector3(-xp * 0.3, alto - 0.3, zf - 0.05)))
	return pos.x + xp


func _techo(n: Node3D, ancho: float, fondo: float, alto: float, col_muro: Color, plano: bool) -> void:
	var es_teja := rng.randf() < 0.5
	var col_zinc := _color(PALETA_ZINC)
	if plano or rng.randf() < 0.25:
		# Techo de una agua (zinc), apenas inclinado hacia atrás.
		_caja(n, Vector3(0, alto + 0.2, 0), Vector3(ancho + 0.5, 0.06, fondo + 0.5), _m_tri("zinc", col_zinc, Vector2.ONE, true),
			false, Vector3(-0.07, 0, 0))
		_caja(n, Vector3(0, alto + 0.12, -fondo * 0.5 - 0.24), Vector3(ancho + 0.5, 0.25, 0.05), _m_color(Color(0.85, 0.84, 0.8)))
		return
	var alto_techo := ancho * rng.randf_range(0.13, 0.2)
	var prisma := PrismMesh.new()
	var techo := MeshInstance3D.new()
	var cumbrera_x := rng.randf() < 0.55  # cumbrera paralela a la calle
	var mat: Material
	if cumbrera_x:
		prisma.size = Vector3(fondo + 0.6, alto_techo, ancho + 0.6)
		techo.rotation.y = PI * 0.5
		mat = _m_tri("teja", Color.WHITE, Vector2.ONE, false) if es_teja else _m_tri("zinc", col_zinc, Vector2.ONE, false)
	else:
		prisma.size = Vector3(ancho + 0.6, alto_techo, fondo + 0.6)
		mat = _m_tri("teja", Color.WHITE, Vector2.ONE, true) if es_teja else _m_tri("zinc", col_zinc, Vector2.ONE, true)
	techo.mesh = prisma
	techo.material_override = mat
	techo.position = Vector3(0, alto + alto_techo * 0.5, 0)
	n.add_child(techo)
	if not cumbrera_x:
		# Frontón de estuco hacia la calle.
		var fronton := MeshInstance3D.new()
		var p2 := PrismMesh.new()
		p2.size = Vector3(ancho + 0.2, alto_techo * 0.9, 0.04)
		fronton.mesh = p2
		fronton.material_override = _m_tri("estuco", col_muro.lightened(0.08))
		fronton.position = Vector3(0, alto + alto_techo * 0.45, -fondo * 0.5 - 0.32)
		n.add_child(fronton)
	# Antena de TV.
	if rng.randf() < 0.65:
		var ax := rng.randf_range(-ancho * 0.3, ancho * 0.3)
		var base_y := alto + alto_techo * 0.5
		_cilindro(n, Vector3(ax, base_y + 1.0, rng.randf_range(-1.0, 1.0)), 0.025, 0.025, 2.0, M_METAL, 4)
		for k in 3:
			_caja(n, Vector3(ax, base_y + 1.4 + k * 0.25, 0), Vector3(0.9 - k * 0.2, 0.02, 0.02), M_METAL, false, Vector3(0, rng.randf_range(-0.2, 0.2), 0))
	elif rng.randf() < 0.2:
		# Antena satelital chica.
		_esfera(n, Vector3(ancho * 0.3, alto + 0.6, -fondo * 0.2), 0.3, _m_color(Color(0.8, 0.8, 0.78)), Vector3(1, 1, 0.3))


func _ampliacion(n: Node3D, ancho: float, fondo: float, alto: float) -> void:
	var w := ancho * rng.randf_range(0.45, 0.65)
	var d := fondo * rng.randf_range(0.5, 0.75)
	var x := rng.randf_range(-ancho * 0.5 + w * 0.5, ancho * 0.5 - w * 0.5)
	var h := 2.3
	var mat: Material
	if rng.randf() < 0.5:
		mat = _m_tri("zinc", _color(PALETA_ZINC))
	else:
		mat = _m_tri("madera_pintada", _color(PALETA_MUROS), Vector2.ONE, false, 0.3)
	var y0 := alto + 0.25
	_caja(n, Vector3(x, y0 + h * 0.5, 0.3), Vector3(w, h, d), mat, true)
	_caja(n, Vector3(x, y0 + h + 0.08, 0.3), Vector3(w + 0.4, 0.06, d + 0.4), _m_tri("zinc", _color(PALETA_ZINC), Vector2.ONE, true),
		false, Vector3(-0.06, 0, 0))
	_ventana(n, Vector3(x, y0 + 1.2, 0.3 - d * 0.5), Vector2(1.1, 0.9), false, Color.WHITE, true)


## Ventana con marco, vidrio (textura con cortinas o TV) y, a veces, protección de fierro.
## `lado`: 0 = frente (-Z), -1/1 = costados (-X/+X). Devuelve true si puso una luz.
func _ventana(n: Node3D, pos: Vector3, tam: Vector2, con_reja: bool, col_reja: Color, puede_luz: bool, lado := 0.0) -> bool:
	var r := rng.randf()
	var tex := "ventana_oscura"
	var color_luz := Color.BLACK
	var tv := false
	if r < 0.26:
		tex = VENTANAS_LUZ[rng.randi() % VENTANAS_LUZ.size()]
		color_luz = Color(1.0, 0.68, 0.38)
	elif r < 0.34:
		tex = "ventana_tv"; color_luz = Color(0.4, 0.55, 1.0); tv = true
	elif r < 0.38:
		tex = "ventana_fluorescente"; color_luz = Color(0.75, 0.9, 0.85)
	var rot_y := PI if lado == 0.0 else lado * PI * 0.5
	var normal := Vector3(0, 0, -1) if lado == 0.0 else Vector3(lado, 0, 0)
	var marco_tam := Vector3(tam.x + 0.16, tam.y + 0.16, 0.05) if lado == 0.0 else Vector3(0.05, tam.y + 0.16, tam.x + 0.16)
	_caja(n, pos + normal * 0.01, marco_tam, _m_color(Color(0.82, 0.82, 0.8)))
	_quad(n, pos + normal * 0.04, tam, _m_uv(tex, Color.WHITE, 0.0 if tex == "ventana_oscura" else 1.1), rot_y)
	# Alféizar.
	if lado == 0.0:
		_caja(n, pos + Vector3(0, -tam.y * 0.5 - 0.1, -0.08), Vector3(tam.x + 0.3, 0.06, 0.16), _m_color(Color(0.75, 0.74, 0.7)))
	if con_reja:
		_quad(n, pos + normal * 0.13, tam + Vector2(0.1, 0.1), _m_recorte("reja_ventana", col_reja), rot_y)
	if tex != "ventana_oscura" and puede_luz and _luces_ventana < MAX_LUCES_VENTANA and rng.randf() < 0.6:
		_luz(n, pos + normal * 0.8 + Vector3(0, -0.4, 0), color_luz, 0.55 if not tv else 0.75, 4.5, tv)
		_luces_ventana += 1
		return true
	return false


## Dos o tres casas pareadas en la línea de la vereda, sin antejardín.
func _continua(lote: Node3D) -> Array:
	var cuantas := 2 if rng.randf() < 0.6 else 3
	var w := LOTE / cuantas
	var libres := []
	for i in cuantas:
		var x := -LOTE * 0.5 + (i + 0.5) * w
		libres.append_array(_fachada(lote, x, w, 9.0, rng.randf_range(3.0, 3.8)))
	return libres


## Fachada continua de una casa en la línea de edificación (frente en z = 0.15).
func _fachada(lote: Node3D, x: float, w: float, fondo: float, alto: float, negocio := false) -> Array:
	var col := _color(PALETA_MUROS)
	var zf := 0.15
	_caja(lote, Vector3(x, alto * 0.5, zf + fondo * 0.5), Vector3(w - 0.04, alto, fondo), _m_tri("estuco", col, Vector2.ONE, false, 0.6), true)
	# Cornisa y zócalo.
	_caja(lote, Vector3(x, alto - 0.12, zf - 0.06), Vector3(w, 0.24, 0.14), _m_tri("estuco", col.lightened(0.15)))
	_caja(lote, Vector3(x, 0.35, zf - 0.03), Vector3(w - 0.04, 0.7, 0.08), _m_tri("estuco", col.darkened(0.35), Vector2.ONE, false, 0.4))
	# Techo de teja asomando detrás del parapeto.
	var prisma := PrismMesh.new()
	prisma.size = Vector3(fondo - 0.4, 1.2, w - 0.1)
	var techo := MeshInstance3D.new()
	techo.mesh = prisma
	techo.rotation.y = PI * 0.5
	techo.position = Vector3(x, alto + 0.35, zf + fondo * 0.5 + 0.3)
	techo.material_override = _m_tri("teja", Color(0.9, 0.9, 0.9))
	lote.add_child(techo)
	if negocio:
		return []
	var libres := []
	var xp := x + rng.randf_range(-w * 0.25, w * 0.25)
	if rng.randf() < 0.25 and w > 6.0:
		# Garage con cortina metálica.
		var xg := x - w * 0.25
		_quad(lote, Vector3(xg, 1.15, zf - 0.02), Vector2(2.6, 2.3), _m_uv("cortina_metalica"))
		if rng.randf() < 0.6:
			_rayado(lote, Vector3(xg, 1.2, zf - 0.04), PI)
		xp = x + w * 0.25
		libres.append([xg, 1.5])
	var puertas := ["puerta_madera", "puerta_verde", "puerta_azul"]
	_caja(lote, Vector3(xp, 1.12, zf - 0.02), Vector3(1.12, 2.3, 0.05), _m_color(Color(0.8, 0.78, 0.74)))
	_quad(lote, Vector3(xp, 1.08, zf - 0.05), Vector2(0.95, 2.15), _m_uv(puertas[rng.randi() % puertas.size()]))
	libres.append([xp, 0.6])
	# Ventanas altas con protección.
	var col_reja := _color(PALETA_REJAS)
	var puso_luz := false
	for vx in [xp - 1.6, xp + 1.6]:
		if absf(vx - x) > w * 0.5 - 0.7:
			continue
		if libres.size() > 1 and absf(vx - libres[0][0]) < 1.6:
			continue
		puso_luz = _ventana(lote, Vector3(vx, 1.7, zf), Vector2(1.0, 1.5), true, col_reja, not puso_luz) or puso_luz
	if rng.randf() < 0.3:
		_rayado(lote, Vector3(x + rng.randf_range(-w * 0.3, w * 0.3), 0.9, zf - 0.04), PI)
	if flyers_en_postes and rng.randf() < 0.35:
		_flyer(lote, Vector3(xp + 0.8, 1.5, zf - 0.04), PI)
	_acometidas.append(lote.to_global(Vector3(x, alto - 0.3, zf - 0.05)))
	return libres


## Negocio de barrio en la esquina: botillería o almacén, con la casa del dueño al lado.
func _negocio(lote: Node3D, letrero: String, botilleria: bool) -> Array:
	var x := -3.5
	var w := 9.0
	var alto := 3.6
	var zf := 0.15
	var prof := 1.1  # profundidad del local abierto a la vereda
	var col := _color(PALETA_MUROS)
	var muro := _m_tri("estuco", col, Vector2.ONE, false, 0.6)
	# Cuerpo del local, retranqueado, y el frente con el vano de la reja.
	_caja(lote, Vector3(x, alto * 0.5, zf + prof + (9.0 - prof) * 0.5), Vector3(w - 0.04, alto, 9.0 - prof), muro, true)
	var hx := x - 0.5
	var hw := 4.6
	var hh := 2.6
	var izq := (hx - hw * 0.5) - (x - w * 0.5)
	var der := (x + w * 0.5) - (hx + hw * 0.5)
	_caja(lote, Vector3(x - w * 0.5 + izq * 0.5, alto * 0.5, zf + prof * 0.5), Vector3(izq, alto, prof), muro, true)
	_caja(lote, Vector3(x + w * 0.5 - der * 0.5, alto * 0.5, zf + prof * 0.5), Vector3(der, alto, prof), muro, true)
	_caja(lote, Vector3(hx, hh + (alto - hh) * 0.5, zf + prof * 0.5), Vector3(hw, alto - hh, prof), muro)
	_caja(lote, Vector3(x, alto - 0.12, zf - 0.06), Vector3(w, 0.24, 0.14), _m_tri("estuco", col.lightened(0.15)))
	_caja(lote, Vector3(x, 0.35, zf - 0.03), Vector3(w - 0.04, 0.7, 0.08), _m_tri("estuco", col.darkened(0.35), Vector2.ONE, false, 0.4))
	_caja(lote, Vector3(hx, 0.012, zf + prof * 0.5), Vector3(hw, 0.025, prof), _m_tri("baldosa"))
	_fachada(lote, x + w * 0.5 + 3.5, 7.0, 9.0, 3.2)
	# Interior del local iluminado (pared del fondo en z = zf + prof).
	var hueco := Vector3(hx, 1.3, zf + prof)
	var interior := Node3D.new()
	interior.position = hueco
	lote.add_child(interior)
	var fondo_local := _m_color(Color(0.92, 0.95, 0.9), 0.35)
	_quad(interior, Vector3(0, 0.0, -0.02), Vector2(4.6, 2.6), fondo_local)
	_quad(interior, Vector3(0, 1.28, -prof * 0.5), Vector2(4.6, prof), _m_color(Color(0.85, 0.88, 0.85), 0.5), 0.0).rotation.x = PI * 0.5
	# Estanterías con mercadería (cajas de colores que brillan un poco).
	var colores: Array[Color] = [Color(0.85, 0.15, 0.1), Color(0.95, 0.8, 0.2), Color(0.2, 0.5, 0.85), Color(0.2, 0.65, 0.3),
		Color(0.9, 0.5, 0.15), Color(0.55, 0.25, 0.15)]
	for fila in 3:
		_caja(interior, Vector3(0, -0.5 + fila * 0.6, -0.12), Vector3(4.2, 0.04, 0.1), _m_color(Color(0.5, 0.42, 0.3)))
		var px := -2.0
		while px < 2.0:
			var tam := Vector3(rng.randf_range(0.08, 0.2), rng.randf_range(0.15, 0.35), 0.06)
			if botilleria and rng.randf() < 0.6:
				tam = Vector3(0.07, 0.32, 0.06)
				_caja(interior, Vector3(px, -0.48 + fila * 0.6 + tam.y * 0.5, -0.11), tam,
					_m_color([Color(0.2, 0.45, 0.2), Color(0.45, 0.28, 0.12), Color(0.8, 0.8, 0.75)][rng.randi() % 3], 0.25))
			else:
				_caja(interior, Vector3(px, -0.48 + fila * 0.6 + tam.y * 0.5, -0.11), tam, _m_color(colores[rng.randi() % colores.size()], 0.25))
			px += tam.x + 0.03
	# Mesón y reja con ventanita (en 2006 se atiende por la reja).
	_caja(interior, Vector3(0, -0.85, -0.45), Vector3(4.4, 0.9, 0.5), _m_tri("madera", Color(0.8, 0.8, 0.8)), true)
	_quad(interior, Vector3(0, 0.0, -prof + 0.02), Vector2(4.6, 2.6), _m_recorte("reja", Color(0.25, 0.27, 0.3), true, hueco.y + 1.3, Vector2(1.0, 0.385)))
	_caja(interior, Vector3(0.3, -0.25, -prof + 0.02), Vector3(0.7, 0.5, 0.04), _m_color(Color(0.25, 0.27, 0.3)))  # ventanita
	# Cortina metálica a medio bajar.
	_quad(interior, Vector3(0, 0.95, -prof - 0.01), Vector2(4.6, 0.7), _m_uv("cortina_metalica"))
	# Letrero sobre el local, con su ampolleta.
	_quad(lote, Vector3(x, 3.05, zf - 0.12), Vector2(4.6, 1.15), _m_uv(letrero, Color.WHITE, 0.35))
	_caja(lote, Vector3(x, 3.75, zf - 0.4), Vector3(0.12, 0.1, 0.5), M_METAL)
	# Luz fluorescente fría saliendo del local.
	var l := OmniLight3D.new()
	l.position = hueco + Vector3(0, 0.6, -prof - 1.2)
	l.light_color = Color(0.82, 0.95, 0.9) if not botilleria else Color(1.0, 0.88, 0.7)
	l.light_energy = 2.2
	l.omni_range = 7.5
	l.light_volumetric_fog_energy = 1.2
	lote.add_child(l)
	# Afiches y stickers pegados en la fachada.
	if flyers_en_postes:
		for i in 4:
			_flyer(lote, Vector3(x + 2.6 + i * 0.36, rng.randf_range(1.2, 2.0), zf - 0.04), PI)
	_rayado(lote, Vector3(x - 3.6, 0.9, zf - 0.04), PI, 0.8)
	# Afuera: cajones de bebida, banca y un quiltro esperando.
	var cajon := [Color(0.75, 0.12, 0.1), Color(0.95, 0.75, 0.1), Color(0.15, 0.3, 0.6)]
	for i in rng.randi_range(3, 6):
		var cx := x + 2.6 + (i % 3) * 0.5
		var cy := 0.15 + (i / 3) * 0.3
		_caja(lote, Vector3(cx, cy, zf - 0.35), Vector3(0.46, 0.3, 0.34), _m_color(cajon[rng.randi() % cajon.size()]), i < 3)
	_caja(lote, Vector3(x - 3.2, 0.42, zf - 0.4), Vector3(1.6, 0.06, 0.4), _m_tri("madera"), true)
	for bx in [-0.7, 0.7]:
		_caja(lote, Vector3(x - 3.2 + bx, 0.2, zf - 0.4), Vector3(0.06, 0.4, 0.36), _m_tri("madera"))
	_quiltro(lote, Vector3(x - 1.8, 0.04, -0.6), rng.randf() * TAU)
	if botilleria:
		# Teléfono público en la vereda.
		_telefono(lote, Vector3(x + 4.2, 0, -1.4))
	else:
		_caja(lote, Vector3(x + 2.9, 0.012, -1.0), Vector3(1.4, 0.02, 1.4), _m_mancha("mancha_1", 0.7))
	return [[x - 3.2, 1.0], [x + 3.2, 1.0], [x - 1.8, 0.6], [x + 4.2, 0.6]]


## Sitio eriazo: malla, tierra, maleza, un auto botado y neumáticos.
func _sitio(lote: Node3D, profundidad: float) -> void:
	_caja(lote, Vector3(0, 0.015, profundidad * 0.5), Vector3(LOTE - 0.2, 0.03, profundidad), _m_tri("tierra"))
	for i in 9:
		_esfera(lote, Vector3(rng.randf_range(-7, 7), 0.15, rng.randf_range(1.5, 14.0)), 0.4,
			_m_tri("hojas", Color(0.5, 0.52, 0.25)), Vector3(1.0, rng.randf_range(0.4, 0.9), 1.0))
	var malla := _m_recorte("malla", Color(0.6, 0.62, 0.6), true, 1.7, Vector2(2.0, 2.0), true)
	_quad(lote, Vector3(0, 0.85, 0.12), Vector2(LOTE - 0.3, 1.7), malla)
	var px := -LOTE * 0.5 + 0.2
	while px < LOTE * 0.5:
		_cilindro(lote, Vector3(px, 0.9, 0.12), 0.04, 0.04, 1.8, M_METAL, 5)
		px += 2.6
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(LOTE - 0.3, 1.8, 0.25)
	forma.shape = caja
	forma.position = Vector3(0, 0.9, 0.12)
	cuerpo.add_child(forma)
	lote.add_child(cuerpo)
	_quad(lote, Vector3(2.5, 1.1, 0.08), Vector2(0.6, 0.3), _m_recorte("letrero_se_vende"), PI, 0.05)
	# Auto botado, sin ruedas y oxidado.
	var a := Node3D.new()
	a.position = Vector3(-2.5, -0.25, 6.0)
	a.rotation = Vector3(0.0, 0.4, 0.06)
	lote.add_child(a)
	var oxido := _m_tri("zinc", Color(0.55, 0.32, 0.2))
	_caja(a, Vector3(0, 0.62, 0), Vector3(1.7, 0.6, 4.1), oxido, true)
	_caja(a, Vector3(0, 1.15, 0.2), Vector3(1.5, 0.48, 2.0), M_VIDRIO)
	_caja(a, Vector3(0, 1.41, 0.2), Vector3(1.55, 0.05, 1.9), oxido)
	_rayado(a, Vector3(0.86, 0.7, 0), PI * 0.5, 0.6)
	for i in 4:
		_cilindro(lote, Vector3(rng.randf_range(1.0, 5.0), 0.12 + i * 0.0, rng.randf_range(3.0, 10.0)), 0.36, 0.36, 0.24,
			_m_color(Color(0.06, 0.06, 0.06)), 8)
	# Mural en la pandereta del costado (mirando a la calle desde el sitio).
	_quad(lote, Vector3(-LOTE * 0.5 + 0.1, 1.2, 4.0), Vector2(4.0, 2.0), _m_uv("mural"), PI * 0.5)
	_caja(lote, Vector3(-LOTE * 0.5, 1.0, profundidad * 0.5), Vector3(0.12, 2.0, profundidad), _m_tri("pandereta", Color(0.68, 0.68, 0.66), Vector2(0.5, 0.5), false, 0.4), true)
	_quiltro(lote, Vector3(3.0, 0.03, 4.0), 1.0)
	_quiltro(lote, Vector3(3.8, 0.03, 4.6), 2.5)


# ---------------------------------------------------------------- objetos

func _auto(padre: Node3D, pos: Vector3, rot_y: float, funda := false) -> void:
	var a := Node3D.new()
	a.position = pos
	a.rotation.y = rot_y
	padre.add_child(a)
	var col := _color(PALETA_AUTOS)
	if funda:
		var tela := _m_color(Color(0.38, 0.42, 0.5))
		_caja(a, Vector3(0, 0.6, 0), Vector3(1.8, 0.75, 4.25), tela, true)
		_caja(a, Vector3(0, 1.15, 0.2), Vector3(1.6, 0.5, 2.2), tela)
		_caja(a, Vector3(0, 0.12, 0), Vector3(1.85, 0.24, 4.3), _m_color(Color(0.05, 0.05, 0.05)))
		return
	var mat := _m_color(col)
	var negro := _m_color(Color(0.05, 0.05, 0.06))
	var tipo := rng.randf()
	if tipo < 0.45:
		# Sedán.
		_caja(a, Vector3(0, 0.6, 0), Vector3(1.7, 0.55, 4.3), mat, true)
		_caja(a, Vector3(0, 1.1, 0.2), Vector3(1.5, 0.48, 2.1), M_VIDRIO)
		_caja(a, Vector3(0, 1.36, 0.2), Vector3(1.52, 0.05, 1.95), mat)
		for s in [-0.76, 0.76]:
			_caja(a, Vector3(s, 1.1, 0.2), Vector3(0.02, 0.4, 0.12), mat)
	elif tipo < 0.7:
		# Citycar.
		_caja(a, Vector3(0, 0.62, 0), Vector3(1.6, 0.55, 3.5), mat, true)
		_caja(a, Vector3(0, 1.15, 0.15), Vector3(1.48, 0.55, 2.2), M_VIDRIO)
		_caja(a, Vector3(0, 1.44, 0.15), Vector3(1.5, 0.05, 2.1), mat)
	elif tipo < 0.88:
		# Camioneta con pick-up.
		_caja(a, Vector3(0, 0.7, 0), Vector3(1.75, 0.6, 4.8), mat, true)
		_caja(a, Vector3(0, 1.28, -0.9), Vector3(1.6, 0.6, 1.6), M_VIDRIO)
		_caja(a, Vector3(0, 1.6, -0.9), Vector3(1.62, 0.05, 1.5), mat)
		for s in [-0.85, 0.85]:
			_caja(a, Vector3(s, 1.15, 1.2), Vector3(0.06, 0.35, 2.2), mat)
		_caja(a, Vector3(0, 1.15, 2.35), Vector3(1.75, 0.35, 0.06), mat)
	else:
		# Furgón.
		_caja(a, Vector3(0, 1.05, 0), Vector3(1.75, 1.6, 4.4), mat, true)
		_caja(a, Vector3(0, 1.45, -2.21), Vector3(1.5, 0.6, 0.02), M_VIDRIO)
		for s in [-0.88, 0.88]:
			_caja(a, Vector3(s, 1.45, -0.4), Vector3(0.02, 0.5, 2.8), M_VIDRIO)
	for rx in [-0.8, 0.8]:
		for rz in [-1.3, 1.3]:
			_cilindro(a, Vector3(rx, 0.3, rz), 0.3, 0.3, 0.2, negro, 8, false, Vector3(0, 0, PI * 0.5))
	# Parachoques, focos, patente.
	_caja(a, Vector3(0, 0.38, -2.2), Vector3(1.72, 0.14, 0.1), negro)
	_caja(a, Vector3(0, 0.38, 2.2), Vector3(1.72, 0.14, 0.1), negro)
	_caja(a, Vector3(0, 0.55, 2.26), Vector3(0.4, 0.12, 0.01), _m_color(Color(0.9, 0.9, 0.88)))
	for sx in [-0.6, 0.6]:
		_caja(a, Vector3(sx, 0.75, 2.17), Vector3(0.32, 0.12, 0.02), M_TRASERA)
		_caja(a, Vector3(sx, 0.7, -2.17), Vector3(0.3, 0.12, 0.02), M_FARO)


func _arbol(padre: Node3D, pos: Vector3, escala: float, de_vereda := false) -> void:
	var t := Node3D.new()
	t.position = pos
	t.scale = Vector3.ONE * escala
	t.rotation.y = rng.randf() * TAU
	padre.add_child(t)
	var copa := _m_tri("hojas", _color(PALETA_COPAS), Vector2(1.5, 1.5))
	var corteza := _m_tri("corteza", Color.WHITE, Vector2(2.0, 1.0))
	var alto := rng.randf_range(2.4, 3.2)
	_cilindro(t, Vector3(0, alto * 0.5, 0), 0.11, 0.17, alto, corteza, 6, true)
	if de_vereda or rng.randf() < 0.4:
		# Tronco pintado con cal.
		_cilindro(t, Vector3(0, 0.45, 0), 0.172, 0.18, 0.9, _m_color(Color(0.92, 0.92, 0.88)), 6)
	# Ramas y copa de bolas.
	for i in 2:
		var ang := rng.randf() * TAU
		_cilindro(t, Vector3(cos(ang) * 0.35, alto + 0.2, sin(ang) * 0.35), 0.04, 0.07, 1.0, corteza, 4, false,
			Vector3(sin(ang) * 0.5, 0, -cos(ang) * 0.5))
	var n_bolas := rng.randi_range(3, 5)
	for i in n_bolas:
		var ang := float(i) / n_bolas * TAU + rng.randf()
		var r := 0.0 if i == 0 else rng.randf_range(0.6, 1.0)
		var s := rng.randf_range(0.55, 0.85)
		_esfera(t, Vector3(cos(ang) * r, alto + 0.9 + rng.randf_range(0.0, 0.7), sin(ang) * r), 1.6, copa, Vector3(s, s * 0.8, s))


func _palmera(padre: Node3D, pos: Vector3, escala: float) -> void:
	var t := Node3D.new()
	t.position = pos
	t.scale = Vector3.ONE * escala
	padre.add_child(t)
	var tronco := _m_tri("corteza", Color(0.85, 0.8, 0.7), Vector2(2.0, 3.0))
	_cilindro(t, Vector3(0, 4.0, 0), 0.22, 0.3, 8.0, tronco, 6)
	var hoja := _m_tri("hojas", Color(0.3, 0.45, 0.2), Vector2(2.0, 2.0))
	for i in 9:
		var ang := float(i) / 9.0 * TAU
		var h := _caja(t, Vector3(cos(ang) * 1.1, 7.9, sin(ang) * 1.1), Vector3(2.4, 0.05, 0.5), hoja, false,
			Vector3(0, -ang, -0.45 + rng.randf_range(-0.15, 0.15)))
		h.rotation_order = EULER_ORDER_YXZ


func _quiltro(padre: Node3D, pos: Vector3, rot_y: float) -> void:
	var q := QUILTRO.new()
	q.position = pos
	q.rotation.y = rot_y
	var r := rng.randf()
	q.pose = 0 if r < 0.55 else (1 if r < 0.8 else 2)
	var pelos: Array[Color] = [Color(0.62, 0.42, 0.22), Color(0.12, 0.1, 0.09), Color(0.85, 0.8, 0.7), Color(0.45, 0.3, 0.18),
		Color(0.7, 0.55, 0.32)]
	q.color_pelo = pelos[rng.randi() % pelos.size()]
	q.con_mancha = rng.randf() < 0.6
	q.tamano = rng.randf_range(0.85, 1.25)
	padre.add_child(q)


func _canastillo(padre: Node3D, pos: Vector3) -> void:
	_cilindro(padre, pos + Vector3(0, 0.6, 0), 0.03, 0.03, 1.2, M_METAL, 4, true)
	var canasto := _m_recorte("malla", Color(0.4, 0.42, 0.4), false)
	var c := Node3D.new()
	c.position = pos + Vector3(0, 1.15, 0)
	padre.add_child(c)
	for i in 4:
		_quad(c, Vector3(sin(i * PI * 0.5) * 0.25, 0, cos(i * PI * 0.5) * 0.25), Vector2(0.5, 0.35), canasto, i * PI * 0.5)
	_caja(c, Vector3(0, -0.17, 0), Vector3(0.5, 0.02, 0.5), M_METAL)
	var bolsa := _m_color(Color(0.05, 0.05, 0.06))
	for i in rng.randi_range(1, 3):
		_esfera(c, Vector3(rng.randf_range(-0.12, 0.12), 0.05 + i * 0.12, rng.randf_range(-0.1, 0.1)), 0.18, bolsa,
			Vector3(1, rng.randf_range(0.8, 1.2), 1))
	if rng.randf() < 0.4:
		_esfera(padre, pos + Vector3(0.35, 0.15, -0.2), 0.18, bolsa, Vector3(1, 0.8, 1))


func _balon_gas(padre: Node3D, pos: Vector3) -> void:
	var colores: Array[Color] = [Color(0.92, 0.5, 0.12), Color(0.95, 0.8, 0.15), Color(0.2, 0.4, 0.75)]
	var mat := _m_color(colores[rng.randi() % colores.size()])
	_cilindro(padre, pos + Vector3(0, 0.33, 0), 0.17, 0.17, 0.62, mat, 8, true)
	_esfera(padre, pos + Vector3(0, 0.64, 0), 0.17, mat, Vector3(1, 0.4, 1))
	_cilindro(padre, pos + Vector3(0, 0.74, 0), 0.07, 0.07, 0.12, M_METAL, 6)


func _bicicleta(padre: Node3D, pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	b.rotation = Vector3(0, PI * 0.5, 0.18)
	padre.add_child(b)
	var marco := _m_color(_color(PALETA_AUTOS))
	var negro := _m_color(Color(0.05, 0.05, 0.05))
	for z in [-0.52, 0.52]:
		_cilindro(b, Vector3(0, 0.34, z), 0.33, 0.33, 0.04, negro, 10, false, Vector3(0, 0, PI * 0.5))
	_caja(b, Vector3(0, 0.55, 0), Vector3(0.04, 0.04, 1.0), marco, false, Vector3(0.3, 0, 0))
	_caja(b, Vector3(0, 0.6, -0.15), Vector3(0.04, 0.5, 0.04), marco)
	_caja(b, Vector3(0, 0.88, -0.15), Vector3(0.1, 0.04, 0.22), negro)
	_caja(b, Vector3(0, 0.9, 0.45), Vector3(0.5, 0.03, 0.03), marco)


func _telefono(padre: Node3D, pos: Vector3) -> void:
	_cilindro(padre, pos + Vector3(0, 0.7, 0), 0.05, 0.05, 1.4, M_METAL, 5, true)
	var caja := _caja(padre, pos + Vector3(0, 1.4, 0), Vector3(0.42, 0.55, 0.3), _m_color(Color(0.2, 0.32, 0.6)))
	caja.rotation.y = 0.0
	_caja(padre, pos + Vector3(0, 1.38, -0.16), Vector3(0.3, 0.38, 0.03), _m_color(Color(0.12, 0.12, 0.14)))
	_caja(padre, pos + Vector3(0.1, 1.42, -0.19), Vector3(0.06, 0.24, 0.05), _m_color(Color(0.08, 0.08, 0.08)))
	_quad(padre, pos + Vector3(0, 1.75, -0.155), Vector2(0.42, 0.14), _m_uv("letrero_telefono", Color.WHITE, 0.3))


func _paradero(pos: Vector3) -> void:
	var p := Node3D.new()
	p.name = "Paradero"
	p.position = pos
	_raiz.add_child(p)
	var fierro := _m_color(Color(0.25, 0.4, 0.3))
	for x in [-1.4, 1.4]:
		_cilindro(p, Vector3(x, 1.2, 0.55), 0.05, 0.05, 2.4, fierro, 5, true)
		_cilindro(p, Vector3(x, 1.2, -0.5), 0.05, 0.05, 2.4, fierro, 5, true)
	_caja(p, Vector3(0, 2.45, 0), Vector3(3.2, 0.08, 1.4), _m_tri("zinc", Color(0.55, 0.6, 0.58), Vector2.ONE, true))
	# Panel trasero con publicidad (un afiche de tocata) y rayados.
	_caja(p, Vector3(0, 1.3, -0.55), Vector3(2.8, 1.8, 0.04), _m_color(Color(0.3, 0.33, 0.35)))
	if not _flyers.is_empty():
		_quad(p, Vector3(-0.7, 1.4, -0.52), Vector2(0.9, 1.26), _flyers[1 % _flyers.size()], 0.0)
	_rayado(p, Vector3(0.7, 1.2, -0.52), 0.0, 0.8)
	_caja(p, Vector3(0, 0.45, -0.3), Vector3(2.4, 0.06, 0.35), _m_tri("madera"), true)
	_cilindro(p, Vector3(2.2, 1.3, 0.75), 0.04, 0.04, 2.6, M_METAL, 4, true)
	_quad(p, Vector3(2.2, 2.3, 0.79), Vector2(0.4, 0.6), _m_uv("letrero_paradero", Color.WHITE, 0.2), 0.0)
	_quiltro(p, Vector3(0.6, 0.04, 0.2), 2.0)
	_calco(p, Vector3(0, 0.03, 0), 2.4, "hojarasca", 1.0)


func _letreros_calle() -> void:
	var s := Node3D.new()
	s.name = "Letreros"
	_raiz.add_child(s)
	# Nombre del pasaje frente a la casa (en el poste del portón vecino).
	_cilindro(s, Vector3(-8.2, 1.4, -11.85), 0.04, 0.04, 2.8, M_METAL, 4, true)
	_quad(s, Vector3(-8.2, 2.75, -11.85), Vector2(1.3, 0.2), _m_uv("letrero_calle"), PI * 0.5)
	_quad(s, Vector3(-8.2, 2.75, -11.85), Vector2(1.3, 0.2), _m_uv("letrero_calle"), -PI * 0.5)
	# PARE al final del pasaje.
	for x in [-63.0, 63.0]:
		_cilindro(s, Vector3(x, 1.2, -17.4), 0.04, 0.04, 2.4, M_METAL, 4, true)
		_quad(s, Vector3(x, 2.25, -17.45), Vector2(0.6, 0.6), _m_recorte("letrero_pare"), PI if x < 0.0 else 0.0)
		_caja(s, Vector3(x * 1.0 + (-1.5 if x > 0.0 else 1.5), 0.025, -14.5), Vector3(0.3, 0.01, 4.6), _m_color(Color(0.8, 0.8, 0.78)))
	# "No botar basura" pintado en una pandereta.
	_quad(s, Vector3(-23.96, 1.3, -6.0), Vector2(1.4, 0.55), _m_recorte("letrero_basura"), PI * 0.5)


# ================================================================ calle: autos, faroles, postes

func _autos_en_calle() -> void:
	var a := Node3D.new()
	a.name = "Autos_Calle"
	_raiz.add_child(a)
	# Solo en la vereda de enfrente: por nuestro lado pasa la micro.
	var x := -62.0
	while x < 62.0:
		var libre := absf(x - (-10.5)) > 4.5 and absf(x) > 5.0 and absf(x + 32.0) > 5.0 and absf(x - 9.0) > 5.5  # 9: furgón de la banda
		if libre and rng.randf() < 0.45:
			_auto(a, Vector3(x, 0, -16.1), -PI * 0.5 + rng.randf_range(-0.04, 0.04), rng.randf() < 0.1)
		x += rng.randf_range(6.5, 10.0)


func _faroles() -> void:
	var f := Node3D.new()
	f.name = "Faroles"
	_raiz.add_child(f)
	for x in [-55.0, -33.0, 27.0, 47.0]:
		_farol(f, Vector3(x, 0, -11.7), 0.0, rng.randf() < 0.2, absf(x) < 40.0)
	for x in [-40.0, 0.0, 40.0]:
		_farol(f, Vector3(x, 0, 32.3), PI, false, false)


func _farol(padre: Node3D, pos: Vector3, rot: float, parpadea: bool, sombras := true, altura := 5.0) -> void:
	var n := Node3D.new()
	n.set_script(FAROL)
	n.position = pos
	n.rotation.y = rot
	n.set("parpadea", parpadea)
	n.set("sombras", sombras)
	n.set("altura", altura)
	if altura > 6.0:
		n.set("largo_brazo", 1.8)
	padre.add_child(n)


func _postes_y_cables() -> void:
	var p := Node3D.new()
	p.name = "Postes_Luz"
	_raiz.add_child(p)
	var concreto := _m_tri("concreto", Color(0.6, 0.6, 0.58), Vector2(2.0, 2.0))
	var puntas: Array[Vector3] = []
	var cables := PackedVector3Array()
	var x := -66.0
	var anterior: Array = []
	var anterior_tel: Array = []
	var indice := 0
	while x <= 66.0:
		var base := Vector3(x, 0, -18.7)
		_cilindro(p, base + Vector3(0, 4.25, 0), 0.1, 0.17, 8.5, concreto, 6, true)
		_caja(p, base + Vector3(0, 7.8, 0), Vector3(2.0, 0.12, 0.12), concreto)
		var actuales := []
		for dx in [-0.85, 0.0, 0.85]:
			var punto := base + Vector3(dx, 7.92, 0)
			_cilindro(p, punto + Vector3(0, -0.04, 0), 0.03, 0.04, 0.1, _m_color(Color(0.75, 0.78, 0.8)), 4)
			actuales.append(punto)
		# Línea de teléfono / cable más abajo y rollos de cable enrollado.
		var tel := [base + Vector3(-0.15, 6.1, 0), base + Vector3(0.15, 5.9, 0)]
		_caja(p, base + Vector3(0, 6.0, 0), Vector3(0.12, 0.4, 0.4), _m_color(Color(0.2, 0.2, 0.22)))
		if rng.randf() < 0.5:
			_cilindro(p, base + Vector3(0, 5.4, -0.18), 0.32, 0.32, 0.05, _m_color(Color(0.05, 0.05, 0.05)), 10, false, Vector3(PI * 0.5, 0, 0))
		if absf(x) < 1.0:
			_cilindro(p, base + Vector3(0, 6.6, 0.3), 0.32, 0.32, 0.9, M_METAL, 8)
		# Farol de sodio en el mismo poste (como en Santiago), mirando a la calle.
		if indice % 2 == 1:
			_farol(p, base + Vector3(0, 0, 0.12), PI, rng.randf() < 0.25, absf(x) < 30.0, 7.0)
		if flyers_en_postes:
			for i in rng.randi_range(1, 3):
				var ang := rng.randf() * TAU
				_flyer(p, base + Vector3(sin(ang) * 0.17, rng.randf_range(1.2, 1.9), cos(ang) * 0.17), ang)
		if not anterior.is_empty():
			for i in 3:
				_catenaria(cables, anterior[i], actuales[i], 0.7)
			for i in 2:
				_catenaria(cables, anterior_tel[i], tel[i], rng.randf_range(0.9, 1.4))
			# Zapatillas colgando del cable frente a la casa.
			if x > 0.0 and x < 30.0:
				_zapatillas(p, cables, anterior[0], actuales[0], 0.7, 0.28)
		anterior = actuales
		anterior_tel = tel
		puntas.append(base + Vector3(0, 7.6, 0))
		x += 22.0
		indice += 1

	# Acometidas: de cada casa al poste más cercano.
	for punto in _acometidas:
		var mejor := puntas[0]
		for q in puntas:
			if q.distance_to(punto) < mejor.distance_to(punto):
				mejor = q
		if mejor.distance_to(punto) < 34.0:
			_catenaria(cables, mejor, punto, 0.5)
			if rng.randf() < 0.35:
				_catenaria(cables, mejor + Vector3(0, -1.6, 0), punto + Vector3(0, -0.3, 0.1), 0.8)
	# Nuestra casa también (luz y teléfono).
	_catenaria(cables, Vector3(0, 7.6, -18.7), Vector3(2.5, 5.6, -10.05), 0.5)
	_catenaria(cables, Vector3(0, 6.0, -18.7), Vector3(2.8, 5.0, -10.05), 0.9)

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


func _zapatillas(padre: Node3D, lineas: PackedVector3Array, a: Vector3, b: Vector3, caida: float, t: float) -> void:
	var punto := a.lerp(b, t) - Vector3(0, caida * 4.0 * t * (1.0 - t), 0)
	var lona := _m_color(Color(0.1, 0.1, 0.12))
	var suela := _m_color(Color(0.9, 0.9, 0.88))
	for i in 2:
		var largo := 0.45 + i * 0.25
		var pie := punto + Vector3(-0.08 + i * 0.16, -largo, 0)
		lineas.append(punto)
		lineas.append(pie + Vector3(0, 0.08, 0))
		var z := Node3D.new()
		z.position = pie
		z.rotation = Vector3(0.3 - i * 0.5, i * 0.8, 1.2)
		padre.add_child(z)
		_caja(z, Vector3(0, 0, 0), Vector3(0.1, 0.09, 0.27), lona)
		_caja(z, Vector3(0, -0.05, 0), Vector3(0.105, 0.025, 0.28), suela)


func _arboles_lejanos() -> void:
	var a := Node3D.new()
	a.name = "Arboles_Lejanos"
	_raiz.add_child(a)
	var x := -66.0
	while x < 66.0:
		_arbol(a, Vector3(x + rng.randf_range(-2, 2), 0, -42.5 + rng.randf_range(-1.5, 1.5)), rng.randf_range(1.4, 2.1))
		_arbol(a, Vector3(x + rng.randf_range(-2, 2), 0, 39.0 + rng.randf_range(-0.8, 0.8)), rng.randf_range(1.4, 2.1))
		x += rng.randf_range(6.0, 10.0)
	for p in [Vector3(-38, 0, -44), Vector3(22, 0, -45), Vector3(55, 0, 40)]:
		_palmera(a, p, rng.randf_range(1.2, 1.5))
	var z := -40.0
	while z < 38.0:
		_arbol(a, Vector3(-67.5, 0, z), rng.randf_range(1.3, 2.0))
		_arbol(a, Vector3(67.5, 0, z), rng.randf_range(1.3, 2.0))
		z += rng.randf_range(6.0, 10.0)


## Blocks de departamentos de cuatro pisos asomando detrás de las casas de enfrente.
func _blocks_lejanos() -> void:
	var b := Node3D.new()
	b.name = "Blocks"
	_raiz.add_child(b)
	for datos in [[Vector3(-26, 0, -54), 0.0], [Vector3(14, 0, -56), 0.0], [Vector3(48, 0, -52), 0.25]]:
		var n := Node3D.new()
		n.position = datos[0]
		n.rotation.y = datos[1]
		b.add_child(n)
		var col := _color(PALETA_MUROS).darkened(0.2)
		_caja(n, Vector3(0, 5.6, 0), Vector3(22.0, 11.2, 9.0), _m_tri("estuco", col, Vector2(0.5, 0.5)))
		_caja(n, Vector3(0, 11.3, 0), Vector3(22.4, 0.2, 9.4), _m_color(Color(0.3, 0.3, 0.32)))
		for piso in 4:
			for c in 8:
				var tex := "ventana_oscura"
				var em := 0.0
				var r := rng.randf()
				if r < 0.3:
					tex = VENTANAS_LUZ[rng.randi() % VENTANAS_LUZ.size()]; em = 1.4
				elif r < 0.4:
					tex = "ventana_tv"; em = 1.6
				_quad(n, Vector3(-9.6 + c * 2.75, 1.6 + piso * 2.7, 4.52), Vector2(1.2, 1.1), _m_uv(tex, Color.WHITE, em), 0.0)
				# Balcón con ropa colgada en algunos.
				if rng.randf() < 0.25:
					_caja(n, Vector3(-9.6 + c * 2.75, 1.05 + piso * 2.7, 4.8), Vector3(1.6, 0.5, 0.05), _m_color(col.darkened(0.3)))
		# Escalera exterior.
		_caja(n, Vector3(11.5, 5.6, 0), Vector3(1.2, 11.2, 3.0), _m_tri("concreto", Color(0.5, 0.5, 0.5)))
