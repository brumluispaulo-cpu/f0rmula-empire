1. **SIM-ECO-004 · FEM-CDX · Continuação 9** — diagnóstico econômico da Bronze após D34–D40, A0 × 530001 e 530002.
2. [PR #100](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100) · `exp/sim-eco-004-cdx` · base executada `0432e1e3413ba6af0e770054c8d8b2aeb47da7c3` · [CI #280 aprovada](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48976939277).
3. `python -B -m unittest -v` passou em 73/73. Reprodução A0 com 10/10 CSVs idênticos e zero divergências de conciliação.
4. [Indicadores](fase9/limiares.csv) — mediana 21/24 nos dois mundos. D26-B excedeu 10% de crises em 12 e 9 anos.
5. Em 7.382 de 13.595 GPs perdidos pela equipe, ambos os carros pararam em sessão. Em 99,6% das ausências de sessão havia caixa para a compra normal.
6. Nenhum ajuste econômico ou alteração de D39/D40. Faltavam dados instantâneos de estoque, caixa e obrigações na fase 8.
7. O criador precisa decidir o alcance da compra emergencial HIST-02 e a prioridade da prevenção de atrasos.
8. Dois mundos. Os limiares são equivalências contábeis com comportamento congelado, sem garantia de atingir as metas.
9. Próxima ação sugerida ao coordenador — separar a decisão sobre disponibilidade em pista da decisão sobre dívidas vencidas.
10. Encerrado. Nenhuma próxima tarefa iniciada.

# Por que a Bronze fica em 21 GPs

Um GP conta para a equipe se pelo menos um carro larga. Nas 3.200 temporadas de equipe, 48.513 largadas faltaram. Houve 21.323 GPs com um só carro ausente e 13.595 com os dois ausentes. Recuperar o segundo carro melhora a participação individual e pode recuperar patrocínio, mas só recuperar o primeiro muda o indicador de GPs.

| Causas nos dois assentos | GPs perdidos | % dos perdidos |
|---|---:|---:|
| Sessão nos dois | 7.382 | 54,3 |
| Caixa para logística nos dois | 2.891 | 21,3 |
| Teto para logística nos dois | 1.006 | 7,4 |
| Caixa para peça em um e viagem no outro | 902 | 6,6 |
| Caixa para peças nos dois | 498 | 3,7 |
| Demais combinações | 916 | 6,7 |

As sessões dominam as perdas de participação. A crise concentra outro problema. Todos os 327 registros de crise na Bronze ficaram abaixo de 22 GPs. A tabela mostra medianas em milhões de US$ do ano 1 por equipe e temporada. As diferenças entre grupos são associações. Menos largadas também reduzem as cotas recebidas e o consumo de peças.

| Grupo | Receita | Reposição | Multas | Principal | Operacional | Após dívida |
|---|---:|---:|---:|---:|---:|---:|
| ≥22 sem crise | 27,10 | 10,61 | 0 | 0 | +0,84 | +0,57 |
| <22 sem crise | 21,20 | 6,46 | 1,19 | 2,54 | −0,13 | −3,04 |
| <22 com crise | 17,08 | 3,86 | 5,83 | 4,99 | −0,77 | −6,76 |

## Contas anuais

[100 anos individualizados](fase9/anual.csv) · [Faixas completas](fase9/faixas.csv). Cada célula traz a mediana [P25, P75] em **US$ do ano 1** e, na segunda linha, em **% do teto normal de US$ 25 milhões**. Os valores percentuais dimensionam inclusive rubricas fora do teto. Divisão pelo fator anual 1,03 elevado a ano menos um. São 32 observações por ano, com zeros, conforme a divisão ocupada na temporada. As faixas agrupam 160, 800 e 2.240 observações. Calculamos totais antes dos quantis.

| Rubrica | 1–5 | 6–30 | 31–100 |
|---|---:|---:|---:|
| Patrocínio | 4.309.599 [3.487.110 · 4.962.824]<br>17,24 [13,95 · 19,85]% | 4.102.270 [3.044.396 · 5.189.782]<br>16,41 [12,18 · 20,76]% | 4.172.600 [3.078.893 · 5.279.544]<br>16,69 [12,32 · 21,12]% |
| TV | 3.500.000 [3.500.000 · 3.500.000]<br>14,00 [14,00 · 14,00]% | 3.500.000 [3.500.000 · 3.500.000]<br>14,00 [14,00 · 14,00]% | 3.500.000 [3.500.000 · 3.500.000]<br>14,00 [14,00 · 14,00]% |
| Prêmios | 3.137.500 [1.888.750 · 4.542.500]<br>12,55 [7,55 · 18,17]% | 3.001.667 [1.680.833 · 4.685.417]<br>12,01 [6,72 · 18,74]% | 2.936.667 [1.607.500 · 4.699.167]<br>11,75 [6,43 · 18,80]% |
| Investidor | 13.727.125 [10.981.700 · 16.000.000]<br>54,91 [43,93 · 64,00]% | 12.804.874 [9.425.959 · 16.000.000]<br>51,22 [37,70 · 64,00]% | 12.815.534 [9.151.417 · 16.000.000]<br>51,26 [36,61 · 64,00]% |
| Outras | 0 [0 · 0]<br>0,00 [0,00 · 0,00]% | 0 [0 · 23.622]<br>0,00 [0,00 · 0,09]% | 0 [0 · 39.322]<br>0,00 [0,00 · 0,16]% |
| Salários | 2.823.098 [2.160.615 · 3.819.638]<br>11,29 [8,64 · 15,28]% | 5.832.388 [3.735.524 · 8.693.499]<br>23,33 [14,94 · 34,77]% | 6.074.538 [3.770.954 · 9.195.743]<br>24,30 [15,08 · 36,78]% |
| Instalações | 1.150.000 [0 · 2.625.000]<br>4,60 [0,00 · 10,50]% | 0 [0 · 728.125]<br>0,00 [0,00 · 2,91]% | 0 [0 · 712.500]<br>0,00 [0,00 · 2,85]% |
| Manutenção | 1.716.000 [1.152.000 · 2.271.750]<br>6,86 [4,61 · 9,09]% | 1.837.000 [1.021.500 · 2.731.500]<br>7,35 [4,09 · 10,93]% | 1.740.000 [936.000 · 2.556.000]<br>6,96 [3,74 · 10,22]% |
| Logística | 1.322.917 [1.091.146 · 1.500.000]<br>5,29 [4,36 · 6,00]% | 927.083 [750.000 · 1.294.271]<br>3,71 [3,00 · 5,18]% | 864.583 [750.000 · 1.312.500]<br>3,46 [3,00 · 5,25]% |
| Combustível | 452.121 [405.067 · 477.912]<br>1,81 [1,62 · 1,91]% | 368.964 [296.013 · 440.228]<br>1,48 [1,18 · 1,76]% | 362.031 [298.068 · 437.718]<br>1,45 [1,19 · 1,75]% |
| Pneus | 1.999.440 [1.999.439 · 1.999.440]<br>8,00 [8,00 · 8,00]% | 1.999.439 [1.832.821 · 1.999.440]<br>8,00 [7,33 · 8,00]% | 1.999.440 [1.832.820 · 1.999.440]<br>8,00 [7,33 · 8,00]% |
| Reposição | 10.450.000 [8.987.812 · 11.634.375]<br>41,80 [35,95 · 46,54]% | 8.165.000 [5.883.750 · 10.554.062]<br>32,66 [23,54 · 42,22]% | 8.160.000 [5.926.875 · 10.615.312]<br>32,64 [23,71 · 42,46]% |
| Projetos | 820.000 [0 · 1.320.500]<br>3,28 [0,00 · 5,28]% | 0 [0 · 802.500]<br>0,00 [0,00 · 3,21]% | 0 [0 · 780.000]<br>0,00 [0,00 · 3,12]% |
| Marketing | 104.167 [0 · 1.106.771]<br>0,42 [0,00 · 4,43]% | 0 [0 · 0]<br>0,00 [0,00 · 0,00]% | 0 [0 · 0]<br>0,00 [0,00 · 0,00]% |
| Contratações | 23.596 [0 · 42.551]<br>0,09 [0,00 · 0,17]% | 9.464 [0 · 92.070]<br>0,04 [0,00 · 0,37]% | 0 [0 · 284.768]<br>0,00 [0,00 · 1,14]% |
| Academia | 360.000 [180.000 · 427.500]<br>1,44 [0,72 · 1,71]% | 360.000 [180.000 · 540.000]<br>1,44 [0,72 · 2,16]% | 360.000 [180.000 · 525.000]<br>1,44 [0,72 · 2,10]% |
| Parcelas | 0 [0 · 0]<br>0,00 [0,00 · 0,00]% | 845.031 [0 · 4.073.777]<br>3,38 [0,00 · 16,30]% | 855.873 [0 · 3.794.638]<br>3,42 [0,00 · 15,18]% |
| Multas | 179.093 [0 · 1.690.904]<br>0,72 [0,00 · 6,76]% | 412.084 [0 · 3.516.825]<br>1,65 [0,00 · 14,07]% | 628.397 [0 · 3.132.650]<br>2,51 [0,00 · 12,53]% |
| Juros | 0 [0 · 0]<br>0,00 [0,00 · 0,00]% | 50.642 [0 · 335.892]<br>0,20 [0,00 · 1,34]% | 47.859 [0 · 326.650]<br>0,19 [0,00 · 1,31]% |
| Receitas | 23.985.277 [20.423.033 · 27.915.111]<br>95,94 [81,69 · 111,66]% | 23.437.095 [19.460.292 · 28.808.718]<br>93,75 [77,84 · 115,23]% | 23.796.664 [19.234.234 · 28.988.195]<br>95,19 [76,94 · 115,95]% |
| Despesas | 24.331.751 [20.934.353 · 27.096.885]<br>97,33 [83,74 · 108,39]% | 25.941.625 [22.116.152 · 29.885.790]<br>103,77 [88,46 · 119,54]% | 25.537.596 [22.012.101 · 30.486.790]<br>102,15 [88,05 · 121,95]% |
| Operacional | 383.394 [-862.385 · 1.889.105]<br>1,53 [-3,45 · 7,56]% | 376.541 [-1.621.506 · 2.214.771]<br>1,51 [-6,49 · 8,86]% | 453.159 [-1.386.095 · 2.305.051]<br>1,81 [-5,54 · 9,22]% |
| Após dívida | 191.687 [-1.277.865 · 1.662.662]<br>0,77 [-5,11 · 6,65]% | -1.124.884 [-4.945.559 · 869.403]<br>-4,50 [-19,78 · 3,48]% | -914.632 [-4.363.969 · 979.963]<br>-3,66 [-17,46 · 3,92]% |
| Crédito | 0 [0 · 0]<br>0,00 [0,00 · 0,00]% | 0 [0 · 4.183.889]<br>0,00 [0,00 · 16,74]% | 0 [0 · 3.827.600]<br>0,00 [0,00 · 15,31]% |
| Liquidações | 0 [0 · 0]<br>0,00 [0,00 · 0,00]% | 0 [0 · 0]<br>0,00 [0,00 · 0,00]% | 0 [0 · 0]<br>0,00 [0,00 · 0,00]% |
| Variação do caixa | 392.963 [-739.604 · 1.748.149]<br>1,57 [-2,96 · 6,99]% | 268.166 [-958.418 · 1.574.346]<br>1,07 [-3,83 · 6,30]% | 241.637 [-880.690 · 1.684.805]<br>0,97 [-3,52 · 6,74]% |

Patrocínio soma assinatura, cota por GP e final. Investidor inclui bônus. Outras são transferências. Salários agrupam oito funções, inclusive pilotos. Instalações incluem abertura e obras. Reposição reúne compra externa, fabricação, reparos e todo o material comum, sem atribuição separada do insumo a projetos. Projetos incluem testes. Multas ficam separadas do principal da dívida.

Operacional é a receita sem empréstimos e liquidações menos despesas incorridas, inclusive investimentos e multas, antes de principal e juros. Após dívida deduz ambos. A variação de caixa inclui ainda financiamento, liquidações e a diferença entre atrasos finais e iniciais. O saldo operacional mediano permanece positivo nas três faixas. Do sexto ano em diante, o serviço da dívida leva a mediana após dívida para o negativo. Salários mais que dobram entre a primeira e a última faixa e as multas aumentam, enquanto a reposição cai.

## Estoque, transporte e poder de compra

[Por semente e causa](fase9/ausencias.csv). Os números aproximados do pedido correspondem a um mundo. Foram 17.692 e 18.128 ausências de sessão, 3.415 e 3.684 por caixa para viagem e 881 e 1.136 por caixa para peças. Abaixo, cada linha conta carros × GP nos dois mundos. Colunas de recursos podem se sobrepor.

| Causa | Ausências | Alguma peça útil | Conjunto completo | Útil na carga | Caixa para todas | Caixa e teto | Sem peça útil nem caixa para todas |
|---|---:|---:|---:|---:|---:|---:|---:|
| Sessão | 35.820 | 468 | 413 | 0 | 35.681 | 35.672 | 139 |
| Caixa de peças | 2.017 | 0 | 0 | 0 | 55 | 55 | 1.962 |
| Entrega em 7 dias | 166 | 1 | 1 | 0 | 166 | 166 | 0 |
| Fabricação | 23 | 0 | 0 | 0 | 23 | 23 | 0 |
| Sem pedido | 25 | 0 | 0 | 0 | 25 | 25 | 0 |
| Teto de peças | 39 | 0 | 0 | 0 | 39 | 0 | 0 |
| Total com falta de componente | 38.090 | 469 | 414 | 0 | 35.989 | 35.941 | 2.101 |

Nas 10.423 restantes não faltava componente. Foram 7.099 por caixa para viagem (6.802 com caixa zerado e 132 com estoque genérico), 2.038 por teto de viagem, 186 por caixa de pneus, 300 por teto de pneus e 800 por piloto. Comprar uma peça não resolve essas barreiras.

O retrato na base vem após TL1 de D40, antes da viagem. Na pista vem após a tentativa de troca que deixou o carro incompleto. Uma unidade útil tem o tipo pedido e condição positiva. O estoque da base não chega automaticamente à pista. Das 14.338 ausências de sessão com algum estoque, só 468 tinham ao menos um tipo necessário e 413 cobriam todos. Todos os 414 conjuntos completos da tabela também tinham caixa. A mesma unidade ou saldo pode aparecer para dois carros. Os 55 casos de caixa de peças com saldo suficiente no retrato preservam a causa do pedido anterior.

**Cobertura** — zero ocorrências com tipo fora do catálogo externo normal da Bronze. Cotação do conjunto pelo custo externo normal com materiais, sem descontar estoque. Caixa e teto usam o limite disponível no instante. A entrega normal leva sete dias e a expressa quatro, além da montagem. As 35.820 falhas em sessão ficam fora da solução imediata por prazo. Em 8.900 faltavam vários componentes. Das 26.920 com um só, há 22.778 pares equipe–GP distintos, ou 22.715 exigindo também caixa e teto ao preço normal. Esse é um limite otimista de oportunidades com uma unidade por equipe e GP, incluindo casos em que o outro carro já largou.

## Quanto teria de mudar uma rubrica isolada

[Valores sem arredondamento](fase9/limiares.csv) · [Crises por ano e divisão](fase9/crises.csv). Cada célula mostra **530001 / 530002** em porcentagem da própria rubrica anual. Aumentar receitas ou reduzir despesas em módulo. A última linha é uma alternativa em US$ constantes por equipe e ano. ∞ indica que a base é zero em casos necessários. Corte superior a 100% é inviável. São escalas de financiamento hipotéticas com recursos disponíveis a tempo. Não se recalculam teto, comportamento, custos posteriores, prêmios ou receita recuperada.

| Rubrica | 22 por viagem e pneus | 22 com antecipação | Zero crise Bronze | D26 anos corrigíveis |
|---|---:|---:|---:|---:|
| Patrocínio | 22,37 / 78,59 | 1,06 / 1,69 | 1.469,64 / ∞ | 438,30 / 151,99 |
| TV | 16,66 / 41,66 | 1,07 / 1,71 | 1.162,07 / 849,13 | 188,91 / 146,84 |
| Prêmios | 51,85 / 285,90 | 1,76 / 2,71 | 4.366,49 / 4.962,46 | 624,57 / 411,13 |
| Investidor | 6,38 / 15,96 | 0,39 / 0,52 | 313,79 / 310,15 | 71,90 / 34,55 |
| Outras | ∞ / ∞ | 14,78 / 54,42 | ∞ / ∞ | ∞ / ∞ |
| Salários | 20,14 / 57,71 | 0,74 / 1,03 | 1.119,99 / 5.436,09 | 204,88 / 100,33 |
| Instalações | ∞ / ∞ | 72,00 / ∞ | ∞ / ∞ | ∞ / ∞ |
| Manutenção | 33,05 / 260,38 | 2,49 / 3,31 | 3.382,94 / 4.524,23 | 1.264,01 / 326,04 |
| Logística | 124,39 / 2.332,96 | 5,00 / 8,00 | ∞ / ∞ | 4.231,49 / 1.461,04 |
| Combustível | 284,92 / 4.253,77 | 11,30 / 17,71 | ∞ / ∞ | 9.309,28 / 3.047,03 |
| Pneus | 49,73 / 875,11 | 1,88 / 3,00 | ∞ / ∞ | 1.984,07 / 548,05 |
| Reposição | 13,62 / 63,27 | 0,57 / 0,84 | ∞ / ∞ | 316,93 / 115,36 |
| Projetos | ∞ / ∞ | 304,25 / ∞ | ∞ / ∞ | ∞ / ∞ |
| Marketing | ∞ / ∞ | ∞ / ∞ | ∞ / ∞ | ∞ / ∞ |
| Contratações | 78,68 / ∞ | 5,45 / 9,37 | ∞ / ∞ | ∞ / ∞ |
| Academia | 270,02 / ∞ | 16,00 / 20,00 | ∞ / ∞ | ∞ / ∞ |
| Parcelas | 12,28 / 26,08 | 1,60 / 2,24 | 305,56 / 834,12 | 151,97 / 74,24 |
| Multas | 13,57 / 76,47 | 1,33 / 2,32 | ∞ / ∞ | 101,01 / 48,46 |
| Juros | 130,77 / 283,78 | 18,50 / 29,43 | 3.570,81 / 3.677,30 | 1.433,24 / 866,44 |
| US$ uniforme | 583.240 / 1.458.100 | 37.500 / 60.000 | 40.672.556 / 29.719.506 | 6.611.709 / 5.139.392 |

### Como interpretar os limiares

**Participação.** Há 754 e 715 temporadas com ≥22 GPs em 1.600 por mundo. Para garantir mediana ≥22 por maioria estrita, faltam 47 e 86. Entre os GPs sem largada e sem pneus pagos com bloqueio por caixa de viagem ou pneus, estimei E1 mais pneus de um carro menos o saldo pré-viagem. A tarifa é recalculada para o ano. Pressupus largada bem-sucedida e margem regulamentar suficiente. O máximo nesse recorte é 849 e 813 temporadas qualificadas.

A segunda coluna admite antecipar a compra normal do componente único de sessão quando havia caixa e teto. Reserva-se o preço integral como custo adicional de prever e levar a peça correta. Isso pressupõe previsão perfeita, espaço e entrega a tempo. Para cada equipe e ano, seleciona-se a alternativa mais barata por GP e somam-se os GPs mais baratos até 22. Divide-se pela rubrica daquele ano e toma-se o 47º ou 86º menor percentual necessário entre temporadas abaixo de 22. Não há evidência de que dinheiro adicional sozinho recupere uma falha em pista.

**Crises.** Houve 158 e 169 equipes-ano em crise, distribuídas em 81 e 85 anos. O modelo reconhece a crise aos 90 dias antes de liquidar obrigações. Em 28 casos já havia caixa no retrato de maior dívida vencida. Por isso usei como reserva preventiva conservadora o maior total bruto em aberto observado com atraso de pelo menos 90 dias por equipe-ano, assumindo disponibilidade antes do prazo. Mediana de US$ 2,88 milhões e P25–P75 de US$ 2,14–4,31 milhões. Para zero crise na Bronze toma-se o maior quociente entre reserva e rubrica. Nenhuma despesa isolada comporta esse corte. É uma estimativa de cobertura de pico, sem reconstruir fluxos diários ou atrasos sucessivos.

D26 considera os anos 5–100 e aceita até quatro das 42 equipes em crise. Para cada ano acima disso, selecionam-se os menores quocientes da Bronze até cobrir o excesso e depois o máximo entre anos. **Zerar os anos acima do limite global apenas pela Bronze é impossível na segunda semente**, mantendo os demais resultados. No ano 66, três Gold e duas Silver já excederam o limite, com zero Bronze. A última coluna cobre 12 anos no primeiro mundo e oito dos nove no segundo.

## Decisões abertas ao criador

- **HIST-02 do AUD-DOC-001.** Manter os prazos atuais ou autorizar uma compra emergencial de uma peça por GP. Definir se o limite é por equipe ou carro, sessão limite, preço, teto, montagem e desempate. Uma unidade sozinha não completa os 8.900 casos múltiplos. Nenhuma compra emergencial foi implementada.
- **Extras.** Manter a seleção atual ou estudar prioridade por desgaste previsto dentro da capacidade contratada. Levar apenas estoque existente alcançaria no máximo 413 conjuntos completos de sessão no retrato observado. Uma política de antecipação exigiria decidir também quando formar estoque.
- **Liquidez.** Manter o calendário ou avaliar reserva antecipada para vencimentos, distinguindo multa, amortização e juros. Decidir separadamente se a meta é zerar crises individuais ou apenas anos acima de 10% no conjunto das divisões.

## Rastreabilidade

[Dados originais](fase8/dados) · [Observação A0](trace_economy.py) · [Análise](economics.py) · [Resultados e retratos](fase9) · [Manifesto](SHA256SUMS).

Faltavam o saldo e as peças após cada tentativa frustrada e os vencidos no reconhecimento. Executei `python -B trace_economy.py` apenas em A0 nas duas sementes, sem alterar o estado do modelo. Os cinco CSVs por mundo coincidiram byte a byte após descompressão com a fase 8. O [log](fase9/reproducao.log) também imprime a comparação legada com 40d95be, anterior à D40. Os campos monetários brutos estão em centavos nominais. Os arquivos extra usam semente, ano, equipe, GP e assento como chave.

Para refazer as tabelas basta `python -B economics.py` com os arquivos publicados. [Conciliação](fase9/analise.log) das receitas, despesas e atrasos, chaves e tipos das 48.513 ausências, GPs sem largada e registros de crise. [Testes locais](fase9/testes.log). Não houve rodada integral, mudança do modelo ou de parâmetros.
