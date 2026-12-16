# Noche 2 — "La resaca"

Sábado siguiente a la Noche 1. Anunciaron lluvia y llueve. Es la primera tocata con lluvia desde
el 14 de julio de 2001. La casa está a medio embalar: la abuela ya empezó la mudanza.

Pieza del misterio de esta noche: **Don Lucho hizo la instalación del patio** el 2000, a lo
maestro chasquilla, sin tierra y con el fusible puenteado con un alambre "pa que no saltara".
Por eso la abuela le dice "el Lucho" al calefón (él lo instaló). Ver `historia/arco.md`.

## Qué hereda de la Noche 1

| Flag (Noche 1) | En la Noche 2 |
|---|---|
| `vecina_amiga` | La Carmen devuelve la fuente del kuchen y cuenta que vio a un cabro flaco con guitarra junto al parrón a las 3 de la mañana. Si está enojada, pasó a dejar una carta de la junta de vecinos. Menos o más tolerancia al ruido, como en la Noche 1. |
| `alargador_nuevo` | Con el nuevo: el naranjo, que Nico iba a botar, aparece enrollado en la caja de cables, como lo enrollaba el Pato. Con el viejo: tiene la punta quemada, aunque esa noche no se cortó. |
| `cuaderno` | Con el cuaderno: debajo de "Que no se apague el patio" hay una línea nueva con la letra del Pato. Sin él: la caja del Pato ya no está en la bodega ("la abuela la llevó a la casa nueva"). |
| `tomadas` (borrachera) | 3 o más: Nico despierta con resaca (mareo al principio) y la abuela le da agüita de boldo. |
| `rata` | Cómo terminó con el Rata (le cobró / lo dejó quedarse / lo echó). Solo se menciona: el Rata vuelve en la Noche 3. |
| `cata_foto` | Si se dejó fotografiar, el fotolog muestra esa misma foto (se guarda en `user://`). Si no, la Cata subió otra, sacada de lejos. |

## Fases (mismo enum `Fase` de juego.gd)

1. **INTRO (despertar)**: Nico despierta en el colchón del Pato (segundo piso), a mediodía. Cartel
   "NOCHE 2 · sábado". La abuela lo llama desde abajo.
2. **TARDE**, por etapas (como la Noche 1):
   - 0. Limpiar el patio de la noche anterior (latas y colillas: la misma basura de la Noche 1) y
     botar la bolsa al tarro.
   - 1. La mudanza: correr las cajas del living a la pieza del fondo (5 cajas, se cargan) para
     dejar espacio. Al terminar, el escenario de cajas queda armado en el rincón del sofá.
   - 2. El fotolog: suena el teléfono de disco, es la Cata ("¿viste el flog?"). Nico sube al
     computador de su pieza y abre la pantalla del fotolog.
   - 3. Las chelas donde Don Lucho, que está raro y pregunta por el alargador. En la vereda,
     el Kevin con muletas y parche cobra su "indemnización".
3. **BANDA**: llegan Los Picaflores (la Fabi en guitarra y el Tomi en batería) a pie, con
   paraguas y la batería en un carro de feria. Empieza a llover. Hay que entrar los equipos al
   living (bombo, ampli, estuche).
4. **PRUEBA**: subir el automático (cocina) y tirar el alargador desde la cocina hasta el
   escenario del living. Al entrar, los Picaflores dejan el primer charco junto al cable:
   tutorial del trapero (está en el lavadero de la cocina). Prueba de sonido.
5. **CENA**: once con la abuela entre cajas. Empieza "La última vez que llovió así con gente en la casa..." y no
   termina: cambia de tema (las sopaipillas, el azúcar) y se queda mirando la ventana de la cocina. No
   miente, pero no cuenta nada: que esa noche de 2001 no dormía y miraba desde la cocina queda para la
   Noche 4 (`arco.md`). Se va a dormir a su pieza (al lado del living:
   "ya, a mí no me despierta ni un terremoto").
6. **TOCATA** (Los Picaflores): la gente entra por el portón, cruza el patio bajo la lluvia y
   entra a la casa por la cocina. Llenan el living, después la cocina y el pasillo.
   - **Charcos**: cada persona que entra mojada puede dejar un charco en la entrada de la cocina o
     en el camino del alargador. Un charco que toca el alargador y no se seca a tiempo hace saltar
     el automático. Nico lo seca con el trapero (se toma como cualquier cargable).
   - Cobro, chelas y ruido como en la Noche 1 (el ruido sube más lento: muros y lluvia).
   - La Cata llega a contar lo del fotolog. La Jauría mira: el Feña le habla a Nico de grabar un
     demo en el patio antes que se venda (semilla de la Noche 4).
   - **Vuelven la Fran y el Bastián** (`escenas_n2.gd`), según cómo terminó su pelea del pasillo
     en la Noche 1 (`pareja`; sin dato, como si se hubieran separado):
     - Nico los calmó: llegan juntos, con el mismo nick en el Messenger. "Me alegro" (pagan una
       chela), "¿Y el flog de la Cata?" (se enojan un rato, en broma) o "a bailar".
     - Le dio la razón a la Fran: ella llega con el Cristóbal (contabilidad, paraguas de repuesto) y
       el Bastián después, solo. A él: "hay más peces en el mar", "anda a hablarle" (salen a
       conversar bajo el alero con el paraguas del Cristóbal) o pasarle la chela que Nico lleva.
     - Les pasó una chela: el Bastián llega solo y curao. "Toma agua", "siéntate en la escalera" (se
       queda al pie de la escalera del living) o "te pido un taxi" ($2.000, si alcanza).
     - Lo que respondió Nico queda en `pareja_n2`.
7. **ENTRETIEMPO**: los Picaflores terminan. El Feña pone un cassette de la Jauría en la radio del
   Tata (suena solo en el entretiempo). Llega la Vale (la carta del Pato: semilla de la Noche 4).
   - **Llega Canaleta Rota** (`historia/banda_nueva.md`): el auto del papá del Pelusa se queda pegado
     en un charco del pasaje, frente a la botillería (desde ahí no pasan más autos esa noche). Nico
     sale a empujar ("Empujar el auto") y el Kevin sale del living a ayudar con sus muletas ("pero
     empujo igual"); si está esperando en la fila, no pierde su puesto. Sacan el auto del charco y
     Nico entra el ampli de la Ro (queda arriba del sofá envuelto, bajo la escalera) y el bombo del
     Pelusa con el tarro de pintura; el Joaco no suelta el estuche. Si Nico no va, empujan ellos y
     al rato entran sus cosas solos.
   - Arman: la Coni pregunta dónde está el automático antes de enchufar; el Tomi le presta la
     batería al Pelusa.
8. **TOCATA2 (Canaleta Rota)**: el set para cantar, en el living (`canaleta_living`: "Siete
   cuadras", "Paraguas dado vuelta" y "Velas"). El Pelusa en la batería y el Joaco arriba de la
   tarima; la Ro y la Coni en el suelo, frente al público. La Fabi le cuenta el 7/4 al Joaco.
   - **Stage dive desde la escalera** (`escenas_n2.gd`, una vez): en "Paraguas dado vuelta" (0:35)
     un cabro del público sube cinco peldaños de la escalera del living y se tira en cámara lenta
     (la banda se arrastra un poco, Nico lo sigue con la mirada si está en el living). Con gente
     debajo lo atajan y lo pasean en andas; si no, cae de guata en las cajas de la mudanza ("ROPA
     ABUELA": huele a naftalina). Si el Bastián quedó curao al pie de la escalera, se tira él
     ("¡¡ESTO ES POR TIIIII!!").
   - En el **coro final de "Velas"** (3:00) se corta la luz **en toda la cuadra**, como en 2001:
     faroles, ventanas, todo. La música se corta y el living termina el tema **a capela**: la Ro sin
     micrófono, el público cantando, encendedores y velas. Don Lucho llega a la puerta con más velas.
   - Nico abre el tablero con una linterna: el fusible está **puenteado con un alambre**.
     Don Lucho lo ve y se pone pálido.
9. **RECUERDO 2** (2001, blanco y negro, lluvia): desde la reja de la botillería. Don Lucho
   cierra; toda la cuadra está a oscuras menos el patio de la abuela, que brilla detrás de la
   casa. Un cable va del poste a la casa (semilla de la Noche 3: el Rata). Destello. Sirena.
10. **FINAL**: vuelve la luz. Conversación con Don Lucho: confiesa que hizo la instalación y
    puenteó el fusible. **Decisión**: encararlo ("usted sabía") o dejarlo ("era lo que se hacía").
    La gente se va. Nico sube a su pieza: **la pizarra**. Anota qué cree que pasó:
    - "Fue mi culpa." (sigue cargándola solo)
    - "Fue la instalación. Fue Don Lucho."
    - "No fue una sola cosa."
    Cartel "Noche 2 de 5" con el resumen.

## Personajes nuevos

- **Fabi** (Picaflores, guitarra, 21): seria, habla poco y en compases ("eso es un 7/8, Nico").
- **Tomi** (Picaflores, batería, 20): risueño, empapado, maneja el carro de feria.
- **Canaleta Rota** (segundo set): la Ro (voz y guitarra), el Joaco (guitarra solista), la Coni
  (bajo) y el Pelusa (batería). Fichas en `historia/banda_nueva.md` y en `persona/fichas.gd`
  (`ro`, `joaco`, `coni`, `pelusa`, con caras genéricas).

## Flags nuevos (se guardan para la Noche 3)

`lucho_encarado`, `lucho_cable` (le preguntó por el cable del poste), `pizarra_2` (0 culpa propia, 1 Don Lucho, 2 repartida), `vale_carta`,
`fena_demo`, `charcos_secados`.
