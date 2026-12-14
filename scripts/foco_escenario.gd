@tool
extends Node3D
## Foco de escenario sobre un trípode, apuntando a un objetivo (coordenadas globales).

@export var objetivo: Vector3 = Vector3(0, 1.2, 1.0):
	set(v): objetivo = v; _pedir_reconstruir()
@export var altura: float = 2.2:
	set(v): altura = v; _pedir_reconstruir()
@export var color_luz: Color = Color(1.0, 0.2, 0.85):
	set(v): color_luz = v; _pedir_reconstruir()
@export var energia: float = 8.0:
	set(v): energia = v; _pedir_reconstruir()
@export var material_lente: Material = preload("res://materiales/foco_magenta.tres"):
	set(v): material_lente = v; _pedir_reconstruir()

const MAT_METAL := preload("res://materiales/ampli.tres")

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

	var tripode := CSGCombiner3D.new()
	tripode.name = "_gen_tripode"
	tripode.use_collision = true
	add_child(tripode)
	var vara := CSGCylinder3D.new()
	vara.radius = 0.02
	vara.height = altura
	vara.sides = 4
	vara.position = Vector3(0, altura * 0.5, 0)
	vara.material = MAT_METAL
	tripode.add_child(vara)
	for i in 3:
		var pata := CSGBox3D.new()
		var ang := TAU * i / 3.0
		pata.size = Vector3(0.025, 0.025, 0.45)
		pata.position = Vector3(sin(ang) * 0.18, 0.1, cos(ang) * 0.18)
		pata.rotation = Vector3(-0.45, ang, 0)
		pata.material = MAT_METAL
		tripode.add_child(pata)

	# Cabeza del foco orientada al objetivo
	var cabeza := Node3D.new()
	cabeza.name = "_gen_cabeza"
	cabeza.position = Vector3(0, altura, 0)
	add_child(cabeza)
	var destino := objetivo
	if cabeza.global_position.distance_to(destino) > 0.01:
		cabeza.look_at(destino, Vector3.UP)

	var lata := CSGCylinder3D.new()
	lata.radius = 0.12
	lata.height = 0.3
	lata.sides = 8
	lata.rotation = Vector3(PI * 0.5, 0, 0)
	lata.material = MAT_METAL
	cabeza.add_child(lata)
	var lente := CSGCylinder3D.new()
	lente.radius = 0.1
	lente.height = 0.02
	lente.sides = 8
	lente.position = Vector3(0, 0, -0.16)
	lente.rotation = Vector3(PI * 0.5, 0, 0)
	lente.material = material_lente
	cabeza.add_child(lente)

	var luz := SpotLight3D.new()
	luz.position = Vector3(0, 0, -0.2)
	luz.light_color = color_luz
	luz.light_energy = energia
	luz.spot_range = 7.0
	luz.spot_angle = 22.0
	luz.spot_attenuation = 0.6
	luz.shadow_enabled = true
	luz.light_volumetric_fog_energy = 1.2
	cabeza.add_child(luz)
