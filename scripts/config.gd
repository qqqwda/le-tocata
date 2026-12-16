extends Node
## Autoload "Config": configuración de video/controles y partidas guardadas.
## - La configuración vive en user://config.cfg y se aplica al arrancar y al cambiarla.
## - Las partidas son puntos de control (inicio de la tarde, la once) en user://partida_N.cfg.
##   juego.gd guarda con guardar_partida() y, al empezar, lee `pendiente` para retomar.

signal cambio

const RUTA := "user://config.cfg"
const SLOTS := 3
const TAMANOS: Array[Vector2i] = [Vector2i(640, 480), Vector2i(1280, 960), Vector2i(1920, 1440)]
const NOMBRES_TAMANO := ["640 x 480 (x1)", "1280 x 960 (x2)", "1920 x 1440 (x3)"]
const NOMBRES_ESCALA := ["Llenar pantalla", "Píxeles exactos (con bordes)"]
const FPS := [30, 60, 120, 0]
const NOMBRES_FPS := ["30", "60", "120", "Sin límite"]
const NOMBRES_SOMBRAS := ["Apagadas", "Bajas", "Altas"]

# ---------------------------------------------------------------- video y controles
var pantalla_completa := false
var tamano := 1
var escala := 0
var vsync := true
var limite_fps := 1
var sombras := 2
var niebla := true
var brillo := 1.0
var grano := 1.0
var fov := 75.0
var sensibilidad := 1.0
var invertir_y := false

# ---------------------------------------------------------------- audio (0..1, lineal)
const BUSES := ["Musica", "Ambiente", "Efectos", "Voces"]
var vol_general := 0.85
var vol_musica := 0.8
var vol_ambiente := 0.8
var vol_efectos := 0.9
var vol_voces := 0.7
## Diálogos en la tocata: cuántos dB suben las voces al lado del escenario (menos lejos de la banda).
var voz_tocata_db := 8.0
## Cuántos dB bajan la música y el ambiente (el público) mientras alguien habla.
var bajar_al_hablar_db := 6.0

# ---------------------------------------------------------------- partidas
## Partida que hay que retomar al cargar main.tscn ({} = partida nueva).
var pendiente: Dictionary = {}
## Slot en uso (1..SLOTS).
var slot := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_buses()
	cargar()
	aplicar()
	get_tree().node_added.connect(_al_agregar)


func cargar() -> void:
	var c := ConfigFile.new()
	if c.load(RUTA) != OK:
		return
	for k in _claves():
		set(k, c.get_value("video", k, get(k)))


func guardar() -> void:
	var c := ConfigFile.new()
	for k in _claves():
		c.set_value("video", k, get(k))
	c.save(RUTA)


func _claves() -> Array[String]:
	return ["pantalla_completa", "tamano", "escala", "vsync", "limite_fps", "sombras", "niebla", "brillo", "grano",
		"fov", "sensibilidad", "invertir_y", "vol_general", "vol_musica", "vol_ambiente", "vol_efectos", "vol_voces",
		"voz_tocata_db", "bajar_al_hablar_db"]


## Aplica todo y avisa (la escena actual ajusta cámara, niebla y post-proceso).
func aplicar() -> void:
	var w := get_window()
	if pantalla_completa:
		w.mode = Window.MODE_FULLSCREEN
	else:
		if w.mode == Window.MODE_FULLSCREEN:
			w.mode = Window.MODE_WINDOWED
		var t := TAMANOS[clampi(tamano, 0, TAMANOS.size() - 1)]
		var pantalla := DisplayServer.screen_get_usable_rect(w.current_screen).size
		while t.y > pantalla.y and t.y > 480:
			t /= 2
		if w.size != t:
			w.size = t
			w.move_to_center()
	# Llenar: la imagen sigue siendo de 480 líneas, pero se ensancha a la forma de la pantalla.
	if escala == 0:
		w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		w.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	else:
		w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		w.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = FPS[clampi(limite_fps, 0, FPS.size() - 1)]
	var vp := get_viewport()
	vp.positional_shadow_atlas_size = [0, 2048, 4096][clampi(sombras, 0, 2)]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][clampi(sombras, 0, 2)], true)
	_aplicar_audio()
	_aplicar_escena()
	cambio.emit()


func _al_agregar(n: Node) -> void:
	# Cuando aparecen la cámara del jugador o el ambiente, se les aplica la configuración.
	if n is Camera3D or n.name == "Ambiente" or n is DirectionalLight3D:
		_aplicar_a.call_deferred(n)


func _aplicar_escena() -> void:
	var raiz := get_tree().current_scene
	if raiz == null:
		return
	for n in raiz.find_children("*", "Camera3D", true, false):
		_aplicar_a(n)
	for n in raiz.find_children("*", "DirectionalLight3D", true, false):
		_aplicar_a(n)
	var amb := raiz.find_child("Ambiente", true, false)
	if amb:
		_aplicar_a(amb)


func _aplicar_a(n: Node) -> void:
	if not is_instance_valid(n):
		return
	if n is Camera3D and n.get_parent() and n.get_parent().name == "Cabeza":
		n.fov = fov
	elif n is DirectionalLight3D:
		if not n.has_meta("sombra_original"):
			n.set_meta("sombra_original", n.shadow_enabled)
		n.shadow_enabled = n.get_meta("sombra_original") and sombras > 0
	elif n.name == "Ambiente":
		var env_nodo := n.get_node_or_null("Entorno_Mundo") as WorldEnvironment
		if env_nodo and env_nodo.environment and not niebla:
			env_nodo.environment.volumetric_fog_enabled = false
		var filtro := n.get_node_or_null("Post_Proceso/Filtro") as ColorRect
		if filtro and filtro.material:
			(filtro.material as ShaderMaterial).set_shader_parameter("brillo", brillo)
			(filtro.material as ShaderMaterial).set_shader_parameter("escala_grano", grano)


# ---------------------------------------------------------------- partidas

func _ruta_slot(s: int) -> String:
	return "user://partida_%d.cfg" % s


## Datos del slot ({} si está vacío).
func info_partida(s: int) -> Dictionary:
	var c := ConfigFile.new()
	if c.load(_ruta_slot(s)) != OK:
		return {}
	return c.get_value("partida", "datos", {})


func guardar_partida(datos: Dictionary, s := -1) -> void:
	if s < 0:
		s = slot
	var d := datos.duplicate()
	d["fecha"] = Time.get_datetime_string_from_system(false, true)
	d["unix"] = Time.get_unix_time_from_system()
	var c := ConfigFile.new()
	c.set_value("partida", "datos", d)
	c.save(_ruta_slot(s))


## Directores de cada noche. main.tscn trae el de la Noche 1 (juego.gd); para las demás se le
## cambia el script al nodo Juego antes de que entre al árbol.
const DIRECTORES := {2: "res://scripts/demo/noche2.gd"}


## Abre main.tscn con el director de la noche que dice `pendiente` ("noche", 1 si no dice).
func abrir_juego(arbol: SceneTree) -> void:
	var main: Node = load("res://main.tscn").instantiate()
	var n := int(pendiente.get("noche", 1))
	if DIRECTORES.has(n):
		main.get_node("Juego").set_script(load(DIRECTORES[n]))
	arbol.change_scene_to_node(main)


func borrar_partida(s: int) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_ruta_slot(s)))


## El slot guardado más reciente (0 si no hay ninguno).
func ultima_partida() -> int:
	var mejor := 0
	var t := -1.0
	for s in range(1, SLOTS + 1):
		var d := info_partida(s)
		if not d.is_empty() and float(d.get("unix", 0.0)) > t:
			t = float(d.get("unix", 0.0))
			mejor = s
	return mejor


func primer_slot_libre() -> int:
	for s in range(1, SLOTS + 1):
		if info_partida(s).is_empty():
			return s
	return 0


# ---------------------------------------------------------------- audio

## Buses de audio (todos van al Master). Los reproductores eligen el suyo con `bus = "..."`.
func _crear_buses() -> void:
	for nombre in BUSES:
		if AudioServer.get_bus_index(nombre) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nombre)
		AudioServer.set_bus_send(i, "Master")
		if nombre in AGACHAN:
			# Lo mueve agachar(): baja mientras alguien habla. (Un compresor con sidechain bajaba
			# 20 dB en vez de 6: el de Godot es mucho más bruto de lo que dicen sus números.)
			AudioServer.add_bus_effect(i, AudioEffectAmplify.new())


func _aplicar_audio() -> void:
	var valores := {"Master": vol_general, "Musica": vol_musica, "Ambiente": vol_ambiente,
		"Efectos": vol_efectos, "Voces": vol_voces}
	for nombre in valores:
		var i := AudioServer.get_bus_index(nombre)
		if i < 0:
			continue
		var v: float = valores[nombre]
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)


## Buses que bajan mientras alguien habla (la música de la banda y el público).
const AGACHAN := ["Musica", "Ambiente"]

## cuanto: 0 = nadie habla, 1 = alguien habla (hud.gd lo va suavizando).
func agachar(cuanto: float) -> void:
	for nombre in AGACHAN:
		var i := AudioServer.get_bus_index(nombre)
		if i >= 0 and AudioServer.get_bus_effect_count(i) > 0:
			var a := AudioServer.get_bus_effect(i, 0) as AudioEffectAmplify
			if a:
				a.volume_db = -bajar_al_hablar_db * clampf(cuanto, 0.0, 1.0)


## Bus que le toca a un sonido según su nombre de archivo.
static func bus_para(nombre: String) -> String:
	if nombre.begins_with("amb_") or nombre in ["lluvia", "viento_cables"]:
		return "Ambiente"
	if nombre.begins_with("jauria") or nombre.begins_with("cables_") or nombre.begins_with("patio_de_luz") or nombre == "radio_cocina":
		return "Musica"
	return "Efectos"
