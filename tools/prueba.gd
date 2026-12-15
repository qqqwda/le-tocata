extends SceneTree
## Prueba automática del demo completo: juega la Noche 1 sola en modo rápido (juego.rapido, los
## diálogos avanzan solos y las elecciones toman la primera opción), llamando a las mismas
## funciones que los interactuables, y saca capturas desde la cámara del jugador.
## Uso: godot --path . --resolution 640x480 -s res://tools/prueba.gd -- salida=capturas/prueba
## Termina con "PRUEBA OK" o "PRUEBA FALLÓ: ..." en la consola.

enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }

var main: Node
var juego: Node
var jugador: CharacterBody3D
var salida := "capturas/prueba"
var _n := 0
var _fallo := false


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	main = load("res://main.tscn").instantiate()
	juego = main.get_node("Juego")
	juego.rapido = true
	root.add_child(main)
	current_scene = main
	jugador = main.get_node("Jugador")
	juego.hud.auto_avanzar = true

	# ---------------------------------------------------------------- tarde
	await _hasta(func(): return juego.fase == F.TARDE, 60.0, "no terminó la intro")
	await _foto("tarde_cocina")
	await juego._on_don_tito()
	_revisar(juego.tiene_pan, "no compró el pan")
	_mirar(Vector3(-27, 1.6, -16.5), Vector3(-28, 1.2, -20))
	await _foto("almacen")
	await juego._on_abuela()
	_revisar(juego.pan_entregado, "no entregó el pan")
	await juego._on_caja_cables()
	await juego._on_caja_pato()
	_revisar(juego.alargador_nuevo and juego.cuaderno, "no sacó alargador o cuaderno")
	await juego._on_carmen()
	_mirar(Vector3(-4.0, 1.6, 12.0), Vector3(-5.6, 1.0, 14.2))
	await _foto("bodega")
	for i in 6:
		juego._on_pila_sillas()
		_mirar(Vector3(-2.0 + i * 0.7, 1.6, 9.0), Vector3(-2.0 + i * 0.7, 0.5, 7.0))
		await _cuadros(3)
		juego._on_accion_libre()
	_revisar(juego.sillas_puestas == 6, "sillas: %d" % juego.sillas_puestas)
	for i in juego.BASURA.size():
		juego._on_basura(i)
	await _cuadros(2)
	_tomar_cargable("basura")
	juego._on_tarro()
	_revisar(juego.basura_botada, "no botó la basura")
	juego._on_tomar_flyers()
	for i in 5:
		await juego._on_poste(i)
	_revisar(juego.flyers_pegados >= 5, "flyers: %d" % juego.flyers_pegados)
	await juego._on_don_lucho()
	await _cuadros(2)
	for tipo in ["pack", "hielo"]:
		_tomar_cargable(tipo)
		juego._on_cooler()
	_revisar(juego.fase == F.BANDA, "no llegó la banda (fase %d)" % juego.fase)

	# ---------------------------------------------------------------- banda y prueba
	await _hasta(func(): return juego.get_tree().get_nodes_in_group("cargables").size() >= 3, 20.0, "no bajaron los equipos de la micro")
	await _seg(0.5)
	_mirar(Vector3(12.0, 1.6, -11.0), Vector3(21.0, 1.2, -11.5))
	await _foto("llega_jauria")
	for tipo in ["bombo", "ampli", "estuche"]:
		_tomar_cargable(tipo)
		jugador.global_position = Vector3(0.0, 0.1, 4.5)
		jugador.rotation.y = 0.0  # mirando a -z, al escenario
		await _cuadros(2)
		juego._on_accion_libre()
	_revisar(juego.fase == F.PRUEBA, "no pasó a la prueba de sonido")
	juego._on_tablero()
	await juego._on_zapatilla()
	_revisar(juego.enchufado, "no enchufó")
	await _seg(2.0)
	_mirar(Vector3(0.8, 1.6, 6.5), Vector3(0, 1.2, 1.5))
	await _foto("prueba_de_sonido")
	await _hasta(func(): return juego.fase == F.CENA, 40.0, "no llegó la cena")
	await _seg(1.0)
	await juego._on_abuela()
	_revisar(juego.porton.activo, "el portón no se activó tras la once")
	_mirar(Vector3(1.4, 2.0, -5.0), Vector3(3.6, 1.0, -8.0))
	await _foto("abuela_en_su_pieza")
	_mirar(Vector3(0.3, 2.1, -5.6), Vector3(-1.6, 1.0, -9.6))
	await _foto("living_de_noche")
	await juego._on_cosa_casa("tele")
	juego._on_puerta_calle()

	# ---------------------------------------------------------------- tocata
	juego._on_porton()
	_revisar(juego.fase == F.TOCATA, "no empezó la tocata")
	_mirar(Vector3(4.75, 1.6, -7.5), Vector3(4.75, 1.1, -11.5))
	var fotos := {}
	var t := 0.0
	while juego.fase in [F.TOCATA, F.ENTRETIEMPO, F.TOCATA2] and t < 400.0:
		await _seg(0.5)
		t += 0.5
		if not juego.fila.is_empty() and not juego.fila[0].caminando():
			if not fotos.has("fila"):
				fotos["fila"] = true
				await _foto("fila_porton")
			var primero = juego.fila[0]
			if primero.has_meta("colado"):
				await juego.absurdos._on_colado(primero)
				await _hasta(func(): return juego.absurdos.altura_vuelo > 2.5, 10.0, "el Kevin no salió volando")
				await _foto("kevin_vuela")
				_revisar(juego.absurdos.colado_hecho, "no se hizo la escena del colado")
			else:
				juego._usar_persona(primero)
		if not juego.luz and juego.tablero.activo:
			if not fotos.has("corte"):
				fotos["corte"] = true
				await _foto("corte_de_luz")
			juego._on_tablero()
		if juego.ruido > 75.0 and juego.volumen_alto:
			juego._on_ampli()
		elif juego.ruido < 25.0 and not juego.volumen_alto:
			juego._on_ampli()
		if not juego.pedidos.is_empty() and juego.chelas > 0 and juego._en_dialogo == 0:
			if not jugador.cargado:
				juego._on_cooler()
			if jugador.cargado:
				juego._entregar_chela(juego.pedidos[0])
		for n in main.get_children():
			if n.get("nombre") == "Rata" and n.interactuable.activo and n.interactuable.texto.begins_with("Encarar"):
				await juego._on_rata(n)
			elif n.get("nombre") == "Carabinero" and n.interactuable.activo:
				await juego._on_pacos(n)
		if juego.inter.has("perro"):
			juego._on_perro()
		if juego.fase == F.TOCATA and juego.adentro.size() >= 4 and not fotos.has("publico"):
			fotos["publico"] = true
			await _seg(2.0)
			_mirar(Vector3(2.5, 1.6, 11.5), Vector3(-0.5, 1.2, 4.0))
			await _foto("tocata_publico")
			_mirar(Vector3(4.75, 1.6, -7.5), Vector3(4.75, 1.1, -11.5))
		if juego.fase == F.ENTRETIEMPO and not fotos.has("entretiempo"):
			fotos["entretiempo"] = true
			_mirar(Vector3(2.5, 1.6, 11.5), Vector3(-0.5, 1.2, 4.0))
			await _foto("entretiempo")
			_mirar(Vector3(4.75, 1.6, -7.5), Vector3(4.75, 1.1, -11.5))
		if juego.fase == F.TOCATA2 and not fotos.has("set2"):
			fotos["set2"] = true
			await _seg(1.0)
			_mirar(Vector3(0.8, 1.6, 6.5), Vector3(0, 1.2, 1.5))
			await _foto("jauria_tocando")
			_mirar(Vector3(4.75, 1.6, -7.5), Vector3(4.75, 1.1, -11.5))
		if juego.flyer and is_instance_valid(juego.flyer):
			break
	_revisar(juego.recaudado_entradas > 0, "no se cobró ninguna entrada")
	_revisar(juego.absurdos.colado_hecho, "nunca llegó el colado")
	_revisar(juego.fase == F.TOCATA2 and juego.flyer and is_instance_valid(juego.flyer),
		"no apareció el flyer del recuerdo (fase %d)" % juego.fase)
	if _fallo:
		_terminar()
		return

	# ---------------------------------------------------------------- recuerdo y final
	_mirar(Vector3(1.0, 1.6, 2.6), Vector3(1.0, 0.4, 0.95))
	await _foto("flyer_en_escenario")
	juego._recuerdo()
	await _seg(3.0)
	await _foto("recuerdo")
	await _hasta(func(): return juego.fase >= F.FINAL, 120.0, "no llegó al final")
	await _foto("final_escenario")
	if juego._figura:
		jugador.global_position = juego._figura.global_position + Vector3(0, 0.2, 1.5)
	await _hasta(func(): return juego._puede_reiniciar, 60.0, "no terminó el final")
	await _foto("cartel_final")
	_terminar()


func _terminar() -> void:
	print("PRUEBA OK" if not _fallo else "PRUEBA FALLÓ (ver arriba)")
	quit(0 if not _fallo else 1)


# ---------------------------------------------------------------- utilidades

## Toma el último objeto cargable del tipo dado (los crea juego._cargable).
func _tomar_cargable(tipo: String) -> void:
	var claves := {"basura": "basura", "pack": "chelas", "hielo": "hielo", "bombo": "bombo", "ampli": "ampli", "estuche": "estuche"}
	for n in main.get_children():
		if n is StaticBody3D and n.has_node("Visual") and not n.is_queued_for_deletion():
			var t = n.get("texto")
			if t is String and claves[tipo] in t:
				juego._tomar(n, tipo)
				return
	_revisar(false, "no encontré el cargable " + tipo)


func _revisar(cond: bool, msg: String) -> void:
	if not cond:
		_fallo = true
		print("PRUEBA FALLÓ: ", msg)


func _hasta(cond: Callable, max_seg: float, msg: String) -> void:
	var t := 0.0
	while not cond.call() and t < max_seg:
		await _seg(0.25)
		t += 0.25
	if not cond.call():
		print("  estado: fase=%d en_dialogo=%d hud_en_linea=%s texto='%s'" % [juego.fase, juego._en_dialogo, juego.hud._en_linea, juego.hud._caja_texto.text])
	_revisar(cond.call(), msg)


func _seg(s: float) -> void:
	await create_timer(s).timeout


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _mirar(desde: Vector3, hacia: Vector3) -> void:
	jugador.global_position = desde - Vector3(0, 1.6, 0)
	var d := hacia - desde
	jugador.rotation.y = atan2(-d.x, -d.z)
	var cab := jugador.get_node_or_null("Cabeza") as Node3D
	if cab:
		cab.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func _foto(nombre: String) -> void:
	await _cuadros(10)
	_n += 1
	var ruta := ProjectSettings.globalize_path("res://%s/%02d_%s.png" % [salida, _n, nombre])
	root.get_texture().get_image().save_png(ruta)
	print("foto: ", ruta)
