#!/usr/bin/env bash
# Capturas reais da tela de criação da equipe (DEV-006), renderização
# Compatibility/OpenGL. Em Linux sem tela usa xvfb-run (Mesa llvmpipe).
# Uso: GODOT=/caminho/godot tools/capture_team_creation.sh [pasta_saida]
set -euo pipefail
GODOT="${GODOT:-godot}"
OUT="${1:-docs/entregas/evidencias}"
cd "$(dirname "$0")/.."
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
RUN=("$GODOT")
if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null; then
  RUN=(xvfb-run -a -s "-screen 0 2400x1080x24" "$GODOT")
fi
SCENE=res://tests/fixtures/team_creation_preview/team_creation_preview.tscn
shot() { # nome resolução args...
  local name="$1" res="$2"; shift 2
  "${RUN[@]}" --path . --rendering-driver opengl3 --resolution "$res" "$SCENE" -- --capture="$OUT/$name" "$@" 2>&1 | grep '^\[preview\]'
}
shot DEV-006-01-identidade-largo-1600x720.png 1600x720 --base=1600x720 --scenario=identity_filled
shot DEV-006-02-identidade-vazia-compacto-1280x720.png 1280x720 --scenario=identity_empty
shot DEV-006-03-investidor-1280x720.png 1280x720 --scenario=investor
shot DEV-006-04-infraestrutura-orcamento-1600x720.png 1600x720 --base=1600x720 --scenario=infrastructure
shot DEV-006-05-resumo-incompleto-960x540.png 960x540 --base=960x540 --scenario=summary_incomplete --scroll=end
shot DEV-006-06-resumo-nome-longo-contraste-1280x720.png 1280x720 --scenario=summary_long_name --scroll=end
shot DEV-006-07-confirmacao-1280x720.png 1280x720 --scenario=confirm_dialog
shot DEV-006-08-equipe-criada-1280x720.png 1280x720 --scenario=created
shot DEV-006-09-texto-grande-960x540.png 960x540 --base=960x540 --profile=large --scenario=summary_ready --scroll=end
shot DEV-006-10-limpar-safe-area-1600x720.png 1600x720 --base=1600x720 --insets=48,16,24,16 --scenario=clear_dialog
shot DEV-006-11-nome-sem-conteudo-visivel-1280x720.png 1280x720 --scenario=name_rejected
shot DEV-006-12-falha-atualizacao-recuperavel-1280x720.png 1280x720 --scenario=refresh_failed
# BUG-COR-02 (0.1.1): amostras de cor e campo #RRGGBB avançado.
shot BUG-COR-02-01-amostras-1280x720.png 1280x720 --scenario=colors_swatches --scroll=colors
shot BUG-COR-02-02-amostras-compacto-960x540.png 960x540 --base=960x540 --scenario=colors_swatches --scroll=colors
shot BUG-COR-02-03-avancado-erro-tamanho-1280x720.png 1280x720 --scenario=colors_advanced_length --scroll=colors
shot BUG-COR-02-04-amostras-texto-grande-960x540.png 960x540 --base=960x540 --profile=large --scenario=colors_swatches --scroll=colors
# UX-UI-04: barra de rolagem vertical com área de toque de 48.
shot UX-UI-04-01-rolagem-compacto-960x540.png 960x540 --base=960x540 --scenario=identity_empty
shot UX-UI-04-02-rolagem-texto-grande-960x540.png 960x540 --base=960x540 --profile=large --scenario=colors_swatches --scroll=colors
shot UX-UI-04-03-rolagem-1280x720.png 1280x720 --scenario=colors_swatches --scroll=colors
# UX-UI-04 (parecer AUD-UX-UI-04): área de toque ≥ 48 dp pela densidade e escala.
shot UX-UI-04-04-1920x1080-480dpi.png 1920x1080 --dpi=480 --scenario=colors_swatches --scroll=colors
shot UX-UI-04-05-2400x1080-480dpi-texto-grande.png 2400x1080 --dpi=480 --profile=large --scenario=colors_swatches --scroll=colors
shot UX-UI-04-06-960x540-480dpi-texto-grande.png 960x540 --base=960x540 --dpi=480 --profile=large --scenario=colors_swatches --scroll=colors
