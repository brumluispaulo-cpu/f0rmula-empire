#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
lab=tests/experiments/vis_corr_001
project=$(mktemp -d)
trap 'rm -rf "$project"' EXIT
git archive d7f0d55 tests/experiments/vis_car_models/glb tests/experiments/vis_car_models/decals | tar -x -C "$project"
git archive 6eccee6 artwork/prod_003_team_symbols/png_256/team_symbol_01_lion_256.png | tar -x -C "$project"
cd "$project"
cat > project.godot <<'GODOT'
config_version=5
[application]
config/name="VIS-CORR-001"
[rendering]
renderer/rendering_method="gl_compatibility"
GODOT
cd -
cp "$lab/pintura.gdshader" "$lab/validar.gd" "$lab/zonas.json" "$project/"
cp -r "$lab/glb" "$lab/masks" "$lab/decals" "$project/"
git show 0c3c14b:artwork/prod_004_liveries/png_1024/livery_06_horizon_mask_rgb_1024.png > "$project/original.png"
cd "$project"
exec_status=0
"${GODOT:-godot}" --path "$project" --resolution 1000x600 --audio-driver Dummy --script validar.gd -- "$@" || exec_status=$?
exit "$exec_status"
