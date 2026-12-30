// Prueba la exportación Web en un navegador sin ventana, silenciado y con perfil aparte (CDP).
// Requiere el servidor de tools/play_web.sh en :8000.
//
//   node --experimental-websocket tools/web_check.mjs "wait 12000" "click 360 992" "shot coleccion"
//
// Pasos: wait <ms> · click <x> <y> · drag <n> (arrastra hacia arriba n veces) · reload · shot <nombre>
//        tab <n> (abre o cambia a la pestaña n: otro jugador) · type <texto> ($code = último código de sala)
// Las coordenadas son del juego (720x1280). Capturas y perfil van a build/web_check/ (ignorado por git).
// Otro navegador: BROWSER=chromium node ... · Idioma del navegador: WEB_LANG=en-US node ...
// Un idioma por pestaña (sala mixta): WEB_LANG=es-ES,en-US node ...
import { spawn } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const out = join(dirname(fileURLToPath(import.meta.url)), "..", "build", "web_check");
mkdirSync(out, { recursive: true });
const port = 9333;
const scale = 405 / 720;
// WEB_H=900 simula un móvil alargado: el campo queda centrado, los clics se desplazan igual.
const H = +(process.env.WEB_H ?? 720);
const offY = (H - 720) / 2;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const debug = (path, init) => fetch(`http://127.0.0.1:${port}${path}`, init).then((r) => r.json());

// Un navegador anterior en este puerto respondería en lugar del nuevo sin avisar.
if (await debug("/json/version").catch(() => null)) {
  console.error(`Ya hay un navegador en el puerto ${port}. Ciérralo: pkill -f remote-debugging-port=${port}`);
  process.exit(1);
}

const browser = spawn(process.env.BROWSER ?? "thorium-browser", [
  "--headless=new", "--mute-audio", `--remote-debugging-port=${port}`, `--user-data-dir=${join(out, "perfil")}`,
  "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
  `--window-size=405,${H}`, "--hide-scrollbars", "--no-first-run", "about:blank",
], { stdio: "ignore" });

let failed = false;
try {
  for (let i = 0; i < 40 && !(await debug("/json").catch(() => [])).some((t) => t.type === "page"); i++) await sleep(250);
  console.log("navegador:", (await debug("/json/version")).Browser);

  const logs = [];
  let code = "";   // último código de sala online que imprimió el juego ("$code" en type)
  // Cada pestaña es un jugador: "tab 2" abre o cambia a otra con su propia conexión CDP.
  const langs = (process.env.WEB_LANG ?? "").split(",");
  let opened = 0;
  const openPage = async (target) => {
    const ws = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((ok, ko) => { ws.onopen = ok; ws.onerror = ko; });
    let id = 0;
    const pending = new Map();
    ws.onmessage = (m) => {
      const msg = JSON.parse(m.data);
      if (msg.id) pending.get(msg.id)?.(msg.result ?? msg.error);
      if (msg.method === "Runtime.consoleAPICalled") {
        const text = msg.params.args.map((a) => a.value ?? a.description).join(" ");
        code = text.match(/Sala online creada: (\w{4})/)?.[1] ?? code;
        if (["error", "warning"].includes(msg.params.type)) logs.push(msg.params.type + ": " + text);
      }
      if (msg.method === "Runtime.exceptionThrown") logs.push("exception: " + msg.params.exceptionDetails.text);
    };
    const send = (method, params = {}) => new Promise((r) => { pending.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
    await send("Runtime.enable");
    await send("Page.enable");
    await send("Emulation.setDeviceMetricsOverride", { width: 405, height: H, deviceScaleFactor: 1, mobile: false });
    const lang = langs[Math.min(opened++, langs.length - 1)];
    if (lang) await send("Emulation.setUserAgentOverride", { userAgent: (await debug("/json/version"))["User-Agent"], acceptLanguage: lang });
    const nav = await send("Page.navigate", { url: "http://127.0.0.1:8000/" });
    if (nav.errorText) throw new Error(`no se pudo abrir http://127.0.0.1:8000 (${nav.errorText}). ¿Está sirviendo tools/play_web.sh?`);
    // Una pestaña en segundo plano frena su bucle de juego; todas se pintan como si estuvieran delante.
    await send("Emulation.setFocusEmulationEnabled", { enabled: true });
    return send;
  };
  const tabs = [await openPage((await debug("/json")).find((t) => t.type === "page"))];
  let send = tabs[0];
  const mouse = (type, x, y, extra = {}) => send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1, ...extra });

  for (const step of process.argv.slice(2)) {
    const [cmd, a, b] = step.split(" ");
    if (cmd === "wait") await sleep(+a);
    else if (cmd === "tab") {
      while (tabs.length < +a) tabs.push(await openPage(await debug("/json/new?about:blank", { method: "PUT" })));
      send = tabs[+a - 1];
    } else if (cmd === "type") {
      // Godot lee keydown del lienzo, no texto insertado: una tecla por carácter.
      for (const ch of step.slice(5).replace("$code", code)) {
        const key = { key: ch, text: ch, code: /\d/.test(ch) ? "Digit" + ch : "Key" + ch.toUpperCase(), windowsVirtualKeyCode: ch.toUpperCase().charCodeAt(0) };
        await send("Input.dispatchKeyEvent", { type: "keyDown", ...key });
        await send("Input.dispatchKeyEvent", { type: "keyUp", ...key });
        await sleep(60);
      }
      await sleep(300);
    }
    else if (cmd === "reload") await send("Page.reload");
    else if (cmd === "shot") {
      const { data } = await send("Page.captureScreenshot", { format: "png" });
      writeFileSync(join(out, a + ".png"), Buffer.from(data, "base64"));
    } else if (cmd === "click" || cmd === "hold") {   // hold: mantener pulsado
      await mouse("mousePressed", +a * scale, +b * scale + offY);
      await sleep(cmd === "hold" ? 1200 : 80);
      await mouse("mouseReleased", +a * scale, +b * scale + offY);
      await sleep(500);
    } else if (cmd === "drag") {
      for (let n = 0; n < +a; n++) {
        await mouse("mousePressed", 200, 600);
        for (let y = 600; y >= 200; y -= 20) {
          await mouse("mouseMoved", 200, y, { buttons: 1 });
          await sleep(16);
        }
        await sleep(200);
        await mouse("mouseReleased", 200, 200);
        await sleep(700);
      }
    } else throw new Error("paso desconocido: " + step);
  }
  failed = logs.length > 0;
  console.log(failed ? logs.join("\n") : "consola: sin errores ni advertencias");
  console.log("capturas en", out);
} catch (e) {
  failed = true;
  console.error("FALLO:", e.message);
} finally {
  // También si algo falla: un navegador huérfano sigue jugando y sonando. Se le pide que se cierre él, porque
  // `brave-browser` es un script y kill() solo mataría el script.
  const info = await debug("/json/version").catch(() => null);
  if (info) {
    const ws = new WebSocket(info.webSocketDebuggerUrl);
    await new Promise((end) => { ws.onopen = () => ws.send('{"id":1,"method":"Browser.close"}'); ws.onclose = ws.onerror = end; setTimeout(end, 3000); });
  }
  browser.kill();
}
process.exit(failed ? 1 : 0);
