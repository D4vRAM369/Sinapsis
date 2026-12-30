<p align="right"><a href="README.md">Español</a> · <strong>English</strong></p>

<h1 align="center">
  <img src="docs/capturas/banner.webp" width="100%" alt="Sinapsis, a real-time card game for Web and Android: Miss Dopamine and other characters in a neon synapse">
</h1>

<p align="center"><strong>Break the enemy gate. Activate three receptors. Win the battle.</strong></p>

<p align="center">
  <a href="docs/capturas/trailer-en.mp4"><img src="docs/capturas/trailer-en.webp" width="720" alt="Sinapsis v1.4.0-beta trailer: seven synergies, new welcome, 8-, 12- and 16-card decks, real combat and victory"></a>
  <br>
  <sub><a href="docs/capturas/trailer-en.mp4">Watch the MP4 trailer with sound</a> · v1.4.0-beta · 52 s · 1080p</sub>
</p>

**Sinapsis** is a real-time card strategy game. Build a deck from characters inspired by molecules and neurotransmitters (you start with 40 and win 14 more by playing), fight your way through the enemy defenses and take over their receptors. Play against the bot or challenge someone with a room code.

> **Language:** the game is in English and Spanish. It starts in Spanish if your device is in Spanish and in English otherwise. You can change it in **Settings**. The English text has not been reviewed by a native speaker yet: if something sounds odd, please open an issue.

**[▶ Play now in your browser](https://d4vram.itch.io/sinapsis)** · [Download the Web or Android beta from GitHub](../../releases/latest) · [Controls and rules](#how-to-play) · [Run from source](#from-source)

## What the beta looks like

Open any screenshot to see it full size. They show the Spanish version.

| The arena | The collection | An online room |
| :---: | :---: | :---: |
| <a href="docs/capturas/combate.webp"><img src="docs/capturas/combate.webp" width="220" alt="Battlefield with two neurons, defenses, receptors and the player's hand of cards"></a> | <a href="docs/capturas/coleccion.webp"><img src="docs/capturas/coleccion.webp" width="220" alt="Collection showing the portrait, elixir cost and role of each card"></a> | <a href="docs/capturas/sala.webp"><img src="docs/capturas/sala.webp" width="220" alt="Menu to create an online room or join one with a four-character code"></a> |

## How to play

1. **Deploy.** Pick a card from your hand and tap a highlighted area if you have enough elixir.
2. **Clear the way.** Destroy one of the two enemy enzymes to deploy further forward in that lane. Break the gate so your units can reach the receptors that match their family.
3. **Activate three receptors** to win instantly. If the five minutes run out, whoever has activated more wins. If you are tied, you play 90 seconds of overtime.

Some cards form **synergies** based on how their molecules relate in the brain. There are seven, and the game teaches them after your first match.

In **View cards** you can look up abilities, edit your deck and upgrade cards with the coins you earn by playing. The full details are in the [game manual](COMO_JUGAR.md) (in Spanish).

## How to try it

| Platform | How to start |
| --- | --- |
| **Browser** | Play on [itch.io](https://d4vram.itch.io/sinapsis) with nothing to install. You can also download the beta's Web ZIP, unzip it and serve its folder over HTTP. You need a browser with WebGL 2. |
| **Android** | Download the beta APK and install it on your phone. |
| **Desktop** | Open the project with Godot by following the steps below. |

Downloads are in the [Releases](../../releases/latest) section. To serve the Web ZIP, open a terminal in the folder that contains `index.html`, run `python3 -m http.server 8000` and open <http://127.0.0.1:8000>. You can play against the bot from there. To try rooms locally as well, use `tools/play_web.sh` from the repository.

To challenge someone, go to **Play with someone else**, create an online room and share its four-character code. The first connection can take about a minute if the room server was idle. On Android you can also play over the same Wi‑Fi network.

## From source

You need **Godot 4.7.2**. From the root of the repository:

```bash
godot --headless --path game --import
godot --path game
bash game/tests/run_all.sh
```

To export and test the Web version with its local room server, install the export templates for that same Godot version and use `bash tools/play_web.sh`. See the [build guide](COMPILAR.md) (in Spanish) for Web and Android.

The Godot project lives in `game/`. Cards are defined in `game/cards.gd` and the match is simulated in `game/main.gd`. Code comments are in Spanish; the English text is in `game/i18n/en.po`.

## How it was made

- **Idea and game decisions:** D4vRAM369.
- **Code:** Claude Code (Anthropic).
- **Illustrations and cover art:** Gemini and ChatGPT.
- **Voices, effects and music:** ElevenLabs.

## License

The code is free software under [GPL-3.0](LICENSE). The art, sounds, music and characters are all rights reserved: see [LICENSE-ASSETS.md](LICENSE-ASSETS.md) (in Spanish).
