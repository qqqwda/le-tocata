@tool
extends Node3D
## Controla la hora del día: NOCHE (por defecto) o ATARDECER. Tecla N para alternar en juego.

enum Hora { ATARDECER, NOCHE }

@export var hora: Hora = Hora.NOCHE:
	set(valor):
		hora = valor
		if is_inside_tree():
			aplicar()

@export var cielo_atardecer: Material
@export var cielo_noche: Material

@onready var entorno: WorldEnvironment = $Entorno_Mundo
@onready var sol: DirectionalLight3D = $Sol_Atardecer
@onready var luna: DirectionalLight3D = $Luna
@onready var post: ColorRect = $Post_Proceso/Filtro

const PRESETS := {
	Hora.ATARDECER: {
		"ambient_light_source": Environment.AMBIENT_SOURCE_COLOR,
		"ambient_light_color": Color(0.62, 0.45, 0.5),
		"ambient_light_energy": 0.75,
		"fog_light_color": Color(0.7, 0.45, 0.42),
		"fog_density": 0.007,
		"fog_sky_affect": 0.1,
		"volumetric_fog_enabled": false,
		"volumetric_fog_density": 0.0,
		"glow_intensity": 0.7,
		"tonemap_exposure": 1.0,
	},
	Hora.NOCHE: {
		"ambient_light_source": Environment.AMBIENT_SOURCE_COLOR,
		"ambient_light_color": Color(0.3, 0.24, 0.52),
		"ambient_light_energy": 0.6,
		"fog_light_color": Color(0.07, 0.045, 0.1),
		"fog_density": 0.02,
		"fog_sky_affect": 0.15,
		"volumetric_fog_enabled": true,
		"volumetric_fog_density": 0.012,
		"glow_intensity": 1.1,
		"tonemap_exposure": 1.2,
	},
}

## Valores base del post-proceso por hora (juego.gd los vuelve a pedir tras el recuerdo).
const POST := {
	Hora.ATARDECER: {"tinte": Color(1.04, 0.97, 0.95), "grano": 0.035, "saturacion": 1.1, "contraste": 1.1},
	Hora.NOCHE: {"tinte": Color(0.96, 0.9, 1.1), "grano": 0.05, "saturacion": 1.18, "contraste": 1.12},
}


func _ready() -> void:
	aplicar()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event.is_action_pressed("cambiar_hora"):
		hora = Hora.ATARDECER if hora == Hora.NOCHE else Hora.NOCHE


func aplicar() -> void:
	var env := entorno.environment
	if env == null:
		return
	var noche := hora == Hora.NOCHE
	for propiedad in PRESETS[hora]:
		env.set(propiedad, PRESETS[hora][propiedad])
	var cielo := cielo_noche if noche else cielo_atardecer
	if cielo and env.sky:
		env.sky.sky_material = cielo
	sol.visible = not noche
	luna.visible = noche
	restaurar_post()


## Devuelve el post-proceso a los valores base de la hora actual.
func restaurar_post() -> void:
	if post and post.material:
		var m := post.material as ShaderMaterial
		for clave in POST[hora]:
			m.set_shader_parameter(clave, POST[hora][clave])
