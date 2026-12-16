extends Node3D
## Persona "realista" PS1: proporciones humanas, cabeza modelada con la cara envuelta (textura de
## 128x64 teñida por piel y pelo), torso con forma, rodillas y codos articulados, manos, ropa con
## textura de tela, y animación procedural con transiciones suaves: caminar, esperar (cambia el
## peso, brazos cruzados, manos en los bolsillos, toma chela), hablar (boca y gestos), mirar al
## jugador, pestañear, bailar (cabecear, pogo, balanceo), tocar, sentarse y enojarse.
##
## Interfaz que usa juego.gd: señal `llego`, `ir_a()`, `caminando()`, `marca()`, `decir_gesto()`
## y las propiedades de abajo.

signal llego

const Interactuable := preload("res://scripts/demo/interactuable.gd")
const SHADER_PSX := preload("res://shaders/psx.gdshader")
const SHADER_PERSONA := preload("res://shaders/psx_persona.gdshader")
const SHADER_RECORTE := preload("res://shaders/psx_recorte.gdshader")
const PIEL_POR_DEFECTO := Color(0.78, 0.6, 0.47)
const Receta := preload("res://scripts/demo/persona/receta.gd")
const Cuerpo := preload("res://scripts/demo/persona/cuerpo.gd")
const Pelo := preload("res://scripts/demo/persona/pelo.gd")
const Accesorios := preload("res://scripts/demo/persona/accesorios.gd")
const Modelo := preload("res://scripts/demo/persona/modelo.gd")

## Cuerpo hecho en Blender (persona/modelo.gd) en vez del armado con cajas (persona/cuerpo.gd).
static var usar_modelo := true

enum Estilo { AL_AZAR, METALERO, PUNK, EMO, POLERON, NORMAL, VECINA, ABUELA, VENDEDOR, CARABINERO }
enum Instrumento { NINGUNO, GUITARRA, BAJO, BATERIA }

## Identidades de tools/texturas_personas.py.
const CARAS_HOMBRE: Array[int] = [0, 1, 2, 3, 10, 11]
const CARAS_MUJER: Array[int] = [4, 5, 6, 12, 13, 14, 15]
const CARA_VIEJO := 7
const CARA_VIEJA := 8
const CARA_CABRO := 9

var nombre := ""
## Ficha de persona/fichas.gd ("fena", "abuela"...): si la tiene, se ve siempre igual.
var ficha := ""
## Lo que se decidió al armarla (receta.gd): ropa, pelo, contextura, accesorios, andar, gestos.
var receta := {}
var color_ropa := Color(0.3, 0.3, 0.35)
var color_piel := PIEL_POR_DEFECTO
var color_pelo := Color(0.08, 0.06, 0.05)
var altura := 1.0
var especial := false
var paciencia := 45.0
var bailando := false
var velocidad := 1.3
var interactuable: StaticBody3D
var estilo: Estilo = Estilo.AL_AZAR
## null = al azar.
var mujer = null
## -1 = según estilo y género. Un int (identidad genérica) o el nombre de una cara propia.
var cara: Variant = -1
## Si no es null (Vector3), al quedarse quieto se gira hacia ese punto (el escenario).
var mirar_a = null
## Gira la cabeza hacia el jugador cuando está cerca.
var mirar_jugador := true
## Se puede cambiar en cualquier momento: la guitarra o el bajo aparecen y desaparecen
## (antes solo se armaban al crear la persona, y la banda que sube a tocar quedaba sin ellos).
var instrumento: Instrumento = Instrumento.NINGUNO:
	set(v):
		instrumento = v
		if _torso != null:
			_poner_instrumento()
var _piezas_instrumento: Array[Node3D] = []
var tocando := false
var sin_interaccion := false
var solo_busto := false
var enojada := false
var sentado := false
## Mientras habla: mueve la boca y gesticula.
var hablando := false
## Conversando con Nico: si iba caminando se detiene, se gira hacia él y retoma la ruta al terminar.
var en_conversa := false
## Tiene una lata de chela en la mano.
var con_chela := false
## Pose de espera: -1 al azar, 0 relajado, 1 bolsillos, 2 brazos cruzados, 3 tomando.
var pose := -1

static var _mats := {}
static var _mallas := {}

var _ruta: Array[Vector3] = []
var _visual: Node3D
var _cadera: Node3D
var _torso: Node3D
var _cuello: Node3D
var _cabeza: Node3D
var _muslo_i: Node3D
var _muslo_d: Node3D
var _rodilla_i: Node3D
var _rodilla_d: Node3D
var _brazo_i: Node3D
var _brazo_d: Node3D
var _codo_i: Node3D
var _codo_d: Node3D
var _lata: Node3D
var _malla_cabeza: MeshInstance3D
var _modelo = null  # persona/modelo.gd, si usa el cuerpo de Blender
var _mats_cara: Array[Material] = []
var _marca: Label3D
var _jugador: Node3D

var _t := randf() * 10.0
var _fase_paso := 0.0
var _baile := randi() % 3
var _desfase := randf_range(0.0, 0.5)
var _mirada := 0.0
var _mirada_obj := 0.0
var _prox_gesto := randf_range(2.0, 6.0)
var _gesto := 0  # 0 nada, 1 mirar la hora, 2 cuernos, 3 tomar
var _t_gesto := 0.0
var _prox_parpadeo := randf_range(1.0, 4.0)
var _t_boca := 0.0
var _boca_abierta := false
var _rng := RandomNumberGenerator.new()
var _alto_cadera := 0.92
## Pose objetivo de cada articulación; se mezcla suave hacia ella.
var _obj := {}


func _ready() -> void:
	_rng.randomize()
	receta = Receta.crear(self)
	if pose < 0:
		pose = _rng.randi() % 4
	_armar()
	if not sin_interaccion:
		_crear_interactuable()
	_marca = Label3D.new()
	_marca.text = "!"
	_marca.font_size = 64
	_marca.outline_size = 12
	_marca.modulate = Color(1.0, 0.85, 0.2)
	_marca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marca.pixel_size = 0.006
	_marca.position.y = 2.05 * altura
	_marca.visible = false
	_marca.no_depth_test = true
	add_child(_marca)


## Muestra un "!" sobre la cabeza (pide algo).
func marca(si: bool, texto := "!") -> void:
	_marca.text = texto
	_marca.visible = si


# ================================================================ materiales y mallas

func _mat(c: Color, tex := "") -> ShaderMaterial:
	var clave := "%s|%s" % [tex, c]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SHADER_PSX
		m.set_shader_parameter("color_base", c)
		# Las personas sí tiemblan un poco (PS1), sin que se note en el suelo.
		m.set_shader_parameter("usar_vertex_snap", true)
		m.set_shader_parameter("resolucion_snap", 180.0)
		m.set_shader_parameter("usar_mapeo_afin", true)
		if tex != "":
			m.set_shader_parameter("textura", load("res://texturas/gen/%s.png" % tex))
		_mats[clave] = m
	return _mats[clave]


## `prefijo`: "cabeza" (128x64, cabeza de cajas) o "rostro" (256x128, cabeza de Blender).
func _mat_cara(id: Variant, expr: String, prefijo := "cabeza") -> ShaderMaterial:
	var clave := "%s%s%s%s%s" % [prefijo, id, expr, color_piel, color_pelo]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SHADER_PERSONA
		var archivo := ("%s_%02d_%s" % [prefijo, id, expr]) if id is int else ("%s_%s_%s" % [prefijo, id, expr])
		if not ResourceLoader.exists("res://texturas/gen/%s.png" % archivo):
			archivo = "%s_%02d_%s" % [prefijo, 4 if mujer else 1, expr]  # cara propia que falta generar
		m.set_shader_parameter("textura", load("res://texturas/gen/%s.png" % archivo))
		m.set_shader_parameter("color_piel", color_piel)
		m.set_shader_parameter("color_pelo", color_pelo)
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


func _mi(padre: Node3D, malla: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	padre.add_child(mi)
	return mi


func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var clave := "b%s" % tam
	if not _mallas.has(clave):
		var b := BoxMesh.new()
		b.size = tam
		_mallas[clave] = b
	return _mi(padre, _mallas[clave], mat, pos, rot)


func _cil(padre: Node3D, pos: Vector3, r_arriba: float, r_abajo: float, alto: float, mat: Material, lados := 8, rot := Vector3.ZERO) -> MeshInstance3D:
	var clave := "c%.3f|%.3f|%.3f|%d" % [r_arriba, r_abajo, alto, lados]
	if not _mallas.has(clave):
		var c := CylinderMesh.new()
		c.top_radius = r_arriba
		c.bottom_radius = r_abajo
		c.height = alto
		c.radial_segments = lados
		c.rings = 1
		_mallas[clave] = c
	return _mi(padre, _mallas[clave], mat, pos, rot)


func _esfera(padre: Node3D, pos: Vector3, r: float, mat: Material, esc := Vector3.ONE) -> MeshInstance3D:
	var clave := "e%.3f" % r
	if not _mallas.has(clave):
		var e := SphereMesh.new()
		e.radius = r
		e.height = r * 2.0
		e.radial_segments = 8
		e.rings = 4
		_mallas[clave] = e
	var mi := _mi(padre, _mallas[clave], mat, pos)
	mi.scale = esc
	return mi


func _quad(padre: Node3D, pos: Vector3, tam: Vector2, mat: Material) -> MeshInstance3D:
	var clave := "q%s" % tam
	if not _mallas.has(clave):
		var q := QuadMesh.new()
		q.size = tam
		_mallas[clave] = q
	var mi := _mi(padre, _mallas[clave], mat, pos)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Malla de anillos elípticos (de arriba hacia abajo): [y, radio_x, radio_z, desfase_z].
## UV: u da la vuelta (0.5 al frente, +z), v baja.
static func _loft(anillos: Array, lados := 12) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0: float = anillos[0][0]
	var y1: float = anillos[anillos.size() - 1][0]
	for i in anillos.size():
		var a: Array = anillos[i]
		for j in lados + 1:
			var th := -PI + TAU * j / lados
			var v: float = (y0 - float(a[0])) / maxf(y0 - y1, 0.001)
			st.set_uv(Vector2(float(j) / lados, v))
			var dz: float = a[3] if a.size() > 3 else 0.0
			st.add_vertex(Vector3(sin(th) * float(a[1]), float(a[0]), cos(th) * float(a[2]) + dz))
	_unir_anillos(st, anillos.size(), lados)
	st.generate_normals()
	return st.commit()


static func _unir_anillos(st: SurfaceTool, n_anillos: int, lados: int) -> void:
	var fila := lados + 1
	for i in n_anillos - 1:
		for j in lados:
			var a := i * fila + j
			var b := a + 1
			var c := a + fila
			var d := c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(d)
			st.add_index(a)
			st.add_index(d)
			st.add_index(c)


## Perfil de la cabeza: radio relativo según v (0 coronilla, 1 mentón).
const PERFIL_V: Array[float] = [0.0, 0.06, 0.16, 0.3, 0.45, 0.58, 0.7, 0.8, 0.9, 0.97, 1.0]
const PERFIL_R: Array[float] = [0.0, 0.5, 0.8, 0.96, 1.0, 0.98, 0.9, 0.8, 0.62, 0.42, 0.25]
const CAB_ALTO := 0.235
const CAB_RX := 0.076
const CAB_RZ := 0.097


static func _perfil(v: float) -> float:
	for i in PERFIL_V.size() - 1:
		if v <= PERFIL_V[i + 1]:
			var t := (v - PERFIL_V[i]) / (PERFIL_V[i + 1] - PERFIL_V[i])
			return lerpf(PERFIL_R[i], PERFIL_R[i + 1], t)
	return PERFIL_R[PERFIL_R.size() - 1]


static func _punto_cabeza(th: float, v: float, factor: float) -> Vector3:
	var r := _perfil(v) * factor
	var frente := maxf(cos(th), 0.0)
	var z := cos(th) * CAB_RZ * r
	# Cara algo más plana y mentón adelante.
	z -= frente * frente * 0.006 * r
	if v > 0.78:
		z += frente * 0.012 * (v - 0.78) / 0.22
	return Vector3(sin(th) * CAB_RX * r, CAB_ALTO * (1.0 - v), z)


static func _malla_cabeza_base() -> ArrayMesh:
	if _mallas.has("cabeza"):
		return _mallas["cabeza"]
	var lados := 16
	var anillos := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in anillos + 1:
		var v := float(i) / anillos
		for j in lados + 1:
			var th := -PI + TAU * j / lados
			st.set_uv(Vector2(float(j) / lados, v))
			st.add_vertex(_punto_cabeza(th, v, 1.0))
	_unir_anillos(st, anillos + 1, lados)
	st.generate_normals()
	_mallas["cabeza"] = st.commit()
	return _mallas["cabeza"]


func _malla(clave: String, anillos: Array, lados := 12) -> ArrayMesh:
	if not _mallas.has(clave):
		_mallas[clave] = _loft(anillos, lados)
	return _mallas[clave]


func _pivote(padre: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	padre.add_child(n)
	return n


func _elegir(lista: Array) -> Variant:
	return lista[_rng.randi() % lista.size()]


# ================================================================ armado

func _armar() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	_visual.scale = Vector3.ONE * altura * 0.95
	# La vecina de la ventana (solo busto) sigue con el cuerpo de cajas: esconde las piernas.
	if usar_modelo and not solo_busto and Modelo.disponible(mujer):
		_modelo = Modelo.armar(self, receta)
	else:
		Cuerpo.armar(self, receta)
	Pelo.armar(self, receta)
	Accesorios.armar(self, receta)
	if solo_busto:
		_muslo_i.visible = false
		_muslo_d.visible = false
	_poner_instrumento()
	if instrumento == Instrumento.BATERIA:
		sentado = true


func _poner_instrumento() -> void:
	for n in _piezas_instrumento:
		if is_instance_valid(n):
			n.queue_free()
	_piezas_instrumento.clear()
	if instrumento in [Instrumento.GUITARRA, Instrumento.BAJO]:
		_piezas_instrumento = Accesorios.instrumento(self, instrumento == Instrumento.BAJO)


func _crear_interactuable() -> void:
	interactuable = Interactuable.new()
	interactuable.activo = false
	interactuable.texto = "Hablar"
	var forma := CollisionShape3D.new()
	forma.name = "Forma"
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.7 * altura
	forma.shape = capsula
	forma.position.y = 0.85 * altura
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
	if _jugador == null and mirar_jugador:
		var escena := get_tree().current_scene
		if escena:
			_jugador = escena.get_node_or_null("Jugador")
	_obj.clear()
	if en_conversa and _jugador:
		var dj := _jugador.global_position - global_position
		if Vector2(dj.x, dj.z).length() > 0.2:
			rotation.y = lerp_angle(rotation.y, atan2(dj.x, dj.z), minf(1.0, delta * 8.0))
	if en_conversa and not _ruta.is_empty():
		_pose_quieto(delta)
	elif not _ruta.is_empty():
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
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, delta * 8.0))
		_pose_caminar(delta)
	elif enojada:
		_pose_enojo()
	elif tocando and instrumento != Instrumento.NINGUNO:
		_pose_tocar()
	elif bailando:
		_girar_hacia_objetivo(delta)
		_pose_bailar(delta)
	else:
		if not hablando:
			_girar_hacia_objetivo(delta)
		_pose_quieto(delta)
	if sentado:
		_pose_sentado()
	if hablando:
		_pose_hablar(delta)
	_cara_y_mirada(delta)
	_aplicar(delta)
	if _modelo:
		var clip := _clip_modelo()
		_modelo.sincronizar(clip, _velocidad_clip(clip), delta)


## Clip de Blender que corresponde ahora ("" = solo las poses procedurales).
func _clip_modelo() -> String:
	if sentado:
		return ""
	# Detenida para conversar con Nico conserva su ruta, pero está quieta: nada de clip de caminar.
	if caminando() and not en_conversa:
		return "caminar"
	if enojada:
		return "enojo"
	if tocando and instrumento != Instrumento.NINGUNO:
		return "tocar_guitarra" if instrumento != Instrumento.BATERIA else ""
	if hablando or en_conversa:
		return "hablar"
	if bailando:
		if _gesto == 2 and _t_gesto > 0.0:
			return ""
		return Modelo.BAILES[_baile]
	if _t_gesto > 0.0 and _gesto != 0:
		return ""  # mira la hora o toma un trago: lo hace la pose procedural
	if con_chela or pose == 3:
		return "esperar_chela"
	match pose:
		0:
			return "esperar"
		1:
			return "esperar_bolsillos"
		2:
			return "esperar_brazos"
	return ""


func _velocidad_clip(clip: String) -> float:
	if clip == "caminar":
		return velocidad * 4.6 / TAU  # misma cadencia que _pose_caminar()
	if clip in Modelo.BAILES or clip == "tocar_guitarra":
		return 0.5  # un golpe cada 0,8 s, como _pose_bailar() y _pose_tocar()
	return 1.0


func _girar_hacia_objetivo(delta: float) -> void:
	if mirar_a is Vector3:
		var d: Vector3 = mirar_a - global_position
		if Vector2(d.x, d.z).length() > 0.3:
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, delta * 3.0))


## Gira el cuerpo hacia un punto de inmediato (para conversar).
func mirar_hacia(p: Vector3) -> void:
	var d := p - global_position
	rotation.y = atan2(d.x, d.z)


func _poner(n: Node3D, r: Vector3) -> void:
	_obj[n] = r


func _aplicar(delta: float) -> void:
	var f := minf(1.0, delta * 12.0)
	for n in [_brazo_i, _brazo_d, _codo_i, _codo_d, _cabeza, _cuello, _torso, _cadera, _muslo_i, _muslo_d, _rodilla_i, _rodilla_d]:
		var obj: Vector3 = _obj.get(n, Vector3.ZERO)
		n.rotation = n.rotation.lerp(obj, f)
	var alto: float = _obj.get("alto", _alto_cadera)
	var lado: float = _obj.get("lado", 0.0)
	_cadera.position = _cadera.position.lerp(Vector3(lado, alto, 0), f)
	_lata.visible = con_chela or pose == 3 or _gesto == 3


## Brazos relajados (izquierdo = +x: hacia afuera es z positivo).
func _brazos_reposo(abrir := 0.09, codo := -0.15) -> void:
	_poner(_brazo_i, Vector3(0, 0, abrir))
	_poner(_brazo_d, Vector3(0, 0, -abrir))
	_poner(_codo_i, Vector3(codo, 0, 0))
	_poner(_codo_d, Vector3(codo, 0, 0))


func _pose_caminar(delta: float) -> void:
	_fase_paso += delta * velocidad * 4.6
	var p := _fase_paso
	var s := sin(p)
	_poner(_muslo_i, Vector3(-s * 0.42, 0, 0))
	_poner(_muslo_d, Vector3(s * 0.42, 0, 0))
	_poner(_rodilla_i, Vector3(maxf(0.0, cos(p)) * 0.75 + 0.06, 0, 0))
	_poner(_rodilla_d, Vector3(maxf(0.0, -cos(p)) * 0.75 + 0.06, 0, 0))
	_poner(_brazo_i, Vector3(s * 0.32, 0, 0.08))
	_poner(_brazo_d, Vector3(-s * 0.32, 0, -0.08))
	_poner(_codo_i, Vector3(-0.2 - maxf(0.0, -s) * 0.35, 0, 0))
	_poner(_codo_d, Vector3(-0.2 - maxf(0.0, s) * 0.35, 0, 0))
	_poner(_cadera, Vector3(0, s * 0.07, 0))
	_poner(_torso, Vector3(0.04, -s * 0.1, 0))
	_obj["alto"] = _alto_cadera - absf(s) * 0.018


func _pose_quieto(delta: float) -> void:
	# Respira y carga el peso en una pierna, que cambia cada tanto.
	var peso := sin(_t * 0.35 + _desfase * 6.0)
	_obj["lado"] = peso * 0.018
	_poner(_cadera, Vector3(0, 0, -peso * 0.035))
	_poner(_torso, Vector3(sin(_t * 2.0) * 0.012, 0, peso * 0.03))
	var flexa := 0.14 * maxf(0.0, peso)
	var flexb := 0.14 * maxf(0.0, -peso)
	_poner(_muslo_i, Vector3(-flexa * 0.5, 0, 0))
	_poner(_rodilla_i, Vector3(flexa, 0, 0))
	_poner(_muslo_d, Vector3(-flexb * 0.5, 0, 0))
	_poner(_rodilla_d, Vector3(flexb, 0, 0))
	match pose:
		1:  # Manos en los bolsillos.
			_poner(_brazo_i, Vector3(0.1, 0, 0.14))
			_poner(_brazo_d, Vector3(0.1, 0, -0.14))
			_poner(_codo_i, Vector3(-0.45, 0, 0))
			_poner(_codo_d, Vector3(-0.45, 0, 0))
		2:  # Brazos cruzados.
			_poner(_brazo_i, Vector3(-0.3, -0.95, 0.12))
			_poner(_brazo_d, Vector3(-0.38, 0.95, -0.12))
			_poner(_codo_i, Vector3(-1.95, 0, 0))
			_poner(_codo_d, Vector3(-1.85, 0, 0))
		_:
			_brazos_reposo(0.09 + sin(_t * 1.1) * 0.015)
	if con_chela or pose == 3:
		_poner(_brazo_d, Vector3(-0.2, 0.3, -0.1))
		_poner(_codo_d, Vector3(-1.3, 0, 0))

	_prox_gesto -= delta
	if _prox_gesto <= 0.0:
		_prox_gesto = randf_range(2.5, 7.0)
		_mirada_obj = randf_range(-0.7, 0.7)
		_gesto = 0
		if paciencia < 25.0 and not especial and randf() < 0.6:
			_gesto = 1
		elif (con_chela or pose == 3) and randf() < 0.5:
			_gesto = 3
		_t_gesto = 1.6
	_t_gesto -= delta
	if _t_gesto > 0.0:
		match _gesto:
			1:  # Mira la hora: impaciente en la fila.
				_poner(_brazo_i, Vector3(-0.5, -0.6, 0.1))
				_poner(_codo_i, Vector3(-1.6, 0, 0))
				_poner(_cabeza, Vector3(0.45, 0.2, 0))
				return
			3:  # Toma un trago.
				_poner(_brazo_d, Vector3(-0.7, 0.45, -0.1))
				_poner(_codo_d, Vector3(-2.2, 0, 0))
				_poner(_cabeza, Vector3(-0.35, 0, 0))
				return
	elif paciencia < 15.0 and not especial:
		_poner(_rodilla_d, Vector3(absf(sin(_t * 9.0)) * 0.25, 0, 0))
	_mirada = lerpf(_mirada, _mirada_obj, delta * 2.0)
	_poner(_cabeza, Vector3(0.05, _mirada, 0))


func _pose_sentado() -> void:
	_poner(_muslo_i, Vector3(-1.5, 0, 0.05))
	_poner(_muslo_d, Vector3(-1.5, 0, -0.05))
	_poner(_rodilla_i, Vector3(1.5, 0, 0))
	_poner(_rodilla_d, Vector3(1.5, 0, 0))
	_obj["alto"] = 0.5
	_obj["lado"] = 0.0
	if instrumento == Instrumento.NINGUNO and not tocando:
		_poner(_cadera, Vector3.ZERO)
		if not hablando:
			# Manos sobre la mesa / las rodillas.
			_poner(_brazo_i, Vector3(-0.45, -0.2, 0.08))
			_poner(_brazo_d, Vector3(-0.45, 0.2, -0.08))
			_poner(_codo_i, Vector3(-0.9, 0, 0))
			_poner(_codo_d, Vector3(-0.9, 0, 0))


func _pose_hablar(_delta: float) -> void:
	var cab: Vector3 = _obj.get(_cabeza, Vector3.ZERO)
	_poner(_cabeza, cab + Vector3(sin(_t * 5.0) * 0.05, sin(_t * 1.7) * 0.08, 0))
	_poner(_brazo_d, Vector3(-0.45 + sin(_t * 2.1) * 0.15, 0.35, -0.12))
	_poner(_codo_d, Vector3(-1.1 + sin(_t * 3.3) * 0.3, 0, 0))


func _pose_bailar(delta: float) -> void:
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
		0:  # Cabecear: el cuello y las rodillas marcan el golpe.
			_poner(_cabeza, Vector3(golpe * 0.55 - 0.15, 0, 0))
			_poner(_cuello, Vector3(golpe * 0.2, 0, 0))
			_poner(_torso, Vector3(golpe * 0.15, 0, 0))
			_brazos_reposo(0.12, -0.5 - golpe * 0.3)
			_poner(_rodilla_i, Vector3(golpe * 0.2, 0, 0))
			_poner(_rodilla_d, Vector3(golpe * 0.2, 0, 0))
			_poner(_muslo_i, Vector3(-golpe * 0.1, 0, 0))
			_poner(_muslo_d, Vector3(-golpe * 0.1, 0, 0))
			_obj["alto"] = _alto_cadera - golpe * 0.03
		1:  # Pogo: salta y cae con las rodillas.
			var aire := golpe
			_obj["alto"] = _alto_cadera + aire * 0.16 - (1.0 - aire) * 0.04
			_poner(_muslo_i, Vector3(-(1.0 - aire) * 0.3, 0, 0.05))
			_poner(_muslo_d, Vector3(-(1.0 - aire) * 0.3 - aire * 0.2, 0, -0.05))
			_poner(_rodilla_i, Vector3((1.0 - aire) * 0.55, 0, 0))
			_poner(_rodilla_d, Vector3((1.0 - aire) * 0.55 + aire * 0.4, 0, 0))
			_poner(_brazo_i, Vector3(-2.6 + aire * 0.4, 0, 0.25))
			_poner(_codo_i, Vector3(-0.5, 0, 0))
			_poner(_brazo_d, Vector3(-0.5 - aire * 0.5, 0, -0.35))
			_poner(_codo_d, Vector3(-1.2, 0, 0))
			_poner(_torso, Vector3(0.08, sin(t * w * 0.25) * 0.35, 0))
			_poner(_cabeza, Vector3(-0.1 + aire * 0.2, 0, 0))
		_:  # Balanceo de lado a lado.
			var lado := sin(t * w * 0.25)
			_obj["lado"] = lado * 0.04
			_poner(_cadera, Vector3(0, 0, -lado * 0.08))
			_poner(_torso, Vector3(0, 0, lado * 0.14))
			_poner(_cabeza, Vector3(0.05, 0, -lado * 0.15))
			_brazos_reposo(0.15 + absf(lado) * 0.1, -0.6)
			_poner(_rodilla_i, Vector3(maxf(0.0, lado) * 0.2, 0, 0))
			_poner(_rodilla_d, Vector3(maxf(0.0, -lado) * 0.2, 0, 0))
	if _gesto == 2 and _t_gesto > 0.0:
		# Puño o cuernos arriba.
		_poner(_brazo_d, Vector3(-2.85, 0, -0.15))
		_poner(_codo_d, Vector3(-0.25 - golpe * 0.4, 0, 0))


func _pose_enojo() -> void:
	_poner(_brazo_d, Vector3(-2.3 + sin(_t * 14.0) * 0.2, 0, -0.2))
	_poner(_codo_d, Vector3(-1.0 + sin(_t * 14.0) * 0.3, 0, 0))
	_poner(_brazo_i, Vector3(0.1, 0, 0.55))
	_poner(_codo_i, Vector3(-1.4, 0.5, 0))
	_poner(_cabeza, Vector3(0.1 + sin(_t * 7.0) * 0.08, sin(_t * 3.0) * 0.15, 0))
	_poner(_torso, Vector3(0.2, 0, 0))


func _pose_tocar() -> void:
	var w := 7.85
	var golpe := absf(sin(_t * w * 0.5))
	match instrumento:
		Instrumento.BATERIA:
			_poner(_brazo_i, Vector3(-0.45, -0.25, 0.25))
			_poner(_brazo_d, Vector3(-0.45, 0.25, -0.25))
			_poner(_codo_i, Vector3(-0.9 - absf(sin(_t * w)) * 0.6, 0, 0))
			_poner(_codo_d, Vector3(-0.9 - absf(cos(_t * w)) * 0.6, 0, 0))
			_poner(_cabeza, Vector3(golpe * 0.3, 0, 0))
			_poner(_torso, Vector3(0.1 + golpe * 0.05, 0, 0))
		_:
			# Mano izquierda en el mástil, derecha rasguea; cabecea al ritmo.
			_poner(_brazo_i, Vector3(-0.75, 0.2, 0.55))
			_poner(_codo_i, Vector3(-1.1, 0, 0))
			_poner(_brazo_d, Vector3(-0.3, 0.55, -0.05))
			_poner(_codo_d, Vector3(-1.25 + sin(_t * w * 2.0) * 0.25, 0, 0))
			_poner(_cabeza, Vector3(golpe * 0.4 - 0.05, 0, 0))
			_poner(_torso, Vector3(golpe * 0.08, 0, 0))
			_poner(_rodilla_d, Vector3(golpe * 0.15, 0, 0))
			_poner(_muslo_d, Vector3(-golpe * 0.08, 0, 0))


func _cara_y_mirada(delta: float) -> void:
	# Gira la cabeza hacia el jugador si está cerca y al frente.
	if mirar_jugador and _jugador and not bailando and not tocando and (en_conversa or not caminando()):
		var local := to_local(_jugador.global_position)
		var dist := Vector2(local.x, local.z).length()
		if dist < 4.0:
			var yaw := atan2(local.x, local.z)
			if absf(yaw) < 1.9:
				var cab: Vector3 = _obj.get(_cabeza, Vector3.ZERO)
				_poner(_cabeza, Vector3(cab.x * 0.5 - 0.05, clampf(yaw, -1.1, 1.1), cab.z))
	# Expresión: boca al hablar, gritar o cantar; ojos cerrados al pestañear o cabecear.
	var expr := 0
	if hablando:
		_t_boca -= delta
		if _t_boca <= 0.0:
			_t_boca = randf_range(0.08, 0.18)
			_boca_abierta = not _boca_abierta
		expr = 2 if _boca_abierta else 0
	elif enojada or (bailando and _baile == 1) or (tocando and instrumento == Instrumento.GUITARRA and sin(_t * 2.0) > 0.3):
		expr = 2
	elif bailando and _baile == 0:
		expr = 1
	_prox_parpadeo -= delta
	if _prox_parpadeo <= 0.0:
		if _prox_parpadeo < -0.13:
			_prox_parpadeo = randf_range(2.0, 5.0)
		elif expr == 0:
			expr = 1
	_malla_cabeza.material_override = _mats_cara[expr]
