extends Node
## Noche 2: la casa a medio embalar. La abuela empezó la mudanza y, como llueve, la tocata es
## adentro, en el living. Este módulo solo arma cosas (no tiene lógica de juego):
## - vaciar_living(): esconde el sofá, la mesa de centro, la alfombra y el mueble de la tele
##   (con su colisión) y pone lo embalado: el sofá envuelto en frazadas bajo la escalera, la tele
##   en una caja abierta, pilas de cajas con rótulos a plumón, diarios y cinta de embalar.
## - CAJAS_LIVING / visual_caja() / apilar_caja(): las 5 cajas que Nico corre a la pieza del fondo.
## - armar_escenario() / armar_equipos(): la tarima de cajas de bebida y tablas en el rincón del sofá.
## - LUGARES_*: dónde se para el público adentro de la casa.
## - tender_alargador(): el cable por el suelo, de la cocina al escenario.
## - crear_charco() / visual_trapero(): los charcos que deja la gente mojada y el trapero.
## El director lo crea como hijo y le asigna `main` antes de llamar a nada.

## Piso del primer piso.
const PB := 0.42
## Altura del eje del cable sobre el piso: radio 9 mm, así el cable (y los parches de cinta
## aislante, de 12,5 mm) quedan a más de 1 cm del piso y no pelean con él.
const ALTO_CABLE := 0.024
## Alto de la tarima (cajas de bebida de 15 cm y tablas de 3 cm).
const ALTO_TARIMA := 0.18
## La tarima contra el muro del fondo del living, del pie de la escalera hasta cerca de la puerta
## del pasillo (x y z mínimos y máximos): 3,3 x 1,7 m, caben los cuatro de Canaleta Rota arriba.
const TARIMA_MIN := Vector2(-4.55, -6.95)
const TARIMA_MAX := Vector2(-1.25, -5.25)
## Tabla de subida en el costado oriente de la tarima (el jugador no sube escalones de más de
## 8 cm): centro en z, ancho y largo en el suelo (de x -1,25 hacia el pasillo). ~23°.
const RAMPA_Z := -6.15
const RAMPA_ANCHO := 0.6
const RAMPA_LARGO := 0.42

## Las 5 cajas sueltas del living que Nico corre a la pieza del fondo (base en el suelo).
const CAJAS_LIVING: Array[Vector3] = [
	Vector3(-2.05, PB, -6.0), Vector3(-1.5, PB, -5.7), Vector3(-1.45, PB, -7.2),
	Vector3(-0.75, PB, -7.75), Vector3(-1.95, PB, -8.25),
]
const ROT_CAJAS_LIVING: Array[float] = [0.2, -0.3, 0.5, -0.1, 0.35]
## Rótulo de cada una (visual_caja(ROTULOS_CAJAS[i])).
const ROTULOS_CAJAS: Array[String] = ["LOZA", "FOTOS", "ROPA ABUELA", "LIBROS", "COSAS DEL TATA"]
## Donde se dejan: en la pieza del fondo, frente a las pilas (el jugador suelta aquí).
const DESTINO_CAJAS := Vector3(-2.8, PB, -4.1)
## Cómo quedan apiladas contra el muro poniente de la pieza del fondo: [base, rot_y].
## Lejos de la puerta (x -1,3) y de la mesa de costura.
const APILADAS := [
	[Vector3(-3.45, PB, -4.5), PI * 0.5 + 0.04],
	[Vector3(-3.45, PB, -3.9), PI * 0.5 - 0.03],
	[Vector3(-3.45, PB + 0.38, -4.5), PI * 0.5 - 0.07],
	[Vector3(-3.45, PB + 0.38, -3.9), PI * 0.5 + 0.06],
	[Vector3(-3.45, PB + 0.76, -4.48), PI * 0.5 + 0.12],
]

## La banda en la tarima: [posición, rot_y] del baterista (sentado) y de la guitarrista.
## Miran hacia el living y la puerta de la calle (rot ≈ PI mira a -z).
const BANDA_LIVING := [
	[Vector3(-3.0, PB + ALTO_TARIMA, -5.6), PI],
	[Vector3(-1.85, PB + ALTO_TARIMA, -6.4), PI - 0.3],
]
## Por dónde suben y bajan los de la banda: [en el suelo frente al borde, arriba del borde].
## Uno por músico (0 y 1: Picaflores y los mismos lugares de Canaleta; 2 y 3: la Ro y la Coni).
## asistente.gd camina sin cambiar de altura hasta llegar a cada punto: así no van hundidos en
## la tarima ni flotando sobre el piso; solo "suben el escalón" justo en el borde.
const BORDE_BANDA := [
	[Vector3(-2.45, PB, -7.02), Vector3(-2.45, PB + ALTO_TARIMA, -6.88)],
	[Vector3(-1.85, PB, -7.02), Vector3(-1.85, PB + ALTO_TARIMA, -6.88)],
	[Vector3(-3.95, PB, -7.02), Vector3(-3.95, PB + ALTO_TARIMA, -6.88)],
	[Vector3(-2.2, PB, -7.02), Vector3(-2.2, PB + ALTO_TARIMA, -6.88)],
]
## Canaleta Rota (segundo set): [posición, rot_y] del Pelusa (batería, la del Tomi), el Joaco
## (guitarra), la Ro (voz y guitarra, adelante al lado de la escalera) y la Coni (bajo, junto a la
## batería). Los cuatro arriba de la tarima; suben por BORDE_BANDA.
const CANALETA_LIVING := [
	[Vector3(-3.0, PB + ALTO_TARIMA, -5.6), PI],
	[Vector3(-1.85, PB + ALTO_TARIMA, -6.4), PI - 0.3],
	[Vector3(-3.95, PB + ALTO_TARIMA, -6.35), PI + 0.25],
	[Vector3(-2.1, PB + ALTO_TARIMA, -5.7), PI - 0.15],
]
## Donde se dejan los equipos al entrarlos (bombo, ampli, estuche): al borde de la tarima.
const DESTINO_EQUIPOS := Vector3(-2.6, PB, -7.2)

## Público dentro de la casa (separados ~0,6 m, fuera de muros y muebles; verificado con
## tools/captura_mudanza.gd, que avisa ENCERRADA si alguno choca).
## Tres filas frente a la tarima, a ~0,7 m entre sí, y uno junto a la estufa. Queda libre el paso de
## la puerta de la calle a la del pasillo (x ≈ -0,7..0,25) y el pie de la escalera.
const LUGARES_LIVING: Array[Vector3] = [
	Vector3(-3.85, PB, -7.6), Vector3(-3.15, PB, -7.6), Vector3(-2.45, PB, -7.6), Vector3(-1.75, PB, -7.6), Vector3(-1.05, PB, -7.6),
	Vector3(-3.5, PB, -8.25), Vector3(-2.8, PB, -8.25), Vector3(-2.1, PB, -8.25), Vector3(-1.4, PB, -8.25),
	Vector3(-3.85, PB, -8.9), Vector3(-3.15, PB, -8.9), Vector3(-2.45, PB, -8.9), Vector3(-1.75, PB, -8.9),
	Vector3(0.5, PB, -7.55),
]
## En la cocina, pocos y ordenados: una pareja conversando al centro y uno apoyado en el mesón.
## Quedan libres el paso de la puerta del patio (0,8; -0,35) a la del pasillo (0,1; -1,8), la
## franja z ≈ -1 hasta el tablero (3,66; -1,2), el trapero y el balde, la cocina a gas y el refri.
const LUGARES_COCINA: Array[Vector3] = [
	Vector3(1.7, PB, -1.62), Vector3(2.38, PB, -1.55), Vector3(2.95, PB, -2.2),
]
## En el pasillo, pegados a los muros (queda un paso libre de ~0,6 m).
const LUGARES_PASILLO: Array[Vector3] = [
	Vector3(-0.95, PB, -2.0), Vector3(-0.95, PB, -2.55), Vector3(-0.25, PB, -3.95), Vector3(-0.25, PB, -4.55),
]
## La Jauría invitada, en torno a la mesa de la cocina (aparte de LUGARES_COCINA, que son del
## público: antes compartían los tres de atrás y quedaban uno dentro del otro).
const LUGARES_JAURIA_COCINA: Array[Vector3] = [
	Vector3(1.3, PB, -2.68), Vector3(1.98, PB, -2.6), Vector3(2.62, PB, -2.75),
]
## Lo que mira la gente de la cocina: la pareja se mira entre sí (el centro del corro) y el del
## mesón y la Jauría, la mesa con las sopaipillas (contra el muro del fondo).
const CORRO_COCINA := Vector3(2.04, PB + 1.5, -1.58)
const MESA_COCINA := Vector3(1.85, PB + 0.78, -3.4)

## Enchufe de la cocina (en el muro poniente, junto a la puerta del patio).
const ENCHUFE_COCINA := Vector3(0.2, PB + 0.3, -1.0)
## Zapatilla junto al escenario (en el suelo, al lado oriente de la tarima).
const ZAPATILLA_LIVING := Vector3(-1.08, PB, -5.38)
## Por dónde va el alargador (suelo, y = piso): de bajo el enchufe, cruza la puerta al pasillo,
## sigue por el muro oriente del pasillo (rodea la mesita del teléfono), entra al living y llega
## a la zapatilla.
const RUTA_ALARGADOR: Array[Vector3] = [
	Vector3(0.24, PB, -1.0), Vector3(0.24, PB, -1.5), Vector3(-0.08, PB, -1.5),
	Vector3(-0.08, PB, -2.65), Vector3(-0.42, PB, -2.8), Vector3(-0.42, PB, -3.35),
	Vector3(-0.08, PB, -3.5), Vector3(-0.08, PB, -4.75), Vector3(-0.25, PB, -4.9),
	Vector3(-0.25, PB, -5.38), Vector3(-0.92, PB, -5.38),
]

## Trapero apoyado en el muro de la cocina que da al patio, al lado del balde.
const TRAPERO_LUGAR := Vector3(2.55, PB, -0.4)
## Con este giro la punta del palo se apoya en el muro (visual_trapero("apoyado")).
const TRAPERO_ROT_Y := PI

## Zonas del living que se esconden (posiciones de los nodos de casa_chilena.gd `_living()`).
const ESCONDER := [
	[Vector3(-2.95, 0.0, -5.95), Vector3(-0.9, 1.4, -5.2)],  # sofá, cubrecama y carpeta
	[Vector3(-2.6, 0.0, -8.4), Vector3(-0.2, 1.0, -6.6)],  # alfombra y mesa de centro
	[Vector3(-2.1, 0.0, -9.8), Vector3(-0.7, 1.75, -8.8)],  # mueble, tele, antena y su luz
]

const SH_PSX := preload("res://shaders/psx.gdshader")
const SH_CHARCO := preload("res://shaders/psx_charco.gdshader")
const CARTON := Color(0.62, 0.5, 0.33)
const PLUMON := Color(0.07, 0.07, 0.09)
const TAM_CAJA := Vector3(0.5, 0.38, 0.42)

var main: Node3D
var casa  # Detalles_Casa (casa_chilena.gd): se usan sus constructores (_caja, _cilindro, _m_tri...)

var _raiz: Node3D
var _escondidos: Array[Node] = []
var _apiladas := {}
var _escenario: Node3D
var _equipos: Node3D
var _alargador: Node3D
var _ruta_cable: Array[Vector3] = []
var _mat_charco: ShaderMaterial
var _mats := {}
var _tex_diario: ImageTexture


# ================================================================ living

## Deja el living "en mudanza". Se puede llamar más de una vez.
func vaciar_living() -> void:
	_preparar()
	var living: Node3D = casa.get_node_or_null("_gen_casa/Interior/Living")
	if living and _escondidos.is_empty():
		for n in living.get_children():
			if not (n is Node3D):
				continue
			var p: Vector3 = (n as Node3D).position
			for zona in ESCONDER:
				var a: Vector3 = zona[0]
				var b: Vector3 = zona[1]
				if p.x >= a.x and p.x <= b.x and p.y >= a.y and p.y <= b.y and p.z >= a.z and p.z <= b.z:
					_escondidos.append(n)
					break
		for n in _escondidos:
			_mostrar_con_colision(n, false)
	if _raiz.get_node_or_null("Living") != null:
		return
	var l := Node3D.new()
	l.name = "Living"
	_raiz.add_child(l)
	_sofa_envuelto(l)
	_tele_en_caja(l)
	_pilas(l)
	_diarios(l)
	_rotular_cajas_viejas(l)
	_balde(l)


## El sofá, envuelto en frazadas amarradas con cuerda, acostado bajo la escalera.
func _sofa_envuelto(padre: Node3D) -> void:
	var s := Node3D.new()
	s.name = "Sofa_Envuelto"
	s.position = Vector3(-5.15, PB, -6.12)
	padre.add_child(s)
	var largo := 1.45
	casa._caja(s, Vector3(0, 0.41, 0), Vector3(0.8, 0.82, largo), casa._m_tri("tela_lana", Color(0.42, 0.3, 0.22), Vector2(2, 2)), true)
	# Dos frazadas (cada capa 1-2 cm afuera de la anterior: no pelean).
	casa._caja(s, Vector3(0, 0.59, 0), Vector3(0.84, 0.5, largo + 0.04), casa._m_tri("tela_lana", Color(0.55, 0.16, 0.14), Vector2(3, 3)))
	casa._caja(s, Vector3(0, 0.43, -largo * 0.5 + 0.265), Vector3(0.86, 0.86, 0.63), casa._m_tri("cubrecama", Color(0.75, 0.8, 0.95), Vector2(2, 2)))
	# Cuerdas.
	var cuerda: Material = casa._m_color(Color(0.75, 0.68, 0.45))
	for dz in [-0.45, 0.05, 0.5]:
		casa._caja(s, Vector3(0, 0.44, dz), Vector3(0.88, 0.9, 0.03), cuerda)
	# La pata que asoma por abajo.
	casa._caja(s, Vector3(0.3, 0.06, largo * 0.5 + 0.03), Vector3(0.06, 0.06, 0.06), casa._m_tri("madera", Color(0.4, 0.26, 0.15)))


## La tele de tubo dentro de su caja, con las tapas abiertas, donde estaba el mueble.
func _tele_en_caja(padre: Node3D) -> void:
	var t := Node3D.new()
	t.name = "Tele_En_Caja"
	t.position = Vector3(-1.05, PB, -9.4)
	t.rotation.y = 0.06
	padre.add_child(t)
	var tam := Vector3(0.72, 0.42, 0.6)
	_caja_abierta(t, tam, CARTON.darkened(0.05))
	# La tele asoma por arriba, con la pantalla hacia el living.
	var negro: Material = casa._m_color(Color(0.12, 0.11, 0.1))
	casa._caja(t, Vector3(0, 0.012 + 0.25, -0.02), Vector3(0.62, 0.5, 0.48), negro)
	casa._caja(t, Vector3(0, 0.3, 0.23), Vector3(0.48, 0.36, 0.01), casa._m_color(Color(0.16, 0.2, 0.22)))
	# Antena de conejo tirada encima.
	for a in [-0.5, 0.5]:
		casa._cilindro(t, Vector3(a * 0.3, 0.535, -0.05), 0.004, 0.004, 0.45, casa.M_METAL, 3, false, Vector3(PI * 0.5, a, 0))
	var col := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(tam.x, 0.52, tam.z)
	forma.shape = bx
	forma.position = Vector3(0, 0.26, 0)
	col.add_child(forma)
	t.add_child(col)
	_rotulo(t, "TELE  FRÁGIL", Vector3(0, 0.12, tam.z * 0.5 + 0.01), 0.0016, 0.0)
	_cinta(t, Vector3(tam.x * 0.5 + 0.08, 0.0, 0.1))
	_rotulo_suelo_plumon(t, Vector3(tam.x * 0.5 + 0.2, 0.0, 0.22))


## Caja de cartón abierta (piso, cuatro paredes de 1,2 cm y tapas dobladas hacia afuera).
func _caja_abierta(padre: Node3D, tam: Vector3, col: Color) -> void:
	var m: Material = casa._m_color(col)
	var e := 0.012
	casa._caja(padre, Vector3(0, e * 0.5, 0), Vector3(tam.x, e, tam.z), m)
	casa._caja(padre, Vector3(0, tam.y * 0.5, tam.z * 0.5 - e * 0.5), Vector3(tam.x, tam.y, e), m)
	casa._caja(padre, Vector3(0, tam.y * 0.5, -tam.z * 0.5 + e * 0.5), Vector3(tam.x, tam.y, e), m)
	casa._caja(padre, Vector3(tam.x * 0.5 - e * 0.5, tam.y * 0.5, 0), Vector3(e, tam.y, tam.z - e * 2.0), m)
	casa._caja(padre, Vector3(-tam.x * 0.5 + e * 0.5, tam.y * 0.5, 0), Vector3(e, tam.y, tam.z - e * 2.0), m)
	# Tapas: cuelgan hacia afuera desde el borde de arriba, abiertas en distintos ángulos.
	var tapa: Material = casa._m_color(col.lightened(0.06))
	for lado in [-1.0, 1.0]:
		var bis := Node3D.new()
		bis.position = Vector3(0, tam.y, lado * (tam.z * 0.5 + 0.004))
		bis.rotation.x = lado * (1.95 if lado > 0 else 2.2)
		padre.add_child(bis)
		casa._caja(bis, Vector3(0, tam.z * 0.24, 0), Vector3(tam.x - 0.01, tam.z * 0.48, 0.008), tapa)
	for lado in [-1.0, 1.0]:
		var bis := Node3D.new()
		bis.position = Vector3(lado * (tam.x * 0.5 + 0.004), tam.y, 0)
		bis.rotation.z = -lado * (2.05 if lado > 0 else 1.8)
		padre.add_child(bis)
		casa._caja(bis, Vector3(0, tam.x * 0.2, 0), Vector3(0.008, tam.x * 0.4, tam.z - 0.03), tapa)


## Pilas de cajas embaladas: junto a la tele y contra la escalera.
func _pilas(padre: Node3D) -> void:
	# Junto a la tele (donde estaba el mueble), sin tapar la llegada a la escalera.
	_caja_fija(padre, "Caja_Loza", "LOZA", Vector3(-1.74, PB, -9.48), 0.05, "FRÁGIL")
	_caja_fija(padre, "Caja_Cocina", "COCINA", Vector3(-1.72, PB + 0.38, -9.5), -0.1)
	# Contra la escalera: ropa, fotos y la caja del Pato (el director la puede esconder).
	_caja_fija(padre, "Caja_Ropa", "ROPA ABUELA", Vector3(-4.42, PB, -8.12), PI * 0.5 + 0.03)
	_caja_fija(padre, "Caja_Fotos", "FOTOS", Vector3(-4.42, PB, -7.6), PI * 0.5 - 0.05)
	_caja_fija(padre, "Caja_No_Abrir", "NO ABRIR", Vector3(-4.4, PB + 0.38, -8.05), PI * 0.5 - 0.1)
	var pato := _caja_fija(padre, "Caja_Pato", "PATO", Vector3(-4.44, PB + 0.38, -7.6), PI * 0.5 + 0.08, "", Vector3(0.42, 0.3, 0.36))
	_cinta(pato, Vector3(0.0, 0.3, 0.0))
	# Alfombra enrollada, parada contra el muro oriente entre la vitrina y la puerta de la
	# abuela (en el rincón de la calle chocaba con la ventana y tapaba el pie de la escalera).
	var rollo := Node3D.new()
	rollo.name = "Alfombra_Enrollada"
	rollo.position = Vector3(0.7, PB, -8.2)
	rollo.rotation = Vector3(0.04, 0, -0.05)
	padre.add_child(rollo)
	casa._cilindro(rollo, Vector3(0, 0.75, 0), 0.1, 0.1, 1.5, casa._m_tri("alfombra", Color.WHITE, Vector2(2, 2)), 8, true)
	casa._cilindro(rollo, Vector3(0, 0.75, 0), 0.045, 0.045, 1.52, casa._m_color(Color(0.35, 0.22, 0.14)), 8)


## Caja de cartón embalada que queda fija (con colisión). Devuelve el nodo.
func _caja_fija(padre: Node3D, nombre: String, rotulo: String, base: Vector3, rot_y: float, extra := "", tam := TAM_CAJA) -> Node3D:
	var c := visual_caja(rotulo, tam, extra)
	c.name = nombre
	c.position = base
	c.rotation.y = rot_y
	padre.add_child(c)
	var col := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = tam
	forma.shape = bx
	forma.position = Vector3(0, tam.y * 0.5, 0)
	col.add_child(forma)
	c.add_child(col)
	return c


## Diarios para envolver la loza, tirados en el suelo, y bolas de papel.
func _diarios(padre: Node3D) -> void:
	var d := Node3D.new()
	d.name = "Diarios"
	padre.add_child(d)
	# [x, z, rot, capa]: cada capa va 1,2 cm sobre la anterior (y la primera 1,2 cm sobre el piso).
	var hojas := [[-1.35, -8.8, 0.3, 0], [-1.1, -8.95, -0.5, 1], [0.15, -8.6, 1.2, 0],
		[-2.9, -9.25, 0.9, 0], [-2.0, -9.1, -0.2, 0]]
	for h in hojas:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.56, 0.4)
		mi.mesh = pm
		mi.material_override = _mat_diario()
		mi.position = Vector3(h[0], PB + 0.012 + h[3] * 0.012, h[1])
		mi.rotation.y = h[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(mi)
	var papel: Material = casa._m_color(Color(0.82, 0.8, 0.74))
	for b in [Vector3(-0.8, 0, -9.0), Vector3(-0.65, 0, -8.85), Vector3(-2.35, 0, -9.3), Vector3(-1.6, 0, -8.95)]:
		casa._esfera(d, Vector3(b.x, PB + 0.04, b.z), 0.05, papel, Vector3(1.0, 0.8, 0.9))


## Las tres cajas que ya había en el living (casa_chilena.gd) también llevan rótulo.
func _rotular_cajas_viejas(padre: Node3D) -> void:
	var textos := ["VARIOS", "LIVING", "ADORNOS"]
	for k in 3:
		var pos := Vector3(0.55 - 0.285, PB + 0.2 + k * 0.38, -5.55 + (k % 2) * 0.05)
		var l := _rotulo(padre, textos[k], pos, _px(textos[k], 0.42), 0.0)
		l.rotation.y = -PI * 0.5


## Balde con agua junto al trapero.
func _balde(padre: Node3D) -> void:
	var b := Node3D.new()
	b.name = "Balde"
	b.position = Vector3(2.95, PB, -0.48)
	padre.add_child(b)
	casa._cilindro(b, Vector3(0, 0.15, 0), 0.15, 0.12, 0.3, casa._m_color(Color(0.75, 0.15, 0.12)), 10)
	casa._cilindro(b, Vector3(0, 0.27, 0), 0.138, 0.138, 0.02, casa._m_color(Color(0.18, 0.2, 0.2)), 10)
	casa._cilindro(b, Vector3(0, 0.33, 0), 0.006, 0.006, 0.3, casa.M_METAL, 3, false, Vector3(0, 0, PI * 0.5))


# ================================================================ cajas que se cargan

## Caja de cartón de ~0,5 x 0,38 x 0,42 con cinta de embalar y el rótulo a plumón en sus dos
## caras largas y arriba. Base en y = 0 local.
func visual_caja(rotulo: String, tam := TAM_CAJA, extra := "") -> Node3D:
	_preparar()
	var v := Node3D.new()
	v.name = "Caja"
	var h := absi(rotulo.hash())
	var col := CARTON.darkened((h % 7) * 0.02).lerp(Color(0.66, 0.55, 0.38), (h % 3) * 0.15)
	casa._caja(v, Vector3(0, tam.y * 0.5, 0), tam, casa._m_color(col))
	# Cinta de embalar: una banda que da la vuelta por arriba, 1 cm afuera del cartón.
	casa._caja(v, Vector3(0, tam.y * 0.5 + 0.005, 0), Vector3(0.07, tam.y + 0.01, tam.z + 0.02), casa._m_color(Color(0.72, 0.6, 0.38)))
	var px := _px(rotulo, tam.x * 0.8)
	var inclin := ((h % 9) - 4) * 0.02
	for lado in [1.0, -1.0]:
		var l := _rotulo(v, rotulo, Vector3(0, tam.y * 0.55, lado * (tam.z * 0.5 + 0.02)), px, inclin)
		if lado < 0:
			l.rotation.y = PI
		if extra != "":
			var e := _rotulo(v, extra, Vector3(0.12, tam.y * 0.25, lado * (tam.z * 0.5 + 0.02)), 0.0014, -inclin)
			if lado < 0:
				e.rotation.y = PI
	var arriba := _rotulo(v, rotulo, Vector3(-0.1 if rotulo.length() < 8 else 0.0, tam.y + 0.02, 0.05), px * 0.8, 0.0)
	arriba.rotation = Vector3(-PI * 0.5, 0, inclin)
	return v


## Deja la caja i (0..4) apilada en la pieza del fondo, con colisión.
func apilar_caja(i: int) -> void:
	_preparar()
	if i < 0 or i >= APILADAS.size() or _apiladas.has(i):
		return
	var fondo := _raiz.get_node_or_null("Fondo") as Node3D
	if fondo == null:
		fondo = Node3D.new()
		fondo.name = "Fondo"
		_raiz.add_child(fondo)
	var d: Array = APILADAS[i]
	_apiladas[i] = _caja_fija(fondo, "Caja_Apilada_%d" % i, ROTULOS_CAJAS[i], d[0], d[1])


# ================================================================ escenario

## Tarima de cajas de bebida y tablas en el rincón donde estaba el sofá (18 cm de alto).
func armar_escenario() -> void:
	_preparar()
	if _escenario != null:
		return
	_escenario = Node3D.new()
	_escenario.name = "Escenario_Living"
	_raiz.add_child(_escenario)
	var ancho := TARIMA_MAX.x - TARIMA_MIN.x
	var fondo := TARIMA_MAX.y - TARIMA_MIN.y
	var cx := (TARIMA_MIN.x + TARIMA_MAX.x) * 0.5
	var cz := (TARIMA_MIN.y + TARIMA_MAX.y) * 0.5
	# Cajas de bebida plásticas (sin marca) como patas.
	var colores := [Color(0.7, 0.12, 0.1), Color(0.85, 0.65, 0.1), Color(0.15, 0.4, 0.2), Color(0.7, 0.12, 0.1), Color(0.15, 0.3, 0.6), Color(0.85, 0.65, 0.1)]
	var k := 0
	for fx in [0.08, 0.3, 0.5, 0.7, 0.92]:
		for fz in [0.18, 0.82]:
			var p := Vector3(TARIMA_MIN.x + ancho * fx, PB + 0.075, TARIMA_MIN.y + fondo * fz)
			casa._caja(_escenario, p, Vector3(0.4, 0.15, 0.3), casa._m_color(colores[k % colores.size()]), false, Vector3(0, (k % 3 - 1) * 0.06, 0))
			# Asas de la caja (huecos oscuros en los costados largos).
			for lado in [-1.0, 1.0]:
				casa._caja(_escenario, p + Vector3(0, 0.03, lado * 0.155).rotated(Vector3.UP, (k % 3 - 1) * 0.06), Vector3(0.14, 0.04, 0.012), casa._m_color(Color(0.05, 0.05, 0.05)), false, Vector3(0, (k % 3 - 1) * 0.06, 0))
			k += 1
	# Tablas de encima (separadas 2,5 cm entre sí).
	var n := 5
	var ancho_tabla := (fondo - 0.025 * (n - 1)) / n
	for i in n:
		var z := TARIMA_MIN.y + ancho_tabla * 0.5 + i * (ancho_tabla + 0.025)
		var tono := Color(0.62, 0.47, 0.32).darkened((i % 3) * 0.08)
		casa._caja(_escenario, Vector3(cx + (i % 2) * 0.02 - 0.01, PB + 0.15 + 0.015, z), Vector3(ancho, 0.03, ancho_tabla), casa._m_tri("madera", tono))
	# Alfombra vieja bajo la batería (1 cm sobre las tablas).
	casa._caja(_escenario, Vector3(BANDA_LIVING[0][0].x, PB + ALTO_TARIMA + 0.015, cz), Vector3(1.2, 0.01, fondo - 0.1), casa._m_tri("alfombra", Color(0.8, 0.7, 0.7), Vector2(0.5, 0.71)))
	# Colisión: un solo bloque.
	var col := StaticBody3D.new()
	col.name = "Colision_Tarima"
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(ancho, ALTO_TARIMA, fondo)
	forma.shape = bx
	col.add_child(forma)
	col.position = Vector3(cx, PB + ALTO_TARIMA * 0.5, cz)
	_escenario.add_child(col)
	_rampa_tarima()


## Dos tablas inclinadas en el costado oriente para subir a la tarima (con ellas entraron el
## bombo), y su colisión: una rampa con la misma pendiente que sigue 8 cm bajo el piso.
func _rampa_tarima() -> void:
	var ang := atan2(ALTO_TARIMA, RAMPA_LARGO)
	var largo := Vector2(RAMPA_LARGO, ALTO_TARIMA).length()
	var normal := Vector3(sin(ang), cos(ang), 0.0)
	var bajada := Vector3(cos(ang), -sin(ang), 0.0)  # a lo largo de la tabla, hacia el suelo
	var arriba := Vector3(TARIMA_MAX.x, PB + ALTO_TARIMA, RAMPA_Z)  # borde alto, sobre las tablas
	var medio := arriba + bajada * largo * 0.5
	var ancho_tabla := (RAMPA_ANCHO - 0.02) * 0.5
	for k in 2:
		var dz := (k - 0.5) * (ancho_tabla + 0.02)
		casa._caja(_escenario, medio - normal * 0.0125 + Vector3(0, 0, dz), Vector3(largo, 0.025, ancho_tabla),
			casa._m_tri("madera", Color(0.58, 0.44, 0.3).darkened(k * 0.1)), false, Vector3(0, 0, -ang))
	var rampa := StaticBody3D.new()
	rampa.name = "Rampa_Tarima"
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(largo + 0.08, 0.1, RAMPA_ANCHO)
	forma.shape = bx
	rampa.add_child(forma)
	rampa.position = medio + bajada * 0.04 - normal * 0.05
	rampa.rotation.z = -ang
	_escenario.add_child(rampa)


## Ruta de un músico (k: su borde en BORDE_BANDA) para subir a su lugar o bajar al borde. Sin
## destino, sube al lugar de los Picaflores (BANDA_LIVING).
func ruta_tarima(k: int, subir: bool, destino = null) -> Array:
	var borde: Array = BORDE_BANDA[k]
	if subir:
		return [borde[0], borde[1], destino if destino != null else BANDA_LIVING[k][0]]
	return [borde[1], borde[0]]


## Batería chica, ampli de guitarra y su cable a la zapatilla, sobre la tarima.
## El director lo llama cuando los equipos ya están entrados (llama antes a armar_escenario).
func armar_equipos() -> void:
	_preparar()
	if _equipos != null:
		return
	_equipos = Node3D.new()
	_equipos.name = "Equipos_Living"
	_raiz.add_child(_equipos)
	var sup := PB + ALTO_TARIMA
	# Batería, en el marco del baterista (+z local = hacia donde mira).
	var b := Node3D.new()
	b.name = "Bateria_Living"
	b.position = BANDA_LIVING[0][0]
	b.rotation.y = BANDA_LIVING[0][1]
	_equipos.add_child(b)
	var rojo: Material = casa._m_color(Color(0.55, 0.08, 0.1))
	var parche: Material = casa._m_color(Color(0.92, 0.9, 0.85))
	var metal: Material = casa.M_METAL
	var dorado: Material = casa._m_color(Color(0.8, 0.65, 0.3))
	# Banqueta.
	casa._cilindro(b, Vector3(0, 0.22, -0.05), 0.02, 0.02, 0.44, metal, 5)
	casa._cilindro(b, Vector3(0, 0.46, -0.05), 0.17, 0.17, 0.06, casa._m_color(Color(0.1, 0.1, 0.1)), 10)
	# Bombo con su parche delantero.
	casa._cilindro(b, Vector3(0, 0.25, 0.8), 0.24, 0.24, 0.36, rojo, 12, true, Vector3(PI * 0.5, 0, 0))
	casa._cilindro(b, Vector3(0, 0.25, 0.985), 0.23, 0.23, 0.012, parche, 12, false, Vector3(PI * 0.5, 0, 0))
	# Caja, tom sobre el bombo, tom de piso y atril del hi-hat.
	casa._cilindro(b, Vector3(0.24, 0.62, 0.42), 0.17, 0.17, 0.14, parche, 12, false, Vector3(0.12, 0, 0))
	casa._cilindro(b, Vector3(0.24, 0.3, 0.42), 0.012, 0.012, 0.6, metal, 4)
	casa._cilindro(b, Vector3(0.0, 0.62, 0.72), 0.14, 0.14, 0.16, rojo, 12, false, Vector3(0.35, 0, 0))
	casa._cilindro(b, Vector3(-0.4, 0.27, 0.42), 0.18, 0.18, 0.4, rojo, 12)
	casa._cilindro(b, Vector3(-0.4, 0.475, 0.42), 0.17, 0.17, 0.012, parche, 12)
	casa._cilindro(b, Vector3(0.46, 0.4, 0.5), 0.012, 0.012, 0.8, metal, 4)
	casa._cilindro(b, Vector3(0.46, 0.8, 0.5), 0.16, 0.14, 0.02, dorado, 12)
	casa._cilindro(b, Vector3(0.46, 0.84, 0.5), 0.14, 0.16, 0.02, dorado, 12)
	# Platillo (crash).
	casa._cilindro(b, Vector3(-0.38, 0.55, 0.78), 0.012, 0.012, 1.1, metal, 4)
	casa._cilindro(b, Vector3(-0.38, 1.1, 0.78), 0.2, 0.2, 0.012, dorado, 14, false, Vector3(0.25, 0, -0.2))
	# Ampli de guitarra detrás de la guitarrista, mirando al público.
	var a := Node3D.new()
	a.name = "Ampli_Living"
	a.position = Vector3(-1.62, sup, -5.45)
	a.rotation.y = PI - 0.2
	_equipos.add_child(a)
	casa._caja(a, Vector3(0, 0.22, 0), Vector3(0.48, 0.44, 0.26), casa._m_tri("tela_cuero", Color(0.12, 0.12, 0.12), Vector2(3, 3)), true)
	casa._caja(a, Vector3(0, 0.18, 0.135), Vector3(0.4, 0.26, 0.012), casa._m_tri("tela_jeans", Color(0.35, 0.33, 0.3), Vector2(4, 4)))
	casa._caja(a, Vector3(0, 0.39, 0.135), Vector3(0.4, 0.05, 0.012), casa._m_color(Color(0.75, 0.72, 0.65)))
	for i in 4:
		casa._cilindro(a, Vector3(-0.14 + i * 0.08, 0.39, 0.15), 0.012, 0.012, 0.02, casa._m_color(Color(0.1, 0.1, 0.1)), 6, false, Vector3(PI * 0.5, 0, 0))
	casa._caja(a, Vector3(0, 0.455, 0), Vector3(0.18, 0.025, 0.04), casa._m_color(Color(0.1, 0.1, 0.1)))
	# Estuche vacío, parado contra el muro al oriente de la puerta del pasillo (fuera del paso).
	var e := Node3D.new()
	e.name = "Estuche_Living"
	e.position = Vector3(0.06, PB, -5.3)
	e.rotation = Vector3(-0.08, 0.05, 0)
	_equipos.add_child(e)
	var negro: Material = casa._m_color(Color(0.1, 0.09, 0.08))
	casa._caja(e, Vector3(0, 0.5, 0), Vector3(0.34, 1.0, 0.11), negro)
	casa._caja(e, Vector3(0, 0.5, -0.06), Vector3(0.36, 1.02, 0.01), casa._m_color(Color(0.16, 0.15, 0.14)))
	casa._caja(e, Vector3(0.18, 0.62, 0), Vector3(0.03, 0.14, 0.03), casa._m_color(Color(0.25, 0.2, 0.15)))
	# Cable del ampli a la zapatilla (sube por el borde de la tarima).
	var c := [ZAPATILLA_LIVING + Vector3(-0.1, ALTO_CABLE, 0.0), Vector3(-1.27, PB + ALTO_CABLE, -5.4),
		Vector3(-1.3, sup + ALTO_CABLE, -5.42), Vector3(-1.44, sup + ALTO_CABLE, -5.44)]
	_cable(_equipos, c, Color(0.06, 0.06, 0.07), false)


## Lo que trae Canaleta Rota: el ampli de la Ro arriba del sofá envuelto (bajo la escalera,
## "¿hay un sofá ahí adentro?") y el bombo del Pelusa con el tarro de pintura, acostado debajo de
## la escalera. Sin colisión: bajo la escalera el jugador no cabe. Llamarlo otra vez no hace nada.
func armar_canaleta() -> void:
	_preparar()
	if _raiz.get_node_or_null("Canaleta") != null:
		return
	var c := Node3D.new()
	c.name = "Canaleta"
	_raiz.add_child(c)
	# El ampli: 1 cm sobre lo más alto del sofá envuelto (las cuerdas, a 0,89 m), mirando al living.
	var a := Node3D.new()
	a.name = "Ampli_Ro"
	a.position = Vector3(-5.1, PB + 0.9, -6.0)
	a.rotation.y = PI * 0.5 - 0.15
	c.add_child(a)
	casa._caja(a, Vector3(0, 0.21, 0), Vector3(0.5, 0.42, 0.26), casa._m_tri("tela_cuero", Color(0.35, 0.2, 0.12), Vector2(3, 3)))
	casa._caja(a, Vector3(0, 0.17, 0.135), Vector3(0.42, 0.25, 0.012), casa._m_tri("tela_jeans", Color(0.6, 0.55, 0.45), Vector2(4, 4)))
	casa._caja(a, Vector3(0, 0.375, 0.135), Vector3(0.42, 0.05, 0.012), casa._m_color(Color(0.85, 0.8, 0.65)))
	for i in 3:
		casa._cilindro(a, Vector3(-0.12 + i * 0.08, 0.375, 0.15), 0.012, 0.012, 0.02, casa._m_color(Color(0.1, 0.1, 0.1)), 6, false, Vector3(PI * 0.5, 0, 0))
	# Una bolsa de basura todavía amarrada encima (así lo entraron, por la lluvia).
	casa._esfera(a, Vector3(0.1, 0.45, -0.02), 0.09, casa._m_color(Color(0.06, 0.06, 0.07)), Vector3(1.4, 0.4, 1.0))
	var r := _rotulo(a, "CANALETA ROTA", Vector3(0, 0.3, 0.145), 0.0012, 0.03)
	r.modulate = Color(0.9, 0.85, 0.7)
	# El bombo del Pelusa, acostado bajo la escalera, con el tarro de pintura adentro.
	var b := Node3D.new()
	b.name = "Bombo_Pelusa"
	b.position = Vector3(-5.2, PB, -7.3)
	b.rotation.y = 0.25
	c.add_child(b)
	casa._cilindro(b, Vector3(0, 0.27, 0), 0.26, 0.26, 0.38, casa._m_color(Color(0.15, 0.25, 0.5)), 12, false, Vector3(PI * 0.5, 0, 0))
	casa._cilindro(b, Vector3(0, 0.27, 0.2), 0.245, 0.245, 0.012, casa._m_color(Color(0.92, 0.9, 0.85)), 12, false, Vector3(PI * 0.5, 0, 0))
	casa._cilindro(b, Vector3(0.0, 0.13, 0.33), 0.09, 0.09, 0.17, casa._m_color(Color(0.75, 0.75, 0.7)), 10, false, Vector3(PI * 0.5, 0, 0))
	casa._cilindro(b, Vector3(0.0, 0.13, 0.42), 0.092, 0.092, 0.012, casa._m_color(Color(0.3, 0.55, 0.75)), 10, false, Vector3(PI * 0.5, 0, 0))


# ================================================================ alargador

## Hacia dónde mira el público según su lugar en la casa: en el living, a la banda; en el
## pasillo, hacia el living (de ahí viene la música); en la cocina, al corro o a la mesa.
func mirar_desde(lugar: Vector3) -> Vector3:
	if lugar.x > 0.15 and lugar.z > -4.0:
		return CORRO_COCINA if lugar.z > -2.0 else MESA_COCINA
	if lugar.z > -5.0:
		return Vector3(-0.6, PB, -5.6)
	return (BANDA_LIVING[0][0] + BANDA_LIVING[1][0]) * 0.5 + Vector3(0, 1.0, 0)


## Tiende el alargador por el suelo, del enchufe de la cocina a la zapatilla del escenario.
## nuevo = negro; viejo = naranjo, parchado con cinta aislante y con la punta quemada.
## Sin colisión. Llamarlo otra vez reemplaza el anterior.
func tender_alargador(nuevo: bool) -> void:
	_preparar()
	quitar_alargador()
	_alargador = Node3D.new()
	_alargador.name = "Alargador_Living"
	_raiz.add_child(_alargador)
	var color := Color(0.06, 0.06, 0.07) if nuevo else Color(0.95, 0.42, 0.08)
	# Enchufe en el muro y el enchufe macho puesto.
	casa._caja(_alargador, ENCHUFE_COCINA + Vector3(0.006, 0, 0), Vector3(0.012, 0.12, 0.08), casa._m_color(Color(0.9, 0.88, 0.82)))
	casa._caja(_alargador, ENCHUFE_COCINA + Vector3(0.035, 0, 0), Vector3(0.04, 0.05, 0.04), casa._m_color(color.darkened(0.2)))
	# Puntos del cable: baja por el muro y sigue la ruta, con un poco de vaivén.
	var puntos: Array[Vector3] = [ENCHUFE_COCINA + Vector3(0.05, -0.01, 0), Vector3(0.24, PB + 0.15, -1.0)]
	_ruta_cable.clear()
	for i in RUTA_ALARGADOR.size():
		var p: Vector3 = RUTA_ALARGADOR[i]
		puntos.append(p + Vector3(0, ALTO_CABLE, 0))
		_ruta_cable.append(p)
		if i + 1 < RUTA_ALARGADOR.size():
			var q: Vector3 = RUTA_ALARGADOR[i + 1]
			var d := q - p
			if d.length() > 0.6:
				var lado := Vector3(-d.z, 0, d.x).normalized() * (0.025 if i % 2 == 0 else -0.02)
				puntos.append(p.lerp(q, 0.5) + lado + Vector3(0, ALTO_CABLE, 0))
	puntos.append(ZAPATILLA_LIVING + Vector3(0.16, ALTO_CABLE, 0))
	_cable(_alargador, puntos, color, not nuevo)
	# Zapatilla con cuatro enchufes y su interruptor.
	var z := Node3D.new()
	z.name = "Zapatilla"
	z.position = ZAPATILLA_LIVING
	_alargador.add_child(z)
	var cuerpo := Color(0.92, 0.92, 0.9) if nuevo else Color(0.82, 0.76, 0.6)
	casa._caja(z, Vector3(0, 0.02, 0), Vector3(0.3, 0.04, 0.06), casa._m_color(cuerpo))
	for i in 4:
		casa._caja(z, Vector3(-0.1 + i * 0.06, 0.045, 0), Vector3(0.03, 0.01, 0.03), casa._m_color(Color(0.15, 0.15, 0.15)))
	casa._caja(z, Vector3(0.125, 0.045, 0), Vector3(0.025, 0.01, 0.025), casa._m_color(Color(0.9, 0.15, 0.1), 0.8))
	if not nuevo:
		# La punta quemada: tiznado negro junto a la zapatilla.
		casa._cilindro(_alargador, ZAPATILLA_LIVING + Vector3(0.2, ALTO_CABLE, 0), 0.011, 0.011, 0.07, casa._m_color(Color(0.08, 0.06, 0.05)), 6, false, Vector3(0, 0, PI * 0.5))


func quitar_alargador() -> void:
	if _alargador != null:
		_alargador.queue_free()
		_alargador = null
	_ruta_cable.clear()


## Cable redondo (6 lados, radio 9 mm) por una lista de puntos; esferas en las uniones para que
## no queden muescas. Sin colisión ni sombra. cinta: parches de cinta aislante negra.
func _cable(padre: Node3D, puntos: Array, color: Color, cinta: bool) -> void:
	var m := _m_cable(color)
	var negro := _m_cable(Color(0.03, 0.03, 0.03))
	var r := 0.009
	for i in puntos.size() - 1:
		var a: Vector3 = puntos[i]
		var b: Vector3 = puntos[i + 1]
		var largo := a.distance_to(b)
		if largo < 0.005:
			continue
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = largo
		cm.radial_segments = 6
		cm.rings = 1
		mi.mesh = cm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(mi)
		mi.global_transform = Transform3D(_base_hacia(b - a), (a + b) * 0.5)
		var u := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r * 1.15
		sm.height = r * 2.3
		sm.radial_segments = 6
		sm.rings = 3
		u.mesh = sm
		u.material_override = m
		u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(u)
		u.global_position = b
		if cinta and i % 3 == 1 and largo > 0.3:
			var c := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = r + 0.0035
			cc.bottom_radius = r + 0.0035
			cc.height = 0.05
			cc.radial_segments = 6
			cc.rings = 1
			c.mesh = cc
			c.material_override = negro
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			padre.add_child(c)
			c.global_transform = Transform3D(_base_hacia(b - a), a.lerp(b, 0.4))


## Base cuyo eje Y apunta en la dirección d (los cilindros van a lo largo de Y).
func _base_hacia(d: Vector3) -> Basis:
	var y := d.normalized()
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


func _m_cable(col: Color) -> Material:
	var clave := "cable%s" % col
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = SH_PSX
		m.set_shader_parameter("color_base", col)
		_mats[clave] = m
	return _mats[clave]


# ================================================================ charcos y trapero

## Charco de agua: calcomanía oscura y brillante 2 cm sobre el suelo (pos.y = altura del piso).
## Propiedades: tam (0..1, el tamaño actual), velocidad (tam por segundo, crece solo), radio
## (metros, el radio con tam = 1). Métodos: crecer(cuanto), secar(duracion) -> se achica y se
## borra (señal `seco`), toca(punto) -> bool, radio_actual(). Está en el grupo "charcos".
func crear_charco(pos: Vector3, radio := 0.45, tam_inicial := 0.15, velocidad := 0.0) -> Node3D:
	_preparar()
	if _mat_charco == null:
		_mat_charco = ShaderMaterial.new()
		_mat_charco.shader = SH_CHARCO
	var c := Charco.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radio * 2.0, radio * 2.0)
	c.mesh = pm
	c.material_override = _mat_charco
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.radio = radio
	c.velocidad = velocidad
	c.position = pos + Vector3(0, 0.02, 0)
	c.rotation.y = fmod(absf(pos.x * 7.3 + pos.z * 3.1), TAU)
	c.add_to_group("charcos")
	_raiz.add_child(c)
	c.set_instance_shader_parameter("semilla", fmod(absf(pos.x * 1.7 + pos.z * 2.9), 1.0))
	c.tam = tam_inicial
	return c


## ¿El charco (ya crecido) toca el alargador tendido?
func charco_toca_cable(charco: Node3D) -> bool:
	if _ruta_cable.size() < 2 or not is_instance_valid(charco) or not charco.has_method("radio_actual"):
		return false
	var r: float = charco.radio_actual()
	var c := Vector2(charco.global_position.x, charco.global_position.z)
	for i in _ruta_cable.size() - 1:
		var a := Vector2(_ruta_cable[i].x, _ruta_cable[i].z)
		var b := Vector2(_ruta_cable[i + 1].x, _ruta_cable[i + 1].z)
		var p := Geometry2D.get_closest_point_to_segment(c, a, b)
		if p.distance_to(c) < r:
			return true
	return false


## Punto del alargador (en el suelo) a una fracción t (0..1) del largo: para poner charcos encima.
func punto_del_cable(t: float) -> Vector3:
	var ruta := RUTA_ALARGADOR
	var total := 0.0
	for i in ruta.size() - 1:
		total += ruta[i].distance_to(ruta[i + 1])
	var meta := clampf(t, 0.0, 1.0) * total
	for i in ruta.size() - 1:
		var l := ruta[i].distance_to(ruta[i + 1])
		if meta <= l:
			return ruta[i].lerp(ruta[i + 1], meta / maxf(l, 0.001))
		meta -= l
	return ruta[ruta.size() - 1]


## Trapero: palo de madera y mopa de tiras grises. modo:
## "apoyado": parado y un poco inclinado hacia -z local (con TRAPERO_ROT_Y se apoya en el muro);
## "mano": para jugador.tomar(v) (no pesado): el palo cruza la pantalla y la mopa queda abajo, adelante;
## "suelo": tirado en el suelo.
func visual_trapero(modo := "apoyado") -> Node3D:
	_preparar()
	var v := Node3D.new()
	v.name = "Trapero"
	var t := Node3D.new()
	v.add_child(t)
	var madera: Material = casa._m_tri("madera", Color(0.72, 0.55, 0.35))
	casa._cilindro(t, Vector3(0, 0.78, 0), 0.014, 0.014, 1.3, madera, 6)
	casa._cilindro(t, Vector3(0, 1.43, 0), 0.018, 0.016, 0.04, casa._m_color(Color(0.15, 0.35, 0.7)), 6)
	casa._cilindro(t, Vector3(0, 0.21, 0), 0.03, 0.05, 0.07, casa._m_color(Color(0.15, 0.35, 0.7)), 8)
	# Tiras de la mopa, abiertas hacia abajo (gris; más oscuras en la punta, mojadas).
	var gris: Material = casa._m_tri("tela_algodon", Color(0.62, 0.62, 0.6), Vector2(4, 4))
	var mojado: Material = casa._m_color(Color(0.35, 0.36, 0.36))
	for i in 14:
		var ang := i * TAU / 14.0
		var piv := Node3D.new()
		piv.position = Vector3(cos(ang) * 0.035, 0.2, sin(ang) * 0.035)
		piv.rotation = Vector3(0, -ang, 0)
		t.add_child(piv)
		var tira := Node3D.new()
		tira.rotation.z = 0.25 + (i % 3) * 0.12
		piv.add_child(tira)
		casa._caja(tira, Vector3(0, -0.09, 0), Vector3(0.014, 0.18, 0.04), gris)
		casa._caja(tira, Vector3(0, -0.2, 0), Vector3(0.015, 0.05, 0.041), mojado)
	match modo:
		"mano":
			# Para jugador.tomar() (mano en (0,22; -0,3; -0,5) de la cámara, girada en PI): el palo
			# cruza en diagonal desde abajo a la derecha y la mopa queda abajo al centro, adelante,
			# dentro de la pantalla. El origen es la mano; se agarra a 1,1 m de la mopa.
			var agarre := Vector3(-0.08, -0.05, -0.05)
			var dir := Vector3(0.25, -0.4, 0.85).normalized()
			t.transform = Transform3D(_base_hacia(-dir), agarre + dir * 1.1)
		"suelo":
			t.rotation.z = PI * 0.5
			t.position = Vector3(0.75, 0.05, 0)
		_:
			t.rotation.x = -0.12
	return v


# ================================================================ restaurar

## Deshace todo: vuelven los muebles del living y se borra lo agregado.
func restaurar() -> void:
	for n in _escondidos:
		if is_instance_valid(n):
			_mostrar_con_colision(n, true)
	_escondidos.clear()
	if _raiz != null and is_instance_valid(_raiz):
		_raiz.queue_free()
	_raiz = null
	_escenario = null
	_equipos = null
	_alargador = null
	_ruta_cable.clear()
	_apiladas.clear()


# ================================================================ apoyo

func _preparar() -> void:
	if casa == null:
		casa = main.get_node("Detalles_Casa")
	if _raiz == null or not is_instance_valid(_raiz):
		_raiz = Node3D.new()
		_raiz.name = "Mudanza"
		main.add_child(_raiz)


## Esconde o muestra un prop junto con su colisión (copia de juego.gd): un prop escondido no
## puede quedar como bloque invisible.
func _mostrar_con_colision(nodo: Node, si: bool) -> void:
	if nodo == null:
		return
	if nodo is Node3D:
		(nodo as Node3D).visible = si
	for c in nodo.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", not si)
	if nodo is CollisionShape3D:
		(nodo as CollisionShape3D).set_deferred("disabled", not si)
	var csgs := nodo.find_children("*", "CSGShape3D", true, false)
	if nodo is CSGShape3D:
		csgs.append(nodo)
	for c in csgs:
		var csg := c as CSGShape3D
		if not csg.has_meta("chocaba"):
			csg.set_meta("chocaba", csg.use_collision)
		if csg.get_meta("chocaba"):
			csg.use_collision = si


## Rótulo a plumón (Label3D chico, iluminado por la escena). Va 1-2 cm afuera de la cara.
func _rotulo(padre: Node3D, texto: String, pos: Vector3, tam: float, inclin: float) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.pixel_size = tam
	l.font_size = 32
	l.outline_size = 0
	l.modulate = PLUMON
	l.shaded = true
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.position = pos
	l.rotation.z = inclin
	padre.add_child(l)
	return l


## Tamaño de pixel para que el texto quepa en `ancho` metros.
func _px(texto: String, ancho: float) -> float:
	return clampf(ancho / (maxf(texto.length(), 1) * 0.6 * 32.0), 0.0012, 0.0026)


## Rollo de cinta de embalar acostado (base en pos).
func _cinta(padre: Node3D, pos: Vector3) -> void:
	casa._cilindro(padre, pos + Vector3(0, 0.024, 0), 0.055, 0.055, 0.048, casa._m_color(Color(0.78, 0.66, 0.42)), 10)
	casa._cilindro(padre, pos + Vector3(0, 0.024, 0), 0.036, 0.036, 0.068, casa._m_color(Color(0.5, 0.38, 0.24)), 8)


## Plumón tirado en el suelo.
func _rotulo_suelo_plumon(padre: Node3D, pos: Vector3) -> void:
	casa._cilindro(padre, pos + Vector3(0, 0.01, 0), 0.01, 0.01, 0.13, casa._m_color(Color(0.1, 0.1, 0.12)), 6, false, Vector3(PI * 0.5, 0.7, 0))


## Material de diario: textura generada aquí (titular, foto y columnas grises).
func _mat_diario() -> Material:
	if _mats.has("diario"):
		return _mats["diario"]
	var img := Image.create(48, 36, false, Image.FORMAT_RGB8)
	img.fill(Color(0.84, 0.83, 0.78))
	var tinta := Color(0.2, 0.2, 0.22)
	var gris := Color(0.55, 0.55, 0.55)
	for x in range(3, 45):
		for y in range(2, 6):
			if (x + y) % 7 != 0:
				img.set_pixel(x, y, tinta)
	for x in range(3, 19):
		for y in range(8, 20):
			img.set_pixel(x, y, Color(0.38, 0.38, 0.4).lerp(Color(0.6, 0.6, 0.6), float((x * 3 + y * 5) % 7) / 7.0))
	for col in [[21, 32], [34, 45], [3, 19]]:
		for y in range(8 if col[0] != 3 else 22, 34, 2):
			for x in range(col[0], col[1]):
				if (x * 7 + y * 3) % 11 != 0:
					img.set_pixel(x, y, gris)
	img.generate_mipmaps()
	_tex_diario = ImageTexture.create_from_image(img)
	var m := ShaderMaterial.new()
	m.shader = SH_PSX
	m.set_shader_parameter("textura", _tex_diario)
	_mats["diario"] = m
	return m


## Charco que crece y se seca.
class Charco extends MeshInstance3D:
	signal seco
	var radio := 0.45
	var velocidad := 0.0
	var secando := false
	var tam := 0.0:
		set(v):
			tam = clampf(v, 0.0, 1.0)
			set_instance_shader_parameter("tam", tam)

	func _process(delta: float) -> void:
		if velocidad > 0.0 and not secando and tam < 1.0:
			tam = tam + velocidad * delta

	func crecer(cuanto: float) -> void:
		if not secando:
			tam = tam + cuanto

	## Radio del agua en metros (el borde con dither no cuenta).
	func radio_actual() -> float:
		return radio * tam * 0.8

	func toca(punto: Vector3) -> bool:
		return Vector2(punto.x - global_position.x, punto.z - global_position.z).length() < radio_actual()

	## Se achica rápido (Nico pasa el trapero) y se borra.
	func secar(duracion := 0.6) -> void:
		if secando:
			return
		secando = true
		var tw := create_tween()
		tw.tween_property(self, "tam", 0.0, duracion).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		await tw.finished
		seco.emit()
		queue_free()
