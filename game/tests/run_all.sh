#!/usr/bin/env bash
# Ejecuta todos los tests headless. Un test solo cuenta como aprobado si imprime "OK:".
# (Si un script no compila, Godot no sale con error: espera a --quit-after y devuelve 0.)
cd "$(dirname "$0")/.." || exit 1
fail=0
for t in tests/test_*.gd; do
	out=$(timeout 90 godot --headless --path . --script "$t" --quit-after 300 2>&1)
	if grep -q '^OK:' <<<"$out" && ! grep -q 'SCRIPT ERROR' <<<"$out"; then
		echo "✔ $(basename "$t" .gd): $(grep '^OK:' <<<"$out")"
	else
		echo "✘ $(basename "$t" .gd)"
		grep -E 'FALLO|SCRIPT ERROR|Parse Error' <<<"$out" | head -5 | sed 's/^/    /'
		fail=1
	fi
done
exit $fail
