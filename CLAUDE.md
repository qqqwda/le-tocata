# Le Tocata

Juego en primera persona hecho en **Godot 4.7.2** (GDScript, Forward+ con Vulkan) y con estética **PS1**. Transcurre en **Santiago de Chile, en 2006**. Nico organiza tocatas en el patio de la casa de su abuela, que se vende en un mes. Pato, su amigo, murió electrocutado en 2001 durante una tocata bajo la lluvia. El demo es la **Noche 1** (cerca de una hora, a ritmo lento) y tiene estas fases (`Fase` en `juego.gd`):

- **TARDE**: tareas en el barrio: pan para la abuela, sillas desde la bodega, basura, flyers en los postes y chelas en la botillería.
- **BANDA**: llega la Jauría en el furgón y hay que entrar sus equipos al escenario.
- **PRUEBA**: tablero, alargador y prueba de sonido.
- **CENA**: once con la abuela, ya de noche.
- **TOCATA**: primer set con los Cables Pelaos (fila, cobro, chelas, ruido, cortes de luz y la Rata).
- **ENTRETIEMPO**: llega la Vale y se reponen chelas.
- **TOCATA2**: segundo set con la Jauría (el perro, los carabineros y el cabro).
- **RECUERDO** (2001, blanco y negro, con lluvia).
- **FINAL**: el final cambia según el cuaderno del Pato y el alargador.

Es **terror psicológico a fuego lento**: nada ataca, las cosas solo están donde no deberían.

**Historia de las cinco noches**: `historia/arco.md` (la culpa repartida: cada noche revela una pieza de lo que pasó en 2001) y el diseño de cada noche en `historia/nocheN.md`. **Léelos antes de escribir diálogos o fases nuevas.**

**Noche 2** ("La resaca", `scripts/demo/noche2.gd`): hereda de `juego.gd` y reemplaza sus fases (llueve, la tocata es en el living, charcos y trapero, el fotolog de la Cata, Canaleta Rota en el segundo set (su auto se queda pegado en el pasaje en el entretiempo; el apagón de la cuadra cae en el coro final de "Velas", por la posición del tema, y el living lo termina a capela), la Fran y el Bastián de vuelta según cómo terminó su pelea en la Noche 1 (`escenas_n2.gd`, clave `pareja`), un stage dive desde la escalera del living, el recuerdo desde la botillería y la pizarra). `Config.abrir_juego()` le pone el script de la noche que diga `pendiente["noche"]` al nodo Juego antes de abrir `main.tscn` (por eso el menú y los atajos pasan por ahí). Al terminar la Noche 1, E sigue a la Noche 2 con sus decisiones (`_datos_siguiente_noche()`). Atajo: `noche2.bat [tocata|once]` (`tools/atajo_noche2.gd`); `noche2_noche.bat` es `noche2.bat once` para abrirlo con doble clic (de noche, sin la tarde). Prueba: `godot --path . --resolution 640x480 -s res://tools/prueba_noche2.gd -- salida=capturas/prueba_n2` (imprime `PRUEBA N2 OK`). Los puntos de `juego.gd` que una noche puede reemplazar: `_empezar()`, `_ruta_al_publico()`, `_llegadas_del_set()`, `_cortes_del_set()`, `_eventos_tocata()`, `_claves_partida()`, `_reiniciar()`, y senales.gd usa `objetivos_noche()` si existe.

Todo el código, los comentarios, los nodos y los textos van **en español**. Mantener ese estilo.

## Cómo correrlo y verificarlo

- **Jugar**: `jugar.bat`. Godot está en `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe`.
- **Atajo a la tocata**: `tocata.bat` (o `godot --path . -s res://tools/atajo_tocata.gd`) abre el juego directo en el primer set, con la tarde, la once y todo lo opcional hecho (alargador nuevo, cuaderno del Pato, vecina amiga). Usa `punto = "tocata"` (`_atajo_tocata()` en `juego.gd`) y no guarda partida.
- **Capturas** (desde Git Bash): `sh tools/captura.sh capturas/<carpeta> [horas=noche,atardecer] [vistas=calle,patio,...] [gente]`. Importa las texturas, carga `main.tscn` sin el director del demo y guarda un PNG por vista. Las vistas están en `tools/captura.gd` (calle, calle_este, calle_oeste, enfrente, portón, patio, aérea, cielo, escenario, público, fila). Con `gente` aparecen el público bailando, la fila y la banda tocando. **Mira los PNG después de cada cambio visual.**
- **Prueba del demo completo**: `godot --path . --resolution 640x480 -s res://tools/prueba.gd -- salida=capturas/prueba`. Juega sola la Noche 1 a velocidad x3, saca capturas de cada momento e imprime `PRUEBA OK` o `PRUEBA FALLÓ: ...`. Córrela después de tocar `juego.gd`, `asistente.gd` o la escena.
- **Rendimiento**: `godot --path . --resolution 640x480 --disable-vsync -s res://tools/rendimiento.gd`. Sin `--disable-vsync`, Windows limita la ventana a unos 13 fps y la medición no sirve. Referencia en una RTX 3060 Ti: patio con público a unos 3,7 ms por cuadro. Con `-- noche=1` o `-- noche=2 [gente=18]` mide con el director (la tocata del patio o la del living con lluvia) y desglosa GPU, render, proceso y física por cuadro.
- **Parpadeo del piso** (regresión): `godot --path . --resolution 640x480 -s res://tools/parpadeo.gd -- salida=capturas/parpadeo`. Mueve la cámara 2 cm por cuadro en tres rutas y mide cuánto cambia la imagen. Si una vista sale `ALERTA`, algo volvió a pelear con el piso (z-fighting) o a temblar. Revisa `<vista>_diferencia.png`. Compara cada píxel con el mismo punto del cuadro anterior (reproyectado con profundidad), así que girar la cámara ya no da falsas alarmas; imprime media, peor y `zona` (la peor zona de 32x32 px) y termina con `PARPADEO FIN`. Opciones: `noche=2` (el living con ampolletas, charcos y el apagón con velas), `sin=niebla,sombras,post,...` para buscar la causa, `trampa` (pone z-fighting a propósito para comprobar que lo pilla) y `cuadros`.
- **Menú y partidas guardadas**: `godot --path . --resolution 640x480 -s res://tools/prueba_menu.gd -- salida=capturas/menu`. Imprime `MENU OK`. Usa el slot 3 y lo deja como estaba.
- **Herramientas de la Noche 2** (todas con `godot --path . --resolution 640x480 -s res://tools/<herramienta>.gd -- salida=capturas/<carpeta>`):
  - `prueba_noche2.gd -- rama=0..3` juega otras combinaciones de lo heredado (sin cuaderno, alargador viejo, rata, tomadas, foto, confesión, pizarra, poca plata); cada clave se pisa suelta (`cuaderno=0 rata=2 ...`). `sh tools/ramas_n2.sh` corre las cuatro e imprime `RAMAS N2 OK`.
  - `prueba_guardado_n2.gd`: guarda en `n2_tarde` y `n2_noche`, vuelve al menú, carga el slot y revisa la reconstrucción; después pierde con tres reclamos y reintenta desde la once. Imprime `GUARDADO N2 OK`. Usa el slot 3 como `prueba_menu.gd`: **no correrlas a la vez**.
  - `alcance_n2.gd`: juega la noche y en 20 momentos revisa con un BFS de la cápsula y el rayo de interacción que cada interactuable, cargable y destino se pueda usar. Imprime `ALCANCE OK` y un mapa por momento. El jugador real sube escalones de 8 cm pero no de 10: un prop con colisión de 10 a 25 cm en el camino es un muro.
  - `tarima_n2.gd`: el jugador sube y baja la tarima del living por la tabla y la banda sube y baja por el borde (`mudanza.ruta_tarima()`). Imprime `TARIMA OK`.
  - `recorrido_mudanza.gd`: como `recorrido_casa.gd` con la casa en mudanza. Imprime `CASA OK`.
  - `captura_casa.gd -- noche=2 fase=tarde|tocata|apagon`: fotos de cada pieza y revisa a la gente de la casa (`ENCERRADA`, `ATASCADA`, `MIRA`). Imprime `CASA GENTE OK`. Hacia dónde mira la gente lo decide `mudanza.mirar_desde()`.
  - `captura_lluvia_casa.gd`: que la lluvia no caiga dentro de la casa.
  - `captura_recuerdo_n2.gd`: fotos y brillo del recuerdo desde la botillería (`RECUERDO N2 OK`).
  - `captura_sopaipillero.gd`: el sopaipillero dobla la esquina y no desaparece frente a Nico (`SOPAIPILLERO OK`).
  - `medir_voces_n2.gd` (con `--disable-vsync --always-on-top`): voz contra música en living, pasillo y cocina, y la lluvia adentro y afuera (`VOCES N2 OK`). La música de la banda baja según la pieza (`_musica_por_pieza()`) y la lluvia va por el bus `Lluvia` con un pasabajos adentro (`_ahogar_lluvia()`).
  - `duracion_n2.gd -- [escala=3] [curioseo=45]`: juega sin `rapido` con un jugador simulado y mide cuánto dura cada fase (`DURACION TOTAL`).
  - `dialogos_calle.gd` (`--headless`, sin salida): imprime lo que dice la gente de la calle en la Noche 2 y avisa de frases repetidas.
- **Inspección del mundo**: `godot --path . --resolution 640x480 -s res://tools/inspeccion.gd -- salida=capturas/insp [punto=tarde|noche]`. Pasa una cápsula del tamaño del jugador por calles, veredas, transversales, plaza y pasillo, y lista cada `BLOQUEO` con el colisionador que lo causa. También lista las personas `ENCERRADA` (metidas en un muro o un mueble) y saca una foto de frente a cada persona. Las personas **miran hacia +z local** (rot_y = 0 mira a +z, PI mira a -z): en la vereda de enfrente, para mirar la calle, van con rot ≈ 0. Los límites invisibles del mundo (`Limites_Mundo` en `patio.tscn`) están en x = ±114,5 y z -45,5 / 40,5.
- **Bloques invisibles del patio**: `godot --path . --resolution 640x480 -s res://tools/bloqueos_patio.gd -- salida=capturas/bloqueos [punto=tocata|tarde]`. Pasa la cápsula del jugador por todo el patio e imprime `INVISIBLE` por cada colisionador que estorba sin nada visible encima. Para esconder o mostrar un prop con colisión, `juego.gd` usa `_mostrar_con_colision()`, que también apaga el `use_collision` de los CSG. **Nunca escondas un prop solo con `visible = false`.**
- **Recorrido de la casa**: `godot --path . --resolution 640x480 -s res://tools/recorrido_casa.gd -- salida=capturas/recorrido`. Hace un BFS con la cápsula del jugador desde la puerta de la calle, recorre los dos pisos y la escalera, y escribe `mapa_casa.png`. Imprime `CASA OK` o qué piezas no se alcanzan y qué colisionadores tapan el paso. Córrelo después de mover muebles de la casa. Solo cuenta la capa 1: los interactuables, que están en la capa 2, no chocan con el jugador.
- **Detectar errores rápido**: `godot --headless --path . res://main.tscn --quit-after 1200`. La escena principal ahora es el menú (`escenas/menu.tscn`); para revisar el juego hay que pasarle `res://main.tscn`. El aviso "ObjectDB instances leaked" es por los cachés estáticos y no importa.
- **Texturas**: `python tools/texturas.py` (que también llama a `tools/texturas_personas.py`: caras, telas y el flyer de la oveja) regenera `texturas/gen/*.png` y sus `.import` (requiere PIL y numpy). Son deterministas. Para cambiar una textura se edita el generador; **no se editan los PNG a mano**.

## Arquitectura

- **Inicio**: `escenas/menu.tscn` (`scripts/menu/menu.gd`) es la escena principal. De fondo usa una tocata sin sonido: carga `main.tscn` sin Juego ni Jugador, con la banda y el público bailando. Tiene las opciones Continuar, Nueva partida, Cargar (3 slots), Configuración y Salir. `scripts/menu/pausa.gd` (Esc) vive dentro del juego. `panel_config.gd` y `estilo_ui.gd` se comparten.
- **Pantalla**: se renderiza a 480 líneas con `stretch/aspect="expand"`, así que en pantallas anchas el ancho crece (por ejemplo, unos 853 px en 16:9). La interfaz se diseña en coordenadas de 640x480 y cada control se ancla con `UI.anclar()` (`estilo_ui.gd`) al borde o al centro más cercano. **No hay que asumir que el ancho es 640.** La opción "Escalado" de Config permite volver a píxeles exactos con bordes.
- **Autoload `Config`** (`scripts/config.gd`): opciones de video y control en `user://config.cfg` (se aplican solas a cámaras, luces y post) y partidas en `user://partida_N.cfg`. `Config.pendiente` es la partida que hay que retomar. `juego.gd` guarda solo en dos puntos (`_guardar`): al empezar la tarde y en la once. `_retomar_noche()` reconstruye todo lo de la tarde.
- **Tareas progresivas**: en la TARDE, `_etapa_tarde()` muestra una etapa a la vez (pan → patio → flyers → chelas). No hay que volver a listar todas las tareas juntas.
- **Absurdos** (`scripts/demo/absurdos.gd`): son escenas cómicas. Kevin, el colado, se cuela en la fila, arranca, lo atropella un auto, da vueltas en el aire y se lo lleva una ambulancia; después vuelve con un parche. También hay sucesos al azar: stage dive, pogo sobre la mesa, zapatillas al cable y el curao cantando. Cada uno pasa una sola vez. Cuando el auto choca al Kevin, Nico camina solo hasta la vereda y lo sigue con la mirada mientras el Kevin da vueltas en el aire en cámara lenta y cae unos metros más allá. Desde ahí el jugador ya se puede mover: llega una ambulancia por el pasaje y dos paramédicos lo suben (`_vuela()` y `_ambulancia()` en `absurdos.gd`). Para revisarla: `tools/captura_kevin.gd`, que saca una secuencia de fotos.

- **Escenas de la tocata** (`scripts/demo/escenas_tocata.gd`):
  - **La Cata del fotolog** llega en el primer set y saca fotos con flash. Si Nico se deja fotografiar, la foto (un `SubViewport`) muestra a Nico y al Pato detrás de él. Los dos son dobles que viven en la capa de render 20 (`CAPA_FOTO`), que la cámara del jugador no ve.
  - **La pareja que pelea en el pasillo** aparece en el segundo set. Nico puede calmarlos (se van a bailar), darle la razón a la Fran (ella se va y el Bastián queda llorando) o pasarles una chela.
- **Atropello** (`scripts/demo/atropello.gd`): si la micro o el auto del pasaje tocan a Nico andando, sale volando con la cámara girando y cae en la vereda en una pose ridícula. No corre con `juego.rapido` (la prueba).
- **Borrachera** (`scripts/demo/borrachera.gd`): con una lata en la mano, clic izquierdo o Q (acción `beber`, creada en código) para tomársela, hasta 5. El efecto depende de `mareo()`:
  - el uniform `mareo` del post hace la visión doble;
  - `jugador.mareo` hace caminar chueco;
  - la cámara se mece y aparece el hipo.

  Se pasa con el tiempo y con el recuerdo. Cambia diálogos de la Vale y del Pato en el final.
- Para revisar estas escenas sin jugar: `tools/captura_escenas.gd`.
- **Señales de ruido** (`_senal_ruido()` en `juego.gd` y `hud.alerta_ruido()`):
  - escalan antes del reclamo, en 55, 72 y 88;
  - la barra va de verde a amarillo y a rojo, y pulsa;
  - con ruido alto aparecen arriba el cartel "¡MUCHO RUIDO!" y la flecha sobre el ampli;
  - la vecina prende la luz, se asoma y golpea la pandereta;
  - la barra cuenta "RECLAMOS n/3", y al tercero se pierde.
  - mientras hay un diálogo u opciones abiertas (`_en_dialogo` o `hud.en_dialogo()`), el ruido no sube.

  Para revisarlas: `tools/captura_ruido.gd`.
- **Señales de tarea** (`scripts/demo/senales.gd`): flechas verdes que se ven a través de los muros sobre lo que hay que tomar y donde dejarlo, según la etapa de la tarde (`_etapa_tarde()`), la BANDA y lo que Nico lleva (`_carga_tipo`). Un destino único lleva rótulo con nombre y metros. Los cargables están en el grupo `cargables` con el meta `tipo`. Si agregas una tarea nueva, agrega su regla en `_objetivos()`. Para revisarlas: `tools/captura_senales.gd`.
- **Cuerpos hechos en Blender** (`tools/personas_blender.py`): genera por código `modelos/personas/hombre.glb` y `mujer.glb` (cuerpo low-poly con el modificador Skin, cabeza esculpida, esqueleto con los nombres de los pivotes de `asistente.gd` y clips `caminar` (el de mujer con más vaivén de cadera), `esperar`, `esperar_bolsillos`, `esperar_brazos`, `esperar_chela`, `hablar`, `enojo`, `tocar_guitarra` (guitarra y bajo; la batería va sentada y sigue procedural) y los bailes `bailar_cabecear`, `bailar_pogo`, `bailar_balanceo`). `asistente._clip_modelo()` elige el clip según el estado; entre clips hay 0,3 s de mezcla (`Modelo.MEZCLA`). En `Modelo.CABEZA_LIBRE` la cabeza la sigue moviendo asistente.gd (mirar a Nico, asentir), y hornea `texturas/fuentes/personas/` (sombra del cuerpo, AO y normales de la cabeza).
  - Correrlo: `"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup -P tools/personas_blender.py` (unos 10 s); después `python tools/texturas.py` y reimportar. Los rostros (`rostro_NN_expr` genéricos 0..15 y `rostro_<nombre>_expr` de los personajes de `fichas.gd`, 256x128) los pinta `tools/rostros.py` en milímetros sobre la escultura, con supermuestreo, encima del horneado de la cabeza de hombre o de mujer (`cabeza_normal[_mujer]`, `cabeza_ao[_mujer]`). Cada cara es un diccionario de rasgos (`CARAS`, `GENERICAS`: ojos, iris, cejas, labios, labial, delineado, barba, arrugas...); para un personaje nuevo se agrega ahí. `python tools/rostros.py nico vale` rehace solo esas. Con el MCP de Blender se puede mirar: `exec(open(...).read())` con `EXPORTAR = HORNEAR = False`.
  - En Godot lo arma `scripts/demo/persona/modelo.gd` (con `Asistente.usar_modelo`; la vecina de la ventana sigue con `cuerpo.gd`). Cada hueso tiene su pivote: las poses procedurales siguen moviendo pivotes y `sincronizar()` los copia a los huesos; los clips se mezclan encima y los pivotes copian de vuelta la pose real, así el pelo, la lata y los instrumentos siguen al cuerpo.
  - El cuerpo es **una sola superficie**: la zona (torso, brazo, pierna...) va en la segunda UV y `shaders/psx_cuerpo.gdshader` le pone su color y su tela. Una superficie por zona costaba unos 3 ms con 40 personas.
  - Las poses de los clips se escriben como en `asistente.gd` (ejes de Godot, en el marco del padre). Al hornear, cada cuerpo debe estar solo en la escena (si no, los otros le tapan la luz).
  - Las texturas de caras se importan **sin** `fix_alpha_border`: ahí el alfa 0 es color crudo (ojos) y Godot lo pisaba.
  - Rendimiento con gente: `tools/rendimiento.gd -- gente=40 [cajas]`.
  - Para revisar los clips: `godot --path . --resolution 1280x640 --disable-vsync --always-on-top -s res://tools/captura_clips.gd -- salida=capturas/clips [clips=caminar,hablar]` saca 6 momentos de cada clip, de lado y de frente, hombre y mujer.
- `main.tscn` instancia: Ambiente, Casa, Patio, Barrio (`barrio.gd`), Detalles_Casa (`casa_chilena.gd`), Props, Iluminación, Jugador y Juego (`juego.gd`).
- `scripts/demo/juego.gd` es el **director del demo**: fases, interactuables, fila, cobro, ruido, cortes de luz, la banda en el escenario, la vecina en la ventana, el recuerdo y los finales.
- `scripts/demo/hud.gd` es la interfaz con estética de terminal verde. `hablar()` muestra una caja de diálogo y espera E o Espacio (en la prueba, `auto_avanzar`). `elegir()` ofrece opciones con las teclas 1 a 3. `decir()` pone subtítulos sueltos que no detienen el juego.
- `scripts/demo/calle.gd` es la gente del pasaje con la que se puede conversar (sopaipillero, cuidador, señora del paradero, cabros, el curao, una niña y un predicador). Tiene frases de tarde y de noche.
- La **casa se recorre entera** y ocupa x -5,8..4, z -10..0 (se ensanchó 1,8 m al poniente, `ANCHO_OESTE`, para la tocata del living: el living va de x -5,6 a 0,9 y la escalera sube por el muro poniente en x -5,15; las piezas de atrás siguen terminando en x -3,8). Las zonas "dentro de la casa" (`_suelo()`, `_musica_por_pieza()`, `_nivel_grito()`, la lluvia, `_nico_en_living()` y las herramientas) usan x > -5,7. Los huecos están en `casa.tscn` (CSG `Hueco_*`/`Puerta_*`) y los muebles en `casa_chilena.gd` (`_interior`):
  - primer piso (piso a y=0,42): living-comedor, pieza de la abuela, pasillo, baño con calefón, pieza del fondo y cocina
  - escalera junto al muro poniente
  - segundo piso (piso a y=3,22): pieza de Nico, pieza del Pato y la puerta cerrada del Tata
  - los objetos con lore están en `COSAS_CASA` (`juego.gd`)
- `scripts/demo/asistente.gd` define a las **personas**: cuerpo articulado, caras pixeladas, estilos (METALERO, PUNK, EMO, POLERON, NORMAL, VECINA, ABUELA, VENDEDOR, CARABINERO), mitad mujeres, y animaciones (caminar, esperar, bailar, tocar, enojo). `juego.gd` depende de esta interfaz, así que no hay que romperla: la señal `llego`, `ir_a()`, `caminando()` y las propiedades `bailando`, `especial`, `paciencia`, `velocidad`, `altura`, `color_*`, `interactuable`, `mirar_a`, `instrumento`, `tocando`, `sin_interaccion`, `solo_busto`, `enojada`, `nombre`, `mujer`, `cara`, `sentado`, `hablando`, `con_chela`, `pose`, `mirar_jugador` y `marca()`. Mientras conversa con Nico, `en_conversa` la detiene y la gira hacia él; lo manejan `_empezar_dialogo(npc)` y `_linea(..., npc)` en `juego.gd`.
- **Extensión del barrio**: las casas originales llegan a |x| ≈ 56. `_barrio_ampliado()` agrega lo demás: calles transversales en x = ±75, otra cuadra hasta ±110, la **plaza Los Aromos** (x -110..-78, z -10..15: juegos, multicancha, bancas, palmera y pokemones en `calle.gd`), una animita en la esquina y una avenida con blocks en x = ±112..135. Va al final de `_reconstruir` para no cambiar la secuencia aleatoria del barrio original. La vereda y la calle de `patio.tscn` llegan hasta x = ±70, y desde ahí siguen las tiras de `_calles_ampliadas` (borde con borde, sin solaparse).
- **Sonido**:
  - **Grabaciones** (`audio/sfx/*.ogg`): son reales, CC0 o de dominio público, y su origen está en `audio/sfx/LICENCIAS.md`. Los originales están en `audio/fuentes_crudas/` (ignorada por git). **No se agregan sonidos sin licencia CC0 o de dominio público verificada**, y cada uno se anota en LICENCIAS.md.
  - **`scripts/demo/sonido_mundo.gd`** (`juego.sonido`):
    - camas de ambiente según la hora (pájaros, grillos, ciudad lejana);
    - perros que ladran desde los quiltros;
    - un auto que cruza el pasaje, frena ante el jugador y toca la bocina;
    - autos lejanos;
    - pasos según la zona (`_suelo()`);
    - `efecto(nombre, pos)` para sonidos sueltos; elige al azar entre las variantes `_1.._N`;
    - `multitud()` y `activo(false)`, que se usa durante el recuerdo.
  - **`micro.gd`**: suena (motor, frenos, bocina) solo si la escena tiene un nodo Juego, así que **el menú es mudo**.
  - **`Sintetizador.cargar()`**: busca primero `audio/sfx/<nombre>.ogg` y después los WAV sintetizados de `audio/canciones/`.
  - **Canciones de las bandas** (`audio/canciones/`): `python tools/musica.py [nombre]` las renderiza con **samples reales CC0** (Karoryfer: batería Big Rusty Drums, guitarra Emilyguitar y bajo Growlybass) que están en `audio/instrumentos/`; las licencias están en `audio/instrumentos/LICENCIAS.md`. `python tools/preparar_instrumentos.py` arma esa carpeta a partir de los originales en `fuentes_crudas`. Con `MUSICA_SINTETICA=1` se usa la síntesis antigua. La composición (acordes, riffs, estructura) vive en `musica.py`; se cambia ahí y se vuelve a renderizar. Las notas de guitarra aceptan técnicas como prefijo: `h` hammer-on, `p` pull-off, `t` tapping, `s` slide, `v` vibrato, `m` palm mute (por ejemplo `A4 hC5 pA4`). Las guitarras limpias se tocan en **6 cuerdas** según la afinación de la canción (`Cancion(afinacion=...)`, `ESTANDAR` o `FACGCE`; ver `Cancion.cerrar`): una nota nueva calla la que sonaba en su cuerda y los acordes se rasguean. Sin eso suena a piano. **La Jauría (1 a 6) toca baladas** midwest emo lentas (el usuario pidió nada de arpegios rápidos ni tapping): son solo datos (`J1`..`J6` en `BALADAS`) para `balada()`, con riff tranquilo, una guitarra que canta la melodía (`limpia2`), subida y coro grande. Para un tema nuevo se agrega otra entrada a `BALADAS` y al repertorio en `sintetizador.gd`. Los **Cables Pelaos son pop punk** rápido (`cancion_cables_1/2` y la plantilla `pop_punk()` con `POP_PUNK` para los temas 3 a 5: gancho de guitarra, palm mute, coro gritado, quiebre con hey). **Los Picaflores** (`picaflores()`, `PICAFLORES`) son un dúo instrumental de math rock, solo guitarra limpia a dos manos (`dos_manos()`: izquierda martilla, derecha hace tapping) y batería que sigue los acentos, en 7/8, 9/8 y 5/4; tienen repertorio `picaflores` en `sintetizador.gd`, pero todavía no tocan en ninguna fase del juego y Patio de luz conserva su composición (su corte a 1:17 es parte de la historia). Sus temas 4 a 6 son los **técnicos** (`picaflores_tecnico()` con `PICAFLORES_TECNICOS`: `partes` y `forma`, compases que cambian, polirritmo `"poli N CADA PASO"`, díadas `D`/`X` en `dos_manos()` y cortes al unísono; tapean hasta el traste 24 con `Cancion(trastes=...)`). **Canaleta Rota** (`canaleta_1..5`, repertorio `canaleta_rota`, ficha en `historia/banda_nueva.md`) es rock progresivo melódico para la Noche 2: plantilla `progresivo()` con la tabla `PROGRESIVOS` (acordes libres como `D/F#` o `Gsus4` vía `acorde_p()`, melodías en corcheas que canta `limpia2`, instrumental en otro compás con `grupos`, final con `modula` o `doble`). `python tools/medir_canciones.py <nombres>` mide pico, pico verdadero, LUFS y la energía de cada sección.
  - **Voces de diálogo** (`scripts/demo/voces.gd`): blips sintetizados a lo Undertale, con un perfil por personaje.
  - **Voces grabadas (ElevenLabs, español chileno)**: `python tools/voces_elevenlabs.py` saca todas las líneas de diálogo del código y genera `audio/voces/<md5("Quién|texto")[:12]>.mp3`. `hud.hablar()` y los subtítulos de `decir()` las reproducen si existen; si no, suenan los blips. Las líneas con `%d`/`%s` siguen con blips.
    - El reparto (voice_id por personaje, y `_hombre`/`_mujer`/`_niño` de relleno) está en `tools/voces_reparto.json`. Son voces chilenas de la Voice Library; las fichas están en `dialogue_adaptation/personajes.md`.
    - Modelo `eleven_v3` (estabilidad solo 0, 0,5 o 1). Una voz puede llevar su propio `"modelo"` en el reparto: la abuela sigue con Grandma Aurora y `eleven_multilingual_v2` (sin etiquetas, que ese modelo leería en voz alta), porque con `eleven_v3` las voces de abuela se iban al acento de España. Cada línea lleva 1 o 2 etiquetas de actuación (`[softly]`, `[slurring]`, `[sobbing]`...) según el ambiente donde se dice: están en `dialogue_adaptation/etiquetas.tsv`, y `python dialogue_adaptation/armar.py` arma `adaptado.json` (`texto_tts` y `texto_tts_grito`), de donde las lee el generador. Los textos del juego (con garabatos chilenos) se adaptaron en `adaptacion.tsv`; el criterio está en `glosario.md`.
    - **Público y Asistente** son mitad mujeres: cada línea suya tiene además una versión con la voz `"<Quién> (mujer)"` del reparto en `audio/voces/mujer/` (y `grito/mujer/`). `hud.decir()`/`hablar()` reciben `mujer` (de `a.mujer` cuando se sabe quién habla; `_linea(..., npc)` lo pasa solo); sin dato, se elige al azar.
    - La clave va en `ELEVENLABS_API_KEY`, **nunca en el repo**.
    - Comandos: `costo`, `buscar` (biblioteca compartida con acento chileno), `agregar`, `mis_voces`, `muestra`, `generar` y `limpiar`.
    - Si editas una línea, solo esa pide audio nuevo. `generar` también regenera las líneas cuya voz o `texto_tts` cambió (firma en `indice.json`); `--forzar` rehace todo, `--solo <Quién|clave>` una sola. Una línea nueva necesita su entrada en `adaptado.json` (si no, va sin etiquetas). Errores en `audio/fuentes_crudas/voces/errores.log`.
    - Los originales de ElevenLabs quedan en `audio/fuentes_crudas/voces/` (ignorada por git). A `audio/voces/` va la versión normalizada a −14 LUFS (el nivel de las canciones) con ffmpeg y con el `tempo` del reparto. Si cambias el `tempo`, corre `procesar`.
    - **Gritos**: con la banda tocando, `juego._nivel_grito()` fija `hud.nivel_grito` según dónde está Nico:
      - patio 1 (0,85 al fondo), pasillo/portón 0,6, calle 0,35, casa 0,15;
      - todo por 0,7 con el volumen bajo, por 0,4 con la banda casi apagada (carabineros) y 0 sin música o en el recuerdo.
      - Desde 0,55 se usa `audio/voces/grito/<clave>.mp3` (eleven_v3 con `[shouting]`, generado con `generar --grito`) y la caja tiembla.
      - Desde 0,3 la voz y los blips pasan por el bus `Voces_Grito` (EQ, saturación y un limitador) y suben `nivel_grito × Config.voz_tocata_db` (Configuración → "Voces en la tocata", +8 dB por defecto). **No usar `AudioEffectCompressor`**: el de Godot le quitaba ~27 dB a la voz.
      - Las líneas que se gritan las elige `lineas_con_musica()`: la sección "la tocata" de juego.gd, escenas_tocata.gd, absurdos.gd, borrachera.gd y `CON_MUSICA_EXTRA` (prueba de sonido, "¡Otra, otra!"), menos `NO_SE_GRITAN` (el cabro fantasma y lo que Nico piensa).
      - Los gritos de verdad ("¡¡ATÁJENMEEEE!!", la Carmen por la pandereta) llevan `[shouting]` ya en la versión normal: se gritan aunque Nico esté lejos.
      - Mientras suena una voz grabada, la música y el ambiente (el público) bajan `Config.bajar_al_hablar_db` (Configuración → "Bajar entorno al hablar", 6 dB por defecto) con un `AudioEffectAmplify` en esos buses (`Config.agachar()`, que `hud._agachar_entorno()` suaviza).
      - Para medirlo: `godot --path . --resolution 640x480 --disable-vsync --always-on-top -s res://tools/medir_voces.gd` imprime música, ambiente y voz en dB en el escenario, el fondo del patio, el pasillo y la casa (referencia: la voz 6 a 11 dB sobre la música). Sin `--always-on-top`, Windows congela la ventana si queda tapada.
    - Las acotaciones "(sollozando)" quedan en el subtítulo pero no se envían: la actuación va en las etiquetas.
    - Es la única excepción a la regla CC0: son voces generadas con licencia de ElevenLabs según el plan de la cuenta. Anótalo en `audio/voces/LICENCIAS.md`.
  - **Buses**: `Musica`, `Ambiente`, `Efectos` y `Voces`, creados por Config, cada uno con su volumen en Configuración.
- **Guiños del 2006**: las pintadas (`pintadas()` en `texturas.py`: "NO + LUCRO", pingüinos, Tronic y Gufi, "PATO VIVE", el fin de las micros amarillas) y las líneas de `CONVERSAS`/`calle.gd` (fotolog, tomas, Transantiago, pokemones). Las bandas reales solo se nombran en diálogos y rayados, nunca como marca comercial.
- `scripts/barrio.gd` (`@tool`) **genera la villa por código** a partir de una semilla: lotes (villa, continua, frente, botillería, almacén, sitio), calles, postes, cables, faroles, paradero, micro, quiltros y blocks. Los constructores (`_caja`, `_quad`, `_m_tri`, `_m_recorte`, `_ventana`, `_auto`, `_quiltro`...) se reutilizan.
- `scripts/props/casa_chilena.gd` **hereda de `barrio.gd`** y agrega los detalles de nuestra casa: fachada con SE VENDE, pasillo, patio (parrón, tendedero, lavadero), casas vecinas, cocina y polillas.
- `scripts/barrio/quiltro.gd` son los perros; `scripts/barrio/micro.gd` es la micro amarilla (AnimatableBody3D, frena si el jugador está delante); `scripts/props/lluvia.gd` es la lluvia del recuerdo.
- `scripts/ambiente.gd` maneja las dos horas (ATARDECER y NOCHE): `PRESETS` del Environment y `POST` del post-proceso. `restaurar_post()` vuelve a los valores base, y `juego.gd` lo usa después del recuerdo.

## Shaders y materiales

- **Estabilidad (importante)**: el mundo **no** usa vertex snapping ni mapeo afín. Están apagados por defecto en `psx.gdshader`, `psx_mancha`, `psx_papel` y `psx_recorte`, porque hacían que el piso cambiara de forma y de color al caminar. Solo las personas (`psx_persona.gdshader` y los materiales de `asistente.gd`) tiemblan un poco, con `resolucion_snap` 180.
- Las calcomanías del suelo van 2 cm sobre la cara superior (`_suelo_y` en `barrio.gd`). Nunca hay que poner dos superficies a menos de 1 cm, porque pelean (z-fighting). El dither de `psx_mancha` va en espacio de textura, no de pantalla.
- El atlas de sombras tiene subdivisiones uniformes (`project.godot`) para que las sombras no cambien de nitidez al acercarse.
- **Reglas anti-parpadeo** (el usuario lo pidió explícitamente; no romperlas):
  - Sin SSAO: a 640x480 "flota" al moverse.
  - Niebla volumétrica sin reproyección temporal, porque deja estelas.
  - Sombras duras (`soft_shadow_filter_quality=0`).
  - El snapping no corre en el pase de sombras (`!IN_SHADOW_PASS`).
  - Las texturas usan `filter_nearest_mipmap_anisotropic`, con anisotropía 4x: el piso lejano no cambia de color al caminar.
  - Las carcasas de lámparas y faroles no proyectan sombra (`cast_shadow` OFF), porque si no dibujan un rectángulo negro bajo su propia luz.
  - Toda luz nueva cerca del jugador debe pensarse con esto en mente.
  - Después de tocar luces, shaders o suelos, corre `tools/parpadeo.gd` y mira los `_diferencia.png`.

- `shaders/psx.gdshader` es el shader base: vertex snapping y mapeo afín. Con `usar_tri` proyecta la textura en espacio de mundo según el eje dominante, sin necesitar UVs, así que cualquier caja queda con ladrillo o estuco al tamaño real; `escala_tri` indica las repeticiones por metro. En techos, `girar_tri_suelo` hace que tejas y zinc sigan la pendiente. `emision_textura` hace brillar el albedo (ventanas, letreros). Tiene además suciedad triplanar y líneas de tablas.
- `shaders/psx_recorte.gdshader` maneja el alfa recortado de doble cara: rejas y mallas en modo mundo (`tope` es la altura del borde superior), y protecciones, rayados, letreros y caras en modo UV.
- `shaders/psx_mancha.gdshader` hace calcomanías con transparencia por *dither* 4x4 (manchas, hojarasca).
- `shaders/post_psx.gdshader` es el post-proceso: dither Bayer, 32 niveles de color, grano, viñeta, saturación, contraste y tinte. `juego.gd` cambia `saturacion`, `grano` y `contraste` durante el recuerdo; **no renombrar esos uniforms**.
- `shaders/cielo_noche.gdshader` es el cielo (de noche y al atardecer): smog, resplandor de sodio, la **cordillera pixelada hacia -Z** con nieve y arrebol, estrellas y luna o sol.
- Los materiales `.tres` compartidos usan texturas de `texturas/gen/`: `madera_blanca` (estuco de la casa), `techo` (teja), `vecino`, `cerco` (pandereta), `porton` (zinc), `concreto`, `asfalto`, `pasto`, `suelo_exterior` (tierra), `muro_interior` (azulejo), `piso_interior` (baldosa) y `madera_porche`.

## Dirección de arte

*Un pasaje de Santiago, una noche de invierno de 2006, visto en una PS1.* La referencia visual es un juego de arcade PS1 moderno: texturas pixel art en todo, luz de color saturada (ambiente morado con focos de sodio cálidos), manchas, afiches y mucha densidad de objetos reconocibles.

- Texturas de 64 px por metro, filtro nearest y cuantización de 15 bits. Sin realismo.
- Las cosas chilenas son las que cuentan la historia: rejas y protecciones con "sol", panderetas con rayados, balones de gas, quiltros, la botillería atendida por la reja, la micro amarilla, zapatillas colgando del cable, tendedero, parrón, azulejos y hule en la cocina, y el letrero de SE VENDE.
- **Sin marcas reales** (ni gas, ni bebidas, ni autos). Las bandas de las poleras son las mismas de los flyers (Jauría, Cables Pelaos...).

## Reglas al modificar

- **No poner nada en la ruta del público**: nuestra vereda entre x≈1,5 y 19,5 (constante `VEREDA_LIBRE` en `barrio.gd`), el pasillo en x=4,75 (z de -12 a 1), la fila en (4,75; -10,7 a -12,3) y la llegada en (16; -11,4). El jugador también debe poder llegar al tablero (3,76; 1,7; -1,2), a la zapatilla, al ampli y al portón.
- **Luces**: `barrio.gd` limita las luces de ventana con `MAX_LUCES_VENTANA`. En los faroles lejanos se usa `sombras = false`.
- **Props nuevos se generan por script** (barrio o casa_chilena), no a mano en los `.tscn`, que son frágiles.
- El proyecto está en **git**. Hay que hacer commit por etapas y verificar con capturas antes de cada commit.
- `capturas/` está en `.gitignore`: ahí van las capturas de trabajo.
