#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Mide las canciones de audio/canciones/: duración, pico, RMS, sonoridad
integrada (LUFS, con el filtro ebur128 de ffmpeg) y pico verdadero, y la energía
de cada sección para ver que la estructura se oiga (el coro más fuerte que la
estrofa, el puente abajo, el final arriba).

Las secciones salen de las marcas de tools/musica.py: arma la canción de nuevo
(sin escribir nada) para leerlas, así que tarda lo mismo que renderizarla.
Con --rapido solo mide el WAV, sin secciones.

Uso:  python tools/medir_canciones.py canaleta_1 picaflores_4 ...
      python tools/medir_canciones.py --rapido jauria_1 cables_1
"""
import os
import re
import subprocess
import sys

import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import musica  # noqa: E402

PICO_MAX = -0.5  # dBFS
LUFS_OBJETIVO = -14.0
LUFS_TOLERANCIA = 2.0


def lufs(ruta):
	"""(LUFS integrados, pico verdadero dBTP) según ffmpeg, o (None, None) sin ffmpeg."""
	try:
		r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", ruta, "-af", "ebur128=peak=true",
							"-f", "null", "-"], capture_output=True, text=True, encoding="utf-8", errors="replace")
	except FileNotFoundError:
		return None, None
	resumen = r.stderr[r.stderr.rfind("Summary:"):]
	i = re.search(r"I:\s+(-?[\d.]+) LUFS", resumen)
	p = re.search(r"Peak:\s+(-?[\d.]+|-inf) dBFS", resumen)
	return (float(i.group(1)) if i else None), (float(p.group(1)) if p and p.group(1) != "-inf" else None)


def db(x):
	return 20 * np.log10(max(float(x), 1e-12))


def medir(nombre_c, rapido=False):
	ruta = os.path.join(musica.SALIDA, nombre_c + ".wav")
	x, sr = sf.read(ruta, dtype="float64")
	dur = len(x) / sr
	pico = db(np.max(np.abs(x)))
	rms = db(musica.rms_activo(x))
	integ, tp = lufs(ruta)
	avisos = []
	if pico >= PICO_MAX or (tp is not None and tp >= PICO_MAX):
		avisos.append("SATURA")
	if integ is not None and abs(integ - LUFS_OBJETIVO) > LUFS_TOLERANCIA:
		avisos.append("NIVEL")
	print("%-16s %5.1f s (%d:%02d)  pico %5.1f dBFS  pico verdadero %s  rms %5.1f dBFS  %s  %s" % (
		nombre_c, dur, int(dur) // 60, int(dur) % 60, pico, "%5.1f dBTP" % tp if tp is not None else "  ?  ",
		rms, "%5.1f LUFS" % integ if integ is not None else "LUFS ?", " ".join(avisos) or "ok"))
	if rapido or nombre_c not in musica.TRABAJOS:
		return
	cancion, _x = musica.TRABAJOS[nombre_c]()
	marcas = cancion.marcas + [(dur, "fin")]
	ref = musica.rms_activo(x)
	for (t0, s), (t1, _s) in zip(marcas, marcas[1:]):
		tramo = x[int(t0 * sr):int(t1 * sr)]
		if len(tramo) < sr // 4:
			continue
		e = db(np.sqrt(np.mean(tramo ** 2))) - db(ref)
		barra = "#" * max(0, int(round((e + 24) / 1.0)))
		print("    %d:%02d  %-48s %+5.1f dB  %s" % (int(t0) // 60, int(t0) % 60, s[:48], e, barra))


def main():
	args = sys.argv[1:]
	rapido = "--rapido" in args
	nombres = [a for a in args if not a.startswith("--")]
	for n in nombres:
		medir(n, rapido)


if __name__ == "__main__":
	main()
