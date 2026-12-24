# DEV-013 — Relatório de entrega: Calendário gerencial

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 23/12/2026
Branch: `dev/013-calendario` | Base: `main` @ `7282fc7` | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-013 rev. 1.4](DEV-013.md) | Autorização: criador, 23/12/2026 18:12, com as notas N1–N3 do parecer
Contrato: [CONTRATOS-TECNICOS.md §13](../CONTRATOS-TECNICOS.md) e [ESTADO-DA-CARREIRA.md §11](../ESTADO-DA-CARREIRA.md)

## 1. Resultado

A carreira passa a ter hora e a avançar em turnos de até 72 h, que param no primeiro vencimento obrigatório ou no fim da temporada. Nenhum módulo tem vencimentos ainda e nenhuma tela usa o turno: para o jogador, a única mudança é o aviso de conversão ao abrir um save anterior.

**Ponto que pede decisão:** a meta de desempenho da §8 é cumprida quando os vencimentos são derivados pelo módulo, mas **não** quando os 5.040 itens ficam guardados no save (3,3 s no pior turno). O custo é do núcleo da DEV-011 e aparece também com o crescimento do razão. Ver §8 e PEND-DEV013-01.

| Verificação | Início (`7282fc7`) | Fim |
| --- | --- | --- |
| Arquivos de teste | 104 | 109 |
| Testes | 618, todos aprovados | 660, todos aprovados |
| Asserções | 17.593 | 18.428 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |

As contagens são da suíte completa, dividida em quatro processos independentes. Catálogos, `tools/`, ferramentas Android e arte não foram alterados; quem os confere é o CI do PR. Os 618 testes da base continuam na suíte, um deles renomeado (§7), e 42 são novos.

## 2. O que foi feito

| Requisito | Onde |
| --- | --- |
| Instante, posição, ordem das fases e regra de agendamento (§4.1, §4.5, N2) | `core/domain/time/sim_instant.gd` (novo) |
| Contagem de dias, sem mudar validação nem comparação | `core/domain/time/sim_date.gd` |
| `now_instant()` e `position()` | `time_port.gd`, `career_state_time_source.gd` |
| `ctx.time` com a posição de `calendar:now` (R2, R3) | `core/application/module_transaction.gd` |
| Módulo `calendar`: seção, `calendar:step`, `calendar:now`, `calendar.due`, `calendar.stepped` | `modules/calendar/calendar_module.gd` (novo) |
| Turno de até 72 h | `core/application/time/turn_service.gd` (novo) |
| Registro em produção | `ui/composition/production_modules.gd` |
| TD-01 (data evoluída restaura) e TD-19 (dois relógios) | teste em `test_dev013_turns`; `ESTADO-DA-CARREIRA.md` §11 |

Não foram tocados `career_creation.gd`, `career_handlers.gd`, catálogos, `persistence/`, `simulation/`, telas nem o formato do save fora da seção `calendar`.

## 3. Notas do parecer

- **N1.** O turno confere antes do primeiro passo: horas, sessão bloqueada, reentrância e carreira sem equipe. Todos saem com o erro original. `due_processing_refused` só é usado para recusa durante um passo. Sequência esgotada também mantém o código próprio (`OVERFLOW`).
- **N2.** A lista de fases e a comparação de posições ficam em `sim_instant.gd`, com `check_schedule` pronta para os módulos chamarem.
- **N3.** Os dois casos têm teste: o módulo que segue a regra é recusado com `schedule_in_past` (convertido em `due_processing_refused` no turno), e um módulo fictício que a ignora cai na defesa `due_in_past` no passo seguinte.

## 4. Decisões de implementação

Pontos que a especificação deixa abertos, para conferência:

1. Falha de passo é uma falha (`Result`), e o turno parcial vai no contexto, em `turn`: `{from, to, stoppedBy: "error", steps}`.
2. `calendar:now` com resposta inválida, ou com data diferente da do estado-base, falha com `calendar_now_invalid`. A especificação só previa a consulta ausente.
3. `next_due` ausente ou com falha: `next_due_failed`. Malformado: `next_due_invalid`, com o campo em `cause`. Itens fora da ordem de `key` são recusados, e não reordenados.
4. O `calendar` é o último da lista de produção, porque depende dos módulos com vencimentos.
5. A posição é calculada uma vez por transação e refeita quando o `calendar` ou o estado-base muda. Sem isso, cada manipulador copiava a carreira de novo; o turno ficou cerca de 17% mais rápido.

## 5. Aceite

| ID | Situação | Evidência |
| --- | --- | --- |
| A01 | Atendido | §1, §7 |
| A02 | Atendido | `test_t04_empty_turns` |
| A03 | Atendido | `test_t04_stops_at_first_mandatory` |
| A04 | Atendido | `test_t09_every_month_boundary` (dia 1 às 0h e último dia às 23h dos doze meses), `test_t08_opening_instant` |
| A05 | Atendido | `test_t05_*` |
| A06 | Atendido | `test_t10_save_after_stop_through_slots` |
| A07 | Atendido | `test_t10_replay`, com os bytes do save iguais |
| A08 | Atendido | `test_t09_season_end` |
| A09 | Atendido | `test_t11_*`, `test_t07_past_phase_while_processing` |
| A10 | Atendido | `test_t12_previous_saves_and_notice` (quatro saves reais da 0.1.x), `test_t12_v3_without_section_and_older_app` |
| A11 | Atendido | `test_t12_career_without_team` |
| A12 | **Atendido com ressalva** | §8: dentro da meta com o vencimento derivado; fora dela com a lista no save |
| A13 | Atendido | `test_t14_*`, `test_check_schedule` |

## 6. Testes novos

| Arquivo | Testes | Cobre |
| --- | --- | --- |
| `test_dev013_t01_sim_instant` | 8 | T01, com as 8.760 horas de uma temporada; porta de tempo |
| `test_dev013_t02_section` | 3 | T02; composição de produção |
| `test_dev013_steps` | 15 | T03, T05, T06, T07, T08, T11, T14, T15 |
| `test_dev013_turns` | 13 | T04, T09, T10, T11, T12 |
| `test_dev013_t13_performance` | 3 | T13 |

A fixture `tests/fixtures/modules/due_modules.gd` traz os módulos fictícios com vencimentos e a economia sintética.

## 7. Testes e fixtures existentes adaptados

| Item | Mudança | Motivo |
| --- | --- | --- |
| `test_dev011_t02_registry::test_production_list_is_empty` | Renomeado para `test_production_list_is_only_calendar`; espera a lista e a pasta exatas `calendar` | A lista de produção deixou de ser vazia |
| `test_t11_scope_regression::test_future_layers_have_no_business_code` | `modules/` conferida por lista exata de dois arquivos; `assets/` igual | Primeiro módulo de produção |
| `test_dev008_t05_t07_policy_determinism::test_t06_restore_is_deterministic` | A sessão nasce com o registro de produção | Os slots restauram com ele e acrescentariam a seção |
| `test_dev011_t16_creation_proof::test_unknown_origin_through_slots` | A restauração direta recebe o registro de produção | Sem ele a recusa seria por seção desconhecida, antes da origem |
| Fixture `sample_modules.gd` | O `calendar` fictício responde `calendar:now` (0h, sem fase); função `production()` | R3 e os dois casos acima |

Nenhuma asserção foi retirada. Em `test_dev003_t10_scope.gd` mudou só um comentário que dizia "vazia". Nenhum outro teste existente precisou de ajuste.

## 8. Desempenho

5.040 itens (42 equipes × 120, 10% obrigatórios), headless, no contêiner da sessão, um processo por vez. Meta: 1.000 ms no pior turno de 72 h.

| Cenário | Pior turno | Passos nele | Média | Turnos e passos na temporada |
| --- | --- | --- | --- | --- |
| Espalhada | **479 ms** | 43 | 91 ms | 503 e 4.849 (até 47 num turno) |
| Dia 1 de cada mês | **116 ms** | 7 | 15 ms | 128 e 84 (até 7 num turno) |
| Dia 1, lista guardada nas seções | **3.263 ms** | 7 | — | só o primeiro turno |

Nenhum estouro do limite de eventos. Com quatro processos disputando a máquina, a espalhada chegou a 979 ms: num runner lento a margem é pequena.

**Como medi.** Nos dois primeiros cenários, a lista ordenada fica no módulo e a seção guarda só o índice da frente. As 42 equipes cobram, e só a parte da equipe do jogador vai ao razão, que termina com 125 lançamentos.

**O que a meta não mostra.** A cada passo, o núcleo da DEV-011 copia e valida o estado inteiro mais de uma vez. O tempo cresce com o que está guardado, e não com o que vence:

- 5.040 itens em seções: 0,3 a 0,5 s por passo, mesmo sem nada a processar;
- razão: cerca de 0,03 ms por lançamento só na validação, a cada passo. Com 555 lançamentos, cada passo custa de 33 a 40 ms, então um turno com uns 25 a 30 passos já chega à meta.

**Correção sobre a minha auditoria.** Os números que apresentei no parecer da rev. 1.2 (51 e 69 ms) vieram de um protótipo com a lista fora da seção salva e sem lançamentos no razão. Estavam certos para aquele cenário, mas eu não disse que o custo do estado ficava de fora. A meta da §8 foi mantida com base neles.

O terceiro cenário fica na suíte registrando o tempo e conferindo a entrega, **sem** reprovar pela meta. A regra "guardar pouco na seção" está em `modules/README.md`.

## 9. Mutações

Cada uma em cópia descartável, sobre 75 testes (DEV-013 sem o desempenho, e DEV-011 T02 a T09). Controle sem mutação: 75 de 75.

| Mutação | Testes que reprovam |
| --- | --- |
| M1 empate de posição ignora a fase | 11 |
| M2 só o primeiro item da posição | 2 |
| M3 limite de 72 h desligado | 1 |
| M4 trava de temporada fora do comando; e também fora do turno | 2; 3 |
| M5 hora não gravada na seção | 9 |
| M6 sem `advance_date` ao virar o dia | 13 |
| M7 todas as fases numa transação | 2 |
| M8 cursor não gravado | 5 |
| M9 agendamento no passado aceito; e só na posição atual | 4; 3 |
| M10 cursor gravado por índice | 2 |
| X1 turno sem conferir a equipe (N1) | 1 |
| X2 recusa sem conversão | 2 |
| X3 sem a defesa `due_in_past` | 2 |
| X4 posição velha na cascata | 5 |
| X5 `calendar:now` ausente em silêncio | 1 |
| X6 fase zerada quando o limite é agora | 2 |
| X7 turno para sem concluir o instante | 2 |
| X8 fase reservada aceita | 1 |
| X9 fronteira da temporada não informada | 2 |
| X10 ordem das chaves não conferida | 1 |

Na primeira rodada, M8 e X3 travavam dois módulos fictícios que reagendavam a si mesmos. Os testes foram ajustados para reprovar em vez de travar, e as duas foram repetidas.

## 10. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Corrigidos antes do PR: medição de desempenho que não incluía o custo do estado (§8); posição recalculada a cada manipulador; dois testes que travavam sob mutação; filtro do script de mutações que rodava só dois arquivos e dava falso "não detectada" (todas repetidas) |
| `godot-gdscript-specialist` | Tipos explícitos, funções estáticas puras no domínio, cópias na entrada e na saída da porta de tempo, sem estado estático mutável |
| `engine-reference/godot` | Divisão e resto só com inteiros não negativos; `Callable.bind` acrescenta a dependência depois dos argumentos da transação; sem relógio real fora dos testes |

## 11. Limitações e pendências

- Nenhum APK foi gerado. O limite de 3 s no aparelho (029F) fica para a primeira entrega com APK, como a §8 prevê.
- Nada usa o turno em produção: ele foi exercitado só com módulos fictícios.

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-DEV013-01 | O custo de um passo cresce com o estado guardado: a meta de 1.000 ms não resiste a 5.040 itens em seções nem a um razão de algumas centenas de lançamentos num turno com muitos passos | Decidir antes da DEV-014, que faz o razão crescer: validar só o que mudou no passo, ou arquivar lançamentos por temporada. Mexe no núcleo da DEV-011, fora da §3 |
| PEND-DEV013-02 | `docs/SALVAMENTOS.md` §6 diz que `modules` é "vazio em produção", e `core/README.md` não cita `sim_instant.gd` nem `application/time/`. Fora da lista da §3 | Ajuste documental, junto com PEND-DEV012-01 |
| PEND-DEV013-03 | O teste da distribuição espalhada leva cerca de 50 s e o da meta usa tempo de parede | Reavaliar junto com a 01; o passo mais barato resolve os dois |
