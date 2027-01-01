# DEV-028C — Relatório: Academia

Status: **aguarda auditoria** | Alvo: v0.2.0 | Data: 01/01/2027
Branch: `dev/028c-academia` | Base: `main` @ `665036c` | Executor: FEM-CCD (Claude Code)
Autorização: criador | Especificação: [`DEV-028C.md`](DEV-028C.md) rev. 1.2 (rev. 1.1 com N1 a N3 da conferência do Code 6, PR nº 199)

## 1. Resultado

O jogador vê os jovens, filtra, observa, compara dois, financia, escolhe o que treinar, acompanha os pontos ganhos e faz proposta a partir dos 18 anos. As três abas de Pessoas estão abertas. Saves, versões de seção e catálogos não mudam.

| Critério | Situação | Prova |
| --- | --- | --- |
| A01 três abas abertas | Atendido | T08 da DEV-028A, adaptado; T10 |
| A02 ciclo completo pela tela | Atendido, por toque e por teclado, com save no meio | T04 |
| A03 filtro gravado e limites do catálogo | Atendido | T01, T07 |
| A04 listas de cada seção | Atendido | T07 |
| A05 custos, vencido e pendente | Atendido, iguais a `economy:obligations` e ao que o comando cobra | T02, T05 |
| A06 bloqueios com motivo | Atendido | T05 a T08 |
| A07 confirmações | Atendido | T05 |
| A08 nenhum valor interno | Atendido | T01, T03, T12 |
| A09 comparação só entre jovens | Atendido | T12 |
| A10 consequências de assinar | Atendido | T04, T09 |
| A11 pendências e atalhos | Atendido | T09, T10 |
| A12 estados, idiomas e tamanhos | Atendido | T11, T13, capturas |
| A13 importações, arquivos proibidos e saves | Atendido; ver §3 para dois arquivos fora da lista da especificação | T04, T14, verificador |
| A14 suíte completa | Link, SHA e RESUMO no PR | CI do GitHub, OPS-CI-03 |

## 2. Correções da conferência do Code 6

| Ponto | O que foi feito |
| --- | --- |
| N1, §4.3 | Com proposta pendente, o detalhe não tem botão principal. Financiar continua no bloco dele, com aviso. Coberto pela T09 e por mutação |
| N2, §4.5 | O limite do filtro tem texto próprio, com o número de `maxMinimums`. Testado com catálogos de 1 e de 2. Coberto por mutação |
| N3 | Referências da especificação passam à DEV-030A rev. 1.4 |

## 3. Divergências entre especificação e código

| Ponto | O que fiz |
| --- | --- |
| `ui/screens/market/market_panel.gd` não está na §3 | A §4.7 manda a resposta do jovem levar à Academia. A lista de respostas só avisa quem foi tocado; quem troca de área é este painel. Mudança mínima: lê `academy:list` e liga o sinal |
| `ui/screens/manager_home/notifications_view.gd` não está na §3 | É onde a DEV-030A monta a frase de cada pendência. Sem o texto, os três assuntos da §4.9 apareceriam vazios. Só as três frases |
| `docs/SISTEMA-VISUAL.md` não está na §3 | Uma palavra, na linha do componente, para registrar o `mark` |
| DIV-28C-01 | **Resolvida:** a recusa por vaga ocupada, em Instalações, leva a `funded` |

## 4. Escolhas que a auditoria deve conferir

| Ponto | O que fiz | Por quê |
| --- | --- | --- |
| Estado em Financiados | "Pode assinar" vem na frente de "Financiado" | Naquela seção todos são financiados; a palavra não diria nada |
| Treino no dia 1/12 | Depois do processamento do dia, a tela já diz que não há mais treino, e financiar pede confirmação | É o que `evolvesThisSeason` responde |
| Pendência de vaga livre | Cota um jovem só quando há vaga | Evita consulta sem uso |
| "Ver" na comparação | Abre o jovem só para leitura, sem ação nem atalho | Como na DEV-028B |
| Jovem observado que assinou ou item inexistente | Volta à lista com aviso, ou diz "Agora é piloto da equipe" | §4.3 |

## 5. Desempenho

Contêiner, com quatro financiados; menor de até cinco medições; meta de 100 ms.

| Tela | Resultado |
| --- | ---: |
| Jovens | 23 ms |
| Financiados | 15 ms |
| Observados | 13 ms |
| Detalhe | 48 ms |
| Escolha de prioritários | 24 ms |
| Filtro | 16 ms |
| Escolha de com quem comparar | 17 ms |
| Comparação | 53 ms |

## 6. Testes

Novos: `test_dev028c_t01`, `t04`, `t05`, `t07` e `t09` a `t14` (T01 a T14; alguns arquivos cobrem dois), e um teste em `tests/unit/test_dev030a_t04_pending.gd`.

**Mutações: 34, todas detectadas** (M1 a M31, N1, N2 e o limite do filtro). Na primeira rodada, quatro escaparam:

| Mutação | Causa | O que mudou |
| --- | --- | --- |
| M1, `academy:filter` sem cópia | A sessão já copia o que entrega | O teste passa a chamar também a consulta diretamente |
| M15, `gain` bruto | O teste não tinha jovem perto de 0, onde os dois números diferem | Caso novo: ganho interno 4, à vista 1 |
| M19, proposta aos 17 | Mutação mal escrita, sem efeito | Reescrita |
| M27, segunda linha vazia | O teste confundia linha vazia com linha ausente | Conferência nova |

**Testes adaptados** (nenhuma verificação retirada):

| Teste | Mudança |
| --- | --- |
| `dev028a_t08` | Academia sai da lista de abas bloqueadas |
| `dev023_t11` | Colunas novas nas linhas de `academy:list` |
| `dev028b_t01` | O jovem passa a ter `gain`, como o piloto |
| `dev027a_p1_scope` | A lista exata de telas recebe `academy_view` e `youth_filter_form` |
| `dev027b_t06` | Destino `funded` (DIV-28C-01) |
| `dev030a_t04` (unidade) | Dados sintéticos com jovens e academia, e teste novo dos três assuntos |

**Primeira rodada no CI** (`8df3175`): 1.627 testes aprovados, com um aviso. Ao deixar de observar com a lista acima do máximo do catálogo, o botão volta bloqueado e o foco do teclado se perdia. Agora o foco passa a Comparar, com verificação na T08.

**Tempo da suíte:** a etapa de testes levou 85 minutos nessa rodada, e o limite é de 90 (`RUN_TIMEOUT_TESTS`). Os testes desta entrega somam cerca de 10. O limite fica para decisão do criador (§9).

## 7. Capturas

[`evidencias/DEV-028C/`](evidencias/DEV-028C/): 19 imagens por combinação, em 960 × 540, com texto normal e grande, nos dois idiomas (76). Carreiras sintéticas dos testes.

## 8. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Relida contra as §§4.1 a 4.9. Listas, seções, proposta e comparação reusam as peças das DEV-028A e 028B |
| `ux-review` | Capturas em português vistas por inteiro: todas as telas, umas com texto normal e outras com texto grande; em inglês, uma amostra. Corrigido o motivo sob o botão bloqueado dos prioritários, que quebrava em muitas linhas |
| `localize` | Mesmas chaves nos dois idiomas; nenhum código interno à vista (T11) |
| `perf-profile` | §5 |
| `godot-gdscript-specialist` | Tipos nos campos novos |
| `engine-reference/godot` | Comportamento conferido por teste no 4.7.2-stable |

## 9. Pendências

| ID | Situação |
| --- | --- |
| PEND-023-03 | **Resolvida:** `academy:filter` |
| PEND-030A-03 | A parte da academia está **resolvida**; a das rivais segue na DEV-030B |
| PEND-028C-01 e PEND-028C-02 | Abertas, como na especificação |
| PEND-028C-03 (nova) | O `tests` está perto do limite de 90 minutos. Aumentar `RUN_TIMEOUT_TESTS` ou dividir a suíte; o workflow não foi tocado |
