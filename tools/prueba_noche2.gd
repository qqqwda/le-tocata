extends SceneTree
## Prueba automática de la Noche 2: la juega sola en modo rápido (como tools/prueba.gd con la
## Noche 1), llamando a las mismas funciones que los interactuables, y saca capturas.
## Uso: godot --path . --resolution 640x480 -s res://tools/prueba_noche2.gd -- salida=capturas/prueba_n2
## Termina con "PRUEBA N2 OK" o "PRUEBA N2 FALLÓ: ...".
##
## Ramas: `rama=N` (0..3, ver RAMAS) juega otra combinación de lo heredado de la Noche 1 y de lo
## que elige Nico. Cada clave se puede pisar suelta: cuaderno=0 alargador=0 vecina=0 rata=2
## tomadas=4 foto=1 confesion=2 pizarra=1 plata=3000. Todas juntas: sh tools/ramas_n2.sh

enum F { INTRO, TARDE, BANDA, PRUEBA, CENA, TOCATA, ENTRETIEMPO, TOCATA2, RECUERDO, FINAL, TERMINADO }

## Entre las cuatro pasan todos los valores: sin cuaderno, alargador viejo, rata_trato 0/1/2,
## tomadas 0/3/4, cata_foto sí/no, las 3 respuestas de la confesión y de la pizarra, y poca plata
## (no alcanza pa las chelas de Don Lucho). "pareja": cómo terminó la Fran y el Bastián en la
## Noche 1 (-1 sin dato) y "pareja_op": qué les responde Nico (escenas_n2.gd). "dive": 0 hace que
## nadie ataje el stage dive desde la escalera (cae en las cajas); sin la clave, decide la gente.
const RAMAS := [
	{"cuaderno": 1, "alargador": 1, "vecina": 1, "rata": 1, "tomadas": 3, "foto": 0, "confesion": 0, "pizarra": 0, "plata": 9000, "pareja": 0, "pareja_op": 0},
	{"cuaderno": 0, "alargador": 0, "vecina": 0, "rata": 0, "tomadas": 0, "foto": 1, "confesion": 1, "pizarra": 1, "plata": 3000, "pareja": 1, "pareja_op": 1, "dive": 0},
	{"cuaderno": 1, "alargador": 0, "vecina": 1, "rata": 2, "tomadas": 4, "foto": 0, "confesion": 2, "pizarra": 2, "plata": 9000, "pareja": 2, "pareja_op": 1},
	{"cuaderno": 0, "alargador": 1, "vecina": 0, "rata": 2, "tomadas": 0, "foto": 1, "confesion": 0, "pizarra": 1, "plata": 9000, "pareja": -1, "pareja_op": 2, "dive": 0},
]
const ESCRITO_PIZARRA := ["fue mi culpa", "fue Don Lucho", "no fue una sola cosa"]

var main: Node
var juego: Node
var jugador: CharacterBody3D
var salida := "capturas/prueba_n2"
var rama: Dictionary = RAMAS[0].duplicate()
var _n := 0
var _fallo := false


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
		elif arg.begins_with("rama="):
			rama = RAMAS[clampi(int(arg.substr(5)), 0, RAMAS.size() - 1)].duplicate()
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		if kv.size() == 2 and rama.has(kv[0]):
			rama[kv[0]] = int(kv[1])
	print("RAMA: ", rama)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	main = load("res://main.tscn").instantiate()
	juego = main.get_node("Juego")
	juego.set_script(load("res://scripts/demo/noche2.gd"))
	juego.rapido = true
	# Lo que dejó la Noche 1 (como si se hubiera jugado entera), según la rama.
	juego._retomar = {"alargador_nuevo": rama["alargador"] == 1, "cuaderno": rama["cuaderno"] == 1,
		"vecina_amiga": rama["vecina"] == 1, "tomadas": rama["tomadas"], "rata_trato": rama["rata"],
		"cata_foto": rama["foto"] == 1, "plata": rama["plata"], "pareja": rama["pareja"]}
	root.add_child(main)
	current_scene = main
	jugador = main.get_node("Jugador")
	juego.hud.auto_avanzar = true

	# ---------------------------------------------------------------- despertar y tarde
	await _hasta(func(): return juego.fase == F.TARDE, 60.0, "no terminó el despertar")
	_revisar(juego.cuaderno == (rama["cuaderno"] == 1) and juego.alargador_nuevo == (rama["alargador"] == 1)
		and juego.tomadas == rama["tomadas"] and juego.rata_trato == rama["rata"] and juego.cata_foto == (rama["foto"] == 1),
		"no se cargó lo heredado de la Noche 1")
	_revisar((juego.borrachera.nivel > 0.0) == (rama["tomadas"] >= 3), "la resaca no corresponde a %d chelas" % rama["tomadas"])
	var caja_pato := main.get_node_or_null("Mudanza/Living/Caja_Pato") as Node3D
	_revisar(caja_pato != null and caja_pato.visible == (rama["cuaderno"] == 1), "la caja del Pato no corresponde al cuaderno")
	await _foto("despertar_pieza_pato")
	await juego._on_abuela()
	await juego._on_caja_pato()
	_mirar(Vector3(0.2, 2.0, -9.3), Vector3(-2.7, 0.8, -6.0))
	await _foto("living_en_mudanza")
	for i in juego.BASURA.size():
		juego._on_basura(i)
	await _cuadros(2)
	_tomar("basura")
	juego._on_tarro()
	_revisar(juego.basura_botada, "no botó la basura")
	var dest: Vector3 = juego.mudanza.DESTINO_CAJAS
	for i in juego.mudanza.CAJAS_LIVING.size():
		_tomar("caja")
		await _cuadros(2)
		_mirar(dest + Vector3(0.9, 1.6, 0.0), dest)
		await _cuadros(3)
		juego._on_accion_libre()
	_revisar(juego.cajas_movidas == juego.mudanza.CAJAS_LIVING.size(), "cajas: %d" % juego.cajas_movidas)
	_mirar(Vector3(0.2, 2.0, -9.3), Vector3(-2.7, 0.6, -5.8))
	await _foto("escenario_de_cajas")
	await _hasta(func(): return juego._telefono_suena, 10.0, "no sonó el teléfono")
	await juego._on_cosa_casa("telefono")
	await juego._on_cosa_casa("compu_nico")
	_revisar(juego.vio_fotolog, "no vio el fotolog")
	await juego._on_don_lucho()
	_revisar(juego.chelas_compradas and juego.plata >= 0, "las chelas de Don Lucho (plata %d)" % juego.plata)
	await _cuadros(2)
	if juego._kevin:
		await juego._on_kevin()
	for tipo in ["pack", "hielo"]:
		_tomar(tipo)
		juego._on_cooler()
	_revisar(juego.fase == F.BANDA, "no llegaron los Picaflores (fase %d)" % juego.fase)

	# ---------------------------------------------------------------- banda y prueba
	await _seg(1.0)
	_mirar(Vector3(12.0, 1.6, -11.0), Vector3(21.0, 1.2, -11.5))
	await _foto("llegan_picaflores_lluvia")
	var esc: Vector3 = juego._centro_escenario()
	for tipo in ["bombo", "ampli", "estuche"]:
		_tomar(tipo)
		_mirar(esc + Vector3(0.3, 1.6, 1.6), esc + Vector3(0, 0.3, 0))
		await _cuadros(2)
		juego._on_accion_libre()
	_revisar(juego.fase == F.PRUEBA, "no pasó a la prueba (equipos %d)" % juego.equipos)
	juego._on_tablero()
	if not juego.alargador_nuevo:
		# Con el naranjo de la Noche 1: primero va a buscar otro a la bodega y no hay.
		juego.hud.auto_elegir = 1
		await juego._on_zapatilla()
		_revisar(not juego.enchufado and juego.zapatilla.activo, "buscar otro alargador no debía enchufar")
		await juego._on_caja_cables()
		juego.hud.auto_elegir = 0
	await juego._on_zapatilla()
	_revisar(juego.enchufado, "no enchufó")
	_mirar(Vector3(-0.2, 2.0, -0.8), Vector3(-0.6, 0.4, -4.5))
	await _foto("alargador_pasillo")
	await _hasta(func(): return not juego.charcos.is_empty(), 10.0, "no apareció el primer charco")
	_mirar(Vector3(0.5, 1.9, -8.6), juego.charcos[0]["nodo"].global_position)
	await _foto("primer_charco")
	await _secar_todo()
	await _hasta(func(): return juego.fase == F.CENA, 40.0, "no llegó la cena")
	await _seg(1.0)
	await juego._on_abuela()
	_revisar(juego.porton != null and juego.porton.activo, "no se activó la puerta de la tocata")

	# ---------------------------------------------------------------- tocata
	juego._on_porton()
	_revisar(juego.fase == F.TOCATA, "no empezó la tocata")
	juego.escenas_n2.atajan_forzado = rama.get("dive", -1)
	var fotos := {}
	var t := 0.0
	while t < 500.0 and not juego.apagon:
		await _seg(0.5)
		t += 0.5
		if not juego.fila.is_empty() and not juego.fila[0].caminando():
			juego._usar_persona(juego.fila[0])
		if not juego.charcos.is_empty() and juego._en_dialogo == 0:
			await _secar_todo()
		if not juego.luz and juego.tablero.activo and not juego.apagon:
			if not fotos.has("corte"):
				fotos["corte"] = true
				await _foto("corte_por_agua")
			juego._on_tablero()
		if juego.ruido > 75.0 and juego.volumen_alto:
			juego._on_ampli()
		elif juego.ruido < 25.0 and not juego.volumen_alto:
			juego._on_ampli()
		if not juego.pedidos.is_empty() and juego.chelas > 0 and juego._en_dialogo == 0:
			if not jugador.cargado:
				juego._on_cooler()
			if jugador.cargado and juego._carga_tipo == "lata":
				juego._entregar_chela(juego.pedidos[0])
		for a in juego.jauria + [juego._cata, juego._vale2]:
			if a and is_instance_valid(a) and a in juego.adentro + juego.jauria and juego._en_dialogo == 0 and not a.caminando() and not a.has_meta("probado"):
				a.set_meta("probado", true)
				await juego._usar_persona(a)
		# La Fran y el Bastián (escenas_n2.gd): se les habla una vez, con la respuesta de la rama.
		var en: Node = juego.escenas_n2
		for a in [en.bastian, en.fran, en.cristobal]:
			if a and is_instance_valid(a) and a in juego.adentro and juego._en_dialogo == 0 and not a.caminando() and not a.has_meta("probado"):
				a.set_meta("probado", true)
				if not fotos.has("pareja"):
					fotos["pareja"] = true
					_mirar(a.global_position + Vector3(1.2, 1.6, -1.4), a.global_position + Vector3(0, 1.2, 0))
					await _foto("pareja_vuelve")
				juego.hud.auto_elegir = rama["pareja_op"]
				await juego._usar_persona(a)
				juego.hud.auto_elegir = 0
				if a == en.bastian and en.bastian_escalera:
					await _seg(1.0)
					_mirar(Vector3(-1.2, 1.7, -8.0), en.PIE_ESCALERA + Vector3(0, 1.0, 0))
					await _foto("bastian_escalera")
		if juego.fase == F.TOCATA and juego.adentro.size() >= 6 and not fotos.has("living"):
			fotos["living"] = true
			_mirar(Vector3(-1.1, 2.3, -9.55), juego._centro_escenario() + Vector3(0, 0.8, 0))
			await _foto("tocata_living")
			_mirar(Vector3(2.2, 2.0, -0.6), Vector3(0.6, 1.0, -3.0))
			await _foto("tocata_cocina")
		# Entretiempo: llega Canaleta Rota, el auto se queda pegado, Nico empuja y entra los equipos.
		if juego.fase == F.ENTRETIEMPO and juego._canaleta_estado == 1 and juego._en_dialogo == 0 and not fotos.has("auto"):
			fotos["auto"] = true
			await _seg(0.5)
			_mirar(Vector3(13.5, 1.7, -12.2), juego.AUTO_CANALETA + Vector3(0, 0.6, 0))
			await _foto("canaleta_auto_pegado")
			await juego._on_auto_canaleta()
			_revisar(juego._canaleta_estado == 3, "no se empujó el auto de Canaleta (estado %d)" % juego._canaleta_estado)
			_mirar(Vector3(6.0, 1.7, -12.0), juego.AUTO_CANALETA + Vector3(-juego.EMPUJE, 0.6, 0))
			await _foto("canaleta_auto_empujado")
		if juego.fase == F.ENTRETIEMPO and juego._canaleta_estado == 3 and juego._en_dialogo == 0 and not jugador.cargado:
			for tipo in ["ampli", "bombo"]:
				_tomar(tipo)
				_mirar(esc + Vector3(0.3, 1.6, 1.6) + Vector3(0, 0, -2.6), esc + Vector3(0, 0.3, 0))
				await _cuadros(2)
				juego._on_accion_libre()
			_revisar(juego.equipos_canaleta == 2 and juego._canaleta_estado == 4, "no se entraron los equipos de Canaleta (%d)" % juego.equipos_canaleta)
		if juego.fase == F.TOCATA2 and not fotos.has("fiesta"):
			fotos["fiesta"] = true
			_revisar(juego.banda.repertorio == "canaleta_living", "el segundo set no es de Canaleta Rota (%s)" % juego.banda.repertorio)
			_revisar(juego.canaleta.size() == 4, "Canaleta Rota no son cuatro")
			await _seg(1.5)
			_mirar(Vector3(-1.1, 2.3, -9.55), juego._centro_escenario() + Vector3(0, 0.8, -0.8))
			await _foto("canaleta_tocando")
			# De lado, desde la puerta del pasillo: la banda sin el público delante.
			_mirar(Vector3(-0.45, 1.75, -5.5), Vector3(-3.0, 0.95, -6.2))
			await _foto("canaleta_tocando_lado")
		# El stage dive desde la escalera (escenas_n2.gd): en el aire y al caer, desde la esquina
		# de la puerta, por encima de las cabezas.
		if juego.escenas_n2.en_el_aire and not fotos.has("dive"):
			fotos["dive"] = true
			var bz: Node3D = juego.escenas_n2.buceador
			print("BUCEADOR: ", bz.nombre, " ", bz.global_position)
			await _foto_fija(Vector3(-1.3, 2.7, -9.7), bz.global_position + Vector3(0.9, 0.3, -0.1), "stage_dive_aire", 2)
		if juego.escenas_n2.stage_dive != "" and not fotos.has("dive_fin"):
			fotos["dive_fin"] = true
			await _foto_fija(Vector3(-1.3, 2.7, -9.7), Vector3(-2.2, 1.2, -7.8), "stage_dive_" + juego.escenas_n2.stage_dive)
	_revisar(juego.recaudado_entradas > 0, "no se cobró ninguna entrada")
	var esperados := {0: ["fran", "bastian"], 1: ["fran", "cristobal", "bastian"], 2: ["bastian"], -1: ["fran", "cristobal", "bastian"]}
	for quien in esperados[rama["pareja"]]:
		_revisar(juego.escenas_n2.get(quien) != null, "no llegó %s (pareja %d)" % [quien, rama["pareja"]])
	_revisar(juego.pareja_n2 >= 0, "no se habló con la pareja (pareja_n2 %d)" % juego.pareja_n2)
	_revisar(juego.fena_demo, "no habló con el Feña del demo")
	_revisar(juego.escenas_n2.stage_dive != "", "no hubo stage dive desde la escalera")
	print("STAGE DIVE: ", juego.escenas_n2.stage_dive)
	_revisar(juego.apagon, "no llegó el apagón (fase %d)" % juego.fase)
	if _fallo:
		_terminar()
		return

	# ---------------------------------------------------------------- apagón, recuerdo y final
	_revisar(juego._canaleta_estado == 5, "el apagón no cayó con Canaleta tocando (estado %d)" % juego._canaleta_estado)
	await _hasta(func(): return not juego._velas.is_empty(), 5.0, "no se prendieron las velas")
	if juego._a_capela:
		_mirar(Vector3(-0.45, 1.75, -5.5), Vector3(-1.9, 1.0, -7.0))
		await _foto("apagon_a_capela")
	else:
		_revisar(false, "el living no terminó \"Velas\" a capela")
	await _seg(1.0)
	_mirar(Vector3(0.3, 1.8, -7.0), Vector3(0.0, 1.0, -9.8))
	await _foto("apagon_velas")
	await _mirar_calle()
	await _hasta(func(): return juego._lucho_n2 != null and juego._lucho_n2.interactuable.activo, 30.0, "no llegó Don Lucho con velas")
	await juego._on_lucho_velas()
	_revisar(juego.tablero.activo, "el tablero no quedó para revisar")
	juego.hud.escala_tiempo = 1.0  # el recuerdo a velocidad normal, para alcanzar a fotografiarlo
	juego.hud.auto_elegir = rama["confesion"]  # la única elección entre el tablero y la pizarra
	juego._on_tablero()
	await _hasta(func(): return juego.fase == F.RECUERDO, 30.0, "no empezó el recuerdo")
	await _hasta(func(): return float(juego.post.get_shader_parameter("saturacion")) == 0.0, 30.0, "el recuerdo no se puso en blanco y negro")
	for k in 4:
		await _seg(0.9)
		await _foto("recuerdo_botilleria_%d" % k)
	juego.hud.escala_tiempo = 0.04
	await _hasta(func(): return juego._pizarra.activo, 120.0, "no se activó la pizarra")
	_mirar(Vector3(-1.4, 4.82, -7.0), juego.PIZARRA)
	await _foto("pizarra")
	_revisar(juego.lucho_encarado == (rama["confesion"] == 0) and juego.lucho_cable == (rama["confesion"] == 2), "la confesión no quedó como se eligió (%d)" % rama["confesion"])
	juego.hud.auto_elegir = rama["pizarra"]
	await juego._on_pizarra()
	await _hasta(func(): return juego._puede_reiniciar, 60.0, "no terminó el final")
	_revisar(juego.pizarra_2 == rama["pizarra"], "en la pizarra quedó %d y no %d" % [juego.pizarra_2, rama["pizarra"]])
	var cartel: String = juego.hud._cartel.text
	_revisar("Noche 2 de 5" in cartel, "no salió el cartel final")
	_revisar(ESCRITO_PIZARRA[rama["pizarra"]] in cartel, "el cartel no dice lo de la pizarra")
	_revisar(["encarado", "perdonado", "el cable"][rama["confesion"]] in cartel, "el cartel no dice cómo quedó Don Lucho")
	print("CARTEL: ", cartel.replace("\n", " | "))
	await _foto("cartel_final")
	_terminar()


func _mirar_calle() -> void:
	_mirar(Vector3(2.0, 1.6, -13.0), Vector3(-10.0, 1.5, -16.0))
	await _foto("apagon_calle")


## Toma el trapero (si no lo tiene) y seca todos los charcos; después lo deja en el suelo.
func _secar_todo() -> void:
	if jugador.cargado and juego._carga_tipo != "trapero":
		return
	if not jugador.cargado:
		_tomar("trapero")
	for c in juego.charcos.duplicate():
		juego._secar(c)
	await _cuadros(2)
	if jugador.cargado and juego._carga_tipo == "trapero":
		jugador.global_position = Vector3(2.2, 0.45, -2.6)
		juego._on_accion_libre()


func _terminar() -> void:
	print("PRUEBA N2 OK" if not _fallo else "PRUEBA N2 FALLÓ (ver arriba)")
	quit(0 if not _fallo else 1)


# ---------------------------------------------------------------- utilidades

## Toma el primer cargable del tipo dado (meta "tipo").
func _tomar(tipo: String) -> void:
	for n in juego.get_tree().get_nodes_in_group("cargables"):
		if is_instance_valid(n) and not n.is_queued_for_deletion() and str(n.get_meta("tipo", "")) == tipo:
			juego._tomar(n, tipo)
			return
	_revisar(false, "no encontré el cargable " + tipo)


func _revisar(cond: bool, msg: String) -> void:
	if not cond:
		_fallo = true
		print("PRUEBA N2 FALLÓ: ", msg)


func _hasta(cond: Callable, max_seg: float, msg: String) -> void:
	var t := 0.0
	while not cond.call() and t < max_seg:
		await _seg(0.25)
		t += 0.25
	if not cond.call():
		print("  estado: fase=%d en_dialogo=%d texto='%s'" % [juego.fase, juego._en_dialogo, juego.hud._caja_texto.text])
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


## Foto con una cámara propia (la del jugador la mueven el cuerpo y quien lo hace mirar).
func _foto_fija(desde: Vector3, hacia: Vector3, nombre: String, cuadros := 10) -> void:
	var cam := Camera3D.new()
	cam.fov = 70.0
	root.add_child(cam)
	cam.look_at_from_position(desde, hacia)
	var antes := root.get_viewport().get_camera_3d()
	cam.current = true
	await _foto(nombre, cuadros)
	cam.queue_free()
	if antes and is_instance_valid(antes):
		antes.current = true


func _foto(nombre: String, cuadros := 10) -> void:
	await _cuadros(cuadros)
	_n += 1
	var ruta := ProjectSettings.globalize_path("res://%s/%02d_%s.png" % [salida, _n, nombre])
	root.get_texture().get_image().save_png(ruta)
	print("foto: ", ruta)
