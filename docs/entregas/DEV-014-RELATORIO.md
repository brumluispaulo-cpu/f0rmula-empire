# DEV-014 — Relatório de entrega: núcleo econômico

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 24/12/2026
Branch: `dev/014-nucleo-economico` | Base: `main` @ `801d12a` | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-014](DEV-014.md) rev. 1.6

## 1. Resultado

O módulo `economy` passa a ser o único dono do caixa e do razão, com cobrança, recebimento, obrigações, teto e quitação das vencidas. Ainda não há quem peça dinheiro em produção: a carreira do jogador só ganha a seção vazia.

| Verificação | Início (`801d12a`) | Fim |
| --- | --- | --- |
| Arquivos de teste | 114 | 123 |
| Testes | 684, todos aprovados | 731, todos aprovados |
| Asserções | 19.278 | 19.929 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |
| Turno de 9 passos da §4.8 (meta 1.000 ms) | — | **483 ms** |

## 2. O que mudou

| Arquivo | Conteúdo |
| --- | --- |
| `core/domain/economy/ledger_kinds.gd` | Tabela fechada de tipos: sinal, classe, fase, obrigatório |
| `core/domain/economy/cost_cap.gd` | Recorte do catálogo; gasto, reserva e margem por temporada |
| `core/domain/economy/obligations.gd` | Forma, ordem, caixa livre, próximo vencimento, validação da seção |
| `core/domain/economy/economy_requests.gd` | Forma dos pedidos |
| `core/domain/economy/team_economy.gd` | Regras de uma equipe, iguais para jogador e IA |
| `modules/economy/economy_module.gd` | Descritor: aplica as regras à equipe do jogador |
| `entity_id_allocator.gd`, `career_ledger.gd` | Namespace `obligation` e lista fechada de referências do razão |
| `calendar_module.gd` | `economy` em `DEPENDS_ON` |
| `production_modules.gd`, `career_composition.gd` | Catálogo aberto antes do registro; recorte entregue ao `economy` |

Contratos: [CONTRATOS-TECNICOS §14](../CONTRATOS-TECNICOS.md) e [ESTADO-DA-CARREIRA §12](../ESTADO-DA-CARREIRA.md).

## 3. Testes existentes adaptados

Nenhum foi removido ou enfraquecido. Todos fixavam a lista de módulos de produção:

| Arquivo | Adaptação | Prevista na §3 |
| --- | --- | --- |
| `test_dev011_t02_registry` | Lista `["economy", "calendar"]`; o teste perdeu "only_calendar" do nome | Sim |
| `test_dev013_t02_section` | Idem, `DEPENDS_ON` e seções da carreira nova | Sim |
| `test_dev013_turns` (T12) | Save anterior abre também com a seção `economy` | **Não** |
| `test_t11_scope_regression` | `economy_module.gd` na lista exata de módulos | **Não** |
| `fixtures/modules/sample_modules.gd` | `descriptors()` agora recebe o leitor do catálogo | Sim (fixtures) |

`tests/fixtures/core_dev011/` não precisou mudar.

## 4. Decisões de implementação

A especificação não fixava estes pontos. Peço conferência:

| Ponto | Escolha | Motivo |
| --- | --- | --- |
| `EconomyModule.REQUESTS` | Lista vazia em produção; cada entrega acrescenta os seus | O registro recusa assinatura de evento sem publicador |
| Numeração das parcelas | Começa em 0 | Segue `installment ≥ 0` |
| `key` de compromisso | ID estável | Entra na identidade e no save |
| Cancelar sem parcela pendente; substituir sem compromisso anterior | Sem efeito; vale como registro | Recusar travaria a carreira se ocorresse dentro de `calendar.due` |
| Compromisso com a mesma chave ainda em aberto | Recusado, `duplicate_commitment` | Para trocar, existe a substituição |
| Validação da seção, além da §4.1 | Recusa pendente com data passada, vencida com data futura e caixa negativo | As duas primeiras travariam ou contradiriam o calendário |
| Lançamentos da abertura | Conferidos com a mesma tabela | A seção não sabe onde a abertura termina, e eles já a cumprem |
| `economy:projection` | `{days: [{date, balanceCents}]}`; vencidas saem hoje; até 31/12 da temporada seguinte | Limita o custo da consulta |

## 5. Aceite

| ID | Evidência |
| --- | --- |
| A01 | §1 e §3 |
| A02, A10 | T08/T10: três sequências aleatórias de 60 ações; contas refeitas no teste, sem as funções do módulo |
| A03, A08 | T04 |
| A04 | T01, T02, T05 |
| A05 | T02, T03 e T13 (A7) — **só nas regras puras**, porque o calendário ainda não vira a temporada |
| A06, A07, A12, A14 | T05 (inclui T06, T07 e T12), T13; 1.100 obrigações no mesmo instante |
| A09, A13 | T09, pela API de slots |
| A11 | §7 |

## 6. Mutações

Em cópias descartáveis, sobre os testes novos sem o T11. Controle: 45 de 45. **M1 a M18 detectadas**, e mais 12:
- variantes de M6, M11 e M18;
- `requester` ignorado e chave duplicada;
- agenda no passado e fase diferente da do tipo;
- margem do compromisso e prévia pela primeira parcela;
- quitação que para na primeira que não cabe;
- aviso no passado e caixa negativo no save.

## 7. Desempenho

Headless, contêiner da sessão. Razão com mais de 5.000 lançamentos, 500 obrigações, 420 vencendo, turno de 72 h:

| Turno | Tempo |
| --- | --- |
| 9 passos (meta 1.000 ms) | **483 ms** |
| 47 passos (só registro) | 1.845 ms |

A primeira versão levava cerca de 1.450 ms. Uma parte da queda veio do código: a validação da seção (57 → 11 ms por chamada) e o cálculo do vencimento eram caros. Outra parte veio do teste: a primeira medição incluía um diário de IDs guardado pelo módulo fictício, que não existe em produção. Com o diário, a versão final leva 728 ms, também dentro da meta.

## 8. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Tratados antes do PR: custo da validação da seção; cancelamento sem parcela pendente, que recusado travaria `calendar.due`; pendente com data passada no save, que travaria o calendário |
| `security-audit` | Save adulterado: tipos exatos (inclusive `1.0` no lugar de `1`), ID acima do int64, parcela duplicada, sinal e tipo do razão. Limite conhecido na §9 |
| `godot-gdscript-specialist` | Regras estáticas e puras; `Int64` verificado nas somas de dinheiro |
| `engine-reference/godot` | Provado na 4.7.2: `1` e `1.0` são a mesma chave de `Dictionary`, por isso o tipo é conferido antes do cache de datas |

## 9. Limites e pendências

- **W2:** o validador só conhece a data. `noticeAt` ou pendente adulterados para uma hora já passada do mesmo dia abrem, e o turno recusa com `due_in_past`, sem mudar a carreira. É o limite aceito na rev. 1.6.
- **PEND-014-01** (folha do mês corrente ou anterior) segue com a especificação da folha.
- **PEND-PERF011-01:** medida na §7; o custo por comando continua crescendo com o razão, dentro da meta.
