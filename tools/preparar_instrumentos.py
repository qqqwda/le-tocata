#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Prepara las muestras de instrumentos reales que usa tools/musica.py.

Lee las librerías descargadas (CC0, ver audio/instrumentos/LICENCIAS.md) desde
audio/fuentes_crudas/instrumentos/ y escribe en audio/instrumentos/ una versión
chica: mono, 22050 Hz, FLAC 16 bits, recortada, afinada y normalizada.

- bateria/<pieza>_<capa>_<rr>.flac   (k s hc ha r c a 1 2 3; capa 0 suave .. 2 fuerte)
- guitarra/<midi>_<capa>_<rr>.flac   (DI, capa 0 = mf, 1 = f)
- bajo/<midi>_<capa>_<rr>.flac y bajo/<midi>_st_<rr>.flac (staccato)

Solo lee audio (no ejecuta nada de los paquetes).
Uso:  python tools/preparar_instrumentos.py
"""
import glob
import os

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CRUDO = os.path.join(RAIZ, "audio", "fuentes_crudas", "instrumentos")
SALIDA = os.path.join(RAIZ, "audio", "instrumentos")
SR = 22050

_PC = {"c": 0, "db": 1, "d": 2, "eb": 3, "e": 4, "f": 5, "gb": 6, "g": 7, "ab": 8, "a": 9, "bb": 10, "b": 11}


def leer(ruta):
	x, sr = sf.read(ruta, dtype="float64", always_2d=True)
	return x.mean(axis=1), sr


def a_sr(x, sr):
	if sr == SR:
		return x
	g = np.gcd(int(sr), SR)
	return resample_poly(x, SR // g, int(sr) // g)


def alinear_polaridad(base, otra, max_lag=200):
	"""Invierte `otra` si está en contrafase con `base` (ej.: micrófono de abajo de la caja)."""
	n = min(len(base), len(otra), int(0.1 * SR))
	c = np.correlate(base[:n], otra[:n + max_lag] if len(otra) >= n + max_lag else np.pad(otra[:n], (0, max_lag)), "valid")
	return -otra if c[np.argmax(np.abs(c))] < 0 else otra


def recortar(x, largo, fade=0.05, umbral_db=-60):
	"""Corta la cola bajo `umbral_db` o en `largo` segundos, con fundido."""
	x = x[: int(largo * SR)].copy()
	env = np.abs(x)
	sobre = np.nonzero(env > np.max(env) * 10 ** (umbral_db / 20))[0]
	fin = min(len(x), (sobre[-1] if len(sobre) else len(x)) + int(0.01 * SR))
	x = x[:fin]
	f = min(len(x), int(fade * SR))
	x[-f:] *= np.linspace(1, 0, f) ** 2
	return x


def quitar_silencio_inicial(x, umbral=0.02):
	i = np.argmax(np.abs(x) > umbral * np.max(np.abs(x)))
	return x[max(0, i - int(0.0015 * SR)):]


def escribir(sub, nombre_a, x, pico=0.95):
	os.makedirs(os.path.join(SALIDA, sub), exist_ok=True)
	x = x / (np.max(np.abs(x)) + 1e-12) * pico
	sf.write(os.path.join(SALIDA, sub, nombre_a + ".flac"), x, SR, subtype="PCM_16")


# ----------------------------------------------------------------------
# Batería: Karoryfer "Big Rusty Drums" (mezcla de micrófono cercano + overhead)
# ----------------------------------------------------------------------

BRD = os.path.join(CRUDO, "big_rusty_drums", "Samples")

# pieza -> (carpeta, prefijo, capas (suave, media, fuerte), [(mic, ganancia)], largo s, semitonos)
BATERIA = {
	"k": ("kick_24/kick", "k_vl", (9, 12, 14), [("kick", 1.0), ("oh", 0.45)], 0.8, 0),
	"s": ("snare_14/center", "sn_center_vl", (6, 8, 10), [("top", 1.0), ("btm", 0.45), ("oh", 0.7)], 0.9, 0),
	"a": ("snare_14/sidestick", "sn_ss_vl", (2, 4, 4), [("top", 1.0), ("oh", 0.6)], 0.35, 0),
	"h": ("hihat_14/cl", "ht_cl_vl", (2, 4, 6), [("cl", 1.0), ("oh", 0.5)], 0.3, 0),
	"H": ("hihat_14/open", "ht_open_vl", (3, 5, 6), [("cl", 1.0), ("oh", 0.5)], 0.9, 0),
	"r": ("ride_22/rd", "rd_vl", (3, 6, 9), [("cl", 1.0), ("oh", 0.6)], 2.5, 0),
	"c": ("crash_17/cr", "cr_vl", (3, 5, 5), [("cl", 1.0), ("oh", 0.8)], 3.5, 0),
	"1": ("tom_14/center", "t14_vl", (4, 6, 6), [("cl", 1.0), ("oh", 0.5)], 1.0, 3),
	"2": ("tom_22/center", "t22_vl", (5, 7, 7), [("cl", 1.0), ("oh", 0.5)], 1.1, 1),
	"3": ("tom_18/center", "t18_vl", (5, 8, 8), [("cl", 1.0), ("oh", 0.5)], 1.2, 0),
}


# Windows no distingue mayúsculas: el hi-hat cerrado (h) y el abierto (H) van con otro nombre
ARCHIVO_BAT = {"h": "hc", "H": "ha"}


def cambiar_tono(x, semis):
	if not semis:
		return x
	r = 2 ** (semis / 12.0)
	pos = np.arange(0, len(x) - 1, r)
	return np.interp(pos, np.arange(len(x)), x)


def preparar_bateria():
	total = 0
	for pieza, (carpeta, pref, capas, mics, largo, semis) in BATERIA.items():
		for ci, vl in enumerate(capas):
			base_dir = os.path.join(BRD, *carpeta.split("/"))
			rrs = sorted(glob.glob(os.path.join(base_dir, mics[0][0], "%s%d_rr*.flac" % (pref, vl))))
			for ri, ruta in enumerate(rrs[:4]):
				archivo = os.path.basename(ruta)
				suma = None
				for mic, g in mics:
					p = os.path.join(base_dir, mic, archivo)
					if not os.path.exists(p):
						continue
					x, sr = leer(p)
					x = a_sr(x, sr)
					if suma is None:
						suma = g * x
					else:
						n = min(len(suma), len(x))
						suma = suma[:n] + g * alinear_polaridad(suma, x)[:n]
				x = quitar_silencio_inicial(suma)
				x = cambiar_tono(x, semis)
				x = recortar(x, largo, fade=min(0.3, largo * 0.3))
				escribir("bateria", "%s_%d_%d" % (ARCHIVO_BAT.get(pieza, pieza), ci, ri), x)
				total += 1
	print("  batería: %d muestras" % total)


# ----------------------------------------------------------------------
# Notas afinadas (guitarra y bajo, Karoryfer Emilyguitar y Growlybass)
# ----------------------------------------------------------------------

def midi_de(nombre_n):
	i = 2 if len(nombre_n) > 1 and nombre_n[1] == "b" else 1
	return _PC[nombre_n[:i]] + 12 * (int(nombre_n[i:]) + 1)


def f0_medida(x, sr, f_nom):
	"""Afina por autocorrelación cerca del período nominal (±8 %)."""
	a = x[int(0.6 * sr): int(1.6 * sr)]  # parte estable (el ataque fuerte sube de tono)
	a = a - a.mean()
	per = sr / f_nom
	lags = np.arange(int(per * 0.92), int(per * 1.08) + 2)
	c = np.array([np.dot(a[:-L], a[L:]) / (len(a) - L) for L in lags])
	k = int(np.argmax(c))
	if 0 < k < len(c) - 1:
		den = c[k - 1] - 2 * c[k] + c[k + 1]
		d = 0.5 * (c[k - 1] - c[k + 1]) / den if den != 0 else 0.0
	else:
		d = 0.0
	return sr / (lags[k] + d)


def preparar_notas(sub, carpeta, patron, capas, desplazar_oct, largo, rr_max, extra_st=None):
	total = 0
	desvios = []
	for ruta in sorted(glob.glob(os.path.join(carpeta, patron))):
		partes = os.path.basename(ruta)[:-4].split("_")  # e2_f_rr1
		nota, capa, rr = partes[0], partes[1], int(partes[-1][2:]) - 1
		if capa not in capas or rr >= rr_max:
			continue
		m = midi_de(nota) + 12 * desplazar_oct
		x, sr = leer(ruta)
		f_nom = 440.0 * 2 ** ((m - 69) / 12.0)
		cents = 1200 * np.log2(f0_medida(x, sr, f_nom) / f_nom)
		desvios.append(cents)
		x = cambiar_tono(x, -cents / 100.0) if abs(cents) > 3 else x
		x = a_sr(x, sr)
		x = quitar_silencio_inicial(x, 0.01)
		x = recortar(x, largo, fade=0.25, umbral_db=-55)
		# las capas conservan su diferencia de volumen (mf un poco más bajo que f)
		escribir(sub, "%d_%d_%d" % (m, capas.index(capa), rr), x, pico=0.95 if capas.index(capa) == len(capas) - 1 else 0.75)
		total += 1
	if extra_st:
		for ruta in sorted(glob.glob(os.path.join(carpeta, "..", "staccato", "*_staccato_rr*.wav"))):
			partes = os.path.basename(ruta)[:-4].split("_")
			m = midi_de(partes[0]) + 12 * desplazar_oct
			rr = int(partes[-1][2:]) - 1
			if rr >= 3:
				continue
			x, sr = leer(ruta)
			x = quitar_silencio_inicial(a_sr(x, sr), 0.01)
			escribir(sub, "%d_st_%d" % (m, rr), recortar(x, 0.6, fade=0.06))
			total += 1
	d = np.array(desvios)
	print("  %s: %d muestras, afinación medida %+.1f .. %+.1f cents (corregida)" % (sub, total, d.min(), d.max()))


def main():
	if not os.path.isdir(CRUDO):
		raise SystemExit("Faltan las librerías en " + CRUDO)
	print("Preparando instrumentos en", SALIDA)
	preparar_bateria()
	preparar_notas("guitarra", os.path.join(CRUDO, "emilyguitar", "Emilyguitar", "notes"), "*_rr*.wav",
				   ["mf", "f"], 0, 4.3, 3)
	# Growlybass nombra las notas una octava arriba (su "e2" es el Mi grave, E1)
	preparar_notas("bajo", os.path.join(CRUDO, "growlybass", "Growlybass", "sustain"), "*_rr*.wav",
				   ["f", "ff"], -1, 5.0, 2, extra_st=True)
	open(os.path.join(SALIDA, ".gdignore"), "w").close()  # Godot no importa estas muestras


if __name__ == "__main__":
	main()
