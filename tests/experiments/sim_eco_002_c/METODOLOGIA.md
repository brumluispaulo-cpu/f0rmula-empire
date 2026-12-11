# SIM-ECO-002-C — Metodologia, reprodução e limites

**Fórmula Empire · FEM-CCD (Claude Code) · 11 de dezembro de 2026 · experimento econômico, sem efeito normativo**

## Fontes e base

| Fonte | Versão |
| --- | --- |
| Simulador comum SIM-ECO-001 (`tests/experiments/sim_eco_001/`) | PR #87, commit `1a751dfc0a14b995749fcebf92afc487c6447eac`; `simulate.py` SHA-256 `0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5`, conferido em teste |
| Controle indexado da estratégia B | `sim/eco-002-b`, PR #89, commit `e4fd501`; `results/SHA256SUMS` publica `controle_indexado.csv.gz` com SHA-256 `63cac89d…1c0f` |
| Indicadores da estratégia A | `sim/eco-002-a`, PR #88, commit `931b719` (`analyze.py`) |
| Dados brutos da referência (principal e `receita_indexada`) | `../sim_eco_001/results/raw`, conferidos contra `../sim_eco_001/results/SHA256SUMS` |

A branch `sim/eco-002-c` parte de `1a751dfc`, como as branches A e B, para que o diff mostre só esta entrega. Nada das pastas `sim_eco_002_a` e `sim_eco_002_b` foi alterado ou copiado para elas.

## Desenho

- **Braços pareados.** Mesmos 128 mundos (sementes 530001–530128), 42 equipes (16 Bronze, 14 Silver, 12 Gold), 24 GPs por categoria, 100 temporadas, mesmas políticas administrativas, portes, condições iniciais e fluxos aleatórios. O gerador aleatório é indexado por semente, ano e etapa, e não por consumo: os braços divergem apenas pelas decisões que o caixa diferente induz.
- **Controle indexado (reaproveitado da 002-B).** `replace(MAIN, indexed_public=True)`, que é o cenário `receita_indexada` da SIM-ECO-001: TV, prêmios de corrida e de construtores indexados a 3% ao ano, corte de 40% dos investidores e redutor por caixa livre. Tabelas de preço da SIM-ECO-001.
- **Integridade do controle.** O arquivo bruto do controle da 002-B não está versionado; só o SHA-256. O controle foi regenerado aqui com o mesmo código e o mesmo compressor determinístico. `verify_c.py` exige SHA-256 idêntico ao publicado pela 002-B e confere, registro a registro, as 16 trajetórias publicadas de `receita_indexada` da SIM-ECO-001. Só depois disso o controle é usado como base de comparação.
- **Tratamento 002-C (equilíbrio misto).** A mesma configuração do controle, com `cut=False`, e quatro tabelas do módulo comum trocadas no processo do braço:

| Parâmetro | SIM-ECO-001 / controle | 002-C |
| --- | --- | --- |
| Investidores (capital-base por perfil) | 60% do catálogo: Bronze 6 / 9 / 12 / 15 / 18 mi | **70% do catálogo** (redução de 30%): Bronze **7 / 10,5 / 14 / 17,5 / 21 mi**, Silver ×3 (21–63 mi), Gold ×8 (56–168 mi) |
| Marketing (% do teto, fora do teto) | 10 / 15 / 20 / 25 / 30 | **7,5 / 11,875 / 16,25 / 20,625 / 25** |
| Logística (% do teto) | 4,5 / 5,5 / 6,5 / 7,5 / 8,5 | **mantida**: 4,5 / 5,5 / 6,5 / 7,5 / 8,5 |
| Combustível (% do teto) | 1,5 / 2,25 / 3 / 4 / 5 | **linear entre 1,5 e 5**: 1,5 / 2,375 / 3,25 / 4,125 / 5 |
| TV e premiações | indexadas a 3% | indexadas a 3% (protocolo comum) |

- **Como os 70% entram no simulador.** No simulador comum, o corte de investidores é `ratio(BASE, 60)` quando `cut=True`. Para 70%, o braço tratado desliga o corte fixo e substitui `BASE` por `BASE × 70 / 100`, exatamente como a 002-A fez para 80%. Os valores são exatos em centavos. O redutor por caixa livre (100/90/75/50/25/10%), o fator de renovação `0,75 + 0,005 × reputação`, a inflação, os prazos e as metas de posição são os comuns. Consequência verificada: na temporada 1, o aporte de cada equipe é 7/6 do controle.
- **Unidades.** `MARK` em % do teto (cobrança por GP `teto × nível / 2400`); `LOGISTICS` e `FUEL` em ‰ do teto (`teto × nível / 24000`). A cobrança anual é `24 × arredondamento(teto × % / 24)`, conferida contra uma expressão independente em todas as 1.075.200 equipes-temporada.
- **Parâmetros mantidos.** Políticas e escolha de nível por política (marketing 1/3/5/5, logística 1/3/4/5, combustível 1/2/4/5 para conservadora, equilibrada, agressiva e ineficiente, com nível 1 durante atraso), efeitos de qualidade por nível, contratos congelados na vigência, pneus, patrocínios, crédito, promoção, instalações, engenharia e a escada intermediária de multa do simulador comum.

## Métricas

As da 002-B, mais as da 002-A, para que as três estratégias sejam lidas lado a lado.

- **Da 002-B** (`horizontes.csv`, `diferencas_pareadas.csv`, `concentracao_*.csv`, `dominantes.csv`, `sobrevivencia.csv`, `fluxos.csv`, `promocoes.csv`, `engenharia_acumulada.csv`, `series.csv`, `extremos.csv`):
  - **Engenharia** = desenvolvimento + testes + fabricação + materiais. Os salários de engenharia e de fabricação ficam em separado, em `fluxos.csv`.
  - **Despesas recorrentes** = marketing + logística + combustível.
  - **GPs disputados** = 24 − GPs sem nenhum carro largando.
  - **Insolvência** = episódio de atraso iniciado no ano. **Atraso >90 dias** = episódio vencido no ano.
  - **Concentração** = Gini e fatia dos 20% mais ricos no caixa real, por grid e por mundo. Títulos: campeões distintos, maior fatia e HHI por grid nas janelas 1–100, 1–50 e 51–100.
  - **Dominantes** = equipes com dez títulos ou mais nos anos 51–100 e no Gold nos anos 50 e 100.
- **Da 002-A** (`indicadores_a.csv`, `indicadores_a_pareados.csv`, `titulos_janelas.csv`), uma observação por mundo:
  - **Obrigações vencidas** = equipes com `arrears > 0` no fim do ano, no total e entre as pequenas.
  - **Pequenas que já passaram de 90 dias** = acumulado desde o ano 1. Também o calendário completo das pequenas.
  - **Concentração de patrimônio do mundo** = Gini do patrimônio real, fatia das 4 mais ricas, patrimônio da mais rica e mediano.
  - **Investidores** = aporte e multa de investidor reais, média por equipe e no Gold.
  - **Janelas de títulos** = 1–25, 26–50, 51–75, 76–100 e 1–100, com o porte e o perfil da equipe com mais títulos em cada grid e o patrimônio dela no ano 100. Também o patrimônio mediano por perfil no ano 100.
- **Pareamento.** A unidade é o mundo (semente). Para cada horizonte e segmento, calcula-se a métrica em cada mundo e a diferença entre os braços na mesma semente. O IC95% vem de 2.000 reamostragens de mundos (semente `530900 + ano`), como na SIM-ECO-001 e na 002-B.
- **Comparações.** `efeito_isolado_C` (002-C − controle indexado), `C_vs_SIM_ECO_001` (002-C − SIM-ECO-001 principal) e `efeito_indexacao` (controle − SIM-ECO-001 principal).

## Reprodução

```bash
cd tests/experiments/sim_eco_002_c
python3.12 -m venv /tmp/venv && /tmp/venv/bin/pip install -r ../sim_eco_001/requirements.txt
PYTHON=/tmp/venv/bin/python ./reproduzir.sh
```

`reproduzir.sh` roda, em ordem:

1. os 14 testes comuns;
2. os 26 testes da 002-C;
3. os dois braços (`batch.sh`);
4. a conferência dos SHA-256 contra [`results/SHA256SUMS`](results/SHA256SUMS);
5. `verify_c.py`;
6. `analyze_c.py`;
7. `write_tables_c.py`.

Os brutos completos (`results/raw/*.csv.gz`, 537.600 registros cada) não são versionados por tamanho. Os anos-horizonte brutos estão em `results/horizontes_brutos/`. Para uma trajetória isolada:

```bash
python simulate_c.py equilibrio_misto --runs 1 --first-seed 530001 --years 100 --output /tmp/c-530001.csv.gz
```

## Ambiente da execução publicada

- Python 3.12.3, NumPy 2.3.5, pandas 2.2.3 e Matplotlib 3.10.8, com `OPENBLAS_NUM_THREADS=1`, em 4 vCPUs.
- O tempo medido de cada etapa está em `results/runs/batch_tempo.log`.
- O controle reproduziu byte a byte o controle publicado da 002-B e os dados publicados da SIM-ECO-001: o ambiente é equivalente ao das execuções anteriores.
- Godot 4.7.2-stable oficial, SHA-256 `8d106cbe…f71e`, usado só na regressão da base (`tools/run_tests.sh`).
