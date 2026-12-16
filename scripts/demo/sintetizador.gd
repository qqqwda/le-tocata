extends Node3D
## Música de la banda y lluvia del recuerdo. Reproduce los WAV de audio/canciones/
## (los genera tools/musica.py; no se editan a mano).
## - Modo BANDA: toca las canciones del `repertorio` en orden y al terminar vuelve a
##   empezar. `sonando = false` la pausa (como un corte de luz) y `true` la retoma donde
##   iba; si entretanto cambió el repertorio, empieza el tema nuevo desde el principio.
## - Modo LLUVIA: lluvia.wav en loop (si falta el archivo, una lluvia sintetizada).
## `velocidad` < 1 la ralentiza y la baja de tono (pitch_scale), para el final.
##
## Repertorios: "cables" (Cables Pelaos), "jauria" (la Jauría, la banda de Pato),
## "picaflores" (Los Picaflores, dúo instrumental de math rock: guitarra y batería;
## los temas 4 a 6 son los técnicos, con cambios de compás y polirritmos),
## "canaleta_rota" (Canaleta Rota, rock progresivo melódico: tocan en el living en la
## Noche 2, ver historia/banda_nueva.md),
## "patio_de_luz" (el tema de Pato, se corta de golpe a 1:17), "patio_de_luz_final"
## (el tema terminado) y "radio" (el motivo por una radio AM, en loop).
##   banda.repertorio = "cables"; banda.sonando = true

enum Modo { BANDA, LLUVIA }

const CARPETA := "res://audio/canciones/"
const REPERTORIOS := {
	"cables": ["cables_3", "cables_1", "cables_4", "cables_2", "cables_5"],
	"jauria": ["jauria_5", "jauria_1", "jauria_4", "jauria_2", "jauria_3", "jauria_6"],  # abren con "Fotolog"
	"picaflores": ["picaflores_1", "picaflores_4", "picaflores_2", "picaflores_5", "picaflores_3", "picaflores_6"],
	"canaleta_rota": ["canaleta_2", "canaleta_1", "canaleta_3", "canaleta_4", "canaleta_5"],  # abren con "Siete cuadras", cierran con "Velas"
	# El set corto del living en la Noche 2: "Siete cuadras", "Paraguas dado vuelta" y "Velas" (el
	# apagón de la cuadra cae en su coro final, ver noche2.gd).
	"canaleta_living": ["canaleta_2", "canaleta_4", "canaleta_5"],
	"patio_de_luz": ["patio_de_luz"],
	"patio_de_luz_final": ["patio_de_luz_final"],
	"radio": ["radio_cocina"],
}

@export var modo: Modo = Modo.BANDA
@export var posicional: bool = true
@export var bpm: float = 150.0  ## Sin efecto: el tempo ya viene en cada WAV.

var sonando: bool = false:
	set(v):
		if v == sonando:
			return
		sonando = v
		_actualizar()
var velocidad: float = 1.0:
	set(v):
		velocidad = v
		if _reproductor:
			_reproductor.pitch_scale = maxf(v, 0.01)
var volumen_db: float = 0.0:
	set(v):
		volumen_db = v
		if _reproductor:
			_reproductor.volume_db = v
var repertorio: String = "jauria":
	set(v):
		if v == repertorio:
			return
		if not REPERTORIOS.has(v):
			push_warning("Sintetizador: no existe el repertorio '%s'" % v)
			return
		repertorio = v
		_indice = 0
		_tema = ""
		if _reproductor:
			_reproductor.stop()
			_reproductor.stream_paused = false
		_actualizar()

static var _cache := {}

var _reproductor: Node
var _indice := 0
var _tema := ""  # nombre del WAV cargado en el reproductor ("" = ninguno)

# Lluvia sintetizada, solo si falta lluvia.wav.
var _playback: AudioStreamGeneratorPlayback
var _lp := 0.0
var _lp2 := 0.0
var _t := 0.0


## Carga audio/canciones/<nombre>.wav (importado o, si no, leyendo el archivo).
static func cargar(nombre: String) -> AudioStream:
	if _cache.has(nombre):
		return _cache[nombre]
	var ruta := CARPETA + nombre + ".wav"
	var s: AudioStream = null
	# Las grabaciones reales (audio/sfx/*.ogg) tienen prioridad sobre lo sintetizado.
	var ogg := "res://audio/sfx/" + nombre + ".ogg"
	if ResourceLoader.exists(ogg):
		s = load(ogg) as AudioStream
		_cache[nombre] = s
		return s
	if ResourceLoader.exists(ruta):
		s = load(ruta) as AudioStream
	if s == null and FileAccess.file_exists(ruta):
		s = AudioStreamWAV.load_from_file(ruta)
	if s == null:
		push_warning("Sintetizador: falta %s (corre python tools/musica.py)" % ruta)
	_cache[nombre] = s
	return s


## Devuelve el stream con o sin loop (los WAV de loop traen el punto en el archivo).
static func con_loop(s: AudioStream, en_loop: bool) -> AudioStream:
	if s is AudioStreamOggVorbis:
		if (s as AudioStreamOggVorbis).loop == en_loop:
			return s
		var o := s.duplicate() as AudioStreamOggVorbis
		o.loop = en_loop
		return o
	var w := s as AudioStreamWAV
	if w == null:
		return s
	if (w.loop_mode != AudioStreamWAV.LOOP_DISABLED) == en_loop:
		return s
	var c := w.duplicate() as AudioStreamWAV
	if en_loop:
		c.loop_mode = AudioStreamWAV.LOOP_FORWARD
		c.loop_begin = 0
		c.loop_end = int(w.get_length() * w.mix_rate)
	else:
		c.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return c


func _ready() -> void:
	if posicional:
		var r := AudioStreamPlayer3D.new()
		r.unit_size = 9.0
		r.max_db = 4.0
		_reproductor = r
	else:
		_reproductor = AudioStreamPlayer.new()
	add_child(_reproductor)
	_reproductor.bus = "Ambiente" if modo == Modo.LLUVIA else "Musica"
	_reproductor.volume_db = volumen_db
	_reproductor.pitch_scale = maxf(velocidad, 0.01)
	_reproductor.finished.connect(_al_terminar)
	if modo == Modo.LLUVIA:
		var s := cargar("lluvia")
		if s:
			_reproductor.stream = con_loop(s, true)
			_tema = "lluvia"
		else:
			var gen := AudioStreamGenerator.new()
			gen.mix_rate = 16000.0
			gen.buffer_length = 0.25
			_reproductor.stream = gen
			_reproductor.play()
			_playback = _reproductor.get_stream_playback()
	_actualizar()


func _actualizar() -> void:
	if _reproductor == null or _playback != null:
		return
	if not sonando:
		if _reproductor.playing:
			_reproductor.stream_paused = true
		return
	if modo == Modo.BANDA and _tema == "":
		_empezar_tema()
	elif _reproductor.stream_paused:
		_reproductor.stream_paused = false
	elif not _reproductor.playing:
		_reproductor.play()


func _empezar_tema() -> void:
	var lista: Array = REPERTORIOS.get(repertorio, [])
	if lista.is_empty():
		return
	_indice = _indice % lista.size()
	var nombre: String = lista[_indice]
	var s := cargar(nombre)
	if s == null:
		return
	_tema = nombre
	_reproductor.stop()
	_reproductor.stream_paused = false
	_reproductor.stream = s
	_reproductor.play()


## Nombre del tema que está sonando o en pausa ("" si ninguno) y en qué segundo va.
func tema_actual() -> String:
	return _tema


func posicion() -> float:
	if _reproductor == null or _tema == "":
		return 0.0
	return _reproductor.get_playback_position()


func _al_terminar() -> void:
	if modo != Modo.BANDA:
		return
	_indice += 1
	_tema = ""
	if sonando:
		_empezar_tema()


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var n := _playback.get_frames_available()
	var dt := velocidad / 16000.0
	for i in n:
		var s := 0.0
		if sonando:
			var r := randf() * 2.0 - 1.0
			_lp += (r - _lp) * 0.3
			_lp2 += (_lp - _lp2) * 0.05
			s = _lp * 0.35 + _lp2 * 0.6 + sin(TAU * 50.0 * _t) * 0.06
			_t += dt
		_playback.push_frame(Vector2(s, s))
