# DEV-018 — Relatório de entrega: instalações

Status: **aguarda auditoria independente e autorização do criador** | Alvo: v0.2.0 | Data: 25/12/2026
Branch: `dev/018-instalacoes` | Base: `dev/016-017-fluxo-emprestimos-insolvencia` (PR nº 154, ainda sem merge); passa à `main` quando ele for integrado | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-018](DEV-018.md) rev. 1.2

> CI do GitHub suspenso por custo (OPS-CI-02). A suíte completa local é rodada no último commit; o SHA e a linha RESUMO ficam em comentário no PR.

## 1. Resultado

A equipe constrói, melhora e vende instalações, e cancela obras. A obra é paga no pedido e termina no dia marcado, parando o turno. As instalações passam a cobrar manutenção mensal pelo nível em operação, inclusive as da abertura: **toda carreira passa a pagar manutenção desde janeiro, ou desde o primeiro dia 1 depois de abrir um save anterior**. O catálogo sobe para a 2.3.0. O snapshot continua na v5, com uma seção nova, `facilities`. Não há tela nova.

| Verificação | Início (`9ba1ce9`, #154) | Fim |
| --- | --- | --- |
| Arquivos de teste | 143 | 152 |
| Testes | 848, todos aprovados | 891, todos aprovados |
| Asserções | 22.636 | 23.615 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |
| PCK (`verify_catalog_pck.sh`) | aprovado | aprovado nos dois presets, com os controles negativos |
| Ferramentas Android (parte simulada) | 358 de 358, com `shellcheck` | 357 de 357; o `shellcheck` não está instalado nesta sessão |

O início é o publicado no PR nº 154. A branch inclui o `9ba1ce9`, com o limite de 20 empréstimos (PEND-016-03) e a `main` em `33f2f08`.

## 2. O que mudou

| Arquivo | Conteúdo |
| --- | --- |
| `core/domain/facilities/facility_slice.gd` | Recorte do catálogo; recusa política que o código não implementa |
| `core/domain/facilities/facility_costs.gd` | Custo, prazo, conclusão, manutenção, venda e devolução |
| `core/domain/facilities/facility_capacity.gd` | Vagas por instalação e nível |
| `core/domain/facilities/upkeep.gd` | Manutenção como compromisso: registro e mudança de nível |
| `core/domain/facilities/facilities_section.gd` | Seção do save: forma, vencimentos e conferência com a base e o razão |
| `core/domain/facilities/team_facilities.gd` | Regras das obras, da venda e do cancelamento de uma equipe |
| `modules/facilities/` | Quatro comandos, cinco consultas, dois eventos próprios |
| `core/domain/economy/recurring.gd` | `includeCurrentDay`, só para a manutenção |
| `core/domain/economy/ledger_kinds.gd`, `cashflow.gd` | `facility_sale` e `facility_cancel_refund`; linha "patrimônio" (`assets`) no relatório mensal |
| `modules/economy/economy_module.gd`, `modules/calendar/calendar_module.gd` | Pedidos assinados; `facilities` entre os módulos com vencimento |
| `core/domain/career/entity_id_allocator.gd` | `facility_work`, também no razão |
| `ui/composition/production_modules.gd` | Módulo e recorte na produção |
| `data/catalogs/v2/`, `catalog_schema.gd`, `catalog_content_rules.gd`, `tools/` | Catálogo 2.3.0 |
| `localization/` | Oito textos em pt-BR e en |

Contratos: [CONTRATOS-TECNICOS §17](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA §14](../ESTADO-DA-CARREIRA.md), [CATALOGOS](../CATALOGOS.md) e [SALVAMENTOS §6](../SALVAMENTOS.md).

## 3. Desvios da especificação

| Ponto | O que foi feito | Motivo |
| --- | --- | --- |
| `core/domain/economy/cashflow.gd` fora da §3 | Bloco `assets` e o fechamento | A §3 põe o relatório em `modules/economy/`, mas a conta está nesse arquivo desde a DEV-016 |
| `data/README.md` e o teste das ferramentas Android fora da §3 | Versão 2.3.0 | Citavam a 2.2.0 |
| `career_composition.gd`, autorizado | Não alterado | O recorte é montado em `production_modules.gd` |

`persistence/`, `simulation/`, `core/application/`, `modules/commercial/` e a forma da base não mudaram.

## 4. Decisões de implementação

A especificação não fixava estes pontos. Peço conferência:

| Ponto | Escolha | Motivo |
| --- | --- | --- |
| Parcela de hoje na venda | Fica o valor **registrado**, lido de `economy:obligations`, e não o do nível atual | Duas vendas no mesmo dia 1 baixariam a parcela para o nível intermediário |
| Data do pedido no save | `orderedAt` tem de ser o dia do lançamento da obra | Sem isso, mudar as duas datas no arquivo adiantaria a conclusão |
| `maintenanceFrom` no save | Só hoje ou amanhã, à 0h, na mesma temporada | É tudo que o código grava |
| Recusas sem motivo na especificação | NOT_FOUND `unknown_facility`, `unknown_instance`, `unknown_work` | Padrão dos outros módulos |
| Ordem das recusas da venda | Obra em andamento antes do mínimo da categoria | — |
| Vencida de manutenção de instalação vendida | Continua devida | A troca de compromisso só alcança as pendentes |
| Fase de `facility_sale` e `facility_cancel_refund` | `income`, como as outras receitas; não é usada, porque entram na hora | A tabela exige uma fase existente |
| `facilities:quote` sem caixa ou em crise | Mostra a obra e o motivo | A tela precisa do preço mesmo quando não cabe |
| `saleInflationCorrection` | O código não o lê | Nenhum código de produção pode ler dado dormente (teste da DEV-012) |

## 5. Testes existentes adaptados

Nenhum foi removido ou enfraquecido.

| Motivo | Arquivos |
| --- | --- |
| Catálogo 2.3.0 e `facility_policy` na versão 2 | `dev004_c03`, `dev004_c04`, `dev004_t02`, `dev004_t04`, `dev004_t08`, `dev004_t09`, `dev005_t02`, `dev005_t05`, `dev005_t07`, `dev011_t15`, `dev012_t01_t02`, `dev012_t03`, `dev012_t04`, `dev012_t08`, `dev012_t11`, `dev017_t09` |
| Módulo novo na lista de produção e seção nova | `dev011_t02`, `dev013_t02`, `dev013_turns`, `dev014_t09`, `dev015_t07`, `t11_scope_regression` |
| Dois tipos de lançamento novos | `dev014_t01` |
| Manutenção na abertura | `dev007_t04_t06`, `pend_015_03_overview` |

Mudanças que vão além de trocar um valor:

- **`dev011_t17`:** o controle "ninguém responde por instalações" deixou de ser verdade. Agora tira a seção do responsável e espera a mesma recusa. O exemplo de seção desconhecida passou de `facilities` a `staff`.
- **`dev012_t01_t02` e `dev012_t11`:** a situação aninhada e a lista de dados dormentes usavam `saleRecoveryBp`, que ficou ativo. Agora usam `saleInflationCorrection`.
- **`dev007_t04_t06`:** a abertura aloca mais 60 IDs, das parcelas de manutenção de cinco instalações.
- **`pend_015_03_overview`:** o primeiro turno também paga quatro manutenções. As linhas de patrocínio e transmissão são conferidas na posição delas.
- **`commercial_lab.gd`:** monta o `economy` só com o pedido do `commercial`, porque ali não há `facilities` que publique os outros.
- **`legacy_saves.gd`:** ganha dois saves reais gravados com o código da DEV-017 (`316f28b`), um deles de 31/1.

## 6. Aceite

| ID | Evidência |
| --- | --- |
| A01 | §1 e §5 |
| A02 | T01: os 14 tipos, todos os níveis, contra a tabela do GDD |
| A03 | T03, T05: por um centavo, o pedido é desfeito por inteiro |
| A04 | T01, T03, T05 |
| A05 | T03, T05 |
| A06 | T02, T05: os 12 meses conferidos |
| A07 | T03, T05, T08 |
| A08 | T03, T05 (véspera da conclusão) |
| A09 | T06 |
| A10 | T07: nove datas, inclusive 31/1 e 31/12, e saves reais |
| A11 | T07: 50 adulterações, cada uma pelo próprio motivo |
| A12 | T07 |
| A13 | T09 e §8 |

O cancelamento em crise (T06) usa um prazo sintético de 200 dias: pelos prazos do catálogo, nenhuma obra possível na primeira temporada dura os 90 dias que separam a vencida da crise.

## 7. Mutações

Em cópias descartáveis, sobre os testes novos sem o T09 (controle: 40 de 40).

**M1 a M16 detectadas**, com variantes da M12 (construção e melhoria), M14 (registro que se repete) e M16 (custo de nível e de obra).

Mais dez, também detectadas: venda sem o aviso de vagas; `facility_work` fora do razão; obra cancelada servindo de comprovante; parcela de hoje pelo nível atual; data do pedido livre no save; registro na abertura sem o próprio dia; venda contada como receita; conclusão que não para o turno; comprovante usado duas vezes; vencimentos em ordem de número.

A primeira rodada mostrou três falhas **nos testes**, corrigidas:

- **M14** passava. Nos saves possíveis, a venda antes do registro só alcança o nível 1, e o pedido a mais não tem efeito. O T03 agora confere na regra pura que a venda não mexe em obrigações.
- **Ordem dos vencimentos** passava, porque nenhum caso cruzava do ID 99 para o 100.
- **M2 e a variante da M12** prendiam dois testes em laço sem fim. Agora param e falham.

## 8. Desempenho

Headless, contêiner da sessão, razão de 5.000 lançamentos, 420 obrigações vencendo, 20 empréstimos, 14 instalações e 14 obras:

| Turno | Tempo | Meta |
| --- | --- | --- |
| 9 passos, com as 14 obras em andamento (§4.9) | 687 a 835 ms isolado; uma rodada da suíte deu 1.073 ms | 1.000 ms, conferida no T09 pela melhor de três medições |
| 10 passos, com as 14 obras terminando no mesmo instante | 943 a 993 ms isolado, em geral; até **1.360 ms** em medições com a máquina mais lenta | só registrado |

O segundo é um caso extremo que a §4.9 não pede. **Passa da meta em algumas rodadas**; por isso o teste o registra sem exigir, e a decisão fica na PEND-018-02. O custo é uma troca de compromisso por instalação, cada uma copiando a lista de obrigações.

**A suíte falhou uma vez por desempenho.** Em `e09185f`, com medição única, o turno de 9 passos deu 1.073 ms. Na mesma rodada, o teste da DEV-017, que não mudou, foi de 609 a 965 ms: a máquina estava cerca de 1,5 vez mais lenta. O que foi feito:

- **Perfil do turno:** o `facilities` custa cerca de 45 ms, quase tudo na leitura do razão pela validação, que ficou um pouco mais leve. O restante é o `economy` conferindo as 154 parcelas de manutenção a mais.
- **Teste:** passou a julgar a melhor de três medições do mesmo save, como o da DEV-013, e imprime todas. A meta não mudou.

A folga real é pequena, e cada entrega que registrar mais obrigações, como a folha da DEV-019, vai reduzi-la. Entra na PEND-018-02.

## 9. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Diff relido contra a especificação. Um achado, corrigido: o recorte lia `saleInflationCorrection`, que está dormente |
| `security-audit` | Custo por nível, obra e data do pedido conferidos no razão; obra cancelada não serve de comprovante; ID já alocado. O que o save não prova está na §10 |
| `perf-profile` | §8 |
| `localize` | Oito textos em pt-BR e en; um teste confere os dois idiomas |
| `godot-gdscript-specialist` | Regras estáticas e puras, tipadas; recorte somente leitura |
| `engine-reference/godot` | Nenhuma API nova do motor |

## 10. Limites e pendências

- **PEND-012-01:** encerrada pela F6; os mecânicos do pit não aparecem nas vagas da garagem.
- **PEND-018-01:** correção da venda pela inflação, na virada (Q02).
- **PEND-018-02 (decisão do criador):** otimizar ou não a conferência das obrigações no `economy`, fora do escopo desta entrega. Afeta a folga do turno da meta e o caso em que as 14 obras terminam juntas (§8). Convém decidir antes da DEV-019.
- **PEND-015-03:** resolvida na `main`. O T05 abre a visão geral com obras no razão e uma instalação da abertura já vendida.
- **Virada de temporada:** a manutenção é registrada só até 31/12. Obra que termina na temporada seguinte fica guardada; a virada (Q02) terá de registrar as parcelas novas, como na PEND-016-02.
- **Vagas ocupadas:** nenhum módulo de produção as ocupa ainda. A recusa `capacity_occupied` só foi exercitada com um assinante sintético (T08); a DEV-019 precisa assinar `facilities.capacity_reduced`.
- **Limites do validador:** só conhece a data, não a hora, como nas outras seções. E não percebe `maintenanceFrom` apagado do arquivo no mesmo dia em que o save anterior foi aberto: a temporada seguiria sem manutenção. O caso exige editar o arquivo.
