extends Light3D
## Hace variar la energía de una luz: temblor suave (ampolleta) y cortes breves (fluorescente).

@export_range(0.0, 1.0) var temblor: float = 0.12
@export var velocidad: float = 6.0
## Cortes por segundo, en promedio. 0 = nunca se corta.
@export var cortes_por_segundo: float = 0.0

var _base: float
var _ruido := FastNoiseLite.new()
var _t: float = 0.0
var _apagada: float = 0.0


func _ready() -> void:
	_base = light_energy
	_ruido.seed = randi()
	_ruido.frequency = 1.0


func _process(delta: float) -> void:
	_t += delta * velocidad
	if _apagada > 0.0:
		_apagada -= delta
		light_energy = _base * 0.05
		return
	if cortes_por_segundo > 0.0 and randf() < cortes_por_segundo * delta:
		_apagada = randf_range(0.04, 0.18)
	light_energy = _base * (1.0 + _ruido.get_noise_1d(_t) * temblor * 2.0)
