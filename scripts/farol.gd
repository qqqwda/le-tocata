@tool
extends Node3D
## Farol de calle: poste, brazo hacia -Z local y foco con SpotLight3D apuntando al suelo.

@export var altura: float = 5.0:
	set(v): altura = v; _pedir_reconstruir()
@export var largo_brazo: float = 1.0:
	set(v): largo_brazo = v; _pedir_reconstruir()
@export var color_luz: Color = Color(1.0, 0.6, 0.3):
	set(v): color_luz = v; _pedir_reconstruir()
@export var energia: float = 6.0:
	set(v): energia = v; _pedir_reconstruir()
@export var alcance: float = 10.0:
	set(v): alcance = v; _pedir_reconstruir()
@export var material_foco: Material = preload("res://materiales/luz_sodio.tres"):
	set(v): material_foco = v; _pedir_reconstruir()
@export var parpadea: bool = false:
	set(v): parpadea = v; _pedir_reconstruir()
@export var sombras: bool = true:
	set(v): sombras = v; _pedir_reconstruir()

const MAT_POSTE := preload("res://materiales/poste.tres")
const PARPADEO := preload("res://scripts/parpadeo.gd")

var _pendiente := false


func _ready() -> void:
	_reconstruir()


func _pedir_reconstruir() -> void:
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

	var poste := CSGCylinder3D.new()
	poste.name = "_gen_poste"
	poste.radius = 0.07
	poste.height = altura
	poste.sides = 6
	poste.position = Vector3(0, altura * 0.5, 0)
	poste.use_collision = true
	poste.material = MAT_POSTE
	add_child(poste)

	var brazo := CSGBox3D.new()
	brazo.name = "_gen_brazo"
	brazo.size = Vector3(0.06, 0.06, largo_brazo)
	brazo.position = Vector3(0, altura - 0.05, -largo_brazo * 0.5)
	brazo.material = MAT_POSTE
	brazo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # si no, tapa su propia luz
	add_child(brazo)

	var carcasa := CSGBox3D.new()
	carcasa.name = "_gen_carcasa"
	carcasa.size = Vector3(0.3, 0.12, 0.5)
	carcasa.position = Vector3(0, altura - 0.08, -largo_brazo)
	carcasa.material = MAT_POSTE
	carcasa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # si no, tapa su propia luz
	add_child(carcasa)

	var foco := CSGBox3D.new()
	foco.name = "_gen_foco"
	foco.size = Vector3(0.24, 0.03, 0.4)
	foco.position = Vector3(0, altura - 0.155, -largo_brazo)
	foco.material = material_foco
	foco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # si no, tapa su propia luz
	add_child(foco)

	var luz := SpotLight3D.new()
	luz.name = "_gen_luz"
	luz.position = Vector3(0, altura - 0.2, -largo_brazo)
	luz.rotation = Vector3(-PI * 0.5, 0, 0)
	luz.light_color = color_luz
	luz.light_energy = energia
	luz.spot_range = alcance
	luz.spot_angle = 55.0
	luz.spot_attenuation = 0.8
	luz.shadow_enabled = sombras
	luz.light_volumetric_fog_energy = 2.0
	if parpadea:
		luz.set_script(PARPADEO)
		luz.set("temblor", 0.05)
		luz.set("cortes_por_segundo", 0.4)
	add_child(luz)
