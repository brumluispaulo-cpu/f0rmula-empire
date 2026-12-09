#!/usr/bin/env bash
# VIS-LAB-002 — valida a importação dos GLB pelo editor do Godot (ResourceImporterScene)
# num projeto TEMPORÁRIO fora do repositório (renderizador Compatibility), sem
# importar nada no projeto do jogo. Uso:
#   GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tests/experiments/vis_car_models/import_check.sh [saida.json]
set -euo pipefail
GODOT="${GODOT:-godot}"
LAB="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/project.godot" <<'CFG'
config_version=5

[application]
config/name="vis_lab_002_import_check"

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
CFG
cp "$LAB"/glb/*.glb "$TMP/"
cp "$LAB/source/import_check.gd" "$TMP/"
echo "== importação do editor (headless)"
"$GODOT" --headless --path "$TMP" --editor --import --quit 2>&1 | grep -vE "ALSA|^\s*$" || true
ls "$TMP"/*.glb.import > /dev/null
echo "== tamanhos importados (.godot/imported)"
du -b "$TMP"/.godot/imported/* | sort -k2 | awk '{printf "%10d  %s\n", $1, $2}' | sed "s|$TMP/||"
echo "== comparação importado x GLTFDocument"
"$GODOT" --headless --path "$TMP" --script res://import_check.gd 2>&1 | grep -vE "ALSA|^\s*$|audio"
status=${PIPESTATUS[0]}
if [[ -n "$OUT" ]]; then cp "$TMP/import_check.json" "$OUT"; fi
exit "$status"
