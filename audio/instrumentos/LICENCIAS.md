# Licencias de las muestras de instrumentos

Todas las muestras de esta carpeta vienen de librerías de **Karoryfer Samples**
publicadas bajo **CC0 1.0 Universal** (dominio público). La licencia se verificó
en el archivo `LICENSE` de cada repositorio (CC0 1.0) y en el catálogo de SFZ
Instruments. No se requiere atribución; la dejamos igual por orden.

| Carpeta | Instrumento | Fuente | Autor | Licencia |
|---|---|---|---|---|
| `bateria/` | Big Rusty Drums v1.100 (batería polaca de los 80) | https://github.com/sfzinstruments/karoryfer.big-rusty-drums (release `Big_Rusty_Drums_1100.zip`) · página: https://shop.karoryfer.com/pages/free-big-rusty-drums | Karoryfer Samples (D. Smolken y equipo) | CC0 1.0 |
| `guitarra/` | Emilyguitar v1.001 (Epiphone Emily the Strange, tipo SG, grabada directa, cuerdas flatwound) | https://github.com/sfzinstruments/karoryfer.emilyguitar (release `Karoryfer.Emilyguitar.v1.001.zip`) · página: https://shop.karoryfer.com/pages/free-emilyguitar | Karoryfer Lecolds, D. Smolken (2014) | CC0 1.0 |
| `bajo/` | Growlybass v1.002 (Squier Jazz Bass, grabado directo, cuerdas roundwound) | https://github.com/sfzinstruments/karoryfer.growlybass (release `Karoryfer.Growlybass.v1.002.zip`) · página: https://shop.karoryfer.com/pages/free-growlybass | Karoryfer Lecolds (2014) | CC0 1.0 |

## Archivos y procesamiento

Los genera `tools/preparar_instrumentos.py` desde `audio/fuentes_crudas/instrumentos/`
(no está en git). Todo queda en mono, 22050 Hz, FLAC 16 bits, normalizado al pico.

- `bateria/<pieza>_<capa>_<rr>.flac`: `k` bombo 24", `s` caja 14" (centro),
  `a` aro (sidestick), `hc` hi-hat cerrado, `ha` hi-hat abierto, `r` ride 22",
  `c` crash 17", `1` tom 14" (subido 3 semitonos), `2` tom 22" (subido 1 semitono)
  y `3` tom 18". Capas 0/1/2 = suave/media/fuerte, tomadas de las capas de
  velocidad originales (por ejemplo, bombo vl9/vl12/vl14), y hasta 4 round robins.
  Cada golpe es la suma del micrófono cercano con el overhead (la caja suma
  arriba, abajo y overhead, con la polaridad alineada). Se quitó el silencio
  inicial y se recortó la cola con un fundido (de 0,3 s en el hi-hat cerrado
  a 3,5 s en el crash).
- `guitarra/<midi>_<capa>_<rr>.flac`: notas DI cada tercera menor, de Db2 (37)
  a D6 (86). Capa 0 = mf y capa 1 = f, con 3 round robins. Se afinaron a ±3 cents
  midiendo la parte estable de la nota y se recortaron a 4,3 s.
- `bajo/<midi>_<capa>_<rr>.flac` y `bajo/<midi>_st_<rr>.flac`: notas DI
  sostenidas (capas f/ff, 2 round robins) y en staccato (3 round robins), de
  Db1 (25) a Eb4 (63). Ojo: Growlybass nombra las notas una octava más arriba
  (su "e2" es el Mi grave, E1). Se afinaron como la guitarra y se recortaron a 5 s.

El ampli y el parlante de las guitarras son un EQ hecho a mano en `tools/musica.py`
(`ampli`, `gabinete`), porque no encontramos ninguna respuesta al impulso de gabinete
con licencia CC0. Las voces siguen siendo sintéticas.
