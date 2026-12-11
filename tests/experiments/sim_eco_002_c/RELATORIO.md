# SIM-ECO-002-C — Equilíbrio misto

**Fórmula Empire · FEM-CCD (Claude Code) · 11 de dezembro de 2026 · experimento econômico, sem efeito normativo**

- **Branch:** `sim/eco-002-c`, criada a partir de `1a751dfc0a14b995749fcebf92afc487c6447eac` (PR #87, SIM-ECO-001), como as branches A e B.
- **Simulador comum:** [`../sim_eco_001/simulate.py`](../sim_eco_001/simulate.py), importado sem alteração. SHA-256 `0b17b9d9…6ddd5`, conferido em teste.
- **Controle:** o controle indexado da estratégia B, regenerado e conferido byte a byte.
- **Braço tratado:** só quatro tabelas mudam no processo.

As alterações são experimentais e **não representam decisões normativas aprovadas**.

## Resumo

Foram executados **256 mundos-braço** pareados: 128 sementes (530001–530128) × 2 braços. Cada mundo tem **100 temporadas**, 42 equipes (16/14/12) e 24 GPs por categoria. São **1.075.200 equipes-temporada** novas, comparadas também com as 537.600 da SIM-ECO-001 principal publicada. Políticas administrativas, portes, condições iniciais e fluxos aleatórios são os mesmos nos três braços.

| Braço | Configuração |
| --- | --- |
| SIM-ECO-001 principal | Referência publicada no PR #87. TV e prêmios nominais. |
| Controle indexado | O mesmo da 002-B, com o protocolo comum SIM-ECO-002: TV, prêmios de corrida e de construtores indexados a 3% ao ano; investidores a 60% do catálogo e redutor por caixa livre; preços da SIM-ECO-001. |
| 002-C equilíbrio misto | Controle indexado, mais: **investidores a 70%** (Bronze 7 / 10,5 / 14 / 17,5 / 21 mi, Silver ×3, Gold ×8); **marketing 7,5 / 11,875 / 16,25 / 20,625 / 25%** do teto; **combustível linear 1,5 / 2,375 / 3,25 / 4,125 / 5%**; **logística original** (4,5–8,5%). |

**Integridade do controle reaproveitado.** O arquivo bruto do controle da 002-B não está versionado. Por isso o controle foi regenerado com o mesmo código, e as conferências foram:

- o SHA-256 do arquivo regenerado é **idêntico** ao publicado em `sim/eco-002-b` (`63cac89d…1c0f`);
- o recorte dos anos-horizonte é idêntico ao `horizontes_brutos/controle_indexado.csv.gz` da 002-B, inclusive em bytes;
- as 16 trajetórias publicadas de `receita_indexada` da SIM-ECO-001 se reproduzem registro a registro.

Ver [validacao.log](results/validacao.log).

O efeito isolado da estratégia é **002-C − controle indexado**, pareado por semente. Os valores reais estão em US$ milhões da estreia.

**Resposta.** Neste modelo, o equilíbrio misto **melhora a solvência e a participação em todas as categorias e reduz a desigualdade de patrimônio**. Ao mesmo tempo, **concentra fortemente os títulos do Gold na segunda metade do século**, com o mesmo padrão de dinastia da estratégia A, e **devolve grande parte do aporte extra como multa de investidor**.

- **Participação no Bronze.**
  - No ano 30, +5,67 GPs disputados por equipe (IC95% 5,28 a 6,05), de 10,87 para 16,53 de 24.
  - No ano 100, +7,59 GPs (7,18 a 7,98), de 13,94 para 21,54.
  - A mediana do Bronze passa de 9 para 22 GPs no ano 30 e de 14 para 24 no ano 100.
- **Atraso acima de 90 dias no Bronze.** Cai 18,8 pp no ano 30 (40,5% → 21,7%) e 30,7 pp no ano 100 (34,2% → 3,5%).
- **Obrigações vencidas** (indicador da 002-A).
  - Entre as pequenas: 7,1% → 0% no ano 30 e 14,3% → 7,1% no ano 100 (medianas por mundo). O Δ médio é de −12,4 pp no ano 100 (IC −14,2 a −10,7).
  - Calendário completo das pequenas: 64% → 86% no ano 100.
- **Abertura do ano 1.** É onde a 002-C mais difere de A e B.
  - O aporte do ano 1 sobe 7/6 em todas as equipes: +6,23 mi por equipe e +13,67 mi no Gold.
  - As pequenas que passam de 90 dias de atraso no ano 1 caem de 78,6% para 42,9%.
  - O encerramento do jogador marcado no ano 1 cai de 75,8% para 46,1%.
- **Riqueza.**
  - O Gini do patrimônio do mundo cai de 0,642 para 0,571 no ano 100 (Δ −0,072, IC −0,078 a −0,066).
  - A fatia das 4 mais ricas cai 4,3 pp, e o patrimônio mediano sobe +16,8 mi.
  - A mais rica sobe +23,1 mi (IC 7,4 a 41,0).
- **⚠ Títulos no Gold.** É o principal desequilíbrio novo.
  - Na janela 76–100, a maior campeã do grid Gold leva **96%** dos títulos (mediana), contra 52% no controle, com **2** campeões distintos contra 4.
  - Nos anos 51–100, Δ da maior fatia = +0,338 (IC 0,304 a 0,371), e o HHI passa de 0,238 para 0,540.
  - Em **87%** dos mundos, a dominante da janela 76–100 tem perfil **ineficiente** (58% no controle). O patrimônio mediano dela no ano 100 é de 449 mi (361 no controle).
- **Multas de investidor.**
  - No ano 100, o aporte médio sobe +8,14 mi por equipe e a multa sobe +4,10 mi: **cerca de metade do aporte extra volta como multa**.
  - No Gold, aporte +18,3 mi e multa +9,7 mi.
  - No ano 30, a multa sobe +2,35 mi para +3,55 mi de aporte, cerca de 66%.
- **Engenharia.** O ganho é modesto: +1,51 mi por equipe no ano 30 e +1,90 no ano 100. A engenharia do Bronze sobe +0,30 e +0,91 mi; a mediana deixa de ser zero só em parte dos mundos.

O experimento **não valida o equilíbrio econômico**. Os desequilíbrios da base melhoram, em especial a solvência das pequenas e o colapso do Bronze. Mas a estratégia reproduz a dinastia no Gold observada na 002-A e aumenta as multas de investidor. São dois problemas que pedem um mecanismo próprio, e não ajuste de preços.

![Séries por categoria](results/charts/series_por_categoria.png)

## 1. Efeito isolado por categoria (002-C − controle indexado)

Média das 128 diferenças por semente, com IC95% por reamostragem de mundos. As tabelas completas, com todos os horizontes, segmentos, P05/P50/P95, mínimos e máximos e a semente de cada extremo, estão em [TABELAS.md §B](TABELAS.md) e em [diferencas_pareadas.csv](results/tables/diferencas_pareadas.csv).

| Categoria | Ano | Δ GPs disputados | Δ atraso >90 d (pp) | Δ caixa real | Δ engenharia | Δ recorrentes | Δ uso do teto (pp) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bronze | 5 | +2,15 [1,99; 2,29] | −12,30 | +1,41 [1,34; 1,48] | +0,24 | −0,49 | +4,37 |
| Bronze | 30 | +5,67 [5,28; 6,05] | −18,80 | +4,70 [4,27; 5,14] | +0,30 [0,24; 0,36] | −0,65 | +9,91 |
| Bronze | 100 | +7,59 [7,18; 7,98] | −30,66 | +5,75 [5,34; 6,17] | +0,91 [0,85; 0,97] | −0,55 | +11,69 |
| Silver | 5 | +3,06 [2,82; 3,27] | −16,07 | +8,47 [7,85; 9,08] | +1,32 | −0,89 | +5,55 |
| Silver | 30 | +0,60 [0,39; 0,80] | −1,62 | +15,90 [13,85; 17,93] | +2,65 [2,42; 2,91] | +0,76 | +2,14 |
| Silver | 100 | +1,21 [0,97; 1,46] | −4,02 | +19,26 [17,33; 21,01] | +1,74 [1,43; 2,06] | −0,38 | +3,10 |
| Gold | 5 | +1,42 [1,26; 1,59] | −3,84 | +41,83 [40,31; 43,32] | +2,56 | −3,95 | +2,93 |
| Gold | 30 | +0,08 [0,00; 0,16] | −0,20 | +43,63 [39,65; 47,89] | +1,79 [1,23; 2,32] | −4,38 | +1,75 |
| Gold | 100 | +0,14 [0,04; 0,26] | −0,20 | +4,50 [−0,24; 8,92] | +3,42 [2,90; 3,94] | +0,38 | +3,80 |
| Todas | 30 | +2,38 [2,22; 2,53] | −7,76 | +19,56 [18,42; 20,76] | +1,51 [1,35; 1,66] | −1,24 | +4,99 |
| Todas | 100 | +3,34 [3,17; 3,51] | −13,08 | +9,89 [8,53; 11,20] | +1,90 [1,74; 2,06] | −0,22 | +6,58 |

- **Despesas recorrentes quase não mudam.** O marketing cai, mas logística e combustível sobem, por dois motivos:
  - o combustível linear encarece os níveis 2 a 4 (2,25 → 2,375, 3 → 3,25 e 4 → 4,125%);
  - mais carros largam, então mais GPs são cobrados.
  - O efeito da 002-C vem sobretudo do aporte de investidor. A 002-B, ao contrário, cortava as recorrentes: −7,17 mi no ano 30.
- **Dispersão.**
  - Participação no Bronze, ano 30: positiva em 99% das sementes (P05 +2,02, P95 +9,38).
  - Caixa do Gold no ano 100: positivo em apenas 56% das sementes (P05 −40,18, P95 +43,61). O ganho de caixa do Gold some no longo prazo: é consumido por multas e pelo redutor.
- **Uso do teto.** Sobe em todas as categorias: mais corridas, peças, pneus e engenharia.

![Diferenças pareadas](results/charts/efeito_pareado.png)

### Distribuição nos horizontes

P50 [P05; P95] entre equipes-temporada. As séries completas estão em [TABELAS.md §A](TABELAS.md) e [horizontes.csv](results/tables/horizontes.csv).

| Categoria | Ano | Caixa real: SIM-ECO-001 / controle / 002-C | GPs disputados P50: SIM-ECO-001 / controle / 002-C |
| --- | --- | --- | --- |
| Bronze | 30 | 0,00 [0; 3,72] / 0,92 [0; 28,08] / 6,75 [0; 30,13] | 3 / 9 / 22 |
| Bronze | 100 | 0,00 [0; 0] / 3,33 [0; 25,53] / 11,52 [0; 31,02] | 0 / 14 / 24 |
| Silver | 30 | 18,86 [0; 60,08] / 50,00 [0; 109,87] / 66,54 [0,85; 142,63] | 24 / 24 / 24 |
| Silver | 100 | 0,00 [0; 27,87] / 34,09 [0; 112,69] / 62,38 [0,97; 125,63] | 8 / 24 / 24 |
| Gold | 30 | 123,97 [0; 266,98] / 193,96 [6,87; 388,15] / 245,80 [22,97; 419,28] | 24 / 24 / 24 |
| Gold | 100 | 78,75 [0; 243,89] / 209,40 [0; 422,66] / 208,31 [0,97; 427,63] | 24 / 24 / 24 |

## 2. Receitas, despesas e investidores

Média real por equipe no ano 30, controle → 002-C. O detalhamento item a item para os anos 10, 30 e 100 está em [TABELAS.md §G](TABELAS.md) e [fluxos.csv](results/tables/fluxos.csv).

| Item (ano 30) | Bronze | Silver | Gold |
| --- | --- | --- | --- |
| Aporte de investidor (receita) | 5,90 → 7,30 | 22,43 → 27,28 | 73,89 → 78,80 |
| Multa de investidor (despesa) | 0,27 → 0,42 | 2,21 → 4,56 | 16,96 → 22,24 |
| Marketing (fora do teto) | 3,54 → 2,85 | 11,89 → 11,77 | 50,14 → 44,28 |
| Logística | 1,32 → 1,34 | 4,18 → 4,66 | 14,21 → 14,82 |
| Combustível | 0,51 → 0,53 | 1,57 → 1,98 | 6,86 → 7,74 |
| Desenvolvimento + testes | 0,04 → 0,06 | 0,29 → 0,47 | 4,61 → 5,38 |
| Fabricação + materiais | 0,69 → 0,97 | 5,53 → 8,00 | 27,66 → 28,69 |
| Peças externas + emergências | 2,55 → 3,92 | 12,67 → 9,58 | 9,80 → 8,97 |
| Pneus | 0,38 → 0,58 | 2,41 → 2,47 | 6,70 → 6,73 |
| Patrocínio por GP (receita) | 1,79 → 2,35 | 8,83 → 8,89 | 26,64 → 26,75 |

![Investidores e obrigações](results/charts/investidores_obrigacoes.png)

- **Investidores.**
  - No Gold, o aporte sobe só +4,9 mi no ano 30, contra +13,67 mi no ano 1: o redutor por caixa livre corta boa parte do aumento.
  - A multa sobe +5,3 mi no mesmo ano. A meta é posicional: com mais equipes fortes disputando as mesmas posições, o número de equipes que falham não cai, e a multa cresce com o valor do contrato.
  - No ano 100, o aporte Gold sobe +18,3 mi, e a multa +9,7 mi.
- **Bronze.** O dinheiro vai sobretudo para **operar** (peças externas, emergências e pneus: +1,57 mi), e menos para a engenharia (+0,30 mi). O resultado é o mesmo da 002-B: largar, não evoluir tecnicamente.

## 3. Insolvência, inadimplência, crédito e promoções

| Categoria | Ano | Insolvência iniciada no ano: SIM-ECO-001 / controle / 002-C | Atraso >90 dias no ano |
| --- | --- | --- | --- |
| Bronze | 1 | 95,8 / 95,8 / 86,7% | 70,2 / 70,2 / 56,0% |
| Silver | 1 | 96,5 / 96,5 / 82,2% | 66,7 / 66,7 / 31,0% |
| Gold | 1 | 86,0 / 86,0 / 56,9% | 23,8 / 23,8 / 0,5% |
| Bronze | 10 | 62,9 / 57,3 / 49,9% | 44,6 / 39,7 / 31,8% |
| Bronze | 30 | 66,4 / 54,7 / 38,8% | 57,3 / 40,5 / 21,7% |
| Bronze | 100 | 63,5 / 46,9 / 16,5% | 61,2 / 34,2 / 3,5% |
| Silver | 30 | 32,8 / 11,6 / 7,5% | 17,9 / 3,1 / 1,5% |
| Gold | 30 | 8,5 / 5,0 / 2,6% | 1,8 / 0,5 / 0,3% |

- **Ano 1.** Diferente da 002-B, a 002-C muda o ano 1, porque o aporte inicial é maior. No Gold, o atraso acima de 90 dias quase some (23,8% → 0,5%).
- **Crédito e dívida.** A dívida real varia pouco: +0,23 mi no Gold no ano 30 e +0,82 mi no ano 100. Ver [TABELAS.md §B](TABELAS.md).
- **Promoções.** Somadas nos sete anos-horizonte e nos 128 mundos:
  - a partir do Bronze, 478 na 002-C, contra 351 no controle e 190 na SIM-ECO-001;
  - a partir do Silver, 515 / 491 / 407.

  Detalhe em [TABELAS.md §F](TABELAS.md).

## 4. Concentração, sobrevivência e dominância

![Títulos por janela](results/charts/titulos_janelas.png)

### Concentração de riqueza

O Gini do caixa real por grid cai no Bronze: −0,173 no ano 30 e −0,195 no ano 100. No Silver, o efeito é nulo no ano 30 e de −0,087 no ano 100. No Gold, há queda no ano 30 (−0,051) e efeito nulo no ano 100 (−0,007, IC −0,022 a 0,009).

### Concentração de títulos (indicadores de A e B)

| Janela, Gold | SIM-ECO-001 | Controle | 002-C |
| --- | --- | --- | --- |
| 51–75: campeões distintos / maior fatia (P50) | 4 / 0,52 | 4 / 0,48 | 3 / 0,68 |
| 76–100: campeões distintos / maior fatia (P50) | 3 / 0,60 | 4 / 0,52 | **2 / 0,96** |
| 76–100: dominante ineficiente / agressiva | 7,8% / 51,6% | 57,8% / 35,9% | **86,7%** / 13,3% |
| 76–100: patrimônio da dominante no ano 100 (P50) | 229,9 | 361,0 | 449,1 |
| 1–100: campeões distintos / maior fatia | 11 / 0,27 | 13 / 0,23 | 10 / 0,35 |

- **Dominantes.** Nos anos 51–100, 85 equipes do Gold somaram dez títulos ou mais e estavam no Gold nos anos 50 e 100, contra 61 no controle. Elas já chegam ao ano 50 com caixa alto (339,6 mi P50) e terminam com 347,9 mi, uma variação mediana de +19,6 mi. Há persistência em patamar alto, não crescimento indefinido. Ver [TABELAS.md §D](TABELAS.md).
- **Bronze e Silver.** No Bronze, a concentração de títulos diminui: +2,9 campeões distintos e maior fatia −0,131 nos anos 51–100. No Silver, a variação é pequena.
- **Perfil ineficiente.** No ano 100, 896 das 1.536 equipes Gold de todos os mundos são ineficientes (460 no controle), com patrimônio mediano de 260 mi. As conservadoras praticamente saem do Gold (84 → 26).

### Sobrevivência das 768 pequenas que começam no Bronze

| Indicador | Ano | SIM-ECO-001 | Controle | 002-C |
| --- | --- | --- | --- | --- |
| Nunca passou de 90 dias de atraso | 1 | 12,9% | 12,9% | 29,9% |
| Nunca passou de 90 dias de atraso | 10 | 7,8% | 8,3% | 20,4% |
| Nunca passou de 90 dias de atraso | 100 | 2,2% | 6,5% | 5,7% |
| Calendário completo no horizonte | 100 | 24,3% | 71,1% | 83,7% |
| Chegou ao Silver | 100 | 56,2% | 95,2% | 85,9% |

- **⚠ Jogador marcado.** O marcador acumulado de encerramento (atraso acima de 90 dias em Bronze) melhora muito no início e piora no fim:
  - 46,1% no ano 1 e 57,8% no ano 10, contra 75,8% e 81,2% no controle;
  - **92,2% no ano 100, contra 83,6%**.
  - A coorte marcada chega menos ao Silver (60,9% contra 93,8%) e fica mais tempo exposta no Bronze. O risco é adiado, não eliminado. Ver [TABELAS.md §E](TABELAS.md).

## 5. Porte e perfil administrativo

Efeito isolado (002-C − controle), média das diferenças por semente. A tabela completa com IC está em [TABELAS.md §B](TABELAS.md).

| Perfil | Ano | Δ caixa real | Δ engenharia | Δ GPs | Δ atraso >90 d (pp) |
| --- | --- | --- | --- | --- | --- |
| Conservadora | 30 | −3,60 | 0,00 | −0,27 | +0,78 |
| Equilibrada | 30 | +13,65 | −1,78 | +1,78 | −8,27 |
| Agressiva | 30 | +35,42 | +2,45 | +2,39 | −10,50 |
| Ineficiente | 30 | +42,44 | +6,96 | +6,71 | −15,71 |
| Equilibrada | 100 | −43,42 | −5,53 | +2,38 | −13,61 |
| Ineficiente | 100 | +90,38 | +13,91 | +8,38 | −23,78 |

- **Ineficiente.** É a maior beneficiária, como nas estratégias A e B. É o perfil que mais sofria com atraso, e o aporte maior o mantém solvente o bastante para operar nos níveis mais caros.
- **Equilibrada.** Perde caixa e engenharia no longo prazo (−43,4 mi no ano 100) por efeito competitivo indireto: as posições e as metas de investidor são relativas.
- **Conservadora.** Não investe em engenharia em nenhum braço. É uma propriedade da política herdada do LAB-004.

## 6. Comparação com a SIM-ECO-001 e com as estratégias A e B

### Separação dos efeitos (ano 30, média por equipe)

| Indicador | 002-C − SIM-ECO-001 | indexação (controle − SIM-ECO-001) | estratégia (002-C − controle) |
| --- | --- | --- | --- |
| GPs Bronze | +11,81 | +6,14 | +5,67 |
| Caixa real Gold | +110,24 | +66,61 | +43,63 |
| Atraso >90 d Bronze (pp) | −35,60 | −16,80 | −18,80 |
| Obrigações vencidas, mundo (pp) | −25,00 | −16,28 | −8,72 |

Os efeitos se somam de forma aproximadamente aditiva, numa leitura descritiva, sem teste formal de interação. A indexação isolada (controle − SIM-ECO-001) é a mesma publicada pela 002-B, porque o controle é o mesmo.

### Leitura lado a lado com A e B

Os números de A e B são os publicados nos PRs #88 e #89. Neles, a 002-A usa um controle com combustível linear, enquanto B e C usam o mesmo controle. A comparação com A é, portanto, indicativa.

| Indicador | 002-A (investidores 80%) | 002-B (corte de recorrentes) | 002-C (misto) |
| --- | --- | --- | --- |
| Δ GPs Bronze, ano 30 | — (indicador não publicado) | +6,48 | +5,67 |
| Atraso >90 d Bronze, ano 100 | — | 34,2% → 1,4% | 34,2% → 3,5% |
| Obrigações vencidas das pequenas, ano 100 (P50) | 14,3% → 0% | — | 14,3% → 7,1% |
| Maior fatia de títulos Gold, 51–100 (P50) | — | 0,36 → 0,74 | 0,36 → 0,70 |
| Maior fatia de títulos Gold, 76–100 (P50) | 0,56 → 0,92 | — | 0,52 → 0,96 |
| Dominante Gold ineficiente, 76–100 | 84% | — | 87% |
| Multa de investidor | dobra (6,5 → 12,6 mi por equipe) | +2,19 mi no Silver, ano 30 | +4,10 mi por equipe e +9,7 mi no Gold, ano 100 |

As três estratégias convergem em melhorar a solvência e a participação e em concentrar títulos no Gold. A 002-C é a única que muda a abertura do ano 1, pelo aporte inicial maior. Seu efeito sobre as recorrentes é pequeno.

## 7. Limitações metodológicas e desequilíbrios econômicos

### 7.1 Limitações metodológicas (do experimento, não da economia)

1. **Políticas fixas.** Os níveis de fornecedor e de marketing escolhidos por política são os da SIM-ECO-001, como exige o protocolo. Os efeitos de qualidade de cada nível ficam inalterados: marketing mais barato e combustível linear são mudanças de preço puras.
2. **Como os 70% entram.** O simulador comum só conhece o corte fixo de 40% (`cut`). Para 70%, o braço tratado desliga o corte e reduz a tabela-base, como fez a 002-A. É equivalente no capital ofertado. O teste confirma 7/6 do controle no ano 1 com o mesmo redutor.
3. **Redutor e escada de multa.** O redutor por caixa livre e a escada intermediária de multa (5–65%) interagem com o aporte maior. A escada é proposta não aprovada em DECISOES-VIGENTES (#78), usada como hipótese desde a SIM-ECO-001. Ver §8.
4. **Esporte estatístico.** Herdam-se todas as limitações da [METODOLOGIA da SIM-ECO-001](../sim_eco_001/METODOLOGIA.md): sem voltas, folhas agregadas, insolvência agregada e largada sem ativos.
5. **Indexação de 100% apenas.** Não foram testadas outras bandas.
6. **Comparação com a 002-A.** É indicativa, porque o controle da 002-A difere (combustível linear) e os indicadores de A foram recalculados aqui só para B/C, não sobre os dados de A.
7. **Dados brutos completos fora do repositório.** São dois arquivos de ≈125 MiB. O repositório guarda os anos-horizonte, as métricas por semente e os SHA-256 em [SHA256SUMS](results/SHA256SUMS). A reprodução do lote leva 195 s em 4 vCPUs.

### 7.2 Desequilíbrios econômicos observados (no modelo)

1. **Dinastia no Gold.** Na janela 76–100, a maior campeã leva 96% dos títulos na mediana, com 2 campeões distintos, e em 87% dos mundos ela tem perfil ineficiente. O aporte maior mantém vivo o perfil que gasta mais, e esse gasto vira desempenho.
2. **Multas recapturam o aporte.** Cerca de metade do aporte extra volta como multa no ano 100 (dois terços no ano 30). O aumento de capital é em parte ilusório, porque a meta posicional não muda.
3. **Ganho do Gold transitório.** O caixa do Gold sobe +43,6 mi no ano 30, mas só +4,5 mi no ano 100 (IC inclui zero), com 44% das sementes negativas.
4. **Engenharia do Bronze continua baixa.** +0,30 mi no ano 30.
5. **Jogador marcado no longo prazo.** O encerramento acumulado melhora até o ano 10, mas termina pior no ano 100 (92,2% contra 83,6%): a coorte fica mais tempo no Bronze.
6. **Perfil equilibrado prejudicado.** −43,4 mi de caixa no ano 100, por efeito competitivo.

## 8. Decisões posteriores à SIM-ECO-001 ainda não incorporadas ao simulador comum

| Item | Situação no simulador comum | Tratamento nesta tarefa |
| --- | --- | --- |
| Indexação integral de TV e prêmios a 3% (protocolo SIM-ECO-002) | Existe como `indexed_public`, desligada no principal | Ligada nos dois braços, por configuração |
| Investidores a 70%, marketing e combustível da 002-C | Não fazem parte do simulador comum | Injetados só no processo do braço tratado |
| Escada intermediária de multa do investidor (5–65%) | Hipótese da SIM-ECO-001; proposta não aprovada em DECISOES-VIGENTES (#78) | Não alterada; limitação registrada (§7.1, item 3) |
| Estratégias A e B | Pastas próprias nas branches `sim/eco-002-a` e `sim/eco-002-b` | Não alteradas; só os números publicados foram citados |

## 9. Testes e verificações

| Verificação | Resultado | Evidência |
| --- | --- | --- |
| 14 testes dirigidos da SIM-ECO-001, inalterados | 14/14 OK | [testes.log](results/testes.log) §1 |
| 26 testes da 002-C (detalhados abaixo) | 26/26 OK | [testes.log](results/testes.log) §2 |
| SHA-256 do controle regenerado = controle publicado da 002-B | idêntico | [validacao.log](results/validacao.log) |
| Recorte dos anos-horizonte do controle = recorte publicado da 002-B | 37.632 registros idênticos | [validacao.log](results/validacao.log) |
| Verificador independente da SIM-ECO-001 (`verify_results.py`, inalterado) nos dois braços | 6.400 verificações por bloco, 1.075.200 registros OK | [validacao.log](results/validacao.log) |
| Controle × `receita_indexada` publicada (530001–530016, 100 anos) | 67.200 registros idênticos | [validacao.log](results/validacao.log) |
| Cobrança anual, condições iniciais e aporte de 7/6 no ano 1 em todos os registros | OK | [validacao.log](results/validacao.log) |
| Determinismo: reexecução integral do braço 002-C | SHA-256 idêntico (`b9d884b4…1421`) | [replay.log](results/replay.log) |
| Regressão da base, `tools/run_tests.sh` com Godot 4.7.2 (SHA-256 conferido) | **424 testes: 417 aprovados, 7 falhos**; 8.551 asserções | [regressao.log](results/regressao.log) |

Os 26 testes da 002-C cobrem:

- tabelas atribuídas e lineares; base de investidores a 70% (Bronze 7–21, Silver ×3, Gold ×8);
- tabelas de referência intactas;
- só BASE, MARK e FUEL mudam e só `cut` difere na configuração; simulador comum fixado por SHA-256;
- cobrança anual = nível × teto em 24 GPs; aporte do ano 1 = 7/6 do controle;
- marketing fora do teto, logística e combustível dentro;
- conservação de caixa e dívida; TV indexada;
- mesmas condições iniciais do controle; controle reproduz os dados publicados;
- replay e independência de lote; jogador = IA;
- os 14 testes comuns reexecutados sob o tratamento.

**As 7 falhas da regressão são as mesmas da CI do PR #87 e das branches A e B.** Todas vêm do verificador de dependências DEV-002: `tests/experiments/sim_eco_001/export_labs.gd` referencia `economic_balance/*.gd` e `team_ai/*.gd`, que não existem na base. Nenhuma falha menciona `sim_eco_002_c`, e este pacote não contém `.gd`. As falhas não foram ocultadas, nenhum verificador foi desabilitado e o código de produção não foi alterado. Os arquivos de importação que o Godot gerou durante a regressão foram apagados e não estão no commit.

### Revisão complementar (CLAUDE.md, REF-001)

O `code-review` do Claude Code Game Studios 1.3.0 foi lido como texto, sem executar hooks nem scripts do pacote, e aplicado ao Python do experimento. `godot-gdscript-specialist` e `engine-reference/godot` não se aplicam: não há GDScript, cena nem configuração Godot.

- **Itens verificados:**
  - o simulador comum fica fixado por SHA-256;
  - o estado global trocado (`use_tables`) é sempre restaurado em `try/finally` nos testes;
  - a integridade do controle reaproveitado é condição para a análise (`verify_c.py`);
  - não há `eval`, `exec`, `shell=True` nem `except` silencioso.
- **Observação não aplicada:** `analyze_c.run` (130 linhas), `analyze_c.plot` (93) e `write_tables_c.main` (188) excedem o limite de 40 linhas da revisão. São herdadas da 002-B para manter os mesmos indicadores e formatos. A refatoração fica fora do escopo e registrada no Registro de uso.
- **Verificação ADR:** não há ADRs referenciados; essa parte da revisão não se aplica.

## 10. Entrega

- **Pacote:** [`tests/experiments/sim_eco_002_c/`](.)
  - Código: [`simulate_c.py`](simulate_c.py), [`test_eco002c.py`](test_eco002c.py), [`verify_c.py`](verify_c.py), [`horizontes_brutos.py`](horizontes_brutos.py), [`analyze_c.py`](analyze_c.py), [`write_tables_c.py`](write_tables_c.py), [`batch.sh`](batch.sh), [`reproduzir.sh`](reproduzir.sh).
  - [Metodologia e reprodução](METODOLOGIA.md) · [Tabelas completas](TABELAS.md)
- **CSVs:**
  - indicadores de B: [horizontes](results/tables/horizontes.csv), [diferenças pareadas](results/tables/diferencas_pareadas.csv), [concentração pareada](results/tables/concentracao_pareada.csv), [fluxos](results/tables/fluxos.csv), [concentração de riqueza](results/tables/concentracao_riqueza.csv), [títulos](results/tables/concentracao_titulos.csv), [dominantes](results/tables/dominantes.csv), [sobrevivência](results/tables/sobrevivencia.csv), [promoções](results/tables/promocoes.csv), [engenharia acumulada](results/tables/engenharia_acumulada.csv), [extremos](results/tables/extremos.csv), [séries anuais](results/tables/series.csv), [amostra](results/tables/amostra.csv);
  - indicadores de A: [por mundo](results/tables/indicadores_a.csv), [pareados](results/tables/indicadores_a_pareados.csv), [janelas de títulos](results/tables/titulos_janelas.csv);
  - [métricas por semente](results/tables/mundos_por_semente.csv.gz) e [anos-horizonte brutos](results/horizontes_brutos/).
- **Gráficos:** [séries](results/charts/series_por_categoria.png), [efeito pareado](results/charts/efeito_pareado.png), [despesas no ano 30](results/charts/despesas_ano30.png), [concentração](results/charts/concentracao.png), [títulos por janela](results/charts/titulos_janelas.png), [investidores e obrigações](results/charts/investidores_obrigacoes.png).

Fora desta pasta, a única alteração é uma linha no Registro de uso de `docs/REFERENCIAS-EXTERNAS.md`, exigida pela instrução 5 do CLAUDE.md. Não foram alterados o código de produção, a `main`, o simulador comum, as pastas de A e B nem outros parâmetros. Não houve merge, APK nem nova funcionalidade.
