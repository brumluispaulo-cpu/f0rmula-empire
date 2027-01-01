# DEV-025B, parte 1 — Relatório de entrega: revisão mensal, mercado, transferência e obras

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 01/01/2027
Branch: `dev/025b-p1` | PR nº 210 | Base: `main` @ `665036c` | Executor: FEM-CCD
Autorização: criador, no pedido desta entrega | Especificação: [DEV-025B.md](DEV-025B.md) rev. 1.2, com a R-16 e a R-17 aprovadas em 27/12/2026 (PR nº 196)
Contratos: [CONTRATOS-TECNICOS.md §18 e §21](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA.md §15 e §17](../ESTADO-DA-CARREIRA.md), [SALVAMENTOS.md §6](../SALVAMENTOS.md)

## 1. Resultado

As 41 rivais passam a decidir. Todo dia 1, de fevereiro a dezembro, cada uma escolhe no máximo uma obra, um funcionário e um piloto, dentro do próprio caixa e do próprio perfil. Elas disputam os livres com o jogador e podem contratar quem trabalha em outra equipe, inclusive na dele. Quem perde alguém recebe a multa de rescisão. O mercado repõe os livres uma vez por mês.

Um ano de produção, jogado duas vezes, uma delas salvando e abrindo todo mês, dá o mesmo resultado:

| No ano | Medido |
| --- | ---: |
| Propostas das rivais | 291 |
| Obras | 68 |
| Pessoas que mudaram de equipe | 35 |
| Perdas por equipe da Bronze | de 0 a 3 |
| Perdas do jogador, com três contratados | 0 |
| Turnos parados por rival | 0 |

| Tempo, em contêiner Linux | Meta (§4.14) | Medido |
| --- | ---: | ---: |
| Dia 1, com as 41 decisões | 1,5 s | **1,15 s** |
| Dia 2, com as respostas | 1,0 s | **0,70 s** |

O save de 31/12 ocupa 2,9 MB sem compressão e tem 150 mil valores no total; o teto é de 300 mil só em `people`.

**Até a primeira revisão, nada muda:** em 31/1 o save é igual, byte a byte, ao da versão anterior, e assim fica até 31/12 com a revisão e a reposição desligadas (T16).

## 2. Autorizações nas telas de Mercado

- **PEND-028A-02, encerrada.** Saiu o aviso "nenhuma outra equipe disputa esta pessoa".
- **PEND-028B-06, encerrada.** O piloto rival é aberto pela pessoa, e não pela posição na lista. Se ele deixou a equipe, a tela volta a ela e avisa. `rivals:team` passou a trazer `personId`.

Nenhum arquivo da DEV-028C foi tocado.

## 3. O que mudou

| § | Mudança | Onde |
| --- | --- | --- |
| 4.1 | Catálogo 2.8.0, com `rival_decision_rules` | `data/catalogs/v2/`, `catalog_*.gd` |
| 4.2 a 4.5 | Revisão do mês: orçamento, contratação e obra | `rival_review.gd`, `rival_budget.gd`, `rival_hiring.gd`, `rival_works.gd` |
| 4.6 | Propostas das rivais, disputa, reposição e desempate | `team_market.gd`, `offer_resolution.gd`, `market_replenish.gd`, `market_module.gd` |
| 4.7 | Transferência entre equipes, limite de uma perda por mês | `transfer.gd`, `transfer_ledger.gd`, `rival_moves.gd`, `people_module.gd` |
| 4.9 | Tipos novos de lançamento; `restructured_installment` só nas rivais | `ledger_kinds.gd`, `economy_module.gd` |
| 4.11 | Aviso de perda, 1 hora depois, que para o turno uma vez | `market_section.gd`, `turn_summary.gd` |
| 4.13 | `people` 5, `market` 4, `rivals` 2, com os campos do segundo PR já presentes e vazios | seções e migrações |

`simulation/`, `application_session.gd`, `module_transaction.gd` e `LEDGER_KEYS` não mudaram.

**Arquivos além do §3 da especificação:** `rival_moves.gd`, `market_replenish.gd`, `transfer_ledger.gd` e `month_start.gd`, separados por assunto, e uma mudança pequena em `career_snapshot.gd`: a migração de uma seção pode receber o estado-base, que traz a data.

## 4. Onde a especificação deixava margem

Para a auditoria conferir uma a uma:

1. **Contratação de livre pelo jogador** continua em `market.person_hired`, mesmo com rival na disputa. O evento interno (E4) só sai quando uma rival é origem ou destino.
2. **Cotação** mostra a multa, mas não prevê a disputa com o contrato atual: o resultado depende de sorteio.
3. **`team_loss_limit` no envio** usa o mês da resposta, não o do envio.
4. **Reposição** desconta quem aceitou no mesmo instante e é pulada se o mercado nasceu no mesmo evento.
5. **Quadro-alvo** é o dos funcionários; o piloto tem a própria vaga.
6. **Custo da obra** inclui a manutenção a mais e a folha das vagas novas, pelo pedido médio das faixas na categoria. Não confere essa folha futura contra o teto.
7. **Jovens** não entram nas decisões nem no contexto da disputa; a parcela de empréstimo não entra no custo fixo. Os dois são do segundo PR.
8. **`people:contracted`** é uma consulta interna a mais, para a fotografia do mercado. De fora, responde como tipo inexistente.
9. **Aviso de perda no resumo do turno** (`home.stop_person_lost`) fica fora das telas de Mercado: sem ele, o turno pararia sem dizer por quê.
10. **Histórico do jogador** (`people:history`) passou a trazer a transferência, com a multa recebida em `penaltyCents`. O texto "Transferência" já existia na tela.

## 5. Aceite

| ID | Situação | Prova |
| --- | --- | --- |
| A04 | Atendido | T07, T13 |
| A05 | Atendido para obra e contratação | T08; venda, crédito, rescisão e jovem no segundo PR |
| A06, A16 | Atendido | T09, `test_dev025a_t11` |
| A11 | Atendido para obras e multas | T07: o save de 31/12 reabre com todas as conferências |
| A13 | Atendido | T13, `test_dev025a_t09`, `test_dev025a_t10` |
| A14 | Atendido | T16 |
| A15 | Metas atendidas; suíte no CI (OPS-CI-03) | T15; resultado no PR |
| Revisão, mercado, transferência e obras | Atendido | T01 a T06, T12, T17 |
| A10, A12 | Segundo PR | — |

## 6. Testes

**Novos:** 13 arquivos `test_dev025b_t*`, com `review_lab.gd` e `quiet_year.gd` de apoio. O T14 está junto do T07 e o T01, do T02. T10 e T11 são do segundo PR.

**Adaptados.** Nenhum foi removido, pulado ou afrouxado, com uma ressalva: a meta do dia 1 (última linha).

| O que mudou | Arquivos |
| --- | --- |
| Catálogo 2.8.0, 37 arquivos | `test_dev004_c03`, `c04`, `t02`, `t04`, `t08`, `t09`, `test_dev005_t02`, `t05`, `t07`, `test_dev006_t08`, `test_dev011_t15`, `test_dev012_t01`, `t03`, `t04`, `t08`, `t11`, `test_dev017_t09`, `test_dev018_t07`, `test_dev025a_t01` |
| `people` na versão 5, `market` na 4 e `rivals` na 2 | `test_dev013_t02`, `test_dev013_turns`, `test_dev014_t09`, `test_dev015_t07`, `test_dev020_t08`, `test_dev021c_t08`, `test_dev022_t08`, `test_dev023_t08`, `test_dev025a_t09` |
| A reposição do dia 1 muda quem está livre | `test_dev020_t04`, `test_dev022_t04`, `t09`, `test_dev023_t06`, `t07` |
| Desempate pela ordem do catálogo, e não pelo número da equipe | `test_dev020_t03` |
| Transferência ligada: forma nova de `Transfer.resolve` e ordem dos pedidos | `test_dev021_t07`, `t10` |
| Pessoa de rival pode receber proposta; consultas internas novas; `personId` dos pilotos | `test_dev025a_t05`, `t11`, `test_dev028a_t14` |
| Rival recebe multa e pode ter obra no save | `test_dev025a_t06`, `t10` |
| O ano em que o jogador fica igual ao de uma carreira sem rivais vale com a revisão desligada; com ela ligada, a disputa muda o mercado, e o ano é o do T07 | `test_dev025a_t07` |
| Tipos novos de lançamento; motivos novos, com texto e provocados de verdade | `test_dev014_t01`, `test_dev026a_t07`, `test_dev027b_t02`, `test_dev028a_t09`, `test_dev027a_t10`, `reason_table.gd` |
| Piloto rival aberto pela pessoa | `test_dev028b_t10`, `t11`, `t12` |
| Laboratórios sem o `rivals`: o `market` também deixa de escutar o que ele publica | `company_app.gd`, `people_lab.gd` |
| Saves adulterados que pulam dias ou meses: as obras e a revisão das rivais também precisam estar em dia. A recusa esperada não mudou | `test_sec020_a`, `tampered_lab.gd` |
| Aviso de que ninguém disputa, retirado: o teste confere que ele saiu | `test_dev028a_t05` |
| Arquivo novo na lista exata | `test_t11_scope_regression` |
| **Meta do dia 1, de 1,0 para 1,5 s**, como manda a §4.14, porque agora inclui as decisões | `test_dev025a_t12` |

**Mutações deste PR:** M1 a M19, M28, M29, M31, M32, M35, M39 a M46, M48 e M52, todas detectadas. M7, M16, M42 e M45 escaparam na primeira rodada, e os testes foram reforçados. Mais cinco minhas, detectadas: limite de perda no envio, multa fora da conferência de caixa, quem acabou de aceitar contado como livre, transferência fora do histórico e piloto rival pela posição.

A M16 foi detectada do lado do jogador. Do lado da rival, receber a multa antes ou depois de trocar a folha dá o mesmo resultado, porque receber não confere caixa; não há teste que as separe.

## 7. Revisão complementar

- **CCGS 1.3.0:** nenhum arquivo do pacote lido; o zip não está disponível nesta sessão (limitação registrada).
- **`code-review` do Claude Code** sobre `665036c...b75b7cd`: dois achados, os dois corrigidos.
  1. A transferência de uma pessoa do jogador não aparecia no histórico da equipe. Teste no T06.
  2. A comparação que ordena as propostas não era estrita quando o contrato atual era comparado com ele mesmo. Corrigida por prevenção: com 41 propostas em 33 arranjos, a forma antiga deu o mesmo resultado.
- **Revisão própria** nos eixos `code-review`, `security-audit`, `perf-profile`, `localize`, `ux-review`, `godot-gdscript-specialist` e `engine-reference/godot`:
  - segurança: 28 adulterações de save, cada uma recusada pelo próprio motivo; valor interno, potencial e proposta de rival fora de eventos e consultas públicas;
  - desempenho: o custo de cada salário é calculado uma vez por revisão;
  - textos: motivos `stayed_with_team` e `team_loss_limit`, avisos e lançamentos em pt-BR e en.

## 8. Limites e pendências

- **Segundo PR:** recuperação, reestruturação, crédito das rivais, academia, compensação por jovem e a resposta dos sete dias.
- **PEND-025B-03** continua: ainda não há tela para `market:targets` nem para `market:notices`. Hoje o jogador não consegue propor pela tela a quem trabalha numa rival; o comando já aceita.
- **PEND-025A-05** continua, até a virada de temporada.
- **Encerradas:** PEND-025A-03, -06 e -09, PEND-PERF025-08, PEND-028A-02 e PEND-028B-06. A PEND-025A-02 e a -08 terminam com o segundo PR, que traz o crédito.
- **Nada foi medido em aparelho** (DEV-026B).
