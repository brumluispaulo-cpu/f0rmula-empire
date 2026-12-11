# SIM-ECO-002-A — Recuperação de receitas

**Fórmula Empire · FEM-CCH (Claude Chat) · 11/12/2026 · experimento, sem efeito normativo**

| Item | Valor |
| --- | --- |
| Tarefa | SIM-ECO-002-A, protocolo comum SIM-ECO-002 |
| Branch | `sim/eco-002-a`, criada a partir de `sim/eco-001` (`1a751dfc0a14b995749fcebf92afc487c6447eac`, PR #87) |
| Simulador | `tests/experiments/sim_eco_001/simulate.py` do PR #87, **sem edição**. As variantes trocam tabelas no processo por meio de [`eco002.py`](eco002.py) |
| Amostra | 128 mundos × 42 equipes (16/14/12) × 24 GPs × 100 temporadas, sementes 530001–530128 |
| Registros | 537.600 por cenário. Os dados de SIM-ECO-001 são os publicados no PR #87 |
| Produção, `main`, merge, APK | Sem alteração e sem execução |

As mudanças experimentais não são decisões aprovadas. Este relatório não declara equilíbrio validado.

## 1. Pergunta e resposta curta

A pergunta: a recuperação de receitas garante a sobrevivência das equipes pequenas sem enriquecimento excessivo das campeãs?

**Sobrevivência das pequenas: melhora nítida, mas incompleta.** Em comparação com o controle, no ano 100 a mediana das pequenas com obrigações vencidas cai de 14,3% para 0% (diferença pareada média de −12,7 p.p., IC95% −14,3 a −11,2). As pequenas que disputam os 24 GPs passam de 71,4% para 85,7%. O choque de abertura persiste: no ano 1, 71% das pequenas estão inadimplentes. Ao longo do século, 100% delas passam por ao menos um atraso superior a 90 dias, em mediana.

**Enriquecimento das campeãs: não ocorre em riqueza, mas aparece em títulos no Gold.** A concentração de patrimônio cai: Gini de 0,641 para 0,558 e participação das 4 mais ricas de 41,8% para 36,8%. O patrimônio da equipe mais rica não muda de forma significativa (+7,7 mi reais, IC95% −9,3 a +25,7). No último quarto do século, porém, o Gold vira dinastia. Na janela 76–100, a maior fatia de títulos de uma só equipe tem mediana de 92%, contra 56% no controle, com 2 campeões distintos em 25 anos. Em 84% dos mundos, o dominante tem perfil **ineficiente**.

**Conclusão:** a estratégia cumpre o objetivo de solvência. Abre, contudo, um desequilíbrio econômico-esportivo de longo prazo que precisa ser decidido antes de qualquer adoção (§6).

## 2. Desenho

Três cenários, mesmas sementes e mesma versão do simulador:

| Cenário | Investidores | TV e prêmios | Combustível (5 níveis, % do teto/ano) | Papel |
| --- | --- | --- | --- | --- |
| `sim_eco_001` | 60% do catálogo | nominais | 1,5 / 2,25 / 3 / 4 / 5 | Referência obrigatória (PR #87) |
| `protocolo` | 60% do catálogo | indexados a 3% | 1,5 / 2,375 / 3,25 / 4,125 / 5 | Controle: protocolo comum sem a estratégia |
| `eco_002_a` | **80% do catálogo** | indexados a 3% | 1,5 / 2,375 / 3,25 / 4,125 / 5 | Estratégia |

- **Investidores (−20%)**: Bronze 8/12/16/20/24 mi; Silver ×3 (24–72 mi); Gold ×8 (64–192 mi). São exatamente 80% de `investor_profiles` do catálogo, aplicados no lugar dos 60% de SIM-ECO-001. Redutor por caixa livre (100/90/75/50/25/10%), renovação, metas, bônus e multas inalterados.
- **Marketing 10–30% e logística 4,5–8,5% do teto**: o simulador comum já os aplica com cinco níveis lineares (10/15/20/25/30 e 4,5/5,5/6,5/7,5/8,5). Os valores efetivos não mudam. Um teste confirma isso.
- **Combustível 1,5–5%**: a regra comum de distribuição linear muda os níveis 2 e 4. As políticas usam os níveis 1, 2, 4 e 5. A mudança entra também no controle, para não ser atribuída à estratégia.
- **Indexação integral de TV e prêmios** (`indexed_public`), exigida pelo protocolo comum. Entra no controle e na estratégia.

A diferença `eco_002_a − protocolo` isola o efeito da estratégia. A diferença `eco_002_a − sim_eco_001` responde ao pedido de comparação com a referência. A diferença `protocolo − sim_eco_001` mostra quanto vem só do protocolo comum. Todas as diferenças são pareadas por semente. O IC95% usa reamostragem bootstrap de 2.000 réplicas sobre os 128 mundos, com semente `530900 + horizonte`, como em SIM-ECO-001. As 42 equipes de um mesmo grid não são tratadas como amostras independentes.

## 3. Testes e verificações

| Verificação | Resultado | Evidência |
| --- | --- | --- |
| 9 testes dirigidos de SIM-ECO-002-A: tabela 80%, níveis lineares, faixas efetivas sobre o teto, investidor do ano 1 = 4/3 do controle, TV indexada, conservação de caixa/dívida/resultado/patrimônio, teto, caixa não negativo, ausência de duplicidade, determinismo, independência do lote, igualdade jogador × IA | **9/9 OK** | [testes.log](results/testes.log) |
| Regressão: suíte original de SIM-ECO-001, sem alterações | **14/14 OK** | [testes.log](results/testes.log) |
| Verificador independente `verify_results.py` do PR #87, executado sem alterações sobre os dois CSVs novos | **6.400 verificações por bloco, 1.075.200 registros, OK** | [validacao.log](results/validacao.log) |
| O envoltório reproduz os dados brutos publicados de SIM-ECO-001 | **idêntico bit a bit** (sementes 530001–530002, 100 temporadas) | [replay.log](results/replay.log) |
| Integridade dos dados brutos | SHA-256 | [SHA256SUMS](results/SHA256SUMS) |

**CI remota.** O PR #87 tem 7 falhas no workflow `tests` (run 48707524215). Todas têm a mesma causa: o verificador de arquitetura DEV-002 aponta que `tests/experiments/sim_eco_001/export_labs.gd` faz preload de `res://tests/experiments/economic_balance/*` e `res://tests/experiments/team_ai/*`, que não existem na branch. Os testes afetados são `test_dev003_t10_scope`, `test_dev004_t10_scope_export`, `test_dev006_t08_architecture`, `test_dev007_t09_architecture`, `test_dev008_t05_t07_policy_determinism`, `test_dev005_t10_r05` e `test_t02_dependencies`. Esta branch herda o arquivo e deve repetir as mesmas 7 falhas. Não acrescento nenhum `.gd`. Também não desabilito verificadores nem altero código de produção para contorná-los. A correção pertence ao PR #87 e depende de decisão.

## 4. Resultados

Os valores são medianas entre mundos com faixa [P05–P95]. Os montantes estão em US$ milhões; "real" significa a preços do ano 1. Por mundo, cada indicador é primeiro a mediana (ou a proporção) das 42 equipes; a tabela resume a distribuição desses valores entre os 128 mundos. Íntegras: [mundos_por_horizonte.csv](results/tables/mundos_por_horizonte.csv), [resumo_mundos.csv](results/tables/resumo_mundos.csv) e [segmentos.csv](results/tables/segmentos.csv).

### 4.1 Caixa, lucro, patrimônio e operação

| Indicador | Cenário | Ano 1 | Ano 10 | Ano 30 | Ano 50 | Ano 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Caixa real | SIM-ECO-001 | 0,00 | 5,41 [3,37–8,37] | 5,13 [1,71–14,99] | 2,79 [0,14–8,76] | 0,00 [0,00–0,00] |
| | Controle | 0,00 | 9,11 [6,22–12,62] | 29,15 [20,76–42,43] | 29,58 [20,51–49,07] | 20,54 [13,69–31,09] |
| | **002-A** | 1,61 [0,35–3,39] | 16,75 [12,49–24,26] | 41,00 [26,77–57,19] | 41,16 [28,58–61,24] | 33,53 [25,15–49,62] |
| Caixa nominal | SIM-ECO-001 | 0,00 | 7,07 | 12,08 | 11,89 | 0,00 |
| | Controle | 0,00 | 11,88 | 68,70 | 125,90 | 383,22 [255–580] |
| | **002-A** | 1,61 | 21,86 | 96,63 | 175,20 | 625,71 [469–926] |
| Lucro real | SIM-ECO-001 | −1,85 | 1,52 | 1,10 | 0,47 | 0,29 |
| | Controle | −1,87 | 1,91 | 1,97 | 1,52 | 1,53 |
| | **002-A** | 1,06 [−0,72–2,77] | 2,10 | 1,68 | 0,89 | 1,30 [−0,34–3,74] |
| Patrimônio real | SIM-ECO-001 | 0,72 | 10,07 | 15,00 | 11,14 | 3,55 [2,50–6,24] |
| | Controle | 0,70 | 14,64 | 37,10 | 40,43 | 29,86 [23,07–43,64] |
| | **002-A** | 3,80 [2,20–5,92] | 24,51 | 53,33 | 57,45 | 47,88 [37,29–64,58] |
| GPs disputados (média/equipe) | SIM-ECO-001 | 13,3 | 15,9 | 15,0 | 14,1 | 10,5 |
| | Controle | 13,2 | 17,3 | 18,7 | 19,2 | 19,4 |
| | **002-A** | 17,5 | 19,8 | 21,3 | 22,5 | 22,9 [22,1–23,6] |
| Uso do teto (%) | SIM-ECO-001 | 40,2 | 37,0 | 36,3 | 35,1 | 18,4 |
| | Controle | 40,3 | 40,1 | 43,0 | 43,2 | 43,7 |
| | **002-A** | 46,8 | 44,7 | 46,6 | 48,3 | 48,8 [47,6–50,3] |
| Engenharia real por equipe | SIM-ECO-001 | 1,37 | 1,24 | 0,77 | 0,54 | 0,40 |
| | Controle | 1,37 | 2,06 | 2,17 | 3,13 | 5,16 |
| | **002-A** | 1,68 | 5,09 | 7,11 | 10,09 | 12,63 [5,82–13,97] |

O investimento em engenharia soma desenvolvimento, fabricação, materiais, testes e folhas de engenharia e fábrica. O teto nunca é ultrapassado. Nenhuma equipe tem caixa negativo.

### 4.2 Solvência, endividamento e promoções

| Indicador (% das 42 equipes) | Cenário | Ano 1 | Ano 10 | Ano 30 | Ano 50 | Ano 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Novo episódio de insolvência no ano | SIM-ECO-001 | 92,9 | 47,6 | 38,1 | 40,5 | 54,8 |
| | Controle | 92,9 | 40,5 | 26,2 | 23,8 | 26,2 |
| | **002-A** | 73,8 [69–76] | 28,6 | 19,0 | 11,9 | 9,5 [3,2–16,7] |
| Inadimplência > 90 dias no ano | SIM-ECO-001 | 54,8 | 28,6 | 28,6 | 31,0 | 45,2 |
| | Controle | 54,8 | 23,8 | 16,7 | 14,3 | 14,3 |
| | **002-A** | 23,8 [19–29] | 14,3 | 7,1 | 2,4 | 2,4 [0–4,8] |
| Obrigações vencidas no fechamento | SIM-ECO-001 | 54,8 | 28,6 | 35,7 | 42,9 | 61,9 |
| | Controle | 54,8 | 23,8 | 19,0 | 19,0 | 19,0 |
| | **002-A** | 44,0 | 16,7 | 9,5 | 4,8 | 4,8 [2,4–11,9] |
| Equipes com dívida | Controle | 88,1 | 40,5 | 40,5 | 38,1 | 40,5 |
| | **002-A** | 73,8 | 40,5 | 38,1 | 42,9 | 42,9 |
| Promoções acumuladas (por mundo) | SIM-ECO-001 | 0 | 8 | 26 | 38 | 60 |
| | Controle | 0 | 8 | 32 | 55 | 114 |
| | **002-A** | 0 | 9 | 34 | 59 | 126 [121–131] |

A dívida mediana por equipe é praticamente nula a partir do ano 5 nos três cenários. No ano 1, a dívida real mediana cai de 0,62 para 0,40 mi.

### 4.3 Receitas e despesas

A tabela mostra médias reais por equipe (US$ mi) nas três contas de maior efeito. A íntegra, com todas as 47 contas, categoria, P05, P50 e P95, está em [receitas_despesas.csv](results/tables/receitas_despesas.csv).

| Conta | Ano 1: controle → 002-A | Ano 10 | Ano 100 |
| --- | --- | --- | --- |
| Investidor (receita) | 37,4 → 49,8 | 30,3 → 37,8 | 30,9 → 45,1 |
| Multa do investidor (despesa) | 4,6 → 5,8 | 4,9 → 7,2 | 6,5 → **12,6** |
| Marketing (fora do teto) | 20,3 → 20,3 | 19,1 → 20,8 | 20,1 → 22,9 |
| TV / prêmios de corrida / construtores | iguais ao controle (indexados) | idem | idem |

O ganho líquido do investidor é bem menor que o bruto. No ano 100, cerca de 42% do aporte adicional médio (+14,2 mi) volta como multa adicional (+6,0 mi), porque a multa é proporcional ao aporte. As despesas operacionais sobem com o caixa: fabricação, reparos, engenharia, marketing e logística dos níveis mais caros.

### 4.4 Sobrevivência das equipes pequenas

São as equipes de porte inicial pequeno, 14 por mundo.

| Indicador | Cenário | Ano 1 | Ano 10 | Ano 30 | Ano 50 | Ano 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Patrimônio real mediano | SIM-ECO-001 | −3,82 | 6,08 | 35,74 | 13,67 | 3,75 |
| | Controle | −3,91 | 9,44 | 90,59 | 56,18 | 27,46 [14,5–61,4] |
| | **002-A** | −1,85 | 18,33 | 117,13 | 49,17 | 48,12 [26,6–94,0] |
| Com obrigações vencidas (%) | SIM-ECO-001 | 78,6 | 28,6 | 28,6 | 35,7 | 64,3 |
| | Controle | 78,6 | 21,4 | 14,3 | 14,3 | 14,3 [0–33] |
| | **002-A** | 71,4 | 14,3 | 0,0 | 7,1 | 0,0 [0–14] |
| Já passaram por atraso > 90 dias (acumulado, %) | SIM-ECO-001 | 78,6 | 85,7 | 92,9 | 100 | 100 |
| | Controle | 78,6 | 85,7 | 92,9 | 92,9 | 100 |
| | **002-A** | **35,7** | 64,3 | 71,4 | 78,6 | 100 [86–100] |
| Disputaram os 24 GPs (%) | SIM-ECO-001 | 0 | 28,6 | 57,1 | 42,9 | 21,4 |
| | Controle | 0 | 35,7 | 78,6 | 78,6 | 71,4 |
| | **002-A** | 0 | 57,1 | 92,9 | 85,7 | 85,7 |

Diferenças pareadas 002-A − controle no ano 100, média com IC95%: pequenas inadimplentes −12,7 p.p. (−14,3 a −11,2); pequenas com patrimônio negativo −5,3 p.p. (−6,3 a −4,3); temporada completa +18,6 p.p. (+16,0 a +21,4); patrimônio mediano +20,4 mi (+15,7 a +25,1). No ano 100, somando todos os mundos, 1,9% das pequenas que estão no Gold e 7,1% das que estão no Bronze têm obrigações vencidas.

### 4.5 Concentração de riqueza e equipes dominantes

| Indicador | Cenário | Ano 1 | Ano 10 | Ano 30 | Ano 50 | Ano 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Gini do patrimônio real (≥0) | SIM-ECO-001 | 0,78 | 0,73 | 0,69 | 0,70 | 0,78 |
| | Controle | 0,78 | 0,71 | 0,62 | 0,62 | 0,64 [0,60–0,68] |
| | **002-A** | 0,73 | 0,67 | 0,57 | 0,55 | 0,56 [0,53–0,59] |
| Fatia das 4 mais ricas (%) | Controle | 58,1 | 50,9 | 38,2 | 38,8 | 41,8 |
| | **002-A** | 50,7 | 45,5 | 34,0 | 32,9 | 36,8 |
| Patrimônio real da mais rica | SIM-ECO-001 | 79,7 | 376,6 | 291,5 | 286,0 | 257,3 |
| | Controle | 79,7 | 435,0 | 419,8 | 446,5 | 451,9 [373–572] |
| | **002-A** | 99,8 | 465,7 | 437,9 | 432,9 | 440,0 [393–651] |

| Pareado 002-A − controle, ano 100 | Média | IC95% | Mundos em alta |
| --- | --- | --- | --- |
| Gini | −0,082 | −0,088 a −0,077 | 0% |
| Mais rica (mi reais) | +7,7 | −9,3 a +25,7 | 52% |
| Mais rica / mediana | −5,2 | −6,0 a −4,5 | 12% |
| Equipe com mais títulos: patrimônio (mi reais) | +248 | +214 a +281 | 84% |
| Equipe com mais títulos / mediana | +3,1 | +1,9 a +4,2 | 70% |

No controle, a equipe com mais títulos do século termina em mediana com 88 mi reais, 2,6 vezes a mediana do mundo: ela empobrece. Na 002-A, termina com 430 mi, 8,8 vezes a mediana: ela conserva a riqueza. É o mesmo patamar da mais rica e ainda fica abaixo da razão de SIM-ECO-001 no ano 30, que era de 17,7.

### 4.6 Concentração de títulos

Fonte: [titulos_janelas.csv](results/tables/titulos_janelas.csv). Título é o líder da categoria com pontos.

| Gold, janela | Maior fatia de uma equipe: SIM-ECO-001 / controle / **002-A** | HHI | Campeões distintos | Dominante com perfil ineficiente |
| --- | --- | --- | --- | --- |
| 1–25 | 0,56 / 0,48 / 0,48 | 0,45 / 0,37 / 0,37 | 4 / 4 / 4 | 0% / 0% / 0% |
| 26–50 | 0,50 / 0,56 / 0,46 | 0,37 / 0,40 / 0,31 | 5 / 4 / 5 | 22% / 15% / 66% |
| 51–75 | 0,52 / 0,46 / **0,68** | 0,40 / 0,32 / **0,55** | 4 / 5 / 3 | 16% / 55% / **80%** |
| 76–100 | 0,60 / 0,56 / **0,92** [P95 1,00] | 0,47 / 0,42 / **0,85** | 3 / 3 / **2** | 8% / 52% / **84%** |
| 1–100 | 0,27 / 0,23 / 0,36 | 0,17 / 0,14 / 0,22 | 11 / 13 / 9 | 9% / 16% / 80% |

Em Bronze e Silver, a estratégia **reduz** a concentração. No Bronze, o HHI do século cai de 0,044 para 0,037, com 35 campeões distintos contra 33, e a dinastia de SIM-ECO-001 no Bronze (HHI 0,50–0,56 depois do ano 50) desaparece. A concentração cresce apenas no Gold, a partir do ano ~50. Pareado no ano 100: maior fatia acumulada de títulos Gold +0,139 (IC95% +0,118 a +0,161), 85% dos mundos em alta.

### 4.7 Perfil administrativo e porte (ano 100)

| Perfil | Patrimônio real mediano: SIM-ECO-001 / controle / **002-A** | Obrigações vencidas (%) |
| --- | --- | --- |
| Conservadora | 15,4 / 22,7 / 23,1 | 37,9 / 5,4 / 5,1 |
| Equilibrada | 3,3 / 70,2 / 38,6 | 66,1 / 13,9 / 6,4 |
| Agressiva | 3,9 / 45,5 / 92,5 | 61,8 / 20,9 / 3,7 |
| **Ineficiente** | 2,1 / 12,9 / **161,8** | 86,4 / 40,6 / 6,5 |

| Categoria | Patrimônio real mediano: controle / **002-A** | Obrigações vencidas (%): controle / **002-A** | GPs (mediana) |
| --- | --- | --- | --- |
| Bronze | 9,4 / 21,5 | 36,6 / 7,9 | 13 / 24 |
| Silver | 53,2 / 79,4 | 6,7 / 3,4 | 24 / 24 |
| Gold | 229,3 / 227,2 | 8,9 / 4,7 | 24 / 24 |

O porte inicial deixa de explicar o resultado: pequenas, intermediárias e grandes terminam com 41,6, 42,8 e 55,5 mi. O perfil passa a explicar quase tudo. O perfil ineficiente, o pior em todos os cenários anteriores, vira o mais rico e o dominante do Gold.

### 4.8 Casos extremos (ano 100, 002-A)

Fonte: [extremos.csv](results/tables/extremos.csv).

- Pior mundo para as pequenas: semente 530021, com 28,6% das pequenas inadimplentes. Várias sementes (a primeira é 530001) chegam a 100% das pequenas com atraso > 90 dias acumulado, como nos outros dois cenários.
- Maior concentração de títulos Gold: semente 530082, com 60% dos títulos do século para uma equipe. No controle, o máximo é 45% (530097).
- Maior desigualdade: semente 530068, com Gini 0,617 e mais rica a 22,3 vezes a mediana. É menor que o pior caso do controle, de 27,98 vezes (530116).
- Menor patrimônio mediano: semente 530006, com 33,4 mi. É maior que o máximo de SIM-ECO-001, de 9,3 mi.

## 5. Gráficos

![Evolução longitudinal](results/charts/longitudinal.png)

O gráfico mostra a mediana entre 128 mundos e a faixa P05–P95 ao longo das 100 temporadas. As séries anuais estão em [series_anuais.csv](results/tables/series_anuais.csv).

## 6. Desequilíbrios econômicos e limitações metodológicas

### 6.1 Desequilíbrios econômicos observados (efeito da estratégia, pareado com o controle)

1. **Dinastia no Gold no longo prazo.** Com mais capital, uma equipe dominante do Gold permanece solvente e acumula títulos. Na janela 76–100, a fatia mediana do maior campeão é de 92%, com 2 campeões distintos. O redutor por caixa livre não segura isso, porque o dominante gasta em vez de acumular caixa. A riqueza não se concentra mais que no controle; os títulos, sim.
2. **Inversão de mérito administrativo.** O perfil ineficiente sai de 12,9 para 161,8 mi de patrimônio real mediano e domina o Gold em 84% dos mundos. Mais aporte recompensa a política de gasto alto (combustível, marketing e logística no nível 5, folha a 140%) em vez de puni-la.
3. **Multas de investidor dobram.** A média real no ano 100 passa de 6,5 para 12,6 mi por equipe. Quase metade do aporte extra volta como multa, e a escala da multa cresce junto com a do aporte.
4. **O choque de abertura continua.** No ano 1, 74% das equipes abrem episódio de insolvência e 24% passam de 90 dias de atraso. Ao fim do século, 100% das pequenas já tiveram ao menos um atraso longo.

### 6.2 Limitações metodológicas (não são achados econômicos)

- Valem todas as limitações registradas em [METODOLOGIA.md de SIM-ECO-001](../sim_eco_001/METODOLOGIA.md): esporte estatístico, largada sem caixa nem ativos, propensões sintéticas de patrocínio e renovação, e cobertura parcial de produção, pessoas e mercado.
- **Política "ineficiente".** O achado 6.1.2 depende de como o simulador define o perfil. Ele usa investidor "competitivo" e os níveis mais caros de combustível, que trazem ganho de potência no modelo. Parte do resultado pode vir da representação estatística do esporte, em que dinheiro gasto vira desempenho, e não da economia. Antes de concluir sobre o jogo, convém verificar isso com o motor esportivo.
- **Largada sem caixa.** A hipótese de SIM-ECO-001 explica o choque do ano 1 e reaparece aqui. No ano 1, o redutor do investidor é sempre de 100%.
- **Títulos.** Título é o líder com pontos, com desempate de SIM-ECO-001. As fatias de títulos por janela de 25 anos têm poucos eventos por mundo e são sensíveis.
- **Envoltório.** As variantes trocam `BASE`, `FUEL`, `MARK` e `LOGISTICS` no módulo em execução. Um teste prova que a referência continua idêntica depois da troca.
- **Interpretação do protocolo.** "Preservar contratos vigentes" foi lido como manter congelados, na vigência, os valores nominais dos contratos ativos, regra já presente no simulador. Não foi ligado o cenário `vigentes`, que alteraria as condições iniciais. A linearização do combustível foi aplicada também ao controle.
- **Sensibilidades.** Não foram executadas, porque não estavam atribuídas. Ficaram de fora 5% de inflação, crise e marketing/logística fixos.

## 7. Decisões posteriores a SIM-ECO-001 e o simulador comum

O simulador comum não foi alterado. Situação dos itens verificados:

| Item | Situação no simulador comum (PR #87) | Neste experimento |
| --- | --- | --- |
| Indexação integral de TV e prêmios a 3% (protocolo SIM-ECO-002) | Opcional (`indexed_public`), desligada no `principal` | Ligada no controle e na estratégia |
| Distribuição linear dos cinco níveis de preço (protocolo SIM-ECO-002) | Combustível 1,5/2,25/3/4/5 (não linear); marketing e logística já lineares | Combustível linearizado no envoltório |
| Investidores a 80% (específico da 002-A) | Fixo em 60% (`cut`) | Aplicado no envoltório |
| Escada intermediária de multa 5/10/20/30/40/50/60/65%: **proposta não aprovada** (ORG-001, PR #78, `6275800`) | Usada (`fines_lab`), com 65% a partir de 8 posições | **Não incorporado.** Herdado sem alteração; afeta a §4.3 |
| GP-06: prêmios, bônus e multas esportivos desativados até as competições oficiais | Avaliados com o campeonato de laboratório, a pedido de SIM-ECO-001 | Não incorporado (mantém comparabilidade) |

Não encontrei outra decisão posterior registrada no GitHub que afete os parâmetros. O PR #87 não tem comentários nem pareceres.

## 8. Reprodução

A partir de `tests/experiments/sim_eco_002_a/`, com Python 3.12 ou 3.13, NumPy 2.3.5, pandas 2.2.3 e Matplotlib 3.10.8:

```bash
export OPENBLAS_NUM_THREADS=1
python -m unittest -v test_eco002                        # testes dirigidos
(cd ../sim_eco_001 && python -m unittest -v test_simulate) # regressão do simulador comum
./batch.sh                                                # protocolo + eco_002_a, 128 × 100 (~3 min com 2 núcleos)
python verify.py                                          # verificador do PR #87 sobre os novos CSVs
MPLCONFIGDIR=/tmp/mpl python analyze.py                   # tabelas, pareamento e gráfico
# Uma trajetória isolada:
python eco002.py eco_002_a --runs 1 --years 100 --first-seed 530001 --output /tmp/a.csv.gz
```

Os brutos estão divididos em partes de 32 MiB, como no PR #87. Para remontar e conferir:

```bash
cd results/raw && for f in protocolo eco_002_a; do cat $f.csv.gz.part-* > $f.csv.gz; done
cd .. && sha256sum --check SHA256SUMS
```

`analyze.py` remonta sozinho as partes de `principal.csv.gz` de SIM-ECO-001 em `/tmp`.

## 9. Encerramento

- **Arquivos**: `tests/experiments/sim_eco_002_a/`: `eco002.py`, `test_eco002.py`, `verify.py`, `analyze.py`, `batch.sh`, `plan.tsv`, `requirements.txt`, `RELATORIO.md` e `results/` (logs, tabelas, gráfico, brutos em partes e SHA256SUMS). Nenhum arquivo fora dessa pasta.
- **Distinções.** Isto é uma publicação experimental. Não é auditoria, integração, aceite nem validação física.
- **Próxima ação sugerida** (para decisão do criador ou da coordenação, não iniciada): antes de adotar os 80%, avaliar um freio ao dominante sustentado no Gold e a definição do perfil ineficiente no simulador comum.
