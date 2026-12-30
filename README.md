<p align="right"><strong>Español</strong> · <a href="README-EN.md">English</a></p>

<h1 align="center">
  <img src="docs/capturas/banner.webp" width="100%" alt="Sinapsis, juego de cartas en tiempo real para Web y Android: Miss Dopamina y otros personajes en una sinapsis neuronal de neón">
</h1>

<p align="center"><strong>Rompe la compuerta rival. Activa tres receptores. Gana la batalla.</strong></p>

<p align="center">
  <a href="docs/capturas/trailer-es.mp4"><img src="docs/capturas/trailer-es.webp" width="720" alt="Tráiler de Sinapsis v1.4.0-beta: siete sinergias, nueva bienvenida, mazos de 8, 12 y 16 cartas, combate real y victoria"></a>
  <br>
  <sub><a href="docs/capturas/trailer-es.mp4">Ver el tráiler en MP4 con sonido</a> · v1.4.0-beta · 52 s · 1080p</sub>
</p>

**Sinapsis** es un juego de cartas y estrategia en tiempo real. Construye un mazo con personajes inspirados en moléculas y neurotransmisores (empiezas con 40 y ganas otros 14 jugando), abre paso entre las defensas rivales y conquista sus receptores. Juega contra el bot o reta a alguien con un código de sala.

> **Idioma / Language:** español e inglés. El juego sigue al idioma de tu dispositivo y puedes cambiarlo en Ajustes. [Read this page in English](README-EN.md).

**[▶ Jugar ahora en el navegador](https://d4vram.itch.io/sinapsis)** · [Descargar la beta Web o Android en GitHub](../../releases/latest) · [Controles y reglas](#cómo-se-juega) · [Ejecutar desde el código](#desde-el-código)

## Así se ve la beta

Abre cualquier captura para verla a tamaño completo.

| La arena | La colección | Una sala online |
| :---: | :---: | :---: |
| <a href="docs/capturas/combate.webp"><img src="docs/capturas/combate.webp" width="220" alt="Campo de batalla con dos neuronas, defensas, receptores y la mano de cartas del jugador"></a> | <a href="docs/capturas/coleccion.webp"><img src="docs/capturas/coleccion.webp" width="220" alt="Colección con los retratos, el coste de elixir y el rol de cada carta"></a> | <a href="docs/capturas/sala.webp"><img src="docs/capturas/sala.webp" width="220" alt="Menú para crear una sala online o unirse con un código de cuatro caracteres"></a> |

## Cómo se juega

1. **Despliega.** Elige una carta de tu mano y toca una zona resaltada si tienes elixir suficiente.
2. **Abre paso.** Derriba una de las dos enzimas rivales para desplegar más lejos por ese carril. Rompe la compuerta para que tus unidades puedan alcanzar los receptores compatibles con su familia.
3. **Activa tres receptores** para ganar al instante. Si se agotan los cinco minutos, gana quien haya activado más. Si vais igualados, jugáis 90 segundos de prórroga.

Algunas cartas forman **sinergias** basadas en cómo se relacionan sus moléculas en el cerebro. Hay siete, y el juego te las enseña tras tu primera partida.

En **Ver cartas** puedes consultar habilidades, editar tu mazo y mejorar cartas con las monedas que ganas jugando. Encontrarás los detalles en el [manual de juego](COMO_JUGAR.md).

## Cómo probarlo

| Plataforma | Cómo empezar |
| --- | --- |
| **Navegador** | Juega sin instalar nada en [itch.io](https://d4vram.itch.io/sinapsis). También puedes descargar el ZIP Web de la beta, descomprimirlo y servir su carpeta por HTTP. Necesitas un navegador con WebGL 2. |
| **Android** | Descarga la APK de prueba de la beta e instálala en tu teléfono. |
| **Escritorio** | Abre el proyecto con Godot siguiendo los pasos de abajo. |

Las descargas están en la sección **Releases** del repositorio. Para servir el ZIP Web, abre una terminal en la carpeta que contiene `index.html`, ejecuta `python3 -m http.server 8000` y abre <http://127.0.0.1:8000>. Puedes jugar contra el bot desde ahí. Para probar también las salas en local, usa `tools/play_web.sh` desde el repositorio.

Para retar a alguien, entra en **Jugar con otra persona**, crea una sala online y comparte su código de cuatro caracteres. La primera conexión puede tardar alrededor de un minuto si el servidor de salas estaba inactivo. Android también permite jugar en la misma red Wi‑Fi.

## Desde el código

Necesitas **Godot 4.7.2**. Desde la raíz del repositorio:

```bash
godot --headless --path game --import
godot --path game
bash game/tests/run_all.sh
```

Para exportar y probar la Web con su servidor de salas local, instala las plantillas de exportación de esa misma versión de Godot y usa `bash tools/play_web.sh`. Consulta la [guía de compilación](COMPILAR.md) para Web y Android.

El proyecto Godot vive en `game/`. Las cartas se definen en `game/cards.gd` y la partida se simula en `game/main.gd`.

## Cómo se ha hecho

- **Idea y decisiones de juego:** D4vRAM369.
- **Código:** Claude Code (Anthropic).
- **Ilustraciones y portada:** Gemini y ChatGPT.
- **Voces, efectos y música:** ElevenLabs.

## Licencia

El código es software libre bajo [GPL-3.0](LICENSE). El arte, los sonidos, la música y los personajes tienen todos los derechos reservados: consulta [LICENSE-ASSETS.md](LICENSE-ASSETS.md).
