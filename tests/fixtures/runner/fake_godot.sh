#!/usr/bin/env bash
# FAKE DE TESTE (DEV-005 T12 / R-DEV004-07) — imita o executável do Godot para
# provar as proteções do runner sem depender do motor. Só existe em
# tests/fixtures. Cada etapa é reconhecida pelos argumentos e se comporta
# conforme FAKE_<ETAPA> (padrão "ok"):
#   ok          marcador de sucesso, código 0
#   exit1       código 1
#   hang        trava (sleep) — o runner precisa matar por timeout
#   no_marker   código 0 sem marcador
#   script_error SCRIPT ERROR no log, marcador de sucesso e código 0 (sucesso falso)
#   fail_marker marcador de FALHA com código 0
case " $* " in
	*" --version "*) echo "4.7.2.stable.fake"; exit 0 ;;
	*" --import "*) stage=import; marker="" ;;
	*bootstrap_test.gd*) stage=smoke; marker="[smoke] RESULTADO:" ;;
	*run_tests.gd*) stage=tests; marker="[tests] RESULTADO:" ;;
	*validate_catalogs.gd*) stage=catalogs; marker="[catalogs] RESULTADO:" ;;
	*) echo "fake_godot: argumentos inesperados: $*"; exit 2 ;;
esac
var="FAKE_$(echo "$stage" | tr a-z A-Z)"
behavior="${!var:-ok}"
echo "fake_godot: etapa $stage, comportamento $behavior"
case "$behavior" in
	ok) [ -n "$marker" ] && echo "$marker SUCESSO"; exit 0 ;;
	exit1) echo "erro simulado"; exit 1 ;;
	hang) sleep 60; exit 0 ;;
	no_marker) echo "terminou sem marcador"; exit 0 ;;
	script_error) echo "SCRIPT ERROR: Invalid call. Nonexistent function 'foo' in base 'Nil'."; [ -n "$marker" ] && echo "$marker SUCESSO"; exit 0 ;;
	fail_marker) [ -n "$marker" ] && echo "$marker FALHA"; exit 0 ;;
esac
echo "fake_godot: comportamento desconhecido $behavior"; exit 2
