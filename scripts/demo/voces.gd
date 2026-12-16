extends RefCounted
## Voces de diálogo a lo Undertale: cada personaje tiene un "blip" propio (tono, timbre y
## caída) que suena mientras se escribe su texto. Se sintetizan al vuelo y se guardan en caché.
## Uso (hud.gd):  var s := Voces.blip("Abuela")  ->  AudioStreamWAV
##                Voces.perfil("Abuela").tono_var  ->  cuánto varía el tono entre letras.

const MEZCLA := 22050

## nombre -> [frecuencia Hz, timbre (0 seno .. 1 cuadrada), duración s, variación de tono, cada cuántas letras]
const PERFILES := {
	"": [520.0, 0.0, 0.025, 0.0, 2],            # narración: un clic de máquina de escribir, seco
	"Nico": [210.0, 0.55, 0.05, 0.05, 2],
	"Abuela": [300.0, 0.15, 0.065, 0.08, 3],     # suave, lenta, un poco temblorosa
	"Don Lucho": [125.0, 0.7, 0.06, 0.04, 2],
	"Don Tito": [140.0, 0.6, 0.055, 0.04, 2],
	"Señora Carmen": [330.0, 0.45, 0.05, 0.06, 2],
	"Kevin": [260.0, 0.9, 0.035, 0.12, 1],       # rápido y nervioso
	"Vale": [360.0, 0.35, 0.045, 0.05, 2],
	"Pato": [190.0, 0.2, 0.07, 0.02, 3],         # el recuerdo: grave y lejano
	"Chofer": [110.0, 0.85, 0.05, 0.05, 2],
	"Carabinero": [150.0, 0.95, 0.045, 0.02, 2],
	"Don Enrique": [118.0, 0.5, 0.07, 0.12, 2],  # el curao arrastra las palabras
	"Hermano": [175.0, 0.75, 0.05, 0.03, 2],
	# Canaleta Rota (Noche 2): la Ro habla bajito, la Coni cuenta, el Pelusa atropella las palabras.
	"Ro": [340.0, 0.2, 0.055, 0.04, 3],
	"Coni": [385.0, 0.5, 0.04, 0.03, 2],
	"Joaco": [185.0, 0.4, 0.05, 0.05, 2],
	"Pelusa": [150.0, 0.8, 0.04, 0.1, 1],
	"Cristóbal": [205.0, 0.1, 0.06, 0.02, 2],
}

## Nombres que suenan a voz de mujer cuando no están en la tabla.
const MUJERES := ["Señora", "Cabra", "Niña", "Pokemona", "Vecina", "Abuela", "Vale", "Carmen", "Seba"]

static var _cache := {}


static func perfil(quien: String) -> Array:
	if PERFILES.has(quien):
		return PERFILES[quien]
	# Desconocidos: tono derivado del nombre (siempre el mismo para el mismo nombre).
	var h := absi(hash(quien))
	var mujer := false
	for m in MUJERES:
		if quien.begins_with(m):
			mujer = true
	var base := 290.0 if mujer else 165.0
	return [base * (0.85 + (h % 30) / 100.0), 0.3 + (h % 50) / 100.0, 0.045, 0.05, 2]


static func blip(quien: String) -> AudioStreamWAV:
	var p := perfil(quien)
	var clave := "%s_%s_%s" % [p[0], p[1], p[2]]
	if _cache.has(clave):
		return _cache[clave]
	var f: float = p[0]
	var timbre: float = p[1]
	var dur: float = p[2]
	var n := int(MEZCLA * dur)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	var fase := 0.0
	for i in n:
		var t := float(i) / MEZCLA
		var env := minf(1.0, t / 0.003) * pow(1.0 - float(i) / n, 1.6)
		fase += f * (1.0 - 0.15 * float(i) / n) / MEZCLA  # cae un poco, como una sílaba
		var seno := sin(TAU * fase)
		var cuadrada := 1.0 if fmod(fase, 1.0) < 0.5 else -1.0
		var v := lerpf(seno, cuadrada, timbre) * 0.55
		if quien == "":
			v = (randf() * 2.0 - 1.0) * 0.5 * pow(1.0 - float(i) / n, 4.0)  # clic de tecla
		datos.encode_s16(i * 2, int(clampf(v * env, -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = MEZCLA
	s.stereo = false
	s.data = datos
	_cache[clave] = s
	return s
