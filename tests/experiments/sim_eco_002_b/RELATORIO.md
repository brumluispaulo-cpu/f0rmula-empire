# SIM-ECO-002-B — Redução de despesas recorrentes

**Fórmula Empire · FEM-CCD (Claude Code) · 11 de dezembro de 2026 · experimento econômico, sem efeito normativo**

Branch `sim/eco-002-b`, criada a partir de `1a751dfc0a14b995749fcebf92afc487c6447eac` (PR #87, SIM-ECO-001). O simulador comum [`../sim_eco_001/simulate.py`](../sim_eco_001/simulate.py) foi importado sem alteração (SHA-256 `0b17b9d9…6ddd5`, conferido em teste). Só três tabelas de preço mudam no braço tratado. As alterações aqui são experimentais e **não representam decisões normativas aprovadas**.

## Resumo

Foram executados **256 mundos-braço** pareados (128 sementes × 2 braços, 530001–530128), com **100 temporadas**, 42 equipes por mundo (16/14/12) e 24 GPs por categoria. São **1.075.200 equipes-temporada** novas, comparadas também com as 537.600 da SIM-ECO-001 principal publicada.

| Braço | Configuração |
| --- | --- |
| SIM-ECO-001 principal | Referência publicada no PR #87. TV e prêmios nominais. |
| Controle indexado | Protocolo comum SIM-ECO-002: TV, prêmios de corrida e de construtores indexados a 3% ao ano. Corte de 40% e redutor dos investidores mantidos. Preços da SIM-ECO-001. Idêntico ao cenário `receita_indexada` da SIM-ECO-001, agora com 128 mundos. |
| 002-B redução de despesas | Controle indexado + marketing 5 / 8,75 / 12,5 / 16,25 / 20%, logística 3 / 4 / 5 / 6 / 7% e combustível 1 / 1,5 / 2 / 2,5 / 3% do teto anual, cobrados em 24 parcelas por GP. |

O efeito isolado da estratégia é **002-B − controle indexado**, pareado por semente. A diferença em relação à SIM-ECO-001 principal soma esse efeito ao da indexação e aparece em separado. Os valores reais estão em US$ milhões da estreia.

**Resposta à pergunta da tarefa.** Neste modelo, reduzir as despesas recorrentes **amplia fortemente a participação esportiva no Bronze**, mas **converte pouco da economia em engenharia**, exceto no Silver.

- **Participação.** No ano 30, uma equipe Bronze disputa em média +6,48 GPs (IC95% 6,12 a 6,85), passando de 10,87 para 17,35 de 24. No ano 100 o ganho é de +8,24 GPs (7,85 a 8,64), de 13,94 para 22,19. A mediana do Bronze passa de 9 para 24 GPs no ano 30.
- **Atrasos acima de 90 dias.** A taxa anual no Bronze cai 22,6 pp no ano 30 (40,5% → 17,9%) e 32,8 pp no ano 100 (34,2% → 1,4%).
- **Engenharia.** A conversão é pequena. No ano 30, a economia média em marketing, logística e combustível é de US$ 7,17 mi por equipe. A engenharia (desenvolvimento, testes, fabricação e materiais) sobe US$ 1,91 mi (1,76 a 2,05), cerca de 27% da economia. Por categoria: 12% no Bronze (+0,24 de −2,00), cerca de 107% no Silver (+3,41 de −3,18) e 13% no Gold (+2,38 de −18,72). A mediana da engenharia do Bronze continua **zero** nos dois braços e em todos os horizontes.
- **Destino do resto.** A maior parte da economia vira caixa. No Gold, +69,66 mi de caixa real no ano 30 (65,41 a 73,98). Parte é recapturada pelo redutor de investidores: o aporte Gold cai 13,16 mi no ano 30, e o percentual médio retido pelo redutor no Gold cai de 70,7% para 55,2%.
- **Concentração de títulos no Gold.** Este é o principal desequilíbrio novo. Entre os anos 51 e 100, a mediana de campeões distintos por grid Gold cai de 7 para 3. A maior fatia de títulos de uma só equipe sobe de 36% para 74% (Δ +0,360, IC95% 0,325 a 0,393), e o HHI de títulos sobe de 0,238 para 0,594. Já no Bronze, a concentração de títulos e de caixa diminui.

O experimento **não valida o equilíbrio econômico**. A estratégia corrige o colapso de participação do Bronze observado na SIM-ECO-001, mas aumenta o acúmulo e a dominância esportiva no topo, sem transformar a economia em capacidade técnica onde ela mais falta.

![Séries por categoria](results/charts/series_por_categoria.png)

## 1. Efeito isolado por categoria (002-B − controle indexado)

Média das 128 diferenças por semente, IC95% por reamostragem de mundos, e P05/P50/P95 das diferenças. As tabelas completas, com todos os horizontes, segmentos, mínimos e máximos e a semente de cada extremo, estão em [TABELAS.md §B](TABELAS.md) e em [diferencas_pareadas.csv](results/tables/diferencas_pareadas.csv).

| Categoria | Ano | Δ GPs disputados | Δ atraso >90 d (pp) | Δ caixa real | Δ engenharia | Δ recorrentes | Δ uso do teto (pp) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bronze | 5 | +2,50 [2,34; 2,66] | −12,70 | +1,41 | +0,24 | −1,71 | +3,00 |
| Bronze | 30 | +6,48 [6,12; 6,85] | −22,61 | +5,64 [5,18; 6,10] | +0,24 [0,18; 0,30] | −2,00 | +9,17 |
| Bronze | 100 | +8,24 [7,85; 8,64] | −32,81 | +7,12 [6,73; 7,53] | +0,87 [0,79; 0,95] | −1,92 | +10,34 |
| Silver | 5 | +3,67 [3,40; 3,94] | −19,31 | +8,38 | +1,64 | −4,87 | +4,26 |
| Silver | 30 | +0,67 [0,47; 0,87] | −2,18 | +20,09 [18,28; 22,01] | +3,41 [3,17; 3,65] | −3,18 | −0,14 |
| Silver | 100 | +1,53 [1,31; 1,77] | −4,52 | +23,95 [22,01; 25,86] | +2,36 [2,04; 2,67] | −4,75 | +1,15 |
| Gold | 5 | +1,78 [1,62; 1,95] | −5,92 | +46,05 | +2,95 | −17,03 | +0,71 |
| Gold | 30 | +0,15 [0,08; 0,22] | −0,39 | +69,66 [65,41; 73,98] | +2,38 [1,88; 2,88] | −18,72 | −0,80 |
| Gold | 100 | +0,11 [0,01; 0,21] | −0,20 | +33,16 [28,05; 38,06] | +3,47 [2,98; 3,98] | −15,19 | +0,54 |
| Todas | 30 | +2,73 [2,60; 2,87] | −9,45 | +28,75 [27,54; 30,06] | +1,91 [1,76; 2,05] | −7,17 | +3,22 |
| Todas | 100 | +3,68 [3,52; 3,85] | −14,06 | +20,17 [18,75; 21,54] | +2,11 [1,95; 2,27] | −6,66 | +4,48 |

- **Dispersão entre sementes.** A participação melhora em todos os mundos. No ano 30, a diferença de GPs no Bronze tem P05 = +3,51 e P95 = +10,02, e é positiva em 100% das sementes. No Gold ano 100, o caixa piora em 15% das sementes (P05 = −14,77).
- **Uso do teto.** Sobe no Bronze (+9,17 pp no ano 30) porque mais carros largam: pneus, peças, reparos e emergências aumentam. No Gold, o uso do teto fica estável ou cai, porque logística e combustível saem de dentro do teto e o espaço liberado não é reaplicado. Marketing está fora do teto.
- **Lucro real.** Fica perto de zero no Bronze e no Silver depois dos primeiros anos. O ganho é de estoque, não de margem recorrente: a economia é gasta em mais corridas ou retida em caixa. Ver [TABELAS.md §B](TABELAS.md).
- **Endividamento.** Varia pouco no Bronze (−0,06 mi no ano 30). No Gold e no Silver, a dívida e a frequência de crédito sobem moderadamente nos horizontes longos: Gold +0,53 mi de dívida real no ano 100, e crédito tomado +6,8 pp. Equipes mais ativas usam mais crédito para obras e engenharia.

![Diferenças pareadas](results/charts/efeito_pareado.png)

### Distribuição nos horizontes

P50 [P05; P95] entre equipes-temporada. As séries completas, com os anos 1, 5, 10, 20, 30, 50 e 100 e as três categorias, estão em [TABELAS.md §A](TABELAS.md) e em [horizontes.csv](results/tables/horizontes.csv).

| Categoria | Ano | Caixa real: SIM-ECO-001 / controle / 002-B | GPs disputados: SIM-ECO-001 / controle / 002-B |
| --- | --- | --- | --- |
| Bronze | 30 | 0,00 [0; 3,72] / 0,92 [0; 28,08] / 7,27 [0; 30,69] | 3 [0; 17] / 9 [0; 24] / 24 [0; 24] |
| Bronze | 100 | 0,00 [0; 0] / 3,33 [0; 25,53] / 12,99 [0,30; 32,47] | 0 [0; 6] / 14 [0; 24] / 24 [11; 24] |
| Silver | 30 | 18,86 [0; 60,08] / 50,00 [0; 109,87] / 69,09 [1,67; 160,96] | 24 [4; 24] / 24 [14; 24] / 24 [22; 24] |
| Silver | 100 | 0,00 [0; 27,87] / 34,09 [0; 112,69] / 67,48 [4,32; 130,42] | 8 [0; 24] / 24 [11,55; 24] / 24 [23,55; 24] |
| Gold | 30 | 123,97 [0; 266,98] / 193,96 [6,87; 388,15] / 270,41 [49,18; 462,92] | 24 / 24 / 24 |
| Gold | 100 | 78,75 [0; 243,89] / 209,40 [0; 422,66] / 225,92 [4,39; 559,21] | 24 [11; 24] / 24 / 24 |

O caixa nominal, o patrimônio, a engenharia, o uso do teto, a dívida e o capital técnico estão em [TABELAS.md §A](TABELAS.md). O ano 1 continua com insolvência alta nos três braços: no Bronze, 95,8% / 95,8% / 88,3% das equipes iniciam um episódio no ano. É a largada sem caixa nem estoque herdados da SIM-ECO-001, e a estratégia não a remove.

## 2. Receitas, despesas e patrimônio

Média real por equipe no ano 30, controle → 002-B. O detalhamento completo, item a item, para os anos 10, 30 e 100 está em [TABELAS.md §G](TABELAS.md) e em [fluxos.csv](results/tables/fluxos.csv).

| Item (ano 30) | Bronze | Silver | Gold |
| --- | --- | --- | --- |
| Marketing (fora do teto) | 3,54 → 2,07 | 11,89 → 9,51 | 50,14 → 35,71 |
| Logística | 1,32 → 0,96 | 4,18 → 3,66 | 14,21 → 11,99 |
| Combustível | 0,51 → 0,33 | 1,57 → 1,29 | 6,86 → 4,80 |
| Desenvolvimento + testes | 0,04 → 0,05 | 0,29 → 0,48 | 4,61 → 5,62 |
| Fabricação + materiais | 0,69 → 0,92 | 5,53 → 8,74 | 27,66 → 29,05 |
| Peças externas + emergências + reparos | 3,54 → 5,86 | 17,08 → 13,41 | 19,89 → 19,20 |
| Pneus | 0,38 → 0,61 | 2,41 → 2,48 | 6,70 → 6,75 |
| Aporte de investidor (receita) | 5,90 → 6,27 | 22,43 → 23,26 | 73,89 → 60,73 |
| Multa de investidor (despesa) | 0,27 → 0,40 | 2,21 → 4,40 | 16,96 → 17,39 |
| Patrocínio por GP (receita) | 1,79 → 2,37 | 8,83 → 8,82 | 26,64 → 27,01 |

- No Bronze, o dinheiro liberado vai sobretudo para **operar**: peças externas, reparos, emergências e pneus somam +2,55 mi, contra +0,24 mi em engenharia. O efeito é largar, não evoluir tecnicamente. O desenvolvimento propriamente dito continua quase nulo (0,05 mi).
- No Gold, a economia de 18,7 mi encontra o **redutor por caixa livre**: o aporte cai 13,16 mi. A engenharia sobe 2,38 mi e o caixa acumula 69,66 mi. O redutor já atua como amortecedor do acúmulo, mas absorve só parte da economia.
- **Multas de investidor.** Sobem no Silver (+2,19 mi no ano 30). Mais equipes competem pelas mesmas posições-meta, e a meta é posicional: o número de equipes que falha não diminui quando todas ficam mais fortes.

O patrimônio real médio sobe +31,46 mi no ano 30 (30,27 a 32,76) e +23,68 mi no ano 100, com os mesmos sinais por categoria. O patrimônio do Bronze no ano 100 passa de 9,77 para 21,06 na mediana.

## 3. Insolvência, inadimplência, crédito e promoções

| Categoria | Ano | Insolvência iniciada no ano: SIM-ECO-001 / controle / 002-B | Atraso >90 dias no ano |
| --- | --- | --- | --- |
| Bronze | 10 | 62,9 / 57,3 / 43,4% | 44,6 / 39,7 / 25,8% |
| Bronze | 30 | 66,4 / 54,7 / 36,8% | 57,3 / 40,5 / 17,9% |
| Bronze | 100 | 63,5 / 46,9 / 10,7% | 61,2 / 34,2 / 1,4% |
| Silver | 30 | 32,8 / 11,6 / 6,6% | 17,9 / 3,1 / 0,9% |
| Gold | 30 | 8,5 / 4,9 / 0,8% | 1,8 / 0,5 / 0,1% |

**Promoções.** Somando os 100 anos e os 128 mundos, há 7.415 subidas a partir do Bronze no braço B, contra 6.015 no controle e 1.644 na SIM-ECO-001. A partir do Silver são 8.271, contra 8.343 e 5.933. A coorte pequena que começou no Bronze chegou ao Silver em 82,9% dos casos até o ano 100, contra 95,2% no controle e 56,2% na SIM-ECO-001. A diferença entre B e controle aqui é negativa. As subidas a partir do Silver continuam limitadas a uma vaga por fronteira e por ano, e as equipes do Gold ficam mais fortes e caem menos, o que reduz a rotatividade. Detalhe por ano em [TABELAS.md §F](TABELAS.md).

## 4. Concentração, sobrevivência e dominância

![Concentração](results/charts/concentracao.png)

- **Riqueza.** O Gini do caixa real por grid cai no Bronze: −0,185 no ano 30 (0,714 → 0,525) e −0,219 no ano 100. No Silver, o efeito é nulo no ano 30 (+0,001, IC −0,015 a 0,017) e a queda é de −0,115 no ano 100. No Gold, o Gini cai −0,069 no ano 30 (IC −0,081 a −0,057), mas o efeito se anula no ano 100 (+0,006, IC −0,009 a 0,020), quando a fatia dos 20% mais ricos do grid Gold sobe +0,017 (IC 0,005 a 0,029). Ver [TABELAS.md §C](TABELAS.md).
- **Títulos.** Nos anos 51 a 100, o Gold passa de 7 para 3 campeões distintos na mediana (Δ −4,02, IC −4,40 a −3,63). A fatia da maior campeã sobe de 0,36 para 0,74, e o HHI de 0,238 para 0,594. No Bronze, há +2,06 campeões distintos e queda de HHI. No Silver, −3,19 campeões no mesmo período.
- **Equipes dominantes.** No braço B, 111 equipes do Gold somaram dez títulos ou mais entre os anos 51 e 100 e estavam no Gold nos dois marcos, contra 61 no controle e 143 na SIM-ECO-001. O caixa mediano dessas equipes no ano 100 é de US$ 383,1 mi (P50), contra 294,3 no controle e 164,5 na SIM-ECO-001. No braço B o caixa já parte alto no ano 50 (391,7) e a mudança mediana entre os anos 50 e 100 é de −5,33. Há persistência em patamar alto, não crescimento indefinido. Ver [TABELAS.md §D](TABELAS.md).
- **Sobrevivência das pequenas.** Considere as 768 equipes pequenas que começam no Bronze. As que nunca excederam 90 dias de atraso até o ano 10 são 30,9% no braço B, contra 8,3% no controle e 7,8% na SIM-ECO-001. Até o ano 100, são 18,6% / 6,5% / 2,2%. Com calendário completo no ano 100: 87,5% / 71,1% / 24,3%.
- **Jogador marcado.** O marcador de encerramento por atraso acima de 90 dias em Bronze, acumulado, atinge no ano 1 11,7% da coorte no braço B, contra 75,8% no controle e na SIM-ECO-001. No ano 10, são 36,7% / 81,2% / 81,2%; no ano 100, 68,8% / 83,6% / 84,4%. No braço B o marcador sobe de 41,4% no ano 50 para 68,8% no ano 100: o risco é adiado, não eliminado, para a coorte que permanece no Bronze.

## 5. Porte e perfil administrativo

Efeito isolado (B − controle), média e IC95%. A tabela completa, incluindo os cruzamentos categoria × porte e categoria × perfil, está em [TABELAS.md §B](TABELAS.md).

| Segmento | Ano | Δ caixa real | Δ engenharia | Δ GPs | Δ atraso >90 d (pp) |
| --- | --- | --- | --- | --- | --- |
| Conservadora | 30 | −7,54 [−10,26; −4,71] | 0,00 | −0,15 [−0,37; 0,07] | −0,33 |
| Equilibrada | 30 | +22,44 [17,96; 26,79] | −1,77 [−2,33; −1,20] | +1,82 | −9,77 |
| Agressiva | 30 | +56,73 [51,63; 61,77] | +2,62 [1,84; 3,37] | +2,57 | −12,59 |
| Ineficiente | 30 | +57,55 [52,69; 62,16] | +8,64 [7,68; 9,58] | +7,95 | −18,06 |
| Equilibrada | 100 | −36,22 [−43,14; −28,84] | −5,35 [−5,93; −4,72] | +2,75 | −14,65 |
| Ineficiente | 100 | +126,22 [118,35; 134,02] | +14,60 [13,68; 15,53] | +8,64 | −24,13 |
| Bronze/pequena | 30 | +11,06 | +0,04 [−0,12; 0,19] | +9,84 [8,88; 10,78] | — |
| Bronze/grande | 100 | +10,89 | +0,50 | +10,83 [10,07; 11,56] | — |

- A política **conservadora** não investe em engenharia em nenhum braço: o valor é 0,00 em todos os anos. É uma propriedade da política herdada do LAB-004, não da estratégia.
- A **equilibrada** perde caixa e engenharia no longo prazo quando as demais ficam mais fortes. É um efeito competitivo indireto: o modelo é de soma zero nas posições.
- A **ineficiente** é a maior beneficiária, porque tinha os níveis mais caros de marketing (5), logística (5) e combustível (5) e o maior risco de atraso.
- Por porte, os ganhos de participação estão concentrados no Bronze, inclusive entre as pequenas. Os ganhos de engenharia no Bronze continuam pequenos em todos os portes.

## 6. Comparação com a SIM-ECO-001 e separação dos efeitos

| Ano 30, média por equipe | 002-B − SIM-ECO-001 | indexação (controle − SIM-ECO-001) | estratégia (002-B − controle) |
| --- | --- | --- | --- |
| GPs Bronze | +12,63 | +6,14 | +6,48 |
| Caixa real Gold | +136,27 | +66,61 | +69,66 |
| Engenharia Silver | +5,42 | +2,01 | +3,41 |
| Atraso >90 d Bronze (pp) | −39,40 | −16,80 | −22,61 |

Os dois efeitos são de magnitude parecida e se somam de forma aproximadamente aditiva. Esta é uma leitura descritiva, sem teste formal de interação.

A indexação isolada, agora com 128 mundos, muda o caixa real médio de todas as equipes no ano 100 em +44,60 mi (IC95% 43,18 a 45,98), compatível com os +47,16 mi (IC95% 43,47 a 50,96, 16 mundos) publicados na SIM-ECO-001. Ver [TABELAS.md §B](TABELAS.md), comparação `controle indexado − SIM-ECO-001 principal`, segmento `todas`. As três comparações estão em [diferencas_pareadas.csv](results/tables/diferencas_pareadas.csv).

## 7. Limitações metodológicas e desequilíbrios econômicos

### 7.1 Limitações metodológicas (do experimento, não da economia)

1. **Políticas fixas.** Os níveis de fornecedor e de marketing escolhidos por política são os da SIM-ECO-001, como exige o protocolo: mesmas políticas. Nenhuma equipe migra para níveis superiores porque ficaram mais baratos. Os efeitos de qualidade de cada nível ficam inalterados, então a estratégia é um corte de preço puro, sem contrapartida de desempenho. Um jogador racional poderia redistribuir a economia de outra forma.
2. **Conversão em engenharia limitada pela política.** As regras de compra opcional dependem de reservas de caixa e do teto. A conservadora nunca investe. A baixa conversão no Bronze reflete em parte essas regras, e não necessariamente o que o jogo real produziria.
3. **Marketing fora do teto.** A estratégia libera espaço no teto só em logística e combustível, entre 2,0 e 3,5 pp do teto conforme os níveis (logística −1,5 pp e combustível −0,5 a −2,0 pp). Os 5 a 10 pp de marketing aliviam apenas o caixa.
4. **Redutor e escada de multa.** O redutor de investidores e a escada intermediária de multa do simulador comum interagem com o caixa acumulado. A escada é anotada em DECISOES-VIGENTES (#78) como proposta não aprovada, e a SIM-ECO-001 a usa como hipótese. Ver §8.
5. **"Preservar contratos vigentes".** Foi interpretado como manter as regras de vigência do simulador comum: valores e metas de investidor e patrocinador ficam congelados durante o contrato, e as crises não rescindem contratos. Não foi ligado o cenário `vigentes` (aportes herdados no ano 1), para manter as condições iniciais da SIM-ECO-001 principal.
6. **Esporte estatístico.** Herdam-se todas as limitações declaradas na [METODOLOGIA da SIM-ECO-001](../sim_eco_001/METODOLOGIA.md): sem voltas, sem estratégia de pneus por volta, folhas agregadas, insolvência agregada e largada sem ativos.
7. **Indexação de 100% apenas.** Não foram testadas as bandas de 0/50/100% recomendadas pela SIM-ECO-001.
8. **Dados brutos completos fora do repositório.** Os dois arquivos completos (≈ 125 MiB cada) não foram versionados. O repositório guarda os anos-horizonte e as métricas por semente. A reprodução leva cerca de 3,5 minutos e é verificável pelos SHA-256 em [SHA256SUMS](results/SHA256SUMS).

### 7.2 Desequilíbrios econômicos observados (no modelo)

1. **Dominância esportiva no Gold.** Com despesas recorrentes menores, as equipes ricas do Gold mantêm vantagem. Nos anos 51 a 100, a mediana de campeões distintos cai de 7 para 3, e a maior campeã leva 74% dos títulos do grid.
2. **Acúmulo no topo.** O P95 de caixa real do Gold no ano 100 sobe de 422,66 para 559,21. O redutor absorve parte, mas não neutraliza.
3. **Engenharia no Bronze continua inexistente na mediana.** A estratégia resolve "largar", mas não "evoluir". Uma equipe Bronze típica segue sem desenvolvimento próprio.
4. **Abertura do ano 1.** Mesmo com a estratégia, 88,3% das equipes Bronze iniciam insolvência no ano 1, e 50,6% passam de 90 dias de atraso (70,2% no controle). A estratégia reduz o encerramento do jogador marcado no ano 1 de 75,8% para 11,7%, mas a largada continua estruturalmente deficitária.
5. **Efeito competitivo negativo sobre perfis intermediários.** A equilibrada piora no longo prazo, com −36,22 mi de caixa no ano 100, porque as posições e as metas são relativas.
6. **Multas de investidor crescentes no Silver.** Mais equipes competitivas disputando as mesmas metas posicionais produzem mais multas.

## 8. Decisões posteriores à SIM-ECO-001 ainda não incorporadas ao simulador comum

Os HEADs dos PRs de governança #78 a #83 não mudaram desde a SIM-ECO-001: os mesmos SHAs de 10/12/2026 estão listados na METODOLOGIA da SIM-ECO-001. Não há comentários nem pareceres registrados no PR #87, e nenhum PR ou commit posterior na `main`. Ficam listados, **sem alteração do simulador comum**:

| Item | Situação no simulador comum | Tratamento nesta tarefa |
| --- | --- | --- |
| Indexação integral de TV e prêmios a 3% (protocolo SIM-ECO-002) | Existe como `indexed_public`, desligada no principal | Ligada nos dois braços, por configuração, sem edição de código |
| Tabelas de marketing, logística e combustível da 002-B | Não fazem parte do simulador comum | Injetadas só no processo do braço tratado |
| Escada intermediária de multa do investidor (5/10/20/30/40/50/60/65%) | Usada como hipótese da SIM-ECO-001. DECISOES-VIGENTES (#78) a registra como proposta não aprovada; o máximo vigente é 65% | Não alterada; limitação registrada (§7.1 item 4) |
| Recomendações 1–5 da SIM-ECO-001 (sobrevivência, desgaste, bandas de indexação, acesso por coorte, pneus) | Não são decisões | Não incorporadas |
| Demais estratégias da SIM-ECO-002 (outras letras) | Fora do escopo desta tarefa | Não incorporadas |

## 9. Testes e verificações

| Verificação | Resultado | Evidência |
| --- | --- | --- |
| 14 testes dirigidos da SIM-ECO-001, inalterados | 14/14 OK | [testes.log](results/testes.log) §1 |
| 24 testes da 002-B: tabelas lineares; somente MARK, LOGISTICS e FUEL mudam; simulador comum fixado por SHA-256; cobrança anual = nível × teto em 24 GPs; marketing fora do teto e logística/combustível dentro; conservação de caixa e dívida; TV indexada; mesmos níveis do controle; controle reproduz dados publicados; replay e independência de lote; jogador = IA; e os 14 testes comuns reexecutados sob o tratamento | 24/24 OK | [testes.log](results/testes.log) §2 |
| Verificador independente da SIM-ECO-001 (`verify_results.py`, inalterado) nos dois braços: identidade, grids, classificações, vitórias, TV única, transições, vagas, contas, caixa, patrimônio, teto, fluxos não negativos, pneus, instalações, emergências, usados, academia, deflação, dívida e obrigações | 6.400 verificações (contagem do verificador comum) sobre 1.075.200 registros, todas OK | [validacao.log](results/validacao.log) |
| Controle × `receita_indexada` publicada (sementes 530001–530016, 100 anos) | 67.200 registros idênticos | [validacao.log](results/validacao.log) |
| Determinismo: reexecução integral do braço 002-B | SHA-256 idêntico | [replay.log](results/replay.log) |
| Regressão da base, `tools/run_tests.sh` com Godot 4.7.2 (SHA-512 conferido) | **424 testes, 417 aprovados, 7 falhos**, 8.551 asserções | [regressao.log](results/regressao.log) |

**As 7 falhas da regressão são as mesmas da CI remota do PR #87** (job 149722352479). Todas vêm do verificador de dependências DEV-002: `tests/experiments/sim_eco_001/export_labs.gd` referencia `res://tests/experiments/economic_balance/*.gd` e `res://tests/experiments/team_ai/*.gd`, que não existem na base. Os testes afetados são `test_dev003_t10_scope`, `test_dev004_t10_scope_export`, `test_dev006_t08_architecture`, `test_dev007_t09_architecture`, `test_dev008_t05_t07_policy_determinism`, `test_dev005_t10_r05` e `test_t02_dependencies`. Nenhuma falha menciona `sim_eco_002_b`, e este pacote não contém arquivos `.gd`. As falhas não foram ocultadas, nenhum verificador foi desabilitado e o código de produção não foi alterado. Corrigi-las exige uma decisão sobre o PR #87 (incluir os LABs referenciados ou isolar `export_labs.gd`), fora do escopo desta tarefa.

## 10. Entrega

- Pacote: [`tests/experiments/sim_eco_002_b/`](.). Código: [`simulate_b.py`](simulate_b.py), [`test_eco002b.py`](test_eco002b.py), [`verify_b.py`](verify_b.py), [`analyze_b.py`](analyze_b.py), [`write_tables_b.py`](write_tables_b.py), [`batch.sh`](batch.sh) e [`reproduzir.sh`](reproduzir.sh).
- [Metodologia e comandos de reprodução](METODOLOGIA.md) · [Tabelas completas](TABELAS.md)
- CSVs: [horizontes](results/tables/horizontes.csv), [diferenças pareadas](results/tables/diferencas_pareadas.csv), [concentração pareada](results/tables/concentracao_pareada.csv), [fluxos](results/tables/fluxos.csv), [concentração de riqueza](results/tables/concentracao_riqueza.csv), [títulos](results/tables/concentracao_titulos.csv), [dominantes](results/tables/dominantes.csv), [sobrevivência](results/tables/sobrevivencia.csv), [promoções](results/tables/promocoes.csv), [engenharia acumulada](results/tables/engenharia_acumulada.csv), [extremos](results/tables/extremos.csv), [séries anuais](results/tables/series.csv), [amostra](results/tables/amostra.csv), [métricas por semente](results/tables/mundos_por_semente.csv.gz), [anos-horizonte brutos](results/horizontes_brutos/)
- Gráficos: [séries](results/charts/series_por_categoria.png), [efeito pareado](results/charts/efeito_pareado.png), [despesas no ano 30](results/charts/despesas_ano30.png), [concentração](results/charts/concentracao.png)

A única alteração fora desta pasta é uma linha no Registro de uso de `docs/REFERENCIAS-EXTERNAS.md`, exigida pela instrução 5 do CLAUDE.md. Não houve alteração de código de produção, da `main`, do simulador comum ou de outros parâmetros. Não houve merge, nem APK, nem nova funcionalidade.
