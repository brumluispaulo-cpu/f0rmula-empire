#!/usr/bin/env bash
# Importa o projeto e executa o smoke test headless do DEV-001.
# Uso: GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/run_smoke.sh
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
"$GODOT" --version
"$GODOT" --headless --path . --editor --import --quit
"$GODOT" --headless --path . --script res://tests/smoke/bootstrap_test.gd
