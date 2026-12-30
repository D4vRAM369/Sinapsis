#!/usr/bin/env bash
# Exporta una release: APK firmada con la clave de publicación y ZIP de la Web.
# Uso: bash tools/exportar_release.sh v1.1.0-beta
# La contraseña de la clave se pide al ejecutar y no se guarda en ningún archivo.
# Busca sinapsis-release.keystore en ~/.local/share/sinapsis, ~/keystore y ~ (en ese orden); alias «sinapsis».
# Otra ruta o alias: SINAPSIS_KEYSTORE=/ruta SINAPSIS_ALIAS=alias bash tools/exportar_release.sh ...
set -euo pipefail
cd "$(dirname "$0")/.."

TAG="${1:?Uso: bash tools/exportar_release.sh vX.Y.Z-beta}"
KEYSTORE="${SINAPSIS_KEYSTORE:-}"
for dir in "$HOME/.local/share/sinapsis" "$HOME/keystore" "$HOME"; do
  [ -z "$KEYSTORE" ] && [ -f "$dir/sinapsis-release.keystore" ] && KEYSTORE="$dir/sinapsis-release.keystore"
done
ALIAS="${SINAPSIS_ALIAS:-sinapsis}"
OUT="build/release-publica-$TAG"
APKSIGNER="$(ls "$HOME"/Android/Sdk/build-tools/*/apksigner | sort -V | tail -1)"

[ -f "$KEYSTORE" ] || { echo "No encuentro la clave ${KEYSTORE:-sinapsis-release.keystore}. Indica dónde está con SINAPSIS_KEYSTORE=/ruta"; exit 1; }
echo "Clave: $KEYSTORE"
read -rsp "Contraseña de la clave de publicación: " PASS; echo

rm -rf "$OUT" build/web_release && mkdir -p "$OUT" build/web_release
GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE" \
GODOT_ANDROID_KEYSTORE_RELEASE_USER="$ALIAS" \
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$PASS" \
  godot --headless --path game --export-release Android "../$OUT/Sinapsis-$TAG-Android.apk"
unset PASS
godot --headless --path game --export-release Web ../build/web_release/index.html
(cd build/web_release && zip -qr "../../$OUT/Sinapsis-$TAG-Web.zip" .)
rm -f "$OUT"/*.idsig

# La APK solo vale si está firmada con la clave de publicación, no con la de depuración.
"$APKSIGNER" verify --print-certs "$OUT/Sinapsis-$TAG-Android.apk" | grep -E 'certificate (DN|SHA-256)'
if "$APKSIGNER" verify --print-certs "$OUT/Sinapsis-$TAG-Android.apk" | grep -q 'CN=Android Debug'; then
  echo "FALLO: la APK está firmada con la clave de depuración"; exit 1
fi
(cd "$OUT" && sha256sum *.apk *.zip > SHA256SUMS.txt && cat SHA256SUMS.txt)
echo "OK: release en $OUT"
