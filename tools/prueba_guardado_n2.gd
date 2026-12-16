extends SceneTree
## Guardar, cargar y perder en la Noche 2, pasando por el menú como un jugador (plan A4 y A5).
## 1. Empieza la Noche 2 con decisiones poco comunes de la Noche 1 y guarda en "n2_tarde".
## 2. Vuelve al menú, carga el slot y revisa que lo heredado siga ahí.
## 3. Avanza a la once (guarda "n2_noche"), vuelve al menú, carga y revisa la reconstrucción:
##    cajas movidas, escenario, Picaflores, alargador tendido, chelas en el refri.
## 4. Abre la tocata, pierde con tres reclamos y reintenta: debe volver a la once de la Noche 2.
## Uso: godot --path . --resolution 640x480 -s res://tools/prueba_guardado_n2.gd -- salida=capturas/guardado_n2
## Usa el slot 3 y lo deja como estaba. Termina con "GUARDADO N2 OK" o "GUARDADO N2 FALLÓ: ...".

enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }
const SLOT := 3

var salida := "capturas/guardado_n2"
var cfg: Node
var _fallo := false
var _n := 0
var _id_juego := 0  # el Juego anterior (ya liberado al cambiar de escena)


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	cfg = root.get_node_or_null("Config")
	if cfg == null:
		_revisar(false, "no está el autoload Config")
		_fin(1)
		return
	_respaldar()
	var slot_antes: int = cfg.slot
	cfg.slot = SLOT

	# ---------------------------------------------------------------- 1. empieza y guarda la tarde
	# Como al seguir desde la Noche 1 (juego._reiniciar con _seguir): guarda y abre la Noche 2.
	cfg.pendiente = {"punto": "n2_tarde", "noche": 2, "lugar": "Noche 2 · El despertar", "plata": 6000,
		"alargador_nuevo": false, "cuaderno": false, "vecina_amiga": false, "hablo_con_carmen": true,
		"rata_trato": 2, "tomadas": 4, "cata_foto": false, "bolsillo": [], "recuerdos_casa": {}}
	cfg.guardar_partida(cfg.pendiente)
	cfg.abrir_juego(self)
	var juego: Node = await _juego()
	await _hasta(func(): return juego.fase == F.TARDE, 60.0, "no terminó el despertar")
	var g: Dictionary = cfg.info_partida(SLOT)
	_revisar(str(g.get("punto", "")) == "n2_tarde" and int(g.get("noche", 0)) == 2, "no guardó n2_tarde: %s" % g.get("punto", ""))
	_revisar(g.get("alargador_nuevo") == false and g.get("cuaderno") == false and int(g.get("tomadas", 0)) == 4
		and int(g.get("rata_trato", 0)) == 2, "la partida de la tarde perdió lo de la Noche 1")

	# ---------------------------------------------------------------- 2. menú → cargar la tarde
	juego.pausa._al_menu()
	await _seg(3.0)
	_revisar(current_scene != null and current_scene.scene_file_path == "res://escenas/menu.tscn", "no volvió al menú")
	_enter()
	await _seg(0.5)
	current_scene._elegir_slot(false)
	await _seg(0.5)
	await _foto("menu_slots_tarde")
	current_scene._cargar(SLOT)
	juego = await _juego()
	await _hasta(func(): return juego.fase == F.TARDE, 60.0, "la tarde cargada no llegó a la TARDE")
	_revisar(juego.noche == 2 and juego.has_method("_retomar_noche_n2"), "no cargó el director de la Noche 2")
	_revisar(not juego.cuaderno and not juego.alargador_nuevo and juego.tomadas == 4 and juego.rata_trato == 2
		and juego.plata == 6000 and not juego.vecina_amiga, "la tarde cargada no trae lo de la Noche 1")
	var caja := current_scene.get_node_or_null("Mudanza/Living/Caja_Pato") as Node3D
	_revisar(caja != null and not caja.visible, "sin cuaderno, la caja del Pato no debía estar")
	_revisar(juego.mudanza.CAJAS_LIVING.size() == _cargables(juego, "caja"), "las cajas del living no están para moverlas")
	await _foto("tarde_cargada")

	# ---------------------------------------------------------------- 3. la once: guardar y cargar
	# Lo que haría el jugador en la tarde (se arma igual que el atajo) y lo que cambia la partida.
	juego.kevin_pagado = true
	juego.plata = 4000
	juego.charcos_secados = 1
	juego._tarde_hecha()
	juego._empezar_cena()
	await _seg(1.0)
	g = cfg.info_partida(SLOT)
	_revisar(str(g.get("punto", "")) == "n2_noche" and int(g.get("noche", 0)) == 2, "no guardó n2_noche: %s" % g.get("punto", ""))
	_revisar(g.get("kevin_pagado") == true and int(g.get("plata", 0)) == 4000 and int(g.get("charcos_secados", 0)) == 1,
		"la partida de la once no guardó lo de la tarde")
	juego.pausa._al_menu()
	await _seg(3.0)
	_revisar(cfg.ultima_partida() == SLOT, "Continuar no apunta al slot recién guardado")
	_enter()
	await _seg(0.5)
	current_scene._elegir_slot(false)
	await _seg(0.5)
	await _foto("menu_slots_once")
	current_scene._cargar(SLOT)
	juego = await _juego()
	await _hasta(func(): return juego.fase == F.CENA, 30.0, "la partida cargada no quedó en la once")
	await _seg(1.0)
	var m: Node = juego.mudanza
	_revisar(juego.noche == 2, "la once cargada no es de la Noche 2")
	_revisar(juego.cajas_movidas == m.CAJAS_LIVING.size() and m._apiladas.size() == m.CAJAS_LIVING.size()
		and _cargables(juego, "caja") == 0, "las cajas no quedaron movidas (%d)" % juego.cajas_movidas)
	_revisar(current_scene.get_node_or_null("Mudanza/Escenario_Living") != null, "no está el escenario de cajas")
	_revisar(juego.picaflores.size() == 2, "no están los Picaflores (%d)" % juego.picaflores.size())
	_revisar(m._alargador != null and is_instance_valid(m._alargador) and juego.enchufado and not juego.zapatilla.activo,
		"el alargador no quedó tendido")
	_revisar(juego.chelas == 24 and juego.hielo and juego.cooler_listo == 2, "las chelas no están en el refri (%d)" % juego.chelas)
	_revisar(juego.kevin_pagado and juego.plata == 4000 and juego.charcos_secados == 1, "no se cargaron las decisiones de la tarde")
	_revisar(not juego.alargador_nuevo and not juego.cuaderno and juego.tomadas == 4, "la once perdió lo de la Noche 1")
	_revisar(juego.porton != null and is_instance_valid(juego.porton), "no está la puerta para abrir la tocata")
	_revisar("once" in str(juego.pausa.punto_de_control), "la pausa no dice el último guardado")
	_mirar(juego, Vector3(0.3, 2.0, -9.4), juego._centro_escenario() + Vector3(0, 0.6, 0))
	await _foto("once_cargada_living")
	_mirar(juego, Vector3(-0.2, 2.0, -0.8), Vector3(-0.6, 0.4, -4.5))
	await _foto("once_cargada_alargador")

	# ---------------------------------------------------------------- 4. perder y reintentar
	await juego._on_abuela()
	_revisar(juego.porton.activo, "la once no abrió la puerta de la tocata")
	juego._on_porton()
	_revisar(juego.fase == F.TOCATA, "no empezó la tocata")
	await _seg(2.0)
	for k in 3:
		juego._reclamo()
		await _seg(1.0)
	await _hasta(func(): return juego._puede_reiniciar, 20.0, "no se perdió con tres reclamos")
	var cartel: String = juego.hud._cartel.text
	print("CARTEL: ", cartel.replace("\n", " | "))
	_revisar("carabineros" in cartel and "living" in cartel and "La once" in cartel, "el cartel de perder no es de la Noche 2")
	_revisar(not ("patio" in cartel), "el cartel de perder habla del patio")
	await _foto("perdio")
	juego._reiniciar()
	juego = await _juego()
	await _hasta(func(): return juego.fase == F.CENA, 30.0, "al reintentar no volvió a la once")
	_revisar(juego.noche == 2 and juego.cajas_movidas == juego.mudanza.CAJAS_LIVING.size() and juego.plata == 4000,
		"al reintentar no volvió a la once de la Noche 2")
	await _foto("reintento_once")
	_fin(slot_antes)


func _fin(slot_antes: int) -> void:
	if cfg:
		_restaurar()
		cfg.slot = slot_antes
	print("GUARDADO N2 OK" if not _fallo else "GUARDADO N2 FALLÓ (ver arriba)")
	quit(0 if not _fallo else 1)


const SLOT_ARCHIVO := "user://partida_%d.cfg" % SLOT
const RESPALDO := "user://partida_%d.respaldo_prueba" % SLOT
const VACIO := "(vacío)"


## Copia el slot antes de tocarlo. Si quedó un respaldo de una prueba que se cortó a medias,
## ese es el bueno: se repone primero.
func _respaldar() -> void:
	if FileAccess.file_exists(RESPALDO):
		_restaurar()
	var datos := FileAccess.get_file_as_string(SLOT_ARCHIVO) if FileAccess.file_exists(SLOT_ARCHIVO) else VACIO
	var f := FileAccess.open(RESPALDO, FileAccess.WRITE)
	f.store_string(datos)
	f.close()


func _restaurar() -> void:
	if not FileAccess.file_exists(RESPALDO):
		return
	var datos := FileAccess.get_file_as_string(RESPALDO)
	if datos == VACIO:
		cfg.borrar_partida(SLOT)
	else:
		var f := FileAccess.open(SLOT_ARCHIVO, FileAccess.WRITE)
		f.store_string(datos)
		f.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RESPALDO))


## Espera a que la escena nueva tenga su Juego listo y lo deja avanzando solo.
func _juego() -> Node:
	var t := 0.0
	while t < 30.0:
		await _seg(0.1)
		t += 0.1
		var j: Node = current_scene.get_node_or_null("Juego") if current_scene else null
		if j and j.get_instance_id() != _id_juego and j.get("hud") != null:
			_id_juego = j.get_instance_id()
			j.hud.auto_avanzar = true
			j.hud.auto_elegir = 0
			j.hud.escala_tiempo = 0.04
			return j
	_revisar(false, "no se abrió el juego")
	return null


## Pasa la pantalla de título del menú (como el jugador, con Enter).
func _enter() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.physical_keycode = KEY_ENTER
	ev.pressed = true
	root.push_input(ev)


func _cargables(juego: Node, tipo: String) -> int:
	var n := 0
	for c in juego.get_tree().get_nodes_in_group("cargables"):
		if is_instance_valid(c) and not c.is_queued_for_deletion() and str(c.get_meta("tipo", "")) == tipo:
			n += 1
	return n


func _revisar(cond: bool, msg: String) -> void:
	if not cond:
		_fallo = true
		print("GUARDADO N2 FALLÓ: ", msg)


func _hasta(cond: Callable, max_seg: float, msg: String) -> void:
	var t := 0.0
	while not cond.call() and t < max_seg:
		await _seg(0.25)
		t += 0.25
	_revisar(cond.call(), msg)


func _seg(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _mirar(juego: Node, desde: Vector3, hacia: Vector3) -> void:
	var jugador: Node3D = juego.jugador
	jugador.global_position = desde - Vector3(0, 1.6, 0)
	var d := hacia - desde
	jugador.rotation.y = atan2(-d.x, -d.z)
	var cab := jugador.get_node_or_null("Cabeza") as Node3D
	if cab:
		cab.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func _foto(nombre: String) -> void:
	for i in 8:
		await process_frame
	_n += 1
	var ruta := ProjectSettings.globalize_path("res://%s/%02d_%s.png" % [salida, _n, nombre])
	root.get_texture().get_image().save_png(ruta)
	print("foto: ", ruta)
