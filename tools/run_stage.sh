#!/usr/bin/env bash
# Execução protegida de uma etapa do runner (DEV-005 / R-DEV004-07).
# Uso (como biblioteca): source tools/run_stage.sh; run_stage NOME TIMEOUT_S MARCADOR MODO -- comando args...
#   TIMEOUT_S  limite da etapa em segundos (timeout + kill após 10 s).
#   MARCADOR   linha que precisa ser a ÚLTIMA linha de resultado da etapa
#              (ex.: "[smoke] RESULTADO: SUCESSO"); "-" quando a etapa não
#              imprime marcador (importação).
#   MODO       "scan" = além do código de saída e do marcador, qualquer
#              "SCRIPT ERROR" no log reprova (erro inesperado mesmo com exit 0);
#              "captured" = a etapa captura e conta os próprios erros (suíte de
#              testes, via Logger do DEV-002-C04): erros INTENCIONAIS dentro de
#              testes aparecem no log e não podem reprovar; o critério é o
#              marcador de sucesso da própria suíte, que só é impresso com
#              0 falhas e 0 erros fora de testes.
# A saída da etapa é mostrada integralmente (tee) e guardada em $RUN_LOG_DIR.
# Reprovam também (DEV-005-C03): modo ou timeout inválidos, diretório de log
# indisponível, falha do tee e log ausente/vazio — inclusive com marcador "-"
# e comando exit 0.
# Nada é suprimido (inclusive mensagens Unicode "Unexpected NUL", R-DEV004-01).
# Retorno: 0 aprovado; 1 reprovado (motivo impresso em "[runner] FALHA").

RUN_LOG_DIR="${RUN_LOG_DIR:-$(mktemp -d)}"

# Valida parâmetros e destino do log antes de executar (DEV-005-C03).
_stage_inputs_ok() {
	local name="$1" limit="$2" mode="$3"
	if [ "$mode" != "scan" ] && [ "$mode" != "captured" ]; then
		echo "[runner] FALHA: etapa '$name' com modo inválido '$mode' (use scan ou captured)"
		return 1
	fi
	if ! [[ "$limit" =~ ^[1-9][0-9]*$ ]]; then
		echo "[runner] FALHA: etapa '$name' com timeout inválido '$limit'"
		return 1
	fi
	if ! mkdir -p "$RUN_LOG_DIR" 2>/dev/null || [ ! -d "$RUN_LOG_DIR" ] || [ ! -w "$RUN_LOG_DIR" ]; then
		echo "[runner] FALHA: etapa '$name': diretório de log indisponível '$RUN_LOG_DIR'"
		return 1
	fi
}


# Confere a evidência gravada: tee sem erro, log regular e não vazio,
# marcador de sucesso e, no modo scan, nenhum SCRIPT ERROR.
_stage_evidence_ok() {
	local name="$1" log="$2" marker="$3" mode="$4" tee_code="$5"
	if [ "$tee_code" -ne 0 ]; then
		echo "[runner] FALHA: etapa '$name': falha ao gravar o log da etapa (tee código $tee_code)"
		return 1
	fi
	if [ ! -f "$log" ] || [ ! -s "$log" ]; then
		echo "[runner] FALHA: etapa '$name': log da etapa ausente ou vazio ($log)"
		return 1
	fi
	if [ "$marker" != "-" ]; then
		local prefix="${marker%%RESULTADO:*}RESULTADO:" last
		last="$(grep -F "$prefix" "$log" | tail -1)"
		if [ "$last" != "$marker" ]; then
			echo "[runner] FALHA: etapa '$name' sem o marcador de sucesso '$marker' (última linha de resultado: '${last:-nenhuma}')"
			return 1
		fi
	fi
	if [ "$mode" = "scan" ] && grep -q "SCRIPT ERROR" "$log"; then
		echo "[runner] FALHA: etapa '$name' registrou SCRIPT ERROR (erro inesperado) apesar do código 0"
		return 1
	fi
}


run_stage() {
	local name="$1" limit="$2" marker="$3" mode="$4"
	shift 4
	[ "${1:-}" = "--" ] && shift
	_stage_inputs_ok "$name" "$limit" "$mode" || return 1
	local safe_name
	safe_name="$(printf '%s' "$name" | tr -c 'A-Za-z0-9_-' '_')"  # sem quebra de linha final
	local log="$RUN_LOG_DIR/$safe_name.log"
	timeout --kill-after=10 "$limit" "$@" 2>&1 | tee "$log"
	local status=("${PIPESTATUS[@]}")
	local code=${status[0]} tee_code=${status[1]}
	if [ "$code" -eq 124 ] || [ "$code" -eq 137 ]; then
		echo "[runner] FALHA: etapa '$name' excedeu ${limit}s (travada; código $code)"
		return 1
	fi
	if [ "$code" -ne 0 ]; then
		echo "[runner] FALHA: etapa '$name' terminou com código $code"
		return 1
	fi
	_stage_evidence_ok "$name" "$log" "$marker" "$mode" "$tee_code" || return 1
	echo "[runner] OK: etapa '$name'"
	return 0
}
