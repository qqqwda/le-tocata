extends SceneTree
## Mide cuánto dura cada fase de la Noche 2 jugándola a velocidad normal (sin `rapido`), con un
## jugador simulado que tarda lo razonable: camina hasta cada cosa (a VEL m/s por un camino en
## ángulo recto, con la escalera), piensa REACCION segundos antes de cada acción, lee cada línea de
## diálogo (hud: 1,6 s + 0,055 s por letra), curiosea un rato en la tarde y conversa con lo opcional
## (la Carmen, el Kevin, los Picaflores, la caja de cables). Todo el tiempo es tiempo de juego.
## Uso: godot --path . --resolution 640x480 -s res://tools/duracion_n2.gd -- [escala=3] [curioseo=45]
##   escala    Engine.time_scale: acelera todo junto (3 = una hora en unos 20 min).
##   curioseo  segundos que el jugador mira la casa por su cuenta en cada etapa de la tarde.
## Imprime "DURACION <fase>: mm:ss" por fase y por etapa de la tarde, y "DURACION TOTAL".
## No guarda partida (va como atajo).

enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }
const NOMBRES := ["INTRO (despertar)", "TARDE", "BANDA", "PRUEBA", "CENA", "TOCATA (set 1)", "ENTRETIEMPO",
	"TOCATA2 (fiesta y apagón)", "RECUERDO", "FINAL"]
const VEL := 3.5          # m/s: camina y a ratos corre
const REACCION := 1.5     # s antes de cada acción
const LEER_FOTOLOG := 45.0  # s mirando el fotolog antes de cerrarlo
const BORDE_CASA := Vector3(0.3, 0.0, -10.4)  # la puerta de la calle

var main: Node
var juego: Node
var jugador: CharacterBody3D
var curioseo := 45.0
var _t := {}               # fase -> segundos
var _t_etapa := {}         # etapa de la tarde -> segundos
var _total := 0.0
var _medidor: Node
var _hablados := {}
var _fase_vista := -1


class Medidor extends Node:
	var cb: Callable
	func _process(delta: float) -> void:
		cb.call(delta)


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var escala := 3.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("escala="):
			escala = float(arg.substr(7))
		elif arg.begins_with("curioseo="):
			curioseo = float(arg.substr(9))
	var cfg := root.get_node_or_null("Config")
	# Lo que dejó la Noche 1 (como prueba_noche2.gd). "atajo": no pisa las partidas guardadas.
	cfg.pendiente = {"punto": "", "noche": 2, "atajo": true, "lugar": "Duración", "plata": 9000,
		"alargador_nuevo": true, "cuaderno": true, "vecina_amiga": true, "tomadas": 3,
		"rata_trato": 1, "cata_foto": false}
	main = load("res://main.tscn").instantiate()
	juego = main.get_node("Juego")
	juego.set_script(load("res://scripts/demo/noche2.gd"))
	root.add_child(main)
	current_scene = main
	jugador = main.get_node("Jugador")
	juego.hud.auto_avanzar = true
	juego.hud.auto_elegir = 0
	juego.atropello.set_process(false)
	juego.atropello.set_physics_process(false)
	Engine.time_scale = escala
	_medidor = Medidor.new()
	_medidor.cb = _contar
	root.add_child(_medidor)

	# ---------------------------------------------------------------- despertar y tarde
	await _hasta(func(): return juego.fase == F.TARDE, 120.0)
	await _ir(juego.abuela.global_position, juego.abuela.global_position + Vector3(0, 1.5, 0))
	await juego._on_abuela()
	await _curiosear()
	for i in juego.BASURA.size():
		await _ir(juego.BASURA[i], juego.BASURA[i])
		juego._on_basura(i)
	await _tomar("basura")
	await _ir(juego.TARRO + Vector3(0.6, 0, 0.3), juego.TARRO)
	juego._on_tarro()
	await _curiosear()
	var dest: Vector3 = juego.mudanza.DESTINO_CAJAS
	for i in juego.mudanza.CAJAS_LIVING.size():
		await _tomar("caja")
		await _ir(dest + Vector3(0.9, 0, 0.0), dest)
		juego._on_accion_libre()
	if not juego._telefono_suena and not juego.hablo_cata_tel:
		await _hasta(func(): return juego._telefono_suena, 20.0)
	var tel: Vector3 = juego.COSAS_CASA["telefono"][0]
	await _ir(tel, tel)
	await juego._on_cosa_casa("telefono")
	var compu: Vector3 = juego.COSAS_CASA["compu_nico"][0]
	await _ir(compu, compu)
	_cerrar_fotolog(LEER_FOTOLOG)
	await juego._on_cosa_casa("compu_nico")
	await _curiosear()
	# Lo opcional de la tarde: la Carmen y el Kevin.
	await _ir(juego.CARMEN + Vector3(0, 0, -1.2), juego.CARMEN + Vector3(0, 1.5, 0))
	await juego._on_carmen()
	await _ir(juego.DON_LUCHO + Vector3(0, 0, 1.2), juego.DON_LUCHO + Vector3(0, 1.5, 0))
	await juego._on_don_lucho()
	if juego._kevin and is_instance_valid(juego._kevin):
		await _ir(juego._kevin.global_position, juego._kevin.global_position + Vector3(0, 1.5, 0))
		await juego._on_kevin()
	for tipo in ["pack", "hielo"]:
		await _tomar(tipo)
		await _ir(juego.REFRI + Vector3(0.9, 0, 0), juego.REFRI)
		juego._on_cooler()

	# ---------------------------------------------------------------- banda y prueba
	var esc: Vector3 = juego._centro_escenario()
	for tipo in ["bombo", "ampli", "estuche"]:
		await _tomar(tipo)
		await _ir(esc + Vector3(0.3, 0, 1.6), esc + Vector3(0, 0.3, 0))
		juego._on_accion_libre()
	await _pensar()
	for b in juego.picaflores:
		await _ir(b.global_position, b.global_position + Vector3(0, 1.5, 0))
		await juego._on_picaflor(b)
	await _ir(juego.tablero.global_position, juego.tablero.global_position)
	juego._on_tablero()
	await _ir(juego.zapatilla.global_position, juego.zapatilla.global_position)
	await juego._on_zapatilla()
	await _hasta(func(): return not juego.charcos.is_empty(), 15.0)
	await _secar_todo()
	await _hasta(func(): return juego.fase == F.CENA, 60.0)
	await _pensar()
	await _ir(juego.abuela.global_position, juego.abuela.global_position + Vector3(0, 1.5, 0))
	await juego._on_abuela()
	await _ir(juego.PUERTA_ADENTRO, juego.PUERTA_AFUERA)
	juego._on_porton()

	# ---------------------------------------------------------------- tocata, fiesta y apagón
	var t := 0.0
	while t < 3600.0 and not juego.apagon:
		await _seg(0.5)
		t += 0.5
		if juego._en_dialogo > 0:
			continue
		if not juego.luz and juego.tablero.activo and not juego._cable_mojado:
			await _ir(juego.tablero.global_position, juego.tablero.global_position)
			juego._on_tablero()
		elif not juego.charcos.is_empty():
			await _secar_todo()
		elif not juego.fila.is_empty() and not juego.fila[0].caminando():
			await _ir(juego.PUERTA_ADENTRO, juego.fila[0].global_position + Vector3(0, 1.5, 0))
			if not juego.fila.is_empty():
				await juego._usar_persona(juego.fila[0])
		elif juego.ruido > 75.0 and juego.volumen_alto or juego.ruido < 25.0 and not juego.volumen_alto and juego.fase != F.ENTRETIEMPO:
			await _ir(juego.ampli.global_position, juego.ampli.global_position)
			juego._on_ampli()
		elif not juego.pedidos.is_empty() and juego.chelas > 0:
			if not jugador.cargado:
				await _ir(juego.REFRI + Vector3(0.9, 0, 0), juego.REFRI)
				juego._on_cooler()
			if jugador.cargado and juego._carga_tipo == "lata" and not juego.pedidos.is_empty():
				var p: Node3D = juego.pedidos[0]
				await _ir(p.global_position, p.global_position + Vector3(0, 1.5, 0))
				if p in juego.pedidos:
					juego._entregar_chela(p)
		else:
			for a in juego.jauria + [juego._cata, juego._vale2]:
				if a and is_instance_valid(a) and a in juego.adentro + juego.jauria and not a.caminando() and not _hablados.has(a):
					_hablados[a] = true
					await _ir(a.global_position, a.global_position + Vector3(0, 1.5, 0))
					await juego._usar_persona(a)
					break

	# ---------------------------------------------------------------- apagón, recuerdo y final
	await _hasta(func(): return juego._lucho_n2 != null and juego._lucho_n2.interactuable.activo, 60.0)
	await _ir(juego._lucho_n2.global_position, juego._lucho_n2.global_position + Vector3(0, 1.5, 0))
	await juego._on_lucho_velas()
	await _ir(juego.tablero.global_position, juego.tablero.global_position)
	juego._on_tablero()
	await _hasta(func(): return juego._pizarra.activo, 600.0)
	await _ir(juego.PIZARRA + Vector3(-1.3, -1.4, 0), juego.PIZARRA)
	await juego._on_pizarra()
	await _hasta(func(): return juego._puede_reiniciar, 300.0)
	_informe()


func _contar(delta: float) -> void:
	if juego == null or juego.fase >= F.TERMINADO:
		return
	if juego.fase != _fase_vista:
		_fase_vista = juego.fase
		print("DURACION · %s empieza en %s" % [NOMBRES[mini(juego.fase, NOMBRES.size() - 1)], _mmss(_total)])
	_t[juego.fase] = _t.get(juego.fase, 0.0) + delta
	if juego.fase == F.TARDE:
		var e: int = juego._etapa_tarde()
		_t_etapa[e] = _t_etapa.get(e, 0.0) + delta
	_total += delta


func _informe() -> void:
	Engine.time_scale = 1.0
	var etapas := ["limpiar el patio", "la mudanza", "el fotolog", "las chelas"]
	for f in NOMBRES.size():
		if _t.has(f):
			print("DURACION %s: %s" % [NOMBRES[f], _mmss(_t[f])])
		if f == F.TARDE:
			for e in etapas.size():
				if _t_etapa.has(e):
					print("DURACION   tarde %d, %s: %s" % [e, etapas[e], _mmss(_t_etapa[e])])
	print("DURACION TOTAL: %s" % _mmss(_total))
	quit()


func _mmss(s: float) -> String:
	return "%02d:%02d" % [int(s) / 60, int(s) % 60]


# ---------------------------------------------------------------- el jugador simulado

## Camina hasta `destino` (punto en el suelo o el objeto mismo) y mira hacia `mirar`.
func _ir(destino: Vector3, mirar: Vector3) -> void:
	var piso := _piso(destino)
	var desde := jugador.global_position
	var d := absf(destino.x - desde.x) + absf(destino.z - desde.z)
	# Entrar o salir de la casa obliga a pasar por la puerta de la calle o la de la cocina.
	if _en_casa(desde) != _en_casa(destino):
		d = maxf(d, absf(desde.x - BORDE_CASA.x) + absf(desde.z - BORDE_CASA.z)
			+ absf(destino.x - BORDE_CASA.x) + absf(destino.z - BORDE_CASA.z))
	if absf(piso - _piso(desde)) > 1.5:
		d += 9.0  # la escalera, ida o vuelta
	await _seg(REACCION + d / VEL)
	var ojo := Vector3(destino.x, piso + 1.6, destino.z)
	var dir := Vector3(mirar.x - ojo.x, 0, mirar.z - ojo.z)
	if dir.length() < 0.6:
		# Muy encima del objeto: retrocede un paso para mirarlo de frente.
		var atras := Vector3(ojo.x - 0.8, ojo.y, ojo.z) if dir.length() < 0.01 else ojo - dir.normalized() * 0.8
		ojo = atras
	jugador.global_position = ojo - Vector3(0, 1.6, 0)
	var v := mirar - ojo
	jugador.rotation.y = atan2(-v.x, -v.z)


func _en_casa(p: Vector3) -> bool:
	return p.x > -5.7 and p.x < 3.9 and p.z > -10.0 and p.z < 0.0


func _piso(p: Vector3) -> float:
	if _en_casa(p):
		return 3.22 if p.y > 2.9 else 0.42
	return 0.0


## El fotolog espera teclado o mouse: lo cierra después de `seg` segundos, como quien ya lo leyó.
func _cerrar_fotolog(seg: float) -> void:
	await _seg(seg)
	for n in juego.get_children():
		if n.has_method("cerrar") and n.has_signal("cerrado"):
			n.cerrar()


func _pensar() -> void:
	await _seg(REACCION)


## Un rato mirando cosas por su cuenta (la caja de cables la primera vez).
func _curiosear() -> void:
	if not _hablados.has("caja_cables") and juego.inter.has("caja_cables"):
		_hablados["caja_cables"] = true
		var c: Vector3 = juego.inter["caja_cables"].global_position
		await _ir(c, c)
		await juego._on_caja_cables()
	await _seg(curioseo)


## Toma el primer cargable del tipo dado, caminando hasta él.
func _tomar(tipo: String) -> void:
	for n in juego.get_tree().get_nodes_in_group("cargables"):
		if is_instance_valid(n) and not n.is_queued_for_deletion() and str(n.get_meta("tipo", "")) == tipo:
			await _ir(n.global_position, n.global_position)
			if is_instance_valid(n) and not n.is_queued_for_deletion():
				juego._tomar(n, tipo)
			return
	print("DURACION aviso: no encontré el cargable ", tipo)


## Va por el trapero (si no lo tiene), seca los charcos uno por uno y lo deja en la cocina.
func _secar_todo() -> void:
	if jugador.cargado and juego._carga_tipo != "trapero":
		return
	if not jugador.cargado:
		await _tomar("trapero")
	for c in juego.charcos.duplicate():
		if c in juego.charcos and is_instance_valid(c["nodo"]):
			var p: Vector3 = c["nodo"].global_position
			await _ir(p, p)
			juego._secar(c)
	if jugador.cargado and juego._carga_tipo == "trapero":
		await _ir(Vector3(2.2, 0.42, -2.0), Vector3(2.2, 0.42, -3.2))
		juego._on_accion_libre()


func _hasta(cond: Callable, max_seg: float) -> void:
	var t := 0.0
	while not cond.call() and t < max_seg:
		await _seg(0.25)
		t += 0.25
	if not cond.call():
		print("DURACION aviso: se esperó %d s sin que pasara (fase %d, texto '%s')" % [max_seg, juego.fase, juego.hud._caja_texto.text])


func _seg(s: float) -> void:
	await create_timer(s).timeout
