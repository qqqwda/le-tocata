extends Node3D
## Persona low-poly del público (o de la banda): cuerpo articulado (piernas, brazos, torso y
## cabeza), cara pixelada, ropa de tocata del 2006 según un estilo, y animaciones procedurales:
## caminar, esperar (impaciente en la fila), bailar (cabecear, pogo, balanceo) y tocar.
## Interfaz que usa juego.gd: señal `llego`, `ir_a()`, `caminando()`, y las propiedades de abajo.

signal llego

const Interactuable := preload("res://scripts/demo/interactuable.gd")
const SHADER_PSX := preload("res://shaders/psx.gdshader")
const SHADER_RECORTE := preload("res://shaders/psx_recorte.gdshader")
const PIEL_POR_DEFECTO := Color(0.78, 0.6, 0.47)

enum Estilo { AL_AZAR, METALERO, PUNK, EMO, POLERON, NORMAL, VECINA }
enum Instrumento { NINGUNO, GUITARRA, BAJO, BATERIA }

var color_ropa := Color(0.3, 0.3, 0.35)
var color_piel := PIEL_POR_DEFECTO
var color_pelo := Color(0.08, 0.06, 0.05)
var altura := 1.0
var especial := false
var paciencia := 45.0
var bailando := false
var velocidad := 1.5
var interactuable: StaticBody3D
## Estilo de ropa y peinado. AL_AZAR elige uno.
var estilo: Estilo = Estilo.AL_AZAR
## Si no es null (Vector3), al quedarse quieto se gira hacia ese punto (el escenario).
var mirar_a = null
## Para la banda: qué toca y si está tocando ahora.
var instrumento: Instrumento = Instrumento.NINGUNO
var tocando := false
## Sin interactuable (la banda, las figuras del recuerdo).
var sin_interaccion := false
## Solo torso y cabeza (asomada por una ventana).
var solo_busto := false
## Agita el puño y grita (la vecina reclamando).
var enojada := false

static var _mats := {}
static var _mallas := {}

var _ruta: Array[Vector3] = []
var _visual: Node3D
var _cadera: Node3D
var _torso: Node3D
var _cabeza: Node3D
var _pierna_i: Node3D
var _pierna_d: Node3D
var _brazo_i: Node3D
var _brazo_d: Node3D
var _cara: MeshInstance3D
var _caras: Array[Material] = []
var _t := randf() * 10.0
var _fase_paso := 0.0
var _baile := randi() % 3
var _desfase := randf_range(0.0, 0.5)
var _mirada := 0.0
var _mirada_obj := 0.0
var _prox_gesto := randf_range(2.0, 6.0)
var _gesto := 0  # 0 nada, 1 mirar la hora, 2 cuernos
var _t_gesto := 0.0
var _rng := RandomNumberGenerator.new()
var _cara_base := 0


func _ready() -> void:
	_rng.randomize()
	if estilo == Estilo.AL_AZAR:
		estilo = (_rng.randi() % 5 + 1) as Estilo
	if color_piel == PIEL_POR_DEFECTO and not especial:
		var pieles: Array[Color] = [Color(0.85, 0.66, 0.52), Color(0.76, 0.56, 0.42), Color(0.65, 0.46, 0.33),
			Color(0.88, 0.72, 0.6), Color(0.55, 0.38, 0.28)]
		color_piel = pieles[_rng.randi() % pieles.size()]
	_armar()
	if not sin_interaccion:
		_crear_interactuable()


# ================================================================ armado

func _mat(c: Color) -> ShaderMaterial:
	var clave := "c%s" % c
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SHADER_PSX
		m.set_shader_parameter("color_base", c)
		_mats[clave] = m
	return _mats[clave]


func _mat_tex(tex: String) -> ShaderMaterial:
	if not _mats.has(tex):
		var m := ShaderMaterial.new()
		m.shader = SHADER_RECORTE
		m.set_shader_parameter("textura", load("res://texturas/gen/%s.png" % tex))
		m.set_shader_parameter("mapeo_mundo", false)
		_mats[tex] = m
	return _mats[tex]


func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var clave := "%s" % tam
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
	return mi


func _quad(padre: Node3D, pos: Vector3, tam: Vector2, mat: Material) -> MeshInstance3D:
	var clave := "q%s" % tam
	if not _mallas.has(clave):
		var q := QuadMesh.new()
		q.size = tam
		_mallas[clave] = q
	var mi := MeshInstance3D.new()
	mi.mesh = _mallas[clave]
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi


func _pivote(padre: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	padre.add_child(n)
	return n


func _elegir(lista: Array) -> Variant:
	return lista[_rng.randi() % lista.size()]


func _armar() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	_visual.scale = Vector3.ONE * altura * 0.95

	# Paleta según el estilo.
	var negro := Color(0.07, 0.07, 0.08)
	var jeans: Color = _elegir([Color(0.2, 0.26, 0.4), Color(0.14, 0.17, 0.26), Color(0.3, 0.36, 0.48)])
	var pantalon := jeans
	var zapato := negro
	var chaqueta = null  # Color o null
	var capucha := false
	var manga_corta := false
	var estampado := -1
	var pelo := "corto"
	var mochila := _rng.randf() < 0.25
	var cinturon := false
	match estilo:
		Estilo.METALERO:
			color_ropa = negro.lightened(0.04) if _rng.randf() < 0.7 else color_ropa
			estampado = _rng.randi() % 6
			manga_corta = _rng.randf() < 0.6
			pelo = _elegir(["largo", "largo", "corto", "gorro"])
			chaqueta = _elegir([null, null, Color(0.1, 0.1, 0.11), Color(0.25, 0.32, 0.48)])
			zapato = Color(0.1, 0.08, 0.06)
		Estilo.PUNK:
			chaqueta = _elegir([Color(0.08, 0.08, 0.09), Color(0.25, 0.32, 0.48)])
			estampado = _rng.randi() % 6
			pelo = _elegir(["mohicano", "pelado", "corto", "mohicano"])
			pantalon = _elegir([negro, jeans, Color(0.35, 0.1, 0.1)])
			zapato = Color(0.1, 0.08, 0.06)
			cinturon = true
		Estilo.EMO:
			color_ropa = _elegir([negro, Color(0.4, 0.08, 0.14), Color(0.12, 0.12, 0.2)])
			estampado = _elegir([-1, 3, 5, 0])
			pantalon = negro
			pelo = "chasquilla"
			zapato = _elegir([Color(0.9, 0.9, 0.88), negro])
			cinturon = true
		Estilo.POLERON:
			color_ropa = _elegir([color_ropa, Color(0.4, 0.4, 0.42), Color(0.45, 0.1, 0.12), Color(0.15, 0.3, 0.2)])
			capucha = true
			pelo = _elegir(["jockey", "corto", "gorro"])
			zapato = _elegir([Color(0.9, 0.9, 0.88), Color(0.3, 0.3, 0.32)])
		Estilo.VECINA:
			color_ropa = _elegir([Color(0.85, 0.55, 0.65), Color(0.55, 0.7, 0.85)])  # bata
			color_piel = Color(0.86, 0.68, 0.56)
			pelo = "rulos"
			mochila = false
			chaqueta = null
			estampado = -1
		Estilo.NORMAL:
			pelo = _elegir(["corto", "largo", "corto", "pelado"])
			manga_corta = _rng.randf() < 0.4
			estampado = _elegir([-1, -1, 4, 2])
	if especial:
		mochila = false
		capucha = true
		pelo = "corto"
	var col_pelo := color_pelo
	if _rng.randf() < 0.15 and not especial:
		col_pelo = _elegir([Color(0.35, 0.2, 0.1), Color(0.5, 0.05, 0.08), Color(0.12, 0.1, 0.3)])

	var m_ropa := _mat(color_ropa)
	var m_piel := _mat(color_piel)
	var m_pant := _mat(pantalon)
	var m_zap := _mat(zapato)
	var m_pelo := _mat(col_pelo)
	var m_chaq: Material = _mat(chaqueta) if chaqueta != null else m_ropa

	# Piernas.
	_cadera = _pivote(_visual, Vector3(0, 0.88, 0))
	_caja(_cadera, Vector3(0, -0.02, 0), Vector3(0.36, 0.16, 0.2), m_pant)
	if cinturon:
		_caja(_cadera, Vector3(0, 0.05, 0), Vector3(0.37, 0.04, 0.21), _mat(Color(0.05, 0.05, 0.05)))
		_caja(_cadera, Vector3(0, 0.05, 0.106), Vector3(0.06, 0.04, 0.01), _mat(Color(0.75, 0.75, 0.72)))
	for lado in [-1.0, 1.0]:
		var p := _pivote(_cadera, Vector3(0.095 * lado, -0.04, 0))
		_caja(p, Vector3(0, -0.4, 0), Vector3(0.14, 0.8, 0.16), m_pant)
		_caja(p, Vector3(0, -0.8, 0.045), Vector3(0.15, 0.1, 0.27), m_zap)
		if zapato.r > 0.8:
			_caja(p, Vector3(0, -0.845, 0.045), Vector3(0.155, 0.02, 0.275), _mat(Color(0.95, 0.95, 0.93)))
		if lado < 0.0:
			_pierna_i = p
		else:
			_pierna_d = p

	# Torso.
	_torso = _pivote(_cadera, Vector3(0, 0.04, 0))
	_caja(_torso, Vector3(0, 0.3, 0), Vector3(0.4, 0.58, 0.22), m_ropa)
	if estampado >= 0:
		_quad(_torso, Vector3(0, 0.34, 0.116), Vector2(0.22, 0.22), _mat_tex("estampado_%d" % estampado))
	if chaqueta != null:
		for lado in [-1.0, 1.0]:
			_caja(_torso, Vector3(0.135 * lado, 0.3, 0.005), Vector3(0.14, 0.6, 0.235), m_chaq)
		_caja(_torso, Vector3(0, 0.3, -0.005), Vector3(0.41, 0.6, 0.22), m_chaq)
		_caja(_torso, Vector3(0, 0.58, -0.02), Vector3(0.36, 0.08, 0.24), m_chaq)  # cuello
		if estilo == Estilo.PUNK:
			for i in 3:
				_caja(_torso, Vector3(-0.13 + i * 0.04, 0.48 - i * 0.07, 0.125), Vector3(0.025, 0.025, 0.01), _mat(Color(0.8, 0.8, 0.78)))
	if capucha:
		_caja(_torso, Vector3(0, 0.6, -0.14), Vector3(0.3, 0.16, 0.12), m_ropa)
		_caja(_torso, Vector3(0, 0.2, 0.115), Vector3(0.22, 0.12, 0.02), _mat(color_ropa.darkened(0.25)))  # bolsillo canguro
		for lado in [-1.0, 1.0]:
			_caja(_torso, Vector3(0.05 * lado, 0.45, 0.115), Vector3(0.012, 0.14, 0.012), _mat(Color(0.85, 0.85, 0.82)))
	if mochila:
		_caja(_torso, Vector3(0, 0.33, -0.18), Vector3(0.3, 0.36, 0.14), _mat(_elegir([Color(0.1, 0.1, 0.12), Color(0.2, 0.25, 0.45), Color(0.45, 0.12, 0.12)])))
	_caja(_torso, Vector3(0, 0.63, 0), Vector3(0.1, 0.08, 0.1), m_piel)

	# Brazos (pivote en el hombro).
	var m_manga: Material = m_chaq if chaqueta != null else m_ropa
	for lado in [-1.0, 1.0]:
		var b := _pivote(_torso, Vector3(0.26 * lado, 0.55, 0))
		_caja(b, Vector3(0, -0.15, 0), Vector3(0.12, 0.32, 0.13), m_manga)
		_caja(b, Vector3(0, -0.44, 0), Vector3(0.105, 0.28, 0.115), m_piel if manga_corta and chaqueta == null else m_manga)
		_caja(b, Vector3(0, -0.63, 0.01), Vector3(0.09, 0.11, 0.1), m_piel)
		if lado < 0.0:
			_brazo_i = b
			if _rng.randf() < 0.3:
				_caja(b, Vector3(0, -0.55, 0), Vector3(0.115, 0.04, 0.125), _mat(Color(0.75, 0.75, 0.72)))  # reloj / muñequera
		else:
			_brazo_d = b

	# Cabeza.
	_cabeza = _pivote(_torso, Vector3(0, 0.66, 0))
	_caja(_cabeza, Vector3(0, 0.135, 0), Vector3(0.24, 0.27, 0.25), m_piel)
	_caja(_cabeza, Vector3(0, 0.11, 0.13), Vector3(0.04, 0.05, 0.03), _mat(color_piel.darkened(0.12)))  # nariz
	for lado in [-1.0, 1.0]:
		_caja(_cabeza, Vector3(0.125 * lado, 0.13, 0), Vector3(0.025, 0.07, 0.05), m_piel)  # orejas
	for i in 6:
		_caras.append(_mat_tex("cara_%d" % i))
	_cara_base = _elegir([0, 0, 1, 2, 3]) if not especial else 2
	_cara = _quad(_cabeza, Vector3(0, 0.14, 0.136), Vector2(0.23, 0.23), _caras[_cara_base])
	_pelo(m_pelo, pelo)

	if solo_busto:
		_pierna_i.visible = false
		_pierna_d.visible = false
		_cadera.get_child(0).visible = false
	match instrumento:
		Instrumento.GUITARRA, Instrumento.BAJO:
			_guitarra(instrumento == Instrumento.BAJO)
		Instrumento.BATERIA:
			_pierna_i.rotation.x = -1.4
			_pierna_d.rotation.x = -1.4
			_cadera.position.y = 0.5


func _pelo(m: Material, tipo: String) -> void:
	match tipo:
		"corto":
			_caja(_cabeza, Vector3(0, 0.265, -0.01), Vector3(0.255, 0.07, 0.265), m)
			_caja(_cabeza, Vector3(0, 0.18, -0.12), Vector3(0.255, 0.18, 0.04), m)
		"largo":
			_caja(_cabeza, Vector3(0, 0.27, -0.01), Vector3(0.26, 0.08, 0.27), m)
			_caja(_cabeza, Vector3(0, 0.05, -0.115), Vector3(0.3, 0.46, 0.07), m)
			for lado in [-1.0, 1.0]:
				_caja(_cabeza, Vector3(0.135 * lado, 0.07, -0.01), Vector3(0.04, 0.4, 0.2), m)
		"mohicano":
			_caja(_cabeza, Vector3(0, 0.33, -0.02), Vector3(0.05, 0.16, 0.26), m, Vector3(0.1, 0, 0))
		"chasquilla":
			_caja(_cabeza, Vector3(0, 0.27, -0.01), Vector3(0.26, 0.08, 0.27), m)
			_caja(_cabeza, Vector3(0.03, 0.2, 0.125), Vector3(0.22, 0.12, 0.03), m, Vector3(0, 0, 0.35))
			_caja(_cabeza, Vector3(0, 0.12, -0.12), Vector3(0.26, 0.26, 0.05), m)
		"jockey":
			var gorra := _mat(_elegir([Color(0.1, 0.1, 0.12), Color(0.6, 0.1, 0.1), Color(0.15, 0.25, 0.5), Color(0.85, 0.85, 0.82)]))
			_caja(_cabeza, Vector3(0, 0.29, -0.01), Vector3(0.27, 0.1, 0.27), gorra)
			_caja(_cabeza, Vector3(0, 0.255, 0.17), Vector3(0.22, 0.025, 0.14), gorra)
		"gorro":
			var lana := _mat(_elegir([Color(0.1, 0.1, 0.12), Color(0.5, 0.1, 0.12), Color(0.2, 0.3, 0.2)]))
			_caja(_cabeza, Vector3(0, 0.28, -0.01), Vector3(0.27, 0.13, 0.27), lana)
			_caja(_cabeza, Vector3(0, 0.23, 0.0), Vector3(0.275, 0.04, 0.275), _mat(Color(0.8, 0.8, 0.78)))
		"pelado":
			_caja(_cabeza, Vector3(0, 0.272, -0.01), Vector3(0.245, 0.01, 0.255), m)
		"rulos":
			var gris := _mat(Color(0.55, 0.52, 0.5))
			_caja(_cabeza, Vector3(0, 0.26, -0.02), Vector3(0.26, 0.08, 0.27), gris)
			var rulo := _mat(Color(0.95, 0.45, 0.6))
			for i in 6:
				_caja(_cabeza, Vector3(-0.09 + (i % 3) * 0.09, 0.31, -0.07 + (i / 3) * 0.1), Vector3(0.06, 0.05, 0.06), rulo)


func _guitarra(bajo: bool) -> void:
	var g := _pivote(_torso, Vector3(0.0, 0.18, 0.17))
	g.rotation.z = 0.95
	var cuerpo := _mat(Color(0.55, 0.06, 0.08) if not bajo else Color(0.08, 0.08, 0.1))
	_caja(g, Vector3(-0.12, 0, 0), Vector3(0.32, 0.4 if not bajo else 0.44, 0.07), cuerpo)
	_caja(g, Vector3(-0.12, 0, 0.037), Vector3(0.12, 0.08, 0.005), _mat(Color(0.85, 0.85, 0.82)))
	_caja(g, Vector3(0.32, 0, 0), Vector3(0.62 if not bajo else 0.78, 0.055, 0.04), _mat(Color(0.35, 0.22, 0.12)))
	_caja(g, Vector3(0.68 if not bajo else 0.76, 0, 0), Vector3(0.12, 0.08, 0.04), _mat(Color(0.1, 0.1, 0.1)))
	_caja(_torso, Vector3(0, 0.36, 0.12), Vector3(0.06, 0.5, 0.01), _mat(Color(0.05, 0.05, 0.05)), Vector3(0, 0, -0.8))  # correa


func _crear_interactuable() -> void:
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


# ================================================================ movimiento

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
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, delta * 10.0))
		_animar_caminar(delta)
	elif enojada:
		_animar_enojo()
	elif tocando and instrumento != Instrumento.NINGUNO:
		_animar_tocar()
	elif bailando:
		_girar_hacia_objetivo(delta)
		_animar_bailar(delta)
	else:
		_girar_hacia_objetivo(delta)
		_animar_quieto(delta)


func _girar_hacia_objetivo(delta: float) -> void:
	if mirar_a is Vector3:
		var d: Vector3 = mirar_a - global_position
		if Vector2(d.x, d.z).length() > 0.3:
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, delta * 3.0))


func _relajar(delta: float, k := 8.0) -> void:
	var f := minf(1.0, delta * k)
	for n in [_brazo_i, _brazo_d, _cabeza, _torso]:
		n.rotation = n.rotation.lerp(Vector3.ZERO, f)
	if instrumento != Instrumento.BATERIA:
		for n in [_pierna_i, _pierna_d]:
			n.rotation = n.rotation.lerp(Vector3.ZERO, f)
	_visual.position.y = lerpf(_visual.position.y, 0.0, f)


func _animar_caminar(delta: float) -> void:
	_fase_paso += delta * velocidad * 4.6
	var s := sin(_fase_paso)
	_pierna_i.rotation.x = s * 0.55
	_pierna_d.rotation.x = -s * 0.55
	_brazo_i.rotation = Vector3(-s * 0.45, 0, -0.06)
	_brazo_d.rotation = Vector3(s * 0.45, 0, 0.06)
	_torso.rotation = Vector3(0.04, s * 0.08, 0)
	_cabeza.rotation = Vector3(0, -s * 0.05, 0)
	_visual.position.y = absf(cos(_fase_paso)) * 0.035
	_cara.material_override = _caras[_cara_base]


func _animar_quieto(delta: float) -> void:
	_relajar(delta, 5.0)
	# Respirar, mirar alrededor y gestos sueltos.
	_torso.scale.y = 1.0 + sin(_t * 2.2) * 0.012
	_brazo_i.rotation.z = -0.07 + sin(_t * 1.1) * 0.02
	_brazo_d.rotation.z = 0.07 - sin(_t * 1.3) * 0.02
	_prox_gesto -= delta
	if _prox_gesto <= 0.0:
		_prox_gesto = randf_range(2.5, 7.0)
		_mirada_obj = randf_range(-0.8, 0.8)
		_gesto = 1 if (paciencia < 25.0 and not especial and randf() < 0.6) else 0
		_t_gesto = 1.6
	_mirada = lerpf(_mirada, _mirada_obj, delta * 2.5)
	_cabeza.rotation.y = _mirada
	if _gesto == 1 and _t_gesto > 0.0:
		# Mira la hora: impaciente en la fila.
		_t_gesto -= delta
		_brazo_i.rotation = Vector3(-1.3, 0.0, 0.5)
		_cabeza.rotation = Vector3(0.45, 0.25, 0)
	elif paciencia < 15.0 and not especial:
		# Zapatea.
		_pierna_d.rotation.x = -absf(sin(_t * 9.0)) * 0.2
	_cara.material_override = _caras[2] if paciencia < 25.0 and not especial else _caras[_cara_base]


func _animar_bailar(delta: float) -> void:
	var w := 7.85
	var t := _t + _desfase
	var golpe := absf(sin(t * w * 0.5))
	_prox_gesto -= delta
	if _prox_gesto <= 0.0:
		_prox_gesto = randf_range(3.0, 8.0)
		_gesto = 2 if randf() < 0.35 else 0
		_t_gesto = randf_range(1.5, 3.0)
	_t_gesto -= delta
	match _baile:
		0:  # Cabecear.
			_cabeza.rotation = Vector3(golpe * 0.55 - 0.15, 0, 0)
			_torso.rotation = Vector3(golpe * 0.14, 0, 0)
			_brazo_i.rotation = Vector3(-0.2 - golpe * 0.2, 0, -0.1)
			_brazo_d.rotation = Vector3(-0.2 - golpe * 0.2, 0, 0.1)
			_visual.position.y = 0.0
			_pierna_i.rotation.x = 0.0
			_pierna_d.rotation.x = -golpe * 0.1
			_cara.material_override = _caras[4]
		1:  # Pogo.
			_visual.position.y = golpe * 0.2
			_brazo_i.rotation = Vector3(-2.4 + golpe * 0.5, 0, -0.25)
			_brazo_d.rotation = Vector3(-0.6 - golpe * 0.6, 0, 0.3)
			_pierna_i.rotation.x = -golpe * 0.3
			_pierna_d.rotation.x = golpe * 0.2
			_cabeza.rotation = Vector3(-0.1 + golpe * 0.2, 0, 0)
			_torso.rotation = Vector3(0.05, sin(t * w * 0.25) * 0.3, 0)
			_cara.material_override = _caras[5]
		_:  # Balanceo.
			var lado := sin(t * w * 0.25)
			_torso.rotation = Vector3(0, 0, lado * 0.16)
			_cabeza.rotation = Vector3(0.05, 0, -lado * 0.2)
			_brazo_i.rotation = Vector3(-0.3, 0, -0.15 - lado * 0.1)
			_brazo_d.rotation = Vector3(-0.3, 0, 0.15 - lado * 0.1)
			_visual.position.y = golpe * 0.02
			_pierna_i.rotation.x = 0.0
			_pierna_d.rotation.x = 0.0
			_cara.material_override = _caras[1]
	if _gesto == 2 and _t_gesto > 0.0:
		# Cuernos arriba.
		_brazo_d.rotation = Vector3(-2.8, 0, 0.15)


func _animar_enojo() -> void:
	_brazo_d.rotation = Vector3(-2.5 + sin(_t * 14.0) * 0.25, 0, 0.2)
	_brazo_i.rotation = Vector3(-1.2, 0, -0.3)
	_cabeza.rotation = Vector3(0.1 + sin(_t * 7.0) * 0.08, sin(_t * 3.0) * 0.15, 0)
	_torso.rotation = Vector3(0.25, 0, 0)
	_cara.material_override = _caras[5]


func _animar_tocar() -> void:
	var w := 7.85
	var golpe := absf(sin(_t * w * 0.5))
	match instrumento:
		Instrumento.BATERIA:
			_brazo_i.rotation = Vector3(-0.9 - absf(sin(_t * w)) * 0.5, 0, -0.25)
			_brazo_d.rotation = Vector3(-0.9 - absf(cos(_t * w)) * 0.5, 0, 0.25)
			_cabeza.rotation = Vector3(golpe * 0.3, 0, 0)
			_torso.rotation = Vector3(0.1 + golpe * 0.05, 0, 0)
		_:
			# Mano derecha rasguea, izquierda en el mástil, cabeceo.
			_brazo_d.rotation = Vector3(-0.55 + sin(_t * w * 2.0) * 0.22, 0, 0.25)
			_brazo_i.rotation = Vector3(-1.05, 0.0, -0.75)
			_cabeza.rotation = Vector3(golpe * 0.4 - 0.05, 0, 0)
			_torso.rotation = Vector3(golpe * 0.08, 0, 0)
			_pierna_d.rotation.x = -golpe * 0.12
	_cara.material_override = _caras[4] if golpe > 0.6 else _caras[5]
