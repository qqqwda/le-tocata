# Le Tocata

Juego de terror psicológico en primera persona con estética PS1, hecho en **Godot 4.7.2**.

*Santiago de Chile, invierno de 2006.* Nico organiza tocatas en el patio de la casa de su abuela, que se vende en un mes. Pato, su amigo, murió electrocutado en 2001 durante una tocata bajo la lluvia. Esta demo es la **Noche 1** (cerca de una hora): las tareas de la tarde, la llegada de la banda, la once con la abuela y la tocata. Nada ataca: las cosas solo están donde no deberían.

## Inspiración

- **Las tocatas de patio en Santiago:** las tocatas caseras de los 2000, con bandas del barrio, entrada a luca, chelas en el cooler, alargadores remendados y la vecina que amenaza con llamar a los carabineros.
- **Santiago, 2006:**
  - la villa y el pasaje: rejas con "sol", panderetas rayadas, la botillería atendida por la reja, la micro amarilla antes del Transantiago, quiltros, el sopaipillero, la plaza con su multicancha y las animitas;
  - el año de la revolución pingüina, Fotolog y los pokemones;
  - la escena emo y pop-punk chilena de esos años, con bandas como Tronic y Gufi.
- **La casa de la abuela:** las casas chilenas de toda la vida, con hule en la mesa, calefón, cuadros de la Virgen, la once a las nueve y el letrero de SE VENDE en la fachada.
- **El terror psicológico a fuego lento:** nada ataca. El miedo viene de la pérdida y de lo cotidiano que se desordena: una radio que nadie prendió, una figura donde no debería haber nadie, el recuerdo de una noche de lluvia en 2001.
- **El midwest emo:** guitarras limpias en arpegios, canciones sobre amigos y casas que se pierden. La banda del juego, la Jauría, sale de ahí.
- **Los juegos de terror con estética PS1:** gráficos de baja resolución, texturas pixeladas, niebla, luz de color saturada y diálogos en una terminal verde.

## Qué hay en la demo

- **La tarde:** comprar pan, sacar las sillas de la bodega, botar la basura, pegar flyers en los postes y comprar chelas (Baltazar, "la del pueblo"). Las tareas se marcan con flechas verdes que se ven a través de los muros.
- **La banda:** la Jauría llega en la micro amarilla con la batería a cuestas, y hay que entrar sus equipos al escenario y probar sonido.
- **La once** con la abuela, ya de noche.
- **La tocata:** cobrar la entrada en el portón, vender chelas y controlar el ruido. La barra de ruido cambia de color, aparece un cartel de bajar el volumen, la vecina prende la luz y golpea la pandereta, y al tercer reclamo se acaba la noche.
  - **Personajes de la tocata:** la Cata del fotolog, que saca fotos con flash (y en la tuya aparece alguien detrás); una pareja peleando en el pasillo; el Kevin, que se cuela, sale arrancando, lo atropella un auto y se lo lleva la ambulancia; stage dives, pogo y el curao cantando.
  - **Las chelas te las puedes tomar.** Con varias, Nico camina chueco y ve doble.
  - **Si te atropella la micro o un auto,** sales volando.
- **Voces:** todos los diálogos tienen voz en español chileno. Con la banda tocando, los personajes gritan para hacerse oír, según qué tan cerca del escenario estés.
- **El recuerdo** de 2001 y finales que cambian según lo que encontraste en la casa.

## Jugar la demo

Descarga `LeTocata_demo_windows.zip` desde [Releases](../../releases), descomprime y abre `LeTocata.exe`.
Como el ejecutable no está firmado, Windows puede mostrar "Windows protegió su PC": pulsa **Más información → Ejecutar de todas formas**.

**Controles:** WASD caminar · Shift correr · Mouse mirar · E interactuar · Clic izquierdo tomarte una chela (si tienes una en la mano) · E/Espacio avanzar diálogos · 1-3 elegir · Esc pausa.

## Desde el código

Abre la carpeta con Godot 4.7.2 (Forward+) y ejecuta, o usa `jugar.bat`.

- **`tocata.bat`:** entra directo a la tocata, con la tarde y todo lo opcional hecho. Sirve para probar sin jugar la tarde y no toca tus partidas guardadas.
- **Herramientas de prueba y captura:** están en `tools/` y se describen en `CLAUDE.md`.
- **Voces:** se generan con `tools/voces_elevenlabs.py`. Necesitas una clave propia de ElevenLabs en la variable `ELEVENLABS_API_KEY`.

## Licencias

- Código y contenido propio: MIT (ver `LICENSE`).
- Efectos de sonido e instrumentos: grabaciones CC0 / dominio público; las fuentes y autores están en `audio/sfx/LICENCIAS.md` y `audio/instrumentos/LICENCIAS.md`.
- Voces de los diálogos: generadas con [ElevenLabs](https://elevenlabs.io), con voces de su biblioteca. **No son CC0 ni están bajo MIT:** ver `audio/voces/LICENCIAS.md`.
- Las bandas que se nombran en los diálogos (Tronic, Gufi, Los Prisioneros...) son referencias a la época; el juego no usa su música.
