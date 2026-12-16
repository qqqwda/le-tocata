extends SceneTree
## Fotos del interior de la casa para revisarla: cada pieza mirando a sus cuatro muros, la
## escalera desde abajo y desde arriba, y el segundo piso.
## Uso: godot --path . --resolution 640x480 -s res://tools/captura_casa.gd -- [noche=1|2] [salida=capturas/casa_n1] [solo=living,escalera]
##   [fase=tarde|tocata|apagon] (solo Noche 2)
## Noche 1: abre la tocata (atajo, no guarda). Noche 2: la casa en mudanza en la fase pedida:
##   tarde: recién despierto, la casa con las cajas sueltas y la abuela.
##   tocata (por defecto): la tocata llena (entran todos los lugares del living, el pasillo y la
##     cocina, y la Jauría invitada a la cocina).
##   apagon: lo mismo, después del corte de luz (velas, la linterna y Don Lucho en la puerta).
## Antes de las fotos revisa a cada persona de la casa: imprime ENCERRADA si está metida en un muro
## o un mueble (capa 1), ATASCADA si no llegó a su lugar, y MIRA con lo que mira cada una de la
## cocina. Termina con "CASA GENTE OK" o "CASA GENTE CON PROBLEMAS: n".
## Usa una cámara propia (el jugador queda quieto) y esconde la interfaz.

const PB := 0.42
const P2 := 3.22
const OJO := 1.6

## Piezas: [centro x, z, ancho x, largo z, piso]. Se fotografían sus cuatro muros.
const PIEZAS := {
	"living": [-1.45, -7.5, 4.7, 4.6, PB],
	"abuela": [2.45, -7.0, 2.7, 5.6, PB],
	"pasillo": [-0.6, -2.6, 1.2, 4.8, PB],
	"bano": [-2.6, -1.3, 2.4, 2.2, PB],
	"fondo": [-2.6, -3.8, 2.4, 2.4, PB],
	"cocina": [2.0, -2.1, 3.6, 3.8, PB],
	"nico": [-1.4, -7.6, 2.8, 4.4, P2],
	"pato": [-1.9, -2.15, 3.8, 3.9, P2],
}
## Vistas sueltas: [desde, hacia] (posición de la cámara y punto que mira).
const VISTAS := {
	"escalera_abajo": [Vector3(-0.6, 2.0, -9.4), Vector3(-3.35, 1.6, -6.4)],
	"escalera_pie": [Vector3(-2.2, 1.9, -9.5), Vector3(-3.35, 2.6, -5.4)],
	"escalera_lado": [Vector3(-0.4, 1.8, -6.2), Vector3(-3.6, 2.2, -6.6)],
	"escalera_subiendo": [Vector3(-3.35, 3.2, -7.2), Vector3(-3.35, 4.4, -4.6)],
	"escalera_arriba": [Vector3(-2.3, 4.85, -4.5), Vector3(-3.35, 2.6, -7.6)],
	"escalera_bajando": [Vector3(-3.35, 4.85, -4.55), Vector3(-3.35, 2.2, -8.2)],
	"llegada_arriba": [Vector3(-3.5, 4.85, -4.75), Vector3(0.0, 4.2, -4.775)],
	"techo_living": [Vector3(-1.2, 1.4, -8.2), Vector3(-2.8, 3.0, -5.6)],
	"techo_fondo": [Vector3(-1.8, 1.5, -2.9), Vector3(-3.3, 3.0, -4.7)],
	"pasillo_arriba": [Vector3(-0.3, 4.85, -4.8), Vector3(-3.8, 3.9, -5.0)],
	"pasillo_arriba_nico": [Vector3(-2.0, 4.85, -3.2), Vector3(-2.0, 4.2, -8.0)],
	"puerta_calle": [Vector3(0.0, 2.0, -6.0), Vector3(0.0, 1.6, -10.0)],
	# La gente de la cocina: desde la puerta del patio, desde la del pasillo y desde la mesa.
	"cocina_gente_patio": [Vector3(0.9, 2.0, -0.4), Vector3(2.2, 1.2, -2.2)],
	"cocina_gente_pasillo": [Vector3(0.4, 2.0, -1.9), Vector3(2.6, 1.2, -1.4)],
	"cocina_gente_mesa": [Vector3(1.4, 2.0, -3.6), Vector3(2.1, 1.2, -1.2)],
	"living_gente": [Vector3(0.3, 2.1, -9.3), Vector3(-1.6, 1.0, -6.6)],
}
## La casa (planta baja y alta): solo se revisa a la gente que está adentro.
const CASA_MIN := Vector2(-4.0, -9.9)
const CASA_MAX := Vector2(3.9, 0.0)
## Las piezas de la planta baja que se fotografían en las fases de la Noche 2 (con gente).
const PIEZAS_N2 := ["living", "pasillo", "cocina", "abuela", "fondo"]

var _cam: Camera3D


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var args := {"noche": "1", "salida": "", "solo": "", "fase": "tocata"}
	for arg in OS.get_cmdline_user_args():
		var partes := arg.split("=", true, 1)
		if partes.size() == 2:
			args[partes[0]] = partes[1]
	var noche := int(args["noche"])
	var fase: String = args["fase"]
	var salida: String = args["salida"]
	if salida == "":
		salida = "capturas/casa_n1" if noche == 1 else "capturas/casa_n2_" + fase
	var ruta := ProjectSettings.globalize_path("res://" + salida)
	DirAccess.make_dir_recursive_absolute(ruta)
	var solo: PackedStringArray = str(args["solo"]).split(",", false)

	var cfg := root.get_node("Config")
	if noche == 2:
		cfg.pendiente = {"punto": "n2_tarde" if fase == "tarde" else "n2_tocata", "noche": 2, "atajo": true,
			"alargador_nuevo": true, "cuaderno": true, "vecina_amiga": true, "rata_trato": 1, "tomadas": 0}
	else:
		cfg.pendiente = {"punto": "tocata", "lugar": "Atajo · La tocata", "plata": 5000}
	cfg.abrir_juego(self)
	await create_timer(5.0).timeout
	var escena: Node3D = current_scene
	var juego := escena.get_node_or_null("Juego")
	var problemas := 0
	if noche == 2 and juego:
		juego.hud.auto_avanzar = true
		if fase == "tarde":
			await create_timer(8.0).timeout
		else:
			await _llenar_tocata(juego)
			if fase == "apagon":
				juego._empezar_apagon()
				Engine.time_scale = 3.0
				await create_timer(20.0).timeout
				Engine.time_scale = 1.0
		problemas = _revisar_gente(escena, juego)
	var jugador := escena.get_node_or_null("Jugador")
	if jugador:
		jugador.global_position = Vector3(-1.4, 0.5, -7.6)
		jugador.process_mode = Node.PROCESS_MODE_DISABLED
	for n in escena.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.fov = 75.0
	_cam.near = 0.05
	_cam.far = 120.0
	escena.add_child(_cam)
	_cam.make_current()

	var fotos := {}
	for nombre in PIEZAS:
		if noche == 2 and not nombre in PIEZAS_N2:
			continue
		var d: Array = PIEZAS[nombre]
		var c := Vector3(d[0], d[4] + OJO, d[1])
		var ax: float = d[2] * 0.5
		var az: float = d[3] * 0.5
		# Desde cerca del muro opuesto, mirando el muro de enfrente un poco hacia abajo.
		fotos[nombre + "_norte"] = [c + Vector3(0, 0, az * 0.8), c + Vector3(0, -0.5, -az)]
		fotos[nombre + "_sur"] = [c + Vector3(0, 0, -az * 0.8), c + Vector3(0, -0.5, az)]
		fotos[nombre + "_este"] = [c + Vector3(-ax * 0.8, 0, 0), c + Vector3(ax, -0.5, 0)]
		fotos[nombre + "_oeste"] = [c + Vector3(ax * 0.8, 0, 0), c + Vector3(-ax, -0.5, 0)]
	for v in VISTAS:
		fotos[v] = VISTAS[v]
	for nombre in fotos:
		if not solo.is_empty():
			var sirve := false
			for s in solo:
				if str(nombre).begins_with(s):
					sirve = true
			if not sirve:
				continue
		var desde: Vector3 = fotos[nombre][0]
		var hacia: Vector3 = fotos[nombre][1]
		_cam.look_at_from_position(desde, hacia)
		for i in 8:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [ruta, nombre])
		print("foto: ", nombre)
	if noche == 2:
		print("CASA GENTE OK" if problemas == 0 else "CASA GENTE CON PROBLEMAS: %d" % problemas)
	quit()


## Llena la tocata del living como en el juego (cobrando la entrada a cada uno en la puerta) hasta
## ocupar todos los lugares (la Jauría invitada llega sola al minuto), y espera que todos lleguen.
func _llenar_tocata(juego: Node) -> void:
	var m: Node = juego.mudanza
	var total: int = m.LUGARES_LIVING.size() + m.LUGARES_PASILLO.size() + m.LUGARES_COCINA.size()
	Engine.time_scale = 4.0
	var t := 0.0
	while (juego.adentro.size() < total or juego.jauria.is_empty()) and t < 120.0:
		if juego.fila.is_empty():
			juego._llega_persona()
		elif not juego.fila[0].caminando():
			juego._cobrar(juego.fila[0])
		# Sin charcos ni ruido que corten la luz o traigan reclamos mientras se llena.
		for c in juego.charcos.duplicate():
			juego._secar(c)
		juego.ruido = 0.0
		await create_timer(0.5 * Engine.time_scale).timeout
		t += 0.5
	# Que terminen de caminar a su lugar.
	t = 0.0
	while t < 40.0:
		var caminando := false
		for a in juego.adentro + juego.jauria:
			if is_instance_valid(a) and a.caminando():
				caminando = true
		if not caminando:
			break
		for c in juego.charcos.duplicate():
			juego._secar(c)
		await create_timer(0.5 * Engine.time_scale).timeout
		t += 0.5
	Engine.time_scale = 1.0
	await create_timer(1.5).timeout
	print("tocata llena: %d adentro, %d de la Jauría" % [juego.adentro.size(), juego.jauria.size()])


## Revisa a cada persona que está dentro de la casa: que no esté metida en un muro o un mueble,
## que haya llegado a su lugar, y con qué mira cada una de la cocina. Devuelve cuántos problemas.
func _revisar_gente(escena: Node3D, juego: Node) -> int:
	var espacio := escena.get_world_3d().direct_space_state
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.2
	capsula.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsula
	q.collision_mask = 1
	var excluir: Array[RID] = []
	for n in escena.find_children("*", "CharacterBody3D", true, false):
		excluir.append((n as CollisionObject3D).get_rid())
	q.exclude = excluir
	var malos := 0
	var n_gente := 0
	for a in escena.find_children("*", "Node3D", true, false):
		if not a.has_signal("llego") or not a.is_visible_in_tree():
			continue
		var p: Vector3 = a.global_position
		if p.x < CASA_MIN.x or p.x > CASA_MAX.x or p.z < CASA_MIN.y or p.z > CASA_MAX.y:
			continue
		n_gente += 1
		var quien := "%s (%s)" % [a.nombre if a.nombre != "" else "Público", p.snapped(Vector3.ONE * 0.01)]
		if a.caminando():
			malos += 1
			print("ATASCADA %s: no llegó a su lugar" % quien)
		# Sentada (la abuela en su silla) se revisa solo de la cintura para arriba.
		var alto := 1.2 if a.sentado else 0.2 + 0.75 + 0.05
		q.transform = Transform3D(Basis(), p + Vector3(0, alto, 0))
		var r := espacio.intersect_shape(q, 4)
		if not r.is_empty():
			malos += 1
			var cosas := []
			for h in r:
				var c: Node = h.collider
				cosas.append("%s@%s" % [c.name, (c as Node3D).global_position.snapped(Vector3.ONE * 0.01)])
			print("ENCERRADA %s: %s" % [quien, ", ".join(cosas)])
		# La cocina: hacia dónde mira cada uno (frente = +z local).
		if p.x > 0.2 and p.z > -4.0 and p.z < -0.2 and p.y < 1.0:
			var frente: Vector3 = a.global_basis.z
			print("MIRA %s: frente (%.2f, %.2f), mirar_a %s" % [quien, frente.x, frente.z, a.mirar_a])
	print("gente en la casa: %d" % n_gente)
	return malos
