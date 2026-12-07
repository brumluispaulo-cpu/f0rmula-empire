# LAB-004 — Administração experimental das equipes adversárias

Base inicial da branch `lab/004-team-ai`: `9d0a78a421918d72885ea868a2e5f50331099d15` com [CI aprovado](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/47852908731). Implementação isolada em [tests/experiments/team_ai](../../tests/experiments/team_ai/).

Referências normativas: [GDD consolidado](../GDD-CONSOLIDADO.md), [F1000-025.01–32 e 031A no Registro de Decisões](../REGISTRO-DE-DECISOES.md), [Arquitetura](../ARQUITETURA-TECNICA.md), [Contratos](../CONTRATOS-TECNICOS.md) e [Catálogos](../CATALOGOS.md). O [relatório do LAB-003](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/9328941581733931ca81aec405ddf4cd8aab3588/docs/labs/LAB-003-RELATORIO.md) e o [parecer final](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/13#issuecomment-7487480374) orientaram a verificação de caixa e teto, a reserva após crédito, a separação entre custos aprovados e cenários e a exigência de diretório de evidências vazio. Os laboratórios anteriores seguem em suas branches.

## Modelo

- Os grids têm 16, 14 e 12 posições. Na categoria ativa, uma posição pública sintética ocupa a vaga do jogador. Cada mundo tem 41 adversárias com IDs estáveis e históricos anuais de posição, títulos, perfil e pilotos. A categoria ativa alterna entre os mundos. O modelo esportivo é estatístico nas três categorias para isolar a administração. A vaga do jogador deriva do fluxo esportivo e a entrada do mundo rejeita campos fora de semente, cenário e categoria ativa.
- O orquestrador usa um fluxo RNG `pm48271-v1` para esporte e outro para mercado. Uma rodada de decisões por equipe ocorre no primeiro dia de cada mês. Obras, fabricação, folha, vencimentos, 24 GPs, encerramento anual e limiares de recuperação têm datas próprias. O laboratório usa um ano não bissexto e datas experimentais de GP entre março e dezembro. A classificação sintética usa pilotos contratados, tecnologia, ruído e o tratamento explicitamente selecionado de resultados fracos. Posicionar a vaga pública no grid afeta as posições como qualquer outra inscrição.
- A política recebe uma visão da própria equipe e candidatos públicos com estimativas. Um mercado compartilhado entre as três categorias recebe no máximo uma proposta por equipe e mês. O candidato escolhe pela oferta salarial, duração e reputação, com desempate estável pelo ID. A oferta vencedora é debitada no primeiro dia. A exclusividade é verificada em teste e no CSV. As candidaturas do jogador e as contratações com transferência entre equipes estão fora do protótipo.
- O leitor oficial fornece categorias, metas e capital de referência de investidores, instalações, níveis e reputação inicial. As tabelas do GDD fornecem prêmios, transmissão, operação de GP, salários de referência, academia, custos dos três componentes e consumo de materiais. Uma equipe começa com um contrato anual de investidor e paga integralmente a infraestrutura mínima. O caixa usa centavos; as proporções arredondam ao centavo mais próximo, com empate afastado de zero, e o limite de dívida arredonda para baixo.
- A folha de referência, manutenção e operações de GP são obrigatórias. Compras opcionais respeitam caixa após colchão e compromissos de fabricação e corrida. O teto reserva folha regulada e GPs futuros e inclui fabricação já comprometida. Custos de infraestrutura, folha não regulada e juros ficam fora. Despesas reguladas incorridas consomem o teto inclusive se ficarem em atraso. A barreira de sanidade de caixa é de 100 trilhões de centavos, separada do teto regulamentar, com crédito verificado em int64. A primeira execução longa encontrou uma barreira de teste anterior de 1 trilhão e foi descartada. A bateria publicada foi reiniciada após corrigir essa faixa. Valores de contratos de pessoal, investidores e patrocínios ficam fixos durante sua vigência; preços, referência de novas ofertas e teto sobem 3% ao ano. Premiações e transmissão usam a tabela nominal, como hipótese do LAB.
- Obras pagas antecipadamente só liberam capacidade na conclusão. O laboratório desenvolve asa dianteira, asa traseira e assoalho individualmente. Cada projeto tem ID, prazo, versão do componente, exigência de engenheiro e reserva de fábrica e caixa. Ao iniciar fabricação, compra e consome a quantidade regulamentar de material de classe baixa. As unidades e a produção são agregadas, com máximo de 145 vagas por nível de almoxarifado e limite fabril e de engenharia. Uma unidade fabricada avança a versão do próprio componente e um indicador sintético de tecnologia.
- A academia financia jovens de 16 a 23 anos, dentro do nível e do máximo regulamentar, e cobra o valor mensal de referência. A evolução é sintética e limitada pelo potencial. Aos 24 anos, o jovem entra no mercado público com preferência para sua academia. Contratos de piloto e engenheiro duram de um a três anos neste experimento. A folha básica de técnico, engenheiro de corrida, administrativo e instrutor quando aplicável representa postos agregados com referência renovada anualmente.
- Há um investidor ativo por equipe e até sete espaços de patrocínio. Propostas anuais surgem por hipótese do cenário. Patrocínios aceitos pagam mensalmente e permanecem até expirar. Metas, bônus e multas do investidor seguem as tabelas aprovadas. O crédito de 12 meses usa 1% ao mês com saldo agregado no limite de 30% da receita garantida e teste experimental de serviço da dívida. Ao completar 90 dias com a obrigação mais antiga em aberto, a equipe entra em supervisão. O plano reduz gastos e pode vender ativo opcional ocioso pela regra de 60% indexada e negociar prazo de 24 meses uma vez, com principal preservado. Receitas contratuais, prêmios, venda e crédito elegível são as fontes de liquidez. A regularização encerra o regime sem substituir a equipe.

## Perfis administrativos e hipóteses

Cada perfil tem parâmetros configuráveis em [inputs.gd](../../tests/experiments/team_ai/inputs.gd). Investidores usam referências próprias do catálogo. A entrada na supervisão prioriza política conservadora. Dois anos abaixo da meta podem mudar a estratégia na abertura do ano. A recuperação com liquidez pode devolver a equipe ao perfil equilibrado.

| Perfil | Primeiras prioridades candidatas | Colchão em meses | Oferta salarial sobre referência | Contrato |
| --- | --- | ---: | ---: | ---: |
| Inovadora | Centro de pesquisa, projeto, fábrica | 2 | 115% | 2 anos |
| Conservadora | Fábrica, centro de pesquisa, projeto | 5 | 100% | 1 ano |
| Agressiva | Projeto, centro de pesquisa, fábrica | 1 | 130% | 2 anos |
| Formadora | Jovem, academia, centro de pesquisa | 3 | 105% | 3 anos |
| Comercial | Patrocínio com maior chance, pesquisa, academia | 4 | 120% | 2 anos |
| Equilibrada | Rotação entre projetos, jovens e instalações | 3 | 110% | 2 anos |

Se faltar orçamento, limite de teto, espaço, profissional ou capacidade, o registro explica a recusa. A execução aceita uma ação de expansão por mês após percorrer prioridades, além de ações contratuais do mercado. A recuperação pode executar mais de uma medida no mesmo dia mensal. Ofertas de patrocínio têm janela trimestral com chances de 42% e 72% para o perfil comercial. A renovação anual do investidor usa chances de 50% e 74%, respectivamente. As avaliações sintéticas e os preços propostos usam o multiplicador comercial de reputação do GDD. O mercado disponibiliza três pilotos e três engenheiros por mês, além dos recém-graduados, por hipótese de escassez. As ofertas não assinadas saem da janela. Os centros de pesquisa, academia e fábrica têm limite experimental de nível 4 para limitar o espaço de decisões. As taxas de oferta, as prioridades e a resposta a resultados ruins são hipóteses.

## Cenários e reprodução

Cinco sementes por combinação de cinco cenários e quatro horizontes (1, 5, 10 e 30 temporadas). As 100 sementes são distintas e reproduzíveis. O cenário semelhante usa o mesmo perfil de investidor inicial e a mesma estrutura dentro de cada categoria. O desigual varia capital e meta conforme o catálogo. A perda de patrocínio suspende novas ofertas a partir do quarto ano e deixa os contratos atuais vencerem normalmente. A crise usa capital inicial conservador e indisponibilidade temporária de novas ofertas comerciais até o nono ano. O resultado fraco reduz o escore sintético de uma equipe identificada em cada categoria, independentemente da vaga do jogador.

Da raiz, com Godot 4.7.2:

```sh
lab=tests/experiments/team_ai
godot --headless --path . --script "$lab/run_lab.gd"
mkdir -p /tmp/lab004-dados
godot --headless --path . --script "$lab/run_lab.gd" -- --run /tmp/lab004-dados
python3 "$lab/analyze.py" /tmp/lab004-dados /tmp/lab004-dados
```

Use um diretório novo ou vazio. A escrita experimental é sequencial. Os CSVs brutos publicados estão comprimidos e podem ser lidos com `gzip -dc`. O analista usa a biblioteca padrão do Python e verifica conservação, teto com reserva, sequência de ciclos, grids, exclusividade de contratações, cadência e correspondência do histórico anual.

## Evidências

- [Testes automatizados](../../tests/experiments/team_ai/evidence/testes.log) · [Execução](../../tests/experiments/team_ai/evidence/execucao.log) · [Conferência e benchmark](../../tests/experiments/team_ai/evidence/analise.log)
- [Decisões individuais e motivos](../../tests/experiments/team_ai/evidence/decisions.csv.gz) · [Estados e recursos mensais](../../tests/experiments/team_ai/evidence/monthly.csv.gz) · [Histórico anual de equipes](../../tests/experiments/team_ai/evidence/history.csv.gz) · [Tempos por ciclo](../../tests/experiments/team_ai/evidence/timing.csv.gz)
- [Ações por perfil vigente](../../tests/experiments/team_ai/evidence/por_perfil.csv) · [Ações por cenário](../../tests/experiments/team_ai/evidence/por_cenario.csv) · [Evolução por perfil inicial](../../tests/experiments/team_ai/evidence/evolucao_perfil_inicial.csv) · [Gráfico de perfis](../../tests/experiments/team_ai/evidence/perfil_acoes.svg) · [Evolução financeira](../../tests/experiments/team_ai/evidence/caixa_por_cenario.svg) · [Evolução tecnológica](../../tests/experiments/team_ai/evidence/tecnologia_por_cenario.svg)

## Limites e recomendações

O estudo usa um único conjunto de hipóteses por cenário e cinco sementes por célula. As ações agrupadas por perfil vigente incluem equipes que mudaram de estratégia; a tabela por perfil inicial permite acompanhar as coortes. A reputação deste recorte responde às metas do investidor. Os resultados esportivos sintéticos servem para pressionar decisões, compromissos e receitas. O recorte técnico não cobre testes de pista, quotas e todas as propriedades de peças, gestão individual de estoque, todas as funções de pessoal, renovação jurídica modelada, tática de corrida, classificação completa de pilotos ou transições de categoria. Profissionais livres têm disponibilidade por janela e simulação de atributos agregada. A taxa de contratação depende diretamente da oferta de candidatos e da função de seleção testadas.

Antes de promover a IA à produção, especificar as regras de oferta e renovação, o orçamento de aquisição e o tratamento de pessoal em equipes insolventes. Validar a recuperação com obrigações contínuas, crédito e custos calibrados, e comparar decisões em sementes pareadas com o calendário e motor esportivo definitivos. Tratar os indicadores de tecnologia, caixa e supervisão como diagnósticos do protótipo.

## Resultados medidos

A bateria concluiu **100 mundos**, 13.800 ciclos mensais, 565.800 estados equipe-mês, 47.150 registros anuais e 3.582.598 decisões e eventos. Os cinco testes do laboratório passaram com 17.286 asserções. O teste de replay comparou o estado e o histórico integral de dois mundos de crise com as mesmas entradas públicas durante 30 temporadas. A regressão local existente passou com 220 testes e 3.333 asserções.

Houve 41.959 contratações, 509.736 recusas por concorrência de mercado, 52.076 projetos aceitos, 15.982 graduações e 13.898 mudanças de perfil. A falta de centro ou engenheiro bloqueou 396.953 tentativas de projeto. Houve 13 recusas de projeto por caixa já reservado. A contagem de recusas mede propostas por ciclo, inclusive tentativas repetidas, e não o número de equipes distintas.

No cenário de crise, 18 equipes-mundo entraram em supervisão e todas registraram pelo menos uma regularização. As 27 entradas e 27 saídas registradas incluem reincidências. Houve 857 créditos aceitos, 350 reestruturações aceitas e 203 vendas de ativos em todos os cenários. A identidade de cada adversária foi preservada até o fim de seu horizonte. Os resultados mostram o comportamento sob os contratos, custos e regras de escolha do laboratório.

| Perfil vigente | Equipes-mês | Projetos | Novos jovens | Patrocínios | Contratações | Investimento realizado (US$ mi) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Inovadora | 118.400 | 5.662 | 5.741 | 15.078 | 6.223 | 7.785,61 |
| Conservadora | 22.108 | 107 | 2.657 | 2.328 | 84 | 2.917,17 |
| Agressiva | 85.512 | 22.559 | 4.383 | 8.621 | 13.027 | 17.207,17 |
| Formadora | 27.942 | 1.460 | 2.968 | 2.837 | 953 | 3.873,86 |
| Comercial | 181.761 | 18.405 | 8.473 | 22.976 | 16.946 | 21.693,10 |
| Equilibrada | 130.077 | 3.883 | 6.138 | 17.057 | 4.726 | 6.177,94 |

A agressiva aceitou 26,38 projetos por 100 equipes-mês e a conservadora 0,48. A formadora aceitou cerca de 10,62 novos jovens por 100 equipes-mês. A conservadora registrou 12,02 novos jovens na mesma escala, em parte devido à baixa taxa de projetos e à seleção de equipes que migraram de perfil. Prioridade na política e frequência observada podem divergir quando a infraestrutura, o mercado ou a situação financeira mudam. Reduzir o contraste artificial entre metodologias de seleção de ofertas e avaliar mais sementes são passos para calibrar essa diversidade.

### Benchmark mensal

Godot `4.7.2.stable.official.ed1daf0bf`, Linux 6.18.64 x86-64, AMD EPYC 9V74, limite de ambiente de 2 CPUs e 8 GiB. O cronômetro monotônico cobre decisões, mercado, eventos esportivos e financeiros e escrita dos registros de decisão dentro do ciclo. A exportação de estados mensais, o histórico anual e a compressão ficam fora da medida. O benchmark ocorreu no ambiente do laboratório, com a execução do replay automatizado durante parte da bateria.

| Horizonte | Ciclos medidos | p50 | p95 | p99 | Máximo |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 300 | 22,821 ms | 28,682 ms | 31,577 ms | 41,985 ms |
| 5 | 1.500 | 21,036 ms | 30,921 ms | 37,644 ms | 57,110 ms |
| 10 | 3.000 | 21,462 ms | 26,656 ms | 32,589 ms | 74,150 ms |
| 30 | 9.000 | 22,622 ms | 28,818 ms | 35,679 ms | 79,395 ms |
