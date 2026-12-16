extends SceneTree
## La tarima del living (Noche 2, 18 cm): ¿el jugador sube y baja con el CharacterBody3D real?
## ¿La banda queda apoyada (ni flotando ni hundida), también mientras sube y baja?
## Abre la Noche 2 en la tocata (como noche2.bat tocata) y camina con Input.action_press:
## - sube por la tabla del costado oriente y baja de vuelta por ella;
## - baja por el borde de adelante (cae al piso);
## - la escalera de la casa (control: el mismo método la tiene que subir).
## Después hace bajar y subir a los Picaflores por su ruta (mudanza.ruta_tarima) y mide, cuadro a
## cuadro, cuánto se separan sus pies de lo que pisan (piso o tablas).
## Uso: godot --path . --resolution 640x480 -s res://tools/tarima_n2.gd -- salida=capturas/tarima_n2
## Imprime "TARIMA OK" o "TARIMA FALLÓ: ..." y guarda fotos de la tarima.

const Mudanza := preload("res://scripts/demo/mudanza.gd")
const PISO_COLISION := 0.40  # el piso de colisión de la casa (casa.tscn); el visual está en 0,42
## Fuera de esta franja alrededor del borde de la tarima, los pies tienen que ir a menos de
## TOLERANCIA de lo que pisan.
const FRANJA_BORDE := 0.15
const TOLERANCIA := 0.03

var main: Node
var juego: Node
var jugador: CharacterBody3D
var salida := "capturas/tarima_n2"
var _fallas: Array[String] = []
var _n := 0


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	main = load("res://main.tscn").instantiate()
	juego = main.get_node("Juego")
	juego.set_script(load("res://scripts/demo/noche2.gd"))
	juego.rapido = true
	juego._retomar = {"punto": "n2_tocata", "atajo": true, "alargador_nuevo": true, "cuaderno": true,
		"vecina_amiga": true, "tomadas": 0, "rata_trato": 1, "cata_foto": false, "plata": 9000}
	root.add_child(main)
	current_scene = main
	jugador = main.get_node("Jugador")
	juego.hud.auto_avanzar = true
	await _seg(3.0)
	# Que no llegue gente ni pase nada mientras se mide.
	juego.set_process(false)
	var sup := Mudanza.PB + Mudanza.ALTO_TARIMA
	var tarima_x := Mudanza.TARIMA_MAX.x

	# ---------------------------------------------------------------- el jugador
	# 1. Sube por la tabla (desde el pasillo, mirando a -x).
	var r := await _caminar(Vector3(-0.35, Mudanza.PB, Mudanza.RAMPA_Z), PI * 0.5, "mover_adelante", 1.2)
	print("sube por la tabla: max y %.3f, queda en %s" % [r[0], _txt(r[1])])
	_revisar(r[0] > sup - 0.03 and r[1].x < tarima_x - 0.1 and absf(r[1].y - sup) < 0.03,
		"no subió por la tabla (max y %.3f, queda en %s)" % [r[0], _txt(r[1])])
	await _foto("jugador_arriba", Vector3(-1.05, 0, -7.4) + Vector3(0, 1.4, 0), r[1] + Vector3(0, 0.8, 0))
	# 2. Baja por la tabla (de espaldas).
	r = await _caminar(r[1], PI * 0.5, "mover_atras", 1.0)
	print("baja por la tabla: queda en %s" % _txt(r[1]))
	_revisar(r[1].x > tarima_x + 0.3 and absf(r[1].y - PISO_COLISION) < 0.03, "no bajó por la tabla (queda en %s)" % _txt(r[1]))
	# 3. Baja por el borde de adelante: arriba, entre la batería y la guitarrista, mirando a -z.
	r = await _caminar(Vector3(-1.4, sup + 0.02, -6.3), 0.0, "mover_adelante", 0.8)
	print("baja por adelante: queda en %s" % _txt(r[1]))
	_revisar(r[1].z < Mudanza.TARIMA_MIN.y - 0.2 and absf(r[1].y - PISO_COLISION) < 0.03, "no bajó por el borde de adelante (queda en %s)" % _txt(r[1]))
	# 4. Por el borde de adelante no se sube (informativo: la subida es por la tabla).
	r = await _caminar(Vector3(-1.4, Mudanza.PB, -7.2), PI, "mover_adelante", 0.8)
	print("contra el borde de adelante: max y %.3f (se sube solo por la tabla)" % r[0])
	# 5. Control: la escalera de la casa con el mismo método.
	r = await _caminar(Vector3(-3.35, Mudanza.PB, -9.6), PI, "mover_adelante", 3.5)
	print("escalera: queda en %s" % _txt(r[1]))
	_revisar(r[1].y > 3.1, "control: no subió la escalera (queda en %s)" % _txt(r[1]))

	# ---------------------------------------------------------------- la banda
	var banda: Array = juego.picaflores
	_revisar(banda.size() == 2, "no están los Picaflores")
	for k in banda.size():
		var b: Node3D = banda[k]
		var d := absf(b.global_position.y - sup)
		print("%s tocando: y %.3f (tablas en %.3f)" % [b.nombre, b.global_position.y, sup])
		_revisar(d < 0.01, "%s no está sobre las tablas (y %.3f)" % [b.nombre, b.global_position.y])
	await _foto("banda_tocando", Vector3(-1.3, 1.65, -8.3), Vector3(-2.0, 0.9, -5.8))
	await _foto("tabla_de_costado", Vector3(0.3, 1.3, -7.1), Vector3(-1.1, 0.5, -6.0))
	# Bajan (como en el entretiempo) y vuelven a subir (como en la prueba de sonido).
	for b in banda:
		b.instrumento = 0
		b.sentado = false
		b.tocando = false
	for k in banda.size():
		banda[k].ir_a(juego.mudanza.ruta_tarima(k, false) + [juego.ESPERA_PICAFLORES[k]])
	await _seguir_pies(banda, "bajando")
	for k in banda.size():
		banda[k].ir_a(juego.mudanza.ruta_tarima(k, true))
	await _seguir_pies(banda, "subiendo")
	for k in banda.size():
		var b: Node3D = banda[k]
		_revisar(b.global_position.distance_to(Mudanza.BANDA_LIVING[k][0]) < 0.02, "%s no volvió a su lugar (%s)" % [b.nombre, _txt(b.global_position)])
	for f in _fallas:
		print("  FALLA ", f)
	print("TARIMA OK" if _fallas.is_empty() else "TARIMA FALLÓ: " + "; ".join(_fallas))
	quit(0 if _fallas.is_empty() else 1)


## Pone al jugador en `desde` mirando a rot_y, aprieta `accion` por `seg` segundos y devuelve
## [la altura máxima que alcanzó, dónde quedó].
func _caminar(desde: Vector3, rot_y: float, accion: String, seg: float) -> Array:
	jugador.velocity = Vector3.ZERO
	jugador.global_position = desde
	jugador.rotation.y = rot_y
	for i in 5:
		await physics_frame
	var max_y := jugador.global_position.y
	Input.action_press(accion)
	var t := 0.0
	while t < seg:
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		max_y = maxf(max_y, jugador.global_position.y)
	Input.action_release(accion)
	for i in 20:
		await physics_frame
	return [max_y, jugador.global_position]


## Sigue a las personas hasta que lleguen y revisa que los pies vayan sobre lo que pisan.
func _seguir_pies(gente: Array, etiqueta: String) -> void:
	var peor := 0.0
	var malos := 0
	var t := 0.0
	while t < 20.0:
		var alguien := false
		for b in gente:
			if not b.caminando():
				continue
			alguien = true
			var p: Vector3 = b.global_position
			var dentro := p.x > Mudanza.TARIMA_MIN.x and p.x < Mudanza.TARIMA_MAX.x and p.z > Mudanza.TARIMA_MIN.y and p.z < Mudanza.TARIMA_MAX.y
			var pisa := Mudanza.PB + (Mudanza.ALTO_TARIMA if dentro else 0.0)
			var borde := minf(minf(absf(p.x - Mudanza.TARIMA_MIN.x), absf(p.x - Mudanza.TARIMA_MAX.x)),
				minf(absf(p.z - Mudanza.TARIMA_MIN.y), absf(p.z - Mudanza.TARIMA_MAX.y)))
			if borde < FRANJA_BORDE:
				continue
			var d := absf(p.y - pisa)
			peor = maxf(peor, d)
			if d > TOLERANCIA:
				malos += 1
		if not alguien:
			break
		await process_frame
		t += 1.0 / 60.0
	print("%s: diferencia máxima entre los pies y lo que pisan: %.3f m (%d cuadros fuera de %.2f)" % [etiqueta, peor, malos, TOLERANCIA])
	_revisar(malos == 0, "la banda va flotando o hundida %s (hasta %.2f m)" % [etiqueta, peor])


func _revisar(cond: bool, msg: String) -> void:
	if not cond:
		_fallas.append(msg)


func _seg(s: float) -> void:
	await create_timer(s).timeout


func _txt(v: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [v.x, v.y, v.z]


func _foto(nombre: String, ojo: Vector3, hacia: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 70.0
	main.add_child(cam)
	cam.global_position = ojo
	cam.look_at(hacia)
	cam.current = true
	for i in 10:
		await process_frame
	_n += 1
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%02d_%s.png" % [salida, _n, nombre]))
	cam.queue_free()
	jugador.get_node("Cabeza/Camara").current = true
	await process_frame
