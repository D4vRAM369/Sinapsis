#!/usr/bin/env bash
# Exporta antes de servir: nunca arranca silenciosamente una compilación vieja.
# También arranca el relay de salas online en :8090 (el que usa la build por defecto) y lo cierra al salir.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/web
godot --headless --path game --export-release Web ../build/web/index.html
godot --headless --path game --script relay.gd -- --port=8090 &
relay=$!
trap 'kill $relay 2>/dev/null' EXIT
printf '\nAbre http://127.0.0.1:8000 · relay en ws://127.0.0.1:8090 · Ctrl+C para salir\n'
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
