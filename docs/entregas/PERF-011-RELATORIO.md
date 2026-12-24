# PERF-011 — Relatório de entrega: desempenho da transação

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 23/12/2026
Branch: `dev/perf-011` | Base: `main` @ `78ebf9d` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 23/12/2026 20:51, antes da DEV-014 | Trata: PEND-DEV013-01 ([DEV-013-RELATORIO §8](DEV-013-RELATORIO.md))
Contrato: [CONTRATOS-TECNICOS.md §12.3](../CONTRATOS-TECNICOS.md)

## 1. Resultado

O pior turno fica abaixo de 1.000 ms nos três cenários da DEV-013 §8, inclusive com os 5.040 itens guardados nas seções (de 2,7–4,1 s para cerca de 0,5 s). Regras, erros, formato do save e resultados não mudam: os núcleos novo e antigo, lado a lado, dão os mesmos bytes.

| Verificação | Início (`78ebf9d`) | Fim |
| --- | --- | --- |
| Arquivos de teste | 109 | 111 |
| Testes | 660, todos aprovados | 671, todos aprovados |
| Asserções | 18.428 | 18.602 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |

Os números do início são os do CI e da auditoria da DEV-013. Nenhum teste foi removido ou enfraquecido. Um foi reforçado: o de itens nas seções (`test_dev013_t13`) só registrava o tempo e agora reprova acima da meta.

## 2. O que foi feito

| Mudança | Onde |
| --- | --- |
| O estado confirmado fica travado contra escrita, e o comando trabalha sobre as mesmas partes | `application_session.gd`, `PlainData.seal` |
| Cópia só do que muda: campo da seção que voltou diferente; estado-base só quando há `baseOps`; no razão, a lista, nunca os lançamentos | `module_transaction.gd` (`_merge_section`, `_store_section`, `_own_career`) |
| Confirmação: só o que é o mesmo objeto do estado confirmado dispensa conferência | `CareerSnapshot.proves_change`, `CareerState.proves_current` |
| Razão: só os lançamentos novos, a partir do saldo e da data já conferidos | `career_state.gd` (`_check_ledger_growth`, `_check_ledger_from`) |
| Dados simples conferidos numa passagem, com o caminho do erro montado só se houver erro | `plain_data.gd` |

Não foram tocados `persistence/`, `modules/` (código), `simulation/`, telas, catálogos nem `career_handlers.gd`.

## 3. Por que uma alteração fora da parte tocada continua detectada

1. **Nenhuma declaração é aceita.** O núcleo não usa uma lista do que o comando "disse" ter alterado. Ele compara objetos: um contêiner só dispensa conferência se for o mesmo do estado confirmado.
2. **O mesmo objeto não pode ter mudado**, porque o estado confirmado é somente leitura em todos os níveis. Uma escrita indevida gera erro do motor, que reprova a suíte, e não altera nada.
3. **A prova rápida só aprova, nunca recusa.** Se ela falha, roda a validação integral da DEV-011, que decide e dá o erro. Códigos e contextos são os mesmos.
4. **Dependências entre partes.** `validateSection` recebe o estado-base; quando ele muda, todas as seções são conferidas de novo. Os lançamentos antigos dependem da data e da sequência de IDs; se uma delas recuar, vale a validação integral.
5. Carga, criação da sessão e `capture_snapshot` (o caminho do save) continuam validando tudo.

## 4. Equivalência

`test_perf011_t01_equivalence` executa os mesmos comandos no núcleo atual e numa cópia congelada do núcleo de `78ebf9d` (`tests/fixtures/core_dev011/`: seis arquivos, só com os caminhos de `preload` trocados). Depois de **cada** comando compara, em bytes, código, contexto, estado, eventos, sequência, consulta e snapshot com RNG.

| Sequência | Conteúdo |
| --- | --- |
| Replay da DEV-011 | 200 comandos com sorteio, aceitos e recusados |
| Evolução | todos os grupos do estado-base |
| 600 comandos sorteados | 35 comportamentos de módulo: ordem de chaves, `1`/`1.0`, `0.0`/`-0.0`, `StringName`, NaN, profundidade máxima, referência guardada e alterada depois, recusa após sorteio, estouro, obra sem débito, seção que só é válida com certa reputação |
| Calendário real | temporada inteira, 660 itens guardados nas seções |

Fora da suíte, o snapshot final dos três cenários de desempenho também tem o mesmo SHA-256 nos dois núcleos.

## 5. Detecção e mutações

`test_perf011_t02_untouched_parts` usa uma transação defeituosa que, depois de um comando válido, altera uma parte que ele não toca. São 33 alterações (seções, prova, equipe, razão antigo e novo, saldo, data, IDs, instalações) e mais duas em que só o razão pega o erro. Todas são recusadas com o mesmo erro da validação integral, e estado, seções, sequência e RNG ficam intactos.

Mutações em cópia descartável, sobre 47 testes (PERF-011 e DEV-011 T02 a T09). Controle sem mutação: 47 de 47.

| Mutação | Testes que reprovam |
| --- | --- |
| P01 tudo dado como provado | 6 |
| P02 prova da criação não conferida | 2 |
| P03 estado-base alterado não conferido | 2 |
| P04 seções não conferidas contra o estado-base novo | 2 |
| P05 seção alterada não conferida | 4 |
| P06 versão da seção não conferida | 1 |
| P07 módulo a mais aceito | 1 |
| P08 lançamento antigo alterado | 1 |
| P09 saldo anterior ignorado | 2 |
| P10 saldo não conferido | 1 |
| P11 data anterior ao último lançamento | 1 |
| P12 sequência de IDs para trás | 1 |
| P13 dicionários não travados | 2 |
| P14 sessão criada sem travar o estado | 1 |
| P15 caminho integral não trava | 1 |
| P16 confirma antes de validar (rollback) | 4 |
| P17 validação integral pulada | 5 |
| P18 rollback sem restaurar o RNG | 3 |
| P19 campo da seção guardado por referência | 1 |
| P20 só o `==` decide o que mudou | 1 |
| P21 ordem dos campos da seção ignorada | 1 |
| P22 seções gravadas no estado confirmado | 17 |
| P23 razão gravado no estado confirmado | 12 |
| P24 trabalho direto sobre o confirmado | 24 |
| P25 consulta da carreira sem cópia | **0** |
| P26 módulo recebe a seção confirmada | 15 |
| P27 profundidade máxima do escalar | 1 |
| P28 `StringName` aceito | 4 |
| P29 instalações compartilhadas | 9 |
| P30 posição velha depois de `baseOps` | 1 |
| P31 lançamento novo não conferido | 1 |
| P32 toda seção conferida sempre (sem o ganho) | 1 |
| P33 seção ausente | 1 |
| P34 campo alterado guardado sem conferir | 2 |
| P35 tipo da chave da seção não conferido | 1 |

**P25 não é detectada**, e não encontrei efeito observável: a consulta da carreira receberia o estado confirmado em vez de uma cópia, mas ele é somente leitura e a resposta é copiada na saída. A cópia fica, porque é o contrato.

Na primeira rodada, seis outras também sobreviveram e mudaram os testes. P11, P12 e P33: outra regra recusava antes. P21 e P30: faltava o caso. P20: **defeito no teste de equivalência**, que via a diferença nos bytes, mas a asserção usava `==`, que ignora a ordem das chaves, e passava. Agora qualquer diferença reprova.

## 6. Tempos

5.040 itens, headless, contêiner da sessão, um processo por vez, duas a seis rodadas por caso. Meta: 1.000 ms no pior turno de 72 h.

| Cenário | Pior turno antes | Pior turno depois | Turno médio antes → depois |
| --- | --- | --- | --- |
| Espalhada | 499 a 924 ms | **207 a 217 ms** | 87–144 → 37–39 ms |
| Dia 1 de cada mês | 141 a 185 ms | **69 a 98 ms** | 18–21 → 9–10 ms |
| Dia 1, itens nas seções (primeiro turno) | 2.654 a 4.097 ms | **452 a 542 ms** | — |

A máquina oscila até quase o dobro entre rodadas; por isso as faixas. Com quatro processos disputando a máquina, a suíte mediu 208, 51 e 483 ms. Razão, um comando que lança (cinco módulos registrados): com cerca de 100 lançamentos, de 9,0 para 2,0 ms; com cerca de 555, de 38,3 para 9,6 ms.

O teste da distribuição espalhada cai de 44–72 para 14–19 s (PEND-DEV013-03).

## 7. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Corrigidos antes do PR: `-0.0` tratado como igual a `0.0`; campo devolvido sem mudança era varrido à toa (margem pequena em máquina lenta); asserção da equivalência que não reprovava; caso de `-0.0` que o GDScript reduzia a `0.0` |
| `godot-gdscript-specialist` | Tipos explícitos; domínio puro; nenhum estado estático novo; nada travado sai da sessão |
| `engine-reference/godot` | Provados na 4.7.2: `make_read_only` é raso (por isso `seal` desce nível a nível); `duplicate` devolve cópia livre; `==` ignora a ordem das chaves e registra erro do motor em dados com mais de uns 50 níveis (por isso a comparação é por bytes); `var_to_bytes` distingue os tipos |

## 8. Limitações e pendências

- Tempos medidos só headless, no contêiner. Nenhum APK foi gerado; o limite no aparelho (029F) continua para a primeira entrega com APK.
- `validateSection` tem de ser pura: não é mais chamada quando nem a seção nem o estado-base mudaram. Registrado em `modules/README.md`.
- Uma seção que devolva um objeto já liberado (`free`) onde antes havia `null` é tratada como sem mudança; antes era recusada. O estado gravado continua válido.
- Um comando recusado pela validação final custa mais, porque roda a prova e depois a validação integral.

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-PERF011-01 | O custo de um lançamento ainda cresce com o razão (cerca de 0,017 ms por lançamento guardado): a validação é incremental, mas cada módulo e cada `validateSection` recebe uma cópia do estado-base inteiro, por contrato | Medir na DEV-014 com o volume real. Se pesar, arquivar lançamentos por temporada ou entregar o razão só a quem o pede; as duas mudam contrato |
| PEND-PERF011-02 | `tests/fixtures/core_dev011/` tem 1.792 linhas e envelhece: uma mudança de regra futura vai divergir dela de propósito | Remover com o teste T01 na primeira entrega que mudar regra do núcleo; o T02 depende só de `career_snapshot.gd` e das dependências dele |
