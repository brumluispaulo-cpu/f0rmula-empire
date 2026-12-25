# DEV-016 + DEV-017 — Relatório de entrega: fluxo de caixa, empréstimos e insolvência

Status: **parecer favorável em `7a102ce` (FEM-CCH, 25/12/2026); PEND-016-03 e textos conferidos em `8c3cccc`; aguarda conferência da medição do T11 e autorização do criador** | Alvo: v0.2.0 | Data: 25/12/2026
Branch: `dev/016-017-fluxo-emprestimos-insolvencia` | Base: `main` @ `33f2f08` | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-016-017](DEV-016-017.md) rev. 1.4

> CI do GitHub suspenso por custo (OPS-CI-02). A suíte local é rodada no último commit, e o SHA e o resumo ficam no PR nº 154. A tabela da §1 é a de `7a102ce`, o SHA auditado.

## 1. Resultado

O `economy` passa a emprestar, a contar a idade do atraso e a encerrar a carreira por insolvência na Empire Bronze. Ganha também o relatório mensal e a projeção só com valores garantidos. A regra dos vencimentos recorrentes fica pronta para as entregas que vão registrar folha e manutenção. O catálogo sobe para a 2.2.0, o snapshot para a v5 e a seção `economy` para a versão 2. Não há tela nova.

| Verificação | Início (`bb76855`, #150) | Fim |
| --- | --- | --- |
| Arquivos de teste | 131 | 142 |
| Testes | 775, todos aprovados | 841, todos aprovados |
| Asserções | 21.115 | 22.474 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |
| PCK (`verify_catalog_pck.sh`) | — | aprovado nos dois presets, com os controles negativos |
| Ferramentas Android (parte simulada) | — | 358 de 358, com `shellcheck` |
| Ferramentas de arte | — | 26 testes, aprovados (1 pulado) |

## 2. O que mudou

| Arquivo | Conteúdo |
| --- | --- |
| `core/domain/economy/recurring.gd` | Folha e manutenção: cobrança no ato e parcelas no dia 1 (E1, E2) |
| `core/domain/economy/loan_schedule.gd`, `loans.gd`, `team_credit.gd`, `credit_rules.gd` | Parcela e cronograma; empréstimo guardado e conferido com o razão; limite, contratação e quitação; recorte do catálogo |
| `core/domain/economy/delinquency.gd` | Estágios, bloqueio da crise, marco e fim de carreira |
| `core/domain/economy/cashflow.gd` | Relatório mensal e projeção |
| `core/domain/economy/economy_effect.gd` | Partes comuns ao caixa e ao crédito, tiradas de `team_economy.gd`: lançar, dar baixa, quitar vencidas |
| `core/domain/economy/team_economy.gd`, `obligations.gd`, `ledger_kinds.gd` | Crise e insolvência no fluxo de caixa; marco em `next_due`; três tipos `loan_*` internos |
| `modules/economy/` | Comandos `take_loan` e `repay_loan`, cinco consultas novas, seção versão 2 |
| `core/domain/career/` | `endedAt`, grupo `careerEnd`, snapshot v5, namespace `loan` |
| `core/application/` | `end_career`; recusa única `career_ended`; `TurnService` para com sucesso |
| `modules/commercial/commercial_module.gd` | Só a origem `economy.insolvency_declared` → reputação −10 |
| `data/catalogs/v2/`, `catalog_schema.gd`, `catalog_content_rules.gd`, `tools/` | Catálogo 2.2.0 |
| `localization/` | 13 textos de estágio e recusa e três do livro-caixa, em pt-BR e en |

Contratos: [CONTRATOS-TECNICOS §16](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA §12](../ESTADO-DA-CARREIRA.md), [CATALOGOS](../CATALOGOS.md) e [SALVAMENTOS §6](../SALVAMENTOS.md).

## 3. Desvios da especificação

| Ponto | O que foi feito | Motivo |
| --- | --- | --- |
| Arquivos além dos quatro nomeados na §3 em `core/domain/economy/` | `loans.gd`, `team_credit.gd`, `credit_rules.gd`, `cashflow.gd`, `economy_effect.gd` | A pasta está autorizada; juntar tudo passaria dos limites de tamanho e misturaria as regras |
| `data/README.md` e o teste das ferramentas Android fora da §3 | Versão 2.2.0 | Citavam a 2.1.0 |
| `persistence/` proibido | Comentário de `catalog_manifest.gd` ainda cita `"2.1.0"` | Não mexi. É só um exemplo no comentário; o código não depende dele |
| Máximo de 20 empréstimos ativos | `catalog:credit` ganha `maxActiveLoans`; o 21º é recusado com INVALID_STATE `loan_limit_reached` | Decisão do criador de 24/12/2026 23:59 (PEND-016-03), posterior à rev. 1.4, que ainda diz "nenhum outro filtro" (§4.5) e trata o limite como pendência (§4.9, §8). **A especificação precisa ser atualizada pelo FEM-CCH** |

## 4. Decisões de implementação

A especificação não fixava estes pontos. Peço conferência:

| Ponto | Escolha | Motivo |
| --- | --- | --- |
| Bloqueio da crise com 120 dias ou mais | Continua valendo | Fora da Bronze a equipe segue insolvente, sem ficar mais livre que na crise |
| Crise e falta de caixa juntas | O motivo é `financial_crisis` | A crise recusa mesmo com caixa |
| Troca de compromisso na crise | Recusada se crescer o total, o caixa até 31/12 ou a margem de alguma temporada | Trocar datas não pode esconder um acréscimo |
| Parcela de empréstimo | `stopsTurn: false` | Pagar em dia não é decisão; a vencida já para o turno pelo aviso |
| Recusas da quitação | NOT_FOUND `unknown_loan`, INVALID_STATE `loan_already_repaid` | A §4.5 só nomeia as outras duas |
| Principal muito grande | OVERFLOW `principal_too_large` acima de 2^53 centavos | Acima disso o `float64` não guarda o valor exato |
| Onde fica o número 20 | No catálogo, na 2.2.0, que esta entrega cria e ainda não saiu | É parâmetro de crédito, como o mínimo e o limite de 30% |
| Máximo de ativos e limite de dívida juntos | O motivo é `loan_limit_reached`, também na cotação | Nenhum valor menor resolveria |
| O que libera a vaga | Quitação antecipada ou última parcela paga | "Ativo" é o `status` guardado |
| Save com mais de 20 ativos | Aceito; só não toma outro | Como no limite de 30%: a regra vale na contratação, e baixar o número no catálogo não pode invalidar saves |
| Linha de juros do relatório | `loan_interest`, que não é tipo do razão | O lançamento é um só; o relatório o divide |
| Meses do relatório | Do mês da criação ao atual; outro: INVALID_ARGUMENT `month_not_available` | — |
| Dívida | Soma do principal das parcelas não pagas, vencidas inclusive | É o saldo devedor da 029A.24 |

**Mudança de comportamento da DEV-014:** `economy:projection` aceitava até 31/12 da temporada seguinte e não somava receitas. Agora vai até 31/12 da atual e soma as receitas contratadas, como a §4.3 pede.

## 5. Testes existentes adaptados

Nenhum foi removido ou enfraquecido.

| Motivo | Arquivos |
| --- | --- |
| Snapshot v5 e `endedAt` | `dev005_t02`, `dev005_t05`, `dev005_t07`, `dev006_t06`, `dev011_t02`, `dev011_t07`, `dev011_t15`, `dev011_t17`, `refac011_t01`, `refac011_t02`; fixtures `core_dev011/career_snapshot.gd`, `core_dev011/career_state.gd`, `legacy_snapshots.gd` (novo `as_v4`) |
| Catálogo 2.2.0 e `credit` na versão 2 | `dev004_c03`, `dev004_c04`, `dev004_t02`, `dev004_t04`, `dev004_t08`, `dev004_t09`, `dev008_c01_c04`, `dev012_t01_t02`, `dev012_t03`, `dev012_t04`, `dev012_t08`, `dev012_t11` |
| Seção `economy` versão 2 e recorte com `credit` | `dev013_t02`, `dev013_turns`, `dev014_t01`, `dev014_t03`, `dev014_t08`, `dev014_t09`, `dev015_t07`; fixture `economy_lab.gd` |
| Dois scripts de módulo novos | `t11_scope_regression` |

Mudanças que vão além de trocar um valor:

- **`dev014_t04`:** a projeção é conferida até 31/12 da temporada atual, e a data seguinte é recusada.
- **`dev015_t05`:** em produção a lista de origens de reputação deixou de ser vazia. O teste confere a linha da insolvência, e o `economy` de mentira dele passou a publicar o evento.
- **`refac011_t01`:** compara com o código congelado; o estado v1 é montado sem `endedAt`, que ele nunca teve.
- **`economy_lab.gd`:** o `commercial` vazio responde às duas consultas que o `economy` agora faz.
- **`legacy_saves.gd`:** ganha saves reais gravados com o código da DEV-014 (v3) e da DEV-015 (v4), inclusive um com vencida.

`perf011_t01`, `perf011_t02` e `perf014_t01`, citados na §3, passam sem alteração própria.

## 6. Aceite

| ID | Evidência |
| --- | --- |
| A01 | §1 e §5 |
| A02, A03 | T01: cada dia de meses de 28, 30 e 31 dias; T05 |
| A04, A05 | T05: ano inteiro, os 12 meses fechados com o razão |
| A06 | T02 (golden com frações exatas), T03 |
| A07, A09 | T03, T06 |
| A08 | T06 |
| A10, A11 | T04, T07, T08 |
| A12, A14 | T09, com saves reais da DEV-014 e da DEV-015 |
| A13 | T08, pelo `TurnService`; o save reabre encerrado |
| A15 | T10, T11 e §8 |

## 7. Mutações

Em cópias descartáveis, sobre os testes novos sem o T11 (controle: 64 de 64).

**M1 a M24 detectadas**, com variantes da M9 (parcela barrada pelo caixa livre), M12 (crise barrando o crédito), M13 (insolvência na primeira fase do dia) e M14 (recusa retirada do turno).

Mais dez, também detectadas: limite exclusivo em vez de inclusivo; crise só no dia 91; lançamento de empréstimo sem dono no save; baixa que não retira o lançamento da conferência; insolvência sem reputação; quitação com parcela vencida; fim de carreira fora da Bronze; `endedAt` sem insolvência no save; juros fora das despesas; conversão da seção sem o marco.

Uma delas mostrou um defeito **nos testes**: quando todo turno é recusado, três testes novos ficavam em laço sem fim. Agora param e falham.

Depois do parecer, sobre o máximo de 20 ativos, mais quatro, todas detectadas pelo T03, e as três primeiras também pelo T06: 21 aceitos; sem máximo; quitados contados como ativos; limite de dívida como primeiro motivo.

## 8. Desempenho

Headless, contêiner da sessão, turno de 9 passos com razão de 5.000:

| Cenário | Obrigações abertas | Tempo | Meta |
| --- | --- | --- | --- |
| 20 empréstimos de 36 meses, o máximo de ativos, e uma vencida antiga | 721 | 634 ms | 1.000 ms |

Até `7a102ce` o T11 também media, sem meta, os 194 empréstimos que o limite de 30% permitia: 2.495 ms, com 2.635 obrigações. Foi o dado da PEND-016-03. Com o máximo de 20, esse cenário não existe mais, e o T11 confere que o 21º é recusado.

**Medição do T11.** Na conferência de `8c3cccc` o turno deu 1.200 ms na suíte completa e 586 a 595 ms sozinho: a oscilação da máquina já diagnosticada na [PEND-DEV013-02](PEND-DEV013-02-RELATORIO.md). A pedido do parecer, o T11 mede do mesmo modo: vale a menor de até cinco medições, cada uma numa carreira nova, com a meta de 1.000 ms mantida. Mutações, em cópias rodadas ao mesmo tempo, o que deixa os tempos mais altos:

| Atraso acrescentado | Medições (ms) | Resultado |
| --- | --- | --- |
| Nenhum (controle) | 868 | aprovado |
| 600 ms em todo turno (`turn_service.gd`) | 1.434, 1.552, 1.532, 1.373, 1.452 | **reprovado** |
| 700 ms só na primeira medição, como a oscilação | 1.405, 933 | aprovado; a medição única reprovaria |

O que se perde, como na PEND-DEV013-02: um custo muito perto da meta, que antes reprovava às vezes, tende a passar.

## 9. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Diff completo relido contra a especificação, sem defeito funcional encontrado; um comentário corrigido. `team_economy.gd` ficou menor: as partes comuns foram para `economy_effect.gd` |
| `security-audit` | Save adulterado: empréstimos conferidos com o razão e as obrigações nos dois sentidos, marco e `endedAt` conferidos contra a idade do atraso, `endedAt` recusado em versão que não o tinha |
| `perf-profile` | §8. A validação só percorre o saldo mês a mês para a última parcela e a quitação |
| `localize` | 13 textos de estágio e recusa em pt-BR e en, sem tela que os use ainda; três do livro-caixa, já usados no Início |
| `godot-gdscript-specialist` | Regras estáticas e puras; recorte do catálogo somente leitura |
| `engine-reference/godot` | Nenhuma API nova do motor |

## 10. Limites e pendências

- **PEND-014-01:** encerrada pela E1.
- **PEND-016-01:** liquidação e recuperação de Silver e Gold. Até lá, a insolvência fora da Bronze só mostra o estágio.
- **PEND-016-02:** parcelas e folha das temporadas seguintes, na virada (Q02).
- **PEND-016-03:** encerrada. O criador aprovou no máximo 20 empréstimos ativos em 24/12/2026 23:59 (§3).
- **PEND-015-03:** resolvida pelo PR nº 153, já na `main`. Faltavam os textos `home.ledger_loan_*` dos três tipos novos; entraram aqui, em pt-BR e en, a pedido do parecer, com um teste no T06.
- **Save antigo com vencida:** o conversor não conhece a data e supõe o marco dos 90 dias; um atraso maior é recusado na abertura. Nenhum save real chega a esse caso (N3).
- O validador da seção só conhece a data, não a hora: mesmo limite aceito na DEV-014.
