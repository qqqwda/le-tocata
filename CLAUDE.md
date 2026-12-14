# Le Tocata

Juego en primera persona hecho en **Godot 4.7.2** (GDScript, Forward+ con Vulkan) y con estética **PS1**. Transcurre en **Santiago de Chile, en 2006**. Nico organiza tocatas en el patio de la casa de su abuela, que se vende en un mes. Pato, su amigo, murió electrocutado en 2001 durante una tocata bajo la lluvia. El demo es la **Noche 1**: preparación (atardecer) → tocata (noche) → recuerdo (blanco y negro, con lluvia) → final.

Todo el código, los comentarios, los nodos y los textos van **en español**. Mantener ese estilo.

## Cómo correrlo y verificarlo

- **Jugar**: `jugar.bat`. Godot está en `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe`.
- **Capturas** (desde Git Bash): `sh tools/captura.sh capturas/<carpeta> [horas=noche,atardecer] [vistas=calle,patio,...] [gente]`. Importa las texturas, carga `main.tscn` sin el director del demo y guarda un PNG por vista. Las vistas están en `tools/captura.gd` (calle, calle_este, calle_oeste, enfrente, portón, patio, aérea, cielo, escenario, público, fila). Con `gente` aparecen el público bailando, la fila y la banda tocando. **Mira los PNG después de cada cambio visual.**
- **Prueba del demo completo**: `godot --path . --resolution 640x480 -s res://tools/prueba.gd -- salida=capturas/prueba`. Juega sola la Noche 1 a velocidad x3, saca capturas de cada momento e imprime `PRUEBA OK` o `PRUEBA FALLÓ: ...`. Córrela después de tocar `juego.gd`, `asistente.gd` o la escena.
- **Rendimiento**: `godot --path . --resolution 640x480 --disable-vsync -s res://tools/rendimiento.gd`. Sin `--disable-vsync`, Windows limita la ventana a unos 13 fps y la medición no sirve. Referencia en una RTX 3060 Ti: patio con público a unos 3,7 ms por cuadro.
- **Detectar errores rápido**: `godot --headless --path . --quit-after 1200`. El aviso "ObjectDB instances leaked" es por los cachés estáticos y no importa.
- **Texturas**: `python tools/texturas.py` regenera `texturas/gen/*.png` y sus `.import` (requiere PIL y numpy). Son deterministas. Para cambiar una textura se edita el generador; **no se editan los PNG a mano**.

## Arquitectura

- `main.tscn` instancia: Ambiente, Casa, Patio, Barrio (`barrio.gd`), Detalles_Casa (`casa_chilena.gd`), Props, Iluminación, Jugador y Juego (`juego.gd`).
- `scripts/demo/juego.gd` es el **director del demo**: fases, interactuables, fila, cobro, ruido, cortes de luz, la banda en el escenario, la vecina en la ventana, el recuerdo y los finales.
- `scripts/demo/asistente.gd` define a las **personas**: cuerpo articulado, caras pixeladas, estilos (METALERO, PUNK, EMO, POLERON, NORMAL, VECINA) y animaciones (caminar, esperar, bailar, tocar, enojo). `juego.gd` depende de esta interfaz, así que no hay que romperla: la señal `llego`, `ir_a()`, `caminando()` y las propiedades `bailando`, `especial`, `paciencia`, `velocidad`, `altura`, `color_*`, `interactuable`, `mirar_a`, `instrumento`, `tocando`, `sin_interaccion`, `solo_busto` y `enojada`.
- `scripts/barrio.gd` (`@tool`) **genera la villa por código** a partir de una semilla: lotes (villa, continua, frente, botillería, almacén, sitio), calles, postes, cables, faroles, paradero, micro, quiltros y blocks. Los constructores (`_caja`, `_quad`, `_m_tri`, `_m_recorte`, `_ventana`, `_auto`, `_quiltro`...) se reutilizan.
- `scripts/props/casa_chilena.gd` **hereda de `barrio.gd`** y agrega los detalles de nuestra casa: fachada con SE VENDE, pasillo, patio (parrón, tendedero, lavadero), casas vecinas, cocina y polillas.
- `scripts/barrio/quiltro.gd` son los perros; `scripts/barrio/micro.gd` es la micro amarilla (AnimatableBody3D, frena si el jugador está delante); `scripts/props/lluvia.gd` es la lluvia del recuerdo.
- `scripts/ambiente.gd` maneja las dos horas (ATARDECER y NOCHE): `PRESETS` del Environment y `POST` del post-proceso. `restaurar_post()` vuelve a los valores base, y `juego.gd` lo usa después del recuerdo.

## Shaders y materiales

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
