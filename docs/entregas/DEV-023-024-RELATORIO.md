# DEV-023+024 — Relatório de entrega: academia e evolução

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 26/12/2026
Branch: `dev/023-024-academia` | Partiu da `main` @ `7c35aac`; tem mescladas a `3d49f6b` e a `23fff47` (PRs nº 182, 184 e outros, só documentos) | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-023+024](DEV-023-024.md) rev. 1.3, autorizada pelo criador em 26/12/2026

> CI do GitHub suspenso por custo (OPS-CI-02). A suíte completa local é rodada no último commit; o SHA e a linha RESUMO ficam em comentário no PR.

## 1. Resultado

A carreira passa a ter academia. Nascem 12 jovens de 16 ou 17 anos, e a equipe financia de 1 a 4, conforme o nível do centro de treinamento. Cada um custa US$ 15 mil por mês e evolui no dia 1, se o mês estiver pago. A partir dos 18, pode assinar com a equipe pela proposta normal e vira piloto com a evolução que tinha. O jogador também guarda um filtro e uma lista de até 24 observados.

Declínio, aposentadoria, geração anual, prioridade de sete dias e compensação de 150% existem como regras puras, testadas e sem ligação ao jogo. Os pilotos contratados não evoluem na 0.2.0.

Um save da DEV-021+022 abre com tudo o que tinha, e os jovens nascem no primeiro vencimento do calendário. O catálogo sobe para a 2.6.0. O snapshot continua na v5; `people` e `market` passam à versão 3, e nasce a seção `academy`. Não há tela nova.

| Verificação | `main` @ `7c35aac` | Com a entrega |
| --- | --- | --- |
| Arquivos de teste | 180 | 191 |
| Testes | 1.046 | 1.099 |
| Catálogos | 32, com 304 registros | 32, com 306 registros |

As ferramentas Android, na parte simulada, passam nas 357 verificações.

## 2. O que mudou

| Arquivo | Conteúdo |
| --- | --- |
| `modules/academy/` | Seis comandos, quatro consultas, vencimento do dia 1 e conferência na abertura |
| `core/domain/academy/` | Seção, mensalidade, regras do financiamento, filtro e lista, prioridade |
| `core/domain/drivers/evolution.gd` | Ganho, declínio e aposentadoria, em conta inteira |
| `core/domain/drivers/season_aging.gd` | Fechamento da temporada na ordem da LAC-16 e geração anual, sem ligação |
| `core/domain/people/driver_band.gd` | Faixa do jovem pela média interna: o único lugar onde ela existe |
| `core/domain/market/youth_generation.gd` | Os 12 jovens, no fluxo de sorteio do mercado |
| `modules/people/`, `modules/market/` e suas regras | Papel de jovem, treino, troca por piloto, faixa do envio; migrações 2 → 3 |
| `ledger_kinds.gd`, `economy_module.gd`, `entity_id_allocator.gd` | `academy_fee`, três pedidos e o ID `academy_funding` |
| `career_session.gd` | `academy.training_requested` na lista de eventos internos |
| `data/catalogs/v2/`, esquema e regras de conteúdo, `tools/` | Catálogo 2.6.0 |
| `localization/` | 18 textos em pt-BR e en |

Contratos: [CONTRATOS-TECNICOS §18 e §19](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA §15 e §16](../ESTADO-DA-CARREIRA.md), [CATALOGOS](../CATALOGOS.md) e [SALVAMENTOS §6](../SALVAMENTOS.md).

`LEDGER_KEYS`, `simulation/`, `module_transaction.gd`, `application_session.gd`, `modules/commercial/`, `modules/facilities/` e a forma da base não mudaram. Em `career_session.gd`, só a lista de eventos internos.

## 3. Desvios da especificação

| Ponto | O que foi feito | Motivo |
| --- | --- | --- |
| Ordem do fechamento e geração anual fora de `evolution.gd` | Ficam em `season_aging.gd` | O `people` usa `evolution.gd`, e o fechamento usa o `people`: num arquivo só haveria dependência circular |
| `academy` e `driver_development` no esquema 2, `market_rules` no 3 | A especificação não citava | O formato mudou, e o leitor da 2.5.0 não aceita os campos novos (TD-13) |
| 306 registros | Mais uma classe do teto e `youth_market_rules:standard` | Parâmetros dos jovens num registro próprio, como os dos pilotos |
| `catalog_set_validator.gd` fora da §3 | Confere idades dos jovens e parâmetros do treino | Um valor que deixe resto na conta do ganho é recusado na leitura |
| `apply_gain` recebe `record` e `rules`, e `train` faz o mês inteiro | A assinatura da §4.6 não trazia as regras | As regras vêm do catálogo |
| Recusas `not_funded` e `filter_shape` | Não estavam na lista | Trocar prioritários ou encerrar sem financiamento; mínimo malformado |
| `README` de `data/`, `modules/` e `tools/android/` | Versão, contagens e regras da academia | Citavam a 2.5.0 |

## 4. Decisões de implementação

A especificação não fixava estes pontos. Peço conferência:

| Ponto | Escolha | Motivo |
| --- | --- | --- |
| `cash_unavailable` | Leva em `cause` o motivo do `economy` | A tela distingue caixa curto de crise |
| Jovem que faz 24 no meio do ano | Continua jovem até a virada, e o save dele abre. Mas não pode ser financiado de novo | A saída aos 24 é da virada (LAC-16) |
| Treino pedido para quem assinou no mesmo instante | Ignorado | Recusar pararia o calendário |
| Mensalidade no save | Recusada se não tiver financiamento ou se a chave for de um número ainda não usado | A primeira cobraria sem haver jovem; a segunda impediria um financiamento futuro |
| `people:youths` | Consulta interna, para a `academy` | O módulo não lê a seção de outro |
| `academy:quote` | Traz `evolvesThisSeason` | Em dezembro se paga, mas o treino só vem depois da virada |
| `retirementAnnouncedSeason` | Não é campo aceito no save | Nada o grava até a virada |

**Contrato de escrita da PERF-025.** Toda regra nova troca a lista ou monta outra. O DEV-023 T10 prova com as seções travadas: financiar, trocar, encerrar, treinar, assinar, observar e migrar não escrevem no que receberam, e só o jovem ou o financiamento alterado é objeto novo.

## 5. Testes existentes adaptados

Nenhum foi removido ou enfraquecido.

| Motivo | Arquivos |
| --- | --- |
| Catálogo 2.6.0, 306 registros, versões de esquema, nove classes do teto | `dev004_c03`, `dev004_c04`, `dev004_t02`, `dev004_t04`, `dev004_t08`, `dev004_t09`, `dev005_t02`, `dev005_t05`, `dev005_t07`, `dev006_t08`, `dev011_t15`, `dev012_t01_t02`, `dev012_t03`, `dev012_t04`, `dev012_t08`, `dev012_t11`, `dev014_t01`, `dev017_t09`, `dev018_t07` |
| 12 pessoas a mais na abertura | `dev007_t04_t06`, `dev020_t04`, `dev020_t08`, `dev022_t04` |
| Seções na versão 3, seção e módulo `academy` | `dev011_t02`, `dev013_t02`, `dev013_turns`, `dev014_t09`, `dev015_t07`, `dev018_t05`, `dev020_t08`, `dev021_t07`, `dev022_t08`, `t11_scope_regression` |

- **`dev020_t04`:** o estado do sorteio depois dos pilotos é o de antes, 58791026; depois dos jovens, 1856193677.
- **`dev020_t09`:** o cenário de desempenho ganha os 12 jovens e quatro financiados. A meta não mudou.
- **`sec020_a`:** o cenário que avança a data do save avança também a da próxima evolução, que o save agora confere.
- **`legacy_saves.gd`:** ganha três saves reais gravados com o código da `7c35aac`: rascunho e carreira em 1/6, antes e depois da fase `notice`.

## 6. Aceite

| ID | Evidência |
| --- | --- |
| A01 | §1 e §5 |
| A02 | DEV-023 T01. O primeiro e o último jovem e o estado do sorteio foram conferidos por uma conta separada, em Python |
| A03 | DEV-023 T07: venda recusada com vaga ocupada; T11, `academy:capacity` |
| A04 | DEV-023 T06: ano inteiro, entrada, dezembro, caixa que cobre só a entrada, vencida e paga depois |
| A05 | DEV-023 T02: o limite anual exato em 12 meses nas cinco faixas de idade, potencial e fração de entrada; T06, na carreira |
| A06 | DEV-023 T03 e T07; T11 percorre as colunas da consulta |
| A07 | DEV-024 T04 |
| A08 | DEV-024 T05 |
| A09 | DEV-023 T07: conserva a evolução e não muda mais até dezembro |
| A10 | DEV-023 T08: reabre idêntico, mesmo futuro byte a byte, três saves reais, 73 adulterações, cada uma pelo próprio motivo; T11, filtro e lista |
| A11 | DEV-024 T09; §8 |

O filtro da linha T03 da §6 da especificação está no DEV-023 T11, junto da lista de observação.

## 7. Mutações

Em cópias descartáveis, 63 ao todo: **M1 a M18 detectadas**, algumas com mais de uma forma, e mais 39 próprias (seção, datas, mensalidades, assinatura, fechamento da temporada, contrato de escrita).

Quatro escaparam na primeira rodada, por falta de teste, e uma quinta porque a mutação estava mal escrita. Os casos entraram nos testes, e nenhuma escapa:

- `academy.training_requested` fora da lista de eventos internos: o teste não passava por um dia 1.
- Mensalidade vencida de um financiamento que ainda não existe.
- As duas datas da evolução adiantadas juntas, pulando um mês.
- Mensalidade registrada como voluntária, que a crise recusaria.

## 8. Desempenho e tamanho do save

Headless, contêiner da sessão, em série e sem outra carga; duas execuções de cada lado, alternadas. Cenário da DEV-019+020 §4.10 com os 12 jovens e quatro financiados:

| Turno | `main` @ `7c35aac` | Com a entrega | Meta |
| --- | --- | --- | --- |
| 9 passos | 172 a 188 ms | **192 a 205 ms** | 1.000 ms |
| 12 passos | 267 e 273 ms | 286 e 305 ms | só registrado |

Nesse cenário a academia recebe as vagas do nível 4 com o centro no nível 1, para pesar quatro financiados sem mudar as obras.

**Save:** a seção `academy` tem 1 KB com quatro financiados, e os 12 jovens somam 4,3 KB em JSON compacto.

## 9. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Usei no lugar o `code-review` próprio do Claude Code, que não é do pacote, e uma revisão minha nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Dois achados da ferramenta e um meu, todos corrigidos (abaixo) |
| `security-audit` | Listas da evolução, filtro, lista, financiamentos e mensalidades conferidos por forma, limite e coerência. O que o save não prova está na §10 |
| `perf-profile` | §8 |
| `localize` | 18 textos em pt-BR e en, com teste nos dois idiomas |
| `godot-gdscript-specialist` | Regras estáticas, puras e tipadas; recortes somente leitura |
| `engine-reference/godot` | Nenhuma API nova do motor |

1. **Limites do save presos ao catálogo.** Um catálogo futuro com limite menor impediria de abrir saves com mais observados. Os limites do save passaram a ser constantes do código, como manda a D2 da rev. 1.3, com teste.
2. **Nomes de campo da versão de trabalho da rev. 1.3.** Eu tinha partido do PR nº 182 ainda aberto. Os campos passaram a `maxWatchedYouths` e `maxFilterMinimums`, os da especificação integrada.
3. **Versão de esquema parada** em três catálogos cujo formato mudou (§3).

## 10. Limites e pendências

- **PEND-023-03 (nova, para decisão do criador):** nenhuma consulta devolve o filtro gravado. `academy:list` o aplica, mas a tela da DEV-028C precisará dele para mostrar o que está escolhido. A especificação não prevê a consulta, então não a criei.
- **PEND-023-01**, **PEND-024-01**, **PEND-024-02** e **PEND-025-ACAD-01:** como na especificação.
- **O que o save não prova:** que `pendingEntryBp` corresponde ao dia de entrada e que `progress` corresponde aos treinos feitos. Um valor editado dentro dos limites é aceito.
- **Coerência entre `people` e `market`:** limite já registrado na DEV-019+020. Uma proposta com faixa para quem não é jovem só existe em arquivo editado e é respondida sem parar o turno.
