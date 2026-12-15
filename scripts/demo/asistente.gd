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

enum Estilo { AL_AZAR, METALERO, PUNK, EMO, POLERON, NORMAL, VECINA, ABUELA, VENDEDOR, CARABINERO }
enum Instrumento { NINGUNO, GUITARRA, BAJO, BATERIA }

## Identidades de tools/texturas_personas.py.
const CARAS_HOMBRE: Array[int] = [0, 1, 2, 3, 10, 11]
const CARAS_MUJER: Array[int] = [4, 5, 6, 12, 13, 14, 15]
const CARA_VIEJO := 7
const CARA_VIEJA := 8
const CARA_CABRO := 9

var nombre := ""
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
## -1 = según estilo y género.
var cara := -1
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
	if estilo == Estilo.AL_AZAR:
		estilo = (_rng.randi() % 5 + 1) as Estilo
	if mujer == null:
		mujer = estilo in [Estilo.VECINA, Estilo.ABUELA] or (not especial and estilo in [Estilo.EMO, Estilo.NORMAL, Estilo.PUNK, Estilo.METALERO, Estilo.POLERON] and _rng.randf() < 0.5)
	if color_piel == PIEL_POR_DEFECTO and not especial:
		var pieles: Array[Color] = [Color(0.86, 0.68, 0.55), Color(0.78, 0.58, 0.44), Color(0.68, 0.48, 0.35),
			Color(0.9, 0.74, 0.62), Color(0.58, 0.4, 0.3)]
		color_piel = pieles[_rng.randi() % pieles.size()]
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


func _mat_cara(id: int, expr: String) -> ShaderMaterial:
	var clave := "cara%d%s%s%s" % [id, expr, color_piel, color_pelo]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SHADER_PERSONA
		m.set_shader_parameter("textura", load("res://texturas/gen/cabeza_%02d_%s.png" % [id, expr]))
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


## Casquete de pelo: la misma forma de la cabeza un poco más grande; bajo la línea del pelo
## los vértices se meten dentro de la cabeza y no se ven.
static func _malla_pelo(tipo: String) -> ArrayMesh:
	var clave := "pelo_" + tipo
	if _mallas.has(clave):
		return _mallas[clave]
	# Línea del pelo: [frente, costado, nuca] en v, y cuánto sobresale.
	var lim := {
		"corto": [0.27, 0.5, 0.7, 1.07], "largo": [0.26, 0.62, 0.85, 1.08],
		"chasquilla": [0.4, 0.62, 0.82, 1.08], "moño": [0.24, 0.48, 0.62, 1.06],
		"gorro": [0.3, 0.42, 0.55, 1.13], "jockey": [0.32, 0.4, 0.46, 1.1],
		"pelado": [0.3, 0.5, 0.66, 1.012], "canoso": [0.3, 0.52, 0.7, 1.05],
	}
	var l: Array = lim.get(tipo, lim["corto"])
	var lados := 16
	var anillos := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in anillos + 1:
		var v := float(i) / anillos
		for j in lados + 1:
			var th := -PI + TAU * j / lados
			var a := absf(th)
			var limite: float = lerpf(l[0], l[1], a / (PI * 0.5)) if a < PI * 0.5 else lerpf(l[1], l[2], (a - PI * 0.5) / (PI * 0.5))
			var f := lerpf(l[3], 0.86, clampf((v - limite) / 0.05, 0.0, 1.0))
			st.set_uv(Vector2(float(j) / lados * 2.0, v * 2.0))
			st.add_vertex(_punto_cabeza(th, v, f) + Vector3(0, 0.004, -0.003))
	_unir_anillos(st, anillos + 1, lados)
	st.generate_normals()
	_mallas[clave] = st.commit()
	return _mallas[clave]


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

	var negro := Color(0.07, 0.07, 0.08)
	var jeans: Color = _elegir([Color(0.22, 0.28, 0.42), Color(0.15, 0.18, 0.28), Color(0.32, 0.38, 0.5)])
	var pantalon := jeans
	var tex_pant := "tela_jeans"
	var zapato := negro
	var chaqueta = null  # Color o null
	var tex_chaq := "tela_cuero"
	var capucha := false
	var manga_corta := false
	var estampado := -1
	var pelo := "corto"
	var mochila := _rng.randf() < 0.2
	var cinturon := false
	var falda = null
	var tex_ropa := "tela_algodon"
	var gorra = null
	match estilo:
		Estilo.METALERO:
			color_ropa = negro.lightened(0.04) if _rng.randf() < 0.75 else color_ropa
			estampado = _rng.randi() % 6
			manga_corta = _rng.randf() < 0.6
			pelo = "largo" if _rng.randf() < 0.7 else _elegir(["corto", "gorro"])
			chaqueta = _elegir([null, null, Color(0.09, 0.09, 0.1), Color(0.25, 0.32, 0.48)])
			if chaqueta != null and chaqueta.b > 0.4:
				tex_chaq = "tela_jeans"
			zapato = Color(0.1, 0.08, 0.06)
			if cara < 0 and not mujer:
				cara = _elegir([2, 2, 0, 10])
		Estilo.PUNK:
			chaqueta = _elegir([Color(0.08, 0.08, 0.09), Color(0.25, 0.32, 0.48)])
			if chaqueta.b > 0.4:
				tex_chaq = "tela_jeans"
			estampado = _rng.randi() % 6
			pelo = "pelado" if _rng.randf() < 0.5 else "corto"
			pantalon = _elegir([negro, jeans, Color(0.35, 0.1, 0.1)])
			zapato = Color(0.1, 0.08, 0.06)
			cinturon = true
		Estilo.EMO:
			color_ropa = _elegir([negro, Color(0.4, 0.08, 0.14), Color(0.12, 0.12, 0.2)])
			estampado = _elegir([-1, 3, 5, 0])
			pantalon = negro
			pelo = "chasquilla"
			color_pelo = _elegir([negro, negro, Color(0.05, 0.05, 0.12)])
			zapato = _elegir([Color(0.9, 0.9, 0.88), negro])
			cinturon = true
			if mujer and _rng.randf() < 0.5:
				falda = negro
			if cara < 0 and mujer:
				cara = 5
		Estilo.POLERON:
			color_ropa = _elegir([color_ropa, Color(0.4, 0.4, 0.42), Color(0.45, 0.1, 0.12), Color(0.15, 0.3, 0.2)])
			tex_ropa = "tela_lana"
			capucha = true
			pelo = _elegir(["corto", "corto", "gorro"])
			if _rng.randf() < 0.35:
				gorra = _elegir([Color(0.1, 0.1, 0.12), Color(0.6, 0.1, 0.1), Color(0.15, 0.25, 0.5)])
			zapato = _elegir([Color(0.9, 0.9, 0.88), Color(0.3, 0.3, 0.32)])
		Estilo.VECINA:
			color_ropa = _elegir([Color(0.85, 0.55, 0.65), Color(0.55, 0.7, 0.85)])  # bata
			tex_ropa = "tela_lana"
			color_pelo = Color(0.42, 0.38, 0.36)
			pelo = "moño"
			mochila = false
			falda = color_ropa
			pantalon = Color(0.75, 0.62, 0.55)
			tex_pant = "tela_algodon"
			zapato = Color(0.35, 0.2, 0.25)
			if cara < 0:
				cara = CARA_VIEJA
		Estilo.ABUELA:
			color_ropa = Color(0.55, 0.5, 0.62)
			tex_ropa = "tela_algodon"
			chaqueta = Color(0.42, 0.3, 0.26)  # chaleco de lana
			tex_chaq = "tela_lana"
			color_pelo = Color(0.78, 0.76, 0.74)
			pelo = "moño"
			mochila = false
			falda = Color(0.22, 0.2, 0.24)
			pantalon = Color(0.6, 0.5, 0.45)
			tex_pant = "tela_algodon"
			zapato = Color(0.12, 0.1, 0.1)
			color_piel = Color(0.84, 0.68, 0.58)
			if cara < 0:
				cara = CARA_VIEJA
		Estilo.VENDEDOR:
			color_ropa = Color(0.82, 0.8, 0.74)
			chaqueta = _elegir([Color(0.3, 0.25, 0.22), Color(0.2, 0.25, 0.32)])
			tex_chaq = "tela_lana"
			color_pelo = Color(0.35, 0.33, 0.32)
			pelo = "canoso"
			pantalon = Color(0.25, 0.24, 0.22)
			tex_pant = "tela_algodon"
			mochila = false
			mujer = false
			if cara < 0:
				cara = CARA_VIEJO
		Estilo.CARABINERO:
			color_ropa = Color(0.24, 0.3, 0.2)
			tex_ropa = "tela_algodon"
			chaqueta = Color(0.2, 0.26, 0.17)
			tex_chaq = "tela_algodon"
			pantalon = Color(0.2, 0.26, 0.17)
			tex_pant = "tela_algodon"
			gorra = Color(0.2, 0.26, 0.17)
			cinturon = true
			pelo = "pelado"
			mochila = false
			mujer = false
			if cara < 0:
				cara = _elegir([11, 10])
		Estilo.NORMAL:
			pelo = _elegir(["corto", "largo", "corto", "pelado"])
			manga_corta = _rng.randf() < 0.4
			estampado = _elegir([-1, -1, 4, 2])
	if mujer and estilo not in [Estilo.VECINA, Estilo.ABUELA, Estilo.CARABINERO]:
		if pelo in ["corto", "pelado", "gorro", "largo"]:
			pelo = _elegir(["largo", "largo", "tomate", "bob", "chasquilla"])
		if falda == null and estilo in [Estilo.PUNK, Estilo.NORMAL] and _rng.randf() < 0.35:
			falda = _elegir([negro, Color(0.5, 0.08, 0.1), Color(0.18, 0.2, 0.3)])
		if _rng.randf() < 0.3:
			color_pelo = _elegir([Color(0.3, 0.16, 0.08), Color(0.55, 0.32, 0.15), Color(0.08, 0.06, 0.05)])
	if especial:
		mochila = false
		capucha = true
		pelo = "corto"
		mujer = false
		cara = CARA_CABRO
	if cara < 0:
		cara = _elegir(CARAS_MUJER if mujer else CARAS_HOMBRE)
	if _rng.randf() < 0.12 and not especial and estilo in [Estilo.METALERO, Estilo.PUNK, Estilo.EMO, Estilo.NORMAL]:
		color_pelo = _elegir([Color(0.35, 0.2, 0.1), Color(0.5, 0.05, 0.08), Color(0.12, 0.1, 0.3)])

	var m_ropa := _mat(color_ropa, tex_ropa)
	var m_piel := _mat(color_piel)
	var m_pant := _mat(pantalon, tex_pant)
	var m_zap := _mat(zapato, "tela_cuero")
	var m_chaq: Material = _mat(chaqueta, tex_chaq) if chaqueta != null else m_ropa
	var ancho_hombro := 0.17 if mujer else 0.19
	var cadera_x := 0.02 if mujer else 0.0

	# ---------------- piernas
	_cadera = _pivote(_visual, Vector3(0, _alto_cadera, 0))
	_mi(_cadera, _malla("pelvis%s" % mujer, [
		[0.08, 0.15 + cadera_x * 0.5, 0.095], [0.0, 0.165 + cadera_x, 0.1],
		[-0.07, 0.155 + cadera_x, 0.095], [-0.12, 0.07, 0.07]]), m_pant)
	if cinturon:
		_cil(_cadera, Vector3(0, 0.06, 0), 0.158 + cadera_x * 0.5, 0.16 + cadera_x * 0.5, 0.035, _mat(Color(0.05, 0.05, 0.05)), 12).scale = Vector3(1, 1, 0.62)
		_caja(_cadera, Vector3(0, 0.06, 0.1), Vector3(0.05, 0.035, 0.012), _mat(Color(0.75, 0.75, 0.72)))
	var piernas: Array[Node3D] = []
	var rodillas: Array[Node3D] = []
	for lado in [1.0, -1.0]:  # izquierda del personaje = +x
		var m := _pivote(_cadera, Vector3(0.088 * lado, -0.02, 0))
		_cil(m, Vector3(0, -0.21, 0), 0.078, 0.056, 0.42, m_pant)
		var r := _pivote(m, Vector3(0, -0.42, 0))
		_cil(r, Vector3(0, -0.2, 0), 0.055, 0.042, 0.4, m_pant)
		_caja(r, Vector3(0, -0.435, 0.04), Vector3(0.095, 0.07, 0.25), m_zap)
		if zapato.r > 0.8 or estilo == Estilo.POLERON:
			_caja(r, Vector3(0, -0.465, 0.04), Vector3(0.1, 0.02, 0.255), _mat(Color(0.92, 0.92, 0.9)))
		piernas.append(m)
		rodillas.append(r)
	_muslo_i = piernas[0]
	_muslo_d = piernas[1]
	_rodilla_i = rodillas[0]
	_rodilla_d = rodillas[1]
	if falda != null:
		var largo := 0.5 if estilo in [Estilo.VECINA, Estilo.ABUELA] else 0.3
		_mi(_cadera, _malla("falda%.2f" % largo, [[0.08, 0.16, 0.1], [-0.1, 0.19, 0.13], [-largo, 0.22, 0.17]]), _mat(falda, "tela_algodon" if estilo != Estilo.VECINA else "tela_lana"))

	# ---------------- torso
	_torso = _pivote(_cadera, Vector3(0, 0.05, 0))
	var anillos_torso: Array
	if mujer:
		anillos_torso = [[0.52, 0.055, 0.05], [0.49, 0.13, 0.08], [0.45, 0.175, 0.1], [0.36, 0.16, 0.125, 0.01],
			[0.27, 0.15, 0.11], [0.14, 0.13, 0.09], [0.0, 0.15, 0.095]]
	else:
		anillos_torso = [[0.52, 0.06, 0.05], [0.49, 0.15, 0.09], [0.45, 0.2, 0.105], [0.36, 0.185, 0.115],
			[0.24, 0.165, 0.105], [0.12, 0.15, 0.095], [0.0, 0.155, 0.095]]
	_mi(_torso, _malla("torso%s" % mujer, anillos_torso), m_ropa)
	var z_pecho := 0.128 if mujer else 0.117
	if estampado >= 0:
		var q := _quad(_torso, Vector3(0, 0.31, z_pecho + 0.002), Vector2(0.15, 0.15), _mat_tex("estampado_%d" % estampado))
		q.rotation.x = -0.08
	if chaqueta != null:
		# Chaqueta abierta: una capa un poco más grande, con la polera asomando al medio.
		var capa: Array = []
		for a in anillos_torso:
			var b: Array = a.duplicate()
			b[1] = b[1] * 1.08 + 0.004
			b[2] = b[2] * 1.1 + 0.004
			capa.append(b)
		_mi(_torso, _malla("chaqueta%s" % mujer, capa), m_chaq)
		_caja(_torso, Vector3(0, 0.25, z_pecho + 0.012), Vector3(0.11, 0.42, 0.01), m_ropa)
		if estampado >= 0:
			_quad(_torso, Vector3(0, 0.33, z_pecho + 0.018), Vector2(0.1, 0.1), _mat_tex("estampado_%d" % estampado))
		if estilo == Estilo.PUNK:
			for i in 4:
				_caja(_torso, Vector3(-0.1 + (i % 2) * 0.03, 0.42 - i * 0.05, z_pecho + 0.02), Vector3(0.02, 0.02, 0.01), _mat(Color(0.8, 0.8, 0.78)))
		if estilo == Estilo.CARABINERO:
			_caja(_torso, Vector3(-0.09, 0.38, z_pecho + 0.02), Vector3(0.05, 0.06, 0.01), _mat(Color(0.75, 0.65, 0.3)))
	if capucha:
		_mi(_torso, _malla("capucha", [[0.6, 0.06, 0.04, -0.12], [0.55, 0.13, 0.07, -0.1], [0.48, 0.15, 0.08, -0.08]], 8), m_ropa)
		_caja(_torso, Vector3(0, 0.16, 0.112), Vector3(0.2, 0.1, 0.02), _mat(color_ropa.darkened(0.2), "tela_lana"))
		for lado in [-1.0, 1.0]:
			_caja(_torso, Vector3(0.045 * lado, 0.38, 0.115), Vector3(0.01, 0.12, 0.01), _mat(Color(0.85, 0.85, 0.82)))
	if mochila:
		_caja(_torso, Vector3(0, 0.3, -0.16), Vector3(0.26, 0.32, 0.12), _mat(_elegir([Color(0.1, 0.1, 0.12), Color(0.2, 0.25, 0.45), Color(0.45, 0.12, 0.12)]), "tela_algodon"))

	# ---------------- brazos (pivote en el hombro)
	var m_manga: Material = m_chaq if chaqueta != null else m_ropa
	var brazos: Array[Node3D] = []
	var codos: Array[Node3D] = []
	for lado in [1.0, -1.0]:
		var b := _pivote(_torso, Vector3(ancho_hombro * lado, 0.455, 0))
		_esfera(b, Vector3(0, -0.01, 0), 0.055, m_manga)
		var largo_manga := 0.15 if manga_corta and chaqueta == null else 0.29
		_cil(b, Vector3(0, -largo_manga * 0.5, 0), 0.05, 0.045, largo_manga, m_manga)
		if largo_manga < 0.29:
			_cil(b, Vector3(0, -0.22, 0), 0.04, 0.036, 0.14, m_piel)
		var c := _pivote(b, Vector3(0, -0.29, 0))
		var piel_antebrazo := manga_corta and chaqueta == null
		_cil(c, Vector3(0, -0.125, 0), 0.04, 0.032, 0.25, m_piel if piel_antebrazo else m_manga)
		_caja(c, Vector3(0, -0.29, 0.005), Vector3(0.05, 0.085, 0.028), m_piel)  # mano
		_caja(c, Vector3(-0.02 * lado, -0.27, 0.02), Vector3(0.016, 0.045, 0.016), m_piel, Vector3(0.4, 0, 0))  # pulgar
		if lado > 0.0 and _rng.randf() < 0.3:
			_cil(c, Vector3(0, -0.22, 0), 0.036, 0.036, 0.025, _mat(Color(0.75, 0.75, 0.72)))  # reloj
		brazos.append(b)
		codos.append(c)
	_brazo_i = brazos[0]
	_brazo_d = brazos[1]
	_codo_i = codos[0]
	_codo_d = codos[1]
	# Lata en la mano derecha.
	_lata = _pivote(_codo_d, Vector3(0, -0.3, 0.035))
	# Lata de Baltazar (la misma del cooler): azul con franja dorada.
	_cil(_lata, Vector3.ZERO, 0.03, 0.03, 0.11, _mat(Color(0.12, 0.16, 0.42)), 8)
	_cil(_lata, Vector3(0, 0.01, 0), 0.031, 0.031, 0.035, _mat(Color(0.9, 0.75, 0.3)), 8)

	# ---------------- cuello y cabeza
	_cuello = _pivote(_torso, Vector3(0, 0.5, 0.0))
	_cil(_cuello, Vector3(0, 0.04, 0), 0.042, 0.05, 0.11, m_piel)
	_cabeza = _pivote(_cuello, Vector3(0, 0.08, 0.01))
	for e in ["normal", "cerrados", "boca"]:
		_mats_cara.append(_mat_cara(cara, e))
	_malla_cabeza = _mi(_cabeza, _malla_cabeza_base(), _mats_cara[0])
	_caja(_cabeza, Vector3(0, 0.1, 0.1), Vector3(0.024, 0.04, 0.022), m_piel, Vector3(-0.3, 0, 0))  # nariz
	for lado in [-1.0, 1.0]:
		_caja(_cabeza, Vector3(0.076 * lado, 0.115, -0.005), Vector3(0.016, 0.05, 0.034), m_piel)  # orejas
	_pelo(pelo, gorra)

	if solo_busto:
		_muslo_i.visible = false
		_muslo_d.visible = false
	_poner_instrumento()
	if instrumento == Instrumento.BATERIA:
		sentado = true


func _pelo(tipo: String, gorra) -> void:
	var m := _mat(color_pelo, "pelo")
	match tipo:
		"largo":
			_mi(_cabeza, _malla_pelo("largo"), m)
			_mi(_cabeza, _malla("melena", [[0.17, 0.07, 0.06, -0.035], [0.05, 0.088, 0.07, -0.04],
				[-0.08, 0.095, 0.065, -0.05], [-0.17, 0.08, 0.05, -0.06]], 10), m)
		"chasquilla":
			_mi(_cabeza, _malla_pelo("chasquilla"), m)
			_caja(_cabeza, Vector3(0.025, 0.17, 0.088), Vector3(0.12, 0.05, 0.02), m, Vector3(-0.2, 0, 0.3))
			if mujer:
				_mi(_cabeza, _malla("melena", [[0.17, 0.07, 0.06, -0.035], [0.05, 0.088, 0.07, -0.04],
					[-0.08, 0.095, 0.065, -0.05], [-0.17, 0.08, 0.05, -0.06]], 10), m)
		"tomate":
			_mi(_cabeza, _malla_pelo("moño"), m)
			var cola := _pivote(_cabeza, Vector3(0, 0.17, -0.1))
			cola.rotation.x = 0.5
			_cil(cola, Vector3(0, -0.1, 0), 0.03, 0.018, 0.22, m, 6)
			_cil(_cabeza, Vector3(0, 0.17, -0.095), 0.03, 0.03, 0.025, _mat(_elegir([Color(0.8, 0.1, 0.2), Color(0.1, 0.1, 0.1)])), 6, Vector3(PI * 0.5, 0, 0))
		"bob":
			_mi(_cabeza, _malla_pelo("bob"), m)
			_caja(_cabeza, Vector3(0, 0.185, 0.085), Vector3(0.14, 0.04, 0.02), m, Vector3(-0.25, 0, 0))
		"moño":
			_mi(_cabeza, _malla_pelo("moño"), m)
			_esfera(_cabeza, Vector3(0, 0.2, -0.085), 0.045, m)
			if estilo == Estilo.VECINA:
				for i in 5:
					_cil(_cabeza, Vector3(-0.06 + i * 0.03, 0.235, 0.01 - (i % 2) * 0.03), 0.016, 0.016, 0.06,
						_mat(Color(0.95, 0.45, 0.6)), 6, Vector3(0, 0, PI * 0.5))
		"gorro":
			var lana := _mat(_elegir([Color(0.1, 0.1, 0.12), Color(0.5, 0.1, 0.12), Color(0.2, 0.3, 0.2)]), "tela_lana")
			_mi(_cabeza, _malla_pelo("gorro"), lana)
		_:
			_mi(_cabeza, _malla_pelo(tipo), m)
	if gorra != null:
		var mg := _mat(gorra, "tela_algodon")
		_mi(_cabeza, _malla_pelo("jockey"), mg)
		var visera := _caja(_cabeza, Vector3(0, 0.17, 0.12), Vector3(0.15, 0.012, 0.09), mg, Vector3(0.12, 0, 0))
		if estilo == Estilo.CARABINERO:
			visera.position = Vector3(0, 0.175, 0.105)
			_caja(_cabeza, Vector3(0, 0.215, 0.07), Vector3(0.05, 0.03, 0.01), _mat(Color(0.75, 0.65, 0.3)))


func _poner_instrumento() -> void:
	for n in _piezas_instrumento:
		if is_instance_valid(n):
			n.queue_free()
	_piezas_instrumento.clear()
	if instrumento in [Instrumento.GUITARRA, Instrumento.BAJO]:
		_guitarra(instrumento == Instrumento.BAJO)


func _guitarra(bajo: bool) -> void:
	var g := _pivote(_torso, Vector3(-0.02, 0.17, 0.16))
	_piezas_instrumento.append(g)
	g.rotation.z = 0.5
	var cuerpo := _mat(Color(0.55, 0.06, 0.08) if not bajo else Color(0.08, 0.08, 0.1))
	_caja(g, Vector3(-0.08, 0, 0), Vector3(0.3, 0.34 if not bajo else 0.38, 0.06), cuerpo)
	_caja(g, Vector3(-0.08, 0, 0.032), Vector3(0.1, 0.07, 0.005), _mat(Color(0.85, 0.85, 0.82)))
	_caja(g, Vector3(0.35, 0, 0), Vector3(0.6 if not bajo else 0.74, 0.05, 0.035), _mat(Color(0.35, 0.22, 0.12)))
	_caja(g, Vector3(0.69 if not bajo else 0.76, 0, 0), Vector3(0.12, 0.075, 0.035), _mat(Color(0.1, 0.1, 0.1)))
	_piezas_instrumento.append(_caja(_torso, Vector3(0, 0.32, 0.125), Vector3(0.05, 0.48, 0.008), _mat(Color(0.05, 0.05, 0.05)), Vector3(0, 0, -0.75)))  # correa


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
