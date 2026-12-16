extends SceneTree
## Galería de personajes: arma cada persona con los mismos datos que usa el juego, en un estudio
## neutro, y saca frente, tres cuartos y cara. Cada uno sale `tiradas` veces para ver qué cambia
## al azar entre partidas. Escribe <salida>/<id>_<n>.png y <salida>/personajes.json. Uso:
## godot --path . --resolution 320x480 --disable-vsync --always-on-top -s res://tools/galeria_personajes.gd -- salida=capturas/galeria [tiradas=2]

const Asistente := preload("res://scripts/demo/asistente.gd")
const E := Asistente.Estilo
const I := Asistente.Instrumento

var salida := "capturas/galeria"
var tiradas := 2

## Cada uno con su ficha (scripts/demo/persona/fichas.gd) y lo que el juego le pone encima.
var PERSONAJES := [
	{"id": "nico", "nombre": "Nico"},
	{"id": "pato", "nombre": "Pato", "color_piel": Color(0.55, 0.55, 0.57), "color_ropa": Color(0.1, 0.1, 0.11), "instrumento": I.GUITARRA},
	{"id": "abuela", "nombre": "Abuela"},
	{"id": "vale", "nombre": "Vale"},
	{"id": "fena", "nombre": "Feña"},
	{"id": "mono", "nombre": "Mono"},
	{"id": "coca", "nombre": "Coca"},
	{"id": "jota", "nombre": "Jota"},
	{"id": "tono", "nombre": "Toño", "instrumento": I.GUITARRA},
	{"id": "seba", "nombre": "Seba", "instrumento": I.BAJO},
	{"id": "kevin", "nombre": "Kevin"},
	{"id": "rata", "nombre": "Rata"},
	{"id": "cata", "nombre": "Cata"},
	{"id": "fran", "nombre": "Fran"},
	{"id": "bastian", "nombre": "Bastián"},
	{"id": "cabro_fantasma", "nombre": "Cabro (fantasma)", "color_ropa": Color(0.16, 0.2, 0.28), "color_piel": Color(0.62, 0.64, 0.68)},
	{"id": "sombra", "nombre": "Sombra", "color_ropa": Color(0.04, 0.04, 0.05), "color_piel": Color(0.1, 0.1, 0.11), "color_pelo": Color(0.02, 0.02, 0.02)},
	{"id": "carabinero", "nombre": "Carabinero"},
	{"id": "paramedico", "nombre": "Paramédico"},
	{"id": "paramedica", "nombre": "Paramédica"},
	{"id": "don_tito", "nombre": "Don Tito"},
	{"id": "don_lucho", "nombre": "Don Lucho"},
	{"id": "carmen", "nombre": "Señora Carmen"},
	{"id": "don_enrique", "nombre": "Don Enrique", "con_chela": true},
	{"id": "sopaipillero", "nombre": "Sopaipillero"},
	{"id": "cuidador", "nombre": "Cuidador"},
	{"id": "senora_paradero", "nombre": "Señora del paradero"},
	{"id": "hermano", "nombre": "Hermano"},
	{"id": "cabro_esquina", "nombre": "Cabro de la esquina"},
	{"id": "cabra_esquina", "nombre": "Cabra de la esquina"},
	{"id": "nina", "nombre": "Niña"},
	{"id": "pokemona", "nombre": "Pokemona"},
	{"id": "pokemon", "nombre": "Pokemón"},
	{"id": "pokemona_punk", "nombre": "Pokemona punk"},
]
const PUBLICO := 12

var cam: Camera3D
var registro := []


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("salida="):
			salida = arg.substr(7)
		elif arg.begins_with("tiradas="):
			tiradas = int(arg.substr(8))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + salida))
	var escena := Node3D.new()
	root.add_child(escena)
	current_scene = escena
	_estudio(escena)
	for p in PERSONAJES:
		for n in tiradas:
			await _retrato(escena, p, n + 1)
	for n in PUBLICO:
		await _retrato(escena, {"id": "publico", "nombre": "Público"}, n + 1)
	var f := FileAccess.open(ProjectSettings.globalize_path("res://%s/personajes.json" % salida), FileAccess.WRITE)
	f.store_string(JSON.stringify(registro, "\t"))
	f.close()
	print("GALERIA OK: %d retratos" % registro.size())
	quit()


func _estudio(escena: Node3D) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.19)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.55
	we.environment = env
	escena.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.6, 0.45, 0)
	sol.light_energy = 1.1
	escena.add_child(sol)
	var piso := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6, 6)
	piso.mesh = pm
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.24, 0.25, 0.27)
	piso.material_override = mp
	escena.add_child(piso)
	cam = Camera3D.new()
	cam.fov = 40.0
	escena.add_child(cam)
	cam.current = true


func _retrato(escena: Node3D, p: Dictionary, n: int) -> void:
	var a := Asistente.new()
	if p["id"] != "publico":
		a.ficha = p["id"]
	for k in p:
		if k in ["id", "nombre"]:
			continue
		a.set(k, p[k])
	a.nombre = p["nombre"]
	a.sin_interaccion = true
	a.mirar_jugador = false
	a.paciencia = 9999.0
	a.pose = 0
	escena.add_child(a)
	var alto: float = 1.75 * a.altura * 0.95
	var vistas: Array[Image] = []
	# Frente y tres cuartos, cuerpo entero.
	for giro in [0.0, 0.7]:
		a.rotation.y = giro
		cam.position = Vector3(0, alto * 0.56, alto * 1.65)
		cam.look_at(Vector3(0, alto * 0.53, 0))
		vistas.append(await _foto())
	# La cara.
	a.rotation.y = 0.25
	cam.position = Vector3(0, alto * 0.94, 0.75)
	cam.look_at(Vector3(0, alto * 0.93, 0))
	vistas.append(await _foto())
	# Recorta el centro: cuerpo entero angosto, la cara cuadrada.
	var w := vistas[0].get_width()
	var h := vistas[0].get_height()
	var anchos := [int(h * 0.5), int(h * 0.5), h]
	var hoja := Image.create(anchos[0] + anchos[1] + anchos[2], h, false, vistas[0].get_format())
	var x := 0
	for i in 3:
		hoja.blit_rect(vistas[i], Rect2i((w - anchos[i]) / 2, 0, anchos[i], h), Vector2i(x, 0))
		x += anchos[i]
	var archivo := "%s_%d.png" % [p["id"], n]
	hoja.save_png(ProjectSettings.globalize_path("res://%s/%s" % [salida, archivo]))
	registro.append({"id": p["id"], "nombre": p["nombre"], "tirada": n, "archivo": archivo,
		"estilo": E.keys()[a.estilo], "mujer": a.mujer, "cara": str(a.cara), "receta": var_to_str(a.receta), "altura": a.altura,
		"piel": a.color_piel.to_html(false), "ropa": a.color_ropa.to_html(false), "pelo": a.color_pelo.to_html(false)})
	a.queue_free()
	await process_frame


func _foto() -> Image:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
