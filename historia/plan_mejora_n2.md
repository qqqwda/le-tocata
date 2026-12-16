# Plan de mejora: Noche 2 ("La resaca")

Lista de trabajo para dejar la Noche 2 pulida. Cada tarea tiene **criterio de listo** y **cómo se verifica**.
Orden = prioridad. Al terminar una tarea: marcarla `[x]`, anotar el commit y lo que quedó pendiente.

Reglas para quien trabaje acá (persona o agente): leer `CLAUDE.md`, `historia/arco.md` y `historia/noche2.md`;
archivos en CRLF; commit por tarea solo si todas las verificaciones de abajo pasan; nunca romper la Noche 1.

**Verificación base (después de cada tarea):**
- `tools/prueba.gd` → `PRUEBA OK` (Noche 1 intacta)
- `tools/prueba_noche2.gd -- salida=capturas/prueba_n2` → `PRUEBA N2 OK`, y mirar los PNG
- `godot --headless --path . -s res://tools/atajo_noche2.gd --quit-after 600` → 0 `SCRIPT ERROR`

---

## A. Que todo funcione jugando de verdad (lo más importante)

La prueba automática llama funciones directo; no comprueba que el jugador *alcance* las cosas.

- [x] **A1. Alcance de interactuables.** Herramienta `tools/alcance_n2.gd`: para cada interactuable y cargable de
  cada fase de la Noche 2, buscar (BFS con la cápsula del jugador, como `recorrido_casa.gd`) un punto alcanzable desde
  donde el rayo de interacción del jugador lo toque sin que un muro lo tape. Imprime `ALCANCE OK` o la lista de los que
  no se pueden usar. Ojo: la casa cambió (escalera nueva, piezas de arriba movidas): revisar `PIZARRA`, `INICIO_N2`,
  `COSAS_CASA` (compu, guitarra, cuaderno), teléfono, refri, tablero, charcos, trapero, cajas y su destino.
  *Hecho en ae26cfd.* `ALCANCE OK`. Arreglado: el Kevin de la tarde y sus muletas estaban dentro de un muro. Pendiente: solo recorre la rama con alargador nuevo y cuaderno; las muletas quedan apoyadas en el muro toda la noche cuando el Kevin se va.
- [x] **A2. La tarima del living (18 cm).** Que el jugador pueda subir y bajar con el `CharacterBody3D` real, y que
  la banda no quede flotando ni hundida.
  *Hecho en 8016d72.* Tabla inclinada en el costado oriente (`tools/tarima_n2.gd` → `TARIMA OK`); la banda sube y baja por el borde de adelante. Pendiente menor: al subir, el baterista cruza el hi-hat ~1 s.
- [x] **A3. Todas las ramas.** Ampliar `prueba_noche2.gd` con `rama=` para correr combinaciones heredadas:
  sin cuaderno, alargador viejo, `rata_trato` 0/1/2, `tomadas` 0 y 4, `cata_foto` sí/no, y las 3 opciones de la
  confesión y de la pizarra. Todas deben llegar al cartel final sin error.
  *Hecho en 8b43c39.* `sh tools/ramas_n2.sh` → `RAMAS N2 OK`. Arreglados: la caja del Pato se escondía siempre, "buscar otro" alargador no llevaba a nada, la plata quedaba negativa con Don Lucho, y la 3a respuesta de la confesión ahora es `lucho_cable`.
- [x] **A4. Guardar y cargar.** Guardar en `n2_tarde` y `n2_noche`, volver al menú, cargar desde el slot y comprobar
  que se reconstruye bien (cajas movidas, Picaflores, alargador, chelas en el refri). Extender `prueba_menu.gd`.
  *Hecho en 687f1f2.* En una herramienta aparte, `tools/prueba_guardado_n2.gd` → `GUARDADO N2 OK` (usa el slot 3 como `prueba_menu.gd`: no correrlas a la vez).
- [x] **A5. Perder en la Noche 2.** Los 3 reclamos o el cable mojado: que `_perder` muestre algo coherente y
  permita reintentar desde el último guardado de la Noche 2 (no de la Noche 1).
  *Hecho en 687f1f2* (los 3 reclamos: cartel coherente y reintento desde `n2_tarde`/`n2_noche`). **Pendiente para el usuario:** ¿el cable mojado debe hacer perder? Hoy solo salta el automático.

## B. Se ve bien

- [x] **B1. Parpadeo en el living de la Noche 2.** `tools/parpadeo.gd` no carga la Noche 2: agregarle `noche=2`
  con rutas por el living (ampolletas de color, velas, linterna, charcos). Todas `OK`.
  *Hecho en 20dd30c.* `parpadeo.gd -- noche=2`: 7 vistas OK (living, charcos, pasillo, apagón con velas y linterna).
- [x] **B2. Alerta vieja `giro_patio` (0,044).** Ya estaba antes de la Noche 2. Encontrar qué parpadea
  (`giro_patio_diferencia.png`) y arreglarlo sin romper las reglas anti-parpadeo.
  *Hecho en 20dd30c.* Era la herramienta: medía el giro de la cámara. Ahora reproyecta con profundidad y congela el mundo; `trampa` comprueba que sigue pillando z-fighting. No hubo que tocar luces ni shaders.
- [x] **B3. El recuerdo desde la botillería es casi negro** (brillo medio ~11/255). Que se lean la casa, el patio
  iluminado y el cable del poste, sin perder el blanco y negro.
  *Hecho en 38c4e7d.* Blanco y negro neutro, contraste 1,0, luna fría sin sombra y el cable más visible: brillo medio de ~11 a ~36 (`tools/captura_recuerdo_n2.gd`).
- [x] **B4. Revisión con `tools/captura_casa.gd noche=2`** en cada fase (tarde, tocata llena, apagón con velas):
  nadie metido en muros ni muebles (`ENCERRADA`), la gente de la cocina mirando algo con sentido.
  *Hecho en 3dce1a5.* `CASA GENTE OK` en las tres fases. La Jauría tiene sus lugares en la cocina y la gente mira la banda, el corro o la mesa (`mudanza.mirar_desde()`).
- [x] **B5. El carrito del sopaipillero** desaparece de golpe a ~35 m; que doble la esquina o se desvanezca.
  *Hecho en 38e99b9.* Dobla la esquina por la transversal y desaparece tapado; si Nico está cerca, sigue caminando (`tools/captura_sopaipillero.gd`).
- [ ] **B6. Texturas que faltan** (`estampado_jauria`, `tela_escocesa`, `estampado_*`): vienen de cambios del usuario
  sin commit en `texturas_personas.py`. **No tocar**: queda para el usuario.
  *Sigue pendiente (del usuario).*

## C. Se siente bien (ritmo y sonido)

- [x] **C1. Duración por fase.** Medir cuánto dura cada fase jugando a velocidad normal (sin `rapido`) y anotar.
  Objetivo: ~1 hora total, como la Noche 1. Ajustar tiempos (`T_APAGON`, llegadas, entretiempo) si algo se alarga o
  se atropella.
  *Parcial, fb9f69b.* `tools/duracion_n2.gd`: ~32 min con un jugador simulado (tarde 8, set 1 9, entretiempo 3:30, fiesta y apagón 6). Se alargaron el entretiempo (210 s) y el apagón (`T_APAGON` 300). **Pendiente:** para llegar a ~1 h falta contenido (la tarde y el set 1 después de los 265 s), no más esperas.
- [x] **C2. Sonido dentro de la casa.** `tools/medir_voces.gd` en el living, la cocina y el pasillo con la banda
  tocando: la voz 6–11 dB sobre la música; la lluvia más apagada adentro que afuera.
  *Hecho en 6480dff.* `tools/medir_voces_n2.gd` → `VOCES N2 OK` (voz +8 a +10 dB adentro); la música baja según la pieza y la lluvia pasa por un pasabajos adentro. Al integrar, la cocina daba +11,6 a +12 dB (también en la rama sola): ahora tiene su propio tope (+1,5) y queda en +10,2 a +10,5.
- [x] **C3. Rendimiento.** Con 18 personas en la casa y las luces del living: `tools/rendimiento.gd` adaptado a la
  Noche 2. Meta: no peor que el patio de la Noche 1 (~3,7 ms en una RTX 3060 Ti).
  *Hecho en 75fb28b* (comparativo). `rendimiento.gd -- noche=1|noche=2`: la Noche 2 no rinde peor que la 1. **Pendiente:** medir con la máquina libre (había otros Godot) e investigar los ~7 ms de física por cuadro con el director, en las dos noches.

## D. Detalles de texto

- [x] **D1.** El aviso de las chelas dice "Al cooler" pero en la Noche 2 van al refri.
  *Hecho en 6f5bb89* (`juego._nombre_cooler()`; además los sonidos del cooler ahora salen del refri).
- [x] **D2.** Revisar que ningún texto de la Noche 2 hable del patio como lugar de la tocata, de Toño, de la Jauría
  tocando, etc. (restos de la Noche 1).
  *Hecho en 6f5bb89* (el pedido vencido, la borrachera en el living y el "¿no estabai trabajando?").
- [x] **D3.** Actualizar `CLAUDE.md` con las herramientas nuevas (`captura_casa`, `dialogos_calle`,
  `captura_lluvia_casa`, y las que salgan de este plan).
  *Hecho en el commit de integración* (sección "Herramientas de la Noche 2" de `CLAUDE.md`).

## E. Decisiones del usuario (no hacer sin que él responda)

- [x] **E1. DECIDIDO (usuario): se guarda para la Noche 4.** Sacar de la once de la Noche 2 la línea donde la abuela
  admite que esa noche de 2001 no dormía y miraba desde la cocina; que esquive el tema (sin mentir). Anotar en
  `historia/noche2.md` y en la sección de la Noche 4 de `historia/arco.md` que esa revelación quedó para allá.
  *Hecho en 9451cac.* Anotado en `historia/noche2.md` y `historia/arco.md`. Detalle: después de "Nada. Cosas de vieja", el "Ya. Basta de eso." se podría pulir.
- [ ] **E2. DECIDIDO (usuario): todavía no.** No llamar a ElevenLabs. Sí dejar etiquetas en `dialogue_adaptation/`
  para toda línea nueva o cambiada, y proponer (sin agregar) una voz para el Tomi.
  *Parcial:* las 7 líneas de 9451cac/6f5bb89 tienen etiquetas. **Faltan:** las líneas nuevas de 8b43c39/687f1f2 (caja de cables, el fiado de Don Lucho, cartel y subtítulo de perder) y la propuesta de voz para el Tomi.
- [ ] **E3.** Qué pasa al terminar la Noche 2: hoy vuelve al menú con "CONTINUARÁ". ¿Preparar el paso a la Noche 3
  (`_datos_siguiente_noche` de la Noche 2)?

## Pendiente después de la integración (16-12-2026)

- Decidir: el cable mojado como derrota (A5); E3 (paso a la Noche 3).
- Don Lucho fía las chelas si no alcanza la plata, pero la deuda no se cobra nunca.
- Durante la tocata del living, las señales de ruido de la vecina (luz y ventana) son las del patio de la Noche 1.
- El menú dice "Noche 1" aunque se continúe una partida de la Noche 2.
- Contenido para alargar la noche (C1) y rendimiento con la máquina libre (C3).
- Los `.uid` de las herramientas nuevas no van en git (como los demás de `tools/`).
