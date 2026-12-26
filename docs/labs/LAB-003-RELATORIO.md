# LAB-003 — Balanceamento econômico experimental

A segunda rodada está documentada no fim deste relatório. Os resultados, gráficos e CSVs da primeira rodada foram preservados integralmente para comparação.

Execução em 7 de dezembro de 2026 a partir da `main` `f5d7b13352fa63e5e2623bd9a77bd230f449146e`, com [CI da base aprovado](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/47814048671). A implementação e as evidências estão em [tests/experiments/economic_balance](../../tests/experiments/economic_balance/). F2000 e F1000 são cenários financeiros isolados, com a infraestrutura mínima da categoria comprada com o contrato selecionado.

## Fontes e tratamento contábil

- O leitor oficial do DEV-004 fornece as três categorias, as cinco referências por categoria e as cinco identidades com oferta inicial, as 14 instalações, níveis e reputação inicial. Salários, patrocínios de referência, transmissão, prêmios e operação por GP vêm das tabelas aprovadas do GDD, pois ainda estão fora dos catálogos DEV-004. [Catálogos](../CATALOGOS.md) · [GDD](../GDD-CONSOLIDADO.md)
- O modelo usa inflação anual de 3% com valores contratuais fixos até o vencimento, transmissão no início do ano, premiação nos 24 GPs e acerto de construtores e investidor no último dia da temporada. Cada patrocínio usa um dos sete espaços e gera receita somente se houver contrato. Receita de crédito é garantia contratual no ano, incluindo transmissão, patrocínio assinado e aporte contratado. Empréstimos e prêmios ficam fora da projeção.
- A dívida agregada inclui principal a vencer e principal vencido ainda em aberto. A anuidade de 12, 24 ou 36 meses usa a soma de fatores de desconto a 1% ao mês, calculados em ponto fixo de oito casas. Juros mensais são calculados sobre o principal em aberto. A última parcela liquida o residual dos arredondamentos. A quitação antecipada paga o principal restante e interrompe juros futuros. O principal do empréstimo entra como financiamento, e juros entram como despesa.
- As despesas de engenharia, fabricação, operação esportiva e projetos consomem o teto ao vencer. O orçamento opcional respeita o teto depois da reserva de obrigações, o caixa e o colchão da estratégia. Pilotos, administrativo, comercial, manutenção e obras ficam fora do teto. A margem do teto é reiniciada em janeiro e o caixa passa integralmente para a próxima temporada.
- A construção inicial paga todos os níveis mínimos obrigatórios, que entram em serviço imediatamente no cenário. Projeto de instalação opcional é pago no início, pelos percentuais e prazos do catálogo. O nível antigo opera durante a obra. Patrimônio é registrado como desembolso histórico em instalações, incluindo obras pagas em andamento.
- Dinheiro no modelo e nos CSVs é inteiro int64 em centavos. A aritmética de domínio usa `Money` e `Int64`. A política de laboratório é arredondar para o centavo mais próximo com empate afastado de zero, truncar o limite de crédito para baixo e acertar a parcela mensal de patrocínio residual em dezembro. [Decisões 029A, 029B e 031A](../REGISTRO-DE-DECISOES.md) · [Contratos técnicos](../CONTRATOS-TECNICOS.md) · [Arquitetura](../ARQUITETURA-TECNICA.md)

## Hipóteses configuráveis

As hipóteses são explícitas em [hypotheses.gd](../../tests/experiments/economic_balance/hypotheses.gd). As regras aprovadas e os dados experimentais têm origens distintas.

| Estratégia de teste | Faixa salarial | Efeito no escore esportivo | Projeto como % do teto | Colchão mensal | Prazo preferido |
| --- | ---: | ---: | ---: | ---: | ---: |
| Inexperiente | 3ª | −24 | 17% | 1 | 36 meses |
| Conservadora | 1ª | −8 | 6% | 5 | 24 meses |
| Intermediária | 2ª | 0 | 12% | 3 | 24 meses |
| Experiente | 3ª | +12 | 16% | 3 | 12 meses |
| Especialista | 4ª | +22 | 22% | 4 | 12 meses |

- A admissão de uma proposta em espaço livre usa probabilidade-base de 45% por ano, duração equiprovável de 1–5 anos e frequência mensal/anual equiprovável. O valor da proposta usa a referência indexada e o multiplicador comercial aprovado `0,75 + 0,005 × reputação`. A seleção de propostas é uma hipótese.
- A oferta inicial de cada trajetória é o contrato escolhido, com pagamento integral no início da primeira temporada. O cenário-base supõe contratos de três temporadas com aporte anual fixo. Na renovação, há chance de 85% de nova oferta do mesmo perfil, com valor de referência indexado e ajustado pelo multiplicador comercial. Uma tentativa malsucedida deixa a temporada sem aporte. A identidade registrada é a da oferta inicial. O laboratório usa apenas o efeito reputacional aprovado da meta anual do investidor para representar a reputação.
- Folha em contratos hipotéticos de dois anos. Por nível mínimo, dois técnicos, três mecânicos, um engenheiro de corrida, dois administrativos e um comercial. Salário de cada um dos dois pilotos é US$ 12 mil/mês no primeiro contrato, hipótese de teste. O centro de pesquisa aerodinâmica pode subir até nível 3 com 1–4 engenheiros por estratégia. O calendário sintético usa mês civil sem bissexto, folha no dia 1, GPs de março a dezembro em datas fixas, projeto em fevereiro e obra opcional em maio.
- O esporte sintético combina escore-base 50, deslocamento da estratégia e choque uniforme discreto em ±25 para a posição de construtores. As posições dos dois pilotos por GP são sorteadas em torno dessa posição, com dispersões discretas distintas e sem empate interno. Cada trajetória simula uma equipe isolada. O vínculo entre gasto e performance, os custos de componentes e pilotos além das aproximações acima e a economia de adversários exigem estudos separados.
- O crédito opcional cobre apenas a lacuna do projeto. A triagem experimental exige reputação ≥ 5 e limita a soma das parcelas a 25% da receita contratual anual distribuída por 12 meses. A estratégia inexperiente mantém a amortização contratada. As demais podem antecipar parcelas futuras em dezembro se houver caixa acima do colchão.
- Em atraso, a fila liquida compromissos do mais antigo ao mais recente, com pagamento parcial e saldo de caixa mínimo zero. O ponto de expiração é o dia do primeiro vencimento em aberto mais 90 dias corridos. No próprio dia, as receitas previstas podem liquidar a fila antes da verificação. O modelo encerra a trajetória para fins estatísticos aos 90 dias. Transições, processos pós-insolvência, reestruturação e venda de ativos ficam fora deste cenário isolado.
- Preços, salários de referência e novas ofertas usam o índice anual. O cenário-base fixa transmissão e premiações em valores nominais e uma sensibilidade indexa essas receitas. Vendas, cancelamentos de obras, estoque, rescisões e caixa de promoção ficam fora deste recorte. Não há injeção de caixa com origem diferente de contratos, prêmios, transmissão ou empréstimos.

## Desenho e reprodução

150 trajetórias-base, com duas sementes por célula de categoria × investidor × estratégia. Cada trajetória segue até 100 temporadas ou expiração e fornece checkpoints pareados de 1, 5, 10, 30 e 100. Cada sensibilidade repete as mesmas 150 sementes até o ano 10. O choque comercial combinado também tem checkpoint de 30 temporadas. O RNG `pm48271-v1` usa fluxos esportivo e comercial separados e posições fixas de sorteio por temporada e espaço de patrocínio. A amostra de duas sementes por célula limita inferências estatísticas.

Godot `4.7.2.stable.official.ed1daf0bf`, Linux 6.18.64 x86-64, AMD EPYC 9V74. Da raiz do repositório:

```sh
lab=tests/experiments/economic_balance
mkdir -p /tmp/lab003-dados
godot --headless --path . --script "$lab/run_lab.gd"
godot --headless --path . --script "$lab/run_lab.gd" -- --run /tmp/lab003-dados
python3 "$lab/summarize.py" /tmp/lab003-dados /tmp/lab003-dados
```

Os CSVs versionados usam gzip. `gzip -dc ARQUIVO.csv.gz` devolve o CSV original. O gráfico usa apenas Python e a biblioteca padrão. O gerador também aceita a pasta de evidências comprimidas como entrada.

## Evidências

- [Testes automatizados](../../tests/experiments/economic_balance/evidence/testes.log) · [Execução da bateria](../../tests/experiments/economic_balance/evidence/execucao.log) · [Conferência e tabelas](../../tests/experiments/economic_balance/evidence/analise.log) · [Reexecução e SHA-256 dos CSVs](../../tests/experiments/economic_balance/evidence/replay.log)
- [CSV bruto mensal da base](../../tests/experiments/economic_balance/evidence/monthly.csv.gz) · [CSV bruto anual de todos os cenários](../../tests/experiments/economic_balance/evidence/annual.csv.gz) · [CSV bruto de checkpoints](../../tests/experiments/economic_balance/evidence/checkpoints.csv.gz)
- [Gráfico de caixa por categoria](../../tests/experiments/economic_balance/evidence/caixa_por_categoria.svg) · [Gráfico de sensibilidade F3000](../../tests/experiments/economic_balance/evidence/sensibilidade_f3000.svg)

Nas linhas mensais e anuais, `opening_cash`, `cash`, `debt`, `overdue`, `facility_assets`, capacidades de investimento e consumos/reservas de teto são posições. As colunas de receita, despesa, pagamentos e principal são fluxos do período. `paid` inclui todo pagamento de obrigação, inclusive principal. `year/month/day` localizam o corte. A posição de construtores é registrada apenas ao concluir o ano. `goal_state` vale 1 para meta cumprida, −1 para meta descumprida e 0 até a avaliação ou na ausência de contrato. `expired_day` é −1 até a expiração. Nos checkpoints posteriores à expiração, mantém-se o último estado. Valores de caixa são nominais.

## Resultados históricos do cenário-base (rodada 1)

Foram concluídas 1.050 trajetórias experimentais em 96,7 s de processamento e escrita. A análise conferiu 180.000 registros mensais da base, 25.203 registros anuais e 1.800 checkpoints. Conferiu também conservação de caixa, principal e obrigações por período, compatibilidade dos totais mensais com os anuais e respeito ao teto com reserva. Os 7 testes automatizados passaram com 475 asserções. Uma segunda execução produziu os três CSVs idênticos byte a byte no mesmo ambiente.

As 150 trajetórias-base chegaram a 100 temporadas em situação regular. Todas permaneceram sem empréstimo. O maior consumo observado do teto foi 35,72%. O caixa acumula porque aportes e gastos opcionais seguem as hipóteses do cenário, com contratos repetidos e sem obrigação de reinvestir o excedente. A coluna do ano 100 mostra montantes nominais e incorpora 99 reajustes do índice. É um teste de trajetória longa e aritmética, com valor limitado para estimar patrimônio real futuro.

| Horizonte | Caixa mediano F3000 | F2000 | F1000 |
| ---: | ---: | ---: | ---: |
| 1 | 12,89 | 45,15 | 138,60 |
| 5 | 75,67 | 236,00 | 737,89 |
| 10 | 151,25 | 495,16 | 1.445,52 |
| 30 | 586,65 | 1.963,75 | 5.608,61 |
| 100 | 5.976,42 | 21.314,56 | 58.560,62 |

Valores em US$ milhões nominais, 50 trajetórias por categoria. No ano 10, o patrimônio mediano ao custo histórico foi de US$ 2,39 mi, 3,44 mi e 4,84 mi. A capacidade mediana de investimento regulado declarada no fechamento foi de US$ 23,96 mi, 73,42 mi e 198,04 mi. Essa capacidade usa a margem remanescente do período e a reserva de caixa. O teto entra em novo ciclo em janeiro.

### Comparação dos cinco investidores

Cada perfil tem dez trajetórias por categoria na base. Os valores abaixo são medianas de caixa no ano 10 em US$ milhões nominais. Metas somam avaliações das três categorias nos dez anos, incluindo somente temporadas com contrato ativo.

| Perfil e identidade inicial | F3000 | F2000 | F1000 | Metas cumpridas / avaliadas |
| --- | ---: | ---: | ---: | ---: |
| Conservador · Arvenor Capital | 121,03 | 441,81 | 1.296,76 | 255 / 289 |
| Moderado · Velmora Participações | 167,16 | 534,68 | 1.514,61 | 189 / 288 |
| Competitivo · Torvian Ventures | 161,99 | 502,62 | 1.616,98 | 87 / 283 |
| Ambicioso · Naverix Investimentos | 153,60 | 505,95 | 1.467,61 | 27 / 284 |
| Elite · Orvantis Capital | 151,25 | 590,24 | 1.545,25 | 5 / 283 |

Os cinco perfis permanecem solventes no cenário-base. O Elite lidera o caixa mediano na F2000 com 5 metas cumpridas em 283 avaliações conjuntas. Na F3000 o maior caixa mediano foi do Moderado, e na F1000 foi do Competitivo. O perfil Conservador cumpre mais metas, embora receba a menor referência de aporte. A posição de construtores sintética afeta multas e prêmio e é sensível à distribuição de habilidade e choque escolhida.

### Comparação das estratégias

No ano 10, o caixa mediano abaixo é o da F3000, em US$ milhões. Metas e expirações agregam as três categorias. Cada estratégia tem 30 trajetórias.

| Estratégia | Caixa mediano na base | Metas na base | Expirações no choque comercial |
| --- | ---: | ---: | ---: |
| Inexperiente | 80,06 | 44 / 286 | 26 / 30 |
| Conservadora | 149,07 | 81 / 286 | 0 / 30 |
| Intermediária | 152,92 | 122 / 282 | 0 / 30 |
| Experiente | 167,46 | 137 / 284 | 0 / 30 |
| Especialista | 164,71 | 179 / 289 | 3 / 30 |

## Sensibilidade e insolvência históricas (rodada 1)

Medianas da **diferença pareada de caixa** no ano 10 em US$ milhões nominais. Cada célula compara 50 sementes com as correspondentes da base. O choque combinado usa ausência de patrocínios e de novas ofertas de investidor depois do contrato inicial.

| Alteração experimental | F3000 | F2000 | F1000 | Expiraram em 90 dias até o ano 10 |
| --- | ---: | ---: | ---: | ---: |
| Zero patrocínio | −40,38 | −123,66 | −350,67 | 0 / 150 |
| Probabilidade de renovar reduzida de 85% para 45% | −23,29 | −76,99 | −171,97 | 0 / 150 |
| Valor de novas ofertas reduzido a 35% | −60,84 | −179,60 | −485,13 | 0 / 150 |
| Projetos 75% mais caros antes dos limitadores | −34,39 | −103,17 | −275,13 | 0 / 150 |
| Indexação de transmissão e prêmios | +6,85 | +21,86 | +66,90 | 0 / 150 |
| Choque comercial combinado | −131,79 | −398,13 | −1.085,26 | 29 / 150 |

No choque, as expirações até o ano 10 foram 13/50 na F3000, 10/50 na F2000 e 6/50 na F1000. No ano 30, chegaram a 50/50, 50/50 e 41/50. Os máximos de obrigações vencidas no checkpoint de 30 anos foram US$ 1,81 mi, 4,68 mi e 11,89 mi, respectivamente. A fotografia terminal é mantida após o encerramento, inclusive quando há principal em aberto.

O choque exercitou crédito em 25 trajetórias, com os três prazos representados pelas estratégias. Houve US$ 42,45 mi em principal captado, US$ 2,49 mi em juros incorridos e US$ 1,40 mi em juros pagos no conjunto. A transmissão e os prêmios permanecem no choque. A deterioração emerge da perda combinada de receitas contratuais com custos crescentes, compromissos e financiamento limitado à receita elegível. Esses resultados dependem da severidade e da permanência do choque e não estabelecem desequilíbrio definitivo.

## Recomendações para avaliação

1. Definir duração, recorrência, elegibilidade e distribuição das ofertas futuras de investimento antes de calibrar preços. A diminuição do valor de novas ofertas moveu mais caixa que a perda isolada de patrocínio ou a redução isolada da probabilidade de renovação.
2. Calibrar uma cesta operacional representativa por categoria, incluindo componentes e piloto, e medir caixa livre depois de compromissos anuais. O uso observado do teto no cenário-base indica baixa pressão neste recorte. A margem potencial de expansão depende das despesas ainda ausentes.
3. Reavaliar o cumprimento de metas depois de relacionar gastos, qualidade e resultados esportivos. O efeito sintético da estratégia é direto no escore. Avaliar estratégia de custos e qualidade esportiva em fatores independentes.
4. Modelar frequência e duração de choques comerciais plausíveis, saídas ao fim de contratos, capacidade bancária, quitação e caminhos de recuperação. Avaliar também reestruturação nas categorias superiores, sem usar as expirações do laboratório como previsão de rebaixamento.

## Segunda rodada de auditoria

O [parecer da primeira rodada](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/13#issuecomment-7487165401) foi emitido sobre `e50ddfdcf94b137aa345c5098debf81defecdfcd`, criado da base `f5d7b13`. A base atual do PR é `9d0a78a421918d72885ea868a2e5f50331099d15`. A diferença entre as bases contém somente a especificação documental do DEV-005. A validação econômica usou Godot 4.7.2 estável no Linux x86-64 em AMD EPYC 9V74. O [CI final](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/13/checks) executa a regressão padrão. O LAB específico roda pelos comandos abaixo.

### C01 — Integridade contábil e limites

A liquidação calcula e verifica os acumulados do período antes de alterar caixa, fila ou principal. O teste paga `INT64_MAX`, recebe um centavo em outra rubrica e tenta uma segunda liquidação. Ela devolve `OVERFLOW` com o centavo ainda em caixa e a segunda obrigação intacta. Crédito, registro da obrigação e a criação de empréstimo devolvem falhas explícitas. A trajetória interrompe a bateria em erro contábil. A bateria escreve em arquivos temporários e os publica após as verificações, incluindo erros de execução no Godot. O teste da bateria injeta configuração inválida e comprova saída 1 sem CSV final.

O domínio do laboratório é fechado aos dados validados do catálogo atual com campo monetário atômico de até 25 bilhões de centavos, cinco políticas declaradas, 100 temporadas, sementes que comportam o deslocamento do segundo fluxo e hipóteses com tipo e faixa definidos em código. Probabilidades ficam entre 0 e 100, prazos de contrato entre 1 e 5, custo opcional em até 200% da referência, demanda em até 95% do teto e os níveis da obra hipotética em até 3. O limite de principal por contrato é de 1 trilhão de centavos.

Para a prova dos intermediários, o maior índice até o ano 100 é inferior a 20 milhões na escala de 1 milhão. O campo monetário atômico multiplicado por esse índice fica abaixo de `5 × 10^17`. O maior multiplicador de nível aplicado a um custo de construção no cenário é 100%, pois os únicos níveis construídos são 1–3. O maior teto anual indexado fica abaixo de `4 × 10^11` centavos. Demanda de projeto e cesta é calculada com denominador de 10.000 e permanece abaixo de dois tetos por ano. Pelas tabelas reais, o total anual de aporte, bônus, patrocínios, transmissão e prêmios fica abaixo de `2 × 10^12`; há no máximo quatro originações no mês de projeto, cada uma limitada pelo menor entre 30% anual agregado e a lacuna do gasto. Mesmo usando `6 × 10^12` como limite conservador de entradas por temporada, o caixa e os acumulados em 100 temporadas ficam abaixo de `6 × 10^14`. O cálculo de caixa real decompõe quociente e resto antes de multiplicar por 1 milhão. Na anuidade, o resto é inferior a 36 vezes a escala de `10^8`, e o produto correspondente fica abaixo de `3,6 × 10^17`. A verificação de proporções emite erro de execução se alguma hipótese escapar desses limites.

O analista recusa `python -O` e confere continuidade dos períodos, conservação de caixa, dívida e obrigações, limite do teto, identidade e unicidade dos checkpoints, cobertura da matriz pareada e correspondência dos checkpoints com o ano concluído ou terminal. O CSV de grupos expõe caixa nominal e real, pico de teto, bloqueios, dívida e expiração por categoria, investidor e estratégia.

### C02 — Reservas, obras e arredondamento

A contratação passa a recalcular o colchão incluindo as novas parcelas, e a liquidação antecipada libera apenas serviço já eliminado. Cada gasto opcional atualiza a margem antes do próximo. Uma obra opcional precisa cobrir preço e aumento no colchão de manutenção e folha. A compra inicial verifica o total das quatro instalações antes de começar, com o aporte disponível antes da transmissão. Uma obra só entra no patrimônio após o pagamento integral. O teste combina gasto regulado, uma segunda despesa e uma obra no mesmo mês.

O prazo de recuperação continua contando a idade da **obrigação mais antiga ainda aberta**. Assim, quitar a mais antiga e manter outra aberta pode deslocar a data-limite. Um relógio contínuo de inadimplência seria outra hipótese a avaliar. Na premiação linear, o empate de meio centavo arredonda o valor final para cima, o que equivale a somar o acréscimo arredondado ao prêmio mínimo. O teste cobre o meio centavo e as duas extremidades.

### C03 — Sensibilidade de custos

Os cenários de 60%, 80% e 95% são **metas de demanda regulada** para o ano. O motor subtrai o consumo incorrido e a reserva compulsória antes de pedir despesas opcionais. Caixa, novas parcelas e teto podem bloquear parte dessa demanda. A cesta isolada pede componentes (12% do teto), folha adicional de engenharia/operação (5%) e serviços externos (3%) como despesas opcionais e reguladas. A cesta integra a meta no cenário de 95% com choque. A variante sem renovação encerra os aportes depois da oferta inicial e mantém as demais hipóteses-base. O choque combinado une demanda de 95%, cesta e ausência de patrocínios ou novas ofertas de investidor. Cada comparação usa 150 trajetórias pareadas no ano 10.

O caixa real usa o próprio índice da trajetória, com poder de compra do ano 1. No checkpoint de uma trajetória expirada, nominal e real ficam congelados no ano alcançado. A coluna `peak_cap_bp` mede o maior consumo efetivo até o checkpoint, em pontos-base. `cumulative_blocked` soma despesa opcional solicitada e recusada, tanto por margem regulamentar quanto por caixa. A análise usa a mediana de diferenças pareadas e agrupa dívida e expirações sem assumir que os grupos esgotaram todos os cenários plausíveis.

### Reprodução e arquivos

```sh
lab=tests/experiments/economic_balance
mkdir -p /tmp/lab003-rodada2
godot --headless --path . --script "$lab/run_lab.gd"
godot --headless --path . --script "$lab/run_lab.gd" -- --run /tmp/lab003-rodada2
python3 "$lab/summarize.py" /tmp/lab003-rodada2 /tmp/lab003-rodada2
```

- [Testes da rodada 2](../../tests/experiments/economic_balance/evidence/rodada2/testes.log) · [Bateria rejeitada](../../tests/experiments/economic_balance/evidence/rodada2/bateria-rejeitada.log) · [Execução](../../tests/experiments/economic_balance/evidence/rodada2/execucao.log) · [Replay e hashes](../../tests/experiments/economic_balance/evidence/rodada2/replay.log)
- [Mensal base](../../tests/experiments/economic_balance/evidence/rodada2/monthly.csv.gz) · [Anual completo](../../tests/experiments/economic_balance/evidence/rodada2/annual.csv.gz) · [Checkpoints](../../tests/experiments/economic_balance/evidence/rodada2/checkpoints.csv.gz) · [Resumo por grupo](../../tests/experiments/economic_balance/evidence/rodada2/grupos.csv) · [Análise](../../tests/experiments/economic_balance/evidence/rodada2/analise.log)
- [Caixa nominal](../../tests/experiments/economic_balance/evidence/rodada2/caixa_por_categoria.svg) · [Caixa real](../../tests/experiments/economic_balance/evidence/rodada2/caixa_real.svg) · [Sensibilidade F3000](../../tests/experiments/economic_balance/evidence/rodada2/sensibilidade_f3000.svg)

### Resultados medidos da rodada 2

A bateria registrou **1.950 trajetórias**, 180.000 meses, 31.655 anos completos ou parciais e 2.700 checkpoints. Foram 157,5 s de processamento e escrita no ambiente descrito, com uma segunda execução concorrente para o replay. Os três CSVs brutos coincidiram byte a byte. **11 testes e 501 asserções** passaram no Godot. O [teste negativo do analista](../../tests/experiments/economic_balance/evidence/rodada2/analista-rejeitado.log) confirmou saída 1 para modo otimizado e para checkpoint duplicado, com diretório de resultados vazio.

As 150 trajetórias-base chegaram ao ano 100 sem dívida ou expiração, com pico de consumo efetivo de 35,72%. Os resultados nominais da base coincidem com os da rodada 1. A tabela mostra o caixa mediano nominal / real em milhões de dólares.

| Ano | F3000 | F2000 | F1000 |
| ---: | ---: | ---: | ---: |
| 1 | 12,89 / 12,89 | 45,15 / 45,15 | 138,60 / 138,60 |
| 5 | 75,67 / 67,24 | 236,00 / 209,68 | 737,89 / 655,60 |
| 10 | 151,25 / 115,92 | 495,16 / 379,50 | 1.445,52 / 1.107,87 |
| 30 | 586,65 / 248,94 | 1.963,75 / 833,31 | 5.608,61 / 2.379,99 |
| 100 | 5.976,42 / 320,30 | 21.314,56 / 1.142,33 | 58.560,62 / 3.138,49 |

| Cenário no ano 10 | Caixa F3000 nominal / real (US$ mi) | Mediana do pico do teto F3000 | Bloqueado acumulado mediano F3000 (US$ mi) | Trajetórias com empréstimo / 150 | Expirações F3000 / F2000 / F1000 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Base | 151,25 / 115,92 | 26,65% | 0,00 | 0 | 0 / 0 / 0 |
| Demanda 60% | 37,34 / 28,62 | 60,56% | 0,00 | 27 | 13 / 5 / 4 |
| Demanda 80% | 0,00 / 0,00 | 80,39% | 0,30 | 55 | 33 / 27 / 20 |
| Demanda 95% | 0,00 / 0,00 | 94,89% | 3,77 | 78 | 43 / 37 / 30 |
| Cesta adicional | 93,93 / 71,99 | 46,65% | 0,00 | 1 | 0 / 0 / 0 |
| Sem renovação de aporte | 55,18 / 42,29 | 26,65% | 0,00 | 0 | 0 / 0 / 0 |
| Comercial e custos altos | 0,00 / 0,00 | 91,08% | 5,86 | 94 | 50 / 50 / 48 |

Cada categoria tem 50 trajetórias por cenário. O pico efetivo pode superar a demanda alvo se a folha ou a manutenção de reserva mudar depois do mês de projeto. O teto regulamentar continua valendo integralmente. No cenário de demanda de 95%, o principal captado nas três categorias somou US$ 1.336,12 mi. No choque com custos altos, somou US$ 1.070,70 mi. A ausência isolada de renovação do aporte derrubou o caixa real mediano da F3000 de US$ 115,92 mi para US$ 42,29 mi, com os patrocínios ainda possíveis. O choque comercial original preservou 29 expirações até o ano 10 e 141 até o ano 30. A correção do colchão atua onde há crédito ou novas obrigações opcionais; a comparação de fluxos completos permanece disponível nos CSVs de ambas as rodadas.

| Investidor | Caixa base nominal / real no ano 10 (US$ mi, três categorias) | Expirações na base / 30 | Expirações no choque com custos / 30 | Dívida máxima no choque com custos (US$ mi) |
| --- | ---: | ---: | ---: | ---: |
| Conservador | 441,81 / 338,61 | 0 | 30 | 28,13 |
| Moderado | 534,68 / 409,78 | 0 | 30 | 39,85 |
| Competitivo | 502,62 / 385,22 | 0 | 30 | 14,62 |
| Ambicioso | 505,95 / 387,77 | 0 | 29 | 40,53 |
| Elite | 590,24 / 452,37 | 0 | 29 | 0,21 |

A comparação de investidores combina dez trajetórias por categoria e perfil. A dívida máxima é o saldo em aberto no checkpoint, não o total de empréstimos concedidos. O CSV por grupo detalha também os resultados por estratégia. O contraste entre base e choque mostra que a sustentabilidade depende da recorrência de receitas e da escala do gasto opcional. Para a próxima avaliação econômica, usar cestas calibradas por categoria e testar intervalos mais estreitos entre demanda de 60% e 80% com mais sementes por célula. Os níveis de demanda, custos adicionais e multiplicadores desta rodada são hipóteses de teste.
