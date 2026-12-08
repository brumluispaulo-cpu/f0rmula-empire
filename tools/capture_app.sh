#!/usr/bin/env bash
# Capturas reais do menu, navegação e painel Início (DEV-007), renderização
# Compatibility/OpenGL. Em Linux sem tela usa xvfb-run (Mesa llvmpipe).
# Uso: GODOT=/caminho/godot tools/capture_app.sh [pasta_saida]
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
SCENE=res://tests/fixtures/app_preview/app_preview.tscn
shot() { # nome resolução args...
  local name="$1" res="$2"; shift 2
  "${RUN[@]}" --path . --rendering-driver opengl3 --resolution "$res" "$SCENE" -- --capture="$OUT/$name" "$@" 2>&1 | grep '^\[preview\]'
}
shot DEV-007-01-menu-vazio-1280x720.png 1280x720 --scenario=menu_empty
shot DEV-007-02-menu-compacto-texto-grande-960x540.png 960x540 --base=960x540 --profile=large --scenario=menu_empty
shot DEV-007-03-criacao-nome-digitado-1280x720.png 1280x720 --scenario=creation_typed
shot DEV-007-04-inicio-largo-1600x720.png 1600x720 --base=1600x720 --scenario=home
shot DEV-007-05-inicio-areas-futuras-1280x720.png 1280x720 --scenario=home --scroll=end
shot DEV-007-06-menu-com-sessao-1280x720.png 1280x720 --scenario=menu_session
shot DEV-007-07-modal-perda-1280x720.png 1280x720 --scenario=discard_modal
shot DEV-007-08-falha-leitura-inicio-1280x720.png 1280x720 --scenario=home_failure
shot DEV-007-09-creditos-1600x720.png 1600x720 --base=1600x720 --scenario=credits
shot DEV-007-10-inicio-1920x1080-safe-area.png 1920x1080 --base=1920x1080 --insets=64,16,32,24 --scenario=home
