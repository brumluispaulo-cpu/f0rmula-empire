#!/usr/bin/env bash
# Verificação de empacotamento DEV-004 (T10): exporta somente o PCK com o preset
# Android interno, numa cópia temporária do projeto, e lê os catálogos a partir
# do PCK num projeto vazio. Não gera APK, não altera o repositório.
# Uso: GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/verify_catalog_pck.sh
set -euo pipefail
GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/project" "$WORK/mount"
tar -C "$ROOT" --exclude=./.git --exclude=./.godot --exclude=./build -cf - . | tar -C "$WORK/project" -xf -
"$GODOT" --headless --path "$WORK/project" --editor --import --quit >/dev/null 2>&1
"$GODOT" --headless --path "$WORK/project" --export-pack "Android Debug (template, teste rapido)" "$WORK/catalogs.pck" >/dev/null 2>&1
test -s "$WORK/catalogs.pck"
printf '[gd_project]\nconfig_version=5\n' > "$WORK/mount/project.godot"
cp "$ROOT/tools/pck_catalog_check.gd" "$WORK/mount/check.gd"
"$GODOT" --headless --path "$WORK/mount" --script res://check.gd -- "$WORK/catalogs.pck" 2>&1 | grep '^\[pck\]'
exit "${PIPESTATUS[0]}"
