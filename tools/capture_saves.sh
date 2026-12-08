#!/usr/bin/env bash
# Capturas reais das telas de salvamento (DEV-008): slots, estados, modais
# e estado de salvamento. Saves de prévia em user://_test_saves/ (apagados).
# Uso: GODOT=/caminho/godot tools/capture_saves.sh [pasta_saida]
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
shot DEV-008-01-nova-carreira-slots-1280x720.png 1280x720 --scenario=slots_new
shot DEV-008-02-carregar-estados-1600x720.png 1600x720 --base=1600x720 --scenario=slots_mixed
shot DEV-008-03-carregar-estados-rolado-960x540.png 960x540 --base=960x540 --profile=large --scenario=slots_mixed --scroll=end
shot DEV-008-04-slots-cheios-1280x720.png 1280x720 --scenario=slots_full
shot DEV-008-05-criacao-salva-1280x720.png 1280x720 --scenario=creation_saved
shot DEV-008-06-inicio-salvo-1600x720.png 1600x720 --base=1600x720 --scenario=home_saved
shot DEV-008-07-modal-recuperacao-1280x720.png 1280x720 --scenario=recover_modal
shot DEV-008-08-modal-excluir-slot-em-uso-1280x720.png 1280x720 --scenario=delete_active_modal
shot DEV-008-09-menu-ultimo-save-corrompido-1920x1080.png 1920x1080 --base=1920x1080 --insets=64,16,32,24 --scenario=menu_saves
shot DEV-008-10-falha-ao-salvar-1280x720.png 1280x720 --scenario=save_failed
