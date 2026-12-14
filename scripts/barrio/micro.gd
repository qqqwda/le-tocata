@tool
extends AnimatableBody3D
## Micro amarilla (Santiago, antes del Transantiago): pasa por el pasaje cada cierto rato,
## con los focos encendidos y la cabina iluminada. Se detiene si el jugador está delante.
## Empuja al jugador en vez de atravesarlo (AnimatableBody3D).

@export var carril_z := -13.4
@export var desde_x := -78.0
@export var hasta_x := 78.0
@export var velocidad := 8.5
@export var espera_min := 35.0
@export var espera_max := 80.0

const SHADER_PSX := preload("res://shaders/psx.gdshader")
const LARGO := 10.0

var _dir := 1.0
var _espera := 6.0
var _andando := false
var _vel_actual := 0.0
var _focos: SpotLight3D
var _jugador: Node3D
# Sonido (solo dentro del juego; el menú es mudo): motor en loop, frenos de aire y bocina.
var _motor: AudioStreamPlayer3D
var _frenando := false
var _t_parada := 0.0


func _ready() -> void:
	sync_to_physics = false
	_armar()
	_estacionar()
	if not Engine.is_editor_hint():
		_jugador = get_tree().current_scene.get_node_or_null("Jugador") if get_tree().current_scene else null
		if get_tree().current_scene and get_tree().current_scene.get_node_or_null("Juego"):
			_armar_sonido()


func _armar_sonido() -> void:
	var ruta := "res://audio/sfx/micro_motor.ogg"
	if not ResourceLoader.exists(ruta):
		return
	var s: AudioStream = load(ruta)
	if s is AudioStreamOggVorbis:
		s = s.duplicate()
		s.loop = true
	_motor = AudioStreamPlayer3D.new()
	_motor.stream = s
	_motor.bus = "Efectos"
	_motor.unit_size = 7.0
	_motor.max_distance = 140.0
	_motor.volume_db = 0.0
	_motor.position = Vector3(LARGO * 0.35, 1.0, 0)
	add_child(_motor)


func _sonar(nombre: String, volumen := 0.0) -> void:
	var ruta := "res://audio/sfx/%s.ogg" % nombre
	if not ResourceLoader.exists(ruta):
		return
	var r := AudioStreamPlayer3D.new()
	var s: AudioStream = load(ruta)
	if s is AudioStreamOggVorbis and s.loop:
		s = s.duplicate()
		s.loop = false
	r.stream = s
	r.bus = "Efectos"
	r.unit_size = 8.0
	r.volume_db = volumen
	r.position = Vector3(LARGO * 0.4, 1.2, 0)
	add_child(r)
	r.finished.connect(r.queue_free)
	r.play()


func _mat(c: Color, tex: Texture2D = null, emision := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_PSX
	m.set_shader_parameter("color_base", c)
	if tex:
		m.set_shader_parameter("textura", tex)
	m.set_shader_parameter("emision_textura", emision)
	return m


func _caja(pos: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _quad(pos: Vector3, tam: Vector2, rot_y: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _armar() -> void:
	# El frente mira a +X local.
	var amarillo := _mat(Color(0.93, 0.74, 0.12))
	_caja(Vector3(0, 1.75, 0), Vector3(LARGO, 2.3, 2.45), amarillo)
	_caja(Vector3(0, 0.45, 0), Vector3(LARGO - 0.4, 0.5, 2.3), _mat(Color(0.12, 0.12, 0.13)))
	_caja(Vector3(0, 2.95, 0), Vector3(LARGO - 0.6, 0.12, 2.2), _mat(Color(0.85, 0.85, 0.82)))
	var costado := _mat(Color.WHITE, load("res://texturas/gen/micro_costado.png"), 0.0)
	_quad(Vector3(0, 1.75, 1.231), Vector2(LARGO, 2.3), 0.0, costado)
	_quad(Vector3(0, 1.75, -1.231), Vector2(LARGO, 2.3), PI, costado)
	_quad(Vector3(LARGO * 0.5 + 0.01, 1.6, 0), Vector2(2.45, 2.6), PI * 0.5,
		_mat(Color.WHITE, load("res://texturas/gen/micro_frente.png"), 0.15))
	_quad(Vector3(LARGO * 0.5 + 0.02, 2.75, 0), Vector2(1.6, 0.25), PI * 0.5,
		_mat(Color.WHITE, load("res://texturas/gen/letrero_micro.png"), 1.2))
	# Cabina iluminada: franja emisiva detrás de las ventanas.
	var cabina := _mat(Color(1.0, 0.92, 0.65))
	cabina.set_shader_parameter("color_emision", Color(1.0, 0.85, 0.55))
	cabina.set_shader_parameter("energia_emision", 0.9)
	_caja(Vector3(0, 1.95, 0), Vector3(LARGO - 0.8, 0.7, 2.3), cabina)
	# Ruedas.
	var rueda_mesh := CylinderMesh.new()
	rueda_mesh.top_radius = 0.5
	rueda_mesh.bottom_radius = 0.5
	rueda_mesh.height = 0.3
	rueda_mesh.radial_segments = 8
	var negro := _mat(Color(0.05, 0.05, 0.05))
	for x in [-3.4, 3.3]:
		for z in [-1.1, 1.1]:
			var r := MeshInstance3D.new()
			r.mesh = rueda_mesh
			r.material_override = negro
			r.position = Vector3(x, 0.5, z)
			r.rotation.x = PI * 0.5
			add_child(r)
	# Luces traseras.
	var rojo := _mat(Color(0.9, 0.1, 0.08))
	rojo.set_shader_parameter("color_emision", Color(1, 0.1, 0.05))
	rojo.set_shader_parameter("energia_emision", 2.0)
	for z in [-0.95, 0.95]:
		_caja(Vector3(-LARGO * 0.5 - 0.01, 0.95, z), Vector3(0.04, 0.25, 0.18), rojo)

	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(LARGO, 3.0, 2.45)
	forma.shape = caja
	forma.position.y = 1.6
	add_child(forma)

	_focos = SpotLight3D.new()
	_focos.position = Vector3(LARGO * 0.5 + 0.2, 0.9, 0)
	_focos.rotation = Vector3(-0.12, -PI * 0.5, 0)
	_focos.light_color = Color(1.0, 0.93, 0.75)
	_focos.light_energy = 5.0
	_focos.spot_range = 22.0
	_focos.spot_angle = 32.0
	_focos.light_volumetric_fog_energy = 1.5
	add_child(_focos)


func _estacionar() -> void:
	_andando = false
	if _motor:
		_motor.stop()
	visible = false
	position = Vector3(desde_x - 20.0, 0, carril_z)
	_espera = randf_range(espera_min, espera_max) if not Engine.is_editor_hint() else 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not _andando:
		_espera -= delta
		if _espera <= 0.0:
			_dir = 1.0 if randf() < 0.5 else -1.0
			position = Vector3(desde_x if _dir > 0.0 else hasta_x, 0, carril_z)
			rotation.y = 0.0 if _dir > 0.0 else PI
			visible = true
			_andando = true
			_vel_actual = velocidad
			if _motor:
				_motor.play(randf() * 3.0)
		return
	var objetivo := velocidad
	if _jugador and is_instance_valid(_jugador):
		var rel := _jugador.global_position - global_position
		var adelante := rel.x * _dir
		if adelante > LARGO * 0.5 and adelante < LARGO * 0.5 + 5.0 and absf(rel.z) < 2.2:
			objetivo = 0.0
	if _motor:
		if objetivo <= 0.0 and _vel_actual > 3.0 and not _frenando:
			_frenando = true
			_sonar("micro_frenos", 2.0)
		elif objetivo > 0.0:
			_frenando = false
		_t_parada = _t_parada + delta if _vel_actual < 0.3 else 0.0
		if _t_parada > 2.0:
			_t_parada = -2.5
			_sonar("bocina_micro", 4.0)
		_motor.pitch_scale = 0.8 + 0.35 * _vel_actual / velocidad
	_vel_actual = move_toward(_vel_actual, objetivo, delta * (6.0 if objetivo < _vel_actual else 2.5))
	position.x += _dir * _vel_actual * delta
	if (_dir > 0.0 and position.x > hasta_x) or (_dir < 0.0 and position.x < desde_x):
		_estacionar()
