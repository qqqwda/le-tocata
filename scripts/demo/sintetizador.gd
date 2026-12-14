extends Node3D
## Audio procedural (sin archivos): una banda punk en loop o lluvia con un zumbido grave.
## `sonando` pausa/reanuda; `velocidad` < 1 la ralentiza y baja el tono (para el final).

enum Modo { BANDA, LLUVIA }

@export var modo: Modo = Modo.BANDA
@export var posicional: bool = true
@export var bpm: float = 150.0

var sonando: bool = false
var velocidad: float = 1.0
var volumen_db: float = 0.0:
	set(v):
		volumen_db = v
		if _reproductor:
			_reproductor.volume_db = v

const MEZCLA := 16000.0
const ACORDES: Array[float] = [82.41, 65.41, 98.0, 73.42]  # Mi, Do, Sol, Re

var _reproductor: Node
var _playback: AudioStreamGeneratorPlayback
var _t: float = 0.0
var _lp: float = 0.0
var _lp2: float = 0.0
var _ruido_prev: float = 0.0


func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MEZCLA
	gen.buffer_length = 0.25
	if posicional:
		var r := AudioStreamPlayer3D.new()
		r.unit_size = 9.0
		r.max_db = 4.0
		r.stream = gen
		_reproductor = r
	else:
		var r2 := AudioStreamPlayer.new()
		r2.stream = gen
		_reproductor = r2
	add_child(_reproductor)
	_reproductor.volume_db = volumen_db
	_reproductor.play()
	_playback = _reproductor.get_stream_playback()


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var n := _playback.get_frames_available()
	var dt := velocidad / MEZCLA
	for i in n:
		var s := 0.0
		if sonando:
			s = _banda() if modo == Modo.BANDA else _lluvia()
			_t += dt
		_playback.push_frame(Vector2(s, s))


func _saw(x: float) -> float:
	return 2.0 * (x - floorf(x)) - 1.0


func _banda() -> float:
	var paso := 30.0 / bpm  # corchea
	var idx := int(_t / paso)
	var ts := fmod(_t, paso)
	var s8 := idx % 8
	var compas := int(_t / (paso * 8.0))
	var f: float = ACORDES[(compas / 2) % ACORDES.size()]
	var r := randf() * 2.0 - 1.0
	var out := 0.0
	# Bombo
	if s8 == 0 or s8 == 3 or s8 == 4:
		out += sin(TAU * (50.0 * ts + 3.0 * (1.0 - exp(-40.0 * ts)))) * exp(-ts * 14.0) * 0.9
	# Caja
	if s8 == 2 or s8 == 6:
		out += r * exp(-ts * 18.0) * 0.45 + sin(TAU * 190.0 * ts) * exp(-ts * 25.0) * 0.25
	# Hi-hat (ruido con paso alto barato)
	var hat := r - _ruido_prev
	_ruido_prev = r
	out += hat * exp(-ts * 70.0) * 0.12
	# Guitarra distorsionada: power chord con palm mute
	var g := _saw(f * 2.0 * _t) + _saw(f * 2.0 * 1.4983 * _t) + _saw(f * 4.0 * _t) * 0.5
	g *= 0.55 + 0.45 * exp(-ts * 8.0)
	out += tanh(g * 2.5) * 0.22
	# Bajo
	_lp += (_saw(f * _t) - _lp) * 0.15
	out += _lp * 0.35
	return tanh(out * 1.2) * 0.7


func _lluvia() -> float:
	var r := randf() * 2.0 - 1.0
	_lp += (r - _lp) * 0.3
	_lp2 += (_lp - _lp2) * 0.05
	var zumbido := sin(TAU * 55.0 * _t) * 0.07 * (0.6 + 0.4 * sin(_t * 0.7))
	return _lp * 0.35 + _lp2 * 0.6 + zumbido
