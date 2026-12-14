# Le Tocata: plan del siguiente paso (pulido visual: NPCs, ambiente y barrio)

## Dónde estamos
- El demo de la Noche 1 funciona entero: preparación, tocata, recuerdo y final.
- **NPCs**: cada persona es una cápsula, una esfera y una caja de pelo. Al caminar solo rebotan; no tienen brazos, piernas ni cara, y las variantes son 5 colores de ropa.
- **Barrio** (`scripts/barrio.gd`): es procedural y sólido, pero parece **un suburbio gringo** (buzones, grifos rojos de película, antejardines con pasto, garages). No se siente como **Santiago en 2006**.
- **Ambiente**: un shader PSX con post-proceso (dither, grano, viñeta), niebla volumétrica y faroles. Falta vida: no hay partículas, ni sonido de barrio, ni la cordillera.

## Dirección de arte (la regla para todos)
> *Un pasaje de Santiago, una noche de invierno de 2006, visto en una PS1.*
- Low-poly con colores planos usando `psx.gdshader` (`color_base`, suciedad triplanar y tablas). No usar texturas realistas.
- Paleta sucia y cálida: luz de sodio naranja, ventanas con el azul de la TV, smog.
- El detalle se logra con **siluetas y con objetos reconocibles**, no con polígonos.
- Presupuesto: resolución interna de 640×480, **luces dinámicas nuevas ≤ 12** en total y sombras solo en las luces clave.

## Trabajo en paralelo: 4 agentes, con archivos separados

| # | Agente | Archivos que le pertenecen | Qué hace |
|---|--------|---------------------------|----------|
| 1 | **NPCs** | `scripts/demo/asistente.gd`, nueva carpeta `scripts/npc/` | Cuerpo modular, ropa de época, caras y animaciones procedurales |
| 2 | **Barrio** | `scripts/barrio.gd`, nueva carpeta `scripts/barrio/` | Convertir el suburbio en una población o villa santiaguina |
| 3 | **Atmósfera** | `scripts/ambiente.gd`, `shaders/cielo_noche.gdshader`, `shaders/post_psx.gdshader`, `escenas/entorno/`, `escenas/props/iluminacion.tscn`, nueva carpeta `scripts/atmosfera/` | Cielo, cordillera, smog, partículas y sonido ambiente |
| 4 | **Casa y patio** | `escenas/casa/`, `escenas/patio/`, `escenas/props/detalles.tscn`, `escenas/props/mobiliario.tscn`, nueva carpeta `scripts/props/` | Cocina con vida, un patio chileno y el escenario más armado |

**Nadie toca** `scripts/demo/juego.gd`, `main.tscn`, `hud.gd`, `jugador.gd` ni `psx.gdshader`. Si un agente necesita un enganche en esos archivos, lo deja escrito en su reporte y yo lo integro al final.

### 1. Agente NPCs
- **Cuerpo**: torso, caderas, 2 brazos y 2 piernas como pivotes separados, cabeza, cuello y pelo. Todo con primitivas de pocos lados y el shader PSX.
- **Cara**: ojos y cejas como quads oscuros. Opcional: un atlas pequeño de 64×64 con 4 o 5 caras pixeladas.
- **Ropa de tocata en 2006**: polerón con capucha, chaqueta de mezclilla con parches, polera negra estampada (bandas inventadas, como los flyers), chaqueta de cuero, jockey, gorro de lana, mochila, bototos o zapatillas de lona, pelo largo, chasquilla emo o mohicano. Se arman según una semilla.
- **Animaciones procedurales**: caminar (balanceo de brazos y piernas), estar parado (respira y mira alrededor), bailar en 3 estilos (cabecear, pogo, balancearse), tomar una chela y esperar en la fila (impaciente, mira la hora).
- **Personajes con nombre y aspecto fijo**: el Pato (figura del recuerdo), el Cabro, la Vecina (bata y rulos, se asoma por la ventana) y la banda (baterista y guitarrista visibles en el escenario).
- **Contrato que no puede romperse**: la señal `llego`, `ir_a()`, `caminando()` y las propiedades `bailando`, `especial`, `paciencia`, `velocidad`, `altura`, `color_ropa`, `color_piel`, `color_pelo` e `interactuable`.

### 2. Agente Barrio (el cambio que más se va a notar)
- **Quitar lo gringo**: los buzones, los grifos de película, los garages con portón basculante y el pasto perfecto.
- **Poner lo chileno**: rejas metálicas altas pintadas (verde, burdeo o negro) con portón de fierro; panderetas de concreto; casas pareadas de un piso con ampliaciones de segundo piso hechas a la mala; techos de zinc y de teja; antejardín de tierra o baldosa con maceteros.
- **Objetos que cuentan el lugar**: balones de gas, antenas de TV, tendederos con ropa, un parrón, un palto, la luz de un almacén o botillería en la esquina (letrero pintado a mano y reja con ventanita), un paradero de micro, un teléfono público, rayados y murales en las panderetas, zapatillas colgando de los cables, perros quiltros echados y un auto con funda.
- **Autos de la época** con silueta genérica (sedán chico, citycar, camioneta, furgón) y sin marcas reales.
- Mantener que sea determinista según `semilla`, las colisiones, los `_acometidas` y los cables.

### 3. Agente Atmósfera
- **Cielo**: la silueta de la **cordillera** en el horizonte (este), el cielo naranjo por la contaminación lumínica, pocas estrellas y una luna detrás del smog.
- **Partículas**: polillas en los faroles, humo de la parrilla, vaho y polvo en los focos del escenario, y llovizna opcional para el recuerdo.
- **Sonido ambiente** (procedural como `sintetizador.gd`, pero en un script nuevo): perros que ladran a lo lejos, una micro que pasa, la TV del vecino, una alarma de auto ocasional y grillos. Debe bajar de volumen cuando suena la banda.
- **Post-proceso**: ajustar el tinte noche/atardecer, sumar un *bloom* PSX suave a las luces y probar un leve temblor horizontal de VHS solo en el recuerdo (expuesto como parámetro).
- Usar el **atardecer** de la preparación para mostrar el humo de la parrilla y la luz rasante.

### 4. Agente Casa y patio
- **Cocina**: hervidor, tazas, un calendario de la cuadra, una radio, una mesa con hule, imanes en el refri, un cuadro de la Virgen y una ampolleta pelada colgando.
- **Patio**: parrón sobre parte del patio, tendedero, maceteros de tarros pintados, una bicicleta apoyada, un balón de gas, la parrilla de tambor, cajas de cerveza apiladas y una bandera o lienzo de la banda.
- **Escenario**: alfombra persa gastada, cables enredados por el suelo, pedalera, setlist pegado con cinta y pegatinas en los amplis.
- Agregar más detalle a la fachada de nuestra casa para que se vea desde la calle.

## Antes de lanzar (lo hago yo; unos 15 minutos)
1. **`git init` y un commit base.** Hoy el proyecto **no está en git**: sin eso, 4 agentes a la vez no se pueden revisar ni revertir.
2. **Script de capturas**: `tools/captura.gd` abre el juego sin ventana, pone la cámara en puntos fijos (calle, portón, patio, escenario, cocina), saca un PNG por punto en atardecer y noche, y luego cierra Godot. Así cada agente **ve** lo que hizo, compara antes y después, y revisa la consola por errores.
3. Una carpeta `capturas/antes/` como referencia.

## Después de los agentes (integración, lo hago yo)
- Revisar cada parte por separado (diff y capturas), integrar los enganches en `juego.gd` y `main.tscn`, y conectar la banda y la vecina como NPCs visibles.
- Jugar el demo completo de punta a punta y medir FPS.
- Hacer un commit por cada parte, para poder revertir cualquiera de ellas.

## Costo y riesgos
- Son 4 agentes en paralelo, cada uno con varias iteraciones de captura. Es un uso importante de tokens, pero razonable para este tamaño de trabajo.
- **Riesgo**: editar `.tscn` a mano se rompe con facilidad. Para mitigarlo, los props nuevos se generan **por script** (como `barrio.gd`) en lugar de escribir nodos sueltos en los `.tscn`.
- **Riesgo**: demasiadas luces en Forward+ bajan el rendimiento. Para eso está el presupuesto de luces de arriba.
