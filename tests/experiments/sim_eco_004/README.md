# SIM-ECO-004-IMPL · FEM-CDX

Experimento Python isolado, revisão 1.4. A entrada pública é o pacote `model`. A simulação longitudinal aceita exclusivamente os dois mundos do piloto, com 100 temporadas e quatro braços por mundo. Não há modo de rodada integral nesta entrega.

[Relatório do piloto](RELATORIO.md) · [Resultados por mundo](tables/saude.csv) · [Critérios B](tables/metas.csv) · [Evidências](logs/) · [Manifesto](SHA256SUMS)

## Reprodução

Use Python 3.12 em ambiente limpo. Execute a partir de `tests/experiments/sim_eco_004/`. A verificação abaixo preserva os arquivos CSV versionados.

```sh
python3 -m pip install -r requirements.txt
sha256sum -c SHA256SUMS
python3 -m unittest -v
work=$(mktemp -d)
python3 simulate.py "$work/primeiro"
PYTHONHASHSEED=567 python3 simulate.py "$work/segundo"
python3 financial.py "$work/primeiro"
python3 financial.py "$work/segundo"
python3 verify.py "$work/primeiro" "$work/segundo"
python3 verify.py piloto "$work/primeiro"
python3 check_opening.py
python3 diagnostics.py
python3 analyze.py
python3 package_data.py "$work/SIM-ECO-004-CDX-piloto.zip"
```

A análise lê os CSVs versionados e regrava as tabelas e o gráfico. O hash do PNG pode depender das fontes e da biblioteca de renderização. O teste de determinismo compara todos os bytes dos oito CSVs e da visão financeira. Executar sem `python -O`, pois o simulador verifica invariantes com `assert`.

Para conferir as fontes, use a revisão documental `63f88574923304d14a6ae8b22d2ea4c50fe22c68` da branch `docs/coord-eco-003-decisoes`. A árvore de produção não precisa conter a documentação experimental.

```sh
repo=$(git rev-parse --show-toplevel)
manifest=$PWD/logs/fontes.sha256
source_dir=$(mktemp -d)
git -C "$repo" archive 63f88574923304d14a6ae8b22d2ea4c50fe22c68 docs/coordenacao/sim-eco-004 docs/coordenacao/ECO-003-DECISOES.md | tar -x -C "$source_dir"
(cd "$source_dir/docs/coordenacao/sim-eco-004" && sha256sum -c "$manifest")
cmp model/catalogo-pistas.json "$source_dir/docs/coordenacao/sim-eco-004/catalogo-pistas.json"
cmp model/catalogo-atributos.json "$source_dir/docs/coordenacao/sim-eco-004/catalogo-atributos.json"
```

### Suíte independente do PR #99

Use a versão exata abaixo em diretório separado. A suíte usa NumPy 2.5.5 e pytest 9.2.0, enquanto o simulador mantém o NumPy 2.3.5 fixado na implementação. Os dois ambientes usam Python 3.12. Os comandos pressupõem as variáveis e os dados das etapas anteriores e o objeto Git do #99 disponível localmente.

```sh
suite=$(mktemp -d)
git -C "$repo" archive a2f28f5c93f590a43fd393ce56646eb265617407 tests/experiments/sim_eco_004_contract | tar -x -C "$suite"
git -C "$repo" archive HEAD tests/experiments/sim_eco_004/model | tar -x -C "$suite"
python3 -m venv "$suite/venv"
(
  cd "$suite"
  . venv/bin/activate
  python -m pip install -r tests/experiments/sim_eco_004_contract/requirements.txt
  python -B -m pytest tests/experiments/sim_eco_004_contract --model-path tests/experiments/sim_eco_004
  python -B -m pytest tests/experiments/sim_eco_004_contract --model-path tests/experiments/sim_eco_004 --rootdir=. --data-path "$work/primeiro" --data-path-rerun "$work/segundo"
)
```

A primeira chamada verifica o modelo isolado. A segunda verifica também as duas pastas de dados. O esquema de `registros_financeiros.csv` usa os valores efetivos do simulador, com uma linha por chave. Em T1 o caixa antes da fundação é zero e a dotação D05/D01 entra em `capital_abertura`. Das temporadas seguintes em diante, o saldo anterior entra em `caixa_inicial`. O campo de financiamento `aportes_capital` agrega a dotação inicial e o crédito novo, discriminados nas colunas adicionais. `receitas_operacionais` reúne o restante das entradas de caixa, incluindo vendas de ativos. O nome segue a interface simplificada do #99. Não é uma demonstração contábil de resultado. As despesas pagas e o caixa final vêm de campos distintos dos registros originais.

### Referência e regressão

Para repetir os testes originais do #87, extraia somente o pacote indicado para um diretório temporário. O comando pressupõe que o objeto Git está disponível localmente.

```sh
old=$(mktemp -d)
git -C "$repo" archive 1a751dfc0a14b995749fcebf92afc487c6447eac tests/experiments/sim_eco_001 | tar -x -C "$old"
(cd "$old/tests/experiments/sim_eco_001" && python3 -m unittest -v)
```

A regressão Godot no checkout descartável usa `bash tools/run_tests.sh` na raiz do projeto e Godot 4.7.2. Nenhum script deste diretório executa o controle histórico C0 ou depende da suíte externa.

## Arquivos e unidades

- `model/__init__.py` contém as funções dos §§7 e 12. Os catálogos são cópias binárias idênticas às fontes congeladas. O índice de GP começa em zero. `facility_increments` retorna somente os incrementos, que somam a idade. O construtor da equipe acrescenta os mínimos B1/S3/G5 às quatro instalações básicas. A abertura persiste os índices, a confiabilidade, a durabilidade e a complexidade com uma casa decimal, mantendo a precisão natural dos físicos. `initial_staff_counts` reúne os três pilotos na chave `piloto`. A referência da vaga reserva também é acessível por `piloto_reserva`.
- `people.py` mantém pessoas, competências, propostas, academia e contratos. `engineering.py` mantém projetos, conhecimento, unidades, pedidos e prazos. `race.py` calcula as quatro sessões por evento. `simulate.py` integra calendário, caixa, crédito, políticas e transições.
- `piloto/A*-*.csv` tem uma linha por equipe e temporada. Chave composta por `arm,seed,year,id`. `cohort,age0` são imutáveis. `category,profile,rank` são da temporada disputada, antes da transição. `gold` registra passagem acumulada pela Gold. `career` é um marcador para a equipe do jogador. `gps` conta eventos com largada de pelo menos um carro. `starts` conta carros que largaram.
- Valores financeiros em centavos. `opening` inclui o patrimônio de abertura em dinheiro no ano 1. `income` representa entradas totais de caixa, inclusive `loans` e desinvestimentos. `expenses` representa saídas pagas. `spent` representa o custo incorrido dentro do teto. `cash` é nominal, `real` é deflacionado para T1. `assets` mede instalações. `debt` é o principal a vencer e `arrears` abrange obrigações vencidas. `ignored` é a dedução D06. `reducer` é o percentual do contrato em vigor.
- `crisis,failure` são episódios no ano. `ever_crisis,ever_failed` são acumulados. `status` é o estado ao fechar o ano. `early` persiste após o primeiro GP da primeira temporada. `staff,drivers` são admissões, sem renovações. `new_people,high` são contagens mundiais replicadas por equipe. Para somá-las, use uma só linha por mundo, braço e ano.
- `verify.py` confere conservação, teto, continuidade, grids, histórico e igualdade dos arquivos. Os demais limites, a cadeia e as decisões são verificados durante a produção e nos testes. `analyze.py` gera as distribuições, intervalos pareados, estado, títulos, idade e indicadores D26. `package_data.py` confere o conteúdo de cada membro após compactação.
