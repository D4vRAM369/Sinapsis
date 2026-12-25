# COMPILAR · Sinapsis

Todos los comandos se ejecutan desde la raíz del proyecto (`Sinapsis/`). Godot se llama con `--path game` porque el proyecto vive en `game/`; por eso las rutas de salida empiezan por `../build/`.

## Qué necesitas una sola vez

| Pieza | Valor en este equipo | Dónde se configura |
|---|---|---|
| Godot | 4.7.2 (`godot --version`) | — |
| Plantillas de exportación | 4.7.2, la misma versión que Godot | Editor → Administrar plantillas de exportación |
| Java (para Android) | `/usr/lib/jvm/java-17-openjdk-amd64` | Editor → Configuración del editor → Exportar → Android |
| SDK de Android | `~/Android/Sdk` | ídem |
| Clave de depuración | `~/.local/share/godot/keystores/debug.keystore` | ídem (Godot la crea) |
| Python 3 | para servir la Web y `tools/test_lan.py` | — |

Si cambias de equipo, lo primero que falla es lo de esta tabla: plantillas de otra versión o rutas de Java/SDK vacías.

## 1 · Antes de compilar: pruebas

```bash
bash game/tests/run_all.sh
```

Tiene que imprimir `OK:` en las 15 pruebas. Godot sale con 0 aunque un script no compile, así que no te fíes del código de salida: mira que no haya `SCRIPT ERROR`.

Prueba de red con dos procesos reales (anfitrión e invitado en el mismo ordenador):

```bash
python3 tools/test_lan.py
```

## 2 · APK para Android (pruebas)

```bash
mkdir -p build
```

```bash
godot --headless --path game --export-debug Android ../build/sinapsis-debug.apk
```

Comprobar la firma:

```bash
~/Android/Sdk/build-tools/36.0.0/apksigner verify build/sinapsis-debug.apk
```

Sale ARM64, Android 7.0 (API 24) o posterior, objetivo API 36, paquete `io.github.d4vram369.sinapsis`. Unos 32 MB.

### Instalar en el móvil

Con el móvil por USB, la depuración USB activada y el aviso de «¿Permitir depuración?» aceptado en el teléfono:

```bash
adb devices
```

```bash
adb install -r build/sinapsis-debug.apk
```

¿El móvil tiene de verdad la última? Compara las huellas; deben coincidir:

```bash
sha256sum build/sinapsis-debug.apk | cut -c1-16
```

```bash
adb shell sha256sum $(adb shell pm path io.github.d4vram369.sinapsis | head -1 | cut -d: -f2) | cut -c1-16
```

`-r` reemplaza la app y **conserva el progreso**. No desinstales antes. Para jugar por Wi-Fi, la misma APK en los dos móviles (pasos en [COMO_JUGAR.md](COMO_JUGAR.md#dos-jugadores-en-la-misma-wi-fi-paso-a-paso)).

### Enviarla por Telegram u otra app de mensajería

Telegram (Android) guarda los documentos que descarga y, si ya tiene uno con **el mismo nombre y tamaño**, abre esa copia en lugar de la nueva. Todas las APK de depuración pesan casi lo mismo y se llamarían igual: se instalaría una versión vieja sin avisar. Para enviar, compila con el commit en el nombre:

```bash
godot --headless --path game --export-debug Android ../build/sinapsis-$(git rev-parse --short HEAD).apk
```

Tras instalar, compara huellas (arriba) si hay dudas.

### Ver errores del juego en el móvil

```bash
adb logcat -s godot
```

## 3 · Versión Web

Exportar y servir en un paso (exporta siempre antes, para no servir una versión vieja):

```bash
bash tools/play_web.sh
```

Abre `http://127.0.0.1:8000`. Ctrl+C para parar. El script arranca también el relay de salas online en `ws://127.0.0.1:8090` (`game/relay.gd`): abre dos pestañas para jugar una contra otra. A mano, por separado:

```bash
godot --headless --path game --export-release Web ../build/web/index.html
```

```bash
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

No abras `index.html` con doble clic: necesita servidor HTTP. Necesita WebGL 2 (algunos navegadores integrados en otras aplicaciones no lo tienen). La Web no tiene modo LAN: solo contra el bot.

Comprobar sin ventana, con el servidor sirviendo (capturas en `build/web_check/`):

```bash
node --experimental-websocket tools/web_check.mjs "wait 12000" "click 360 992" "shot coleccion"
WEB_LANG=en-US node --experimental-websocket tools/web_check.mjs "wait 12000" "shot inicio_en"   # navegador en inglés
```

## 3b · Release pública: APK firmada con tu clave

Las APK de las secciones anteriores llevan la clave de depuración que Godot crea sola en cada PC. Sirven para probar, pero no identifican al autor: otro PC firmaría con otra clave y Android no dejaría actualizar sin desinstalar. Las releases se firman con la **clave de publicación**.

Crearla (una sola vez; la contraseña la escribes tú):

```bash
mkdir -p ~/.local/share/sinapsis && keytool -genkeypair -keystore ~/.local/share/sinapsis/sinapsis-release.keystore -alias sinapsis -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=D4vRAM369"
chmod 600 ~/.local/share/sinapsis/sinapsis-release.keystore
```

Guarda la contraseña en el gestor de contraseñas y haz copia del `.keystore` fuera del PC. Sin cualquiera de los dos no se puede volver a publicar una actualización con la misma firma.

Exportar la release (pide la contraseña, no la guarda):

```bash
bash tools/exportar_release.sh v1.1.0-beta
```

Deja en `build/release-publica-<versión>/` la APK firmada, el ZIP Web (el que se sube a itch.io) y `SHA256SUMS.txt`. Falla si la APK sale firmada con la clave de depuración. Para comprobarla a mano: `apksigner verify --print-certs` debe mostrar `CN=D4vRAM369`.

## 4 · Si falla

| Mensaje o síntoma | Causa habitual | Arreglo |
|---|---|---|
| `No export template found` | plantillas ausentes o de otra versión | instalar las de 4.7.2 |
| Ruta de Java o SDK no válida | configuración del editor vacía | rellenar las rutas de la tabla de arriba |
| `adb devices` vacío o `unauthorized` | cable solo de carga o aviso sin aceptar | otro cable, aceptar el aviso en el móvil |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | la app instalada se firmó con otra clave | desinstalar (borra el progreso) e instalar |
| Web en blanco | falta `build/web/index.html` | volver a exportar |

## 5 · Lo que todavía no existe

- **AAB para Google Play** (Gradle activado en el preset; la clave de publicación ya existe, sección 3b).
- **Escritorio** (Linux/Windows): `export_presets.cfg` solo tiene presets Android y Web. Mientras tanto, `godot --path game` juega en el ordenador.

`build/` está en `.gitignore`: las APK y la Web exportada no se suben al repositorio.
