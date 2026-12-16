extends SceneTree
## Fotos del interior de la casa para revisarla: cada pieza mirando a sus cuatro muros, la
## escalera desde abajo y desde arriba, y el segundo piso.
## Uso: godot --path . --resolution 640x480 -s res://tools/captura_casa.gd -- [noche=1|2] [salida=capturas/casa_n1] [solo=living,escalera]
## Noche 1: abre la tocata (atajo, no guarda). Noche 2: la tocata del living en mudanza.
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
}

var _cam: Camera3D


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var args := {"noche": "1", "salida": "", "solo": ""}
	for arg in OS.get_cmdline_user_args():
		var partes := arg.split("=", true, 1)
		if partes.size() == 2:
			args[partes[0]] = partes[1]
	var noche := int(args["noche"])
	var salida: String = args["salida"] if args["salida"] != "" else "capturas/casa_n%d" % noche
	var ruta := ProjectSettings.globalize_path("res://" + salida)
	DirAccess.make_dir_recursive_absolute(ruta)
	var solo: PackedStringArray = str(args["solo"]).split(",", false)

	var cfg := root.get_node("Config")
	if noche == 2:
		cfg.pendiente = {"punto": "n2_tocata", "noche": 2, "atajo": true, "alargador_nuevo": true}
	else:
		cfg.pendiente = {"punto": "tocata", "lugar": "Atajo · La tocata", "plata": 5000}
	cfg.abrir_juego(self)
	await create_timer(5.0).timeout
	var escena: Node3D = current_scene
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
	quit()
