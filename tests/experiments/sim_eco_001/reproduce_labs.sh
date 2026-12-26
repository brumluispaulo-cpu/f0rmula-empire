#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
delivery="$PWD"
repository=https://github.com/brumluispaulo-cpu/F-rmula-1000-manager.git
sandbox="$(mktemp -d /tmp/sim-eco-repro.XXXXXX)"
git -C "$sandbox" init --quiet
git -C "$sandbox" fetch --depth=1 "$repository" 1cff3aa8c739a1915582a625268d15b18a5e3f9a 9328941581733931ca81aec405ddf4cd8aab3588 44e3d1979f0e8f107b47596d61b4ba8f9a1f318b
git -C "$sandbox" checkout --quiet --detach 1cff3aa8c739a1915582a625268d15b18a5e3f9a
git -C "$sandbox" archive 9328941581733931ca81aec405ddf4cd8aab3588 tests/experiments/economic_balance | tar -x --exclude=evidence -C "$sandbox"
git -C "$sandbox" archive 44e3d1979f0e8f107b47596d61b4ba8f9a1f318b tests/experiments/team_ai | tar -x --exclude=evidence -C "$sandbox"
cp export_labs.gd "$sandbox/tests/experiments/export_labs.gd"
mkdir -p results
export XDG_CACHE_HOME="$sandbox/cache"
export XDG_DATA_HOME="$sandbox/appdata"
export XDG_CONFIG_HOME="$sandbox/config"
godot_bin="${GODOT:-godot}"
"$godot_bin" --headless --path "$sandbox" --script tests/experiments/export_labs.gd -- "$sandbox/lab_data.json"
cmp lab_data.json "$sandbox/lab_data.json"
"$godot_bin" --headless --path "$sandbox" --script tests/experiments/economic_balance/run_lab.gd | tee results/lab003.log
"$godot_bin" --headless --path "$sandbox" --script tests/experiments/team_ai/run_lab.gd | tee results/lab004.log
printf 'Cópia descartável de reprodução: %s\n' "$sandbox"
