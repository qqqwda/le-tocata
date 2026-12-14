@tool
extends Node3D
## Quiltro low-poly: echado, sentado o parado. Mueve la cola y de vez en cuando levanta la
## cabeza y mira a otro lado. Lo arma barrio.gd; también sirve suelto en una escena.

enum Pose { ECHADO, SENTADO, PARADO }

@export var pose: Pose = Pose.ECHADO
@export var color_pelo: Color = Color(0.62, 0.42, 0.22)
@export var color_mancha: Color = Color(0.95, 0.9, 0.82)
@export var con_mancha := true
@export var tamano := 1.0

const SHADER_PSX := preload("res://shaders/psx.gdshader")

var _cola: Node3D
var _cabeza: Node3D
var _t := randf() * 20.0
var _mirada := 0.0
var _mirada_obj := 0.0
var _prox_mirada := randf_range(2.0, 6.0)


func _ready() -> void:
	for h in get_children():
		h.queue_free()
	var cuerpo := Node3D.new()
	cuerpo.scale = Vector3.ONE * tamano
	add_child(cuerpo)
	var pelo := _mat(color_pelo)
	var mancha := _mat(color_mancha) if con_mancha else pelo
	var oscuro := _mat(color_pelo.darkened(0.55))

	var alto_lomo := 0.42
	var inclinacion := 0.0
	match pose:
		Pose.ECHADO:
			alto_lomo = 0.16
		Pose.SENTADO:
			alto_lomo = 0.34
			inclinacion = 0.55
	# Tronco y pecho.
	var tronco := _caja(cuerpo, Vector3(0, alto_lomo, 0), Vector3(0.3, 0.26, 0.62), pelo)
	tronco.rotation.x = inclinacion
	_caja(cuerpo, Vector3(0, alto_lomo - 0.02, -0.26 - inclinacion * 0.08), Vector3(0.26, 0.24, 0.16), mancha)

	# Patas.
	if pose == Pose.ECHADO:
		for sx in [-0.1, 0.1]:
			_caja(cuerpo, Vector3(sx, 0.05, -0.42), Vector3(0.08, 0.08, 0.26), pelo)
			_caja(cuerpo, Vector3(sx * 1.6, 0.06, 0.22), Vector3(0.1, 0.1, 0.22), pelo)
	else:
		for sx in [-0.09, 0.09]:
			_caja(cuerpo, Vector3(sx, alto_lomo * 0.5 - 0.02, -0.24), Vector3(0.07, alto_lomo + 0.04, 0.07), mancha)
			if pose == Pose.PARADO:
				_caja(cuerpo, Vector3(sx, alto_lomo * 0.5 - 0.02, 0.24), Vector3(0.07, alto_lomo + 0.04, 0.07), pelo)
			else:
				_caja(cuerpo, Vector3(sx * 1.5, 0.08, 0.12), Vector3(0.1, 0.16, 0.26), pelo)

	# Cabeza (pivote en el cuello).
	_cabeza = Node3D.new()
	var y_cabeza := alto_lomo + (0.14 if pose != Pose.ECHADO else 0.06)
	var z_cabeza := -0.36 if pose != Pose.SENTADO else -0.3
	if pose == Pose.SENTADO:
		y_cabeza = alto_lomo + 0.3
	_cabeza.position = Vector3(0, y_cabeza, z_cabeza)
	cuerpo.add_child(_cabeza)
	_caja(_cabeza, Vector3(0, 0.04, -0.06), Vector3(0.2, 0.18, 0.2), pelo)
	_caja(_cabeza, Vector3(0, 0.0, -0.2), Vector3(0.12, 0.1, 0.14), mancha)  # hocico
	_caja(_cabeza, Vector3(0, 0.03, -0.275), Vector3(0.05, 0.04, 0.02), oscuro)  # nariz
	for sx in [-0.07, 0.07]:
		var oreja := _caja(_cabeza, Vector3(sx, 0.15, -0.02), Vector3(0.06, 0.1, 0.04), oscuro)
		oreja.rotation.z = sx * 3.0
		_caja(_cabeza, Vector3(sx * 0.8, 0.07, -0.165), Vector3(0.025, 0.025, 0.01), _mat(Color(0.03, 0.03, 0.03)))

	# Cola.
	_cola = Node3D.new()
	_cola.position = Vector3(0, alto_lomo + 0.08, 0.3)
	cuerpo.add_child(_cola)
	var c := _caja(_cola, Vector3(0, 0.06, 0.1), Vector3(0.05, 0.05, 0.24), pelo)
	c.rotation.x = 0.6 if pose != Pose.ECHADO else -0.2
	if pose == Pose.ECHADO:
		_cabeza.rotation.y = randf_range(-0.6, 0.6)


func _mat(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_PSX
	m.set_shader_parameter("color_base", c)
	return m


func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)
	return mi


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _cola == null:
		return
	_t += delta
	var meneo := 0.9 if pose != Pose.ECHADO else 0.35
	_cola.rotation.y = sin(_t * (9.0 if pose != Pose.ECHADO else 3.0)) * meneo
	_prox_mirada -= delta
	if _prox_mirada <= 0.0:
		_prox_mirada = randf_range(2.5, 8.0)
		_mirada_obj = randf_range(-0.9, 0.9)
	_mirada = lerpf(_mirada, _mirada_obj, delta * 3.0)
	_cabeza.rotation.y = _mirada
	_cabeza.rotation.x = sin(_t * 1.7) * 0.04
