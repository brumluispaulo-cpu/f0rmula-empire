# SIM-ECO-002-E — Reestruturação das receitas comerciais

**Fórmula Empire · FEM-CCH (Claude Chat) · 11/12/2026 · experimento, sem efeito normativo**

| Item | Valor |
| --- | --- |
| Tarefa | SIM-ECO-002-E, protocolo comum SIM-ECO-002 |
| Branch | `sim/eco-002-e-cch`, criada a partir de `sim/eco-001` (`1a751dfc0a14b995749fcebf92afc487c6447eac`, PR #87), como 002-A (#88) e 002-B (#89). A branch atribuída, `sim/eco-002-e`, foi ocupada durante a execução pelo PR #91 (FEM-CCD) e não foi tocada (§11) |
| Simulador | `tests/experiments/sim_eco_001/simulate.py` do PR #87, **sem edição** (SHA-256 `0b17b9d9…6ddd5`, fixado em teste). Variantes aplicadas por [`eco002e.py`](eco002e.py) |
| Amostra | 128 mundos × 42 equipes (16/14/12) × 24 GPs × 100 temporadas, sementes 530001–530128. 537.600 equipes-temporada por braço |
| Produção, `main`, merge, APK | Sem alteração e sem execução |

As mudanças são experimentais e não são decisões aprovadas. Este relatório não declara equilíbrio validado.

## 1. Pergunta e resposta curta

Reestruturar as receitas comerciais — patrocínio adiantado, TV e prêmios de construtores maiores, marketing mais barato — sustenta as equipes pequenas sem enriquecer demais as campeãs?

**Sustentação das pequenas: a melhor das três estratégias, mas incompleta.** Contra o controle, no ano 100 a mediana das pequenas com obrigações vencidas cai de 14,3% para 0% (Δ −15,0 p.p., IC95% −16,5 a −13,3). O calendário completo passa de 71,4% para 92,9%. No ano 30, a equipe Bronze disputa 8,46 GPs a mais (IC 8,09 a 8,84), contra +6,49 da A e +6,48 da B. O choque de abertura diminui, mas não some: no ano 1, 78,6% das equipes abrem episódio de insolvência (controle 92,9%). Até o ano 100, 85,7% das pequenas já tiveram ao menos um atraso > 90 dias.

**Enriquecimento das campeãs: a riqueza se desconcentra, mas o Gold vira dinastia, mais forte que na A e na B.** O Gini do patrimônio cai de 0,641 para 0,545. Nos anos 51–100, porém, o Gold tem mediana de 2 campeões distintos (controle 7). A maior fatia de títulos de uma equipe sobe de 0,36 para 0,92 na mediana: Δ médio por semente +0,470 (IC +0,432 a +0,505), contra +0,340 na A e +0,360 na B. Em 95% dos mundos o dominante tem perfil **ineficiente**. A equipe com mais títulos do século termina com 472 mi reais de patrimônio, contra 88 mi no controle.

**Conclusão:** a estratégia E é a que mais protege o Bronze e mais converte receita em engenharia. É também a que mais concentra títulos no Gold. O desequilíbrio econômico-esportivo do topo é o mesmo achado de A e B, agora mais intenso (§6).

## 2. Desenho

| Braço | Investidores | Patrocínio (abertura / GPs / encerramento) | TV | Construtores | Marketing (% do teto) | Combustível (% do teto) | Papel |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `sim_eco_001` | 60% + redutor | 25 / 60 / 15 | nominal | nominal | 10/15/20/25/30 | 1,5/2,25/3/4/5 | Referência publicada (PR #87) |
| `protocolo` | 60% + redutor | 25 / 60 / 15 | indexada 3% | indexado 3% | 10/15/20/25/30 | 1,5/2,375/3,25/4,125/5 | **Controle** (idêntico ao controle da 002-A) |
| `eco_002_e` | 60% + redutor | **40 / 45 / 15** | **+50%**, indexada | **+25%**, indexado | **5/10/15/20/25** | 1,5/2,375/3,25/4,125/5 | Estratégia |
| `controle_indexado` | 60% + redutor | 25 / 60 / 15 | indexada 3% | indexado 3% | 10/15/20/25/30 | 1,5/2,25/3/4/5 | Só para a comparação A/B/E (controle da 002-B) |

Parâmetros mantidos na E: corte de 40% e redutor por caixa livre dos investidores, valores totais dos contratos de patrocínio, premiação individual (corrida), logística (4,5–8,5%) e pneus. A inflação é de 3%. Em todos os braços indexados, as receitas públicas — TV, prêmios de corrida e de construtores — seguem integralmente o índice de preços.

- **Patrocínio 40/45/15.** O valor anual de cada contrato não muda. Muda só o calendário: 40% na abertura da anuidade, 45% nos 24 GPs conforme o desempenho (com o mesmo fator SP_GP de 100/70/65/60/50/30/20% por distância da meta) e 15% no encerramento (com o mesmo fator SP_END). Na meta, a soma dá 100%, como no comum.
- **TV +50%.** Bronze/Silver/Gold: 3/9/24 mi no ano 1 (comum: 2/6/16), indexados.
- **Construtores +25%.** Campeão 5/15/40 mi e último 0,625/1,875/5 mi; a escala linear entre eles acompanha. Indexados.
- **Marketing 5–25%.** Cinco níveis lineares. Os multiplicadores de reputação (POS_REP/NEG_REP) não mudam.
- **Combustível linear 1,5–5%.** Regra comum do protocolo, aplicada também no controle, como na 002-A.

**Como a divisão do patrocínio foi alterada sem editar o simulador.** As tabelas (TV, construtores, marketing, combustível) são trocadas no módulo em execução, como na A e na B. A divisão 25/60/15, porém, é fixa no código (`ratio(sp_value,25)` e `SP_GP[gap]*6 … /24_000`). O envoltório carrega uma cópia em memória do código-fonte comum, com cinco substituições textuais exatas que só trocam essas constantes por parâmetros. Cada substituição é exigida uma vez, e a carga falha se o código comum mudar. Com os parâmetros comuns (25, 6, 24.000), a cópia reproduz o simulador original bit a bit (teste `test_derived_module_is_pure_parameterisation`). Os controles rodam no módulo original.

**Comparações.** `eco_002_e − protocolo` isola o efeito da estratégia. `eco_002_e − sim_eco_001` responde à comparação com a referência. Para comparar estratégias, cada uma é medida contra o próprio controle: A − protocolo, B − controle_indexado, E − protocolo. Todas as diferenças são pareadas por semente. O IC95% usa 2.000 reamostragens bootstrap dos 128 mundos, com semente `530900 + horizonte`, como em SIM-ECO-001, A e B. As 42 equipes de um grid não são tratadas como amostras independentes. Os indicadores e critérios são os da A (métricas por mundo, janelas de títulos, segmentos, contas, extremos) somados aos da B (médias por categoria pareadas, títulos 51–100 por semente, campeãs recorrentes ≥ 10 títulos, sobrevivência por coorte, jogador marcado).

## 3. Testes e verificações

| Verificação | Resultado | Evidência |
| --- | --- | --- |
| 11 testes dirigidos da 002-E: SHA-256 do simulador comum; cópia parametrizada idêntica ao comum (2 configurações, 2 sementes, 4 anos); tabelas da estratégia e do que foi mantido (logística, pneus, BASE, prêmio individual, patrocínio-base); 40/45/15 na meta; patrocínio de abertura = 40% exato dos contratos da temporada, GPs ≤ 45% e encerramento ≤ 18,75%; TV = 3/9/24 mi × índice, exato; construtores = fórmula do comum com a tabela +25%, exato; faixas efetivas de marketing, combustível e logística sobre o teto; investidor do ano 1 idêntico ao controle; módulo comum intacto depois da troca; conservação de caixa, dívida, resultado e patrimônio; teto; caixa ≥ 0; sem duplicidade; determinismo; independência do lote; jogador = IA | **11/11 OK** | [testes.log](results/testes.log) |
| Regressão: suíte original de SIM-ECO-001, sem alterações | **14/14 OK** | [testes.log](results/testes.log) |
| Verificador independente `verify_results.py` do PR #87, lido sem edição. Só a referência literal de TV do braço E é trocada em memória (3/9/24 mi), exigida uma vez | **9.600 verificações por bloco, 1.612.800 registros (3 braços), OK** | [validacao.log](results/validacao.log) |
| Reexecução integral e independente do braço E | **SHA-256 idêntico** | [replay.log](results/replay.log) |
| Controle `protocolo` × dados publicados da 002-A (#88) | **Idêntico bit a bit** (SHA `9778e735…1c62`) | [replay.log](results/replay.log) |
| `controle_indexado` e braço B reexecutados × dados de horizonte publicados na 002-B (#89) | 120 de 121 colunas idênticas. `cap_pct` (float derivado) difere no último bit (≤ 3,6e-15) em 249 de 37.632 registros. Os SHA-256 dos arquivos completos diferem por isso | [replay.log](results/replay.log) |
| Números da A e da B recalculados aqui com o mesmo código | Conferem com os relatórios publicados. Ex.: B, Bronze, ano 30, Δ GPs +6,48 [6,12; 6,85]; A, pequenas inadimplentes no ano 100, 14,3% → 0% | [comparacao_estrategias.csv](results/tables/comparacao_estrategias.csv) |
| `tools/run_tests.sh` com Godot 4.7.2-stable (SHA-512 conferido contra `smoke.yml`) | 424 testes, **417 aprovados, 7 falhos** | [regressao.log](results/regressao.log) |
| Integridade dos dados brutos | SHA-256 | [SHA256SUMS](results/SHA256SUMS) |

**As 7 falhas da regressão Godot são as mesmas dos PRs #87, #88 e #89:** `test_dev003_t10_scope`, `test_dev004_t10_scope_export`, `test_dev005_t10_r05`, `test_dev006_t08_architecture`, `test_dev007_t09_architecture`, `test_dev008_t05_t07_policy_determinism` e `test_t02_dependencies`. A causa é única: o verificador DEV-002 aponta que `tests/experiments/sim_eco_001/export_labs.gd` faz preload de `economic_balance/*` e `team_ai/*`, que não existem na base. O log não menciona `sim_eco_002_e`, e esta entrega não contém `.gd`. Nada foi ocultado nem desabilitado. A correção pertence ao PR #87 e depende de decisão.

**Ambiente.** Python 3.13.18, NumPy 2.3.5, pandas 2.2.3, Matplotlib 3.10.8 (versões fixadas em `requirements.txt`), `OPENBLAS_NUM_THREADS=1`. A divergência de último bit em `cap_pct` frente à #89 (Python 3.12.3) é atribuída ao ambiente: todos os valores monetários e contagens coincidem.

## 4. Resultados

Os valores são medianas entre mundos, com faixa [P05–P95] quando indicada. Os montantes estão em US$ milhões; "real" significa a preços do ano 1. Em cada mundo, o indicador é primeiro a mediana (ou a proporção) das 42 equipes. Íntegras: [mundos_por_horizonte.csv](results/tables/mundos_por_horizonte.csv), [resumo_mundos.csv](results/tables/resumo_mundos.csv), [segmentos.csv](results/tables/segmentos.csv) e [pareado.csv](results/tables/pareado.csv).

### 4.1 Caixa, lucro, patrimônio e operação

| Indicador | Cenário | Ano 1 | Ano 10 | Ano 30 | Ano 50 | Ano 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Caixa real | SIM-ECO-001 | 0,00 | 5,41 | 5,13 | 2,79 | 0,00 |
| | Controle | 0,00 | 9,11 | 29,15 | 29,58 | 20,54 |
| | **002-E** | 2,81 | 23,13 | 43,33 | 49,53 | 41,73 |
| Caixa nominal | Controle | 0,00 | 11,88 | 68,70 | 125,90 | 383,22 |
| | **002-E** | 2,81 | 30,17 | 102,10 | 210,80 | 778,58 |
| Lucro real | SIM-ECO-001 | −1,85 | 1,52 | 1,10 | 0,47 | 0,29 |
| | Controle | −1,87 | 1,91 | 1,97 | 1,52 | 1,53 |
| | **002-E** | 2,31 | 2,60 | 1,41 | 1,33 | 1,67 |
| Patrimônio real | SIM-ECO-001 | 0,72 | 10,07 | 15,00 | 11,14 | 3,55 |
| | Controle | 0,70 | 14,64 | 37,10 | 40,43 | 29,86 |
| | **002-E** | 4,70 | 32,22 | 59,24 | 65,07 | 55,91 |
| GPs disputados (média/equipe) | SIM-ECO-001 | 13,3 | 15,9 | 15,0 | 14,1 | 10,5 |
| | Controle | 13,2 | 17,3 | 18,7 | 19,2 | 19,4 |
| | **002-E** | 16,2 | 20,6 | 22,1 | 23,1 | 23,4 |
| Uso do teto (%) | Controle | 40,3 | 40,1 | 43,0 | 43,2 | 43,7 |
| | **002-E** | 44,0 | 45,9 | 47,5 | 48,8 | 49,5 |
| Engenharia real por equipe (mediana) | SIM-ECO-001 | 1,37 | 1,24 | 0,77 | 0,54 | 0,40 |
| | Controle | 1,37 | 2,06 | 2,17 | 3,13 | 5,16 |
| | **002-E** | 1,56 | 5,23 | 11,06 | 12,80 | 13,11 |

Pareado E − controle no ano 100: patrimônio mediano +24,9 mi (IC +23,0 a +26,9), maior em 98% dos mundos. Engenharia mediana +5,9 mi (+5,2 a +6,6). O teto nunca é ultrapassado, e nenhuma equipe termina com caixa negativo. A engenharia por equipe soma desenvolvimento, fabricação, materiais, testes e folhas de engenharia e fábrica (critério da A). Na §5 aparece também o critério da B, sem as folhas.

### 4.2 Solvência, endividamento e promoções

| Indicador (% das 42 equipes) | Cenário | Ano 1 | Ano 10 | Ano 30 | Ano 50 | Ano 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Novo episódio de insolvência | SIM-ECO-001 | 92,9 | 47,6 | 38,1 | 40,5 | 54,8 |
| | Controle | 92,9 | 40,5 | 26,2 | 23,8 | 26,2 |
| | **002-E** | 78,6 | 21,4 | 14,3 | 7,1 | 4,8 |
| Inadimplência > 90 dias no ano | SIM-ECO-001 | 54,8 | 28,6 | 28,6 | 31,0 | 45,2 |
| | Controle | 54,8 | 23,8 | 16,7 | 14,3 | 14,3 |
| | **002-E** | 31,0 | 9,5 | 4,8 | 0,0 | 0,0 |
| Obrigações vencidas no fechamento | Controle | 54,8 | 23,8 | 19,0 | 19,0 | 19,0 |
| | **002-E** | 40,5 | 11,9 | 4,8 | 2,4 | 2,4 |
| Equipes com dívida | Controle | 88,1 | 40,5 | 40,5 | 38,1 | 40,5 |
| | **002-E** | 78,6 | 38,1 | 38,1 | 42,9 | 40,5 |
| Promoções acumuladas (por mundo) | SIM-ECO-001 | 0 | 8 | 26 | 38 | 60 |
| | Controle | 0 | 8 | 32 | 55 | 114 |
| | **002-E** | 0 | 9 | 33 | 58 | 125 |

Pareado E − controle: no ano 1, insolvência −15,8 p.p. (IC −16,6 a −15,1) e atraso > 90 dias −26,4 p.p. (−27,3 a −25,6). No ano 100, −20,2 p.p. e −14,2 p.p., sem nenhum mundo em alta. A frequência de endividamento quase não muda.

### 4.3 Receitas e despesas: como a reestruturação chega ao caixa

Médias reais por equipe (US$ mi), controle → 002-E. Íntegra, com as 47 contas, categoria, P05, P50 e P95: [receitas_despesas.csv](results/tables/receitas_despesas.csv).

| Conta | Ano 1 | Ano 30 | Ano 100 | Ano 30 — Bronze / Silver / Gold (Δ) |
| --- | --- | --- | --- | --- |
| Patrocínio de abertura | 3,17 → 5,08 | 6,34 → 10,30 | 6,34 → 10,57 | +0,98 / +2,87 / +9,19 |
| Patrocínio por GP | 4,30 → 3,62 | 11,24 → 8,67 | 11,46 → 8,75 | +0,02 / −2,16 / −6,50 |
| Patrocínio de encerramento | 1,46 → 1,47 | 3,01 → 3,04 | 3,02 → 3,14 | +0,06 / +0,02 / −0,01 |
| **Patrocínio total** | 8,93 → 10,17 | 20,59 → 22,01 | 20,82 → 22,46 | +1,06 / +0,72 / +2,68 |
| TV | 7,33 → 11,00 | 7,33 → 11,00 | 7,33 → 11,00 | +1,00 / +3,00 / +8,00 |
| Prêmios de construtores | 8,25 → 10,31 | 8,25 → 10,31 | 8,25 → 10,31 | +0,56 / +1,69 / +4,50 |
| Prêmios de corrida (mantidos) | 3,64 → 4,18 | 4,52 → 4,56 | 4,54 → 4,56 | +0,11 / 0,00 / 0,00 |
| Aporte de investidor | 37,36 → 37,36 | 30,86 → 28,68 | 30,88 → 32,44 | +0,18 / +1,03 / **−9,08** |
| Multa de investidor (despesa) | 4,59 → 4,83 | 5,72 → 7,35 | 6,53 → 9,41 | +0,15 / +2,37 / +2,77 |
| Marketing (despesa fora do teto) | 20,30 → 15,71 | 19,58 → 18,12 | 20,05 → 18,85 | −1,24 / +0,03 / −3,49 |
| Combustível (dentro do teto) | 2,91 → 2,91 | 2,74 → 3,30 | 2,84 → 3,50 | 0,00 / +0,51 / +1,37 |

![Composição das receitas](results/charts/receitas_composicao.png)

- **O patrocínio adiantado é o mecanismo que mais ajuda o Bronze.** Sem mudar o valor dos contratos, a abertura de 40% põe dinheiro em caixa antes do primeiro GP. O desempenho pesa menos: quem fica longe da meta perde menos. No Bronze, o patrocínio total sobe +1,06 mi no ano 30. No Gold, a parcela por GP cai 6,50 mi, mas a de abertura sobe 9,19 mi.
- **As receitas públicas somam +5,77 mi por equipe** e são previsíveis: +1,67 no Bronze, +4,69 no Silver e +12,50 no Gold. Em valor absoluto, o ganho é maior para quem está acima, porque a escala de TV e de construtores é por categoria.
- **O redutor recaptura parte do ganho no Gold.** Com mais caixa livre, o aporte Gold cai 9,08 mi no ano 30. No ano 100, o efeito se inverte (+4,26 mi), porque as equipes gastam o caixa e o redutor aprova mais.
- **O marketing barato economiza pouco.** A despesa média cai só 1,46 mi no ano 30, porque as equipes sobem de nível quando o caixa permite. No Silver, a despesa fica igual.
- **As multas de investidor sobem** (+2,88 mi no ano 100): mais equipes competem pelas mesmas posições-meta. O aumento é menor que na A (+6,03) e semelhante ao da B (+2,31).

### 4.4 Sobrevivência das equipes pequenas

São as equipes de porte inicial pequeno, 14 por mundo.

| Indicador | Cenário | Ano 1 | Ano 10 | Ano 30 | Ano 50 | Ano 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Patrimônio real mediano | SIM-ECO-001 | −3,82 | 6,08 | 35,74 | 13,67 | 3,75 |
| | Controle | −3,91 | 9,44 | 90,59 | 56,18 | 27,46 |
| | **002-E** | 0,00 | 21,98 | 149,43 | 73,63 | 53,93 |
| Com obrigações vencidas (%) | Controle | 78,6 | 21,4 | 14,3 | 14,3 | 14,3 |
| | **002-E** | 57,1 | 14,3 | 0,0 | 0,0 | 0,0 |
| Já passaram por atraso > 90 dias (acumulado, %) | Controle | 78,6 | 85,7 | 92,9 | 92,9 | 100 |
| | **002-E** | **35,7** | 50,0 | 60,7 | 64,3 | 85,7 |
| Disputaram os 24 GPs (%) | Controle | 0 | 35,7 | 78,6 | 78,6 | 71,4 |
| | **002-E** | 0 | 64,3 | 92,9 | 85,7 | 92,9 |

Pareado E − controle no ano 100, média com IC95%: pequenas inadimplentes −15,0 p.p. (−16,5 a −13,3); pequenas com patrimônio negativo −5,5 p.p. (−6,4 a −4,5); temporada completa +23,3 p.p. (+20,9 a +25,7); patrimônio mediano +29,8 mi (+25,1 a +34,9); atraso acumulado −13,3 p.p. (−15,0 a −11,5).

**Coorte das 768 pequenas que começam no Bronze** ([sobrevivencia.csv](results/tables/sobrevivencia.csv)):

| Indicador | SIM-ECO-001 | Controle | 002-A | 002-B | **002-E** |
| --- | --- | --- | --- | --- | --- |
| Nunca passaram de 90 dias de atraso, até o ano 10 | 7,8% | 7,9% | 23,6% | 30,9% | **35,7%** |
| Idem, até o ano 100 | 2,2% | 6,2% | 4,0% | 18,6% | 16,5% |
| Calendário completo no ano 100 | 24,3% | 74,5% | 87,1% | 87,5% | **90,4%** |
| Chegaram ao Silver até o ano 100 | 56,2% | 94,8% | 84,4% | 82,9% | 83,5% |
| Jogador marcado: encerramento acumulado no ano 10 | 81,2% | 82,8% | 57,0% | 36,7% | **18,0%** |
| Idem, no ano 100 | 84,4% | 84,4% | 96,9% | 68,8% | 66,4% |

Como na B, menos pequenas chegam ao Silver do que no controle. A vaga de promoção continua sendo uma por fronteira e por ano, e o Silver fica mais forte e mais estável. O marcador de encerramento do jogador cai muito na primeira década, mas sobe de novo para quem permanece no Bronze (66% no ano 100): **o risco é adiado, não eliminado**.

### 4.5 Concentração de riqueza e equipes dominantes

| Indicador | Cenário | Ano 1 | Ano 10 | Ano 30 | Ano 50 | Ano 100 |
| --- | --- | --- | --- | --- | --- | --- |
| Gini do patrimônio real (≥ 0) | SIM-ECO-001 | 0,78 | 0,73 | 0,69 | 0,70 | 0,78 |
| | Controle | 0,78 | 0,71 | 0,62 | 0,62 | 0,64 |
| | **002-E** | 0,71 | 0,65 | 0,57 | 0,54 | 0,55 |
| Fatia das 4 mais ricas (%) | Controle | 58,1 | 50,9 | 38,2 | 38,8 | 41,8 |
| | **002-E** | 49,0 | 43,0 | 34,5 | 32,7 | 36,0 |
| Patrimônio real da mais rica | Controle | 79,7 | 435,0 | 419,8 | 446,5 | 451,9 |
| | **002-E** | 95,6 | 522,3 | 497,6 | 457,0 | 488,5 |

| Pareado E − controle, ano 100 | Média | IC95% | Mundos em alta |
| --- | --- | --- | --- |
| Gini | −0,096 | −0,101 a −0,091 | 0% |
| Mais rica (mi reais) | +77,2 | +53,9 a +101,3 | 72% |
| Mais rica / mediana | −5,3 | −6,0 a −4,5 | 13% |
| Equipe com mais títulos do século: patrimônio (mi reais) | **+341,3** | +306,0 a +376,1 | 93% |
| Equipe com mais títulos / mediana | +3,6 | +2,5 a +4,7 | 71% |
| Dominante do século com perfil ineficiente | +0,75 | +0,66 a +0,83 | 77% |

**Campeãs recorrentes no Gold** (≥ 10 títulos nos anos 51–100, no Gold nos anos 50 e 100; critério da B, [dominantes.csv](results/tables/dominantes.csv)):

| | SIM-ECO-001 | Controle | 002-A | 002-B | **002-E** |
| --- | --- | --- | --- | --- | --- |
| Equipes (128 mundos) | 143 | 61 | 122 | 111 | **174** |
| Caixa real mediano no ano 100 | 164,5 | 348,9 | 348,6 | 383,1 | **424,3** |
| Variação mediana do caixa, anos 50 → 100 | +67,7 | +232,7 | +16,5 | −5,3 | +21,9 |
| Com perfil ineficiente | 19% | 25% | 70% | 76% | **85%** |

As campeãs recorrentes partem de um patamar alto e o mantêm. Não há crescimento indefinido de caixa: a mediana varia +21,9 mi entre os anos 50 e 100.

### 4.6 Concentração de títulos

Fonte: [titulos_janelas.csv](results/tables/titulos_janelas.csv) e [titulos_51_100_pareado.csv](results/tables/titulos_51_100_pareado.csv). O título é do líder da categoria com pontos.

| Gold, janela | Maior fatia de uma equipe: SIM-ECO-001 / controle / **002-E** | Campeões distintos | Dominante com perfil ineficiente |
| --- | --- | --- | --- |
| 1–25 | 0,56 / 0,48 / 0,44 | 4 / 4 / 4 | 0% / 0% / 0% |
| 26–50 | 0,50 / 0,56 / 0,48 | 5 / 4 / 5 | 22% / 15% / 72% |
| 51–75 | 0,52 / 0,46 / **0,92** | 4 / 5 / **2** | 16% / 55% / **95%** |
| 76–100 | 0,60 / 0,56 / **0,96** | 3 / 3 / **2** | 8% / 52% / **95%** |
| 1–100 | 0,27 / 0,23 / 0,52 | 11 / 13 / 8 | 9% / 16% / 94% |

| Anos 51–100, média por semente | Controle | 002-E | Δ E (IC95%) | Δ A | Δ B |
| --- | --- | --- | --- | --- | --- |
| Gold: campeões distintos | 7,24 | 2,42 | −4,82 (−5,17 a −4,45) | −4,17 | −4,02 |
| Gold: maior fatia de títulos | 0,357 | 0,826 | +0,470 (+0,432 a +0,505) | +0,340 | +0,360 |
| Gold: HHI de títulos | 0,239 | 0,760 | +0,521 (+0,477 a +0,561) | +0,357 | +0,372 |
| Silver: campeões distintos | 19,23 | 14,54 | −4,69 (−5,26 a −4,16) | −2,50 | −3,19 |
| Bronze: campeões distintos | 19,38 | 20,52 | +1,14 (+0,48 a +1,84) | +2,13 | +2,06 |

No Bronze, a concentração cai. No Silver, sobe moderadamente. No Gold, a dinastia começa por volta do ano 50 e se consolida a partir do ano 75 ([longitudinal.png](results/charts/longitudinal.png), último painel).

### 4.7 Perfil administrativo e porte (ano 100)

| Perfil | Patrimônio real mediano: SIM-ECO-001 / controle / **002-E** | Obrigações vencidas (%): controle / **002-E** |
| --- | --- | --- |
| Conservadora | 15,4 / 22,7 / 28,0 | 5,4 / 2,7 |
| Equilibrada | 3,3 / 70,2 / 42,0 | 13,9 / 2,6 |
| Agressiva | 3,9 / 45,5 / 101,2 | 20,9 / 3,4 |
| **Ineficiente** | 2,1 / 12,9 / **227,6** | 40,6 / 3,7 |

| Porte | Patrimônio real mediano: controle / **002-E** | Obrigações vencidas (%): controle / **002-E** | GPs (média) |
| --- | --- | --- | --- |
| Pequena | 28,2 / 53,5 | 16,9 / 2,0 | 19,6 / 23,4 |
| Intermediária | 29,1 / 49,8 | 17,8 / 2,8 | 19,6 / 23,5 |
| Grande | 36,6 / 64,7 | 21,4 / 4,4 | 18,8 / 23,3 |

O porte inicial deixa de explicar o resultado, como na A. O perfil passa a explicar quase tudo. O ineficiente, o pior em SIM-ECO-001 e no controle, vira o mais rico, e a ordem dos perfis se inverte. O equilibrado perde patrimônio em relação ao controle.

### 4.8 Casos extremos (ano 100)

Fonte: [extremos.csv](results/tables/extremos.csv).

- Pior mundo para as pequenas: semente 530026, com 14,3% das pequenas inadimplentes. No controle, o pior é 42,9% (530093).
- Maior concentração de títulos Gold no século: semente 530095, com 70% para uma equipe. No controle, o máximo é 45% (530097).
- Maior desigualdade: semente 530003 (Gini 0,588); maior razão mais rica/mediana, 19,6 (530033). No controle, os máximos são 0,698 e 27,98.
- Menor patrimônio mediano: semente 530124, com 39,0 mi, acima da mediana do controle (29,9).

## 5. Comparação das estratégias A, B e E

Cada estratégia contra o próprio controle, pareada por semente, mesmo código de análise. Íntegra: [comparacao_estrategias.csv](results/tables/comparacao_estrategias.csv).

![Comparação das estratégias](results/charts/comparacao_estrategias.png)

| Δ médio (IC95%) | A (investidores 80%) | B (despesas recorrentes) | **E (receitas comerciais)** |
| --- | --- | --- | --- |
| Bronze, GPs, ano 30 | +6,49 (6,08; 6,89) | +6,48 (6,12; 6,85) | **+8,46 (8,09; 8,84)** |
| Bronze, GPs, ano 100 | +8,12 | +8,24 | **+9,14 (8,75; 9,53)** |
| Bronze, atraso > 90 d, ano 30 (p.p.) | −19,6 | −22,6 | **−27,8 (−30,1; −25,5)** |
| Bronze, atraso > 90 d, ano 100 (p.p.) | −30,7 | −32,8 | −32,9 (−35,1; −30,8) |
| Bronze, caixa real, ano 100 | +6,87 | +7,12 | **+12,04 (11,48; 12,58)** |
| Engenharia (dev+testes+fabr.+mat.), todas, ano 30 | +1,65 | +1,91 | **+2,49 (2,34; 2,64)** |
| Engenharia, Gold, ano 100 | +3,50 | +3,47 | +4,18 (3,66; 4,70) |
| Patrimônio real, todas, ano 100 | +12,86 | +23,68 | +23,87 (22,36; 25,40) |
| Caixa real, Gold, ano 30 | +40,5 | +69,7 | +57,7 (53,3; 62,2) |
| Multa de investidor, todas, ano 100 | +6,03 | +2,31 | +2,88 (2,52; 3,25) |
| Gold, anos 51–100: maior fatia de títulos | +0,340 | +0,360 | **+0,470** (pior) |
| Gold, anos 51–100: campeões distintos | −4,17 | −4,02 | **−4,82** (pior) |
| Uso do teto, Bronze, ano 30 (p.p.) | +11,1 | +9,2 | +14,5 |

Leitura: a E tem o maior efeito no Bronze e na conversão em engenharia. Iguala a B no patrimônio total e gera menos multa que a A. Tem, porém, a maior concentração de títulos no Gold. As três estratégias produzem o mesmo tipo de desequilíbrio no topo. A E apenas o intensifica, porque injeta receita garantida (TV, construtores, abertura de patrocínio) que não depende de desempenho e que o redutor só absorve em parte.

## 6. Desequilíbrios econômicos e limitações metodológicas

### 6.1 Desequilíbrios econômicos observados (efeito da estratégia, pareado com o controle)

1. **Dinastia no Gold, mais forte que na A e na B.** Nos anos 51–100, a mediana é de 2 campeões distintos e a maior fatia é de 0,92. Há 174 campeãs recorrentes (controle 61). A receita garantida maior mantém o dominante solvente sem exigir resultados, e o redutor recaptura só parte disso: o aporte Gold cai no ano 30, mas volta a subir no ano 100.
2. **Inversão de mérito administrativo.** O perfil ineficiente passa de 12,9 para 227,6 mi de patrimônio real mediano e domina o Gold em 95% dos mundos. É o mesmo achado da A (161,8 mi, 84%), mais intenso.
3. **Receita pública regressiva em valor absoluto.** TV e construtores sobem +1,67 mi por equipe no Bronze e +12,50 mi no Gold. Em termos relativos, o ganho é parecido. Em dinheiro, ele amplia a distância entre categorias.
4. **O choque de abertura continua.** No ano 1, 78,6% das equipes abrem episódio de insolvência e 31% passam de 90 dias de atraso. No ano 100, 85,7% das pequenas já tiveram ao menos um atraso longo.
5. **O risco do jogador no Bronze é adiado.** O marcador de encerramento acumulado sobe de 18% no ano 10 para 66% no ano 100.
6. **Multas de investidor maiores** (+2,88 mi por equipe no ano 100), sobretudo no Silver (+3,11) e no Gold (+6,21). A meta é posicional: com todas as equipes mais fortes, o número das que falham não diminui.

### 6.2 Limitações metodológicas (não são achados econômicos)

- Valem todas as limitações de [METODOLOGIA.md de SIM-ECO-001](../sim_eco_001/METODOLOGIA.md): esporte estatístico, largada sem caixa nem ativos, propensões sintéticas de patrocínio e renovação, e cobertura parcial de produção, pessoas e mercado.
- **Perfil "ineficiente".** O achado 6.1.2 depende de como o simulador comum define o perfil. Ele usa os níveis mais caros de combustível, que dão ganho de potência no modelo. Parte do resultado pode vir da representação estatística do esporte, em que dinheiro vira desempenho. Antes de concluir sobre o jogo, convém verificar com o motor esportivo.
- **Parametrização do patrocínio.** A divisão 40/45/15 usa uma cópia em memória do simulador com cinco substituições de constantes. A equivalência com o original nos parâmetros comuns está provada em teste, mas é a única parte da E que não é uma troca de tabela. O ponto de abertura continua sendo o início da anuidade de cada contrato, inclusive nos plurianuais, como no comum.
- **"Manter valores totais dos contratos"** foi lido como manter o valor anual nominal de cada contrato e as mesmas propensões de oferta e duração. A soma 40 + 45 + 15 só fecha em 100% com desempenho na meta. Acima dela, os fatores SP_GP/SP_END pagam menos (GPs) ou mais (encerramento), como no comum.
- **"Indexação integral das receitas públicas"** foi lida como TV, prêmios de corrida e de construtores indexados a 3% (`indexed_public`). Patrocínios e investidores seguem a regra comum: valores de catálogo indexados na assinatura e congelados na vigência.
- **Verificador comum.** A única mudança, feita em memória, é a referência literal de TV do braço E. As verificações de TV dos controles e todas as demais ficam idênticas.
- **Títulos.** Janelas de 25 anos têm poucos eventos por mundo e são sensíveis. O critério de 50 anos da B é mais estável e foi incluído.
- **Sensibilidades** (inflação de 5%, crise, níveis fixos de marketing) não foram executadas, porque não estavam atribuídas.

## 7. Decisões posteriores a SIM-ECO-001 e o simulador comum

Consultei os HEADs de #78–#83 (inalterados desde SIM-ECO-001: `6275800`, `f0d6447`, `a5b80e6`, `979dc19`, `75074e9`, `3aa45fa`) e os PRs #87–#89. Não há pareceres de auditoria registrados. Em #88 e #89 há só comentários de CI.

| Item | Situação no simulador comum (PR #87) | Neste experimento |
| --- | --- | --- |
| Indexação de TV e prêmios a 3% (protocolo) | Opcional (`indexed_public`) | Ligada no controle e na estratégia |
| Combustível linear 1,5–5% (protocolo, como na 002-A) | 1,5/2,25/3/4/5 | Linearizado no controle e na estratégia |
| Escada intermediária de multa 5–65%: **proposta não aprovada** (ORG-001, #78) | Usada (`fines_lab`), com 65% a partir de 8 posições | **Não incorporado.** Herdado sem alteração; afeta §4.3 e §6.1.6 |
| GP-06: prêmios, bônus e multas esportivos desativados até as competições oficiais | Avaliados com o campeonato de laboratório | Não incorporado (mantém comparabilidade com SIM-ECO-001, A e B) |

## 8. Revisão complementar (CLAUDE.md, REF-001)

- O zip do CCGS 1.3.0 não está disponível nesta sessão efêmera. Nenhum arquivo do pacote foi lido, e a limitação foi registrada no "Registro de uso" de `docs/REFERENCIAS-EXTERNAS.md`.
- A revisão de código foi feita pelo executor sobre o Python do experimento, no eixo `code-review`. Aplicado dentro do escopo:
  - substituições textuais exigidas uma vez, com falha explícita se o código comum mudar;
  - prova de equivalência bit a bit da cópia parametrizada;
  - os controles rodam no módulo original, nunca na cópia;
  - `_reset` restaura tabelas e parâmetros nos dois módulos, coberto por teste;
  - SHA-256 do simulador comum fixado;
  - o verificador comum roda com o diretório corrente fixado, porque lê `plan.tsv` relativo ao cwd (mesmo ajuste da B).
- `godot-gdscript-specialist` e `engine-reference/godot` não se aplicam: não há GDScript, cena nem configuração Godot.
- Esta revisão não substitui a auditoria do ChatGPT.

## 9. Reprodução

A partir de `tests/experiments/sim_eco_002_e/`, com as versões de `requirements.txt`:

```bash
./reproduzir.sh                       # testes, 3 braços (~7 min, 2 núcleos), SHA-256, verificador e análise
# Para a comparação A/B/E, passe os brutos da A (PR #88, partes remontadas) e da B (reexecução do PR #89):
./reproduzir.sh /tmp/eco_002_a.csv.gz /tmp/reducao_despesas.csv.gz
# Uma trajetória isolada:
python eco002e.py eco_002_e --runs 1 --years 100 --first-seed 530001 --output /tmp/e.csv.gz
```

- Só o bruto da estratégia é versionado, em partes de 32 MiB: `cd results/raw && cat eco_002_e.csv.gz.part-* > eco_002_e.csv.gz`.
- Os controles não são versionados para não duplicar dados. O `protocolo` é idêntico ao publicado no PR #88. O `controle_indexado` é reproduzível pelo `batch.sh`. Os SHA-256 estão em `SHA256SUMS`.
- Em Python 3.12, o `controle_indexado` deve reproduzir o SHA publicado no #89, e não o desta execução (§3).

## 10. Encerramento

- **Arquivos:** `tests/experiments/sim_eco_002_e/` (`eco002e.py`, `test_eco002e.py`, `verify.py`, `analyze_e.py`, `batch.sh`, `reproduzir.sh`, `plan.tsv`, `requirements.txt`, `.gitignore`, `RELATORIO.md` e `results/` com logs, 13 tabelas, 3 gráficos, brutos da E em partes e SHA256SUMS). Mais uma linha no Registro de uso de `docs/REFERENCIAS-EXTERNAS.md`. Branch `sim/eco-002-e-cch` (§11).
- **Distinções.** Isto é uma publicação experimental. Não é auditoria, integração, aceite nem validação física.
- **Próxima ação sugerida** (para decisão do criador ou da coordenação, não iniciada): as três estratégias convergem no mesmo desequilíbrio do Gold. Antes de escolher entre elas, convém decidir sobre um freio ao dominante sustentado no Gold e revisar a definição do perfil ineficiente no simulador comum.

## 11. Execução paralela no PR #91 (FEM-CCD)

Durante esta execução, às 04:43–04:53 UTC, o agente FEM-CCD publicou na branch atribuída `sim/eco-002-e` o PR #91, "SIM-ECO-002-E-R1: reprodução independente da estratégia E". Para não sobrescrever o trabalho de outro agente nem fazer force-push, esta entrega foi publicada em `sim/eco-002-e-cch`. O PR #91 não foi alterado.

As duas execuções usam o mesmo simulador, as mesmas sementes e a mesma técnica de parametrização do patrocínio, mas há uma diferença de parâmetro:

| | Esta entrega (FEM-CCH) | PR #91 (FEM-CCD) |
| --- | --- | --- |
| Combustível | **Linear 1,5 / 2,375 / 3,25 / 4,125 / 5%**, como pede a tarefa e como no protocolo da 002-A | Mantido em 1,5 / 2,25 / 3 / 4 / 5% |
| Controle | `protocolo` (controle da 002-A, combustível linear) | `controle_indexado` (controle da 002-B e 002-C) |
| Bronze, Δ GPs ano 30 / ano 100 | +8,46 / +9,14 | +8,5 / +8,7 |
| Gini do patrimônio, ano 100 | 0,641 → 0,545 | 0,642 → 0,542 |
| Gold, janela 76–100, maior fatia de títulos (mediana) | 0,56 → 0,96 | 0,52 → 0,92 |

As conclusões qualitativas coincidem: ganho forte no Bronze, desconcentração da riqueza e dinastia no Gold dominada pelo perfil ineficiente. A escolha entre as duas publicações, ou a consolidação delas, cabe ao criador ou à coordenação.
