extends SceneTree
## Capturas de la casa en mudanza (Noche 2), sin el director del demo.
## Uso: godot --path . --resolution 640x480 -s res://tools/captura_mudanza.gd -- salida=capturas/mudanza [horas=atardecer,noche]
## Estados: "tarde" (living vaciado con las 5 cajas sueltas), "tocata" (cajas apiladas,
## escenario, equipos, alargador viejo, charcos y trapero), "gente" (lo mismo con el público y la
## banda) y "nuevo" (alargador nuevo).
## Escribe <salida>/<hora>_<estado>_<vista>.png. Avisa ENCERRADA si un lugar del público choca.

const Mudanza := preload("res://scripts/demo/mudanza.gd")
const Asistente := preload("res://scripts/demo/asistente.gd")

const VISTAS := {
	"living_puerta": [Vector3(0.05, 1.65, -9.55), Vector3(-1.9, 0.8, -5.8)],
	"living_escenario": [Vector3(-1.0, 1.85, -5.45), Vector3(-0.6, 0.9, -9.6)],
	"living_esquina": [Vector3(0.2, 2.45, -9.6), Vector3(-1.6, 0.4, -6.4)],
	"escalera": [Vector3(0.3, 1.6, -7.3), Vector3(-3.3, 0.8, -6.6)],
	"tarima": [Vector3(-0.6, 1.5, -7.6), Vector3(-2.0, 0.6, -5.6)],
	"cocina": [Vector3(3.3, 1.75, -0.45), Vector3(0.6, 0.6, -2.4)],
	"cocina_entrada": [Vector3(1.6, 1.4, -2.4), Vector3(0.5, 0.42, -0.9)],
	"pasillo": [Vector3(-0.6, 1.65, -0.45), Vector3(-0.5, 0.6, -5.4)],
	"pasillo_cable": [Vector3(-0.85, 1.25, -1.9), Vector3(-0.2, 0.42, -3.7)],
	"fondo": [Vector3(-1.55, 1.7, -2.75), Vector3(-3.4, 0.6, -4.3)],
	"zapatilla": [Vector3(-0.3, 1.1, -6.4), Vector3(-1.2, 0.5, -5.4)],
	"trapero": [Vector3(1.8, 1.3, -1.5), Vector3(2.7, 0.6, -0.4)],
	"mano_trapero": [Vector3(-0.4, 2.02, -8.8), Vector3(-1.0, 1.4, -6.5)],
	"mano_caja": [Vector3(-0.4, 2.02, -8.8), Vector3(-1.0, 1.4, -6.5)],
}
const ESTADOS := {
	"tarde": ["living_puerta", "living_escenario", "living_esquina", "escalera", "fondo", "mano_caja"],
	"tocata": ["living_puerta", "living_escenario", "living_esquina", "escalera", "tarima", "cocina",
		"cocina_entrada", "pasillo", "pasillo_cable", "fondo", "zapatilla", "trapero", "mano_trapero"],
	"gente": ["living_puerta", "living_esquina", "living_escenario", "cocina", "pasillo"],
	"nuevo": ["zapatilla", "pasillo_cable", "cocina_entrada"],
}

var _cam: Camera3D
var _main: Node3D
var _m: Node
var _sueltas: Array[Node3D] = []
var _gente: Array[Node] = []
var _en_mano: Node3D


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var args := {"salida": "capturas/mudanza", "horas": "atardecer,noche"}
	for arg in OS.get_cmdline_user_args():
		var partes := arg.split("=", true, 1)
		if partes.size() == 2:
			args[partes[0]] = partes[1]
	var salida := ProjectSettings.globalize_path("res://" + args["salida"])
	DirAccess.make_dir_recursive_absolute(salida)

	_main = load("res://main.tscn").instantiate()
	var juego := _main.get_node_or_null("Juego")
	if juego:
		_main.remove_child(juego)
		juego.free()
	root.add_child(_main)
	var jugador := _main.get_node_or_null("Jugador")
	if jugador:
		jugador.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.05
	_cam.far = 300.0
	_main.add_child(_cam)
	_cam.make_current()

	_m = Mudanza.new()
	_m.main = _main
	root.add_child(_m)
	var ambiente := _main.get_node("Ambiente")

	for estado in ESTADOS:
		_estado(estado)
		for i in 10:
			await physics_frame
		if estado == "gente":
			_revisar_lugares()
		for hora in str(args["horas"]).split(",", false):
			ambiente.hora = 1 if hora == "noche" else 0
			for vista in ESTADOS[estado]:
				_sostener(vista)
				_cam.look_at_from_position(VISTAS[vista][0], VISTAS[vista][1])
				for i in 30:
					await process_frame
				var ruta := "%s/%s_%s_%s.png" % [salida, hora, estado, vista]
				root.get_texture().get_image().save_png(ruta)
				print("captura: ", ruta)
	quit()


func _estado(estado: String) -> void:
	match estado:
		"tarde":
			_m.vaciar_living()
			for i in _m.CAJAS_LIVING.size():
				var c: Node3D = _m.visual_caja(_m.ROTULOS_CAJAS[i])
				c.position = _m.CAJAS_LIVING[i]
				c.rotation.y = _m.ROT_CAJAS_LIVING[i]
				_main.add_child(c)
				_sueltas.append(c)
		"tocata":
			for c in _sueltas:
				c.queue_free()
			_sueltas.clear()
			for i in 5:
				_m.apilar_caja(i)
			_m.armar_escenario()
			_m.armar_equipos()
			_m.tender_alargador(false)
			# Tres charcos: grande en la entrada, mediano sobre el cable, chico junto al escenario.
			_m.crear_charco(Vector3(0.75, 0.42, -0.85), 0.45, 1.0)
			var en_cable: Vector3 = _m.punto_del_cable(0.42)
			var ch: Node3D = _m.crear_charco(en_cable + Vector3(0.1, 0, 0.05), 0.4, 0.6)
			print("charco sobre el cable toca: ", _m.charco_toca_cable(ch))
			var chico: Node3D = _m.crear_charco(Vector3(-0.55, 0.42, -5.75), 0.35, 0.3)
			print("charco chico toca: ", _m.charco_toca_cable(chico))
			var t: Node3D = _m.visual_trapero("apoyado")
			t.position = _m.TRAPERO_LUGAR
			t.rotation.y = _m.TRAPERO_ROT_Y
			_main.add_child(t)
		"gente":
			_poner_gente()
		"nuevo":
			for a in _gente:
				a.queue_free()
			_gente.clear()
			_m.tender_alargador(true)


## Lleva algo en la mano como jugador.tomar() (hijo de la cámara).
func _sostener(vista: String) -> void:
	if _en_mano:
		_en_mano.queue_free()
		_en_mano = null
	if vista == "mano_trapero":
		_en_mano = _m.visual_trapero("mano")
	elif vista == "mano_caja":
		_en_mano = _m.visual_caja("ROPA ABUELA")
	else:
		return
	_cam.add_child(_en_mano)
	# Como jugador.tomar(): la caja como carga pesada (al centro, más lejos).
	_en_mano.position = Vector3(0.0, -0.42, -0.75) if vista == "mano_caja" else Vector3(0.22, -0.3, -0.5)
	_en_mano.rotation = Vector3(0, PI, 0)


func _poner_gente() -> void:
	seed(11)
	var ropa := [Color(0.12, 0.12, 0.14), Color(0.45, 0.1, 0.12), Color(0.2, 0.28, 0.45), Color(0.35, 0.33, 0.3)]
	var centro := Vector3(-2.0, 1.0, -5.8)
	var lugares: Array[Vector3] = []
	lugares.append_array(_m.LUGARES_LIVING)
	lugares.append_array(_m.LUGARES_COCINA)
	lugares.append_array(_m.LUGARES_PASILLO)
	for i in lugares.size():
		var a := Asistente.new()
		a.position = lugares[i]
		a.bailando = i < _m.LUGARES_LIVING.size()
		a.con_chela = i % 3 == 0
		a.mirar_jugador = false
		var hacia := centro - lugares[i]
		a.rotation.y = atan2(hacia.x, hacia.z)
		a.mirar_a = centro
		a.color_ropa = ropa[randi() % ropa.size()]
		_main.add_child(a)
		_gente.append(a)
	var banda := [[Asistente.Instrumento.BATERIA, Asistente.Estilo.POLERON, false], [Asistente.Instrumento.GUITARRA, Asistente.Estilo.EMO, true]]
	for k in 2:
		var b := Asistente.new()
		b.instrumento = banda[k][0]
		b.estilo = banda[k][1]
		b.mujer = banda[k][2]
		b.sin_interaccion = true
		b.tocando = true
		b.position = _m.BANDA_LIVING[k][0]
		b.rotation.y = _m.BANDA_LIVING[k][1]
		_main.add_child(b)
		_gente.append(b)


## Ningún lugar del público puede quedar metido en un muro o un mueble (capa 1).
func _revisar_lugares() -> void:
	var espacio := _main.get_world_3d().direct_space_state
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.2
	capsula.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsula
	q.collision_mask = 1
	var excluir: Array[RID] = []
	for n in _main.find_children("*", "CharacterBody3D", true, false):
		excluir.append((n as CollisionObject3D).get_rid())
	q.exclude = excluir
	var malos := 0
	var listas := {"living": _m.LUGARES_LIVING, "cocina": _m.LUGARES_COCINA, "pasillo": _m.LUGARES_PASILLO}
	for nombre in listas:
		for p in listas[nombre]:
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.2 + 0.75 + 0.05, 0))
			var r := espacio.intersect_shape(q, 4)
			if not r.is_empty():
				malos += 1
				var quien := []
				for h in r:
					var c: Node = h.collider
					quien.append("%s@%s" % [c.name, (c as Node3D).global_position.snapped(Vector3.ONE * 0.01)])
				print("ENCERRADA %s %s: %s" % [nombre, p, ", ".join(quien)])
	print("LUGARES OK" if malos == 0 else "LUGARES CON CHOQUES: %d" % malos)
