# SIM-ECO-002-D — Progressão econômica por categoria (relatório)

Responsável: FEM-CCD (Claude Code). Experimento independente, sem efeito normativo. Metodologia: [METODOLOGIA.md](METODOLOGIA.md). Tabelas completas (média, mediana, P05, P95, extremos, real e nominal, todos os horizontes): [TABELAS.md](TABELAS.md).

## 1. Resumo
D muda apenas o corte dos investidores e as tabelas de marketing, logística e combustível por categoria. Na comparação pareada com o controle indexado (128 sementes):

| Objetivo | Resultado |
| --- | --- |
| Reduzir a crise do Bronze | **Atingido.** Insolvência do Bronze no ano 100: 46,9% → 9,2%. Inadimplência >90 dias: 34,2% → 1,6%. GPs disputados: +8,6 (13,9 → 22,5). |
| Sobrevivência das pequenas | **Atingido.** Pequenas do Bronze que nunca expiraram: 12,9% → 58,6% (ano 1) e 6,5% → 23,8% (ano 100). Jogador marcado: proxy de encerramento no ano 1 de 75,8% → 0,8%. |
| Engenharia | **Atingido.** Todas as equipes: +2,23 (ano 30) e +1,88 (ano 100). Bronze 0,68 → 1,37 e Silver +1,50 no ano 100. |
| Progressão entre categorias | **Atingido no fluxo.** Promoções Bronze→Silver por temporada: 49 → 86 (ano 5), 53 → 85 (ano 30), 55 → 97 (ano 100), somadas nas 128 sementes. |
| Não enriquecer demais o Gold | **Atingido; o Gold fica menos rico.** Caixa real do Gold no ano 100: −52,6 [−56,7; −48,4], de 200,8 para 148,2. Gini de patrimônio: 0,642 → 0,533. Equipe mais rica: −63,2. |
| Reduzir a concentração esportiva | **Não atingido no Gold.** Bronze menos concentrado. Silver e Gold mais concentrados no longo prazo: Gold 51–100, maior participação 0,36 → 0,61 e HHI 0,238 → 0,468. |
| Competitividade sem mecanismos artificiais | Nenhum mecanismo artificial foi adicionado. A dominância do perfil ineficiente no Gold sobe (51–100: 62,5% → 91,4%). |

## 2. Efeito isolado D − controle (média pareada [IC95%]; % sementes > 0)
| Indicador | Grade | Ano 1 | Ano 30 | Ano 100 |
| --- | --- | --- | --- | --- |
| Caixa real (US$ mi) | Bronze | +1,23 [1,20; 1,27] | +7,34 [6,94; 7,76] | +11,55 [11,13; 11,97] |
| | Silver | +1,92 | +3,40 [1,74; 5,04] (62%) | +10,63 [8,91; 12,35] (86%) |
| | Gold | −0,07 | −32,81 [−36,41; −29,11] | −52,58 [−56,74; −48,39] |
| | Todas | +1,09 | −5,44 [−6,63; −4,29] | −7,08 [−8,25; −5,84] |
| Caixa nominal | Bronze | +1,23 | +17,30 | +215,53 |
| | Gold | −0,07 | −77,33 | −981,03 |
| | Todas | +1,09 | −12,83 | −132,05 |
| Patrimônio real | Bronze / Silver / Gold | +2,18 / +3,56 / −0,10 | +10,46 / +7,22 / −31,68 | +14,45 / +12,66 / −50,38 |
| Engenharia real | Bronze / Silver / Gold | +0,15 / +0,59 / −0,02 | +0,48 / +3,33 / +3,27 | +0,69 / +1,50 / +3,90 |
| GPs disputados | Bronze / Silver / Gold | +4,91 / +2,91 / −0,04 | +9,51 / +0,06 / −0,18 | +8,60 / +0,98 / −0,11 |
| Uso do teto (%) | Bronze / Silver / Gold | +6,40 / +3,49 / +0,04 | +13,87 / +0,95 / +2,48 | +11,15 / +1,57 / +4,01 |

## 3. Insolvência e inadimplência >90 dias (% de equipes; controle → D)
| Grade | Insolvência ano 1 | ano 30 | ano 100 | Inadimplência ano 1 | ano 30 | ano 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Bronze | 95,75 → 74,56 | 54,69 → 23,83 | 46,92 → 9,23 | 70,21 → 37,11 | 40,53 → 7,52 | 34,18 → 1,56 |
| Silver | 96,54 → 83,15 | 11,55 → 10,66 | 17,86 → 11,33 | 66,69 → 37,39 | 3,12 → 3,35 | 5,08 → 1,56 |
| Gold | 86,00 → 86,07 | 4,95 → 10,16 | 9,57 → 13,09 | 23,76 → 23,96 | 0,46 → 1,30 | 0,85 → 1,17 |

**Efeito colateral no Gold:** a insolvência anual do Gold sobe de +3,5 a +5,2 pp. A explicação provável, não decomposta, é a composição: mais equipes ex-Bronze e ex-Silver chegam ao Gold, há mais perfis ineficientes e o combustível do Gold está ligeiramente mais caro (níveis 2–4).

## 4. Fluxos no ano 30 (média real por equipe, US$ mi; controle → D)
| Item | Bronze | Silver | Gold |
| --- | --- | --- | --- |
| Investidores | 5,90 → 8,60 | 22,43 → 31,66 | 73,89 → 85,74 |
| Multas de investidores | 0,27 → 0,50 | 2,21 → 4,70 | 16,96 → 22,38 |
| Marketing | 3,54 → 2,69 | 11,89 → 14,81 | 50,14 → 54,45 |
| Logística | 1,32 → 0,97 | 4,18 → 4,48 | 14,21 → 15,13 |
| Combustível | 0,51 → 0,33 | 1,57 → 1,73 | 6,86 → 8,11 |
| Patrocínio por GP | 1,79 → 2,54 | 8,83 → 8,87 | 26,64 → 26,59 |
| TV / construtores / corrida | iguais (2,00 / 2,25 / 0,89 → 1,00) | iguais | iguais |

No Gold, o investidor real sobe (ano 100: 69,8 → 93,2), embora a tabela seja a mesma: o redutor por caixa livre aprova mais capital porque o caixa é menor. As multas sobem em todas as categorias (todas: +2,46 no ano 30 e +3,11 no ano 100).

## 5. Indicadores A (P50 controle → D; Δ médio [IC95%])
| Indicador | Ano 1 | Ano 30 | Ano 100 |
| --- | --- | --- | --- |
| Equipes com atraso % | 54,8 → 47,6 | 19,0 → 7,1 | 19,0 → 7,1 (Δ −11,7) |
| Pequenas que já expiraram % | 78,6 → 50,0 | 92,9 → 64,3 | 100 → 85,7 |
| Cronograma completo % | 2,4 → 9,5 | 66,7 → 81,0 | 67,9 → 88,1 |
| Gini do patrimônio | 0,778 → 0,726 | 0,617 → 0,556 | 0,642 → 0,533 (Δ −0,109 [−0,114; −0,104]) |
| Patrimônio da mais rica | Δ −0,1 | Δ −39,1 | Δ −63,2 |
| Patrimônio mediano | Δ +2,3 | Δ +2,1 | Δ +11,0 |
| Gini do caixa por grade, ano 100 | — | Bronze −0,276, Silver −0,015, Gold +0,064 | Bronze −0,271, Silver −0,064, Gold +0,050 |

## 6. Concentração de títulos (P50 controle → D)
| Janela | Grade | Campeãs distintas | Maior participação (P95) | HHI | Dominante ineficiente % |
| --- | --- | --- | --- | --- | --- |
| 1–25 | Gold | 4 → 5 | 0,48 → 0,48 | 0,371 → 0,346 | 0 → 0 |
| 26–50 | Gold | 4 → 5 | 0,56 → 0,48 | 0,414 → 0,371 | 12,5 → 78,1 |
| 51–75 | Gold | 4 → 2 | 0,48 → 0,80 (1,0) | 0,328 → 0,680 | 49,2 → 91,4 |
| 76–100 | Gold | 4 → 3 | 0,52 → 0,68 (1,0) | 0,394 → 0,563 | 57,8 → 78,1 |
| 51–100 | Gold | 7 → 4 | 0,36 → 0,61 (1,0) | 0,238 → 0,468 | 62,5 → 91,4 |
| 1–100 | Gold | 13 → 9 | 0,23 → 0,385 | 0,143 → 0,229 | 18,0 → 88,3 |
| 51–100 | Silver | 19 → 14 | 0,14 → 0,15 | 0,068 → 0,092 | 35,2 → 30,5 |
| 76–100 | Silver | 11,5 → 10 | 0,16 → 0,20 | 0,107 → 0,123 | 34,4 → 36,7 |
| 51–100 | Bronze | 19,5 → 20 | 0,20 → 0,12 (0,60 → 0,18) | 0,094 → 0,063 | 86,7 → 6,3 |
| 76–100 | Bronze | 11 → 12 | 0,24 → 0,16 | 0,134 → 0,101 | 74,2 → 21,9 |

Diferenças pareadas da maior participação (IC95%):
- Gold 51–100: +0,278 [0,235; 0,319]; Gold 76–100: +0,144 [0,091; 0,194].
- Bronze 51–100: −0,130 [−0,158; −0,104].
- Silver 51–100: campeãs distintas −4,95.

Nos primeiros 50 anos, D reduz ligeiramente a concentração no Gold (1–50: −0,065). A partir do ano 51, ela aumenta.

## 7. Sobrevivência (controle → D)
| Grupo | Ano | Nunca expirou % | Cronograma completo % | Chegou ao Silver % | Proxy de encerramento % |
| --- | --- | --- | --- | --- | --- |
| Pequenas que começam no Bronze | 1 | 12,9 → 58,6 | — | — | — |
| | 10 | 8,3 → 45,2 | 24,3 → 68,1 | 10,0 → 27,0 | — |
| | 30 | 8,1 → 44,1 | 79,8 → 93,5 | 74,2 → 65,4 | — |
| | 100 | 6,5 → 23,8 | 71,1 → 87,9 | 95,2 → 80,2 | — |
| Pequenas que começam no Silver | 100 | 1,2 → 10,0 | 63,1 → 87,1 | — | — |
| Jogador marcado (Bronze) | 1 | 24,2 → 99,2 | — | — | 75,8 → 0,8 |
| | 10 | 18,8 → 77,3 | 39,1 → 78,9 | 0,8 → 0 | 81,2 → 22,7 |
| | 100 | 15,6 → 39,1 | 86,7 → 90,6 | 93,8 → 43,8 | 83,6 → 60,9 |

Observação: no longo prazo, a fração de pequenas do Bronze que *chegou ao Silver* cai (95,2 → 80,2), embora haja mais promoções por temporada. O Bronze passa a ser viável e mais disputado: mais equipes sobrevivem nele e competem pelas vagas.

## 8. Por política (Δ médio D − controle)
| Política | Caixa real ano 30 / 100 | Engenharia ano 30 / 100 | Expiração ano 30 / 100 (pp) |
| --- | --- | --- | --- |
| ineficiente | +44,63 / +34,66 | +13,49 / +14,00 | −24,39 / −23,18 |
| agressiva | −8,59 / +20,42 | +1,47 / +4,59 | −13,02 / −14,41 |
| equilibrada | −25,74 / −61,57 | −3,42 / −7,36 | −14,78 / −13,87 |
| conservadora | −20,35 / −4,51 | 0 / 0 | −0,07 / −5,21 |

## 9. Comparação com as demais estratégias
O controle é o mesmo, bit a bit, de 002-B, 002-C e 002-E-R1, então os efeitos são diretamente comparáveis. Em relação à E-R1 (PR nº 91; números publicados lá, não reexecutados):
- **Bronze:** D tem ganho semelhante. GPs disputados no ano 100: +8,6 em D e +8,7 em E. Inadimplência no ano 100: 1,6% em D e 1,7% em E.
- **Gold:** D **não** enriquece o Gold (−52,6 de caixa real no ano 100, contra +23,7 em E).
- **Concentração no Gold:** D concentra menos que E (51–100: maior participação 0,61 em D, 0,85 em E), mas ainda mais que o controle (0,36).

Os PRs nº 88 a 90 trazem os números de A, B e C. O PR nº 92 (E-CCH) foi consultado apenas quanto ao formato.

## 10. Limitações e desequilíbrios observados (não corrigidos)
1. A concentração de títulos no Gold aumenta depois do ano 50, com hegemonia do perfil ineficiente.
2. A insolvência do Gold sobe 3,5 a 5 pp.
3. O redutor por caixa livre faz o investidor real do Gold subir, e as multas de investidores aumentam em todas as categorias.
4. A política equilibrada perde caixa no longo prazo (−61,6 no ano 100).
5. O proxy de encerramento não é a regra final do jogo. O simulador é uma abstração: os resultados indicam direção e ordem de grandeza.
6. A reconstrução do prêmio de construtores no verificador próprio difere 1 centavo em 128 registros, igualmente no controle. É arredondamento da reconstrução, e não dos dados.

## 11. Decisões não incorporadas
Nada foi alterado no GDD, nos parâmetros oficiais ou no código de produção. Mitigações possíveis da concentração no Gold ficam como pendência para decisão do criador e não foram testadas.

## 12. Testes
| Verificação | Resultado |
| --- | --- |
| 14 testes originais (`../sim_eco_001/test_simulate.py`) | 14/14 OK |
| 28 testes da 002-D: 14 próprios (tabelas por categoria, unidades, cobranças, investidores, conservação, teto, isolamento, identidade, determinismo, lotes, jogador = IA) + os 14 originais sob o núcleo D | 28/28 OK |
| Verificador original, **sem nenhuma adaptação**, nos dois braços | 537.600 + 537.600 registros OK |
| Integridade (chaves únicas, 128 × 100 × 42, 16/14/12 por mundo-temporada) | OK |
| Tabelas por categoria em todos os registros (logística, combustível, marketing); TV e construtores; investidores da temporada 1 = controle × (80/70/60)/60 | OK |
| Controle reproduz `receita_indexada` publicada | 67.200 registros idênticos |
| Reexecução integral do braço D | SHA-256 idêntico |
| Regressão geral do Godot | ver §12.1 |

### 12.1 Regressão do Godot e falhas herdadas
Godot 4.7.2: **417 de 424 testes aprovados**. As **7 falhas são as herdadas** dos experimentos anteriores (PRs nº 87–91): todas apontam `sim_eco_001/export_labs.gd`, que referencia os laboratórios inexistentes `economic_balance/` e `team_ai/`. Nenhuma envolve `sim_eco_002_d`, e nenhuma foi corrigida, por estar fora do escopo. Log completo em `results/regressao.log`.

## 13. Revisão complementar
O recurso `code-review` do CCGS 1.3.0 foi lido como texto (`/root/ccgs-1.3.0-ref/`), sem executar hooks. Não há GDScript nesta entrega. Achados:
1. A verificação de construtores exigia igualdade exata; ela foi relaxada para 1 centavo, com a justificativa registrada no próprio script.
2. As funções longas herdadas de `analyze`/`write_tables` foram mantidas sem refatoração, para preservar a comparabilidade.

As únicas mudanças nos scripts de análise copiados da E-R1 foram as janelas 1–25, 26–50, 51–75, 76–100 e 51–100 nos pares e nos títulos. Nada fora do escopo foi aplicado.

## 14. Entrega e ressalvas
- Branch `sim/eco-002-d`; PR experimental em rascunho com base `sim/eco-001`.
- No GitHub estão:
  - os scripts;
  - os CSVs consolidados (`results/tables/`), as métricas por semente (`mundos_por_semente.csv.gz`) e os recortes dos anos 1, 5, 10, 20, 30, 50 e 100 (`results/horizontes_brutos/`);
  - os gráficos (`results/charts/`);
  - os logs (`testes`, `validacao`, `replay`, `regressao`, `analise`, `runs/`, `batch_tempo`);
  - o manifesto `results/SHA256SUMS` e os comandos de reprodução.
- **Ressalva — Drive:** tentei enviar `SIM-ECO-002-D-RESULTADOS.zip` (265.268.685 bytes, SHA-256 `4deed4873a165a4e7d81995a656e6c188c65c0890c19403f45dcbe43a070798d`) à pasta 04 - BACKUP E DOCUMENTAÇÃO. O conector recusou o envio pelo limite de cerca de 7 MB. O pacote não foi fragmentado e está preservado no ambiente local da sessão, que é efêmero. Os brutos são reproduzíveis bit a bit pelos comandos acima.
- **Ressalva — fonte:** o simulador foi obtido do GitHub (commit indicado), e não do zip do Drive; ver METODOLOGIA.md.
