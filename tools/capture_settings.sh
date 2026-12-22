#!/usr/bin/env bash
# Capturas reais das Configurações e de telas traduzidas (DEV-009).
# Preferências e saves de prévia em user://_test_saves/ (apagados).
# Uso: GODOT=/caminho/godot tools/capture_settings.sh [pasta_saida]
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
shot DEV-009-01-configuracoes-1280x720.png 1280x720 --scenario=settings
shot DEV-009-02-configuracoes-editadas-1600x720.png 1600x720 --base=1600x720 --scenario=settings_edited
shot DEV-009-03-settings-en-grande-rolado-960x540.png 960x540 --base=960x540 --lang=en --text=large --scenario=settings --scroll=end
shot DEV-009-04-falha-ao-gravar-1280x720.png 1280x720 --scenario=settings_failed
shot DEV-009-05-modal-descartar-1920x1080.png 1920x1080 --base=1920x1080 --insets=64,16,32,24 --scenario=settings_discard_modal
shot DEV-009-06-arquivo-recuperado-1440x720.png 1440x720 --base=1440x720 --text=small --scenario=settings_recovered
shot DEV-009-07-menu-en-1280x720.png 1280x720 --lang=en --scenario=menu_session
shot DEV-009-08-inicio-en-1600x720.png 1600x720 --base=1600x720 --lang=en --scenario=home
shot DEV-009-09-criacao-en-grande-960x540.png 960x540 --base=960x540 --lang=en --text=large --scenario=creation_typed
shot DEV-009-10-slots-en-1600x720.png 1600x720 --base=1600x720 --lang=en --scenario=slots_mixed
shot DEV-009-11-versao-desconhecida-so-sessao-1280x720.png 1280x720 --scenario=settings_unknown_temporary
