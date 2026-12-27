# DEV-021C — Relatório de entrega: rescisão com conta vencida

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 27/12/2026
Branch: `dev/021c-rescisao-crise` | Partiu da `main` @ `c296537`; tem mesclada a `425d496` (DEV-027A parte 1), sem conflito | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-021C](DEV-021C.md) rev. 1.0, autorizada pelo criador em 26/12/2026 17:59

> CI do GitHub suspenso por custo (OPS-CI-02). A suíte completa local é rodada no último commit; o SHA e a linha RESUMO ficam em comentário no PR.

## 1. Resultado

Quem tem conta vencida já consegue rescindir. A folha pendente do contrato é cancelada na hora, e a multa vira obrigação não voluntária, com vencimento à 0h do próximo dia 1. Sem conta vencida, nada mudou: a multa sai na hora e exige caixa livre. Resolve a PEND-021-02.

O exemplo da §1 da especificação sai igual no jogo, com funcionário e com piloto: caixa livre de −418.000,00 para −345.321,43, multa de 27.321,43 em 1/3 e o salário vencido de fevereiro mantido.

Não há catálogo, tela, migração nem versão de seção nova.

| Verificação (antes da mescla) | `main` @ `c296537` | Com a entrega |
| --- | --- | --- |
| Arquivos de teste | 191 | 198 |
| Testes | 1.099 | 1.130 |

As ferramentas Android, na parte simulada, passam nas 357 verificações.

## 2. O que mudou

| Arquivo | Conteúdo |
| --- | --- |
| `obligations.gd` | `deferred_until`, a única decisão, usada pela cobrança e pela cotação; `next_first_day`; conferências da §4.6 |
| `team_economy.gd` | `charge` recebe o requisitante e, se for o caso, registra a obrigação; `preview` devolve `deferredUntil` |
| `ledger_kinds.gd` | `deferredPhase: "payroll"`, só em `contract_termination` |
| `economy_module.gd` | Passa o requisitante a `charge` |
| `termination_debt.gd` (novo) | Multas em aberto contra o histórico das pessoas, regra pura |
| `people_module.gd`, `people_queries.gd` | `validateRestored`; `dueAt` na cotação |
| `team_people.gd` | Só um comentário |

Contratos: [CONTRATOS-TECNICOS §14 e §18](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA §12 e §15](../ESTADO-DA-CARREIRA.md) e [SALVAMENTOS §6](../SALVAMENTOS.md). Nenhum arquivo proibido pela §3 mudou.

## 3. Diferenças em relação à especificação

| Ponto | O que foi feito | Motivo |
| --- | --- | --- |
| "`people` segue na versão 2" (§4.6) | Segue na **3** | A DEV-023+024 entrou depois e já a tinha subido. Esta entrega não muda versão nenhuma |
| Cotação cuja conta não cabe em int64 | Devolve `OVERFLOW` | Sem isso, o número daria a volta. A rescisão correspondente também é recusada |

**P1 e P2** foram implementadas como a especificação recomenda, e o criador ainda não as confirmou:
- **P1:** no dia 1, a multa que cabe é paga antes de uma conta maior, vencida há mais tempo.
- **P2:** caixa livre negativo, sem nada vencido, não adia a multa.

## 4. Testes existentes adaptados

| Teste | Mudança |
| --- | --- |
| `dev021_t06::test_crisis_is_not_the_reason` | Passa a provar a aceitação |
| `dev021_t06::test_overdue_salary_stays` | Rescisão real no lugar do save montado à mão |
| `dev021_t06::test_frees_the_payroll_before_charging` | Cotação com `dueAt: null` |
| `perf019_t02` | O sorteio não inclui `contract_termination`; o T09 cobre o tipo |
| `dev014_t08`, `dev017_t10`, `dev021_t07` | Parâmetro novo de `charge` |

São os previstos na §6 da especificação. Nenhuma trava foi removida.

## 5. Aceite

| ID | Evidência |
| --- | --- |
| A01 | T01 e T03 (`test_from_the_first_hour`) |
| A02 | T03 (`test_nothing_changes_without_a_late_bill`) e os testes da DEV-021 |
| A03, A04 | T03 (`test_late_bill_defers_the_penalty`) |
| A05 | T01 (`test_due_date`, todos os dias do ano) e T06, em dezembro |
| A06 | T05 |
| A07 | T06: seis casos com vencida e dois sem |
| A08 | T03 (`test_failures_change_nothing`) |
| A09 | T08: mesmo futuro byte a byte; 16 adulterações, cada uma pelo próprio motivo |
| A10 | T10 |
| A11, A12 | T03 (`test_outside_the_cap_and_only_the_penalty`) |

Os casos T02, T04, T07, T11 e T12 da especificação estão nos arquivos do T01 e do T03.

- **Conferência incremental (PERF-025):** `check_change` não precisou mudar. O T09 compara a resposta dela com a da conferência inteira, dia a dia, por dois meses e com a virada.
- **Folha por classe:** o T10 aplica os pedidos na ordem em que o `people` os emite. Com vencida, o vencido da classe fica inteiro e cada contrato gera a própria multa. À vista, cobrar antes de trocar a folha seria recusado.

## 6. Mutações

Em cópias descartáveis, 45 ao todo: **M1 a M19 detectadas**, a M16 com uma mutação por conferência, e mais 9 próprias.

A M15 escapou na primeira rodada: o compromisso com `contract_termination` ainda era recusado, mas pela validação da seção, não pelo tipo. O teste passou a exigir o motivo exato de cada recusa.

## 7. Desempenho

Headless, contêiner da sessão, em série e sem outra carga, no cenário do `dev020_t09` (1.402 obrigações):

| Turno | `main` | Com a entrega | Meta |
| --- | --- | --- | --- |
| 9 passos | 408 a 418 ms | **389 a 418 ms** | 1.000 ms |
| 12 passos | 635 ms | 625 ms | só registrado |

Sem diferença mensurável. O contêiner de hoje está mais lento que o da DEV-023+024; por isso a `main` foi medida de novo.

## 8. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Usei no lugar o `code-review` próprio do Claude Code, que não é do pacote, e uma revisão minha nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Nenhum achado importante |
| `security-audit` | Cada linha da §4.6 tem adulteração no save e mutação própria. O limite conhecido está na §9 |
| `perf-profile` | §7 |
| `localize` | Não se aplica: nenhum texto novo. O da tela é a PEND-021C-01 |
| `godot-gdscript-specialist` | Regras estáticas, puras e tipadas. As listas são trocadas, nunca editadas; o T10 roda com as seções travadas |
| `engine-reference/godot` | Nenhuma API nova do motor |

Achado meu, corrigido: a conta da cotação podia passar de int64 (§3).

## 9. Limites e pendências

- **PEND-021C-01:** texto da tela para "multa vence em 1/3" (DEV-028 e DEV-029).
- **PEND-021C-02:** a especificação da DEV-026A já aceita contrato ou obrigação em `contract_termination`. Falta o código, que é dela.
- **Multa apagada do arquivo** não é detectada: o save fica igual ao de quem já pagou (limite da §4.6, com teste).
- **Rivais:** a regra está pronta e testada em equipe sintética. Quem a liga é a DEV-025.
