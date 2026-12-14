extends Node3D
## Persona simple low-poly: camina por una ruta de puntos, hace fila y baila con la música.

signal llego

const Interactuable := preload("res://scripts/demo/interactuable.gd")
const SHADER_PSX := preload("res://shaders/psx.gdshader")

var color_ropa := Color(0.3, 0.3, 0.35)
var color_piel := Color(0.78, 0.6, 0.47)
var color_pelo := Color(0.08, 0.06, 0.05)
var altura := 1.0
var especial := false
var paciencia := 45.0
var bailando := false
var velocidad := 1.5
var interactuable: StaticBody3D

var _ruta: Array[Vector3] = []
var _visual: Node3D
var _t := randf() * 10.0


func _ready() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	_visual.scale = Vector3.ONE * altura

	var cuerpo := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.22
	cap.height = 1.25
	cap.radial_segments = 6
	cap.rings = 2
	cuerpo.mesh = cap
	cuerpo.position.y = 0.625
	cuerpo.material_override = _mat(color_ropa)
	_visual.add_child(cuerpo)

	var cabeza := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.14
	esf.height = 0.28
	esf.radial_segments = 6
	esf.rings = 3
	cabeza.mesh = esf
	cabeza.position.y = 1.4
	cabeza.material_override = _mat(color_piel)
	_visual.add_child(cabeza)

	var pelo := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.27, 0.12, 0.27)
	pelo.mesh = caja
	pelo.position = Vector3(0, 1.5, -0.02)
	pelo.material_override = _mat(color_pelo)
	_visual.add_child(pelo)

	interactuable = Interactuable.new()
	interactuable.activo = false
	interactuable.texto = "Cobrar entrada ($1.000)"
	var forma := CollisionShape3D.new()
	forma.name = "Forma"
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.6 * altura
	forma.shape = capsula
	forma.position.y = 0.8 * altura
	interactuable.add_child(forma)
	add_child(interactuable)


func _mat(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_PSX
	m.set_shader_parameter("color_base", c)
	return m


func ir_a(puntos: Array) -> void:
	_ruta.clear()
	for p in puntos:
		_ruta.append(p)


func caminando() -> bool:
	return not _ruta.is_empty()


func _process(delta: float) -> void:
	_t += delta
	if not _ruta.is_empty():
		var d := _ruta[0] - position
		d.y = 0.0
		var largo := d.length()
		if largo < 0.05:
			position = _ruta[0]
			_ruta.pop_front()
			if _ruta.is_empty():
				llego.emit()
		else:
			position += d / largo * minf(velocidad * delta, largo)
			rotation.y = atan2(d.x, d.z)
		_visual.position.y = absf(sin(_t * 9.0)) * 0.04
	elif bailando:
		_visual.position.y = absf(sin(_t * 7.85)) * 0.08
	else:
		_visual.position.y = 0.0
