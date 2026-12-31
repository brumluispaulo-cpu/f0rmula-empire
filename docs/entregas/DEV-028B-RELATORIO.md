# DEV-028B — Relatório: pilotos e equipes rivais

Status: **aguarda auditoria** | Alvo: v0.2.0 | Data: 31/12/2026
Branch: `dev/028b-pilotos` | Base: `main` @ `4397127`, com a `main` @ `0056408` mesclada em 31/12/2026 | Executor: FEM-CCD (Claude Code)
Autorização: criador, 30/12/2026 18:02 e 31/12/2026 | Especificação: [`DEV-028B.md`](DEV-028B.md) rev. 1.2 e [`DEV-028A.md`](DEV-028A.md) §4.7

## 1. Resultado

O jogador vê o elenco, procura pilotos livres por faixa salarial, compara dois lado a lado, propõe como titular ou reserva, acompanha a resposta e rescinde. Em Mercado também consulta as equipes rivais da categoria. Saves, versões de seção e catálogos não mudam.

| Critério | Situação | Prova |
| --- | --- | --- |
| A01 abas abertas, Academia bloqueada | Atendido | T08 da DEV-028A, adaptado |
| A02 ciclo completo pela tela | Atendido, por toque e por teclado, com save no meio | T04 |
| A03 elenco, vagas e folha iguais às consultas | Atendido, **também com as 41 rivais** | T01, T05, T09 |
| A04 16 atributos, só estimativas | Atendido | T01, T09, T10 |
| A05 pedido e máximo de 150% por papel | Atendido, nas cinco faixas e nos dois papéis | T05 |
| A06 e A07 comparação | Atendido | T06, T07 |
| A08 `gain` | Atendido na parte anterior | T02 |
| A09 rescisão; telas de funcionário iguais | Atendido: as verificações de rescisão da DEV-028A são as mesmas e passam | T08 |
| A10 atalhos, posição e filtro | Atendido | T04, T09 |
| A11 rivais | Atendido (primeira opção do critério) | T10 |
| A12 estados, idiomas e tamanhos | Atendido | T11, T12, capturas |
| A13 importações, arquivos proibidos e saves | Atendido; a única mudança em `modules/` nesta parte é `topMonthlyCents` | T04, verificador |
| A14 suíte completa | Link, SHA e RESUMO no PR | CI do GitHub, OPS-CI-03 |

## 2. Pedidos do FEM-CCH

| Pedido | Resposta |
| --- | --- |
| Mescla da `main` | Commit `857ea8b`, sem rebase. `history`, `team_rosters`, `roster` e `driver_bands` mantidas |
| Vagas só da equipe do jogador | `people:roster` usa `_own(view)`. O teste tem as 41 rivais e os 164 pilotos delas; a mutação que tira o filtro é detectada |
| Teto do reserva (D-03) | `market:quote` calcula `topMonthlyCents` sobre o pedido do papel. Funcionário e titular ficam iguais |
| Telas das §§4.2 a 4.6 | Feitas |
| Equipes rivais | §4.7 das duas especificações, feita aqui |

## 3. Divergências entre especificação e código

| Ponto | O que fiz |
| --- | --- |
| `rivals:teams` e `rivals:team` dão `symbolId`, sem a geometria do desenho | Uso o fim do código (`symbol:chevron` → `chevron`). Coincide nos oito símbolos do catálogo de hoje, e o T10 confere contra ele. **Se o catálogo mudar essa relação, a consulta terá de trazer a geometria** |
| `rivals:team` não dá o código do piloto | O painel usa a posição na lista de quatro. Não há histórico nem atalho para ele |
| A §6 pede acrescentar as consultas novas à lista de `test_dev007_t09_architecture.gd` | A lista só tem consultas `career:*`; não havia linha a acrescentar |

## 4. Escolhas que a auditoria deve conferir

| Ponto | O que fiz | Por quê |
| --- | --- | --- |
| Opções de papel em duas linhas | "Titular, vagas: 2" e "pede US$ 150.000" | Numa linha só, com texto grande, o valor quebrava entre "US$" e o número |
| Detalhe com botão no cartão do contrato ou do pedido | "Ver rescisão" e "Fazer proposta" levam ao bloco no fim | A §4.3 pede a ação na primeira dobra, e os 16 atributos vêm antes do bloco |
| Proposta já enviada | O aviso vem no topo do detalhe | Não há ação a mostrar no fim |
| Duração do filtro de faixa | Fica enquanto o painel existir; o atalho `drivers` volta a Todas | §§4.2 e 4.4 |
| Seção de cada aba de Pessoas | Lembrada em separado | Abrir Pilotos não deve cair no Histórico por causa de Funcionários |
| Situação das rivais | Uma frase por estado, com a regra de `rivals:team` em palavras | Sem valor em dinheiro, como manda a §4.7 |
| Rivais fora da categoria | Não aparecem | A lista é a da categoria do jogador |

## 5. Desempenho

Contêiner, com as 41 rivais e o elenco cheio; menor de até cinco medições; meta de 100 ms.

| Tela | Resultado |
| --- | ---: |
| Elenco | 19 ms |
| Detalhe | 38 ms |
| Escolha de com quem comparar | 41 ms |
| Comparação | 39 ms |
| Livres | 76 ms |
| Proposta | 72 ms |
| Perfil de rival | 41 ms |

## 6. Testes

Novos nesta parte: `test_dev028b_t04` a `t13`, sem o `t06`, que já existia, e mais um teste em `t01` (vagas com as rivais).

**Mutações: 34 rodadas nas duas partes, todas detectadas.** Cobrem M1 a M28 e seis a mais: vagas sem contar contratos, ordem das faixas, vagas contando as rivais, símbolo trocado, lista vazia de rivais e metade da comparação depois de uma falha. A M22 (ordem da lista) escapou na primeira rodada: a consulta já vem por código, que hoje coincide com a faixa. O teste ganhou o caso de um piloto de código alto em faixa baixa, e a mutação passou a ser detectada. A M19 estava mal escrita e foi refeita, sem mudar teste.

**Testes adaptados:**

| Teste | Mudança |
| --- | --- |
| `dev028a_t08` | Pilotos sai da lista de abas bloqueadas; a troca da resposta de `market:list` aceita linha de piloto |
| `dev028a_t09` | **Reforçado:** as listas incluem os pilotos, com o papel |
| `dev028a_t05` | A cotação sintética ganha o campo `role`, que a consulta já dava |
| `dev028a_t06` | Só o arquivo de onde vêm os textos: `termination_block.gd` no lugar de `staff_detail.gd` |
| `dev027a_p1_scope` | A lista exata de telas com seletor recebe `hiring_view` e `offer_form` |

**Primeira rodada no CI** (`ad2a99b`): 1 falha em 1.566 testes. `test_dev003_t10_scope` proíbe o termo `Money` nas telas, e um bloco da comparação tinha esse nome interno. O bloco virou `Salaries`; a trava não mudou.

## 7. Capturas

[`evidencias/DEV-028B/`](evidencias/DEV-028B/): 22 imagens por combinação, em 960 × 540, com texto normal e grande, nos dois idiomas (88), e as três da vitrine. Carreiras sintéticas dos testes.

## 8. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Relida contra as §§4.1 a 4.8. O bloco de rescisão saiu de `staff_detail.gd` e serve às duas telas |
| `ux-review` | Capturas em português com texto grande vistas por inteiro, e uma amostra das outras combinações. Corrigida a quebra do valor nas opções de papel |
| `localize` | Mesmas chaves nos dois idiomas; nenhum código interno à vista (T12) |
| `perf-profile` | §5 |
| `godot-gdscript-specialist` | Tipos nos campos novos |
| `engine-reference/godot` | Comportamento conferido por teste no 4.7.2-stable |

## 9. Pendências

| ID | Situação |
| --- | --- |
| PEND-028B-01 e PEND-028B-03 | **Resolvidas:** DEV-028A e DEV-025A estão na `main` |
| PEND-021C-01 | **Resolvida** por completo |
| PEND-028B-02, PEND-028B-04 e PEND-028B-05 | Abertas, como na especificação |
| PEND-028A-02 | Aberta: o aviso "nenhuma outra equipe disputa esta pessoa" continua certo, porque as rivais ainda não disputam; sai com a DEV-025B |
