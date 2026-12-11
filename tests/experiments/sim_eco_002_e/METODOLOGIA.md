# SIM-ECO-002-E-R1 — Metodologia

Reprodução independente da estratégia E (patrocínio + receita pública), executada do zero pelo FEM-CCD. Nenhum código ou resultado do Grok foi consultado.

## Base
- Simulador comum: `tests/experiments/sim_eco_001/simulate.py` (PR nº 87, commit 1a751dfc), SHA-256 `0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5`. **Não foi modificado.**
- Controle: `replace(MAIN, indexed_public=True)` = cenário `receita_indexada` (corte de 60% nos investidores — redução de 40% —, redutor por caixa livre, indexação de 3%). É o mesmo controle de 002-B e 002-C (SHA bruto idêntico, conferido antes do reuso).

## Como o braço E é construído (`simulate_e.py`)
1. Lê o fonte comum e confere o SHA-256.
2. Aplica em memória 4 substituições textuais exatas, cada uma de ocorrência única (assinatura 25→40; garantido 25→40; `slice_paid` 25→40; divisor do pagamento por GP 24_000→32_000 = 24·600·100/45). O pagamento final (15%) fica intacto e sua linha é conferida.
3. Executa o fonte transformado num módulo separado `simulate_e_core`; o módulo original serve o controle.
4. Ajusta as tabelas do núcleo E com fatores inteiros exatos: TV ×3/2; prêmio de construtores (campeão e último) ×5/4; prêmio por corrida inalterado; marketing = 5/10/15/20/25% do teto. Logística, combustível, contratos, investidores e condições iniciais inalterados.

## Parâmetros
| Item | Controle | E |
| --- | --- | --- |
| Investidores | −40% + redutor | igual |
| Patrocínio (assinatura/GP/fim) | 25/60/15 | 40/45/15 |
| Total dos contratos | base | igual |
| TV | 200M/600M/1,6B | 300M/900M/2,4B |
| Prêmio construtores | base | ×1,25 |
| Prêmio por corrida | base | igual |
| Marketing (% teto) | base | 5/10/15/20/25 |
| Logística, combustível | base | igual |
| Indexação TV/prêmios | 3% | 3% |

## Execução
128 mundos × 100 temporadas, sementes 530001–530128, 42 equipes, 24 GPs, mesmas condições iniciais e políticas.

## Verificação
- 30 testes (`test_eco002e.py`): 16 próprios + os 14 originais executados sob o núcleo E.
- Divisão do patrocínio verificada com `Fraction` antes de reduções por desempenho; 100 mil valores somam o contrato (±1 de arredondamento).
- Verificador original (`verify_results.py`) sem alteração no controle; no braço E, só a linha da referência de TV é substituída em memória (×1,5).
- Conservação, teto, caixa ≥ 0, determinismo por reexecução integral (SHA idêntico), jogador = IA.
- Regressão Godot (417/424; 7 falhas herdadas de `sim_eco_001/export_labs.gd`).

## Indicadores
Mesmas definições de 002-B/C (pareadas por semente, IC95% bootstrap com 2000 reamostras), em valores reais e nominais separados, mais os indicadores A (inadimplência, cronograma, Gini, investidores) e concentração de títulos por categoria nas janelas 1–100, 51–75, 76–100 e 51–100.

## Reprodução integral dos dados brutos
```
python3 -m venv venv && venv/bin/pip install numpy==2.3.5 pandas==2.2.3 matplotlib==3.10.8
cd tests/experiments/sim_eco_002_e
OPENBLAS_NUM_THREADS=1 PYTHON=/caminho/venv/bin/python ./reproduzir.sh
# ou só os brutos:
OPENBLAS_NUM_THREADS=1 PYTHON=/caminho/venv/bin/python ./batch.sh
(cd results/raw && sha256sum --check ../SHA256SUMS)
```
SHA-256 esperados dos brutos (gzip determinístico, mtime=0):
- `controle_indexado.csv.gz`: `63cac89da098b629053c9b96a21f18b3985edee856efb171d919a519e95c1b0f`
- `patrocinio_publico.csv.gz`: `a17ee60825439b402c46164f4b78f204ca18cf6d41f4f5f0fb7a96a52354a320`
