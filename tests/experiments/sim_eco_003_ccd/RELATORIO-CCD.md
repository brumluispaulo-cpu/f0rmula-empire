# SIM-ECO-003 — Relatório comparativo (FEM-CCD)

Agente: FEM-CCD (Claude Code) · branch `sim/eco-003-ccd` · base experimental `sim/eco-001` @1a751df · data 11/12/2026.
Execução independente: a implementação e os resultados da reprodução paralela (`sim/eco-003-cdx`) **não** foram consultados.
Hipóteses pré-registradas em [`HIPOTESES-CCD.md`](HIPOTESES-CCD.md), commit `a4cfa05`, antes da execução completa. Nada foi ajustado depois.

**Natureza.** Resultado experimental. Nenhuma hipótese aqui é decisão oficial; parâmetros marcados “não aprovados” dependem do criador.

## 1. Amostra e validação

| Cenário | Registros | SHA-256 do bruto (gzip) | Verificação |
| --- | ---: | --- | --- |
| C0 (controle #93, regenerado) | 537.600 | `63cac89d…1b0f` (idêntico ao esperado) | OK |
| S1 | 537.600 | `b1a2f3d1…f1a2` | OK |
| S2 | 537.600 | `0d829908…d5f3` | OK |
| S3 | 537.600 | `48125f9f…1952` | OK |
| S4 | 537.600 | `31305219…10b7` | OK |

128 mundos × 42 equipes × 100 temporadas, sementes 530001–530128. Total 2.688.000 registros. Verificação independente (`ccd_verify.py`, logs `validacao_a/b.log`): contagens, sementes, grid, conservação de caixa ano a ano, caixa de abertura = caixa anterior, teto, capital aplicado uma única vez, atributos em 0–100 e ≤ potencial, IDs únicos, envelhecimento +1/ano.

Testes: 14 originais OK; 11 dirigidos OK (`ccd_test_engine.py`); piloto 2 sementes × 100 anos × S1–S4 OK; determinismo e invariância de lote OK; igualdade jogador/IA (mesmo código, sem ramos por equipe) OK. Godot 4.7.2: 424 testes, 417 OK, **7 falhas herdadas** (todas de `export_labs.gd`, ver §8).

## 2. Resultados principais (médias; IC95% bootstrap pareado por semente)

### 2.1 Solvência das pequenas que começam no Bronze (insolvência acumulada, %)

| Horizonte | C0 | S1 | S2 | S3 | S4 |
| --- | ---: | ---: | ---: | ---: | ---: |
| ano 5 | 100,0 | 100,0 | 95,96 | 75,39 | 61,59 |
| ano 100 | 100,0 | 100,0 | — | 83,20 | 67,97 |

S3−S2 (ano 5) = −20,6 p.p. (efeito do capital de abertura); S4−S3 = −13,8 p.p.; **S4−C0 = −38,4 p.p. (IC −41,3 a −35,5)**. Insolvência de todas as equipes no ano 1: C0 93,2 → S3 29,9 → S4 23,0.

### 2.2 Jogador
Fim de carreira (marcador acumulado) no ano 100: C0 83,6 · S1 85,9 · S2 32,0 · S3 26,6 · S4 20,3 (%).

### 2.3 Concorrência e títulos (Gold, temporadas 51–100)

| Indicador | C0 | S1 | S3 | S4 |
| --- | ---: | ---: | ---: | ---: |
| HHI | 0,247 | 0,448 | 0,45 | 0,457 |
| Campeões distintos | 7,16 | ~3 | 3,00 | 2,97 |
| Participação do maior | 36,6% | — | 55,3% | 56,6% |
| Títulos do perfil ineficiente | 49,3% | 0,016% | — | — |

S1−C0 no HHI = +0,201 (IC 0,18 a 0,22). **Leitura:** as correções estruturais eliminam a dominância do perfil ineficiente (H-CCD confirmada), mas aumentam a concentração: o gasto agora só vira desempenho via pessoas e projetos, e quem acumula pessoas melhores mantém a vantagem. Isso não foi compensado artificialmente (proibido pela especificação).

### 2.4 Riqueza, desigualdade e tecnologia (ano 100)
Patrimônio real: S4−C0 +9,4 mi (IC 8,2 a 10,7); C0 85,4 → S4 94,8. Gini do patrimônio 0,64 → 0,51 (S4). Tecnologia média 10,1 → 13,8 (S4). GPs disputados no Bronze (ano 30): C0 10,9 · S1 7,6 · S2 16,4 · S4 19,2. Pequenas do Bronze que chegam ao Gold até o ano 100: C0 64,8 · S1 58,9 · S4 61,1 (S4−C0 −3,8).

### 2.5 Perfis administrativos no Gold (ano 100)
Agressivo 42 → 64% (S1); Ineficiente 40,6 → 12,8% (S1) / 34% (S4); Conservador ≈ 0 em todos. Tabelas: `perfis.csv`, `perfis_pareado.csv`.

### 2.6 Pessoas
Habilidade média de pilotos ≈ 59–62, estável; idade ≈ 30. Engenheiros ≈ 39–40; mecânicos ≈ 71–73. Contratações de mercado de pilotos caem para ≈ 0,01/ano após o ano 5 — **limitação**: o limiar de ganho ≥ 3 e a qualidade do pool deixam o mercado quase ocioso (ver METODOLOGIA §6).

### 2.7 Interação capital × redutor de investidores (`interacao_capital_redutor.csv`)
Em S3, o capital de abertura eleva o caixa das equipes grandes acima do limiar e o redutor cai de 100% para 90% nelas (perda de 1,08 / 3,42 / 9,00 mi por categoria, ≈ 15% do capital recebido). Média de todas no ano 1: redutor 96,67%, aporte −1,39 mi (S3−S2). Em S4 o aporte progressivo soma +2,82 mi (S4−S3). Multas de investidores no ano 100: S4−C0 +1,59.

## 3. Comparação com D, F e G (`comparacao_d_f_g.csv`)

| Indicador | C0 | F | G1 | G2 | G3 | S3 | S4 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Insolv. pequenas Bronze, ano 5 | 100 | 94,3 | 94,4 | 99,6 | 80,1 | 75,4 | **61,6** |
| Insolv. pequenas Bronze, ano 100 | 100 | 100 | 97,7 | 100 | 99,9 | 83,2 | **68,0** |
| Chegam ao Gold, ano 100 | 64,8 | 38,9 | 63,3 | 47,4 | 47,1 | 62,5 | 61,1 |
| Patrimônio real, ano 100 | 85,4 | 84,3 | 86,0 | 77,0 | 76,9 | 90,7 | **94,8** |
| Gini patrimônio | 0,64 | 0,51 | 0,64 | 0,56 | 0,56 | 0,55 | 0,51 |
| HHI Gold 51–100 | 0,25 | 0,51 | 0,24 | 0,57 | 0,56 | 0,45 | 0,46 |

D (#94) usa definições diferentes (insolvência pontual de todas); está na tabela, mas não é diretamente comparável. Comparações com D/F/G **não são pareadas** (modelos distintos).

## 4. Hipóteses pré-registradas
H-CCD-01…12 definem mecanismos e parâmetros (não previsões numéricas). Todos foram executados como registrados, sem ajuste posterior. Observações por hipótese:
- H-CCD-01 (fadiga): a carga 3–8 por evento nunca passa de 20, então a penalidade é nula. O efeito de S1 vem de remover a fadiga ilimitada do original.
- H-CCD-02/04/05 (pessoas, declínio, evolução): os limites são respeitados em todos os 2,15 milhões de registros de S1–S4. Não há rejuvenescimento.
- H-CCD-03 (mercado): o mercado ficou quase ocioso após o ano 5, o que é uma limitação.
- H-CCD-08 (RNG): ver §5.
- H-CCD-09 (capital): o capital foi aplicado uma única vez e nunca contou como receita. Interage com o redutor (§2.7).
- H-CCD-10/11 (seção 6 e investidores): efeitos em §2.1.
- H-CCD-12 (marcador): sem alterações.

## 5. Limites do pareamento
O pareamento é por semente. S1 introduz canais de aleatoriedade próprios (70–75) para pessoas e altera o consumo dos canais existentes só onde o mecanismo mudou (fadiga, treino, envelhecimento). Por isso, a partir do primeiro evento divergente as trajetórias deixam de ser “o mesmo mundo”: S1−C0 mede efeito do modelo **mais** ruído de trajetória, e o IC pareado é conservador apenas no início. S2−S1, S3−S2 e S4−S3 compartilham o mesmo consumo de aleatoriedade, então o pareamento é mais fiel. Com 128 sementes, os IC95% da §2 permanecem estreitos em relação aos efeitos relatados.

## 6. Conclusão experimental
1. As divergências normativas corrigidas (S1) acabam com a dominância do perfil ineficiente, mas não resolvem a solvência das pequenas (100% insolventes em S1).
2. As tabelas da seção 6 (S2) reduzem pouco a insolvência; o capital de abertura (S3) é o maior efeito isolado (−20,6 p.p.), e os investidores progressivos (S4) acrescentam −13,8 p.p.
3. S4 é o melhor arranjo testado em solvência, patrimônio e desigualdade, mas mantém 68% de insolvência acumulada das pequenas no ano 100 e concentração de títulos acima de C0.
4. O mercado de pessoas ficou quase ocioso: o resultado de concentração pode estar inflado por essa limitação, e merece nova rodada antes de qualquer decisão.

Decisões sobre capital de abertura, escada de investidores e parâmetros do mercado pertencem ao criador.
