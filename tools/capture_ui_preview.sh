#!/usr/bin/env bash
# Gera as capturas reais da vitrine DEV-003 (renderização Compatibility/OpenGL).
# Requer servidor gráfico; em Linux sem tela usa xvfb-run (Mesa llvmpipe).
# Uso: GODOT=/caminho/godot tools/capture_ui_preview.sh [pasta_saida]
set -euo pipefail
GODOT="${GODOT:-godot}"
OUT="${1:-docs/entregas/evidencias}"
cd "$(dirname "$0")/.."
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
RUN=("$GODOT")
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
  RUN=(xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT")
fi
SCENE=res://tests/fixtures/ui_preview/ui_preview.tscn
shot() { # nome resolução args...
  local name="$1" res="$2"; shift 2
  "${RUN[@]}" --path . --rendering-driver opengl3 --resolution "$res" "$SCENE" -- --capture="$OUT/$name" "$@" 2>&1 | grep '^\[preview\]'
}
shot DEV-003-01-largo-normal-1600x720.png 1600x720
shot DEV-003-02-compacto-normal-1280x720.png 1280x720
shot DEV-003-03-compacto-texto-grande-1280x720.png 1280x720 --profile=large
shot DEV-003-04-modal-foco-estados-1280x720.png 1280x720 --dialog
shot DEV-003-05-tabela-grafico-estresse-960x540.png 960x540 --base=960x540 --scroll=table
shot DEV-003-05b-grafico-estresse-960x540.png 960x540 --base=960x540 --scroll=chart
shot DEV-003-06-ingles-longo-safe-area-1600x720.png 1600x720 --lang=en --insets=48,16,24,16
shot DEV-003-07-largo-texto-pequeno-1920x1080.png 1920x1080 --base=1920x1080 --profile=small
shot DEV-003-08-modal-estresse-safe-area-960x540.png 960x540 --base=960x540 --profile=large --lang=en --insets=48,16,24,16 --dialog
