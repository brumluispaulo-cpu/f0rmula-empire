# SIM-ECO-002-G — Metodologia e reprodução

FEM-CDX (Codex). Experimento independente, sem efeito normativo.

A referência é o simulador do [PR #87](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/87), commit `1a751dfc0a14b995749fcebf92afc487c6447eac`. O ZIP de origem foi obtido no Drive, na pasta **04 - BACKUP E DOCUMENTAÇÃO**. Tem 2.067.969 bytes e SHA-256 `542d565950929cc6f97b21888d5d59341b4d88f1989e1fbf93a8233a07bb8eb4`. O CRC do ZIP e as 82 entradas do manifesto passaram. Os 81 arquivos em comum com o checkout do PR #87 eram idênticos. O código de G importa o motor e fixa os hashes do simulador, do catálogo exportado e do verificador. Os PRs [#88](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/88), [#89](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/89), [#90](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/90), [#91](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/91), [#92](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/92), [#93](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/93) e [#94](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/94), o GDD consolidado, o registro de decisões e o procedimento de proteção da main foram consultados. A referência auxiliar CCGS 1.3.0 citada no `CLAUDE.md` ficou indisponível. A revisão utilizou os documentos do repositório e testes executáveis.

## Desenho

| Cenário | Dotação inicial | Despesas e TV de G |
|---|---|---|
| Controle | — | — |
| G1 | Sim | — |
| G2 | — | Sim |
| G3 | Sim | Sim |

Cada braço cobre 128 mundos, sementes 530001–530128, 100 temporadas, 42 equipes por mundo, 16/14/12 por categoria e 24 GPs programados por categoria e temporada. O controle é o gzip indexado publicado no PR #93. As duas partes e o gzip recomposto foram verificados. Os tratamentos foram executados desde a primeira semente em Python 3.12.14 com as mesmas versões de bibliotecas de F. Os arquivos parciais da sessão anterior estavam indisponíveis neste ambiente.

| Categoria | Marketing (% do teto) | Logística (% do teto) | Combustível (% do teto) | TV anual base (US$ mi) | Dotação de pequenas / médias / grandes (US$ mi) |
|---|---|---|---|---:|---|
| Bronze | 5 / 8,75 / 12,5 / 16,25 / 20 | 3 / 4 / 5 / 6 / 7 | 1 / 1,5 / 2 / 2,5 / 3 | 2,5 | 5 / 6,25 / 7,5 |
| Silver | 7,5 / 11,875 / 16,25 / 20,625 / 25 | 4 / 5 / 6 / 7 / 8 | 1,25 / 1,9375 / 2,625 / 3,3125 / 4 | 6 | 15 / 18,75 / 22,5 |
| Gold | 10 / 15 / 20 / 25 / 30 | 4,5 / 5,5 / 6,5 / 7,5 / 8,5 | 1,5 / 2,25 / 3 / 4 / 5 | 16 | 40 / 50 / 60 |

O marketing usa a referência do teto para calcular custos fora do teto. Logística e combustível entram no teto. O motor aplica os custos por GP e arredonda em centavos. A regra de crédito usa sua garantia contratual original, com a TV do cenário. TV e prêmios são indexados a 3% ao ano. A redução de 40% sobre a referência de investidores, o redutor por caixa, os contratos, patrocínios 25/60/15, metas, multas, bônus e demais regras do controle continuam em vigor.

O construtor da simulação credita a dotação de 20%, 25% ou 30% do teto uma vez, antes de abrir o primeiro exercício e de contratar o investidor. Vale igualmente para a proxy do jogador e para cada equipe de IA. As colunas `opening_endowment` e `experimental_opening_equity` registram a mesma transação em centavos e ficam zeradas após o primeiro ano. O caixa de abertura incorpora o valor. O resultado operacional e suas contas de receita mantêm a definição do motor. O verificador confere a continuidade de caixa e dívida e a invariância da dotação após o primeiro ano.

## Indicadores e estatística

As definições de F foram reaproveitadas do script de análise do PR #93. A unidade estatística é o mundo. Os recortes correntes usam a categoria daquele ano e os recortes de coorte acompanham a categoria e o porte de origem. As tabelas incluem 1, 5, 10, 20, 30, 50 e 100, com 2, 3 e 4 adicionais para a trajetória inicial. Valores reais são deflacionados pelo índice do ano (`1,03^(ano−1)`). Valores monetários nas tabelas estão em milhões de dólares. Indicadores de eventos e participação estão em porcentagem ou contagem, conforme o nome da coluna.

- Insolvência anual indica ao menos um episódio iniciado no ano. A acumulada indica qualquer episódio até o horizonte. Atraso mede o cruzamento do limiar de pelo menos 90 dias. Calendário completo e ausência acumulada de atraso medem sobrevivência operacional. Encerramento é um marcador exclusivo da proxy do jogador. O motor conserva as equipes de IA e as respectivas trajetórias.
- Engenharia soma desenvolvimento, testes, fabricação e materiais. Salários de engenharia e fabricação têm coluna própria. Aporte efetivo é o valor creditado na conta de investidores. A aprovação média filtra as novas contratações com redutor registrado. Na temporada 1, o aporte anterior ao redutor é reconstruído dividindo o valor creditado pela aprovação.
- O caixa é fungível. Para o desembolso da dotação no primeiro ano, os limites por equipe são `max(0, dotação − caixa final)` e `min(dotação, pagamentos totais de caixa)`, incluindo principal. Os deltas de despesas, liquidação e saldo medem mudanças na alocação entre os braços. Os limites permitem qualquer ordenação contábil das fontes no caixa e dispensam uma atribuição inventada por conta.
- Os títulos vêm do incremento do contador de campeonatos. O HHI é a soma dos quadrados das participações dos campeões. Em empates, a dominância ineficiente é a fração dos líderes com esse perfil. Também se mede a fatia dos títulos desse perfil. Janelas de 1–25, 26–50, 51–75, 76–100, 51–100 e 1–100 para cada categoria.
- Os seis contrastes são calculados dentro de cada semente. A interação é G3 − G2 − G1 + controle. Para cada recorte, constam média, mediana, P05, P95 e extremos. O IC95% é percentil para a média das diferenças, com 2.000 reamostragens de mundos e semente 530900, como em F. São intervalos marginais. A coluna `n` registra a cobertura dos pares elegíveis.

## Reprodução

Remonte o controle conforme [DADOS.md](DADOS.md). A partir da pasta experimental, execute:

```bash
python3.12 -m venv /tmp/venv-sim-eco-002-g
/tmp/venv-sim-eco-002-g/bin/pip install -r requirements.txt
PYTHON=/tmp/venv-sim-eco-002-g/bin/python ./reproduzir.sh /caminho/controle_indexado.csv.gz /tmp/sim-eco-002-g
sha256sum -c MANIFESTO-SHA256.txt
```

O script checa o controle, executa os testes, gera G1–G3, confere os hashes e roda o verificador original adaptado em memória apenas para os valores esperados de TV e saldo inicial. Também confere explicitamente a cobertura dos anos e da dotação e verifica o replay literal em CSV das sementes 530001, 530064 e 530128 ao longo dos 100 anos. A análise produz os resumos, gráficos e tabelas por semente. Os dois gzip de horizontes por semente são gerados na reprodução e conferidos por `tabelas-por-semente.sha256`. Os resumos completos dos horizontes e as tabelas de títulos também são versionados. Na raiz do repositório, execute `GODOT=/caminho/godot tools/run_tests.sh` para repetir a regressão geral. Em um ambiente com diretório pessoal somente leitura, configure `XDG_DATA_HOME`, `XDG_CONFIG_HOME` e `XDG_CACHE_HOME` para caminhos graváveis.
