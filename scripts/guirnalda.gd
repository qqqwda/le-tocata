@tool
extends Node3D
## Guirnalda de ampolletas colgando entre dos puntos (coordenadas locales), con caída en catenaria.
## Se construye sola al cargar y al cambiar parámetros en el editor.

enum Colores { CALIDA, MULTICOLOR }

@export var punto_a: Vector3 = Vector3(-3.5, 2.9, 0.05):
	set(v): punto_a = v; _pedir_reconstruir()
@export var punto_b: Vector3 = Vector3(-4.8, 3.6, 9.8):
	set(v): punto_b = v; _pedir_reconstruir()
@export var caida: float = 0.55:
	set(v): caida = v; _pedir_reconstruir()
@export_range(2, 40) var ampolletas: int = 9:
	set(v): ampolletas = v; _pedir_reconstruir()
@export var colores: Colores = Colores.CALIDA:
	set(v): colores = v; _pedir_reconstruir()
@export_range(0, 6) var luces: int = 2:
	set(v): luces = v; _pedir_reconstruir()
@export var energia_luz: float = 0.8:
	set(v): energia_luz = v; _pedir_reconstruir()
@export var alcance_luz: float = 4.0:
	set(v): alcance_luz = v; _pedir_reconstruir()
## Pone un poste de madera bajo el punto B (para colgar la guirnalda en medio del patio).
@export var poste_en_b: bool = false:
	set(v): poste_en_b = v; _pedir_reconstruir()

const MAT_CABLE := preload("res://materiales/cable_guirnalda.tres")
const MAT_POSTE := preload("res://materiales/cerco.tres")
const MAT_CALIDA := preload("res://materiales/ampolleta.tres")
const MATS_COLOR: Array[Material] = [
	preload("res://materiales/ampolleta_ambar.tres"),
	preload("res://materiales/ampolleta_roja.tres"),
	preload("res://materiales/ampolleta_verde.tres"),
	preload("res://materiales/ampolleta_azul.tres"),
]
const COLORES_LUZ: Array[Color] = [
	Color(1.0, 0.6, 0.25), Color(1.0, 0.3, 0.25), Color(0.4, 1.0, 0.4), Color(0.35, 0.45, 1.0),
]

var _pendiente := false


func _ready() -> void:
	_reconstruir()


func _pedir_reconstruir() -> void:
	if not is_inside_tree() or _pendiente:
		return
	_pendiente = true
	_reconstruir.call_deferred()


func punto(t: float) -> Vector3:
	return punto_a.lerp(punto_b, t) - Vector3(0.0, caida * 4.0 * t * (1.0 - t), 0.0)


func _reconstruir() -> void:
	_pendiente = false
	for hijo in get_children():
		if hijo.name.begins_with("_gen"):
			remove_child(hijo)
			hijo.queue_free()

	# Cable
	var curva := Curve3D.new()
	for i in 17:
		curva.add_point(punto(i / 16.0))
	var ruta := Path3D.new()
	ruta.name = "_gen_ruta"
	ruta.curve = curva
	add_child(ruta)
	var cable := CSGPolygon3D.new()
	cable.name = "_gen_cable"
	cable.polygon = PackedVector2Array([Vector2(-0.014, -0.014), Vector2(-0.014, 0.014), Vector2(0.014, 0.014), Vector2(0.014, -0.014)])
	cable.mode = CSGPolygon3D.MODE_PATH
	cable.path_interval_type = CSGPolygon3D.PATH_INTERVAL_DISTANCE
	cable.path_interval = 0.3
	cable.path_local = true
	cable.material = MAT_CABLE
	add_child(cable)
	cable.path_node = cable.get_path_to(ruta)

	# Ampolletas
	var malla := BoxMesh.new()
	malla.size = Vector3(0.07, 0.09, 0.07)
	for i in ampolletas:
		var t := (i + 0.5) / ampolletas
		var amp := MeshInstance3D.new()
		amp.name = "_gen_ampolleta_%d" % i
		amp.mesh = malla
		amp.material_override = MAT_CALIDA if colores == Colores.CALIDA else MATS_COLOR[i % MATS_COLOR.size()]
		amp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		amp.position = punto(t) - Vector3(0.0, 0.07, 0.0)
		add_child(amp)

	# Luces (pocas, sin sombra: son baratas y dan el brillo general)
	for i in luces:
		var t := (i + 0.5) / luces
		var luz := OmniLight3D.new()
		luz.name = "_gen_luz_%d" % i
		luz.position = punto(t) - Vector3(0.0, 0.2, 0.0)
		luz.light_color = Color(1.0, 0.78, 0.5) if colores == Colores.CALIDA else COLORES_LUZ[i % COLORES_LUZ.size()]
		luz.light_energy = energia_luz
		luz.omni_range = alcance_luz
		luz.light_volumetric_fog_energy = 0.6
		add_child(luz)

	# Poste opcional
	if poste_en_b:
		var poste := CSGBox3D.new()
		poste.name = "_gen_poste"
		poste.size = Vector3(0.1, punto_b.y + 0.15, 0.1)
		poste.position = Vector3(punto_b.x, (punto_b.y + 0.15) * 0.5 - global_position.y, punto_b.z)
		poste.use_collision = true
		poste.material = MAT_POSTE
		add_child(poste)
