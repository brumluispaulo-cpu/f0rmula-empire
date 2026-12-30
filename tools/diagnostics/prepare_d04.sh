#!/usr/bin/env bash
# DEV-026A §4.11 — prepara, SEM gerar APK, o projeto do teste da D-04: uma cópia
# com a tela de diagnóstico no lugar do jogo, outro nome e outro pacote, para
# conviver com o jogo instalado sem alcançar os saves dele. Confere a cópia
# exportando só o PCK e medindo o save leve uma vez, sem tela.
#
# Compilar e instalar exigem autorização específica do criador. Autorizado, o
# passo seguinte é DIR_NOVO/tools/android/build_android_apk.sh, ainda não provado
# com esta cópia.
#
# Uso: GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/diagnostics/prepare_d04.sh DIR_NOVO
# Saída: 0 = preparado e conferido; 1 = falha; 2 = uso.
set -euo pipefail
GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd -P)"
PACKAGE="com.motorsportempire.manager"
LIMIT="${D04_STEP_TIMEOUT:-300}"
fail() { echo "[d04] FALHA: $1"; [ -f "${2:-}" ] && cat "$2"; exit 1; }

[ $# -eq 1 ] || { echo "[d04] uso: $0 DIR_NOVO"; exit 2; }
OUT="$(realpath -m -- "$1")"
[ ! -e "$OUT" ] || { echo "[d04] a pasta já existe: $OUT"; exit 2; }
case "$OUT/" in "$ROOT"/*) echo "[d04] a pasta não pode ficar no repositório"; exit 2 ;; esac

mkdir -p "$OUT"
tar -C "$ROOT" --exclude=./.git --exclude=./.godot --exclude=./build --exclude=./android --exclude=./tests --exclude=./docs -cf - . \
	| tar -C "$OUT" -xf -
{
	git -C "$ROOT" rev-parse HEAD 2>/dev/null || echo desconhecido
	[ -z "$(git -C "$ROOT" status --porcelain 2>/dev/null)" ] && echo "árvore limpa" || echo "árvore com mudanças"
} >"$OUT/D04-ORIGEM.txt"

# edit ARQUIVO VEZES TRECHO NOVO — texto literal; a contagem tem de bater.
edit() {
	local n
	n="$(grep -cF -- "$3" "$OUT/$1" || true)"
	[ "$n" = "$2" ] || fail "$1: \"$3\" aparece em $n linhas, esperadas $2"
	sed -i "s|$(printf '%s' "$3" | sed 's/[][\\.*^$|]/\\&/g')|$4|" "$OUT/$1"
}
edit project.godot 1 'run/main_scene="res://ui/composition/app_root.tscn"' 'run/main_scene="res://tools/diagnostics/d04_screen.tscn"'
edit project.godot 1 'config/name="Motorsport Empire"' 'config/name="ME Diagnostico D-04"'
edit export_presets.cfg 2 'tools/*, ' 'tools/android/*, tools/benchmark/*, tools/art/*, tools/diagnostics/run_save_benchmark.gd, '
edit export_presets.cfg 2 "package/unique_name=\"$PACKAGE\"" "package/unique_name=\"$PACKAGE.diagnostico\""
edit export_presets.cfg 2 'package/name="Motorsport Empire"' 'package/name="ME Diagnostico D-04"'
edit tools/android/android_common.sh 1 "F1000_PACKAGE=\"$PACKAGE\"" "F1000_PACKAGE=\"$PACKAGE.diagnostico\""
find "$OUT/tools" -mindepth 1 -maxdepth 1 -type f -delete  # as outras ferramentas não vão no pacote

# Conferência: importa, exporta só o PCK e mede uma vez, com pasta de usuário própria.
CHECK="$(mktemp -d)"
trap 'rm -rf "$CHECK"' EXIT
run() { timeout --kill-after=10 "$LIMIT" "$GODOT" --headless "$@"; }
run --path "$OUT" --editor --import --quit >"$CHECK/import.log" 2>&1 || fail "importação" "$CHECK/import.log"
run --path "$OUT" --export-pack "Android Debug (Gradle, API 29)" "$CHECK/d04.pck" >"$CHECK/export.log" 2>&1 || fail "export-pack" "$CHECK/export.log"
[ -s "$CHECK/d04.pck" ] || fail "nenhum PCK" "$CHECK/export.log"
XDG_DATA_HOME="$CHECK/data" run --main-pack "$CHECK/d04.pck" -- auto >"$CHECK/run.log" 2>&1 || fail "execução do pacote" "$CHECK/run.log"
grep -q "SCRIPT ERROR" "$CHECK/run.log" && fail "erro na execução do pacote" "$CHECK/run.log"
grep -q "^\[d04\] Pronto\.$" "$CHECK/run.log" || fail "a medição não terminou" "$CHECK/run.log"
[ -z "$(find "$CHECK/data" -name careers -print)" ] || fail "criou a pasta das carreiras"
[ -z "$(find "$CHECK/data" -name '*.f1s' -print)" ] || fail "deixou saves no disco"
grep '^\[d04\]' "$CHECK/run.log"
echo "[d04] projeto preparado em $OUT (nenhum APK gerado)"
