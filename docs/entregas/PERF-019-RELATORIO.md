# PERF-019 — Relatório de entrega: seção por referência nas consultas e conferência das obrigações

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 25/12/2026
Branch: `dev/perf-019` | Base: `main` @ `f20d720` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 25/12/2026 12:03 | Trata: PEND-DEV013-04 ([relatório](PEND-DEV013-02-RELATORIO.md)) e PEND-018-02 (relatório da DEV-018, PR nº 161)
Contrato: [CONTRATOS-TECNICOS.md §12.4](../CONTRATOS-TECNICOS.md)

## 1. Resultado

Os turnos medidos ficam **de 8% a 23% mais rápidos** (mediana). Com as 14 obras em andamento, a mediana cai de 716 para 632 ms; com as 14 terminando juntas, de 869 para 798 ms. É um ganho real, mas modesto: o maior custo que sobra está fora das duas otimizações (§6).

Regras, valores, erros e save não mudam. **Três testes antigos precisaram de ajuste**, porque escreviam na seção dentro de uma consulta, exatamente o que passa a ser erro (§3).

## 2. O que mudou

| Pendência | Mudança | Onde |
| --- | --- | --- |
| PEND-DEV013-04 | A consulta recebe a própria seção, somente leitura, em vez de uma cópia. Vale para consulta entre módulos, pública e `calendar:now`, que usam a mesma visão | `module_transaction.gd` (`_view`) |
| PEND-018-02 | A conferência das obrigações deixa de criar um resultado por soma e por tipo, um texto por parcela e um laço por campo. Com 874 obrigações, cai de 13,6 para 6,8 ms por passo | `obligations.gd` (`check_section`, `total`) |

Comando, assinante e `validateSection` continuam com cópia livre da seção. A resposta de uma consulta também continua livre.

## 3. Mudança de contrato

Escrever na seção durante uma consulta é **erro detectado** e nunca altera o estado:

| Escrita | O que acontece |
| --- | --- |
| Atribuição: `section["x"] = 1`, também dentro de um item | Erro do motor; a consulta para e devolve INTERNAL_ERROR `handler_returned_null` |
| Método: `append`, `clear`, `erase`, `merge`, `sort_custom` | Erro do motor; a chamada é ignorada e a consulta segue |

No segundo caso a consulta ainda responde com sucesso: quem acusa é o erro do motor, que reprova qualquer teste. É o mesmo comportamento do razão desde a PERF-014. Nenhum código de produção escrevia na seção em consulta, incluindo o da DEV-018.

**Testes antigos ajustados.** Só os módulos fictícios mudaram; os valores esperados são os mesmos:

| Teste | Antes | Agora |
| --- | --- | --- |
| `test_dev011_t06_isolation`, `ask` | A consulta escrevia na seção recebida | Escreve no estado-base recebido, que ainda é cópia |
| `test_dev011_t06_isolation`, consulta pública | Escrevia na seção e a devolvia | Escreve numa cópia própria e a devolve |
| `test_perf011_t02_untouched_parts`, o que sai da sessão | A consulta esvaziava uma lista da seção | Só esvazia o razão recebido |

## 4. Provas

- **`test_perf019_t01_query_section` (novo):** dez formas de escrever, pela consulta pública e por `ask`, todas detectadas, com o estado intacto; a seção é a mesma referência da confirmada; no meio do comando a consulta vê a seção já alterada, também travada; comando, assinante, validador e respostas continuam livres.
- **`test_perf019_t02_obligations_check` (novo):** a conferência nova contra uma cópia congelada da anterior, em 3.000 seções sorteadas com até três defeitos. Mesmo código, motivo e campo, passando pelos 14 motivos de recusa e por seções íntegras.
- **Turnos inteiros:** nos dois cenários de 14 obras, resultado do turno, snapshot e lista de obrigações têm o mesmo SHA-256 antes e depois (`4896a67c…` e `94153d91…`).
- **Com a DEV-018:** os testes dela passam com esta entrega mesclada em cópia local, não publicada: 890 testes, nenhuma falha, além dos de desempenho, medidos na §5. A mesclagem só conflita na linha de `REFERENCIAS-EXTERNAS.md`; basta manter as duas.

**Mutações**, em cópias descartáveis, sobre seis arquivos de teste: controle aprovado e **20 de 20 detectadas** (sete na visão da consulta, treze na conferência). Na primeira rodada quatro escaparam: três levaram a casos novos nos testes, e a quarta mostrou que a conferência de inteiros da data era redundante na 4.7.2 (`1` e `1.0` são chaves diferentes). O laço foi retirado, com teste para o caso.

## 5. Tempos

Headless, contêiner da sessão, uma medição por vez, cinco rodadas com antes e depois intercalados. Os cenários da DEV-018 foram medidos na branch dela (`670cec3`), sem e com esta entrega. Menor / mediana / maior, em ms:

| Cenário | Antes | Depois | Mediana |
| --- | --- | --- | ---: |
| DEV-013, 420 itens na seção, 7 passos | 383 / 432 / 638 | 317 / 332 / 482 | −23% |
| DEV-013, dia 1 de cada mês, pior turno | 30 / 30 / 50 | 31 / 32 / 38 | sem diferença |
| DEV-013, espalhada, pior turno | 73 / 74 / 97 | 73 / 76 / 81 | sem diferença |
| DEV-014, 500 obrigações, 9 passos | 345 / 363 / 586 | 313 / 325 / 372 | −10% |
| DEV-014, 500 obrigações, 47 passos | 1.343 / 1.464 / 1.851 | 1.176 / 1.228 / 1.257 | −16% |
| DEV-017, 20 empréstimos, 9 passos | 557 / 588 / 640 | 469 / 506 / 838 | −14% |
| **DEV-018, 14 obras em andamento, 9 passos** | 647 / 716 / 817 | 584 / 632 / 710 | −12% |
| **DEV-018, 14 obras terminando juntas, 10 passos** | 865 / 869 / 882 | 774 / 798 / 859 | −8% |

São 5 amostras por linha, e 15 na das obras em andamento. Os dois casos sem diferença guardam poucos itens na seção: não havia cópia a poupar. A máquina oscila: a pior rodada da DEV-017 foi depois da mudança. Os 47 passos da DEV-014 seguem acima de 1.000 ms, como antes; esse cenário é só registrado, sem meta.

## 6. O que sobra

Medição por função, uma rodada, nos cenários da DEV-018 já com esta entrega. A instrumentação soma tempo, então valem as proporções:

| Custo | 14 obras em andamento (turno de 780 ms) | 14 terminando juntas (829 ms) |
| --- | ---: | ---: |
| Comparar e copiar a seção devolvida por comando e assinante | 128 ms | 211 ms |
| Conferir empréstimos e marcos contra razão e obrigações | 99 ms | 77 ms |
| Conferir as obrigações (esta entrega; antes, o dobro) | 73 ms | 57 ms |
| Conferir o estado-base alterado | 59 ms | 43 ms |

Os dois primeiros não estavam na autorização. Entram como pendência, sem alteração aqui.

## 7. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Diff relido. A ordem das conferências e o motivo de cada recusa são os mesmos; o que se repete na lista é guardado só durante a chamada |
| `godot-gdscript-specialist` | A forma da obrigação passou a ser escrita campo a campo: repete os nomes de `KEYS`, mas custa metade do laço (medido) |
| `perf-profile` | Custos medidos por função antes de mudar; formas alternativas comparadas; amostras intercaladas |
| `security-audit` | Dado adulterado de save continua recusado pelos mesmos motivos (T02) |
| `engine-reference/godot` | Provados na 4.7.2: atribuição em contêiner travado interrompe a função, método só registra erro; `duplicate(true)` devolve tudo livre; `1` e `1.0` são chaves diferentes |

## 8. Limitações e pendências

- Tempos só headless, no contêiner. Nada foi medido em aparelho, e nenhum APK foi gerado.
- O erro do motor foi provado no executável do editor. No APK de release o motor pode não registrar a escrita recusada; o contêiner continua travado. A detecção vale nos testes.
- A `main` com a DEV-018 (`7eac39c`, PR nº 161) foi trazida depois do parecer. O único conflito foi a linha de `REFERENCIAS-EXTERNAS.md`; ficaram as duas. As medições da §5 são anteriores a essa mesclagem.

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-DEV013-04 | Consulta copiava a seção inteira | **Tratada** |
| PEND-018-02 | Conferência das obrigações | **Tratada** |
| PEND-PERF019-01 | Comparar e copiar a seção devolvida, e conferir empréstimos contra o razão, são agora os maiores custos por passo (§6) | Decisão do criador, de preferência depois de medir a DEV-019, que registra a folha |
