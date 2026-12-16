# Canaleta Rota

Banda de rock progresivo e indie melódico de La Florida, armada el 2004 en la sala de ensayo
que es el garage de la Coni. Le pusieron así por la canaleta del garage, que gotea justo encima
del bombo: el Pelusa le pone un tarro de pintura abajo y dice que es "la percusión de la lluvia".
Suenan a rock progresivo chileno de los 70 pasado por el indie de mediados de los 2000: temas
largos, cambios de compás y una sección instrumental en cada canción, pero con coros que se
pegan y que el público canta a la segunda vuelta. Tocan en la **Noche 2**, en el living, con la
lluvia pegando en las ventanas.

## Integrantes

| Nombre | Apodo | Instrumento | Cómo es |
|---|---|---|---|
| Rocío Paredes (22) | **la Ro** | Voz y guitarra rítmica (los arpegios) | Escribe las letras en servilletas de la U. Habla bajito, casi pidiendo permiso, y canta enorme. |
| Joaquín Sepúlveda (23) | **el Joaco** | Guitarra solista, la que "canta" la melodía | Tiene una guitarra de 22 trastes y un delay prestado que nunca devuelve. Dice que una melodía sirve si se puede silbar en la micro. |
| Constanza Fuentes (21) | **la Coni** | Bajo | Estudia ingeniería y cuenta los compases en voz alta en los ensayos ("uno-dos-tres-cuatro, uno-dos-tres"). Es la que pregunta dónde está el automático antes de enchufar nada. |
| Diego Rojas (24) | **el Pelusa** | Batería | Siempre llega empapado y contento. Trae la batería desarmada en el auto viejo de su papá, con las baquetas en una bolsa de pan. |

## Estilo

- Una guitarra limpia arpegia (la Ro), la otra **canta** la melodía como si fuera la voz (el
  Joaco, pista `limpia2`) y la dobla con distorsión en los coros y en el gancho.
- Cada tema tiene un **gancho** de guitarra que abre la canción, vuelve en el interludio y la
  cierra, y un coro que se repite igual para que el público lo aprenda.
- Forma progresiva: intro → estrofa → precoro → coro → interludio → estrofa 2 → precoro → coro →
  **instrumental en otro compás y otro tempo** → puente (casi en silencio, después sube) →
  **coro final más grande** (sube de tono o pasa a doble tiempo, con todos cantando) → outro con
  el gancho frenando y acorde final.
- No tienen teclado: no hay muestras CC0 de órgano en el proyecto, así que todo son las dos
  guitarras, el bajo, la batería y el coro del público muy atrás.

## Temas

Se generan con `python tools/musica.py canaleta_N` (plantilla `progresivo()` con la tabla
`PROGRESIVOS` en `tools/musica.py`). Repertorio `canaleta_rota` en `sintetizador.gd`, en el orden
del set: abren con "Siete cuadras" y cierran con "Velas" (18 min en total).

| # | Archivo | Tema | Compás y tempo | Tonalidad | Duración | Carácter |
|---|---|---|---|---|---|---|
| 1 | `canaleta_2` | **Siete cuadras** | 4/4 a 116; instrumental en **7/4** (4+4+3+3) | Re mayor → Mi♭ (sube medio tono) | 3:19 | El pegajoso: abre el set |
| 2 | `canaleta_1` | **Agua en el living** | **6/8** a 112; instrumental en 4/4 (3+3+2) | Mi menor / Sol mayor → La (sube un tono) | 3:04 | El de 6/8, mecido |
| 3 | `canaleta_3` | **Canaleta** | 4/4 a 74 (balada); instrumental en **3/4** a 84 | Do mayor | 4:33 | La balada que crece; final a **doble tiempo** |
| 4 | `canaleta_4` | **Paraguas dado vuelta** | 4/4 a 154; instrumental en **7/8** (2+2+3) | Mi mayor → Fa (sube medio tono) | 3:02 | El rápido, para el pogo; final a doble tiempo |
| 5 | `canaleta_5` | **Velas** | 4/4 a 92; instrumental en **5/4** (3+3+2+2) a 100 | Si menor → Do# menor (sube un tono) | 3:58 | El épico de cierre |

### Ganchos

- **Siete cuadras**: el gancho sube por el acorde (La-Re-Fa#-Mi, Re-La) sobre Re–Fa#m7–Solmaj7–La.
  El coro repite la misma figura corta, Si-La-Si…Re-Si, sobre Sol–Re/Fa#–Mim7–La. En la
  instrumental, un arpegio que corre en 7/4 y siempre llega un tiempo antes de lo que uno espera.
- **Agua en el living**: el coro baja Re-Si…Sol y queda colgando en La sobre Re/Fa#, en 6/8. La
  instrumental pasa a un 4/4 cojo (3+3+2), con un riff ligado Mi-Si-Re.
- **Canaleta**: un arpegio solo de guitarra, una estrofa sin batería y un coro Do-La-Do-Mi…Mi-Re
  sobre Fa maj7–Do/Mi–Lam7–Sol. Cambia a vals para la instrumental y termina a doble tiempo.
- **Paraguas dado vuelta**: un gancho de corcheas (Sol#-Si-Mi-Si-Sol#) y un coro Mi-Re#-Do#-Si
  para saltar. La instrumental en 7/8 da cuatro vueltas, una más fuerte que la otra.
- **Velas**: el gancho es Fa#…Re-Mi-Fa#-Sol, largo, de himno. La instrumental en 5/4 apura el
  tempo y el coro final sube un tono con todo el living cantando.

### Estructura (minutos)

- **Siete cuadras**: intro 0:00 · gancho 0:08 · estrofa 0:16 · precoro 0:33 · coro 0:41 ·
  interludio 0:57 · estrofa 2 1:06 · precoro 1:22 · coro 1:31 · instrumental 7/4 1:47 ·
  puente 2:16 · coro final (Mi♭) 2:33 · outro 3:06.
- **Agua en el living**: intro 0:00 · gancho 0:06 · estrofas 0:12 · precoro 0:38 · coro 0:44 ·
  interludio 0:57 · estrofa 1:04 · precoro 1:17 · coro x2 1:23 · instrumental 4/4 1:49 ·
  puente 2:15 · coro final (La) 2:27 · outro 2:53.
- **Canaleta**: guitarra sola 0:00 · estrofa sin banda 0:12 · precoro 0:38 · coro 0:51 ·
  estrofa 2 1:17 · precoro 1:43 · coro 1:56 · vals 3/4 2:22 · puente 2:56 · coro final a
  doble tiempo 3:22 · outro 4:14.
- **Paraguas dado vuelta**: intro 0:00 · gancho 0:06 · estrofa 0:12 · precoro 0:24 · coro x2 0:31 ·
  interludio 0:56 · estrofa 2 1:02 · precoro 1:14 · coro x2 1:21 · instrumental 7/8 1:45 ·
  gancho 2:07 · puente 2:14 · coro final (Fa, doble tiempo) 2:26 · outro 2:51.
- **Velas**: intro 0:00 · gancho 0:10 · estrofa 0:20 · precoro 0:41 · coro 0:52 · interludio 1:13 ·
  estrofa 2 1:23 · precoro 1:44 · coro 1:54 · instrumental 5/4 2:15 · puente 2:39 ·
  coro final (Do#m) 3:00 · outro 3:42.

## Cómo entran a la Noche 2 (conectado en `noche2.gd`; ver `historia/noche2.md`)

Lo que quedó: llegan en el entretiempo (auto pegado en el charco, Nico y el Kevin empujan, Nico
entra el ampli y el bombo), tocan "Siete cuadras", "Paraguas dado vuelta" y "Velas" (repertorio
`canaleta_living`) y el apagón cae en el coro final de "Velas", que el living termina a capela. La
Vale sigue llegando en el entretiempo (no durante "Canaleta").

La idea original:

- Tocan **después de los Picaflores**, en la parte de noche (TOCATA2), en vez del cassette en la
  radio del Tata o justo después: los Picaflores son el set "para mirar" y Canaleta Rota es el set
  para cantar.
- **Llegada bajo la lluvia** (ENTRETIEMPO): el auto del papá del Pelusa se queda pegado en un charco
  del pasaje, frente a la botillería. Nico y el Kevin (con muletas, "pero empujo igual") ayudan a
  sacarlo. Entran los equipos envueltos en bolsas de basura: el ampli de la Ro, el bombo con el tarro
  de pintura adentro y el estuche del Joaco, que no suelta a nadie.
- **Armar en el living**: el ampli de la Ro va arriba de dos cajas de la mudanza ("cuidado que esa
  dice LOZA"), la batería en el rincón del sofá donde ya están las cajas del escenario, y la Coni
  pide ver el tablero antes de enchufar. Es otra zapatilla en el alargador: más carga y más cerca de
  los charcos, así que aquí el trapero importa más.
- **La Fabi y el Joaco**: la Fabi escucha la prueba de sonido y le dice "eso es un 7/4" a la
  primera vuelta de Siete cuadras. El Joaco se pone colorado.
- **El apagón de la cuadra**: el corte de luz cae en el coro final de **Velas**. La Ro sigue
  cantando sin micrófono, el living termina el coro a capela con velas y encendedores, y Don
  Lucho llega a la puerta con más velas. Es un buen momento para que Nico abra el tablero.
- La Vale (la carta del Pato) puede llegar durante "Canaleta", la balada, y pedirle a Nico que
  salgan al patio, bajo el alero.

## Los Picaflores: temas nuevos (4 a 6)

Más técnicos que los tres primeros (plantilla `picaflores_tecnico()` con `PICAFLORES_TECNICOS`).
El repertorio `picaflores` los intercala con los anteriores. Patio de luz no se toca.

| Archivo | Tema | Compases | Tonalidad / afinación | Duración | Motivo |
|---|---|---|---|---|---|
| `picaflores_4` | **La once** | 11/8 (3+3+3+2), B en 7/8 a dos dedos, polirritmo 3 contra 4 en 4/4 con la derecha en seisillos, cortes al unísono | Si menor → **Re menor** (el motivo vuelve una tercera más arriba), estándar | 1:33 | Fa#-Mi-Re-Mi-Fa#-La-Fa#-Mi… en pares de semicorcheas |
| `picaflores_5` | **Chubasco** | Frase de 5/8 + 7/8, B en 9/8 con tres voces (izquierda + díada), seisillos 5 contra 6, cortes al unísono en 5 + 7 | Re lidio (el Sol# que vuelve), **Drop D** | 1:27 | Fa#-Mi-La-Fa#-Sol#-Fa# (5/8) contestado en 7/8 |
| `picaflores_6` | **Gotera** | 4/4 desplazado (grupos de 3 que cruzan la barra), B en 5/4, tresillos de negra contra semicorcheas, cortes al unísono desplazados | Re mayor, **DADGAD** | 1:25 | La gota: el La agudo que cae cada tres semicorcheas |
