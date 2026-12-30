# Sinapsis · Cómo jugar

La primera parte es para jugar: reglas, cartas y partidas entre dos personas. La segunda, para ejecutar el juego desde el código.

## Controles y objetivo

- Selecciona una carta de la mano inferior y toca o haz clic en tu mitad de la arena para invocarla.
- **Cambiar una carta:** tócala y pulsa el botón «Cambiar» que aparece en la propia carta. Entra la que se ve en «Sig.». Es gratis y vuelve a estar disponible a los 10 segundos; el botón muestra cuánto falta. En la partida guiada se activa tras jugar la primera carta.
- Empiezas desplegando entre la hendidura central y tu membrana interior. Derribar una enzima rival amplía el despliegue por ese carril hasta delante de la defensa destruida; el carril contrario sigue bloqueado. Al seleccionar carta se resalta la zona válida.
- Necesitas elixir suficiente para pagar el coste de la carta. Recuperas 1 cada 2,2 segundos, hasta un máximo de 10; durante el último minuto recuperas 1 cada 1,1 segundos y aparece «x2». El bot usa las mismas reglas.
- Destruye la compuerta rival para que tus unidades puedan entrar a los receptores de su familia.
- Activa **3 receptores rivales** para ganar. Al terminar los **5 minutos**, gana quien haya activado más; si hay igualdad se conservan campo y unidades durante una **prórroga de 90 segundos**, con elixir doble. Al acabar gana quien tenga más receptores; si siguen iguales, empatan. Activar tres sigue ganando inmediatamente.
- **Cartas nuevas:** empiezas con 40. Las otras 14 se consiguen ganando: una cada 2 victorias, de la más barata a la más cara. En «Ver cartas» salen en silueta, con las victorias que faltan.
- **Bandos:** lo tuyo es azul y lo del rival, rojo: contorno de los personajes, vida, defensas y marcador.
- **Gas:** Óxido Nítrico y Anandanamius aparecen ante la compuerta rival medio transparentes. Durante 2 segundos nadie puede apuntarles, y ellos sí atacan. Óxido Nítrico no activa receptores hasta que deja de ser gas.

El botón **⏸** detiene la partida contra el bot. Dentro están el volumen de los efectos (a cero, silencio), la música y **Abandonar partida**, que cuenta como derrota y no da monedas. En Android, Atrás abre y cierra la pausa. En el navegador, el audio se habilita después de tu primera interacción.

Al terminar ves la carta que más influyó: la tuya si ganas, la rival que te frenó si pierdes. **Jugar otra vez** empieza otra partida con el mismo mazo y **Volver al inicio** sale al menú. Un toque salta la animación.

## Sinergias

Dos cartas pueden ayudarse o frenarse: eso es una sinergia. Tras tu primera partida, el juego te enseña las siete, y la primera la haces tú. La primera vez que consigas cada una en cada partida contra el bot, un cartel te dirá cuál es. Para repasarlas: **Ajustes › Cómo se juega**, o **Sinergias** en el menú.

¿Ves un dato científico que corregir? En **Cómo se juega** hay un botón para avisar en GitHub.

## Consultar las cartas

Antes de empezar una batalla, pulsa **Ver cartas** en el menú. La colección muestra las 54 cartas en dos columnas: coste arriba a la izquierda, siglas del receptor arriba a la derecha, dibujo, nombre, función, nivel y marco turquesa con **✓ En tu mazo** si la llevas. Toca cualquiera para abrir su ficha; desliza o desplázate hacia abajo para consultar todas las estadísticas y habilidades.

Para montar el mazo, entra en la pestaña **Mazos** de la misma pantalla. Elige **8**, **12** o **16 cartas**, o **Todas**. Arriba ves tu mazo y sus huecos libres. Toca una carta para añadirla y mantenla pulsada para quitarla. Cada tamaño recuerda su propio mazo y se juega con el que dejes elegido. Puedes salir con huecos libres, pero necesitas al menos 8 cartas.

La vida y el daño se muestran **por unidad**. Recarga y preparación son tiempos distintos: cada golpe necesita ambas fases. La ficha indica el receptor que puede activar la carta; Serpiente no activa ninguno. **‹ Colección** permite elegir otra carta y **‹ Inicio** regresa al menú. El reloj de cinco minutos solo comienza al pulsar **Jugar**.

Abre **Ajustes** para elegir el idioma, o para entrar en **Copia de seguridad** y **Créditos y licencias**. Esta última página muestra la autoría, las licencias del juego y las de Godot y sus componentes.

## Dos jugadores por Internet

Desde el navegador o Android, abre **Jugar con otra persona**. Una persona pulsa **Crear sala** y comparte el código de cuatro caracteres. La otra lo escribe y pulsa **Unirse**. La primera conexión puede tardar alrededor de un minuto si el servidor de salas estaba inactivo.

## Dos jugadores en la misma Wi-Fi: paso a paso

1. Instala **la misma versión** de la APK en los dos teléfonos (ARM64, Android 7.0 o posterior).
2. Conecta los dos teléfonos a la misma Wi-Fi. Cada uno abre la app y pulsa **Jugar con otra persona**.
3. En los dos, toca la pestaña **Misma Wi-Fi**. En el primero, pulsa **Crear sala Wi-Fi**. La pantalla muestra las IP del dispositivo. Comparte la dirección de la Wi-Fi, por ejemplo `192.168.1.20`.
4. En el segundo, escribe esa IP y pulsa **Unirse por Wi-Fi**. No escribas `127.0.0.1`: en un teléfono esa dirección significa ese propio teléfono.
5. La partida empieza cuando el invitado termina de conectar. Cada jugador ve su propia neurona abajo, su mano y su elixir. No hay bot ni tutorial en esta partida.
6. A los cinco minutos, un empate activa una sola prórroga de 90 s conservando el campo y elixir x2. Tres receptores ganan al instante; al acabar la prórroga se comparan los receptores y un segundo empate es definitivo.
7. En el menú **⏸**, **Salir de sala** vuelve al inicio. En una sala, la partida no se detiene mientras miras ese menú. Si alguien se desconecta durante una partida sin resultado, se detiene sin conceder victoria ni monedas. Al terminar normalmente, cada jugador recibe una sola recompensa local; el anfitrión espera confirmación de entrega del resultado antes de cerrar.

Si no conecta: comprobar misma red, misma versión, IP correcta, anfitrión esperando y permiso de red de Android. Una Wi-Fi de invitados puede aislar dispositivos aunque muestre el mismo nombre de red. En escritorio, el juego utiliza UDP en el puerto **24567**. No hace falta abrir puertos del router hacia Internet para jugar dentro de la misma LAN. Si la conexión falla, la pantalla ofrece un mensaje tras unos diez segundos; volver o reintentar.

El permiso `android.permission.INTERNET` se usa también para sockets de la red local. La app no crea cuentas ni envía el progreso a un servicio externo; intercambia mazos, niveles y estado con el anfitrión de la sala. Para jugar desde redes distintas, usa una sala online por código.

## Si algo falla

- Página en blanco o recursos ausentes en el navegador: la versión web necesita un servidor HTTP; no abras `index.html` con doble clic.
- Cambios que no aparecen: recarga la página sin caché con **Ctrl+Shift+R**.
- Sin sonido en navegador: pulsa primero dentro del juego y revisa que la pestaña y el sistema no estén silenciados.
- Un dispositivo móvil no puede abrir `127.0.0.1` de tu ordenador: esa dirección es solo para jugar en el mismo equipo.

### Error «WebGL2» (por ejemplo, en Brave)

La versión web de Godot necesita WebGL 2 y el juego no puede habilitarlo por sí mismo. Si el navegador muestra que falta:

1. Comprueba que la aceleración gráfica está activada en la configuración del navegador (en Brave, `brave://settings/system`) y reinícialo.
2. Revisa si WebGL 2 está disponible (en Brave, `brave://gpu`). Si sigue deshabilitado, puede depender del controlador gráfico.
3. Prueba otro navegador con WebGL 2 o juega en el ordenador con `godot --path game`.

Navegadores probados en los que funciona por defecto: Firefox, Thorium y Vivaldi.

---

# Ejecutar desde el código

Ejecuta los comandos desde la raíz de tu copia de Sinapsis, la carpeta que contiene `game/` y `tools/`. Necesitas Godot 4.7.2; para servir la versión web, también Python 3. Si no tienes `godot` en el PATH, usa la ruta completa al ejecutable.

## Jugar en el ordenador

```bash
godot --path game
```

Para abrir el proyecto en el editor de Godot:

```bash
godot --editor --path game
```

En el editor, pulsa **F6** para ejecutar la escena abierta o **F5** para ejecutar el juego.

## Jugar en el navegador

Instala las plantillas de exportación de la misma versión que Godot desde **Editor → Administrar plantillas de exportación**. Después, con un solo comando:

```bash
bash tools/play_web.sh
```

Exporta a `build/web`, sirve el juego en <http://127.0.0.1:8000> y arranca el servidor de salas local. A mano, sin salas:

```bash
mkdir -p build/web
godot --headless --path game --export-release Web ../build/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

La ruta de exportación se resuelve desde `game/`. Mantén la terminal abierta mientras juegas y pulsa **Ctrl+C** para apagar el servidor. Si el puerto está ocupado, cambia `8000` por `8001` en el comando y en la dirección.

## Demos visuales

Ocho personajes nuevos contra los ocho originales:

```bash
godot --path game -- --demo
```

Compuerta rival abierta para observar la entrada a los receptores:

```bash
godot --path game -- --demo-gate
```

## Ejecutar las pruebas

```bash
bash game/tests/run_all.sh
python3 tools/test_lan.py
```

Las pruebas no abren ventana y cada una aprobada imprime una línea con `OK:`. El primer comando comprueba también el flujo de salas online. El segundo inicia dos procesos de Godot aislados, comprueba jugadas de ambos, órdenes inválidas, prórroga, resultado, confirmación y desconexión; usa puertos locales temporales y cierra los procesos. Esta prueba de `loopback` no demuestra conexión entre dos teléfonos ni comportamiento de una Wi-Fi real.

## Exportar un APK de pruebas para Android

Guía completa, con requisitos, instalación por USB y tabla de fallos: [COMPILAR.md](COMPILAR.md).
El primer comando comprueba también el flujo de salas online. Cada prueba aprobada imprime una línea con `OK:`. El segundo inicia dos procesos de Godot aislados, comprueba jugadas de ambos, órdenes inválidas, prórroga, resultado, confirmación y desconexión; usa puertos locales temporales y cierra los procesos. Esta prueba de `loopback` no demuestra conexión entre dos teléfonos ni comportamiento de una Wi-Fi real.

## Practicar receptores

Pulsa **Practicar** en el inicio o al terminar una partida contra el bot. Primero tienes que activar el receptor DA. Toca cada carta para comparar sus siglas con las del receptor y pulsa **Desplegar** cuando hayas decidido. Puedes repetir la jugada. En **Ahora defiéndelo** cambias de lado y eliges a qué unidad interceptar. Después puedes leer **¿Y en el cerebro?** o volver a la pantalla de origen.

Durante una batalla, seleccionar una carta de familia compatible resalta los receptores rivales libres con un anillo y las mismas siglas. Para alcanzarlos sigue siendo necesario abrir la compuerta.

Al seleccionar una carta, compara sus siglas y su color con los del receptor resaltado. Si terminaste una partida contra el bot con la compuerta rival abierta y ningún receptor activado, verás **Probar la jugada** para practicar esa decisión.

## Revancha con una carta cambiada

Después de una partida contra el bot, pulsa **Cambiar una carta**. Toca la carta que sale, después la que entra, y pulsa **Jugar revancha** para repetir contra el mismo rival. Si te equivocas, toca uno de los dos huecos de arriba y elige otra. Este cambio sirve para comparar dos estrategias durante la revancha; tu mazo guardado sigue disponible para otras partidas.

## Conoce tus defensas

En el menú, abre **Conoce tus defensas** para leer qué representan MAO y COMT y qué hace la compuerta en el juego. Ahí puedes gastar monedas para subir las tres defensas juntas. También puedes hacerlo desde el botón de mejora del menú. Cada nivel aumenta un 10 % su vida y daño.
