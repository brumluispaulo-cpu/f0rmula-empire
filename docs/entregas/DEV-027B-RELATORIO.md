# DEV-027B — Relatório: Empresa

Status: **aguarda auditoria** | Alvo: v0.2.0 | Data: 30/12/2026
Branch: `dev/027b-empresa` | Base: `main` @ `bdbc3cd` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 30/12/2026 14:00 | Especificação: [`DEV-027B.md`](DEV-027B.md) rev. 1.1

## 1. Resultado

A área Empresa abre com três abas. **Finanças** mostra caixa, teto, vencimentos, projeção, movimentações por mês e empréstimos. **Instalações** mostra as 14, com obra, melhoria, cancelamento e venda. **Contratos** mostra os sete espaços de patrocínio, o investidor e a reputação. Saves, versões de seção e catálogos não mudam.

| Critério | Situação | Prova |
| --- | --- | --- |
| A01 três abas, resto igual | Atendido | T09, T10 |
| A02 Finanças igual às consultas | Atendido | `t02_t05_screens` |
| A03 movimentações fecham | Atendido, em todo mês de um ano com todos os tipos do razão | T02, `t02_t05_screens`, T09 |
| A04 empréstimo | Atendido | T04, T06, `t02_t05_screens` |
| A05 instalações | Atendido, inclusive a recusa por vaga ocupada | T01, T06 |
| A06 contratos | Atendido | T05, `t02_t05_screens` |
| A07 confirmações | Atendido | T06, T07 |
| A08 aviso de contrato (T-11) | Atendido | T07 |
| A09 atraso, crise, 31/12 e fim | Atendido, na sessão e depois de carregar | T03, T07, T08 |
| A10 voltar, atalhos, vazio e erro | Atendido | T09 |
| A11 tamanhos e idiomas | Atendido | T11, capturas |
| A12 importações, arquivos e saves | Atendido: nenhum arquivo proibido da §3 tem diferença | T06, T10, verificador |
| A13 suíte local | SHA e RESUMO no PR | OPS-CI-02 |

## 2. O que mudou nos módulos

Só consultas, todas de leitura. Contratos em [`CONTRATOS-TECNICOS.md`](../CONTRATOS-TECNICOS.md) §§14.3, 15.4, 16.3, 16.4 e 17.5.

- **Novas:** `economy:movements` e `facilities:overview`.
- **Campos novos:** `economy:debt_limit`, `economy:loans`, `economy:delinquency`, `commercial:offers` e `commercial:contracts`.

## 3. Pontos que a auditoria deve conferir

| Ponto | O que fiz | Por quê |
| --- | --- | --- |
| Última seção e mês de Finanças | Ficam em `set_meta` da sessão aberta, fora do estado da carreira | A moldura recria o painel a cada visita e na troca de idioma. A §4.7 e o T09 pedem que os dois fiquem. Não vão para o save e somem com a troca de carreira |
| Atalho "Encerre um financiamento" | Abre Pessoas / Academia com `item_id` `""` | A DEV-028C (PR nº 199) propõe um destino próprio, `funded`. Ver PEND-027B-04 |
| `plan` das ofertas | Calculado uma vez por valor, e não por oferta | O avanço do tempo lê as ofertas a cada turno. Sem isso, o teste de +10% da DEV-030A (T12) reprovava |
| 80 chaves congeladas | Três mudam e 77 continuam comparadas | A especificação fala em 62 e 59, mas o arquivo da DEV-027A na `main` tem 80 |
| T12 com o elenco completo | Medido em 2/1, com parte das obrigações acrescentada pelo teste | A contratação leva 24 h, então 1/1 não tem o elenco. São 704 obrigações |
| "Cancelar obra" com a carreira encerrada | O bloqueio existe, mas não foi exercitado | Quando a carreira acaba, toda obra já terminou |

## 4. Desempenho

Contêiner, menor de até cinco medições, em ms.

| Situação | Resumo | Movimentações | Empréstimos | Instalações | Contratos | `facilities:overview` | Meta |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Um ano de razão | 10 | 8 | 7 | 16 | 6 | 6 | 100; `overview` 50 |
| Elenco, funcionários e jovens completos | 48 | 15 | 8 | 43 | 11 | 26 | 100; `overview` 50 |
| 20 empréstimos de 36 meses | 21 | 8 | 23 | 16 | 8 | 7 | Empréstimos 150 |
| Save pesado (13.000 lançamentos, 5.000 obrigações) | 120 | 70 | 8 | 284 | 11 | 228 | Só registro |

Instalações no save pesado ficou no que a especificação previa (§7: cerca de 280 ms).

**Avanço do tempo:** `commercial:offers` passou de 0,15 ms para 0,25 ms por consulta. Três meses em passos levam 205 a 209 ms, contra 192 a 193 ms do `advance` direto; na `main`, 204 a 206 e 192 a 198. O teste passa, com margem menor.

## 5. Testes

59 testes novos em 13 arquivos `test_dev027b_*`, e o fixture `tests/fixtures/ui/company_app.gd`, que abre o aplicativo inteiro na área.

**Mutações, em cópias descartáveis: 41, que cobrem os 39 itens da especificação. Todas detectadas.** M18 e M34 têm duas variantes. Para chegar a isso, os testes mudaram:

| Item | O que faltava |
| --- | --- |
| M1, M2, M14 e M28 | Nenhum teste comparava os números da tela com os da consulta. Criado o `t02_t05_screens` |
| M23, dado antigo depois de falha | O Resumo não estava na lista das vistas com falha de leitura |
| M36, ofertas sempre no dia 1 | Só a consulta era conferida com data diferente do dia 1. Agora a tela também |

**Testes adaptados:**

| Teste | Mudança |
| --- | --- |
| `dev007_t04_t06`, `dev030a_t08`, `dev030a_t11` | Empresa aberta. O teste do foco sem aba aberta passa a montar a área bloqueada |
| `dev015_t05`, `dev017_t03`, `dev017_t07` | Campos novos das consultas |
| `dev027a_t06_t07` | Os três textos da §4.6, letra por letra; os outros continuam iguais à cópia |
| `t11_scope_regression` | Os dois arquivos de texto de Empresa entram na lista exata. Faltavam na primeira rodada da suíte (`85f0e99`: 1.388 de 1.389), que apontou só isso |
| `dev027a_p1_scope` | Empresa pode usar o seletor de seções e o de quantidade |

## 6. Capturas

[`evidencias/DEV-027B/`](evidencias/DEV-027B/): 22 estados em 960 × 540, com texto normal e grande, nos dois idiomas (88 imagens).

## 7. Arquivos

Só os previstos na §3 da especificação. `start_panel.gd` não precisou mudar. A linha de registro dos textos está em `ui/composition/localization_setup.gd`.

## 8. Pendências

| ID | Situação |
| --- | --- |
| PEND-027B-01; L-02, L-03, L-07 e L-09 | **Resolvidas** |
| PEND-027B-02 e PEND-027B-03 | Abertas, sem mudança |
| **PEND-027B-04** | **Nova:** quando a DEV-028C entrar, trocar o destino do atalho da academia de `""` para `funded`, se esse código for aprovado. É uma linha em `facilities_view.gd` |

## 9. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria, sobre a diferença inteira:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Telas e consultas relidas contra as §§4.1 a 4.9. Dois problemas encontrados durante o trabalho e corrigidos: seção e mês se perdiam ao voltar do menu, e as ofertas ficaram lentas (§3) |
| `ux-review` | 88 capturas vistas. O motivo do botão bloqueado passou a ocupar a largura toda |
| `localize` | Paridade dos idiomas, dono único e nenhum código na tela conferidos por teste |
| `perf-profile` | §4 |
| `godot-gdscript-specialist` | Tipos nas interfaces; só o painel executa comandos |
| `engine-reference/godot` | Comportamento conferido por teste no 4.7.2-stable |
