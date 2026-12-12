# Sinapsis · Comandos para iniciar y jugar

## Abrir una terminal en el proyecto

Ejecuta los comandos siguientes desde la raíz de tu copia de Sinapsis, la carpeta que contiene `game/` y `tools/`. Necesitas Godot 4.7.2; para servir la versión web, también Python 3.

```bash
godot --version
python3 --version
```

## Jugar directamente en el ordenador

```bash
godot --path game
```

Para abrir el proyecto en el editor de Godot:

```bash
godot --editor --path game
```

En el editor, pulsa **F6** para ejecutar la escena abierta o **F5** para ejecutar el juego.

## Jugar en el navegador con la exportación existente

```bash
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

Abre <http://127.0.0.1:8000>. Mantén la terminal abierta mientras juegas. Para apagar el servidor, pulsa **Ctrl+C**.

No abras `index.html` con doble clic: la versión web necesita un servidor HTTP. Si el puerto está ocupado, cambia `8000` por `8001` tanto en el comando como en la dirección.

## Regenerar la versión web después de cambiar el juego

Instala las plantillas de exportación de la misma versión que Godot desde **Editor → Administrar plantillas de exportación**. Después:

```bash
mkdir -p build/web
godot --headless --path game --export-release Web ../build/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

La ruta de exportación se resuelve desde `game/`. Si ya tienes el servidor abierto, ejecuta solo los dos primeros comandos en otra terminal y recarga el navegador.

## Controles y objetivo

- Selecciona una carta de la mano inferior y toca o haz clic en tu mitad de la arena para invocarla.
- Empiezas desplegando entre la hendidura central y tu membrana interior. Derribar una enzima rival amplía el despliegue por ese carril hasta delante de la defensa destruida; el carril contrario sigue bloqueado. Al seleccionar carta se resalta la zona válida.
- Necesitas elixir suficiente para pagar el coste de la carta. Recuperas 1 cada 2,2 segundos, hasta un máximo de 10; durante el último minuto recuperas 1 cada 1,1 segundos y aparece «x2». El bot usa las mismas reglas.
- Destruye la compuerta rival para que tus unidades puedan entrar a los receptores de su familia.
- Activa **3 receptores rivales** para ganar. Al terminar los **5 minutos**, gana quien haya activado más; si hay igualdad se conservan campo y unidades durante una **prórroga de 90 segundos**, con elixir doble. Al acabar gana quien tenga más receptores; si siguen iguales, empatan. Activar tres sigue ganando inmediatamente.
- Al terminar una partida, toca la pantalla para jugar otra vez.

## Consultar las cartas

Antes de empezar una batalla, pulsa **Ver cartas** en el menú. La colección muestra las 40 cartas con su arte, coste y rol. Toca cualquiera para abrir su ficha; desliza o desplázate hacia abajo para consultar todas las estadísticas y habilidades.

La vida y el daño se muestran **por unidad**. Recarga y preparación son tiempos distintos: cada golpe necesita ambas fases. La ficha indica el receptor que puede activar la carta; Serpiente no activa ninguno. **Volver a la colección** permite elegir otra carta y **Volver al inicio** regresa al menú. El reloj de cinco minutos solo comienza al pulsar **Jugar**.

**Créditos y licencias**, al pie del menú, muestra la autoría, las licencias del juego y las de Godot y sus componentes.


## Demos visuales

Ocho personajes nuevos contra los ocho originales:

```bash
godot --path game -- --demo
```

Compuerta rival abierta para observar la entrada a los receptores:

```bash
godot --path game -- --demo-gate
```

## Ejecutar todas las pruebas

```bash
bash game/tests/run_all.sh
```

Cada prueba aprobada imprime una línea con `OK:`. Estas pruebas no abren ventana.

## Exportar un APK de pruebas para Android

Guía completa, con requisitos y tabla de fallos: [COMPILAR.md](COMPILAR.md).

Requiere plantillas de exportación, SDK de Android y configuración de firma de depuración en Godot:

```bash
mkdir -p build
godot --headless --path game --export-debug Android ../build/sinapsis-debug.apk
```

Con un teléfono conectado por USB y depuración USB habilitada:

```bash
adb devices
adb install -r build/sinapsis-debug.apk
```

## Si algo falla

- `godot: command not found`: instala Godot o usa la ruta completa al ejecutable.
- Página en blanco o recursos ausentes: comprueba que existe `build/web/index.html` y regenera la exportación web.
- Cambios que no aparecen: recarga la página sin caché con **Ctrl+Shift+R**.
- Sin sonido en navegador: pulsa primero dentro del juego y revisa que la pestaña y el sistema no estén silenciados. La exportación anterior puede no incluir todavía los nuevos efectos.
- Un dispositivo móvil no puede abrir `127.0.0.1` de tu ordenador: esa dirección es solo para jugar en el mismo equipo.

## Exportar y jugar con un solo comando

```bash
bash tools/play_web.sh
```

Pulsa **Jugar** en la pantalla de inicio. El botón **Silenciar** y el deslizador controlan los efectos durante la partida. El navegador habilita el audio después de tu primera interacción.

## Brave: error «WebGL2»

La versión web de Godot necesita WebGL 2. Si Brave muestra que falta:

1. Abre `brave://settings/system` y comprueba la opción de aceleración gráfica. Si la activas, reinicia Brave.
2. Abre `brave://gpu` y revisa si WebGL 2 está disponible. Si sigue deshabilitado, puede depender del controlador gráfico o de la configuración del navegador.
3. Prueba otro navegador con WebGL 2 disponible o usa `godot --path game` para jugar directamente.

El juego no puede habilitar WebGL 2 por sí mismo. No hace falta desactivar Shields para resolver una capacidad gráfica ausente.

Si ves la arena oscura y ningún botón de inicio, regenera la exportación y pulsa **Ctrl+Shift+R**: la primera versión del menú tenía el botón desplazado fuera del área visible.

## APK verificada · 2026-11-10

Se ha generado `build/sinapsis-debug.apk` con Godot 4.7.2, SDK Android y Java 17 instalados. Es una APK de depuración, para ARM64, Android 7.0 (API 24) o posterior; su firma se ha comprobado con `apksigner verify`. No se ha instalado ni jugado en un teléfono en esta sesión.

Para regenerarla desde la raíz del proyecto:

```bash
mkdir -p build
godot --headless --path game --export-debug Android ../build/sinapsis-debug.apk
~/Android/Sdk/build-tools/36.0.0/apksigner verify build/sinapsis-debug.apk
```

En Godot, las rutas de **Editor → Configuración del editor → Exportar → Android** deben apuntar a Java (`/usr/lib/jvm/java-17-openjdk-amd64`) y al SDK (`~/Android/Sdk`). Las plantillas de exportación deben coincidir con Godot. En esta sesión se copiaron solo esas dos rutas a una configuración temporal y se antepuso `XDG_CONFIG_HOME=/tmp/sinapsis-android-config` al comando para no modificar la configuración habitual del editor.

Para instalar por USB, con depuración USB habilitada y el teléfono autorizado:

```bash
adb devices
adb install -r build/sinapsis-debug.apk
```

La instalación es un paso del usuario; no se ha ejecutado aquí. La APK actual contiene el nuevo elixir, territorio, prórroga de 90 segundos y multijugador por Wi-Fi. No es una versión de publicación para Google Play.

## Dos jugadores por Internet

Desde el navegador o Android, abre **Jugar con otra persona**. Una persona pulsa **Crear sala online** y comparte el código de cuatro caracteres. La otra lo escribe y pulsa **Unirse con código**. La primera conexión puede tardar alrededor de un minuto si el servidor de salas estaba inactivo.

## Dos jugadores en la misma Wi-Fi: paso a paso

1. Instala **la misma APK** `build/sinapsis-debug.apk` en los dos teléfonos. La versión actual es ARM64 y requiere Android 7.0 o posterior. Actualizar mediante `adb install -r` conserva los datos de una instalación firmada con la misma clave; no desinstales primero si quieres conservar el progreso.
2. Conecta los dos teléfonos a la misma Wi-Fi. Cada uno abre la app y pulsa **Jugar con otra persona**.
3. En el primero, pulsa **Crear sala Wi-Fi**. La pantalla muestra las IP del dispositivo. Comparte la dirección de la Wi-Fi, por ejemplo `192.168.1.20`.
4. En el segundo, escribe esa IP y pulsa **Unirse por Wi-Fi**. No escribas `127.0.0.1`: en un teléfono esa dirección significa ese propio teléfono.
5. La partida empieza cuando el invitado termina de conectar. Cada jugador ve su propia neurona abajo, su mano y su elixir. No hay bot ni tutorial en esta partida.
6. A los cinco minutos, un empate activa una sola prórroga de 90 s conservando el campo y elixir x2. Tres receptores ganan al instante; al acabar la prórroga se comparan los receptores y un segundo empate es definitivo.
7. **Salir de sala** vuelve al menú. Si alguien se desconecta durante una partida sin resultado, se detiene sin conceder victoria ni monedas. Al terminar normalmente, cada jugador recibe una sola recompensa local; el anfitrión espera confirmación de entrega del resultado antes de cerrar.

Si no conecta: comprobar misma red, misma APK, IP correcta, anfitrión esperando y permiso de red de Android. Una Wi-Fi de invitados puede aislar dispositivos aunque muestre el mismo nombre de red. En escritorio, el juego utiliza UDP en el puerto **24567**. No hace falta abrir puertos del router hacia Internet para jugar dentro de la misma LAN. Si la conexión falla, la pantalla ofrece un mensaje tras unos diez segundos; volver o reintentar.

El permiso `android.permission.INTERNET` se usa también para sockets de la red local. La app no crea cuentas ni envía el progreso a un servicio externo; intercambia mazos, niveles y estado con el anfitrión de la sala. Para jugar desde redes distintas, usa una sala online por código.

## Reproducir las pruebas de red en el ordenador

```bash
bash game/tests/run_all.sh
python3 tools/test_lan.py
```

El primer comando comprueba también el flujo de salas online. Cada prueba aprobada imprime una línea con `OK:`. El segundo inicia dos procesos de Godot aislados, comprueba jugadas de ambos, órdenes inválidas, prórroga, resultado, confirmación y desconexión; usa puertos locales temporales y cierra los procesos. Esta prueba de `loopback` no demuestra conexión entre dos teléfonos ni comportamiento de una Wi-Fi real.
