#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Genera la música y los ambientes del demo en audio/canciones/*.wav.

Las bandas suenan con instrumentos reales: muestras CC0 en audio/instrumentos/
(batería Big Rusty Drums, guitarra DI Emilyguitar y bajo DI Growlybass, ver
LICENCIAS.md; las prepara tools/preparar_instrumentos.py). Las guitarras pasan
por `ampli` (saturación a válvula con sobremuestreo) y `gabinete` (parlante de
12" hecho con EQ), y la mezcla está en `mezclar_real`. Las voces siguen siendo
sintéticas y van muy atrás.

Las guitarras limpias entienden técnicas de mano izquierda como prefijo de la nota
(ver TECNICAS): "A4 hC5 pA4" es hammer-on y pull-off, "tE5" tapping, "sC5" slide
y "vG4" vibrato. Una nota ligada calla la que sonaba en la misma cuerda y suena
sin ataque de púa (`nota_articulada`).

Si falta esa carpeta (o soundfile/scipy), o con MUSICA_SINTETICA=1, todo sale de
la síntesis original, idéntica bit a bit a la de antes. Siempre es determinista:
- Guitarras con Karplus-Strong (cuerda pulsada con retardo fraccional para
  que afinen bien). Las distorsionadas pasan por tanh y un "parlante" barato.
- Bajo aditivo (armónicos que decaen) con un poco de saturación.
- Batería sintetizada: bombo con barrido de tono, caja con ruido filtrado,
  hi-hat, ride y platillos con parciales metálicos, toms.
- "Voces" por síntesis aditiva con formantes (coro gritado de Cables Pelaos).
- Mezcla con reverb de patio, compresión y limitador suave.

WAV mono, 16 bits, 22050 Hz. Los loops (ambientes, radio, lluvia) llevan un
bloque "smpl" con el punto de loop, que el importador de Godot respeta.

Uso:  python tools/musica.py            (genera todo)
      python tools/musica.py jauria_1   (solo esos)
"""
import os
import struct
import sys
import zlib

import numpy as np

SR = 22050
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SALIDA = os.path.join(RAIZ, "audio", "canciones")


def semilla(*cosas):
	return zlib.crc32(repr(cosas).encode("utf-8"))


# ======================================================================
# Muestras de instrumentos reales (audio/instrumentos/, ver LICENCIAS.md)
# Las prepara tools/preparar_instrumentos.py. Si faltan (o falta soundfile
# o scipy) todo vuelve a la síntesis de siempre.
# ======================================================================

INSTRUMENTOS = os.path.join(RAIZ, "audio", "instrumentos")
try:
	import soundfile as _sf
	from scipy.signal import resample_poly as _resample_poly
	USAR_MUESTRAS = all(os.path.isdir(os.path.join(INSTRUMENTOS, d)) for d in ("bateria", "guitarra", "bajo"))
except ImportError:
	USAR_MUESTRAS = False
if os.environ.get("MUSICA_SINTETICA"):
	USAR_MUESTRAS = False

_cache_archivo = {}


def _archivo(sub, nombre_a):
	"""Muestra mono a SR, o None si no existe."""
	clave = (sub, nombre_a)
	if clave not in _cache_archivo:
		ruta = os.path.join(INSTRUMENTOS, sub, nombre_a + ".flac")
		x = None
		if os.path.exists(ruta):
			x, sr = _sf.read(ruta, dtype="float64", always_2d=True)
			x = x.mean(axis=1)
			if sr != SR:
				g = np.gcd(int(sr), SR)
				x = _resample_poly(x, SR // g, int(sr) // g)
		_cache_archivo[clave] = x
	return _cache_archivo[clave]


_indice = {}


def _notas_disponibles(sub):
	"""Notas MIDI muestreadas de guitarra o bajo (cada tercera menor)."""
	if sub not in _indice:
		ms = set()
		for f in os.listdir(os.path.join(INSTRUMENTOS, sub)):
			p = f[:-5].split("_")
			if f.endswith(".flac") and p[0].isdigit():
				ms.add(int(p[0]))
		_indice[sub] = np.array(sorted(ms))
	return _indice[sub]


_cache_tono = {}


def _transpuesta(sub, nombre_a, semis):
	"""Cambia el tono remuestreando (a 2x para no ensuciar): |semis| <= 2 en la práctica."""
	clave = (sub, nombre_a, round(semis, 3))
	if clave in _cache_tono:
		return _cache_tono[clave]
	x = _archivo(sub, nombre_a)
	if x is not None and abs(semis) > 1e-3:
		x2 = _resample_poly(x, 2, 1)
		r = 2.0 ** (semis / 12.0)
		pos = np.arange(0, len(x2) - 1, 2 * r)
		x = np.interp(pos, np.arange(len(x2)), x2)
		if r > 1.0:  # lo que subió por encima de Nyquist se va
			x = filtrar(x, hi=SR / 2 / r * 0.95, orden=6)
	_cache_tono[clave] = x
	return x


def _nota_real(sub, m, capa, rr, fmt="%d_%d_%d"):
	"""Busca la muestra más cercana a la nota `m` (fraccional) y la afina."""
	ms = _notas_disponibles(sub)
	d = ms - m
	# ante empate se prefiere bajar una muestra más aguda (suena más natural)
	i = int(np.argmin(np.abs(d) - 1e-6 * np.sign(d)))
	base = int(ms[i])
	nombre_a = fmt % ((base, capa, rr) if fmt.count("%d") == 3 else (base, rr))
	x = _transpuesta(sub, nombre_a, m - base)
	if x is None and rr:
		return _nota_real(sub, m, capa, 0, fmt)
	return x


def _a_largo(x, n, rel=0.02):
	"""Recorta o rellena a `n` muestras y apaga la cuerda al final (mano que la para)."""
	out = np.zeros(n)
	k = min(n, len(x))
	out[:k] = x[:k]
	r = min(n, int(rel * SR))
	out[n - r:] *= np.linspace(1, 0, r) ** 2
	return out


# ======================================================================
# Notas
# ======================================================================

_PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
_NOMBRES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]


def midi(n):
	"""'Bb2' -> 46, 'F#4' -> 66, 'C5' -> 72."""
	pc = _PC[n[0]]
	i = 1
	while i < len(n) and n[i] in "#b":
		pc += 1 if n[i] == "#" else -1
		i += 1
	return pc + 12 * (int(n[i:]) + 1)


def nombre(m):
	return "%s%d" % (_NOMBRES[m % 12], m // 12 - 1)


def hz(m):
	return 440.0 * 2.0 ** ((m - 69.0) / 12.0)


def transponer(n, semis):
	return nombre(midi(n) + semis)


# ======================================================================
# Filtros (por FFT, fase cero) y utilidades de señal
# ======================================================================

def _largo_fft(n):
	return 1 << int(np.ceil(np.log2(max(n, 2))))


def filtrar(x, lo=None, hi=None, orden=2, picos=(), circular=False):
	"""Paso alto `lo` y paso bajo `hi` tipo Butterworth (solo magnitud) más
	picos (frecuencia, dB, ancho en Hz). `circular` no rellena: sirve para loops."""
	n = len(x)
	if n == 0:
		return x
	N = n if circular else _largo_fft(n + 2048)
	X = np.fft.rfft(x, N)
	f = np.fft.rfftfreq(N, 1.0 / SR)
	H = np.ones_like(f)
	if hi:
		H /= np.sqrt(1.0 + (f / hi) ** (2 * orden))
	if lo:
		H /= np.sqrt(1.0 + (lo / np.maximum(f, 1e-3)) ** (2 * orden))
	for (f0, db, ancho) in picos:
		g = 10.0 ** (db / 20.0)
		H *= 1.0 + (g - 1.0) / (1.0 + ((f - f0) / ancho) ** 2)
	return np.fft.irfft(X * H, N)[:n]


def convolver(x, ir, circular=False):
	n = len(x)
	if circular:
		return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, n), n)
	N = _largo_fft(n + len(ir))
	return np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N)[:n]


def ruido_suave(rng, n, puntos_por_seg=2.0, circular=False):
	"""Ruido lento entre -1 y 1 (interpolado), para modulaciones."""
	k = max(4, int(n / SR * puntos_por_seg))
	v = rng.uniform(-1, 1, k + 1)
	if circular:
		v[-1] = v[0]
	xs = np.linspace(0, k, n, endpoint=not circular)
	return np.interp(xs, np.arange(k + 1), v)


def ventana_movil(x, w):
	w = max(1, int(w))
	c = np.cumsum(np.concatenate(([0.0], x)))
	y = (c[w:] - c[:-w]) / w
	pad = w // 2
	return np.concatenate((np.full(pad, y[0]), y, np.full(len(x) - len(y) - pad, y[-1])))


def minimo_movil(x, w):
	w = max(1, int(w))
	if w <= 1:
		return x.copy()
	p = np.pad(x, (w // 2, w - 1 - w // 2), mode="edge")
	return np.lib.stride_tricks.sliding_window_view(p, w).min(axis=1)


def rms_activo(x):
	"""RMS de los tramos que suenan (ignora silencios)."""
	b = 2048
	n = len(x) // b
	if n == 0:
		return float(np.sqrt(np.mean(x ** 2)) + 1e-12)
	e = np.sqrt(np.mean(x[: n * b].reshape(n, b) ** 2, axis=1))
	activos = e[e > e.max() * 10 ** (-40 / 20)]
	return float(np.sqrt(np.mean(activos ** 2)) + 1e-12)


def db(x):
	return 20 * np.log10(max(x, 1e-12))


# ======================================================================
# Instrumentos
# ======================================================================

_cache_ks = {}


def ks(m, dur, brillo=0.7, t60=3.0, var=0, pos=0.18):
	"""Cuerda pulsada Karplus-Strong. Filtro de 3 coeficientes = promedio
	clásico + retardo fraccional, así la nota queda afinada."""
	clave = (round(m, 2), round(dur, 2), brillo, t60, var, pos)
	if clave in _cache_ks:
		return _cache_ks[clave]
	if USAR_MUESTRAS:
		_cache_ks[clave] = guitarra_real(m, dur, brillo, t60, var)
		return _cache_ks[clave]
	f = hz(m)
	P = SR / f
	N = int(np.floor(P - 0.5))
	fr = P - 0.5 - N
	h0, h1, h2 = 0.5 * (1 - fr), 0.5, 0.5 * fr
	n = max(int(dur * SR), 16)
	L = max(n, N + 3)
	y = np.zeros(L)
	rng = np.random.default_rng(semilla("ks", round(m, 2), var))
	exc = rng.uniform(-1, 1, N + 2)
	for _ in range(int(round((1 - brillo) * 6))):
		exc = 0.5 * (exc + np.roll(exc, 1))
	d = max(1, int(pos * N))
	exc = exc - 0.7 * np.roll(exc, d)  # posición de la uñeta
	exc -= exc.mean()
	exc /= np.max(np.abs(exc)) + 1e-9
	y[: N + 2] = exc
	g = 10.0 ** (-3.0 / (t60 * f))
	k = N + 2
	while k < L:
		e = min(k + N, L)
		y[k:e] = g * (h0 * y[k - N:e - N] + h1 * y[k - N - 1:e - N - 1] + h2 * y[k - N - 2:e - N - 2])
		k = e
	out = y[:n].copy()
	rel = min(n, int(0.012 * SR))
	out[n - rel:] *= np.linspace(1, 0, rel)
	_cache_ks[clave] = out
	return out


def guitarra_real(m, dur, brillo=0.7, t60=3.0, var=0):
	"""Nota de guitarra DI muestreada (Epiphone, ver LICENCIAS.md). Misma firma que
	`ks`: brillo alto = púa fuerte (capa f); t60 corto = palm mute o nota apagada."""
	n = max(int(dur * SR), 16)
	capa = 1 if brillo >= 0.9 else 0
	x = _nota_real("guitarra", m, capa, var % 3)
	out = _a_largo(x, n, 0.015)
	if t60 < 0.8:
		# palm mute: la palma frena la cuerda y se come los agudos
		t = np.arange(n) / SR
		out *= np.exp(-6.9 * t / max(t60, 0.05))
		out = filtrar(out, hi=900 + 1400 * brillo, orden=2)
		r = min(n, int(0.01 * SR))
		out[n - r:] *= np.linspace(1, 0, r)
	return out


def acorde_power(raiz, dur, apagado, var):
	"""Power chord (raíz, quinta, octava) rasgueado. `apagado` = palm mute."""
	n = int(dur * SR)
	s = np.zeros(n + int(0.03 * SR))
	desafino = (0.0, 0.05, -0.04)
	for i, iv in enumerate((0, 7, 12)):
		m = raiz + iv + desafino[i] * (1 + var % 2)
		if apagado:
			nota = ks(m, min(dur, 0.35), 0.45, 0.22, var % 3)
		else:
			nota = ks(m, min(dur, 4.0), 0.95, 2.6, var % 3)
		off = int((0.005 * i) * SR)
		s[off:off + len(nota)] += nota * (0.8 if i == 2 else 1.0)
	s = s[:n]
	rel = min(n, int(0.015 * SR))
	s[n - rel:] *= np.linspace(1, 0, rel)
	return s


_cache_art = {}


def _con_tono(x, semis):
	"""Lee `x` con un tono que cambia en el tiempo (`semis` por muestra de salida)."""
	pos = np.concatenate(([0.0], np.cumsum(2.0 ** (semis[:-1] / 12.0))))
	pos = np.minimum(pos, len(x) - 1)
	return np.interp(pos, np.arange(len(x)), x)


def nota_articulada(m, dur, tec, brillo=0.72, t60=3.2, var=0):
	"""Nota tocada con la mano izquierda (o con tapping). Sin púa no hay ataque:
	se usa la muestra desde después del golpe de púa, más suave y más opaca, que
	es lo que hace que un hammer-on suene ligado y no como otra nota picada."""
	clave = (round(m, 2), round(dur, 2), tec, brillo, t60, var)
	if clave in _cache_art:
		return _cache_art[clave]
	n = max(int(dur * SR), 16)
	salto, fundido, g, hi = 0.0, 0.0, 1.0, None
	if "h" in tec:
		salto, fundido, g, hi = 0.035, 0.004, 0.62, 3200
	elif "p" in tec:
		salto, fundido, g, hi = 0.014, 0.0015, 0.78, 4200  # el dedo engancha la cuerda: algo de ataque
	elif "t" in tec:
		salto, fundido, g, hi = 0.025, 0.001, 0.8, None
	fuente = ks(m, dur + salto + 0.35, brillo, t60, var)
	i0 = int(salto * SR)
	x = fuente[i0:]
	t = np.arange(n) / SR
	semis = np.zeros(n)
	if "s" in tec:
		semis += -2.0 * np.clip(1 - t / 0.07, 0, 1) ** 1.5  # sube los dos trastes deslizando
	if "v" in tec:
		semis += 0.22 * np.sin(2 * np.pi * 5.3 * t) * np.clip((t - 0.22) / 0.25, 0, 1)
	x = _con_tono(x, semis) if np.any(semis) else x[:n].copy()
	if len(x) < n:
		x = np.concatenate([x, np.zeros(n - len(x))])
	if hi:
		x = filtrar(x, hi=hi, orden=1)
	if fundido:
		f = int(fundido * SR)
		x[:f] *= np.linspace(0, 1, f)
	if "t" in tec:
		# el golpe del dedo contra el traste: un clic corto y medio sordo
		rng = np.random.default_rng(semilla("tap", round(m, 2), var))
		k = int(0.006 * SR)
		clic = filtrar(rng.uniform(-1, 1, k) * np.exp(-np.arange(k) / (0.0012 * SR)), lo=900, hi=4500)
		x[:k] += 0.25 * np.max(np.abs(x[:int(0.05 * SR)])) * clic / (np.max(np.abs(clic)) + 1e-9)
	r = min(n, int(0.015 * SR))
	x[n - r:] *= np.linspace(1, 0, r)
	_cache_art[clave] = g * x
	return _cache_art[clave]


_cache_bajo = {}


def nota_bajo(m, dur, apagado=False, var=0):
	clave = (m, round(dur, 2), apagado, var % 4)
	if clave in _cache_bajo:
		return _cache_bajo[clave]
	n = max(int(dur * SR), 32)
	if USAR_MUESTRAS:
		# Jazz Bass DI (ver LICENCIAS.md): var elige capa (f/ff) y round robin;
		# las apagadas usan las muestras de staccato
		if apagado:
			x = _nota_real("bajo", m, 0, var % 3, fmt="%d_st_%d")
		else:
			x = _nota_real("bajo", m, (var // 2) % 2, var % 2)
		s = _a_largo(x, n, 0.025)
		_cache_bajo[clave] = s
		return s
	t = np.arange(n) / SR
	f = hz(m)
	s = np.zeros(n)
	rng = np.random.default_rng(semilla("bajo", m, var % 2))
	k = 1
	while k <= 12 and k * f < 3500:
		s += (1.0 / k ** 1.3) * np.sin(2 * np.pi * k * f * t + rng.uniform(0, 6.28)) * np.exp(-t * k * (0.9 if not apagado else 3.0))
		k += 1
	env = (1 - np.exp(-t / 0.004)) * np.exp(-t / (0.22 if apagado else 1.6))
	s = np.tanh(1.6 * s) * env
	s += rng.standard_normal(n) * np.exp(-t * 300) * 0.15  # púa
	rel = min(n, int(0.02 * SR))
	s[n - rel:] *= np.linspace(1, 0, rel)
	_cache_bajo[clave] = s
	return s


# --- Voces por formantes ------------------------------------------------

VOCALES = {
	"a": [(800, 90, 1.0), (1150, 100, 0.5), (2900, 160, 0.14), (3500, 200, 0.07)],
	"o": [(480, 70, 1.0), (840, 90, 0.4), (2830, 160, 0.09)],
	"e": [(450, 70, 1.0), (1850, 120, 0.32), (2600, 160, 0.2)],
	"u": [(330, 60, 1.0), (750, 80, 0.16), (2400, 150, 0.05)],
}


def _formante(fk, vocal):
	a = np.full_like(fk, 0.012)
	for (F, B, A) in VOCALES[vocal]:
		a += A / (1.0 + ((fk - F) / B) ** 2)
	return a


def nota_voz(m, dur, vocal="o", grito=False, var=0):
	n = max(int(dur * SR), 64)
	t = np.arange(n) / SR
	rng = np.random.default_rng(semilla("voz", m, round(dur, 2), vocal, var))
	f0 = hz(m)
	f = f0 * (1 - 0.07 * np.exp(-t / 0.045))  # entra desde abajo
	f *= 1 + 0.013 * np.sin(2 * np.pi * 5.4 * t + var) * np.clip((t - 0.15) / 0.2, 0, 1)
	f *= 1 + 0.005 * ruido_suave(rng, n, 30)
	fase = 2 * np.pi * np.cumsum(f) / SR
	s = np.zeros(n)
	K = int(5200 / f0)
	inclin = 0.55 if grito else 1.0
	for k in range(1, K + 1):
		s += _formante(k * f, vocal) / k ** inclin * np.sin(k * fase)
	s /= np.max(np.abs(s)) + 1e-9
	aire = filtrar(rng.standard_normal(n), lo=1500, hi=6000) * (0.25 if grito else 0.06)
	s += aire
	if grito:
		s = np.tanh(2.8 * s)
	ataque = 0.012 if grito else 0.03
	env = np.clip(t / ataque, 0, 1) * np.clip((dur - t) / 0.07, 0, 1)
	return s * env


# --- Batería --------------------------------------------------------------

_cache_bat = {}


CAPAS_BAT = (0.45, 0.85)  # fuerza bajo la que se usa la capa suave / media


def muestra(nombre_inst, var, fuerza=None):
	"""Golpe de batería. Con muestras reales (Big Rusty Drums, ver LICENCIAS.md)
	`fuerza` elige la capa (suave, media, fuerte) y `var` el round robin; el
	volumen lo sigue poniendo quien llama."""
	if USAR_MUESTRAS:
		capa = 2 if fuerza is None else (0 if fuerza < CAPAS_BAT[0] else (1 if fuerza < CAPAS_BAT[1] else 2))
		clave = ("real", nombre_inst, capa, var)
		if clave not in _cache_bat:
			x = None
			for rr in (var % 4, var % 3, var % 2, 0):
				x = _archivo("bateria", "%s_%d_%d" % ({"h": "hc", "H": "ha"}.get(nombre_inst, nombre_inst), capa, rr))
				if x is not None:
					break
			if x is None:
				raise ValueError(nombre_inst)
			_cache_bat[clave] = x
		return _cache_bat[clave]
	clave = (nombre_inst, var)
	if clave in _cache_bat:
		return _cache_bat[clave]
	rng =np.random.default_rng(semilla("bat", nombre_inst, var))

	def tiempo(seg):
		n = int(seg * SR)
		return n, np.arange(n) / SR

	if nombre_inst == "k":
		n, t = tiempo(0.5)
		f = 47 + 100 * np.exp(-t * 30) + var
		s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 6.5)
		clic = filtrar(rng.standard_normal(n) * np.exp(-t * 380), lo=1200, hi=6000) * 0.35
		s = np.tanh(1.7 * (s + clic))
	elif nombre_inst == "s":
		n, t = tiempo(0.38)
		tono = 0.55 * np.sin(2 * np.pi * (186 + 3 * var) * t) * np.exp(-t * 22) + 0.25 * np.sin(2 * np.pi * 332 * t) * np.exp(-t * 30)
		r = filtrar(rng.standard_normal(n), lo=1100, hi=8500)
		r = r / (np.max(np.abs(r)) + 1e-9) * np.exp(-t * 13)
		s = np.tanh(1.4 * (tono + 0.9 * r))
	elif nombre_inst in ("h", "H"):
		n, t = tiempo(0.12 if nombre_inst == "h" else 0.6)
		r = filtrar(rng.standard_normal(n), lo=6500, hi=10500)
		s = r * np.exp(-t * (60 if nombre_inst == "h" else 6.5))
	elif nombre_inst in ("r", "c"):
		ride = nombre_inst == "r"
		n, t = tiempo(2.0 if ride else 3.0)
		parc = np.array([612, 1087, 1690, 2351, 3063, 3877, 4720]) * (1 + 0.008 * var)
		met = sum(np.sin(2 * np.pi * p * t + rng.uniform(0, 6)) * np.exp(-t * (1.5 + i * 0.6)) for i, p in enumerate(parc))
		r = filtrar(rng.standard_normal(n), lo=(5000 if ride else 2600), hi=10500)
		r /= np.max(np.abs(r)) + 1e-9
		if ride:
			s = 0.12 * met * np.exp(-t * 2.0) + 0.5 * r * np.exp(-t * 2.5) + r * np.exp(-t * 70) * 0.8
		else:
			s = 0.08 * met + r * np.exp(-t * 1.3) * (1 - np.exp(-t * 400))
	elif nombre_inst == "a":  # aro (cross-stick)
		n, t = tiempo(0.12)
		s = (np.sin(2 * np.pi * 520 * t) + 0.6 * np.sin(2 * np.pi * 1180 * t)) * np.exp(-t * 60)
		s += filtrar(rng.standard_normal(n), lo=2000, hi=6000) * np.exp(-t * 90) * 2
	elif nombre_inst in ("1", "2", "3"):  # toms
		f0 = {"1": 190, "2": 140, "3": 100}[nombre_inst] * (1 + 0.01 * var)
		n, t = tiempo(0.6)
		f = f0 * (1 + 0.45 * np.exp(-t * 28))
		s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)
		s += filtrar(rng.standard_normal(n), lo=800, hi=5000) * np.exp(-t * 45) * 0.3
		s = np.tanh(1.3 * s)
	else:
		raise ValueError(nombre_inst)
	s = s / (np.max(np.abs(s)) + 1e-9)
	_cache_bat[clave] = s
	return s


# ======================================================================
# Secuenciador
# ======================================================================

# Afinaciones (grave -> agudo). La Jauría y el tema del Pato van en abierta.
ESTANDAR = ("E2", "A2", "D3", "G3", "B3", "E4")
FACGCE = ("F2", "A2", "C3", "G3", "C4", "E4")


class Pista:
	def __init__(self, segundos):
		self.x = np.zeros(int(segundos * SR))

	def poner(self, t, s, g=1.0):
		i = int(round(t * SR))
		if i < 0:
			s = s[-i:]
			i = 0
		j = min(len(self.x), i + len(s))
		if j > i:
			self.x[i:j] += g * s[: j - i]


def _pasos(seq):
	return seq.split() if isinstance(seq, str) else list(seq)


# Técnicas de mano izquierda, como prefijo de la nota (minúsculas, antes del nombre):
#   m  apagada (palm mute)        h  hammer-on (sin púa: la cuerda ya vibraba)
#   p  pull-off (la cuerda se "pellizca" al soltarla)
#   t  tapping (el dedo de la mano derecha golpea el traste)
#   s  slide: entra deslizando desde dos trastes abajo
#   v  vibrato (aparece después de que la nota se asienta)
# "A4 hC5 pA4" = A4 con púa, hammer a C5 y pull-off de vuelta a A4.
TECNICAS = "mhptsv"


def _notas(tok):
	"""'F2_8+C4_4+hA4' -> [(midi, ring o None, apagado, vocal, tecnicas)]."""
	out = []
	for p in tok.split("+"):
		ring = None
		vocal = None
		if ":" in p:
			p, vocal = p.split(":")
		if "_" in p:
			p, r = p.split("_")
			ring = float(r)
		tec = ""
		while p and p[0] in TECNICAS:
			tec += p[0]
			p = p[1:]
		out.append((midi(p), ring, "m" in tec, vocal, tec.replace("m", "")))
	return out


VEL = {"X": 1.0, "x": 0.72, "o": 0.3}


def pat(s):
	"""Patrón de batería escrito con espacios para leerlo mejor."""
	return s.replace(" ", "")


class Cancion:
	"""Cursor en segundos; cada compás programa notas en las pistas y avanza."""

	def __init__(self, nombre_c, bpm, largo_max=200.0, afinacion=None, trastes=17):
		self.nombre = nombre_c
		self.afinacion = [midi(n) for n in (afinacion or ESTANDAR)]
		self.trastes = trastes  # traste más alto que alcanza la guitarra limpia (lo de más arriba no suena)
		self._pendientes = {}  # pista -> notas de guitarra limpia por tocar (ver `cerrar`)
		self._grupo = 0
		self.bpm = bpm
		self.s16 = 15.0 / bpm
		self.t = 0.0
		self.p = {k: Pista(largo_max) for k in ("limpia", "limpia2", "distor", "bajo", "bat", "lead", "voz")}
		self.rng = np.random.default_rng(semilla(nombre_c))
		self.marcas = []
		self.corte = None
		self.niveles = [(0.0, 0.0)]  # (segundo, dB) de la mezcla entera

	def nivel(self, valor_db, rampa=0.25):
		"""Dinámica de la banda: desde ahora va hacia `valor_db` en `rampa` segundos."""
		previo = self.niveles[-1][1]
		self.niveles.append((self.t, previo))
		self.niveles.append((self.t + rampa, valor_db))

	def curva_niveles(self, n):
		ts = [p[0] for p in self.niveles]
		vs = [p[1] for p in self.niveles]
		return 10 ** (np.interp(np.arange(n) / SR, ts, vs) / 20)

	def seccion(self, n):
		self.marcas.append((self.t, n))

	def _j(self, ms):
		return self.rng.uniform(-ms, ms) / 1000.0

	def tempo(self, bpm):
		"""Cambia el pulso desde aquí (una banda en vivo apura los coros y frena al final)."""
		self.bpm = bpm
		self.s16 = 15.0 / bpm

	# --- guitarra limpia polifónica (las notas se dejan sonar) ---
	def limpia(self, seq, paso=2, vel=0.7, ring=3, pista="limpia", brillo=0.72, t60=3.2, t0=None):
		t0 = self.t if t0 is None else t0
		ev = self._pendientes.setdefault(pista, [])
		for i, tok in enumerate(_pasos(seq)):
			if tok in ("-", "."):
				continue
			self._grupo += 1
			for (m, r, apagado, _v, tec) in _notas(tok):
				dur = min((r if r else ring) * paso * self.s16 + 0.08, 4.5)
				var = int(self.rng.integers(3))
				t = t0 + i * paso * self.s16 + self._j(5)
				ev.append([t, m, dur, apagado, tec, var, vel * self.rng.uniform(0.85, 1.05), self._grupo, brillo, t60])

	def cerrar(self):
		"""Toca las guitarras limpias como en una guitarra de verdad: cada nota va a una
		de las 6 cuerdas (según la afinación) y calla lo que sonaba en esa cuerda; las
		notas ligadas siguen en la cuerda de la nota anterior y los acordes de 3 notas
		o más se rasguean de grave a agudo. Sin esto suena a piano con el pedal pisado."""
		cuerdas = self.afinacion
		for pista, ev in self._pendientes.items():
			grupos = {}
			for e in ev:
				grupos.setdefault(e[7], []).append(e)
			orden = sorted(grupos.values(), key=lambda g: min(e[0] for e in g))
			sonando = [None] * len(cuerdas)
			for g in orden:
				g.sort(key=lambda e: e[1])
				usadas = set()
				rasgueo = len(g) >= 3
				t_grupo = min(e[0] for e in g)
				for k, e in enumerate(g):
					if rasgueo and not e[4]:
						e[0] = t_grupo + 0.011 * k + 0.002 * (k % 2)
					cand = [c for c in range(len(cuerdas)) if c not in usadas and 0 <= e[1] - cuerdas[c] <= self.trastes]
					if not cand:
						continue
					viva = [c for c in cand if sonando[c] is not None and sonando[c][0] < e[0] < sonando[c][0] + sonando[c][2]]
					ligada = [c for c in viva if any(x in e[4] for x in "hpts")
							  and abs(sonando[c][1] - e[1]) <= (9 if "t" in e[4] else 5)]
					if ligada:
						c = min(ligada, key=lambda c: e[0] - sonando[c][0])
					else:
						# el traste más bajo posible, pero sin matar una cuerda que está sonando
						c = min(cand, key=lambda c: (e[1] - cuerdas[c]) + (5 if c in viva else 0))
					a = sonando[c]
					if a is not None and a[0] < e[0] < a[0] + a[2]:
						a[2] = max(0.03, e[0] - a[0] + 0.006)
					sonando[c] = e
					usadas.add(c)
			for (t, m, dur, apagado, tec, var, gan, _g, brillo, t60) in ev:
				if apagado:
					x = ks(m, min(dur, 0.3), 0.4, 0.2, var)
				elif tec:
					x = nota_articulada(m, dur, tec, brillo, t60, var)
				else:
					x = ks(m, dur, brillo, t60, var)
				self.p[pista].poner(t, x, gan)
		self._pendientes = {}

	# --- pistas monofónicas: cada nota corta a la anterior ---
	def _mono(self, seq, paso, pista, vel, render, t0=None, extra=0.0):
		t0 = self.t if t0 is None else t0
		toks = _pasos(seq)
		ev = [(i, tok) for i, tok in enumerate(toks) if tok != "-"]
		for j, (i, tok) in enumerate(ev):
			if tok == ".":
				continue
			sig = ev[j + 1][0] if j + 1 < len(ev) else len(toks)
			dur = (sig - i) * paso * self.s16 + (extra if j + 1 == len(ev) else 0.0)
			for (m, _r, apagado, vocal, tec) in _notas(tok):
				t = t0 + i * paso * self.s16 + self._j(4)
				s = nota_articulada(m, min(dur, 3.0), tec, 0.95, 2.2, 0) if (tec and pista == "lead") else render(m, dur, apagado, vocal)
				self.p[pista].poner(t, s, vel * self.rng.uniform(0.9, 1.03))

	def power(self, seq, paso=2, vel=1.0, extra=0.0, t0=None):
		self._mono(seq, paso, "distor", vel, lambda m, d, a, v: acorde_power(m, d, a, int(self.rng.integers(6))), t0, extra)

	def bajo(self, seq, paso=2, vel=1.0, extra=0.0, t0=None):
		self._mono(seq, paso, "bajo", vel, lambda m, d, a, v: nota_bajo(m, d, a, int(self.rng.integers(4 if USAR_MUESTRAS else 2))), t0, extra)

	def lead(self, seq, paso=2, vel=1.0, extra=0.0, t0=None):
		self._mono(seq, paso, "lead", vel, lambda m, d, a, v: ks(m, min(d, 3.0), 0.95, 2.2, 0), t0, extra)

	def voz(self, seq, paso=2, vel=1.0, grito=False, t0=None):
		"""Coro de tres voces (una una octava abajo), un poco desfasadas."""
		t0 = self.t if t0 is None else t0
		for k, (semi, ms, g) in enumerate(((0.0, 0, 1.0), (0.12, 17, 0.8), (-11.9, 9, 0.6))):
			def render(m, d, a, v, semi=semi, k=k):
				return nota_voz(m + semi, d, v or "o", grito, k)
			self._mono(seq, paso, "voz", vel * g, render, t0 + ms / 1000.0)

	def bateria(self, patron, vel=1.0, t0=None):
		t0 = self.t if t0 is None else t0
		for inst, cad in patron.items():
			for i, ch in enumerate(pat(cad)):
				if ch == ".":
					continue
				v = VEL[ch] * vel * self.rng.uniform(0.88, 1.04)
				self.p["bat"].poner(t0 + i * self.s16 + self._j(3), muestra(inst, int(self.rng.integers(4)), v), v)

	def avanzar(self, n16):
		self.t += n16 * self.s16


# ----------------------------------------------------------------------
# Acordes y grooves
# ----------------------------------------------------------------------

# Voicings de guitarra (grave -> agudo). Las de la Jauría están pensadas en
# afinación abierta FACGCE (F2 A2 C3 G3 C4 E4): cuerdas al aire sonando.
VOZ = {
	"F": ["F2", "C3", "G3", "A3", "C4", "E4"],
	"Fmaj7": ["F2", "C3", "E3", "A3", "C4", "E4"],
	"Am": ["A2", "E3", "G3", "C4", "E4"],
	"Dm": ["D3", "A3", "C4", "E4", "F4"],
	"Bb": ["Bb2", "F3", "A3", "C4", "D4"],
	"C": ["C3", "G3", "D4", "E4", "G4"],
	"Gm": ["G2", "D3", "Bb3", "D4", "F4"],
	"G": ["G2", "D3", "B3", "D4", "G4"],
	"Em": ["E3", "B3", "D4", "G4", "B4"],
	"E": ["E2", "B2", "E3", "G#3", "B3", "E4"],
	"Esus": ["E3", "B3", "E4", "A4", "B4"],
	"B": ["B2", "F#3", "B3", "D#4", "F#4"],
	"C#m": ["C#3", "G#3", "C#4", "E4", "G#4"],
	"A": ["A2", "E3", "A3", "C#4", "E4"],
	"Bm": ["B2", "F#3", "B3", "D4", "F#4"],
	"D": ["D3", "A3", "D4", "F#4", "A4"],
	"F#m": ["F#2", "C#3", "F#3", "A3", "C#4"],
}


def _pc(acorde):
	r = acorde[0]
	if len(acorde) > 1 and acorde[1] in "#b":
		r += acorde[1]
	return midi(r + "0")


def raiz(acorde, minimo):
	m = _pc(acorde)
	while m < minimo:
		m += 12
	return m


def pw(acorde, patron):
	"""Power chord por corcheas: x = golpe, m = palm mute, - = deja sonar, . = corta."""
	r = nombre(raiz(acorde, 40))
	return [{"x": r, "m": "m" + r, "-": "-", ".": "."}[c] for c in patron.replace(" ", "")]


def bj(acorde, patron):
	"""Bajo: R raíz, O octava, Q quinta, m apagada, - sostiene, . corta."""
	r = raiz(acorde, 28)
	mapa = {"R": nombre(r), "O": nombre(r + 12), "Q": nombre(r + 7), "m": "m" + nombre(r), "-": "-", ".": "."}
	return [mapa[c] for c in patron.replace(" ", "")]


def arp(acorde, patron=(0, 2, 4, 3, 1, 3, 4, 2), ring=3, ring_bajo=8):
	v = VOZ[acorde]
	out = []
	for i, idx in enumerate(patron):
		if idx is None:
			out.append("-")
			continue
		nota = v[min(idx, len(v) - 1)]
		out.append("%s_%g" % (nota, ring_bajo if (i == 0 and idx == 0) else ring))
	return out


def golpe(acorde, ring=8):
	"""Rasgueo limpio del acorde entero (todas las cuerdas)."""
	return "+".join("%s_%g" % (n, ring) for n in VOZ[acorde])


GROOVES = {
	"aro": {"k": "x... .... ..x. ....", "a": ".... x... .... x...", "r": "o.o. o.o. o.o. o.o."},
	"rock": {"k": "X... ..x. X.x. ....", "s": ".... X... .... X...", "h": "x.x. x.x. x.x. x.x."},
	"jazz": {"k": "X... ..x. X... ..o.", "s": "..o. X..o .o.. X.o.", "r": "x.x. x.xx x.x. x.xx", "h": ".... x... .... x..."},
	"abierto": {"k": "X... ..x. X.x. ..x.", "s": ".... X... .... X...", "H": "x.x. x.x. x.x. x.x."},
	"ride": {"k": "X... ..x. X.x. ....", "s": ".... X... .... X...", "r": "x.x. x.x. x.x. x.x."},
	"medio": {"k": "X... .... ..x. ....", "s": ".... .... X... ....", "r": "x.x. x.x. x.x. x.x."},
	"punk": {"k": "X... x... X... x...", "s": "..X. ..X. ..X. ..X.", "h": "x... x... x... x..."},
	"punk2": {"k": "X.x. .... X.x. ....", "s": ".... X... .... X...", "h": "x.x. x.x. x.x. x.x."},
}

RELLENOS = {
	"caja": {"k": "X... .... .... ....", "s": ".... x.x. xoxo XxXX"},
	"toms": {"k": "X... .... .... ...X", "s": "x.x. ....", "1": ".... xx.. .... ....", "2": ".... ..xx x... ....", "3": ".... .... .xXX X..."},
	"redoble": {"s": "oooo oooo xxxx XXXX"},
}


def groove(nombre_g, crash=False):
	g = dict(GROOVES[nombre_g])
	if crash:
		n = len(pat(next(iter(g.values()))))
		g["c"] = "X" + "." * (n - 1)
	return g


def relleno(nombre_r, crash=False):
	g = dict(RELLENOS[nombre_r])
	if crash:
		g["c"] = "X..............."
	return g


# ======================================================================
# Mezcla
# ======================================================================

def ir_patio(seg=1.0, rng=None):
	rng = rng or np.random.default_rng(7)
	n = int(seg * SR)
	t = np.arange(n) / SR
	cola = rng.standard_normal(n) * np.exp(-t / 0.15) * np.clip((t - 0.015) / 0.02, 0, 1)
	cola = filtrar(cola, lo=180, hi=3200)
	cola /= np.sqrt(np.sum(cola ** 2)) + 1e-9
	ir = cola * 0.8
	for d, g in ((0.011, 0.45), (0.019, 0.35), (0.027, 0.3), (0.041, 0.22), (0.058, 0.15)):
		ir[int(d * SR)] += g  # rebotes en las panderetas y la casa
	ir[0] = 0
	return ir


def comprimir(x, umbral_db=-20.0, ratio=2.5, hop=128):
	n = len(x) // hop
	e = np.sqrt(np.mean(x[: n * hop].reshape(n, hop) ** 2, axis=1) + 1e-12)
	e = ventana_movil(e, 3)
	edb = 20 * np.log10(e)
	gr = -np.maximum(0.0, edb - umbral_db) * (1 - 1 / ratio)
	gr = minimo_movil(gr, 4)
	gr = ventana_movil(gr, 12)
	g = 10 ** (gr / 20)
	xs = np.arange(len(x)) / hop
	return x * np.interp(xs, np.arange(n) + 0.5, g)


def limitar(x, techo_db=-1.5, hop=32):
	techo = 10 ** (techo_db / 20)
	n = int(np.ceil(len(x) / hop))
	p = np.pad(np.abs(x), (0, n * hop - len(x)))
	pk = p.reshape(n, hop).max(axis=1)
	g = np.minimum(1.0, techo / np.maximum(pk, 1e-9))
	g = minimo_movil(g, 5)
	g = ventana_movil(g, 3)
	g = minimo_movil(g, 3)
	xs = np.arange(len(x)) / hop
	y = x * np.interp(xs, np.arange(n) + 0.5, g)
	return np.clip(y, -techo, techo)


def saturar(x, drive):
	ref = np.percentile(np.abs(x[np.abs(x) > 1e-6]), 99) if np.any(np.abs(x) > 1e-6) else 1.0
	return np.tanh(drive * x / ref)


# --- Ampli y parlante para las guitarras DI ------------------------------

def _ref(x):
	a = np.abs(x)
	a = a[a > 1e-6]
	return float(np.percentile(a, 99.5)) if len(a) else 1.0


def ampli(x, ganancia, asim=0.15, apriete=120, medios_db=4.0, sobre=4, etapa2=1.8):
	"""Pedal + preamp a válvula: aprieta el grave, empuja los medios y satura en
	dos etapas asimétricas (se calcula a `sobre`x para que no haya aliasing)."""
	x = filtrar(x, lo=apriete, hi=6500, orden=2, picos=[(850, medios_db, 550)] if medios_db else ())
	x = x / _ref(x)
	y = _resample_poly(x, sobre, 1)
	y = np.tanh(ganancia * (y + asim)) - np.tanh(ganancia * asim)
	y = y - ventana_movil(y, int(SR * sobre / 60))  # acople entre etapas: se va la continua
	# la frecuencia de `filtrar` va escalada porque aquí la señal está a SR*sobre
	y = filtrar(y, hi=7000.0 / sobre, orden=1)
	if etapa2:
		y = np.tanh(etapa2 * y / (_ref(y) + 1e-9))
	return _resample_poly(y, 1, sobre)


def gabinete(x, agudos=4800, grave_db=3.0):
	"""Parlante de 12" en caja cerrada, hecho con EQ (no encontramos una IR CC0):
	resonancia en el grave, hueco en 400 Hz, presencia en 2-3 kHz y caída fuerte
	sobre `agudos`, que es lo que le quita el zumbido 'de abeja' a la distorsión."""
	return filtrar(x, lo=75, hi=agudos, orden=4,
				   picos=[(115, grave_db, 45), (420, -3.5, 220), (1700, 2.0, 700), (2800, 3.5, 700), (3900, -3.0, 350)])


def mezclar(c, niveles, rev=0.18, drive_distor=5.0, drive_lead=3.0, objetivo_rms=-14.0, final_extra=4.0, lofi=7000, techo=-1.5):
	"""`techo`: tope del limitador en dBFS (más bajo deja margen para el pico verdadero)."""
	c.cerrar()
	if USAR_MUESTRAS:
		return mezclar_real(c, niveles, rev, drive_distor, drive_lead, objetivo_rms, final_extra, lofi, techo)
	largo = c.t + final_extra if c.corte is None else c.corte + 1.0
	n = int(largo * SR)
	tramos = {}
	for k, p in c.p.items():
		x = p.x[:n].copy()
		if not np.any(np.abs(x) > 1e-7) or niveles.get(k) is None:
			continue
		if k in ("limpia", "limpia2"):
			x = filtrar(x, lo=90, hi=6000, picos=[(2600, 3, 900), (250, -2, 150)])
		elif k == "distor":
			x = saturar(x, drive_distor)
			x = filtrar(x, lo=110, hi=3800, orden=3, picos=[(1400, 4, 600), (420, -3, 200)])
		elif k == "bajo":
			x = filtrar(x, lo=36, hi=1800)
		elif k == "bat":
			x = filtrar(x, lo=30, hi=10500)
		elif k == "lead":
			x = saturar(x, drive_lead)
			x = filtrar(x, lo=250, hi=4500, picos=[(1800, 3, 700)])
		elif k == "voz":
			x = filtrar(x, lo=160, hi=6000, picos=[(2800, 3, 800)])
		tramos[k] = x / rms_activo(x) * 10 ** (niveles[k] / 20)
	mezclar.tramos = tramos
	mezcla = sum(tramos.values())
	envio = sum(v * (1.0 if k in ("limpia", "limpia2", "voz", "lead") else 0.4) for k, v in tramos.items() if k != "bajo")
	mezcla = mezcla + rev * convolver(envio, ir_patio(1.1, np.random.default_rng(semilla(c.nombre, "rev"))))
	mezcla = filtrar(mezcla, lo=38, hi=lofi, orden=2)  # ampli barato en un patio
	mezcla = mezcla * c.curva_niveles(len(mezcla))
	return masterizar(mezcla, objetivo_rms, corte=c.corte, techo=techo)


# Con instrumentos reales las voces sintéticas se notan falsas: quedan muy atrás,
# como gente gritando el coro desde el público.
VOZ_ATRAS_DB = -9.0


def mezclar_real(c, niveles, rev=0.18, drive_distor=5.0, drive_lead=3.0, objetivo_rms=-14.0, final_extra=4.0, lofi=7000, techo=-1.5):
	"""Mezcla de una banda en un patio: guitarras DI por ampli y parlante, bajo DI
	con un poco de mugre, batería con compresión en paralelo."""
	largo = c.t + final_extra if c.corte is None else c.corte + 1.0
	n = int(largo * SR)
	tramos = {}
	for k, p in c.p.items():
		x = p.x[:n].copy()
		if not np.any(np.abs(x) > 1e-7) or niveles.get(k) is None:
			continue
		if k in ("limpia", "limpia2"):
			# combo limpio con el volumen arriba: rompe apenas en los ataques
			x = ampli(x, 0.7, asim=0.03, apriete=70, medios_db=1.0, sobre=2, etapa2=0)
			x = gabinete(x, 7800, 1.5)
			x = filtrar(x, picos=[(250, -2.5, 150), (3200, 3.0, 1200), (5600, 2.0, 1800)])
		elif k == "distor":
			x = ampli(x, 2.3 * drive_distor, asim=0.2, apriete=140, medios_db=5.0)
			x = gabinete(x, 5000)
			x = filtrar(x, picos=[(520, -2.0, 250)])
		elif k == "lead":
			x = ampli(x, 2.3 * drive_lead, asim=0.15, apriete=220, medios_db=4.0)
			x = gabinete(x, 5200, 1.0)
			eco = np.zeros_like(x)
			d = int(0.11 * SR)
			eco[d:] = x[:-d]
			x = x + 0.22 * filtrar(eco, lo=400, hi=2500)  # slapback de pedal barato
		elif k == "bajo":
			x = np.tanh(1.4 * filtrar(x, lo=30, hi=5000) / _ref(x))  # ampli de bajo empujado
			x = comprimir(x, -18, 3.0, hop=64)
			x = filtrar(x, lo=32, hi=3800, picos=[(65, 6.0, 40), (250, -3.0, 120), (850, 1.5, 400)])
		elif k == "bat":
			x = filtrar(x, lo=32, hi=10000, picos=[(60, 3.5, 30), (450, -3.5, 220), (5000, 1.5, 2000)])
			aplastada = comprimir(x / _ref(x), -30, 5.0, hop=32)
			x = x / rms_activo(x) + 0.6 * aplastada / rms_activo(aplastada)  # compresión en paralelo
		elif k == "voz":
			x = filtrar(x, lo=300, hi=3200, picos=[(1400, 3, 600)])
		g = niveles[k] + (VOZ_ATRAS_DB if k == "voz" else 0.0)
		tramos[k] = x / rms_activo(x) * 10 ** (g / 20)
	mezclar.tramos = tramos
	mezcla = sum(tramos.values())
	envio = sum(v * {"limpia": 1.0, "limpia2": 1.0, "lead": 0.9, "voz": 2.5, "bat": 0.45, "distor": 0.35}.get(k, 0.0)
				for k, v in tramos.items())
	mezcla = mezcla + rev * convolver(envio, ir_patio(1.1, np.random.default_rng(semilla(c.nombre, "rev"))))
	# ampli barato en un patio (un poco más de aire que con síntesis: platillos reales)
	mezcla = filtrar(mezcla, lo=38, hi=lofi + 1200, orden=2, picos=[(330, -2.0, 180)])
	mezcla = mezcla * c.curva_niveles(len(mezcla))
	return masterizar(mezcla, objetivo_rms, corte=c.corte, techo=techo)


def masterizar(x, objetivo_rms=-13.5, corte=None, techo=-1.5, comp=True):
	x = x - np.mean(x)
	x = x / rms_activo(x) * 10 ** (-17 / 20)
	if comp:
		x = comprimir(x, -14, 2.0)  # solo aplana los coros; las partes suaves quedan suaves
	x = x / rms_activo(x) * 10 ** (objetivo_rms / 20)
	antes = x.copy()
	x = limitar(x, techo)
	red = np.abs(x) / np.maximum(np.abs(antes), 1e-9)
	masterizar.reduccion = db(float(np.percentile(red[np.abs(antes) > 0.05], 1)))
	if corte is not None:
		x = x[: int(corte * SR)]
		f = int(0.004 * SR)
		x[-f:] *= np.linspace(1, 0, f)
	else:
		# recorta la cola de silencio y hace un fade corto
		env = np.abs(x)
		umbral = 10 ** (-62 / 20)
		ult = np.nonzero(env > umbral)[0]
		fin = min(len(x), (ult[-1] if len(ult) else len(x)) + int(0.2 * SR))
		x = x[:fin]
		f = min(len(x), int(0.3 * SR))
		x[-f:] *= np.linspace(1, 0, f) ** 2
	return x


# ======================================================================
# Escritura
# ======================================================================

def escribir_wav(nombre_a, x, loop=False):
	os.makedirs(SALIDA, exist_ok=True)
	datos = (np.clip(x, -1, 1) * 32767).round().astype("<i2").tobytes()
	n = len(x)
	fmt = struct.pack("<HHIIHH", 1, 1, SR, SR * 2, 2, 16)
	cuerpo = b"WAVE" + b"fmt " + struct.pack("<I", 16) + fmt + b"data" + struct.pack("<I", len(datos)) + datos
	if len(datos) % 2:
		cuerpo += b"\0"
	if loop:
		smpl = struct.pack("<9I", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0) + struct.pack("<6I", 0, 0, 0, n - 1, 0, 0)
		cuerpo += b"smpl" + struct.pack("<I", len(smpl)) + smpl
	ruta = os.path.join(SALIDA, nombre_a + ".wav")
	with open(ruta, "wb") as f:
		f.write(b"RIFF" + struct.pack("<I", len(cuerpo)) + cuerpo)
	pico = db(np.max(np.abs(x)))
	print("  %-22s %6.1f s  pico %6.1f dBFS  rms %6.1f dBFS  dc %+.4f%s" % (
		nombre_a + ".wav", n / SR, pico, db(rms_activo(x)), float(np.mean(x)), "  [loop]" if loop else ""))


# ======================================================================
# Canciones
# ======================================================================

# ---------------------------------------------------------------- Patio de luz
# El tema de Pato. Afinación abierta FACGCE, Fa mayor, 132 bpm.
# El riff: la melodía va en negras sobre la cuerda Mi aguda al aire (pedal)
# que suena entre cada nota; el bajo y una voz interna en los tiempos 1 y 3.

PATIO_ACORDES = {
	"F": ("F2", "C3", "G3"),
	"Am": ("A2", "E3", "G3"),
	"Dm": ("D3", "A3", "C4"),
	"Bb": ("Bb2", "F3", "A3"),
	"C": ("C3", "G3", "D4"),
	"Gm": ("G2", "D3", "Bb3"),
}

FRASE_1 = [("F", "A4 G4 A4 C5"), ("Am", "D5 C5 A4 G4"), ("Dm", "A4 F4 G4 A4"), ("Bb", "C5 A4 G4 -")]
FRASE_2 = [("F", "A4 G4 A4 C5"), ("Am", "D5 C5 A4 G4"), ("Dm", "A4 F4 G4 A4"), ("C", "G4 F4 E4 -")]
FRASE_FINAL = [("F", "A4 G4 A4 C5"), ("Am", "D5 C5 A4 G4"), ("Bb", "A4 F4 G4 A4"), ("C", "G4 F4 E4 D4")]
PUENTE_PATIO = [("Bb", "D5 C5 A4 C5"), ("C", "E5 D5 C5 G4"), ("Dm", "F5 E5 D5 A4"), ("Dm", "C5 A4 G4 -"),
				("Bb", "D5 C5 A4 C5"), ("C", "E5 D5 C5 G4"), ("F", "F5 E5 C5 A4"), ("C", "G4 F4 E4 -")]


def riff_pedal(acorde, mel, pedal="E4"):
	b, i0, i1 = PATIO_ACORDES[acorde]
	m = mel.split()

	def con(base, x, r=3):
		return base if x == "-" else "%s+%s_%d" % (base, x, r)

	def sola(x, r=3):
		return "-" if x == "-" else "%s_%d" % (x, r)

	return [con("%s_8+%s_4" % (b, i0), m[0]), pedal + "_2", sola(m[1]), pedal + "_2",
			con("%s_4" % i1, m[2]), pedal + "_2", sola(m[3], 4), pedal + "_3"]


def lead_de(mel, octava=12):
	out = []
	for x in mel.split():
		out += ["-" if x == "-" else transponer(x, octava), "-"]
	return out


ARP_78 = {
	"Gm": "G2_7+D3_4 F4 A3 Bb4 D4 A4 F4",
	"Bb": "Bb2_7+F3_4 A4 D4 C5 F4 A4 E4",
	"C": "C3_7+G3_4 E4 D4 G4 C4 D5 E4",
	"Dm": "D3_7+A3_4 E4 F4 A4 C4 C5 D4",
}

K78 = {"k": "X... .... X.x. ..", "s": ".... X... .... X.", "r": "x.x. x.x. x.x. x."}
K78_SUAVE = {"k": "x... .... x... ..", "a": ".... x... .... x.", "r": "o.o. o.o. o.o. o."}


def patio_base(c):
	"""Lo común a las dos versiones de Patio de luz, hasta el final del coro 2."""
	c.seccion("intro: guitarra sola")
	c.nivel(-6, 0.01)
	for vuelta, frase in enumerate((FRASE_1, FRASE_2)):
		for acorde, mel in frase:
			c.limpia(riff_pedal(acorde, mel), vel=0.62 + 0.06 * vuelta)
			c.avanzar(16)
	c.seccion("entra la banda (suave)")
	c.nivel(-4.5)
	for vuelta, frase in enumerate((FRASE_1, FRASE_2)):
		for i, (acorde, mel) in enumerate(frase):
			c.limpia(riff_pedal(acorde, mel), vel=0.7)
			c.bajo(bj(acorde, "R--- R-R-"), vel=0.7)
			bat = dict(GROOVES["aro"])
			if vuelta == 1 and i == 3:
				bat = {"k": "x... .... ..x. ....", "a": ".... x... .... ....", "s": ".... .... oooo xxXX"}
			c.bateria(bat, vel=0.55 + 0.1 * vuelta)
			c.avanzar(16)
	c.seccion("estrofa 7/8")
	c.nivel(-4)
	for i, acorde in enumerate(["Gm", "Bb", "C", "Dm", "Gm", "Bb", "C", "C"]):
		if i == 4:
			c.nivel(-1.5, 4 * 14 * c.s16)
		c.limpia(ARP_78[acorde], vel=0.62, ring=3)
		c.bajo(bj(acorde, "R-- R-R"), vel=0.8)
		c.bateria(K78_SUAVE if i < 4 else K78, vel=0.65 if i < 4 else 0.75)
		if i >= 4:
			c.power(pw(acorde, "x------"), vel=0.35 + 0.1 * (i - 4))
		c.avanzar(14)
	c.seccion("subida")
	c.nivel(0, 16 * c.s16)
	c.limpia([golpe("C", 8)] + ["-"] * 7, vel=0.7)
	c.power(pw("C", "x-------"), vel=0.8)
	c.bajo(bj("C", "R-------"))
	c.bateria({"k": "X... .... X... X.X.", "s": "oooo oooo xxxx XXXX", "c": "x..............."}, vel=0.9)
	c.avanzar(16)
	c.seccion("coro (motivo con la banda)")
	for vuelta, frase in enumerate((FRASE_1, FRASE_2)):
		for i, (acorde, mel) in enumerate(frase):
			c.limpia(riff_pedal(acorde, mel), vel=0.8)
			c.power(pw(acorde, "x--x --x-"), vel=0.9)
			c.bajo(bj(acorde, "R--R --R-"))
			c.lead(lead_de(mel), vel=0.7)
			ult = i == 3 and vuelta == 1
			c.bateria(relleno("toms") if ult else groove("ride", crash=(i == 0)), vel=0.95)
			c.avanzar(16)
	c.seccion("coro 2 (más arriba)")
	for vuelta, frase in enumerate((FRASE_1, FRASE_2)):
		for i, (acorde, mel) in enumerate(frase):
			c.limpia(riff_pedal(acorde, mel), vel=0.8)
			c.limpia(arp(acorde, (4, 3, 4, 2, 4, 3, 4, 1), ring=2), paso=1, vel=0.32, pista="limpia2")
			c.limpia(arp(acorde, (4, 3, 4, 2, 4, 3, 4, 1), ring=2), paso=1, vel=0.32, pista="limpia2", t0=c.t + 8 * c.s16)
			c.power(pw(acorde, "xxxx xxxx"), vel=1.0)
			c.bajo(bj(acorde, "RRRR RROR"))
			c.lead(lead_de(mel), vel=0.85)
			c.voz(lead_de(mel, 0), vel=0.5)
			ult = i == 3 and vuelta == 1
			c.bateria(relleno("caja") if ult else groove("abierto", crash=(i % 2 == 0)), vel=1.0)
			c.avanzar(16)


def cancion_patio_de_luz():
	c = Cancion("patio_de_luz", 132, afinacion=FACGCE)
	patio_base(c)
	c.seccion("puente: hacia el final que nunca existió... (corte)")
	for i, (acorde, mel) in enumerate(PUENTE_PATIO[:3]):
		c.limpia(riff_pedal(acorde, mel), vel=0.85)
		c.power(pw(acorde, "x--x --x-"), vel=0.95)
		c.bajo(bj(acorde, "R--R --R-"))
		c.lead(lead_de(mel), vel=0.85)
		c.bateria(groove("ride", crash=(i == 0)), vel=1.0)
		if i == 2:
			c.corte = c.t + 11 * c.s16  # se corta la luz a mitad de frase
		c.avanzar(16)
	return c


def cancion_patio_final():
	c = Cancion("patio_de_luz_final", 132, afinacion=FACGCE)
	patio_base(c)
	c.seccion("puente")
	for i, (acorde, mel) in enumerate(PUENTE_PATIO):
		c.limpia(riff_pedal(acorde, mel), vel=0.85)
		c.power(pw(acorde, "x--x --x-"), vel=0.8 + 0.03 * i)
		c.bajo(bj(acorde, "R--R --R-"))
		c.lead(lead_de(mel), vel=0.85)
		c.bateria(relleno("redoble") if i == 7 else groove("ride", crash=(i % 4 == 0)), vel=0.85 + 0.02 * i)
		c.avanzar(16)
	c.seccion("respiro: guitarra sola")
	c.nivel(-6, 0.05)
	for acorde, mel in FRASE_1:
		c.limpia(riff_pedal(acorde, mel), vel=0.62)
		c.avanzar(16)
	c.seccion("coro final")
	c.nivel(0, 0.01)
	for vuelta, frase in enumerate((FRASE_1, FRASE_FINAL)):
		for i, (acorde, mel) in enumerate(frase):
			c.limpia(riff_pedal(acorde, mel), vel=0.85)
			c.limpia(arp(acorde, (4, 3, 4, 2, 4, 3, 4, 1), ring=2), paso=1, vel=0.32, pista="limpia2")
			c.limpia(arp(acorde, (4, 3, 4, 2, 4, 3, 4, 1), ring=2), paso=1, vel=0.32, pista="limpia2", t0=c.t + 8 * c.s16)
			c.power(pw(acorde, "xxxx xxxx"), vel=1.0)
			c.bajo(bj(acorde, "RRRR RROR"))
			c.lead(lead_de(mel), vel=0.9)
			c.voz(lead_de(mel, 0), vel=0.55)
			c.bateria(groove("abierto", crash=(i % 2 == 0)), vel=1.0)
			c.avanzar(16)
	c.seccion("resolución: Fa mayor")
	c.limpia([golpe("F", 30), "-", "-", "-", "A4_6", "-", "G4_4", "-", "A4_6", "-", "-", "-", "C5_8"] + ["-"] * 3, vel=0.8)
	c.power(pw("F", "x-------"), vel=1.0, extra=2.5)
	c.bajo(bj("F", "R-------"), extra=3.0)
	c.lead(["F5"] + ["-"] * 7, vel=0.8, extra=2.0)
	c.voz(["F4:a"] + ["-"] * 6 + ["."], vel=0.5)
	c.bateria({"k": "X...", "c": "X...", "s": "X..."}, vel=1.0)
	c.avanzar(16)
	c.limpia(["F2_20+C3_20+A3_20+E4_20+A4_20"] + ["-"] * 3 + ["C5_14", "-", "A4_12", "-", "F4_16"], vel=0.55)
	c.avanzar(16)
	return c


def cancion_radio():
	"""El motivo, solo y un bajo despacito: la radio de la cocina lo toca."""
	c = Cancion("radio_cocina", 132, largo_max=60, afinacion=FACGCE)
	for _ in range(3):
		for frase in (FRASE_1, FRASE_2):
			for acorde, mel in frase:
				c.limpia(riff_pedal(acorde, mel), vel=0.7)
				c.bajo(bj(acorde, "R--- R-R-"), vel=0.5)
				c.bateria(GROOVES["aro"], vel=0.35)
				c.avanzar(16)
	return c


# ---------------------------------------------------------------- Baladas (la Jauría)
# La Jauría toca midwest emo lento, tipo balada: un riff tranquilo con
# cuerdas al aire y alguna nota ligada, una guitarra limpia que "canta" la
# melodía (con slides y vibrato), una subida y un coro grande con power chords,
# lead y la segunda guitarra en notas largas. Nada de arpegios rápidos.
#
# Cada tema es solo datos para `balada()`: riff de 4 acordes (6/8 = 12
# semicorcheas; 4/4 lento = 8 corcheas), 8 compases de melodía en corcheas y
# 8 compases de coro (6 u 8 corcheas, ese largo decide si el coro va en 6/8 o 4/4).

VOZ.update({
	"Dmaj7": ["D3", "A3", "C#4", "E4", "F#4"],
	"Bm7": ["B2", "F#3", "A3", "D4", "F#4"],
	"Gmaj7": ["G2", "D3", "F#3", "B3", "D4"],
	"A6": ["A2", "E3", "F#3", "C#4", "E4"],
})
GROOVES_J = {"abierto": {"k": "X... ..x. X.x. ..x.", "s": "...o X..o ..o. X...", "H": "X.x. x.x. X.x. x.x."}}
K44 = {"k": "X... .... ..x. ....", "s": ".... X... ..o. X..o", "r": "x.x. x.x. x.x. x.x."}
K44_SUAVE = {"k": "x... .... ..x. ....", "a": ".... x... .... x...", "r": "o.o. o.o. o.o. o.o."}
K68 = {"k": "X... x... ....", "s": ".... ..o. X..o", "r": "x.x. x.x. x.x."}
K68_FUERTE = {"k": "X... x... ..x.", "s": "..o. .... X...", "H": "X.x. x.x. x.x."}
K68_SUAVE = {"k": "x... .... ....", "a": ".... .... x...", "r": "o.o. o.o. o.o."}


def groove_j(nombre_g, crash=False):
	g = dict(GROOVES_J.get(nombre_g) or GROOVES[nombre_g])
	if crash:
		g["c"] = "X" + "." * (len(pat(next(iter(g.values())))) - 1)
	return g


def transponer_seq(mel, semis):
	"""Para las voces: misma melodía corrida, sin las técnicas de guitarra."""
	return [x if x in ("-", ".") else transponer(x.lstrip(TECNICAS), semis) for x in mel.split()]


def campanas(acorde, compas):
	"""Segunda guitarra del coro: notas agudas del acorde, largas, una por tiempo."""
	v = VOZ[acorde]
	notas, largo = ([v[-1], v[-2]], 6) if compas == 12 else ([v[-1], v[-2], v[-1], v[-3]], 4)
	out = []
	for n in notas:
		out += ["%s_%d" % (n, largo + 2)] + ["-"] * (largo - 1)
	return out


def balada(nombre_c, bpm, riff, melodia, coro, afinacion=None, vocal="o", bpm_coro=None):
	c = Cancion(nombre_c, bpm, afinacion=afinacion)
	compas = 12 if len(_pasos(riff[0][1])) == 12 else 16
	paso_r = 1 if compas == 12 else 2
	cc = 12 if len(_pasos(coro[0][1])) == 6 else 16
	bpm_coro = bpm_coro or bpm + 4

	def estrofa(cantada=True, bat=None, vel_b=0.5, bajo=True, vel_l=0.6, vueltas=2):
		for vuelta in range(vueltas):
			for i, (acorde, toks) in enumerate(riff):
				c.limpia(toks, paso=paso_r, vel=vel_l)
				if cantada:
					c.limpia(melodia[vuelta * 4 + i], vel=0.55, pista="limpia2", brillo=0.8, t60=4.0)
				if bajo:
					c.bajo(bj(acorde, "R-- --R" if compas == 12 else "R--- --R-"), vel=0.65)
				if bat:
					c.bateria(bat, vel=vel_b)
				c.avanzar(compas)

	def subida():
		for i, acorde in enumerate((riff[2][0], riff[3][0])):
			c.limpia([golpe(acorde, 8)] + ["-"] * (cc // 2 - 1), vel=0.6)
			c.power(pw(acorde, "x" + "-" * (cc // 2 - 1)), vel=0.55 + 0.2 * i)
			c.bajo(bj(acorde, "R" + "-" * (cc // 2 - 1)))
			if cc == 12:
				b = {"s": "oooo xxxx XXXX"} if i == 1 else {"k": "X... .... ....", "r": "x.x. x.x. x.x."}
			else:
				b = relleno("redoble") if i == 1 else {"k": "X... .... X... ....", "r": "x.x. x.x. x.x. x.x."}
			c.bateria(b, vel=0.6 + 0.15 * i)
			c.avanzar(cc)

	def estribillo(voces, crash_cada=4):
		c.tempo(bpm_coro)
		for i, (acorde, mel) in enumerate(coro):
			c.limpia(arp(acorde, (0, 4, 3, 4, 2, 4) if cc == 12 else (0, 4, 3, 4, 2, 4, 3, 4)), vel=0.42)
			c.limpia(campanas(acorde, cc), paso=1, vel=0.42, pista="limpia2", brillo=0.8)
			c.power(pw(acorde, "x-- x--" if cc == 12 else "x--- x-x-"), vel=0.8)
			c.bajo(bj(acorde, "R-- R-R" if cc == 12 else "R--- R-RO"))
			c.lead(mel, vel=0.75)
			if voces:
				c.voz([x if x == "-" else x + ":" + vocal for x in transponer_seq(mel, -12)], vel=0.6)
			if cc == 12:
				b = {"k": "X... .... X...", "s": "xxxx XXXX XXXX"} if i == 7 else dict(K68_FUERTE)
				if i % crash_cada == 0 and i != 7:
					b["c"] = "X..........."
			else:
				b = relleno("toms") if i == 7 else groove_j("abierto", crash=(i % crash_cada == 0))
			c.bateria(b)
			c.avanzar(cc)
		c.tempo(bpm)

	suave, medio = (K68_SUAVE, K68) if compas == 12 else (K44_SUAVE, K44)
	c.seccion("intro: guitarra sola")
	c.nivel(-8, 0.01)
	solas = 1 if compas == 16 else 2  # en 4/4 lento las partes de guitarra sola duran la mitad
	estrofa(cantada=False, bajo=False, vueltas=solas)
	c.seccion("estrofa 1 (la guitarra canta)")
	c.nivel(-7)
	estrofa(bat=suave, vel_b=0.45)
	c.seccion("subida")
	c.nivel(0, 2 * cc * c.s16)
	subida()
	c.seccion("coro")
	estribillo(False)
	c.seccion("respiro: guitarra sola")
	c.nivel(-9, 0.05)
	estrofa(cantada=False, bajo=False, vel_l=0.55, vueltas=solas)
	c.seccion("estrofa 2")
	c.nivel(-6)
	estrofa(bat=medio, vel_b=0.55)
	c.seccion("subida")
	c.nivel(0, 2 * cc * c.s16)
	subida()
	c.seccion("coro final x2 (todos)")
	estribillo(True)
	estribillo(True, 2)
	c.seccion("outro: el riff se apaga")
	c.nivel(-7, 0.5)
	for i, (acorde, toks) in enumerate(riff):
		c.tempo(bpm - 0.07 * bpm * i)
		c.limpia(toks, paso=paso_r, vel=0.6)
		c.avanzar(compas)
	c.limpia([golpe(riff[0][0], 24)] + ["-"] * 5, vel=0.55)
	c.avanzar(48)
	return c


# ---------------------------------------------------------------- Jauría 1
# "Perros del pasaje". Fa / Re menor, FACGCE, 4/4 lento.
J1 = dict(bpm=84, afinacion=FACGCE, riff=[
	("F", "F2_16+C3_8 G3_4 C4_4 E4_6 A3_3 hC4_4 G3_4 C4_4"),
	("Dm", "D3_16+A3_8 C4_4 E4_4 F4_6 A3_3 hC4_4 E4_3 D4_4"),
	("Bb", "Bb2_16+F3_8 C4_4 D4_4 E4_6 F3_3 G3_4 hA3_3 C4_4"),
	("C", "C3_16+G3_8 C4_4 E4_4 G4_6 D4_3 hE4_4 C4_3 G3_4"),
], melodia=[
	"A4_4 - - G4_2 - A4_4 - -", "vF4_8 - - - - - - -", "D4_2 - F4_2 - G4_4 - hA4_4 -", "vG4_8 - - - - - - -",
	"A4_4 - - C5_2 - A4_4 - -", "F4_2 - - sA4_4 - - G4_2 -", "vF4_4 - - D4_2 - E4_4 - -", "vC4_8 - - - - - - -",
], coro=[
	("Bb", "D5 - - C5 - - A4 -"), ("F", "C5 - - - A4 - G4 -"), ("C", "G4 - - A4 - - C5 -"), ("Dm", "vA4 - - - - - - -"),
	("Bb", "D5 - - C5 - - A4 -"), ("F", "C5 - - - A4 - G4 -"), ("C", "G4 - - A4 - - sE5 -"), ("Dm", "vD5 - - - - - - -"),
], vocal="a")

# ---------------------------------------------------------------- Jauría 2
# "Micro amarilla". Do mayor, FACGCE, 6/8.
J2 = dict(bpm=108, afinacion=FACGCE, riff=[
	("C", "C3_12+G3_8 - D4_4 - E4_4 - G4_3 hA4_3 G4_4 - E4_3 D4_3"),
	("Am", "A2_12+E3_8 - C4_4 - E4_4 - G4_3 hA4_3 G4_4 - E4_3 C4_3"),
	("F", "F2_12+C3_8 - G3_4 - A3_4 - C4_3 hD4_3 E4_4 - C4_3 A3_3"),
	("G", "G2_12+D3_8 - B3_4 - D4_4 - G4_3 A4_2 hB4_4 - pA4_3 G4_3"),
], melodia=[
	"E5_3 - - D5_2 - C5_3", "vC5_6 - - - - -", "A4_2 - C5_2 D5_3 - hE5_3", "vD5_6 - - - - -",
	"E5_3 - - G5_2 - E5_3", "D5_2 - - sE5_3 - pC5_3", "vC5_3 - - A4_2 - G4_3", "vG4_6 - - - - -",
], coro=[
	("F", "A4 - - C5 - D5"), ("G", "vD5 - - - B4 -"), ("Am", "C5 - - B4 - A4"), ("C", "vG4 - - - - -"),
	("F", "A4 - - C5 - E5"), ("G", "vD5 - - - - B4"), ("Am", "C5 - - hD5 - pC5"), ("C", "vC5 - - - - -"),
])

# ---------------------------------------------------------------- Jauría 3
# "Sábado en la villa". La menor, FACGCE, 6/8 tipo Mineral.
J3 = dict(bpm=100, afinacion=FACGCE, riff=[
	("Am", "A2_12+E3_8 - E4_4 - B3_3 hC4_3 E4_2 C5_4 pB4_2 - G4_3 E4_3"),
	("F", "F2_12+C3_8 - E4_4 - A3_3 hC4_3 E4_2 A4_4 pG4_2 - F4_2 pE4_4"),
	("C", "C3_12+G3_8 - E4_4 - C4_3 hD4_3 E4_2 G4_4 pE4_2 - D4_2 hE4_4"),
	("E", "E3_12+B3_8 - E4_4 - G#3_3 hA3_2 pG#3_2 G#4_4 pE4_2 - B3_3 vE4_4"),
], melodia=[
	"E4_3 - - G4_2 - A4_3", "vA4_6 - - - - -", "G4_2 - E4_2 G4_3 - hA4_3", "vB4_6 - - - - -",
	"C5_3 - - B4_2 - A4_3", "A4_2 - - sC5_3 - pA4_3", "vG4_3 - - E4_2 - D4_3", "vE4_6 - - - - -",
], coro=[
	("F", "A4 - - hC5 - pB4"), ("C", "C5 - - G4 - -"), ("G", "B4 - - hD5 - pC5"), ("Am", "vA4 - - - - -"),
	("F", "A4 - - hC5 - pB4"), ("C", "C5 - - sE5 - D5"), ("G", "vD5 - - - B4 -"), ("E", "G#4 - - vB4 - -"),
])

# ---------------------------------------------------------------- Jauría 4
# "Paradero 14". La mayor con Re maj7, 4/4 lento.
J4 = dict(bpm=80, riff=[
	("Dmaj7", "D3_16+A3_8 C#4_4 F#4_4 E4_6 A3_3 hB3_3 C#4_4 E4_4"),
	("A", "A2_16+E3_8 C#4_4 E4_4 B3_6 A3_3 hB3_3 C#4_4 E4_4"),
	("F#m", "F#2_16+C#3_8 A3_4 C#4_4 E4_6 A3_3 hB3_3 C#4_4 A3_4"),
	("E", "E2_16+B2_8 G#3_4 B3_4 E4_6 G#3_3 hA3_3 B3_4 D#4_4"),
], melodia=[
	"F#4_4 - - E4_2 - F#4_4 - -", "vE4_8 - - - - - - -", "C#4_2 - E4_2 - F#4_4 - hA4_4 -", "vG#4_8 - - - - - - -",
	"A4_4 - - B4_2 - A4_4 - -", "E4_2 - - sA4_4 - - F#4_2 -", "vF#4_4 - - E4_2 - C#4_4 - -", "vB3_8 - - - - - - -",
], coro=[
	("Dmaj7", "C#5 - - A4 - - hB4 -"), ("A", "vC#5 - - - - - - -"), ("F#m", "A4 - - hB4 - - pA4 -"), ("E", "G#4 - - - sB4 - - -"),
	("Dmaj7", "C#5 - - A4 - - hB4 -"), ("A", "vC#5 - - - E5 - pC#5 -"), ("F#m", "A4 - - hB4 - - pA4 -"), ("E", "vE5 - - - - - - -"),
])

# ---------------------------------------------------------------- Jauría 5
# "Fotolog". Re mayor con séptimas mayores, 6/8; el coro pasa a 4/4.
J5 = dict(bpm=112, riff=[
	("Dmaj7", "D3_12+A3_8 - F#4_4 - C#4_3 hD4_3 F#4_2 A4_4 pF#4_2 - E4_3 hF#4_3"),
	("Bm7", "B2_12+F#3_8 - D4_4 - A3_3 hB3_3 D4_2 F#4_4 pD4_2 - A3_3 hB3_3"),
	("Gmaj7", "G2_12+D3_8 - F#4_4 - B3_3 hD4_3 F#4_2 B4_4 pA4_2 - F#4_3 hA4_3"),
	("A6", "A2_12+E3_8 - F#4_4 - C#4_3 hE4_3 F#4_2 A4_4 pF#4_2 - E4_3 pC#4_3"),
], melodia=[
	"A4_3 - - F#4_2 - E4_4", "vF#4_6 - - - - -", "D4_2 - E4_2 F#4_3 - hA4_3", "vE4_6 - - - - -",
	"A4_3 - - B4_2 - A4_3", "F#4_2 - - sD5_3 - pB4_3", "vB4_3 - - A4_2 - F#4_3", "vE4_6 - - - - -",
], coro=[
	("Gmaj7", "B4 - - A4 - - F#4 -"), ("A6", "E4 - - F#4 - - A4 -"), ("Bm7", "vB4 - - - A4 - F#4 -"), ("Dmaj7", "vA4 - - - - - - -"),
	("Gmaj7", "B4 - - A4 - - F#4 -"), ("A6", "E4 - - F#4 - - sA4 -"), ("Bm7", "D5 - - C#5 - - B4 -"), ("Dmaj7", "vA4 - - - - - - -"),
], bpm_coro=116)

# ---------------------------------------------------------------- Jauría 6
# "Toma del liceo". Mi menor, 6/8.
J6 = dict(bpm=104, riff=[
	("Em", "E2_12+B2_8 - G3_4 - B3_4 - E4_3 hF#4_3 G4_4 - F#4_3 E4_3"),
	("C", "C3_12+G3_8 - D4_4 - E4_4 - B3_3 D4_3 E4_4 - G4_3 -"),
	("G", "G2_12+D3_8 - B3_4 - D4_4 - G4_3 hA4_3 B4_4 - A4_3 G4_3"),
	("D", "D3_12+A3_8 - F#4_4 - D4_4 - E4_3 hF#4_3 A4_4 - F#4_3 E4_3"),
], melodia=[
	"B4_3 - - A4_2 - G4_3", "vE4_6 - - - - -", "D4_2 - G4_2 A4_3 - hB4_3", "vA4_6 - - - - -",
	"B4_3 - - D5_2 - B4_3", "A4_2 - - sB4_3 - pG4_3", "vG4_3 - - F#4_2 - E4_3", "vF#4_6 - - - - -",
], coro=[
	("C", "G4 - - A4 - B4"), ("G", "vD5 - - - B4 -"), ("D", "A4 - - F#4 - A4"), ("Em", "vB4 - - - - -"),
	("C", "G4 - - A4 - B4"), ("G", "vD5 - - - E5 -"), ("D", "F#5 - - pE5 - D5"), ("Em", "vE5 - - - - -"),
], vocal="a")

BALADAS = {"jauria_1": J1, "jauria_2": J2, "jauria_3": J3, "jauria_4": J4, "jauria_5": J5, "jauria_6": J6}


# ---------------------------------------------------------------- Cables Pelaos
# Pop punk rápido, afinación estándar. Riff twinkly + power chords + coro gritado.

C1_TWINKLE = [
	("E", "E3_8+B3_4 G#4 B4 E4 C#5 B4 G#4 B4"),
	("B", "B2_8+F#3_4 D#4 F#4 B3 B4 F#4 D#4 F#4"),
	("C#m", "C#3_8+G#3_4 E4 G#4 C#4 C#5 B4 G#4 E4"),
	("A", "A2_8+E3_4 C#4 E4 A3 B4 A4 E4 C#4"),
]
C1_CORO = [
	("A", "C#5:o - - B4:o - - A4:o -"), ("B", "B4:o - - - F#4:e - - -"),
	("E", "G#4:a - - E4:a - - G#4:a -"), ("C#m", "B4:o - - - - - - -"),
	("A", "C#5:o - - B4:o - - A4:o -"), ("B", "B4:o - - A4:o - - G#4:o -"),
	("E", "E4:a - - - - - - -"), ("C#m", ". - - - - - - -"),
]


def solo_notas(mel):
	return [x.split(":")[0] if x not in ("-", ".") else x for x in mel.split()]


def cables_coro(c, coro, vel=1.0):
	for i, (acorde, mel) in enumerate(coro):
		c.power(pw(acorde, "xxxx xxxx"), vel=vel)
		c.bajo(bj(acorde, "RRRR RRRR"), vel=vel)
		c.voz(mel.split(), vel=0.9, grito=True)
		c.lead([transponer(x, 12) if x not in ("-", ".") else x for x in solo_notas(mel)], vel=0.6)
		c.bateria(relleno("caja") if i == len(coro) - 1 else groove("punk", crash=(i % 2 == 0)), vel=vel)
		c.avanzar(16)


def cables_verso(c, twinkle, vel=0.9, muteado=True):
	for k in range(2):
		for i, (acorde, toks) in enumerate(twinkle):
			c.limpia(toks, vel=0.55)
			c.power(pw(acorde, "mmmm mmxm" if muteado else "x--x --x-"), vel=vel * 0.8)
			c.bajo(bj(acorde, "RRRR RRRR"), vel=vel)
			c.bateria(groove("punk2", crash=(i == 0 and k == 0)), vel=vel)
			c.avanzar(16)


def cancion_cables_1():
	c = Cancion("cables_1", 176)
	c.seccion("intro twinkly sola")
	c.nivel(-6, 0.01)
	for _ in range(2):
		for acorde, toks in C1_TWINKLE:
			c.limpia(toks, vel=0.65)
			c.avanzar(16)
	c.seccion("intro banda")
	c.nivel(0, 0.02)
	for i, (acorde, toks) in enumerate(C1_TWINKLE * 2):
		c.limpia(toks, vel=0.6)
		c.power(pw(acorde, "x--x --x-"))
		c.bajo(bj(acorde, "R--R --R-"))
		c.bateria(relleno("toms") if i == 7 else groove("punk2", crash=(i % 4 == 0)))
		c.avanzar(16)
	for vuelta in range(2):
		c.seccion("estrofa")
		c.nivel(-1, 0.02)
		cables_verso(c, C1_TWINKLE)
		c.seccion("coro gritado")
		c.nivel(0, 0.02)
		cables_coro(c, C1_CORO)
		if vuelta == 0:
			c.seccion("respiro")
			c.nivel(-5, 0.05)
			for i, (acorde, toks) in enumerate(C1_TWINKLE):
				c.limpia(toks, vel=0.65)
				c.bateria({"k": "X... .... X... ....", "h": "x.x. x.x. x.x. x.x."} if i < 3 else relleno("redoble"), vel=0.6)
				c.avanzar(16)
	c.seccion("puente medio tiempo")
	c.nivel(-4, 0.05)
	c.nivel(0, 8 * 16 * c.s16)
	for k in range(2):
		for i, (acorde, toks) in enumerate(C1_TWINKLE):
			c.limpia(toks, vel=0.6)
			c.power(pw(acorde, "x--- ----" if k == 0 else "x--- x-x-"), vel=0.7 + 0.1 * k)
			c.bajo(bj(acorde, "R--- ----" if k == 0 else "R--- R-R-"))
			c.bateria(relleno("toms") if (k == 1 and i == 3) else groove("medio"), vel=0.7 + 0.1 * k)
			c.avanzar(16)
	c.seccion("coro x2")
	cables_coro(c, C1_CORO)
	cables_coro(c, C1_CORO[:7] + [("C#m", "B4:o - - A4:o - G#4:o - -")])
	c.seccion("final")
	for i, acorde in enumerate(["E", "E", "E", "E"]):
		if i < 3:
			c.power(pw(acorde, "x--x --x."), vel=1.0)
			c.bajo(bj(acorde, "R--R --R."))
			c.bateria({"k": "X... ..X. ...X ....", "c": "X... ..X. ...X ...."})
		else:
			c.power(pw(acorde, "x-------"), extra=2.5)
			c.bajo(bj(acorde, "R-------"), extra=2.5)
			c.limpia([golpe("E", 20)] + ["-"] * 7, vel=0.6)
			c.bateria({"k": "X...", "c": "X...", "s": "X..."})
		c.avanzar(16)
	return c


C2_TWINKLE = [
	("Bm", "B2_8+F#3_4 D4 F#4 B4 C#5 B4 F#4 D4"),
	("G", "G2_8+D3_4 B3 D4 G4 A4 B4 D4 A4"),
	("D", "D3_8+A3_4 F#4 A4 D4 E5 D5 A4 F#4"),
	("A", "A2_6+E3_4 C#4 E4 A4 E4 C#4"),  # compás de 3/4
]
C2_CORO = [
	("D", "F#4:o - - - A4:o - F#4:o -"), ("A", "E4:o - - - C#4:o - E4:o -"),
	("Bm", "F#4:a - - - B4:a - A4:a -"), ("G", "G4:o - - - - - F#4:e -"),
	("D", "F#4:o - - - A4:o - F#4:o -"), ("A", "E4:o - - - C#4:o - E4:o -"),
	("Bm", "D5:a - - - C#5:a - B4:a -"), ("G", "A4:o - - - - - - -"),
]


def c2_twinkle(c, vel_l=0.6, banda=None, dist=None):
	for i, (acorde, toks) in enumerate(C2_TWINKLE):
		n = len(toks.split())
		c.limpia(toks, vel=vel_l)
		if banda:
			c.bajo(bj(acorde, ("R--R --R-" if n == 8 else "R--R -R")), vel=banda)
			if n == 8:
				c.bateria(groove("punk2", crash=(i == 0)), vel=banda)
			else:
				c.bateria({"k": "X... .... X...", "s": "..x. xXxX XXXX"}, vel=banda)
		if dist:
			c.power(pw(acorde, ("x--x --x-" if n == 8 else "x--x -x")), vel=dist)
		c.avanzar(n * 2)


def cancion_cables_2():
	c = Cancion("cables_2", 170)
	c.seccion("intro twinkly (con un 3/4)")
	c.nivel(-6, 0.01)
	c2_twinkle(c)
	c2_twinkle(c, 0.6, banda=0.8)
	c.seccion("intro todo")
	c.nivel(0, 0.02)
	c2_twinkle(c, 0.6, banda=1.0, dist=0.9)
	for vuelta in range(2):
		c.seccion("estrofa para-arranca")
		for k in range(2):
			for i, acorde in enumerate(["Bm", "G", "D", "A"]):
				if k == 0:
					c.power(pw(acorde, "x--x --x."), vel=0.95)
					c.bajo(bj(acorde, "R--R --R."))
					c.bateria({"k": "X... ..X. ...X ....", "c": "X... ..X. ...X ....", "h": ".... .... .... x.x."}, vel=0.9)
					c.limpia(arp(acorde, (None, None, None, None, None, None, 4, 3)), vel=0.5)
				else:
					c.power(pw(acorde, "mmmm mmmm"), vel=0.8)
					c.bajo(bj(acorde, "RRRR RRRR"))
					c.limpia(arp(acorde, (0, 2, 4, 3, 1, 3, 4, 2)), vel=0.55)
					c.bateria(relleno("toms") if i == 3 else groove("punk2"), vel=0.9)
				c.avanzar(16)
		c.seccion("coro whoa")
		c.nivel(0, 0.02)
		cables_coro(c, C2_CORO)
		if vuelta == 0:
			c.seccion("twinkly de vuelta")
			c.nivel(-2, 0.05)
			c2_twinkle(c, 0.6, banda=0.9, dist=0.6)
	c.seccion("puente: sólo twinkly y bombo, sube")
	c.nivel(-5, 0.05)
	c.nivel(0, 2 * 30 * c.s16)
	for i in range(2):
		c2_twinkle(c, 0.6, banda=0.4 + 0.25 * i, dist=(0.4 if i == 1 else None))
	c.seccion("coro final x2")
	cables_coro(c, C2_CORO)
	cables_coro(c, C2_CORO)
	c.seccion("final")
	c2_twinkle(c, 0.7, banda=1.0, dist=1.0)
	c.power(pw("Bm", "x-------"), extra=2.5)
	c.bajo(bj("Bm", "R-------"), extra=2.5)
	c.limpia([golpe("Bm", 20)] + ["-"] * 7, vel=0.6)
	c.bateria({"k": "X...", "c": "X...", "s": "X..."})
	c.avanzar(16)
	return c


# ---------------------------------------------------------------- Cables Pelaos: pop punk pegajoso
# Plantilla de pop punk de los 2000: gancho de guitarra solista (que se queda
# pegado), estrofa con palm mute que para y arranca, subida con la caja en
# corcheas, coro gritado por todos en I-V-vi-IV, el gancho de vuelta, un
# quiebre a medio tiempo con "¡hey!" y el coro casi a capela antes del final.
# Cada tema es solo datos para `pop_punk()`.


def pop_punk(nombre_c, bpm, gancho, verso, pre, coro, mute="mmmm mmxm"):
	c = Cancion(nombre_c, bpm)

	def riff(banda=True, vel=1.0):
		for i, (acorde, linea) in enumerate(gancho):
			c.lead(linea, vel=0.85)
			if banda:
				c.power(pw(acorde, "x--x --x-"), vel=0.9 * vel)
				c.bajo(bj(acorde, "R--R --R-"), vel=vel)
				c.bateria(groove("punk2", crash=(i == 0)), vel=vel)
			elif i == len(gancho) - 1:
				c.bateria(relleno("caja"), vel=0.8)
			c.avanzar(16)

	def estrofa():
		for k in range(2):
			for i, acorde in enumerate(verso):
				c.power(pw(acorde, mute), vel=0.8)
				c.bajo(bj(acorde, "RRRR RRRR"), vel=0.9)
				c.bateria(relleno("toms") if (k == 1 and i == 3) else groove("punk2", crash=(k == 0 and i == 0)), vel=0.9)
				c.avanzar(16)

	def subida():
		for i, acorde in enumerate(pre):
			ultimo = i == len(pre) - 1
			c.power(pw(acorde, "xxxx xxxx" if ultimo else "x-x- x-x-"), vel=0.85)
			c.bajo(bj(acorde, "RRRR RRRR"))
			c.bateria(relleno("redoble") if ultimo else {"k": "X... X... X... X...", "s": "..x. x... ..x. x...", "H": "x.x. x.x. x.x. x.x."}, vel=0.9)
			c.avanzar(16)

	def quiebre():
		"""Medio tiempo: golpe, silencio y todos gritan ¡hey!"""
		for i, acorde in enumerate(verso):
			hey = "%s:e" % nombre(raiz(acorde, 57))
			c.power(pw(acorde, "x--- x---"), vel=0.9)
			c.bajo(bj(acorde, "R--- R---"))
			c.voz([hey, "-", "-", "-", hey, "-", "-", "."], vel=0.8, grito=True)
			c.bateria({"k": "X... .... .... ..x.", "s": ".... .... X... ....", "H": "x.x. x.x. x.x. x.x.", "c": "X..............."}, vel=0.85)
			c.avanzar(16)

	def a_capela():
		for i, (acorde, mel) in enumerate(coro[:4]):
			c.voz(mel.split(), vel=0.9, grito=True)
			c.bajo(bj(acorde, "R--- ----"), vel=0.5)
			c.bateria(relleno("redoble") if i == 3 else {"k": "X... .... X... ....", "s": ".... X... .... X..."}, vel=0.7)
			c.avanzar(16)

	c.seccion("intro: el gancho solo")
	c.nivel(-4, 0.01)
	riff(banda=False)
	c.seccion("gancho con la banda")
	c.nivel(0, 0.02)
	riff()
	for vuelta in range(2):
		c.seccion("estrofa (palm mute)")
		c.nivel(-2, 0.05)
		estrofa()
		c.seccion("subida")
		c.nivel(0, len(pre) * 16 * c.s16)
		subida()
		c.seccion("coro")
		cables_coro(c, coro)
		if vuelta == 0:
			c.seccion("gancho")
			riff()
	c.seccion("quiebre: ¡hey!")
	c.nivel(-1, 0.05)
	quiebre()
	c.seccion("coro a capela")
	c.nivel(-3, 0.05)
	a_capela()
	c.seccion("coro final x2")
	c.nivel(0, 0.02)
	cables_coro(c, coro)
	cables_coro(c, coro)
	c.seccion("final: gancho y golpe")
	riff()
	c.power(pw(gancho[0][0], "x-------"), extra=2.5)
	c.bajo(bj(gancho[0][0], "R-------"), extra=2.5)
	c.lead(gancho[0][1].split()[0], vel=0.8, extra=2.0)
	c.bateria({"k": "X...", "c": "X...", "s": "X..."})
	c.avanzar(16)
	return c


# "Cabros chicos". Re mayor, 190 bpm.
C3 = dict(bpm=190, gancho=[
	("D", "A4 - F#4 A4 - D5 - pC#5"),
	("A", "C#5 - A4 C#5 - E5 - pD5"),
	("Bm", "D5 - B4 D5 - F#5 - pE5"),
	("G", "B4 - G4 B4 - vA4 - -"),
], verso=["D", "A", "Bm", "G"], pre=["G", "A", "G", "A"], coro=[
	("D", "A4:o - - A4:o - - F#4:o -"), ("A", "E4:e - - - - - C#4:o -"),
	("Bm", "D4:o - - F#4:o - - A4:a -"), ("G", "B4:a - - A4:a - G4:o -"),
	("D", "A4:o - - A4:o - - F#4:o -"), ("A", "E4:e - - - - - C#4:o -"),
	("Bm", "D4:o - - F#4:o - - B4:a -"), ("G", "A4:o - - - - - - -"),
])

# "Me borraste del Messenger". Do# menor / Mi, 182 bpm, estrofa que para y arranca.
C4 = dict(bpm=182, gancho=[
	("C#m", "G#4 - G#4 B4 - C#5 - B4"),
	("A", "A4 - A4 C#5 - E5 - pC#5"),
	("E", "B4 - B4 G#4 - E4 - sB4"),
	("B", "F#4 - F#4 A4 - vB4 - -"),
], verso=["C#m", "A", "E", "B"], pre=["A", "B", "A", "B"], mute="m.mm m.mx", coro=[
	("E", "B4:o - - G#4:o - - E4:o -"), ("B", "F#4:o - - - D#4:e - F#4:o -"),
	("C#m", "G#4:a - - B4:a - - C#5:a -"), ("A", "B4:o - - A4:o - - G#4:o -"),
	("E", "B4:o - - G#4:o - - E4:o -"), ("B", "F#4:o - - - D#4:e - F#4:o -"),
	("C#m", "G#4:a - - B4:a - - E5:a -"), ("A", "C#5:o - - B4:o - - - -"),
])

# "Vacaciones de invierno". Sol mayor, 196 bpm: el gancho sube por escalones.
C5 = dict(bpm=196, gancho=[
	("G", "D4 - B3 D4 - G4 - pF#4"),
	("D", "F#4 - D4 F#4 - A4 - pG4"),
	("Em", "G4 - E4 G4 - B4 - pA4"),
	("C", "G4 - - E4 - sG4 - -"),
], verso=["G", "D", "Em", "C"], pre=["C", "D", "C", "D"], coro=[
	("G", "B4:o - - B4:o - - D5:a -"), ("D", "A4:o - - - F#4:o - - -"),
	("Em", "G4:o - - G4:o - - B4:a -"), ("C", "A4:a - - G4:o - E4:o -"),
	("G", "B4:o - - B4:o - - D5:a -"), ("D", "A4:o - - - F#4:o - D5:a -"),
	("Em", "B4:a - - - A4:o - G4:o -"), ("C", "G4:o - - - - - - -"),
])

POP_PUNK = {"cables_3": C3, "cables_4": C4, "cables_5": C5}


# ---------------------------------------------------------------- Los Picaflores
# Dúo instrumental de math rock: solo guitarra limpia y batería (sin bajo ni voz).
# La guitarra se toca a dos manos sobre el diapasón: la izquierda martilla los
# bajos en las cuerdas graves (hammer-on desde la nada) y la derecha hace tapping
# arriba, en compases raros (7/8, 9/8, 5/4) y grupos de 3 contra 4. La batería
# sigue los acentos de la guitarra. Inspirado en el math rock de tapping limpio,
# sin copiar temas.


def dos_manos(izq, der, patron, ring=3):
	"""Una semicorchea por letra: i = mano izquierda (siguiente nota de `izq`),
	d = mano derecha (siguiente de `der`), x = las dos juntas, - = nada.
	Con dos dedos de la derecha: D = díada de la derecha (las dos siguientes de
	`der`) y X = izquierda más díada (tres voces a la vez)."""
	out = []
	a = b = 0
	for ch in patron.replace(" ", ""):
		if ch == "i":
			out.append("h%s_%g" % (izq[a % len(izq)], ring + 3))
			a += 1
		elif ch == "d":
			out.append("t%s_%g" % (der[b % len(der)], ring))
			b += 1
		elif ch == "x":
			out.append("h%s_%g+t%s_%g" % (izq[a % len(izq)], ring + 6, der[b % len(der)], ring + 4))
			a += 1
			b += 1
		elif ch == "D":
			out.append("t%s_%g+t%s_%g" % (der[b % len(der)], ring + 1, der[(b + 1) % len(der)], ring + 1))
			b += 2
		elif ch == "X":
			out.append("h%s_%g+t%s_%g+t%s_%g" % (izq[a % len(izq)], ring + 6, der[b % len(der)], ring + 4,
												der[(b + 1) % len(der)], ring + 4))
			a += 1
			b += 2
		else:
			out.append("-")
	return out


def bat_sigue(patron, fuerte=True):
	"""Batería que sigue a la guitarra: bombo en cada golpe de la izquierda,
	caja a la mitad y al final del compás, fantasmas entre medio."""
	p = patron.replace(" ", "")
	n = len(p)
	k = "".join(("X" if j == 0 else "x") if ch in "ixX" else "." for j, ch in enumerate(p))
	s = ["o" if (j % 4 == 3) else "." for j in range(n)]
	s[(n // 2) // 2 * 2] = "X"
	s[n - 2] = "X" if n > 12 else s[n - 2]
	platillo = "".join(("x" if j % 4 == 0 else "o") if j % 2 == 0 else "." for j in range(n))
	return {"k": k, "s": "".join(s), "H" if fuerte else "r": platillo}


def picaflores(nombre_c, bpm, a, patron_a, b, patron_b, golpes):
	"""a, b: listas de (izq, der) por compás. `golpes`: patrón del quiebre (x y silencios)."""
	c = Cancion(nombre_c, bpm)
	na, nb = len(patron_a.replace(" ", "")), len(patron_b.replace(" ", ""))

	# parte C: misma base, pero la derecha toca notas largas (respira)
	patron_c = "".join("i" if j % 8 == 0 else ("d" if j % 4 == 2 else "-") for j in range(na))

	def parte(acordes, patron, n, vueltas=1, bat=None, vel=0.62, crash=True, ring=3):
		for v in range(vueltas):
			for i, (izq, der) in enumerate(acordes):
				c.limpia(dos_manos(izq, der, patron, ring), paso=1, vel=vel, brillo=0.95)
				if bat is not None:
					g = bat_sigue(patron, bat)
					if crash and i == 0 and v == 0:
						g["c"] = "X" + "." * (n - 1)
					c.bateria(g, vel=0.8 if bat else 0.6)
				c.avanzar(n)

	c.seccion("intro: guitarra sola")
	c.nivel(-5, 0.01)
	parte(a, patron_a, na)
	c.seccion("entra la batería")
	c.nivel(0, 0.02)
	parte(a, patron_a, na, 2, bat=True)
	c.seccion("parte B (bailable)")
	parte(b, patron_b, nb, 2, bat=True)
	c.seccion("parte C (respira)")
	c.nivel(-3, 0.05)
	parte(a, patron_c, na, 2, bat=False, vel=0.66, ring=7)
	c.seccion("A de vuelta")
	c.nivel(0, 0.02)
	parte(a, patron_a, na, 2, bat=True)
	c.seccion("quiebre: golpes y silencios")
	c.nivel(-2, 0.05)
	ng = len(golpes.replace(" ", ""))
	for izq, der in a:
		c.limpia(dos_manos(izq, der, golpes, ring=4), paso=1, vel=0.7, brillo=0.95)
		p = golpes.replace(" ", "").replace("-", ".")
		c.bateria({"k": p.replace("x", "X").replace("i", "x").replace("d", "."),
				   "c": p.replace("x", "X").replace("i", ".").replace("d", "."),
				   "s": p.replace("x", "x").replace("i", ".").replace("d", "o")}, vel=0.85)
		c.avanzar(ng)
	c.seccion("B suave, va subiendo")
	c.nivel(-7, 0.05)
	c.nivel(0, 2 * len(b) * nb * c.s16)
	parte(b, patron_b, nb, 1, bat=False, vel=0.55, crash=False)
	parte(b, patron_b, nb, 1, bat=True)
	c.seccion("A final, apurando")
	c.tempo(bpm + 4)
	parte(a, patron_a, na, 2, bat=True)
	c.seccion("final")
	izq, der = a[0]
	c.limpia(["h%s_24+t%s_24+t%s_24" % (izq[0], der[0], der[1])] + ["-"] * 15, paso=1, vel=0.7, brillo=0.95)
	c.bateria({"k": "X...", "c": "X...", "s": "X..."})
	c.avanzar(16)
	return c


# "Colibrí". La mayor, 7/8 (3+2+2) y una parte B en 5/4.
P1 = dict(bpm=158, a=[
	(["A2", "E3", "A3"], ["B4", "C#5", "G#4", "E5"]),
	(["F#2", "C#3", "F#3"], ["A4", "B4", "E5", "C#5"]),
	(["D3", "A3", "F#3"], ["F#4", "A4", "C#5", "E5"]),
	(["E2", "B2", "E3"], ["G#4", "C#5", "B4", "E5"]),
], patron_a="iddidd idid iddd", b=[
	(["D3", "A3"], ["E5", "C#5", "A4", "F#4"]),
	(["E3", "B3"], ["E5", "B4", "G#4", "F#4"]),
	(["C#3", "G#3"], ["E5", "C#5", "B4", "G#4"]),
	(["F#3", "C#4"], ["A5", "E5", "C#5", "A4"]),
], patron_b="iddd iddd idid iddd iddd", golpes="x----- x--- x-dd")

# "Pasaje sin salida". Mi menor con Do lidio, 9/8 (2+2+2+3) y B en 4/4.
P2 = dict(bpm=150, a=[
	(["E2", "B2", "E3"], ["F#4", "G4", "D5", "B4"]),
	(["C3", "G3", "C3"], ["E4", "F#4", "B4", "G4"]),
	(["G2", "D3", "G3"], ["E4", "B4", "D5", "A4"]),
	(["F#2", "D3", "A3"], ["A4", "E5", "D5", "F#4"]),
], patron_a="idid idid idid iddidd", b=[
	(["A2", "E3"], ["C5", "B4", "G4", "E4"]),
	(["C3", "G3"], ["D5", "B4", "G4", "E4"]),
	(["G2", "D3"], ["D5", "A4", "F#4", "B4"]),
	(["B2", "F#3"], ["D#5", "B4", "F#4", "A4"]),
], patron_b="iddd iddd iddi didd", golpes="x--- x--- x--- x-dddd")

# "Ola de calor". Re mayor, 4/4 rápido con grupos de 3 encima y B en 6/8.
P3 = dict(bpm=168, a=[
	(["D3", "A3", "E3"], ["F#4", "A4", "C#5"]),
	(["B2", "F#3", "D3"], ["E4", "A4", "D5"]),
	(["G2", "D3", "B2"], ["F#4", "B4", "D5"]),
	(["A2", "E3", "G3"], ["E4", "B4", "D5"]),
], patron_a="iddiddiddidd idid", b=[
	(["D3", "A3"], ["E5", "C#5", "A4"]),
	(["G3", "D3"], ["F#5", "D5", "B4"]),
	(["E3", "B3"], ["G5", "D5", "B4"]),
	(["A3", "E3"], ["E5", "C#5", "G4"]),
], patron_b="iddidd iddidd", golpes="x--x --x- --x- x-dd")

PICAFLORES = {"picaflores_1": P1, "picaflores_2": P2, "picaflores_3": P3}
# Sin bajo ni voces: la guitarra al frente.
NIVELES_PICAFLORES = {"limpia": -6.0, "bat": -9.5}


# ---------------------------------------------------------------- Los Picaflores: temas técnicos
# Los temas 4 a 6 son más técnicos que los primeros: cambian de compás dentro del
# tema (11/8, 7/8, 5/8 + 7/8, 9/8, 5/4, 4/4 desplazado), tapean con dos dedos de
# la derecha (D y X en `dos_manos`), cruzan las manos en polirritmia y cortan con
# golpes al unísono de guitarra y batería. Cada uno tiene un motivo (la derecha del
# primer compás de "A") que abre, vuelve a la mitad y cierra; en "La once" vuelve
# una tercera menor más arriba.
#
# Son datos para `picaflores_tecnico()`:
# - `partes`: nombre -> compases (izq, der, patrón). El patrón es el de `dos_manos`,
#   o "poli N CADA PASO": N semicorcheas en que la izquierda toca cada CADA
#   semicorcheas y la derecha corre parejo cada PASO (2/3 = seisillos).
# - `forma`: (parte, vueltas, batería, nivel dB, opciones). Batería: None (guitarra
#   sola), "suave" (ride), "sigue" (sigue los acentos), "unisono" (golpe con golpe).
#   Opciones: nombre, semis (transporta), tempo, ring, vel.


def _poli(patron):
	_, n, cada, paso = patron.split()
	return int(n), float(cada), float(paso)


def tocar_poli(c, izq, der, patron, vel, ring=2):
	"""Polirritmo entre las manos: la izquierda martilla cada `cada` semicorcheas
	(3 = corchea con puntillo, 8/3 = tresillo de negra) y la derecha tapea parejo
	cada `paso` (2/3 = seisillos) recorriendo su figura, que por largo no calza con
	el pulso: los acentos se van corriendo."""
	n, cada, paso = _poli(patron)
	ni = int(np.ceil(n / cada - 1e-6))
	c.limpia(["h%s_%g" % (izq[j % len(izq)], ring + 3) for j in range(ni)], paso=cada, vel=vel, brillo=0.95)
	nd = int(round(n / paso))
	c.limpia(["t%s_%g" % (der[j % len(der)], ring) for j in range(nd)], paso=paso, vel=vel * 0.92, brillo=0.95)
	return n, [int(round(j * cada)) for j in range(ni)]


def bat_poli(n, golpes_izq):
	"""La batería sigue a la izquierda con el bombo (el 3 contra 4 se oye en el pie)
	y la caja y el hi-hat siguen en negras, en el compás."""
	k = ["."] * n
	for j, g in enumerate(golpes_izq):
		if g < n:
			k[g] = "X" if j == 0 else "x"
	s = ["o" if j % 4 == 2 else "." for j in range(n)]
	for j in range(4, n, 8):
		s[j] = "X"
	h = "".join("x" if j % 4 == 0 else "." for j in range(n))
	return {"k": "".join(k), "s": "".join(s), "h": h}


def bat_unisono(patron):
	"""Corte al unísono: cada golpe de guitarra (X, x) es bombo, caja y platillo."""
	p = patron.replace(" ", "")
	golpe_ = "".join("X" if ch == "X" else ("x" if ch == "x" else ".") for ch in p)
	return {"k": golpe_, "s": golpe_, "c": golpe_}


def picaflores_tecnico(nombre_c, bpm, partes, forma, afinacion=None):
	c = Cancion(nombre_c, bpm, afinacion=afinacion, trastes=24)  # la Fabi tapea en una de 24 trastes
	ultimo = None
	for parte, vueltas, bat, nivel, *resto in forma:
		op = resto[0] if resto else {}
		semis = op.get("semis", 0)
		if "tempo" in op:
			c.tempo(op["tempo"])
		c.seccion(op.get("nombre", parte))
		c.nivel(nivel, op.get("rampa", 0.03))
		vel = op.get("vel", 0.62)
		for v in range(vueltas):
			for i, (izq, der, patron) in enumerate(partes[parte]):
				izq_t = [transponer(x, semis) for x in izq]
				der_t = [transponer(x, semis) for x in der]
				ultimo = (izq_t, der_t)
				if patron.startswith("poli"):
					n, golpes_izq = tocar_poli(c, izq_t, der_t, patron, vel, op.get("ring", 2))
					if bat:
						c.bateria(bat_poli(n, golpes_izq), vel=0.75)
				else:
					c.limpia(dos_manos(izq_t, der_t, patron, op.get("ring", 3)), paso=1, vel=vel, brillo=0.95)
					n = len(patron.replace(" ", ""))
					if bat == "unisono":
						c.bateria(bat_unisono(patron), vel=0.9)
					elif bat:
						g = bat_sigue(patron, bat == "sigue")
						if i == 0 and v == 0 and bat == "sigue":
							g["c"] = "X" + "." * (n - 1)
						c.bateria(g, vel=0.8 if bat == "sigue" else 0.6)
				c.avanzar(n)
	c.seccion("final")
	izq, der = ultimo
	c.limpia(["h%s_24+t%s_24+t%s_24" % (izq[0], der[0], der[2])] + ["-"] * 15, paso=1, vel=0.72, brillo=0.95)
	c.bateria({"k": "X...", "c": "X...", "s": "X..."})
	c.avanzar(16)
	return c


# "La once". Si menor, 11/8 (3+3+3+2) con B en 7/8 a dos dedos, un polirritmo en
# 4/4 (izquierda en corcheas con puntillo, derecha en seisillos) y cortes al
# unísono. El motivo (Fa#-Mi-Re-Mi-Fa#-La...) vuelve al final en Re menor.
_A11 = "iddidd iddidd iddidd idid"
_B7 = "iDdd iDdd iddDdd"
P4 = dict(bpm=152, partes={
	"A": [
		(["B2", "F#3", "B3", "F#3"], ["F#5", "E5", "D5", "E5", "F#5", "A5", "F#5", "E5", "D5", "C#5", "B4", "C#5", "D5", "E5"], _A11),
		(["G2", "D3", "G3", "D3"], ["F#5", "E5", "D5", "E5", "F#5", "B5", "A5", "G5", "F#5", "E5", "D5", "E5", "F#5", "D5"], _A11),
		(["E2", "B2", "E3", "B2"], ["G5", "F#5", "E5", "F#5", "G5", "B5", "G5", "F#5", "E5", "D5", "B4", "D5", "E5", "F#5"], _A11),
		(["F#2", "C#3", "F#3", "C#3"], ["F#5", "E5", "C#5", "E5", "F#5", "A#5", "F#5", "E5", "C#5", "A#4", "C#5", "E5", "F#5", "C#5"], _A11),
	],
	"B": [
		(["D3", "A3"], ["A4", "D5", "F#5", "A5", "E5", "D5", "B4"], _B7),
		(["A2", "E3"], ["A4", "C#5", "E5", "A5", "D5", "C#5", "B4"], _B7),
		(["G2", "D3"], ["B4", "D5", "G5", "B5", "F#5", "D5", "A4"], _B7),
		(["E3", "B3"], ["G4", "B4", "E5", "G5", "D5", "B4", "F#4"], _B7),
	],
	"C": [
		(["B2", "F#3", "D3"], ["B4", "D5", "F#5", "D5"], "poli 16 3 0.6667"),
		(["G2", "D3", "B2"], ["B4", "D5", "G5", "D5"], "poli 16 3 0.6667"),
		(["D3", "A3", "F#3"], ["A4", "D5", "F#5", "D5"], "poli 16 3 0.6667"),
		(["A2", "E3", "C#3"], ["A4", "C#5", "E5", "C#5"], "poli 16 3 0.6667"),
	],
	"G": [
		(["B2"], ["D5", "F#5"], "X-X--- X-X--- X-X--- XXXX"),
		(["G2"], ["D5", "G5"], "X-X--- X-X--- X-X--- XXXX"),
		(["E2"], ["E5", "G5"], "X-X--- X-X--- X-X--- X---"),
		(["F#2"], ["C#5", "F#5"], "X----- X----- X-X-X- XXXX"),
	],
}, forma=[
	("A", 1, None, -5, {"nombre": "intro: el motivo solo (11/8)"}),
	("A", 1, "sigue", 0, {"nombre": "entra la batería"}),
	("B", 2, "sigue", 0, {"nombre": "B en 7/8, a dos dedos"}),
	("G", 1, "unisono", -1, {"nombre": "corte al unísono"}),
	("C", 2, "sigue", -1, {"nombre": "polirritmo: 3 contra 4, derecha en seisillos"}),
	("A", 1, "sigue", 0, {"nombre": "vuelve el motivo"}),
	("B", 1, "suave", -4, {"nombre": "B respira", "ring": 5}),
	("G", 1, "unisono", -1, {"nombre": "corte al unísono"}),
	("A", 2, "sigue", 0, {"nombre": "el motivo en Re menor (sube una tercera)", "semis": 3, "tempo": 158}),
])

# "Chubasco". Re lidio en afinación Drop D: el motivo alterna un 5/8 y un 7/8
# (la frase dura 12 corcheas pero nunca cae igual), B en 9/8 con tres voces (X),
# una tormenta de seisillos (5 notas contra 6) y cortes al unísono en 5 + 7.
_A5 = "iddidd idid"
_A7 = "idid idid iddidd"
_B9 = "Xdid Xdid Xdid Xddidd"
DROP_D = ("D2", "A2", "D3", "G3", "B3", "E4")
P5 = dict(bpm=160, afinacion=DROP_D, partes={
	"A": [
		(["D2", "A2", "D3"], ["F#5", "E5", "A5", "F#5", "G#5", "F#5"], _A5),
		(["G2", "D3", "G3"], ["E5", "D5", "B4", "D5", "E5", "F#5", "E5", "D5"], _A7),
		(["D2", "A2", "D3"], ["F#5", "E5", "A5", "F#5", "G#5", "A5"], _A5),
		(["E2", "B2", "E3"], ["B5", "A5", "F#5", "E5", "D5", "E5", "F#5", "E5"], _A7),
		(["B2", "F#3", "B3"], ["F#5", "D5", "B4", "D5", "E5", "F#5"], _A5),
		(["G2", "D3", "G3"], ["G5", "F#5", "D5", "B4", "D5", "E5", "F#5", "A5"], _A7),
		(["A2", "E3", "A3"], ["E5", "C#5", "A4", "C#5", "E5", "G5"], _A5),
		(["A2", "E3", "A3"], ["F#5", "E5", "D5", "C#5", "D5", "E5", "A4", "C#5"], _A7),
	],
	"B": [
		(["G2", "D3", "F#3"], ["B4", "D5", "F#5", "A5", "E5", "D5"], _B9),
		(["F#2", "C#3", "E3"], ["A4", "C#5", "E5", "G#5", "F#5", "C#5"], _B9),
		(["E2", "B2", "D3"], ["G4", "B4", "D5", "F#5", "E5", "B4"], _B9),
		(["A2", "E3", "G3"], ["A4", "C#5", "E5", "G5", "F#5", "E5"], _B9),
	],
	"C": [
		(["D2", "A2"], ["A4", "D5", "F#5", "A5", "E5"], "poli 16 4 0.6667"),
		(["C3", "G2"], ["G4", "C5", "E5", "G5", "D5"], "poli 16 4 0.6667"),
		(["G2", "D3"], ["G4", "B4", "D5", "G5", "A5"], "poli 16 4 0.6667"),
		(["A2", "E3"], ["A4", "C#5", "E5", "A5", "B5"], "poli 16 4 0.6667"),
	],
	"G": [
		(["D2"], ["F#5", "A5"], "X-X-X- X-XX"),
		(["A2"], ["E5", "A5"], "X--- X--- X-X-XX"),
	],
}, forma=[
	("A", 1, None, -5, {"nombre": "intro: el motivo solo (5/8 + 7/8)"}),
	("A", 1, "sigue", 0, {"nombre": "entra la batería"}),
	("B", 2, "sigue", 0, {"nombre": "B en 9/8, tres voces"}),
	("G", 2, "unisono", -1, {"nombre": "corte al unísono (5 + 7)"}),
	("C", 2, "sigue", -2, {"nombre": "tormenta: seisillos, 5 contra 6"}),
	("A", 1, "suave", -4, {"nombre": "el motivo respira", "ring": 6}),
	("B", 1, "sigue", 0, {"nombre": "B de vuelta"}),
	("G", 1, "unisono", -1, {"nombre": "corte al unísono"}),
	("A", 2, "sigue", 0, {"nombre": "el motivo final, apurando", "tempo": 166}),
])

# "Gotera". Re mayor en DADGAD. El motivo es una gota: el La agudo que vuelve
# siempre, en grupos de 3 que cruzan la barra del 4/4 (cada compás empieza una
# semicorchea corrida). B en 5/4, tresillos de negra contra semicorcheas y
# cortes al unísono desplazados.
_G1 = "iddiddiddiddiddi"
_G2 = "ddiddiddiddiddid"
_G3 = "diddiddiddiddidd"
_G4 = "iddiddiddidd idid"
_B54 = "iddidd iddidd iddd iddd"
DADGAD = ("D2", "A2", "D3", "G3", "A3", "D4")
P6 = dict(bpm=156, afinacion=DADGAD, partes={
	"A": [
		(["D2", "A2", "F#3"], ["A5", "F#5", "E5", "F#5", "C#5"], _G1),
		(["B2", "F#3", "D3"], ["A5", "F#5", "E5", "F#5", "D5"], _G2),
		(["G2", "D3", "B2"], ["A5", "F#5", "D5", "F#5", "B4"], _G3),
		(["A2", "E3", "C#3"], ["A5", "E5", "C#5", "E5", "G5", "E5"], _G4),
	],
	"B": [
		(["E2", "B2", "D3"], ["G4", "B4", "D5", "F#5", "E5", "B4"], _B54),
		(["G2", "D3", "F#3"], ["A4", "B4", "D5", "F#5", "D5", "B4"], _B54),
		(["B2", "F#3", "A3"], ["A4", "D5", "F#5", "A5", "F#5", "D5"], _B54),
		(["A2", "E3", "G3"], ["C#5", "E5", "A5", "G5", "E5", "C#5"], _B54),
	],
	"C": [
		(["D2", "A2", "D3"], ["D5", "A4", "F#5"], "poli 16 2.6667 1"),
		(["G2", "D3", "G3"], ["D5", "B4", "G5"], "poli 16 2.6667 1"),
		(["D2", "A2", "D3"], ["F#5", "A4", "A5"], "poli 16 2.6667 1"),
		(["A2", "E3", "A3"], ["E5", "C#5", "A5"], "poli 16 2.6667 1"),
	],
	"G": [
		(["D2"], ["F#5", "A5"], "X--X--X--X--X-X-"),
		(["A2"], ["E5", "A5"], "X--X--X--XXXX---"),
	],
}, forma=[
	("A", 1, None, -5, {"nombre": "intro: la gotera (4/4 desplazado)"}),
	("A", 2, "sigue", 0, {"nombre": "entra la batería"}),
	("G", 1, "unisono", -1, {"nombre": "corte al unísono"}),
	("B", 2, "sigue", 0, {"nombre": "B en 5/4"}),
	("C", 2, "sigue", -2, {"nombre": "tresillos de negra contra semicorcheas"}),
	("A", 1, "suave", -4, {"nombre": "la gotera sola", "ring": 6}),
	("G", 2, "unisono", -1, {"nombre": "cortes al unísono"}),
	("B", 1, "sigue", 0, {"nombre": "B de vuelta"}),
	("A", 2, "sigue", 0, {"nombre": "la gotera final", "tempo": 162}),
])

PICAFLORES_TECNICOS = {"picaflores_4": P4, "picaflores_5": P5, "picaflores_6": P6}


# ---------------------------------------------------------------- Canaleta Rota
# La banda de la Noche 2: rock progresivo e indie melódico chileno de mediados de
# los 2000. Una guitarra limpia arpegia, la segunda guitarra "canta" la melodía
# (como en las baladas de la Jauría) y la solista distorsionada dobla el gancho.
# No hay teclados porque no tenemos muestras CC0 de órgano: todo son las guitarras,
# el bajo y la batería de siempre, y el coro sintético muy atrás.
#
# Cada tema es solo datos para `progresivo()`: los acordes son nombres libres
# ('F#m7', 'D/F#', 'Gsus4', ver `acorde_p`), las melodías van en corcheas (6 por
# compás en 6/8, 8 en 4/4) y la guitarra que canta deja sonar cada nota hasta la
# siguiente. La forma es progresiva: intro, estrofa, precoro, coro con gancho,
# sección instrumental en otro compás (`grupos` de corcheas, p. ej. (4, 4, 3, 3)
# = 7/4) y otro tempo, puente y coro final más grande: `modula` lo sube unos
# semitonos y `doble` lo toca a doble tiempo.

TOPE_GUITARRA = midi("E4") + 22  # Re6: traste 22 de la primera cuerda

_CALIDAD = {  # (tercera, color de la voz de arriba), en semitonos desde la raíz
	"": (4, 19), "m": (3, 19), "7": (4, 22), "maj7": (4, 23), "m7": (3, 22), "6": (4, 21),
	"sus2": (2, 19), "sus4": (5, 19), "add9": (4, 14), "madd9": (3, 14),
}


def acorde_p(nombre_a, semis=0):
	"""Voicing de guitarra de cualquier acorde: (voces, nota del bajo, raíz para el
	power chord). Voces: bajo, quinta, octava, tercera y color, grave -> agudo."""
	base, _, barra = nombre_a.partition("/")
	i = 2 if len(base) > 1 and base[1] in "#b" else 1
	pc = (_pc(base[:i]) - 12 + semis) % 12
	r = 36 + pc
	if r < 40:
		r += 12
	tercera, color = _CALIDAD[base[i:]]
	voces = {r, r + 7, r + 12, r + 12 + tercera, r + color}
	pb = pc if not barra else (_pc(barra) - 12 + semis) % 12
	if barra:
		b = 36 + pb
		if b < 38:
			b += 12
		voces.discard(r)
		voces.add(b)
	bajo_m = 24 + pb
	if bajo_m < 28:
		bajo_m += 12
	return sorted(voces), bajo_m, r


def _trans_tok(tok, semis):
	if semis == 0 or tok in ("-", "."):
		return tok
	out = []
	for p in tok.split("+"):
		vocal = ring = tec = ""
		if ":" in p:
			p, v = p.split(":")
			vocal = ":" + v
		if "_" in p:
			p, r = p.split("_")
			ring = "_" + r
		while p and p[0] in TECNICAS:
			tec += p[0]
			p = p[1:]
		out.append(tec + transponer(p, semis) + ring + vocal)
	return "+".join(out)


def trans(seq, semis=0):
	return [_trans_tok(t, semis) for t in _pasos(seq)]


def ligar(seq, tope=10):
	"""Para la guitarra que canta: cada nota suena hasta la siguiente (como una voz)."""
	toks = _pasos(seq)
	out = []
	for i, t in enumerate(toks):
		if t in ("-", ".") or "_" in t:
			out.append(t)
			continue
		j = i + 1
		while j < len(toks) and toks[j] == "-":
			j += 1
		out.append("%s_%g" % (t, min(j - i, tope) + 0.4))
	return out


def groove_grupos(grupos, fuerte=True):
	"""Batería para un compás agrupado en corcheas, p. ej. (2, 2, 3) = 7/8: bombo y
	caja se turnan al comienzo de cada grupo y el platillo marca las corcheas."""
	n = 2 * sum(grupos)
	k, s, h = ["."] * n, ["."] * n, ["."] * n
	pos = 0
	for gi, g in enumerate(grupos):
		if gi % 2 == 0:
			k[pos] = "X"
			if g >= 3:
				k[pos + 3] = "x"
		else:
			s[pos] = "X"
		s[pos + 2 * g - 1] = "o"
		for j in range(0, 2 * g, 2):
			h[pos + j] = "X" if j == 0 else "x"
		pos += 2 * g
	return {"k": "".join(k), "s": "".join(s), ("H" if fuerte else "r"): "".join(h)}


K68_DOBLE = {"k": "X.x. X.x. X.x.", "s": "..X. ..X. ..X.", "H": "x.x. x.x. x.x."}
RELLENO_68 = {"k": "X... .... ....", "s": "xx.. .... ....", "1": "..xx x... ....", "2": ".... .xx. ....", "3": ".... ...x xXX."}
REDOBLE_68 = {"s": "oooo xxxx XXXX"}


def progresivo(nombre_c, bpm, compas, arpegio, gancho, estrofa, precoro, coro, instrumental, puente, forma,
			   modula=0, doble=False, vocal="o", grooves=None, afinacion=None):
	c = Cancion(nombre_c, bpm, largo_max=340, afinacion=afinacion, trastes=22)
	seis = compas == 12
	corcheas = compas // 2
	for nombre_p, partes in (("gancho", gancho), ("estrofa", estrofa), ("precoro", precoro), ("coro", coro), ("puente", puente)):
		for acorde, mel in partes:
			acorde_p(acorde)
			assert len(_pasos(mel)) == corcheas, (nombre_c, nombre_p, acorde, mel)
	for acorde, mel in instrumental["compases"]:
		assert len(_pasos(mel)) == sum(instrumental["grupos"]), (nombre_c, "instrumental", acorde, mel)
	if seis:
		G = dict(suave=K68_SUAVE, medio=K68, fuerte=K68_FUERTE, doble=K68_DOBLE)
		RELLENO, REDOBLE = RELLENO_68, REDOBLE_68
		PRE = {"k": "X... .... ....", "s": ".... .... X...", "r": "x.x. x.x. x.x."}
		P = dict(pw_coro="x-- x--", pw_doble="xxx xxx", bj_coro="R-- R-R", bj_doble="RRR RRO", bj_estrofa="R-- --R",
				 pw_pre="x-- x--", bj_pre="R-R R-R", largo="------", pw_suave="x-----")
	else:
		G = dict(suave=K44_SUAVE, medio=K44, fuerte=GROOVES_J["abierto"], doble=GROOVES["punk"])
		G.update({k: GROOVES.get(v, GROOVES_J.get(v)) for k, v in (grooves or {}).items()})
		RELLENO, REDOBLE = relleno("toms"), relleno("redoble")
		PRE = {"k": "X... .... X... ....", "s": ".... X... .... X...", "r": "x.x. x.x. x.x. x.x."}
		P = dict(pw_coro="x--x --x-", pw_doble="xxxx xxxx", bj_coro="R--R --RO", bj_doble="RRRR RROR", bj_estrofa="R--- --R-",
				 pw_pre="x--- x---", bj_pre="R-R- R-R-", largo="--------", pw_suave="x-------")

	def arpegiar(acorde, semis=0, vel=0.5, patron=None, ring=3):
		v = acorde_p(acorde, semis)[0]
		toks = []
		for i, idx in enumerate(patron or arpegio):
			if idx is None:
				toks.append("-")
			else:
				toks.append("%s_%g" % (nombre(v[min(idx, len(v) - 1)]), 8 if (i == 0 and idx == 0) else ring))
		c.limpia(toks, vel=vel)

	def cantar(mel, semis=0, vel=0.58):
		c.limpia(ligar(trans(mel, semis)), vel=vel, pista="limpia2", brillo=0.8, t60=4.0)

	def power(acorde, patron, semis=0, vel=0.85):
		r = nombre(acorde_p(acorde, semis)[2])
		c.power([{"x": r, "m": "m" + r, "-": "-", ".": "."}[ch] for ch in patron.replace(" ", "")], vel=vel)

	def bajo(acorde, patron, semis=0, vel=0.9):
		b = acorde_p(acorde, semis)[1]
		mapa = {"R": nombre(b), "O": nombre(b + 12), "Q": nombre(b + 7), "m": "m" + nombre(b), "-": "-", ".": "."}
		c.bajo([mapa[ch] for ch in patron.replace(" ", "")], vel=vel)

	def bat(g, vel=0.9, crash=False):
		g = dict(g)
		if crash:
			g["c"] = "X" + "." * (len(pat(next(iter(g.values())))) - 1)
		c.bateria(g, vel=vel)

	def con_gancho(semis=0, vel=1.0, ritardando=False):
		for i, (acorde, mel) in enumerate(gancho):
			if ritardando:
				c.tempo(bpm * (1 - 0.05 * i))
			arpegiar(acorde, semis, 0.45)
			c.lead(trans(mel, semis), vel=0.8 * vel)
			cantar(mel, semis - 12, 0.4)
			power(acorde, P["pw_coro"], semis, 0.75 * vel)
			bajo(acorde, P["bj_coro"], semis)
			bat(RELLENO if (i == len(gancho) - 1 and not ritardando) else G["fuerte"], 0.85 * vel, crash=(i == 0))
			c.avanzar(compas)

	def intro(con_banda=True):
		c.seccion("intro: guitarra sola")
		c.nivel(-10, 0.01)
		for acorde, _m in gancho:
			arpegiar(acorde, vel=0.6)
			c.avanzar(compas)
		if con_banda:
			c.seccion("intro: el gancho con la banda")
			c.nivel(-2, 0.05)
			con_gancho()

	def estrofa_(k):
		c.seccion("estrofa" + (" (sola)" if k < 0 else " %d" % (k + 1)))
		c.nivel(-9 if k < 0 else (-7 if k == 0 else -5), 0.08)
		for i, (acorde, mel) in enumerate(estrofa):
			arpegiar(acorde, vel=0.55)
			cantar(mel)
			if k >= 0:
				bajo(acorde, P["bj_estrofa"], vel=0.7)
				if k == 1:
					power(acorde, P["pw_suave"], vel=0.35)
				ultimo = i == len(estrofa) - 1
				bat(RELLENO if ultimo else (G["suave"] if k == 0 else G["medio"]), 0.5 if k == 0 else 0.65)
			c.avanzar(compas)

	def precoro_():
		c.seccion("precoro")
		c.nivel(-1, len(precoro) * compas * c.s16)
		for i, (acorde, mel) in enumerate(precoro):
			arpegiar(acorde, vel=0.5)
			cantar(mel, vel=0.62)
			power(acorde, P["pw_pre"], vel=0.55 + 0.08 * i)
			bajo(acorde, P["bj_pre"])
			bat(REDOBLE if i == len(precoro) - 1 else PRE, 0.65 + 0.06 * i)
			c.avanzar(compas)

	def coro_(semis=0, voces=False, a_doble=False, grande=False):
		c.seccion("coro" + (" final" if (semis or a_doble) else "") + (" (todos)" if grande else ""))
		c.nivel(0 if (grande or not voces) else -0.5, 0.05)
		for i, (acorde, mel) in enumerate(coro):
			arpegiar(acorde, semis, 0.4)
			cantar(mel, semis, 0.66)
			c.lead(trans(mel, semis), vel=0.72 if not grande else 0.8)
			if grande:
				# la segunda guitarra la dobla una octava arriba (o abajo, si no le alcanza el diapasón)
				alto = max(midi(x.lstrip(TECNICAS)) for x in trans(mel, semis) if x not in ("-", "."))
				cantar(mel, semis + (12 if alto + 12 <= TOPE_GUITARRA else -12), 0.28)
			if voces:
				c.voz([x if x in ("-", ".") else x + ":" + vocal for x in transponer_seq(" ".join(trans(mel, semis)), -12)],
					  vel=0.7 if grande else 0.55)
			power(acorde, P["pw_doble"] if a_doble else P["pw_coro"], semis, 0.9)
			bajo(acorde, P["bj_doble"] if a_doble else P["bj_coro"], semis)
			ultimo = i == len(coro) - 1
			bat(RELLENO if ultimo else (G["doble"] if a_doble else G["fuerte"]), 0.95, crash=(i % 4 == 0 and not ultimo))
			c.avanzar(compas)

	def instrumental_():
		ins = instrumental
		grupos = ins["grupos"]
		n = 2 * sum(grupos)
		golpes = "".join("x" + "-" * (g - 1) for g in grupos)
		lineas = "".join(("R" if gi % 2 == 0 else "O") + "-" * (g - 1) for gi, g in enumerate(grupos))
		c.tempo(ins.get("bpm", bpm))
		for v in range(ins.get("vueltas", 2)):
			fuerte = v > 0
			metro = "%d/8" % sum(grupos) if sum(grupos) % 2 else "%d/4" % (sum(grupos) // 2)
			c.seccion("instrumental en %s %s" % (metro, "(la solista)" if fuerte else "(la guitarra que canta)"))
			c.nivel(0 if fuerte else -3, 0.05)
			for i, (acorde, mel) in enumerate(ins["compases"]):
				if fuerte:
					c.lead(trans(mel), vel=0.78)
					cantar(mel, -12, 0.35)
				else:
					cantar(mel, 0, 0.62)
				power(acorde, golpes, vel=0.85 if fuerte else 0.5)
				bajo(acorde, lineas)
				bat(groove_grupos(grupos, fuerte), 0.9 if fuerte else 0.7, crash=(i == 0))
				c.avanzar(n)
		c.tempo(bpm)

	def puente_():
		c.seccion("puente")
		c.nivel(-10, 0.1)
		mitad = len(puente) // 2
		escaso = (0, None, None, 4, None, 3) if seis else (0, None, None, 4, None, 3, None, None)
		for i, (acorde, mel) in enumerate(puente):
			if i == mitad:
				c.seccion("puente: sube")
				c.nivel(-2, mitad * compas * c.s16)
			arpegiar(acorde, vel=0.5, patron=escaso, ring=6)
			cantar(mel, vel=0.62)
			bajo(acorde, "R" + P["largo"][1:], vel=0.7)
			if i >= mitad:
				power(acorde, P["pw_suave"], vel=0.3 + 0.1 * (i - mitad))
				bat(REDOBLE if i == len(puente) - 1 else G["suave"], 0.5 + 0.08 * (i - mitad))
			c.avanzar(compas)

	def outro():
		c.seccion("outro: el gancho, frenando")
		c.nivel(0, 0.05)
		con_gancho(modula, ritardando=True)
		c.seccion("acorde final")
		tonica = gancho[0][0]
		v = acorde_p(tonica, modula)[0]
		c.limpia(["+".join("%s_24" % nombre(m) for m in v)] + ["-"] * (corcheas - 1), vel=0.6)
		c.power([nombre(acorde_p(tonica, modula)[2])], extra=2.5, vel=0.9)
		c.bajo([nombre(acorde_p(tonica, modula)[1])], extra=3.0)
		c.lead([_trans_tok(_pasos(gancho[0][1])[0], modula)], vel=0.75, extra=2.0)
		c.bateria({"k": "X...", "c": "X...", "s": "X..."})
		c.avanzar(compas * 2)
		c.tempo(bpm)

	pasos_forma = {
		"intro": intro,
		"intro_sola": lambda: intro(False),
		"estrofa_sola": lambda: estrofa_(-1),
		"estrofa": lambda: estrofa_(0),
		"estrofa2": lambda: estrofa_(1),
		"precoro": precoro_,
		"coro": lambda: coro_(),
		"coro2": lambda: coro_(voces=True),
		"interludio": lambda: (c.seccion("interludio: el gancho"), c.nivel(-1, 0.05), con_gancho()),
		"instrumental": instrumental_,
		"puente": puente_,
		"final": lambda: coro_(modula, True, doble),
		"final2": lambda: coro_(modula, True, doble, grande=True),
		"outro": outro,
	}
	for paso_f in forma:
		pasos_forma[paso_f]()
	return c


_FORMA = ["intro", "estrofa", "precoro", "coro", "interludio", "estrofa2", "precoro", "coro2",
		  "instrumental", "puente", "final", "final2", "outro"]

# "Agua en el living". Mi menor / Sol mayor, 6/8. La instrumental pasa a 4/4
# (3+3+2) y el coro final sube un tono.
CR1 = dict(bpm=112, compas=12, arpegio=(0, 2, 3, 4, 3, 2), gancho=[
	("G", "D5 - B4 D5 - G5"), ("D/F#", "F#5 - - D5 - A4"), ("Em", "B4 - D5 E5 - G5"), ("C", "vE5 - - D5 - -"),
], estrofa=[
	("Em", "E4 - - G4 - A4"), ("Cmaj7", "vB4 - - - - -"), ("G", "B4 - A4 G4 - D4"), ("D/F#", "vF#4 - - - - -"),
	("Em", "E4 - - G4 - A4"), ("Cmaj7", "B4 - - sD5 - B4"), ("G", "A4 - G4 - - E4"), ("D/F#", "vF#4 - - - - -"),
], precoro=[
	("Am7", "C5 - - B4 - A4"), ("C", "G4 - - E4 - G4"), ("Am7", "C5 - - D5 - E5"), ("D", "vF#5 - - - D5 -"),
], coro=[
	("G", "D5 - B4 - - G4"), ("D/F#", "vA4 - - - - -"), ("Em", "B4 - - D5 - E5"), ("C", "vD5 - - - - -"),
	("G", "D5 - B4 - - G4"), ("D/F#", "A4 - - B4 - A4"), ("C", "G4 - - E4 - G4"), ("D", "vA4 - - - - -"),
], instrumental=dict(grupos=(3, 3, 2), vueltas=3, compases=[
	("Em", "E5 B4 hD5 E5 B4 hD5 G5 F#5"), ("C", "E5 B4 hD5 E5 B4 hD5 C5 B4"),
	("Em", "E5 B4 hD5 E5 B4 hD5 G5 A5"), ("D", "vF#5 - - D5 - A4 - -"),
]), puente=[
	("Cmaj7", "E5 - - - D5 -"), ("Bm7", "vD5 - - - - -"), ("Am7", "C5 - - - B4 -"), ("G/B", "vB4 - - - - -"),
	("Cmaj7", "E5 - - - F#5 -"), ("Bm7", "vF#5 - - - - -"), ("Am7", "E5 - - D5 - C5"), ("D", "vD5 - - - - -"),
], modula=2, forma=["intro", "estrofa", "estrofa2", "precoro", "coro", "interludio", "estrofa2", "precoro", "coro2",
					"coro2", "instrumental", "puente", "final", "final2", "outro"])

# "Siete cuadras". Re mayor, 4/4 a medio tiempo; la instrumental en 7/4 (4+4+3+3)
# y el coro final sube medio tono (a Mi bemol).
CR2 = dict(bpm=116, compas=16, arpegio=(0, 2, 3, 4, 1, 3, 4, 2), gancho=[
	("D", "A4 D5 F#5 E5 - D5 A4 -"), ("F#m7", "A4 C#5 E5 D5 - C#5 A4 -"),
	("Gmaj7", "B4 D5 F#5 E5 - D5 B4 -"), ("A", "sC#5 - - E5 - vA5 - -"),
], estrofa=[
	("D", "F#4 - - E4 F#4 - A4 -"), ("F#m7", "vA4 - - - - - E4 -"), ("Gmaj7", "D4 - - E4 F#4 - B4 -"), ("Asus4", "vA4 - - - - - - -"),
	("D", "F#4 - - E4 F#4 - A4 -"), ("F#m7", "C#5 - - B4 A4 - E4 -"), ("Em7", "G4 - - F#4 E4 - D4 -"), ("A", "vE4 - - - - - - -"),
], precoro=[
	("Bm7", "D5 - - C#5 B4 - A4 -"), ("A/C#", "E5 - - - C#5 - A4 -"), ("Gmaj7", "F#5 - - E5 D5 - B4 -"), ("A", "vC#5 - - - E5 - - -"),
], coro=[
	("G", "B4 - A4 B4 - D5 - B4"), ("D/F#", "A4 - - - F#4 - A4 -"), ("Em7", "G4 - F#4 G4 - B4 - G4"), ("A", "vE4 - - - - - - -"),
	("G", "B4 - A4 B4 - D5 - E5"), ("D/F#", "F#5 - - E5 - D5 - -"), ("Em7", "D5 - B4 - A4 - G4 -"), ("A", "vA4 - - - - - - -"),
], instrumental=dict(grupos=(4, 4, 3, 3), vueltas=2, compases=[
	("Bm", "B4 D5 F#5 D5 B4 D5 F#5 D5 A5 F#5 D5 E5 D5 C#5"),
	("G", "B4 D5 G5 D5 B4 D5 G5 D5 B5 G5 D5 E5 D5 B4"),
	("D", "A4 D5 F#5 D5 A4 D5 F#5 D5 A5 F#5 D5 E5 F#5 G5"),
	("A", "vA5 - - - E5 - - - C#5 - - E5 - -"),
]), puente=[
	("Em7", "B4 - - - A4 - G4 -"), ("Gmaj7", "vF#4 - - - - - - -"), ("Bm7", "D5 - - - C#5 - B4 -"), ("A", "vC#5 - - - - - - -"),
	("Em7", "B4 - - - D5 - E5 -"), ("Gmaj7", "vF#5 - - - - - D5 -"), ("Bm7", "E5 - - - D5 - C#5 -"), ("A", "vE5 - - - - - - -"),
], modula=1, forma=_FORMA)

# "Canaleta". Do mayor, balada a 74 que crece: empieza con la guitarra sola, la
# instrumental es un vals (3/4, más rápido) y el coro final va a doble tiempo.
CR3 = dict(bpm=74, compas=16, arpegio=(0, 2, 3, 4, 3, 2, 1, 2), vocal="a", gancho=[
	("C", "G4 - C5 - E5 - D5 -"), ("Em/B", "vB4 - - - G4 - - -"), ("Am7", "A4 - C5 - E5 - G5 -"), ("Fmaj7", "vE5 - - - - - - -"),
], estrofa=[
	("C", "E4 - - G4 - - C5 -"), ("Em/B", "vB4 - - - - - - -"), ("Am7", "A4 - - G4 - E4 G4 -"), ("Fmaj7", "vA4 - - - - - - -"),
	("C", "E4 - - G4 - - C5 -"), ("Em/B", "vD5 - - - B4 - - -"), ("Am7", "C5 - - B4 - A4 - G4"), ("G", "vG4 - - - - - - -"),
], precoro=[
	("Dm7", "F4 - A4 - C5 - - -"), ("Em7", "G4 - B4 - D5 - - -"), ("Fmaj7", "A4 - C5 - E5 - - -"), ("G", "vD5 - - - - - - -"),
], coro=[
	("Fmaj7", "C5 - - A4 - C5 - E5"), ("C/E", "vE5 - - - D5 - - -"), ("Am7", "C5 - - A4 - G4 - A4"), ("G", "vB4 - - - G4 - - -"),
	("Fmaj7", "C5 - - A4 - C5 - F5"), ("C/E", "vE5 - - - D5 - C5 -"), ("Dm7", "D5 - - C5 - A4 - F4"), ("Gsus4", "vG4 - - - - - - -"),
], instrumental=dict(grupos=(2, 2, 2), bpm=84, vueltas=2, compases=[
	("Am", "E5 - D5 C5 - B4"), ("F", "C5 - - A4 - -"), ("C", "G4 - C5 E5 - G5"), ("G", "vD5 - - - - -"),
	("Am", "E5 - D5 C5 - B4"), ("F", "A5 - G5 F5 - E5"), ("C", "E5 - D5 C5 - G4"), ("G", "vB4 - - - - -"),
]), puente=[
	("Am", "E5 - - - - - D5 -"), ("Em/G", "vB4 - - - - - - -"), ("Fmaj7", "C5 - - - - - A4 -"), ("C/E", "vG4 - - - - - - -"),
	("Dm7", "F4 - - A4 - - D5 -"), ("Am/C", "vC5 - - - - - - -"), ("Bb", "D5 - - - - - F5 -"), ("Gsus4", "vG5 - - - - - - -"),
], doble=True, forma=["intro_sola", "estrofa_sola", "precoro", "coro", "estrofa2", "precoro", "coro2",
					  "instrumental", "puente", "final", "final2", "outro"])

# "Paraguas dado vuelta". Mi mayor a 154, para el pogo: estrofa a tierra, coro
# abierto, la instrumental en 7/8 (2+2+3) y el final medio tono arriba a doble tiempo.
CR4 = dict(bpm=154, compas=16, arpegio=(0, 2, 4, 2, 0, 2, 4, 2), gancho=[
	("E", "G#4 B4 E5 B4 G#5 - F#5 E5"), ("B", "F#4 B4 D#5 B4 F#5 - E5 D#5"),
	("C#m", "E4 G#4 C#5 G#4 E5 - D#5 C#5"), ("A", "C#5 - B4 - sA4 - - -"),
], estrofa=[
	("C#m", "G#4 - G#4 - B4 - G#4 -"), ("A", "A4 - - - E4 - - -"), ("E", "G#4 - G#4 - B4 - E5 -"), ("B", "vD#5 - - - - - - -"),
	("C#m", "G#4 - G#4 - B4 - G#4 -"), ("A", "A4 - - - C#5 - B4 -"), ("E", "G#4 - E4 - G#4 - B4 -"), ("B", "vF#4 - - - - - - -"),
], precoro=[
	("A", "C#5 - - B4 - A4 - B4"), ("B", "D#5 - - C#5 - B4 - -"), ("C#m", "E5 - - D#5 - C#5 - E5"), ("B", "vF#5 - - - - - - -"),
], coro=[
	("E", "E5 - - D#5 - C#5 - B4"), ("B", "vB4 - - - - G#4 - -"), ("C#m", "C#5 - - B4 - C#5 - E5"), ("A", "vE5 - - - C#5 - B4 -"),
	("E", "E5 - - D#5 - C#5 - B4"), ("B", "vB4 - - - - D#5 - -"), ("A", "E5 - - C#5 - B4 - A4"), ("B", "vB4 - - - - - - -"),
], instrumental=dict(grupos=(2, 2, 3), vueltas=4, compases=[
	("C#m", "C#5 E5 G#5 E5 C#5 E5 G#5"), ("A", "C#5 E5 A5 E5 C#5 E5 A5"),
	("E", "B4 E5 G#5 E5 B4 E5 G#5"), ("B", "B4 D#5 F#5 D#5 vB5 - -"),
]), puente=[
	("A", "C#5 - - - B4 - - -"), ("E/G#", "vB4 - - - G#4 - - -"), ("F#m7", "A4 - - - C#5 - - -"), ("B", "vD#5 - - - - - - -"),
	("A", "C#5 - - - E5 - - -"), ("E/G#", "vD#5 - - - B4 - - -"), ("F#m7", "A4 - - - F#4 - - -"), ("B", "vB4 - - - - - - -"),
], modula=1, doble=True, grooves={"medio": "punk2", "fuerte": "abierto"},
	forma=["intro", "estrofa", "precoro", "coro", "coro2", "interludio", "estrofa2", "precoro", "coro2", "coro2",
		   "instrumental", "interludio", "puente", "final", "final2", "outro"])

# "Velas". Si menor, épico de cierre a 92: la instrumental en 5/4 (3+3+2+2) y más
# rápida, y el coro final sube un tono (a Do# menor) con todo el living cantando.
CR5 = dict(bpm=92, compas=16, arpegio=(0, 2, 3, 4, 2, 3, 4, 3), vocal="a", gancho=[
	("Bm", "F#5 - - D5 - E5 - F#5"), ("G", "vG5 - - - F#5 - D5 -"), ("D", "A5 - - F#5 - D5 - E5"), ("A", "vC#5 - - - - - - -"),
], estrofa=[
	("Bm", "D4 - - F#4 - B4 - -"), ("Gmaj7", "vA4 - - - F#4 - - -"), ("D", "F#4 - - A4 - D5 - -"), ("A", "vC#5 - - - - - - -"),
	("Bm", "D4 - - F#4 - B4 - D5"), ("Gmaj7", "vD5 - - - B4 - A4 -"), ("Em7", "G4 - - F#4 - E4 - G4"), ("F#", "vF#4 - - - - - - -"),
], precoro=[
	("Em7", "E4 - G4 - B4 - D5 -"), ("G", "vD5 - - - B4 - - -"), ("Asus4", "D5 - - - E5 - - -"), ("A", "vC#5 - - - E5 - - -"),
], coro=[
	("G", "B4 - - D5 - - F#5 -"), ("D", "vF#5 - - - E5 - D5 -"), ("A", "C#5 - - D5 - E5 - -"), ("Bm", "vD5 - - - - - B4 -"),
	("G", "B4 - - D5 - - G5 -"), ("D", "vF#5 - - - A5 - F#5 -"), ("A", "E5 - - - D5 - C#5 -"), ("A", "vA4 - - - - - - -"),
], instrumental=dict(grupos=(3, 3, 2, 2), bpm=100, vueltas=2, compases=[
	("Bm", "B4 D5 F#5 B4 D5 F#5 B5 A5 F#5 D5"), ("G", "B4 D5 G5 B4 D5 G5 B5 A5 G5 D5"),
	("Em", "B4 E5 G5 B4 E5 G5 B5 A5 G5 E5"), ("F#", "A#4 C#5 F#5 A#4 C#5 F#5 vA#5 - - -"),
]), puente=[
	("G", "B4 - - - - - A4 -"), ("A", "vC#5 - - - - - - -"), ("F#m", "A4 - - - - - F#4 -"), ("Bm", "vF#4 - - - - - - -"),
	("G", "B4 - - - D5 - - -"), ("A", "vE5 - - - - - C#5 -"), ("Bm", "D5 - - - - - - -"), ("F#", "vC#5 - - - - - - -"),
], modula=2, forma=_FORMA)

PROGRESIVOS = {"canaleta_1": CR1, "canaleta_2": CR2, "canaleta_3": CR3, "canaleta_4": CR4, "canaleta_5": CR5}


# ======================================================================
# Ambientes (todo circular: loopean sin costura)
# ======================================================================

def _f_loop(f, L):
	"""Ajusta una frecuencia para que dé ciclos enteros en el loop."""
	return round(f * L) / L


def poner_circular(x, i, s, g=1.0):
	n = len(x)
	idx = (i + np.arange(len(s))) % n
	np.add.at(x, idx, g * s)


def ladrido(rng):
	dur = rng.uniform(0.11, 0.2)
	n = int(dur * SR)
	t = np.arange(n) / SR
	f0 = rng.uniform(420, 640)
	f = f0 * (1 + 0.4 * np.exp(-t / 0.025)) * (1 - 0.3 * t / dur)
	fase = 2 * np.pi * np.cumsum(f) / SR
	s = np.zeros(n)
	for k in range(1, 12):
		fk = k * f
		a = 1 / (1 + ((fk - 1000) / 350) ** 2) + 0.5 / (1 + ((fk - 2200) / 400) ** 2) + 0.05
		s += a / k ** 0.5 * np.sin(k * fase)
	s *= 1 + 0.5 * np.sin(2 * np.pi * rng.uniform(55, 85) * t)  # aspereza
	s += rng.standard_normal(n) * 0.25
	env = np.clip(t / 0.008, 0, 1) * np.exp(-t * 9) * np.clip((dur - t) / 0.02, 0, 1)
	return s * env


def amb_noche():
	L = 60.0
	n = int(L * SR)
	rng = np.random.default_rng(semilla("amb_noche"))
	t = np.arange(n) / SR
	x = np.zeros(n)
	# zumbido del transformador del poste: 100 Hz (magnetostricción) y armónicos de 50 Hz
	for k, a in ((1, 0.25), (2, 1.0), (3, 0.3), (4, 0.4), (6, 0.15), (8, 0.06)):
		x += a * np.sin(2 * np.pi * _f_loop(50 * k, L) * t + k)
	x *= 0.012 * (1 + 0.15 * ruido_suave(rng, n, 0.5, True))
	# ciudad lejana: ruido café, más autos que pasan a lo lejos
	ciudad = filtrar(rng.standard_normal(n), lo=40, hi=120, orden=1, circular=True)  # ruido café, circular
	ciudad /= np.std(ciudad)
	ciudad *= 0.02 * (1 + 0.3 * ruido_suave(rng, n, 0.2, True))
	autos = np.zeros(n)
	for _ in range(7):
		c0 = rng.uniform(0, L)
		ancho = rng.uniform(2.5, 5.0)
		d = (t - c0 + L / 2) % L - L / 2
		autos += np.exp(-(d / ancho) ** 2) * rng.uniform(0.5, 1.0)
	motor = filtrar(rng.standard_normal(n), lo=60, hi=700, circular=True)
	x += ciudad + motor / np.std(motor) * 0.025 * autos
	# perros lejanos: rachas de 2 a 5 ladridos, a veces otro contesta
	perros = np.zeros(n)
	tt = rng.uniform(1, 6)
	while tt < L - 1:
		for _ in range(int(rng.integers(2, 6))):
			poner_circular(perros, int(tt * SR), ladrido(rng), rng.uniform(0.6, 1.0))
			tt += rng.uniform(0.3, 0.55)
		tt += rng.uniform(5, 14)
	perros = filtrar(perros, lo=250, hi=1400, circular=True)
	perros = convolver(perros, ir_lejos(rng), circular=True)
	x += perros / (np.max(np.abs(perros)) + 1e-9) * 0.09
	return x, True


def ir_lejos(rng, seg=2.2):
	m = int(seg * SR)
	tt = np.arange(m) / SR
	ir = rng.standard_normal(m) * np.exp(-tt / 0.45) * np.clip(tt / 0.08, 0, 1)
	ir = filtrar(ir, hi=1500)
	ir[0] += 2.0
	return ir / np.sqrt(np.sum(ir ** 2))


def amb_zumbido():
	L = 40.0
	n = int(L * SR)
	rng = np.random.default_rng(semilla("amb_zumbido"))
	t = np.arange(n) / SR
	# intensidad: sube despacio durante el loop y vuelve (sin costura)
	ii = 0.5 - 0.5 * np.cos(2 * np.pi * t / L)
	ii = 0.35 + 0.65 * ii ** 1.5
	ii *= 1 + 0.08 * ruido_suave(rng, n, 3, True)
	x = np.zeros(n)
	for f in (_f_loop(49.5, L), _f_loop(50.0, L), _f_loop(50.5, L)):  # batido lento
		ph = 2 * np.pi * f * t
		x += np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.4 * np.sin(3 * ph) + 0.3 * np.sin(4 * ph) + 0.2 * np.sin(6 * ph)
	x /= np.max(np.abs(x))
	x = np.tanh(x * (1.5 + 5 * ii)) / np.tanh(1.5 + 5 * ii)  # se ensucia al crecer
	x *= ii
	# chisporroteo (arco eléctrico) más seguido cuando está fuerte
	chis = np.zeros(n)
	tt = 0.0
	while tt < L:
		k = int(tt * SR)
		if rng.random() < ii[k] ** 3:
			largo = int(rng.uniform(0.01, 0.12) * SR)
			ráfaga = rng.standard_normal(largo) * (rng.random(largo) < 0.25)
			poner_circular(chis, k, ráfaga, rng.uniform(0.3, 1.0))
		tt += rng.uniform(0.05, 0.6)
	chis = filtrar(chis, lo=1500, hi=8000, circular=True)
	x += chis / (np.max(np.abs(chis)) + 1e-9) * 0.35
	# un silbido agudo muy bajo, de esos que se sienten más que se oyen
	x += 0.02 * np.sin(2 * np.pi * _f_loop(3150, L) * t) * ii
	return x, True


def amb_sirena():
	L = 10.0
	n = int(L * SR)
	rng = np.random.default_rng(semilla("sirena"))
	t = np.arange(n) / SR
	f = 720 + 480 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 2.7))  # gemido
	f *= 1 - 0.04 * t / L  # se aleja
	f *= 1 + 0.006 * ruido_suave(rng, n, 4)
	ph = 2 * np.pi * np.cumsum(f) / SR
	s = np.sin(ph) + 0.4 * np.sin(3 * ph) + 0.2 * np.sin(5 * ph)
	s = np.tanh(2.0 * s)
	s = filtrar(s, lo=400, hi=1300)
	s *= np.sin(np.pi * t / L) ** 1.5 * (0.7 + 0.3 * ruido_suave(rng, n, 1.5))  # viento
	s = convolver(s, ir_lejos(rng, 2.5)) * 0.7 + s * 0.15
	fade = int(0.5 * SR)
	s[-fade:] *= np.linspace(1, 0, fade)
	return s, False


def lluvia():
	L = 60.0
	n = int(L * SR)
	rng = np.random.default_rng(semilla("lluvia"))
	t = np.arange(n) / SR
	base = filtrar(rng.standard_normal(n), lo=350, hi=6500, circular=True)
	base /= np.std(base)
	base *= 1 + 0.2 * ruido_suave(rng, n, 0.4, True)
	grave = filtrar(rng.standard_normal(n), lo=50, hi=350, circular=True)
	grave /= np.std(grave)
	# gotas sobre el zinc del portón
	gotas = np.zeros(n)
	for _ in range(int(L * 9)):
		k = int(rng.uniform(0, n))
		m = int(0.04 * SR)
		tt = np.arange(m) / SR
		g = np.sin(2 * np.pi * rng.uniform(1600, 3400) * tt) * np.exp(-tt * 90)
		poner_circular(gotas, k, g, rng.uniform(0.1, 1.0))
	salpicón = (rng.random(n) < 0.004) * rng.standard_normal(n)
	salpicón = filtrar(salpicón, lo=2500, hi=9000, circular=True)
	# truenos lejanos
	truenos = np.zeros(n)
	for c0, dur in ((14.0, 7.0), (41.0, 9.0)):
		m = int(dur * SR)
		tt = np.arange(m) / SR
		env = np.clip(tt / 0.6, 0, 1) * np.exp(-tt / (dur / 4))
		env *= 1 + 0.6 * np.abs(ruido_suave(rng, m, 3))
		ret = np.cumsum(rng.standard_normal(m))
		ret -= ventana_movil(ret, int(0.2 * SR))
		poner_circular(truenos, int(c0 * SR), ret * env)
	truenos = filtrar(truenos, lo=25, hi=220, circular=True)
	truenos /= np.max(np.abs(truenos)) + 1e-9
	zumbido = 0.04 * np.sin(2 * np.pi * _f_loop(100, L) * t) + 0.02 * np.sin(2 * np.pi * _f_loop(50, L) * t)
	x = 0.35 * base + 0.3 * grave + 0.12 * gotas / (np.max(np.abs(gotas)) + 1e-9) * 3 \
		+ 0.25 * salpicón / (np.std(salpicón) + 1e-9) * 0.2 + 0.9 * truenos + zumbido
	return x, True


def radio_cocina():
	"""El motivo por una radio AM vieja: banda angosta, estática, la señal se va y vuelve."""
	c = cancion_radio()
	c.cerrar()
	L = c.t
	n = int(L * SR)
	crudo = sum(p.x for k, p in c.p.items())
	m = len(crudo)
	x = crudo[:n].copy()
	cola = crudo[n:]
	x[: min(n, len(cola))] += cola[: min(n, len(cola))]  # la cola vuelve al principio: loop sin costura
	rng = np.random.default_rng(semilla("radio"))
	t = np.arange(n) / SR
	x = filtrar(x, lo=350, hi=2600, orden=3, circular=True)
	x /= np.std(x)
	señal = 0.55 + 0.45 * ruido_suave(rng, n, 0.25, True)  # sintonía que se pierde
	x = np.tanh(1.8 * x * señal) * señal
	# muestreo a 8 kHz y 6 bits: radio barata
	paso = SR / 8000.0
	idx = (np.floor(np.arange(n) / paso) * paso).astype(int)
	x = np.round(x[idx] * 32) / 32
	x = filtrar(x, lo=300, hi=3000, circular=True)
	est = filtrar(rng.standard_normal(n), lo=800, hi=7000, circular=True)
	est /= np.std(est)
	est *= 0.25 + 0.35 * (1 - señal)
	crujido = (rng.random(n) < 0.0015) * rng.standard_normal(n) * 6
	silbido = 0.06 * np.sin(2 * np.pi * (_f_loop(1180, L) + 0 * t) * t) * (1 - señal)
	zumb = 0.05 * (np.sin(2 * np.pi * _f_loop(50, L) * t) + 0.5 * np.sin(2 * np.pi * _f_loop(150, L) * t))
	y = 0.8 * x + 0.35 * est + crujido * 0.3 + silbido + zumb
	return y, True


# ======================================================================
# Programa
# ======================================================================

NIVELES_BANDA = {"limpia": -6.5, "limpia2": -15, "distor": -10, "bajo": -10, "bat": -9, "lead": -12, "voz": -16}
# Baladas: la segunda guitarra canta la melodía, así que va al frente; el lead
# distorsionado un poco atrás.
NIVELES_JAURIA = dict(NIVELES_BANDA, limpia2=-8, lead=-13.5)
NIVELES_CABLES = {"limpia": -8, "limpia2": -15, "distor": -8, "bajo": -10, "bat": -8, "lead": -16, "voz": -11}
# La guitarra que canta al frente, como en las baladas; la solista justo detrás.
NIVELES_CANALETA = dict(NIVELES_BANDA, limpia=-8.0, limpia2=-8.5, lead=-12.0, voz=-15.0)


def hacer_cancion(fabrica, niveles, **kw):
	c = fabrica()
	x = mezclar(c, niveles, **kw)
	return c, x


TRABAJOS = {
	"patio_de_luz": lambda: hacer_cancion(cancion_patio_de_luz, NIVELES_BANDA),
	"patio_de_luz_final": lambda: hacer_cancion(cancion_patio_final, NIVELES_BANDA),
}
for _n, _datos in BALADAS.items():
	TRABAJOS[_n] = (lambda n=_n, d=_datos: hacer_cancion(lambda: balada(n, **d), NIVELES_JAURIA))
TRABAJOS["cables_1"] = lambda: hacer_cancion(cancion_cables_1, NIVELES_CABLES, drive_distor=7.0)
TRABAJOS["cables_2"] = lambda: hacer_cancion(cancion_cables_2, NIVELES_CABLES, drive_distor=7.0)
for _n, _datos in PICAFLORES.items():
	TRABAJOS[_n] = (lambda n=_n, d=_datos: hacer_cancion(lambda: picaflores(n, **d), NIVELES_PICAFLORES, rev=0.22))
# Los temas nuevos limitan más abajo: así el pico verdadero (entre muestras) queda
# bajo -0,5 dBTP aunque Godot los remuestree.
TECHO_NUEVAS = -3.0
for _n, _datos in PICAFLORES_TECNICOS.items():
	TRABAJOS[_n] = (lambda n=_n, d=_datos: hacer_cancion(lambda: picaflores_tecnico(n, **d), NIVELES_PICAFLORES, rev=0.22, techo=TECHO_NUEVAS))
for _n, _datos in PROGRESIVOS.items():
	TRABAJOS[_n] = (lambda n=_n, d=_datos: hacer_cancion(lambda: progresivo(n, **d), NIVELES_CANALETA, techo=TECHO_NUEVAS))
for _n, _datos in POP_PUNK.items():  # el gancho va con la guitarra solista: más adelante
	TRABAJOS[_n] = (lambda n=_n, d=_datos: hacer_cancion(lambda: pop_punk(n, **d), dict(NIVELES_CABLES, lead=-11), drive_distor=7.0))

AMBIENTES = {
	"radio_cocina": (radio_cocina, -20.0),
	"amb_noche": (amb_noche, -26.0),
	"amb_zumbido": (amb_zumbido, -20.0),
	"amb_sirena_lejana": (amb_sirena, -24.0),
	"lluvia": (lluvia, -16.0),
}


def main():
	pedidos = sys.argv[1:] or list(TRABAJOS) + list(AMBIENTES)
	print("Generando en", SALIDA)
	for nombre_t in pedidos:
		if nombre_t in TRABAJOS:
			c, x = TRABAJOS[nombre_t]()
			escribir_wav(nombre_t, x)
			print("      limitador: %.1f dB (percentil 1)" % masterizar.reduccion)
			print("      " + " | ".join("%d:%02d %s" % (int(t) // 60, int(t) % 60, s) for t, s in c.marcas))
		elif nombre_t in AMBIENTES:
			fab, rms = AMBIENTES[nombre_t]
			x, loop = fab()
			x = x - np.mean(x)
			x = x / rms_activo(x) * 10 ** (rms / 20)
			if loop:
				# limitador suave sin romper el loop
				techo = 10 ** (-1.5 / 20)
				x = np.where(np.abs(x) > 0.7 * techo, np.sign(x) * (0.7 * techo + 0.3 * techo * np.tanh((np.abs(x) - 0.7 * techo) / (0.3 * techo))), x)
			else:
				x = limitar(x, -1.5)
			escribir_wav(nombre_t, x, loop)
		else:
			print("  no conozco:", nombre_t)


if __name__ == "__main__":
	main()
