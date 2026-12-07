#!/usr/bin/env bash
# TEC-001 — verificação de um APK Android do Fórmula 1000.
# Confere, com as ferramentas oficiais do SDK (aapt2, apksigner):
#   integridade do ZIP; assinatura (apksigner verify); pacote; minSdk 29;
#   targetSdk; somente arm64-v8a; nenhuma uses-permission; atividade principal
#   em paisagem; OpenGL ES 3.0 (Compatibility); tamanho ≤ 250 MB; SHA-256;
#   os dez arquivos de catálogo idênticos aos do repositório; e lê os catálogos
#   de dentro do APK com o leitor de produção (tools/pck_catalog_check.gd):
#   92 registros. Não altera o APK nem o repositório.
#
# Uso: tools/android/verify_android_apk.sh ARQUIVO.apk [--expect-sha256 HEX]
# Variáveis: ANDROID_SDK_ROOT, GODOT (para a leitura dos catálogos),
#   F1000_VERIFY_TIMEOUT (s, padrão 300).
# Saída: 0 = APK conforme; 1 = não conforme ou ferramenta ausente; 2 = uso.
# Última linha: "[android-apk] RESULTADO: CONFORME|NAO CONFORME".
set -uo pipefail
# shellcheck source=tools/android/android_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/android_common.sh"

TAG="android-apk"
usage() { echo "[$TAG] uso: $0 ARQUIVO.apk [--expect-sha256 HEX]"; exit 2; }
[ $# -ge 1 ] || usage
APK="$1"; shift
EXPECT_SHA=""
while [ $# -gt 0 ]; do
	case "$1" in
		--expect-sha256) [ $# -ge 2 ] || usage; EXPECT_SHA="$2"; shift 2 ;;
		*) usage ;;
	esac
done
LIMIT="${F1000_VERIFY_TIMEOUT:-300}"
BT="$ANDROID_SDK_ROOT/build-tools/$F1000_BUILD_TOOLS"
FAILS=0
ok() { f1000_report "$TAG" OK "$1" "$2"; }
bad() { f1000_report "$TAG" FALHA "$1" "$2"; FAILS=$((FAILS + 1)); }
finish() {
	if [ "$FAILS" -eq 0 ]; then echo "[$TAG] RESULTADO: CONFORME"; exit 0; fi
	echo "[$TAG] RESULTADO: NAO CONFORME ($FAILS falha(s))"; exit 1
}

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# 1. Arquivo e ferramentas -------------------------------------------------------
[ -f "$APK" ] || { bad "arquivo" "inexistente: $(printf '%s' "$APK" | f1000_sanitize)"; finish; }
for t in aapt2 apksigner; do
	[ -x "$BT/$t" ] || { bad "ferramenta $t" "ausente em $BT (rode tools/android/android_doctor.sh)"; finish; }
done
if unzip -tq "$APK" >"$WORK/ziptest.log" 2>&1; then ok "zip" "íntegro"; else bad "zip" "arquivo não é um ZIP/APK íntegro"; finish; fi

# 2. Assinatura --------------------------------------------------------------------
if "$BT/apksigner" verify --verbose "$APK" >"$WORK/sig.log" 2>&1; then
	ok "assinatura" "$(grep -E '^Verified using v[2-4] scheme.*true' "$WORK/sig.log" | sed -E 's/Verified using (v[0-9]).*/\1/' | paste -sd+ -) (apksigner verify)"
else
	bad "assinatura" "apksigner verify recusou: $(grep -v '^Picked up' "$WORK/sig.log" | head -2 | f1000_sanitize)"
fi

# 3. Manifesto -----------------------------------------------------------------------
if ! "$BT/aapt2" dump badging "$APK" >"$WORK/badging.txt" 2>"$WORK/badging.err"; then
	bad "manifesto" "aapt2 dump badging falhou: $(head -2 "$WORK/badging.err" | f1000_sanitize)"; finish
fi
"$BT/aapt2" dump xmltree --file AndroidManifest.xml "$APK" >"$WORK/manifest.txt" 2>/dev/null
field() { grep -m1 "^$1" "$WORK/badging.txt" | sed -E "s/.* $2='([^']*)'.*/\1/"; }
pkg="$(field "package:" name)"
min="$(grep -m1 "^minSdkVersion:" "$WORK/badging.txt" | sed -E "s/.*'([^']*)'.*/\1/")"
tgt="$(grep -m1 "^targetSdkVersion:" "$WORK/badging.txt" | sed -E "s/.*'([^']*)'.*/\1/")"
vname="$(field "package:" versionName)"
vcode="$(field "package:" versionCode)"
if [ "$pkg" = "$F1000_PACKAGE" ]; then ok "pacote" "$pkg (versionName $vname, versionCode $vcode)"
else bad "pacote" "\"$pkg\" (esperado $F1000_PACKAGE)"; fi
if [ "$min" = "$F1000_MIN_SDK" ]; then ok "minSdk" "$min"; else bad "minSdk" "\"$min\" (esperado $F1000_MIN_SDK)"; fi
if [ -n "$tgt" ] && [ "$tgt" -ge "$F1000_MIN_SDK" ] 2>/dev/null; then ok "targetSdk" "$tgt"; else bad "targetSdk" "\"$tgt\" (esperado ≥ $F1000_MIN_SDK)"; fi

perms="$(grep -E "^uses-permission" "$WORK/badging.txt" | sed -E "s/.*name='([^']*)'.*/\1/" | paste -sd, -)"
if [ -z "$perms" ]; then ok "permissões" "nenhuma uses-permission"; else bad "permissões" "declaradas: $perms"; fi

abis="$(grep -m1 "^native-code:" "$WORK/badging.txt" | sed -E "s/^native-code: //; s/'//g")"
libdirs="$(unzip -Z1 "$APK" | grep -E '^lib/[^/]+/' | cut -d/ -f2 | sort -u | paste -sd, -)"
if [ "$abis" = "$F1000_ABI" ] && [ "$libdirs" = "$F1000_ABI" ]; then ok "arquitetura" "$abis"
else bad "arquitetura" "native-code \"$abis\", lib/ \"$libdirs\" (esperado só $F1000_ABI)"; fi

# Paisagem: screenOrientation 0 (landscape), 6 (sensorLandscape), 8 (reverse), 11 (userLandscape).
orient="$(grep -E 'screenOrientation' "$WORK/manifest.txt" | sed -E 's/.*\)=(0x)?([0-9a-f]+).*/\2/' | sort -u | paste -sd, -)"
case "$orient" in
	0|6|8|b) ok "orientação" "screenOrientation=$orient (paisagem)" ;;
	*) bad "orientação" "screenOrientation \"$orient\" (esperado paisagem)" ;;
esac
if grep -q 'glEsVersion(0x01010281)=0x00030000' "$WORK/manifest.txt"; then ok "opengl es" "3.0 (renderizador Compatibility)"
else bad "opengl es" "uses-feature glEsVersion 0x00030000 ausente"; fi
if grep -A1 'org.godotengine.rendering.method' "$WORK/manifest.txt" | grep -q '"gl_compatibility"'; then
	ok "renderizador" "gl_compatibility"
else
	bad "renderizador" "meta-data org.godotengine.rendering.method diferente de gl_compatibility"
fi

# 4. Tamanho e SHA-256 -------------------------------------------------------------
size="$(stat -c %s "$APK")"
if [ "$size" -le "$F1000_MAX_APK_BYTES" ]; then ok "tamanho" "$size bytes (meta ≤ $F1000_MAX_APK_BYTES)"
else bad "tamanho" "$size bytes (acima da meta de $F1000_MAX_APK_BYTES)"; fi
sha="$(sha256sum "$APK" | cut -d' ' -f1)"
ok "sha256" "$sha"
if [ -n "$EXPECT_SHA" ]; then
	if [ "$sha" = "$EXPECT_SHA" ]; then ok "sha256 esperado" "confere"
	else bad "sha256 esperado" "diferente de $(printf '%s' "$EXPECT_SHA" | f1000_sanitize)"; fi
fi

# 4b. Páginas de 16 KB (Android 15+): alinhamento ZIP e dos segmentos LOAD. Informativo.
warn() { f1000_report "$TAG" AVISO "$1" "$2"; }
if [ -x "$BT/zipalign" ] && "$BT/zipalign" -c -P 16 4 "$APK" >/dev/null 2>&1; then
	ok "alinhamento zip" "zipalign -c -P 16 4 aprovado"
else
	warn "alinhamento zip" "zipalign -c -P 16 4 não aprovado ou indisponível"
fi
READELF="$(command -v readelf || find "$ANDROID_SDK_ROOT/ndk" -path '*/bin/llvm-readelf' -type f 2>/dev/null | head -1)"
if [ -n "$READELF" ]; then
	mkdir -p "$WORK/so"
	unzip -q "$APK" 'lib/*' -d "$WORK/so" 2>/dev/null
	small="$(find "$WORK/so" -name '*.so' -exec sh -c '"$1" -lW "$2" | awk "/LOAD/ {print \$NF}" | while read -r a; do [ $((a)) -ge 16384 ] || echo "$(basename "$2"):$a"; done' _ "$READELF" {} \; | paste -sd, -)"
	if [ -z "$small" ]; then ok "páginas 16 KB" "segmentos LOAD das bibliotecas nativas alinhados em ≥ 0x4000"
	else warn "páginas 16 KB" "segmentos LOAD com alinhamento menor: $small"; fi
else
	warn "páginas 16 KB" "readelf indisponível: alinhamento ELF não verificado"
fi

# 5. Conteúdo: catálogos idênticos ao repositório e sem arquivos de desenvolvimento --
mkdir -p "$WORK/x"
unzip -q "$APK" 'assets/*' -d "$WORK/x" 2>/dev/null || { bad "assets" "APK sem assets/"; finish; }
cat_bad=0
for f in "${F1000_CATALOG_FILES[@]}"; do
	if ! cmp -s "$WORK/x/assets/data/catalogs/v1/$f" "$F1000_REPO_ROOT/data/catalogs/v1/$f"; then
		bad "catálogo $f" "ausente no APK ou diferente do repositório"; cat_bad=1
	fi
done
extra="$(find "$WORK/x/assets/data/catalogs/v1" -type f 2>/dev/null | wc -l)"
[ "$extra" = "${#F1000_CATALOG_FILES[@]}" ] || { bad "catálogos" "$extra arquivos em data/catalogs/v1 (esperado ${#F1000_CATALOG_FILES[@]})"; cat_bad=1; }
[ "$cat_bad" = 0 ] && ok "catálogos" "${#F1000_CATALOG_FILES[@]} arquivos idênticos aos do repositório"
dev="$(cd "$WORK/x/assets" && find tests tools docs .github -type f 2>/dev/null | head -5 | paste -sd, -)"
if [ -z "$dev" ]; then ok "conteúdo" "sem tests/, tools/, docs/ ou .github/"; else bad "conteúdo" "arquivos de desenvolvimento no APK: $dev"; fi
# TEC-002 (perfil tec002-preview): a prévia tem de estar no APK, ativada pela
# feature, e sem os testes dela.
if [ -n "$F1000_PREVIEW_SCENE" ]; then
	pdir="$WORK/x/assets/$(dirname "${F1000_PREVIEW_SCENE#res://}")"
	pname="$(basename "$F1000_PREVIEW_SCENE")"
	if [ -f "$pdir/$pname" ] || [ -f "$pdir/$pname.remap" ]; then ok "prévia" "$F1000_PREVIEW_SCENE presente"
	else bad "prévia" "$F1000_PREVIEW_SCENE ausente no APK"; fi
	if [ -e "$pdir/tests" ]; then bad "prévia" "testes da prévia dentro do APK"; else ok "prévia" "sem os testes da prévia"; fi
	if grep -aq "$F1000_PRESET_FEATURES" "$WORK/x/assets/project.binary" 2>/dev/null; then ok "feature" "$F1000_PRESET_FEATURES em project.binary"
	else bad "feature" "$F1000_PRESET_FEATURES ausente de project.binary (a prévia não seria a cena principal)"; fi
fi

# 6. Leitura dos catálogos com o leitor de produção, a partir do APK ---------------
# Só a cópia conferida do Godot é executada (nunca o binário externo).
if [ -z "$(command -v "$GODOT" 2>/dev/null)" ]; then
	bad "leitor" "GODOT não encontrado: leitura dos $F1000_EXPECTED_RECORDS registros não verificada"
elif ! GODOT_BIN="$(f1000_verified_godot "$WORK")"; then
	bad "leitor" "SHA-256 do Godot difere do fixado: binário NÃO executado; leitura dos registros não verificada"
else
	(cd "$WORK/x/assets" && zip -qr -X "$WORK/assets.zip" .) || bad "leitor" "não foi possível empacotar assets/"
	mkdir -p "$WORK/mount"
	printf '[gd_project]\nconfig_version=5\n' >"$WORK/mount/project.godot"
	cp "$F1000_REPO_ROOT/tools/pck_catalog_check.gd" "$WORK/mount/check.gd"
	timeout --kill-after=10 "$LIMIT" "$GODOT_BIN" --headless --path "$WORK/mount" --script res://check.gd -- "$WORK/assets.zip" >"$WORK/reader.log" 2>&1
	code=$?
	if [ "$code" -eq 0 ] && [ "$(grep '^\[pck\] RESULTADO:' "$WORK/reader.log" | tail -1)" = "[pck] RESULTADO: SUCESSO" ] \
			&& ! grep -q "SCRIPT ERROR" "$WORK/reader.log" \
			&& grep -q "catalogVersion 1.0.0, $F1000_EXPECTED_RECORDS registros" "$WORK/reader.log"; then
		ok "leitor" "$(grep -m1 'leitor a partir do PCK' "$WORK/reader.log" | sed 's/^\[pck\] //; s/PCK/APK/')"
	else
		bad "leitor" "leitura dos catálogos a partir do APK falhou (código $code)"
		sed 's/^/    /' "$WORK/reader.log" | tail -30
	fi
fi
finish
