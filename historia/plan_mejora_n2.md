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

- [ ] **A1. Alcance de interactuables.** Herramienta `tools/alcance_n2.gd`: para cada interactuable y cargable de
  cada fase de la Noche 2, buscar (BFS con la cápsula del jugador, como `recorrido_casa.gd`) un punto alcanzable desde
  donde el rayo de interacción del jugador lo toque sin que un muro lo tape. Imprime `ALCANCE OK` o la lista de los que
  no se pueden usar. Ojo: la casa cambió (escalera nueva, piezas de arriba movidas): revisar `PIZARRA`, `INICIO_N2`,
  `COSAS_CASA` (compu, guitarra, cuaderno), teléfono, refri, tablero, charcos, trapero, cajas y su destino.
- [ ] **A2. La tarima del living (18 cm).** Que el jugador pueda subir y bajar con el `CharacterBody3D` real, y que
  la banda no quede flotando ni hundida.
- [ ] **A3. Todas las ramas.** Ampliar `prueba_noche2.gd` con `rama=` para correr combinaciones heredadas:
  sin cuaderno, alargador viejo, `rata_trato` 0/1/2, `tomadas` 0 y 4, `cata_foto` sí/no, y las 3 opciones de la
  confesión y de la pizarra. Todas deben llegar al cartel final sin error.
- [ ] **A4. Guardar y cargar.** Guardar en `n2_tarde` y `n2_noche`, volver al menú, cargar desde el slot y comprobar
  que se reconstruye bien (cajas movidas, Picaflores, alargador, chelas en el refri). Extender `prueba_menu.gd`.
- [ ] **A5. Perder en la Noche 2.** Los 3 reclamos o el cable mojado: que `_perder` muestre algo coherente y
  permita reintentar desde el último guardado de la Noche 2 (no de la Noche 1).

## B. Se ve bien

- [ ] **B1. Parpadeo en el living de la Noche 2.** `tools/parpadeo.gd` no carga la Noche 2: agregarle `noche=2`
  con rutas por el living (ampolletas de color, velas, linterna, charcos). Todas `OK`.
- [ ] **B2. Alerta vieja `giro_patio` (0,044).** Ya estaba antes de la Noche 2. Encontrar qué parpadea
  (`giro_patio_diferencia.png`) y arreglarlo sin romper las reglas anti-parpadeo.
- [ ] **B3. El recuerdo desde la botillería es casi negro** (brillo medio ~11/255). Que se lean la casa, el patio
  iluminado y el cable del poste, sin perder el blanco y negro.
- [ ] **B4. Revisión con `tools/captura_casa.gd noche=2`** en cada fase (tarde, tocata llena, apagón con velas):
  nadie metido en muros ni muebles (`ENCERRADA`), la gente de la cocina mirando algo con sentido.
- [ ] **B5. El carrito del sopaipillero** desaparece de golpe a ~35 m; que doble la esquina o se desvanezca.
- [ ] **B6. Texturas que faltan** (`estampado_jauria`, `tela_escocesa`, `estampado_*`): vienen de cambios del usuario
  sin commit en `texturas_personas.py`. **No tocar**: queda para el usuario.

## C. Se siente bien (ritmo y sonido)

- [ ] **C1. Duración por fase.** Medir cuánto dura cada fase jugando a velocidad normal (sin `rapido`) y anotar.
  Objetivo: ~1 hora total, como la Noche 1. Ajustar tiempos (`T_APAGON`, llegadas, entretiempo) si algo se alarga o
  se atropella.
- [ ] **C2. Sonido dentro de la casa.** `tools/medir_voces.gd` en el living, la cocina y el pasillo con la banda
  tocando: la voz 6–11 dB sobre la música; la lluvia más apagada adentro que afuera.
- [ ] **C3. Rendimiento.** Con 18 personas en la casa y las luces del living: `tools/rendimiento.gd` adaptado a la
  Noche 2. Meta: no peor que el patio de la Noche 1 (~3,7 ms en una RTX 3060 Ti).

## D. Detalles de texto

- [ ] **D1.** El aviso de las chelas dice "Al cooler" pero en la Noche 2 van al refri.
- [ ] **D2.** Revisar que ningún texto de la Noche 2 hable del patio como lugar de la tocata, de Toño, de la Jauría
  tocando, etc. (restos de la Noche 1).
- [ ] **D3.** Actualizar `CLAUDE.md` con las herramientas nuevas (`captura_casa`, `dialogos_calle`,
  `captura_lluvia_casa`, y las que salgan de este plan).

## E. Decisiones del usuario (no hacer sin que él responda)

- [ ] **E1. DECIDIDO (usuario): se guarda para la Noche 4.** Sacar de la once de la Noche 2 la línea donde la abuela
  admite que esa noche de 2001 no dormía y miraba desde la cocina; que esquive el tema (sin mentir). Anotar en
  `historia/noche2.md` y en la sección de la Noche 4 de `historia/arco.md` que esa revelación quedó para allá.
- [ ] **E2. DECIDIDO (usuario): todavía no.** No llamar a ElevenLabs. Sí dejar etiquetas en `dialogue_adaptation/`
  para toda línea nueva o cambiada, y proponer (sin agregar) una voz para el Tomi.
- [ ] **E3.** Qué pasa al terminar la Noche 2: hoy vuelve al menú con "CONTINUARÁ". ¿Preparar el paso a la Noche 3
  (`_datos_siguiente_noche` de la Noche 2)?
