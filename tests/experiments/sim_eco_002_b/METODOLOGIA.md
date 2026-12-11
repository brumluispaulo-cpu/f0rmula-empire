# SIM-ECO-002-B — Metodologia, reprodução e limites

**Fórmula Empire · FEM-CCD (Claude Code) · 11 de dezembro de 2026**

## Fontes e base

| Fonte | Versão |
| --- | --- |
| Simulador comum SIM-ECO-001 (`tests/experiments/sim_eco_001/`) | PR #87, commit `1a751dfc0a14b995749fcebf92afc487c6447eac`; `simulate.py` SHA-256 `0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5` |
| Dados brutos da referência (principal e `receita_indexada`) | `../sim_eco_001/results/raw`, conferidos contra `../sim_eco_001/results/SHA256SUMS` |
| AGENTS.md (#80), DECISOES-VIGENTES (#78), CONTROLE-MESTRE (#79), FILA-DE-TAREFAS (#82) | HEADs `a5b80e66`, `6275800d`, `f0d64473`, `75074e97`, sem mudança desde a SIM-ECO-001 |
| CLAUDE.md (instruções do executor) | `main` `1cff3aa8` |

Os recursos REF-001 (Claude Code Game Studios 1.3.0) não foram usados. O zip do pacote não está disponível neste ambiente efêmero. A mudança não contém GDScript, cenas nem configuração do Godot, e a revisão complementar foi feita sobre o código Python do experimento (ver PR).

## Desenho

- **Braços pareados.** Os mesmos 128 mundos (sementes 530001–530128), 42 equipes (16 Bronze, 14 Silver, 12 Gold), 24 GPs por categoria, 100 temporadas, políticas administrativas, portes, condições iniciais e fluxos aleatórios. O gerador de números aleatórios é indexado por semente, ano e etapa, e não por consumo. As trajetórias divergem apenas pelas decisões que o caixa diferente induz.
- **Controle indexado.** É `replace(MAIN, indexed_public=True)`, idêntico ao cenário `receita_indexada` da SIM-ECO-001 (verificado por igualdade de configuração e de 67.200 registros publicados).
- **Tratamento.** O mesmo objeto de configuração e as mesmas regras. Só as tabelas `MARK`, `LOGISTICS` e `FUEL` do módulo comum são substituídas antes de criar o mundo, no processo do braço. Unidades do simulador comum: `MARK` em % do teto (cobrança por GP `teto × nível / 2400`); `LOGISTICS` e `FUEL` em ‰ do teto (`teto × nível / 24000`). A cobrança anual é `24 × arredondamento(teto × % / 24)`, verificada contra uma expressão independente em todas as 1.075.200 equipes-temporada.

| Tabela (% do teto anual) | Nível 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| Marketing SIM-ECO-001 → 002-B | 10 → 5 | 15 → 8,75 | 20 → 12,5 | 25 → 16,25 | 30 → 20 |
| Logística SIM-ECO-001 → 002-B | 4,5 → 3 | 5,5 → 4 | 6,5 → 5 | 7,5 → 6 | 8,5 → 7 |
| Combustível SIM-ECO-001 → 002-B | 1,5 → 1 | 2,25 → 1,5 | 3 → 2 | 4 → 2,5 | 5 → 3 |

Os cinco níveis atribuídos são lineares entre o mínimo e o máximo. Os efeitos de qualidade por nível (reputação, peças transportadas, mecânicos, potência, consumo, desgaste) e a escolha de nível por política (marketing 1/3/5/5, logística 1/3/4/5, combustível 1/2/4/5 para conservadora, equilibrada, agressiva e ineficiente, com nível 1 durante atraso) ficaram inalterados.

- **Parâmetros mantidos.** Corte de 40% dos investidores (60% da base), redutor por caixa livre de 100/90/75/50/25/10%, inflação de 3% sobre preços, tetos e salários, contratos congelados na vigência, pneus, patrocínios, crédito, promoção, instalações e engenharia.

## Métricas

- **Engenharia** = desenvolvimento + testes + fabricação + materiais. Os salários de engenharia e de fabricação ficam em separado, em `fluxos.csv`.
- **Despesas recorrentes** = marketing + logística + combustível.
- **GPs disputados** = 24 − GPs sem nenhum carro largando.
- **Insolvência** = episódio de atraso iniciado no ano. **Inadimplência >90 dias** = episódio vencido no ano.
- **Concentração de riqueza** = Gini e fatia dos 20% mais ricos no caixa real por grid e por mundo. **Concentração de títulos** = campeões distintos com pontos, maior fatia e HHI por grid nas janelas 1–100, 1–50 e 51–100.
- **Dominantes** = equipes com dez títulos ou mais nos anos 51–100, no Gold nos anos 50 e 100.
- **Pareamento.** A unidade é o mundo (semente). Para cada horizonte e segmento, calcula-se a média da métrica sobre as equipes do segmento em cada mundo, e depois a diferença entre os braços na mesma semente. O IC95% vem de 2.000 reamostragens de mundos (semente `530900 + ano`), como na SIM-ECO-001. As 42 equipes de um grid não são tratadas como observações independentes.

## Reprodução

```bash
cd tests/experiments/sim_eco_002_b
python -m venv /tmp/venv && /tmp/venv/bin/pip install -r ../sim_eco_001/requirements.txt   # Python 3.12
PYTHON=/tmp/venv/bin/python ./reproduzir.sh
```

O tempo de execução foi medido em 4 vCPUs: cerca de 3,5 min para os dois braços em paralelo, 40 s para a verificação e 90 s para a análise. Os arquivos brutos completos (`results/raw/*.csv.gz`, 537.600 registros cada) não são versionados por tamanho; `reproduzir.sh` confere seus SHA-256 contra [`results/SHA256SUMS`](results/SHA256SUMS). Os anos-horizonte brutos estão em `results/horizontes_brutos/`. Para uma trajetória isolada:

```bash
python simulate_b.py reducao_despesas --runs 1 --first-seed 530001 --years 100 --output /tmp/b-530001.csv.gz
```

A regressão da base usa `GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/run_tests.sh`, a partir da raiz do repositório.

## Ambiente da execução publicada

Python 3.12.3, NumPy 2.3.5, pandas 2.2.3 e Matplotlib 3.10.8, com `OPENBLAS_NUM_THREADS=1`. O Godot 4.7.2-stable oficial teve o SHA-512 conferido contra o workflow `smoke.yml`. O controle reproduziu byte a byte os dados publicados da SIM-ECO-001: o ambiente é equivalente ao da execução original para este simulador.
