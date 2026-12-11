# SIM-ECO-002-D — Metodologia

Simulação experimental independente (FEM-CCD), sem efeito normativo.

## Fonte do simulador
- Simulador comum: `tests/experiments/sim_eco_001/simulate.py` no commit `1a751dfc0a14b995749fcebf92afc487c6447eac` (PR nº 87), SHA-256 `0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5`, conferido em toda execução. **Não foi modificado.**
- O zip `FORMULA-EMPIRE-SIM-ECO-001-SOURCE.zip`, que está no Drive, foi gerado a partir desse mesmo commit nesta mesma linha de trabalho. Nesta execução ele **não foi baixado pelo Drive**: o conector devolve o arquivo como texto base64 dentro da conversa, o que é inviável para 2 MB. Por isso, conforme a regra de contingência da tarefa, usei os arquivos completos do GitHub no commit indicado (branch `sim/eco-001`). A correspondência foi garantida pelo SHA-256 do simulador e pelos 14 testes originais (14/14 OK).

## Construção do braço D (`simulate_d.py`)
No simulador comum, o corte dos investidores (`ratio(capital,60)`) e as tabelas de logística, combustível e marketing são únicos para todas as categorias. Para torná-los dependentes da categoria sem editar o arquivo:
1. o código-fonte inalterado é lido e o SHA-256 é conferido;
2. quatro substituições textuais exatas, cada uma de ocorrência única, são aplicadas em memória:

| Original | Substituído |
| --- | --- |
| `capital = ratio(capital,60)` | `capital = ratio(capital,INVESTOR_KEEP[self.tier])` |
| `LOGISTICS[self.log]/24000` | `LOGISTICS[self.tier,self.log]/24000` |
| `FUEL[self.fuel]/24000` | `FUEL[self.tier,self.fuel]/24000` |
| `MARK[self.mark]/2400` | `MARK[self.tier,self.mark]/2400` |

3. o resultado é executado como módulo separado (`simulate_d_core`), cujas tabelas passam a ser matrizes 3 × 5;
4. o controle usa o módulo original, sem substituições.

Prova de isolamento: o núcleo com as mesmas substituições, mas com tabelas idênticas às originais repetidas nas três linhas, reproduz o simulador original registro a registro (`test_identity_core_reproduces_original`).

## Parâmetros

| | Bronze | Silver | Gold |
| --- | --- | --- | --- |
| Redução dos investidores | 20% (mantém 80%) | 30% (mantém 70%) | 40% (mantém 60%, = controle) |
| Investidores (US$ mi) | 8/12/16/20/24 | 21/31,5/42/52,5/63 | 48/72/96/120/144 |
| Marketing (% do teto, fora do teto) | 5/11,25/17,5/23,75/30 | 7,5/13,125/18,75/24,375/30 | 10/15/20/25/30 (= controle) |
| Logística (% do teto, dentro do teto) | 3/4/5/6/7 | 4/5/6/7/8 | 4,5/5,5/6,5/7,5/8,5 (= controle) |
| Combustível (% do teto, dentro do teto) | 1/1,5/2/2,5/3 | 1,25/1,9375/2,625/3,3125/4 | 1,5/2,375/3,25/4,125/5 |

Os valores de investidores da tarefa são exatamente a base comum (10–30 / 30–90 / 80–240 mi) multiplicada pela porcentagem mantida; isso é conferido por asserção ao carregar o módulo. Controle (todas as categorias): investidores a 60%, marketing 10–30%, logística 4,5–8,5%, combustível 1,5/2,25/3/4/5%.

Regras mantidas: redutor por caixa livre, patrocínio 25/60/15, TV, prêmios, metas, multas, bônus, pneus, crédito, instalações, engenharia, promoções e rebaixamentos, condições iniciais e políticas. TV e prêmios são indexados a 3%.

## Execução
- Controle indexado: `replace(MAIN, indexed_public=True)` = `receita_indexada`. É reaproveitado da 002-E-R1/B/C somente depois da conferência do SHA-256 `63cac89d…1c0f`.
- Estratégia D: 128 mundos × 100 temporadas, sementes 530001–530128, 42 equipes (16/14/12), 24 GPs, 537.600 registros.
- Total: 1.075.200 registros.

## Indicadores
Mesmas definições de 002-B/C/E-R1 (`analyze_d.py`):
- diferenças pareadas por semente, com IC95% bootstrap (2000 reamostras);
- média, mediana, P05, P95 e extremos;
- valores reais e nominais separados;
- indicadores A (inadimplência, cronograma, Gini, investidores e multas);
- promoções e sobrevivência;
- títulos nas janelas 1–25, 26–50, 51–75, 76–100, 51–100 e 1–100 (HHI, maior participação, campeãs distintas, dominância do perfil ineficiente).

Horizontes: anos 1, 5, 10, 20, 30, 50 e 100.

## Reprodução integral dos dados brutos
```
python3 -m venv venv && venv/bin/pip install numpy==2.3.5 pandas==2.2.3 matplotlib==3.10.8
cd tests/experiments/sim_eco_002_d
PYTHON=/caminho/venv/bin/python ./reproduzir.sh      # testes, os 2 braços, SHA, verificador, análise
# somente os brutos:
PYTHON=/caminho/venv/bin/python ./batch.sh && (cd results/raw && sha256sum --check ../SHA256SUMS)
```
Gzip determinístico (mtime=0). SHA-256 esperados:
- `controle_indexado.csv.gz`: `63cac89da098b629053c9b96a21f18b3985edee856efb171d919a519e95c1b0f`
- `progressao_categoria.csv.gz`: `a1a18ac4018374ca5d8ee993d54beffc4ec485c2856ddac1bc85de12b9a3fa93`
