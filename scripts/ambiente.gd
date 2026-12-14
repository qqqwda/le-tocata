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
		"ambient_light_source": Environment.AMBIENT_SOURCE_SKY,
		"ambient_light_color": Color(0.6, 0.45, 0.4),
		"ambient_light_energy": 0.6,
		"fog_light_color": Color(0.75, 0.5, 0.42),
		"fog_density": 0.045,
		"fog_sky_affect": 0.35,
		"volumetric_fog_enabled": false,
		"volumetric_fog_density": 0.0,
		"glow_intensity": 0.6,
		"tonemap_exposure": 1.0,
	},
	Hora.NOCHE: {
		"ambient_light_source": Environment.AMBIENT_SOURCE_COLOR,
		"ambient_light_color": Color(0.16, 0.17, 0.3),
		"ambient_light_energy": 0.35,
		"fog_light_color": Color(0.03, 0.03, 0.06),
		"fog_density": 0.05,
		"fog_sky_affect": 0.6,
		"volumetric_fog_enabled": true,
		"volumetric_fog_density": 0.03,
		"glow_intensity": 1.0,
		"tonemap_exposure": 1.15,
	},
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
	if post and post.material:
		var m := post.material as ShaderMaterial
		m.set_shader_parameter("tinte", Color(0.92, 0.95, 1.08) if noche else Color(1.05, 0.98, 0.92))
		m.set_shader_parameter("grano", 0.06 if noche else 0.035)
