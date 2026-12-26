# SIM-ECO-004-IMPL · Relatório do piloto FEM-CDX

**Fase 2 concluída.** Os 957 casos da suíte independente passaram. A rodada integral permanece bloqueada até decisão do coordenador. Há falhas nas metas de saúde em A0, A1 e A2. Não foi feita calibração para compensá-las. A3 é apenas diagnóstico.

**Escopo** — revisão 1.4, commit documental `63f88574923304d14a6ae8b22d2ea4c50fe22c68`, base `1cff3aa8c739a1915582a625268d15b18a5e3f9a`, implementação `518caaef7fabf1087d450c251f5817ad7bf08891`. Cada braço tem 2 mundos × 100 temporadas × 42 equipes. Total de 33.600 linhas anuais. Apenas sementes 530001 e 530002. C0 permanece como referência histórica do §8, sem nova execução e sem inclusão nas inferências pareadas. Não houve rodada integral.

## D26 A · Verificações obrigatórias

O coordenador definiu duas correções no contrato. A D10 agora grava os três atributos comuns e os índices com uma casa decimal. Os físicos conservam a precisão natural. O ajuste de equilíbrio ocorre antes da variação por unidade. Se o arredondamento deslocar a média além de ±1,5%, o modelo aproxima da referência, um décimo por vez, o índice que mais contribui para esse excesso. A D11 agora devolve somente os incrementos, e o simulador soma os mínimos B1/S3/G5 às quatro instalações básicas.

| Verificação | Evidência |
|---|---|
| D01–D25 | [Testes locais](logs/contract.log) e [suíte independente com dados](logs/aceite99.log), com contagens por decisão. |
| Caixa e limites anuais | [Verificador](verify.py) sobre os CSVs completos. Caixa de abertura + entradas − saídas = caixa final, com continuidade anual, teto, grids, reputação e participação. [Análise adicional](diagnostics.py) de coerência do principal a vencer e das transições. |
| Igualdade | Mesma função de alocação para o orçamento do jogador e de uma cópia com ID distinto, com as mesmas entradas de decisão. Teste de decisão mensal e marcador único por mundo, braço e ano. O ID 0 permanece marcado após o evento de carreira. |
| Atributos, idade e contratos | Verificações na criação das unidades, no envelhecimento e no fechamento anual. [Amostra de abertura](logs/abertura.log) de 500 versões por categoria e semente, sem violação de ±1,5%. Soma dos incrementos igual à idade nos 84 casos iniciais. |
| Cadeia produtiva | O cálculo de capacidades lê as unidades instaladas. O teste de cadeia verifica que o projeto pronto e a unidade em montagem não alteram o carro antes da instalação. O teste de engenharia atua na margem de estimação. |
| Repetibilidade | [Conferência dos bytes e hashes](logs/verificacao.log) dos oito arquivos anuais e da visão financeira em duas execuções independentes. |

## Resultado principal

**Abertura sem insolvência, mas problemas de caixa recorrentes durante as temporadas.** Nos quatro braços e nas duas sementes não houve insolvência até o primeiro GP. Ao final do século, todas as 42 equipes de cada mundo tinham registrado ao menos uma insolvência. Em A0, a equipe do jogador atingiu o limite de 120 dias na temporada 10 da semente 530001 e na temporada 8 da 530002. O modelo registrou o fim da carreira Bronze e manteve a equipe como IA. Na T100 ocorreram respectivamente 3 e 5 insolvências, mas 30 equipes em cada mundo encerraram a temporada sem obrigações vencidas. Situação final e ocorrência anual medem fenômenos diferentes.

![Piloto por braço, média móvel de cinco temporadas e acesso acumulado](tables/trajetorias.png)

### D26 B por braço e mundo

| Braço | Semente | Pequenas em crise até T5 | Anos com mais de 10% das equipes em crise, T5–100 | Mediana de GPs Bronze | Bronze inicial que chegou à Gold | HHI Gold T51–100 | Campeãs | Maior perfil |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Meta | | ≤30% | 0 de 96 | ≥22 | 25–70% | ≤0,25 | ≥6 | ≤40% |
| A0 | 530001 | 4/6 | 80 | 14,5 | 12/16 | 0,1512 | 11 | 60% |
| A0 | 530002 | 2/6 | 81 | 14 | 12/16 | 0,1728 | 10 | 48% |
| A1 | 530001 | 5/6 | 93 | 13 | 4/16 | 0,1816 | 9 | 64% |
| A1 | 530002 | 3/6 | 93 | 13 | 7/16 | 0,1320 | 12 | 34% |
| A2 | 530001 | 3/6 | 87 | 14 | 12/16 | 0,1456 | 11 | 64% |
| A2 | 530002 | 2/6 | 80 | 14 | 13/16 | 0,1568 | 10 | 56% |
| A3 | 530001 | 4/6 | 73 | 14 | 12/16 | 0,1552 | 12 | 34% |
| A3 | 530002 | 3/6 | 84 | 14 | 14/16 | 0,1008 | 14 | 28% |

**Mercado.** Os oito pares braço/mundo ultrapassaram 1 contratação de funcionário e 0,3 de piloto por equipe nos três cortes (5, 30 e 100). Os mínimos observados foram 5,95 funcionários e 0,476 piloto por equipe. A parcela de ingressantes com potencial de mercado acima de 85 variou de 3,68% a 4,41%. O sorteio especial de 5% afeta atributos principais, sem garantir média ponderada acima de 85 em toda pessoa sorteada.

**Participação e caixa.** Na Bronze de A0, 2.557 das 3.200 observações anuais de equipe tiveram menos de 22 GPs. Nesse conjunto, 33,5% tiveram crise, com utilização mediana do teto de 42,5% e caixa real mediano de US$ 1,70 mi. Nas outras 643 observações houve 0,16% de crise, mediana de 73,3% de utilização do teto e saldo real mediano de US$ 7,15 mi. A diferença sugere investigar liquidez, disponibilidade de peças e folha, antes de atribuir a baixa participação ao teto. A perda de cotas por ausência pode agravar o problema. Os registros anuais não isolam a causa de cada ausência. Na T100, as medianas de caixa real de A0 foram US$ 2,76 mi, 7,32 mi e 6,62 mi em B, S e G. Ver [participação](tables/participacao.csv) e [fluxo anual](tables/fluxo.csv).

**Sensibilidade.** Em 8.400 observações anuais por braço, houve 1.289 crises e 909 insolvências em A0, 1.677 e 1.110 em A1, 1.358 e 934 em A2, 1.269 e 888 em A3. A referência F de A1 coincidiu com acesso Bronze–Gold dentro da faixa nos dois mundos e maiores taxas de crise. A retirada do redutor em A2 não resolveu a baixa participação. A3 fica fora do aceite e não justifica alteração de parâmetros.

**Títulos e idade.** Todas as séries atenderam a HHI e número de campeãs Gold nas temporadas 51–100. O perfil inovadora ficou com 60% e 48% dos títulos em A0. Em sentido oposto, a associação da idade inicial com os pontos da Bronze caiu em módulo mais que a metade nos dois mundos A0, de −0,351 a −0,123 e de −0,243 a +0,099. Silver e Gold não atenderam a esse corte em A0. Quando a correlação inicial é negativa, a razão em módulo indica persistência de associação e não demonstra vantagem das equipes antigas. A tabela de idade preserva o sinal.

O gráfico reúne as duas sementes por braço e suaviza as séries anuais com média móvel de cinco anos, usando os anos disponíveis no início. A curva de acesso é acumulada. A avaliação usa os valores sem suavização por mundo.

### Medição

Amostra pareada pela semente. [IC95%](tables/ic95.csv) das diferenças entre médias por mundo, com t de Student bilateral, 1 grau de liberdade e dois pares por contraste. As bandas são muito sensíveis a qualquer diferença entre mundos. Os resultados servem para diagnóstico. [Distribuições](tables/distribuicoes.csv) por coorte e categoria atual nos dez cortes do §9, em centavos para dinheiro. [Episódios anuais](tables/anual.csv), [estado ao encerramento](tables/estado.csv), [títulos](tables/titulos.csv), [perfis](tables/perfis.csv), [idade](tables/idade.csv), [indicadores](tables/saude.csv) e [metas](tables/metas.csv). HHI é a soma dos quadrados das frações de títulos por equipe. Contagem de títulos pelo perfil no ano da conquista. Pequenas são os seis IDs Bronze com idade inicial de até dois anos. Os episódios anuais são indicadores binários por equipe, inclusive quando há mais de uma ocorrência.

## Hipóteses de execução e limitações

1. O calendário usa os meses do #87, com datas espaçadas dentro de cada mês. Uma volta-base dura 90 s em 5 km. TL1 e TL2 usam 21 minutos efetivos cada, conforme §11 L12. A fadiga usa esses minutos e a recuperação diária do §12. A penalidade usa o extremo superior de cada faixa. Agressividade 3 nas decisões regulares, sorteada de 1 a 5 para ineficientes. Um pit planejado de 20 s de trânsito mais serviço. Cada posição de largada adiciona 0,25 s ao tempo estatístico. A classificação e a volta rápida usam ruído de 0,2%. Falha mecânica interrompe a sessão. Sem reposição dentro do GP. Temperatura acima de 110 °C usa fator 1,5 também no desgaste. Essas escolhas podem afetar participação e títulos.
2. Consumo normal pelo total de km por carro, referência de 990 km para a dupla. Compra mínima de 7 secos e 8 de chuva por piloto e evento. Usam-se seis jogos do grupo correspondente ao clima. Saldos não usados seguem para o evento seguinte. Com essa política não há chamada de compra emergencial. Peças externas usam referências do catálogo e índices comuns 50 antes da variação física. O fornecedor anual entrega material médio para quatro peças de referência, com complemento à vista. Os lotes são uma hipótese, sem desconto negociado.
3. Política de engenharia com um projeto ativo por equipe e até cinco engenheiros alocados. Modalidade normal, uma revisão se houver teste e verba, SC próprio quando disponível. A equipe não é obrigada a usar todas as vagas, túnel ou testes de pista. Versões concluídas ficam disponíveis para fabricar na reposição. Prazos de montagem acumulam modificadores de técnico e mecânico. A oficina verifica entregas nos marcos do calendário. A troca de regulamento invalida o conjunto antigo. Não há mercado de peças usadas entre equipes nem peças excedentes livres na política de reposição. Os prazos individuais são considerados sem um escalonador detalhado de mecânicos.
4. Idades iniciais dos titulares e reservas de 18 a 35, funcionários de 20 a 55. Todos têm identidade, potencial e contrato. Especialistas são definidos antes do potencial. O mercado observa até quatro livres e, em janeiro, um candidato rival por função. Há uma rodada de ofertas no início de cada mês e resolução três dias depois. Renovação ao fim do ano se houver reserva de caixa, elegibilidade e aceitação. As admissões não incluem renovações. A academia recebe até um novo jovem por equipe no mês. Na janela de exclusividade, só a formadora pode oferecer. A folha do contratado é proporcional no primeiro mês. As rotinas usam ordenação estável por ID para desempatar e processar conflitos.
5. Investidor uniforme entre os elegíveis, prazo uniforme de 1 a 5 anos. O patrocinador tem meta fixada na assinatura e parcelas anuais nominais. Crédito ordinário em 24 meses e refinanciamento em 36. Despesas obrigatórias viram obrigações até liquidação. A dívida a vencer exclui a parcela já transferida para vencidos. Marcador de carreira separado da equipe. A IA aceita promoção elegível inclusive para o jogador simulado. Em ambas as sementes principais, o primeiro fim de carreira foi Bronze. Não há evidência do caminho de decisão do jogador insolvente em S/G. A troca de categoria reconstrói versões locais e mantém conhecimento por atributo.
6. As intervenções de A3 substituem os sete perfis equilibrados iniciais, inclusive o ID 0. Sorteiam-se políticas de alocação oficiais, decisões de projeto, vagas, agressividade e instalações dentro das alternativas elegíveis. Não há multiplicador esportivo por perfil. O RNG deriva de SeedSequence por ano, evento e ID. A ordenação dos arquivos no log pode variar com os processos. Os bytes dos CSVs são o objeto do teste de repetição.
7. Implementação estatística com eventos agregados. O controle de capacidade e os contratos são verificados em marcos, sem um histórico integral de transações individuais nos CSVs. A verificação de igualdade compara orçamentos contrafactuais e casos de decisão com entradas idênticas. Ela não constitui prova formal de equivalência de todas as trajetórias. Não extrapolar para produção ou Android.

## Calibrações

| Parâmetro | Anterior | Piloto | Motivo e evidência |
|---|---|---|---|
| F | 0,25 | 0,25 | Preservado. Teste D30. |
| h0 | −ln(0,97)/305 | mesmo | Preservado. Teste D31 verifica 3% em 305 km nas condições de referência. |
| Mercado | §11 DIV-01 | mesmo | Preservado. Frações observadas em saude.csv. |
| Rescisão mensal por atraso salarial | 20% | 20% | Hipótese do §2.6 mantida. |

Não houve ajuste para aproximar os resultados das metas. As execuções preliminares de desenvolvimento usaram apenas o escopo do piloto. Foram descartadas antes da consolidação por correções na data de contratação, contabilização da academia, visibilidade dos projetos e tratamento de materiais. Só os arquivos em `piloto/` fundamentam as tabelas.

## Testes e evidências

| Item | Resultado e alcance |
|---|---|
| Integridade | 4/4 hashes coincidentes em [fontes.sha256](logs/fontes.sha256). Foram conferidos os 77 atributos específicos, os pesos de 5 capacidades e 225 setores em 49 pistas. |
| Contrato | 40 funções presentes, inclusive as oito do §12. [34 testes próprios](test_contract.py) com D01–D33 e os casos de cadeia, limites e sementes passaram. |
| Referência #87 | [14 testes originais](logs/ref87.log) executados no pacote de referência `1a751df` em diretório isolado. Os testes usam a própria API World e pequenas simulações de fixture. Não foi produzido um novo C0. |
| Regressão no novo modelo | [14 adaptações](test_regression.py) passaram no modelo 004, mais dois testes de evidências, totalizando [50 testes locais](logs/contract.log). |
| Godot | 424/424 testes passaram na [base](logs/base.log) e na [branch](logs/branch.log). Zero falhas novas. As sete históricas não se reproduziram. A comparação usa duas cópias temporárias com os mesmos acessos. A tentativa inicial em ambiente restrito, antes da correção, teve 35 falhas associadas a erros de ambiente e foi excluída da comparação. |
| CI | [GitHub Actions #268](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48930073067) passou no commit corrigido. Consultar o PR para o estado do último commit de evidências. |

Asserções históricas incompatíveis com o modelo novo são a tabela de patrocínio por posição de GP (substituída pela D22), a cobrança legada (eliminada pela D29), a compra apenas para repor estoque (D32 exige compra por evento), a curva de perda de ritmo por condição (D31 usa risco de quebra) e os gatilhos de recuperação antigos (D27). As estruturas internas de lançamentos, o mercado de usados e os marcadores de jogador do #87 também não são uma interface da 004. As adaptações verificam as propriedades aplicáveis e não comparam os resultados econômicos brutos de modelos distintos.

### Suíte independente e dados

O [PR #99](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/99) foi extraído em pasta isolada no commit `a2f28f5c93f590a43fd393ce56646eb265617407`. Nenhuma mudança no oráculo. Em Python 3.12.14, NumPy 2.5.5 e pytest 9.2.0, a execução em `0e8d9b2` reproduziu [929 aprovações e 24 falhas](logs/antes99.log). Em `518caae` houve [953 aprovações](logs/contrato99.log). Essas duas chamadas não forneciam as pastas de dados e deixaram os quatro casos correspondentes sem execução.

**Resultado D26 A nos verificadores executados — aprovado.** Com os dados da primeira execução e da repetição, os [957 casos passaram](logs/aceite99.log), sem pulos. Os quatro casos adicionais verificaram o esquema, a conservação e a continuidade do caixa, o marcador de jogador único e os arquivos completos de ambas as pastas. O verificador local também confirmou 33.600 registros e nove pares de CSVs idênticos byte a byte. A execução final fixou a raiz do pytest na pasta temporária para evitar um aviso de cache em diretório somente leitura. Essa correção de ambiente não alterou a suíte.

Os dois ambientes, comandos e hashes de entrada constam em [ambiente](logs/ambiente.log), [comandos](logs/comandos.log) e [manifesto](SHA256SUMS). A aprovação dos verificadores A é distinta do diagnóstico das metas B. Os dois mundos não permitem estimar com precisão o desempenho de uma amostra maior.

### Armazenamento

Os [oito CSVs e a visão financeira](piloto/) estão no PR. O ZIP reproduzível agrupa os oito arquivos anuais originais, sem duplicar a visão derivada. Consulte [tamanho e SHA-256](logs/zip.log). A revisão automática recusou o envio anterior de dados não públicos ao Drive por falta de autorização específica para o arquivo e a pasta. Não houve novo envio nem alteração de permissões. O destino desta continuação é o PR #100.

A revisão do coordenador permanece pendente. Nenhuma rodada integral foi executada.
