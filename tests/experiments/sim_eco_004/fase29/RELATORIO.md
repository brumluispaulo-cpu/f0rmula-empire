# Fórmula Empire · Relatório parcial do experimento industrial e logístico

SIM-ECO-004 · Continuação 29 · A0 V2 · 100 temporadas · 42 equipes por mundo

## Situação na suspensão

Os seis mundos principais terminaram. As execuções de verificação foram suspensas em 14 de dezembro de 2026. O último marco de progresso de uma execução parcial não é um arquivo anual completo. A análise usa exclusivamente saídas fechadas e verificadas.

| Braço | Semente | Mundo principal | Repetição | Auditoria adicional |
| --- | --- | --- | --- | --- |
| EXP-A | 530001 | 100 temporadas | Idêntica | Idêntica |
| EXP-A | 530002 | 100 temporadas | Idêntica | Idêntica |
| EXP-B | 530001 | 100 temporadas | Idêntica | Fora do escopo |
| EXP-B | 530002 | 100 temporadas | Idêntica | Fora do escopo |
| EXP-AB | 530001 | 100 temporadas | Suspensa após registro do ano 80 | Suspensa após registro do ano 80 |
| EXP-AB | 530002 | 100 temporadas | Idêntica | Suspensa após registro do ano 80 |

A validação independente do portão passou. A segunda aplicação da suíte aos seis mundos ficou pendente. A integridade financeira e física foi verificada em cada execução principal. A certificação de repetibilidade do EXP-AB está incompleta. As auditorias extras desse braço não forneceram arquivos anuais fechados. A T4 anterior permaneceu suspensa, com seus dados e arquivos em andamento preservados.

## Resultado nas duas sementes comuns

Os seis mundos novos somam 25.200 registros equipe-ano. As repetições servem apenas para verificação. A comparação principal usa 530001 e 530002 em todos os braços. A T4 permaneceu suspensa e entra como referência histórica. O controle experimental é a T3.

| Braço | Sessões M1 | GPs/equipe-ano | Fabricadas | Compradas | Fábrica M2 | Insolvência M3 | Crises | Insolvências |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T3 | 95,31% | 22,69 | 555.383 | 720.031 | 43,55% | 2,68% | 394 | 225 |
| T4 | 78,60% | 18,42 | 254.074 | 823.554 | 23,58% | 0,95% | 167 | 80 |
| EXP-A | 44,90% | 10,68 | 573.709 | 0 | 100,00% | 1,61% | 223 | 135 |
| EXP-B | 95,47% | 22,76 | 569.249 | 711.991 | 44,43% | 2,46% | 390 | 207 |
| EXP-AB | 44,78% | 10,66 | 575.189 | 0 | 100,00% | 1,69% | 206 | 142 |

**A fabricação de 100% das aquisições em A e AB é consequência da exclusividade.** O volume fabricado, as necessidades sem atendimento e a disponibilidade dos dois carros medem dimensões diferentes da capacidade industrial.

![Unidades fabricadas, utilização das fábricas e participação em corridas](graficos/producao.png)

### Contrastes pareados

| Comparação | M1 | Presença em GPs | Fabricadas | Faltas de componentes | Extras/viagem | Frete por equipe-ano (US$) | Crises |
| --- | --- | --- | --- | --- | --- | --- | --- |
| EXP-A menos T3 | -50,41 p.p. | -50,02 p.p. | 18.326 | 313.439 | -4,86 | -1.830.914 | -171 |
| EXP-B menos T3 | 0,16 p.p. | 0,28 p.p. | 13.866 | 201 | 1,22 | -1.088.552 | -4 |
| EXP-AB menos T3 | -50,54 p.p. | -50,13 p.p. | 19.806 | 308.095 | -4,79 | -1.973.233 | -188 |
| EXP-AB menos EXP-A | -0,13 p.p. | -0,11 p.p. | 1.480 | -5.344 | 0,08 | -142.319 | -17 |
| EXP-AB menos EXP-B | -50,70 p.p. | -50,41 p.p. | 5.940 | 307.894 | -6,00 | -884.681 | -184 |

A e B isolam cada mudança sobre T3. AB menos A mede a capacidade logística adicional sem mercado. AB menos B mede a retirada do mercado com a nova logística. A interação é AB − A − B + T3. A tabela [contrastes](tabelas/contrastes.csv) permite conferir cada sinal por semente e divisão. Duas sementes não sustentam uma estimativa precisa de generalização. Ao mudar as decisões, as trajetórias e o consumo de sorteios podem divergir.

## Diagnóstico

**Disponibilidade na largada.** Na Bronze, os GPs disputados passaram de 22,43 por equipe-ano na T3 para 1,81 em A e 1,08 em AB. Em A houve 70.202 eventos sem nenhum carro completo antes do frete em 76.800 previstos. O aumento do espaço para transportar extras só atua após essa verificação.

**Assoalho.** Em A, a Bronze teve 140.381 faltas de assoalho para 140.526 carros incompletos (99,90%). Em AB foram 145.832 para 145.873. Na T3 eram 190 para 1.493. Podem faltar várias peças no mesmo carro. A série conta posições em cada GP e não pedidos únicos.

**Capacidade e projetos.** A fábrica da Bronze em A ocupou 1,07% dos postos-dia. Entre 3.074 anos-equipe com centro aerodinâmico disponível no fechamento, 2.784 terminaram sem disputar GP. Assim, ausência de centro ao fim do ano não explica sozinha a inatividade. A T3 começa sem projeto próprio de assoalho e seleciona desenvolvimentos pela relação entre ganho estimado e custo, com exceção do perfil ineficiente. A hipótese de que essa prioridade adia o primeiro assoalho é compatível com os resultados. O registro não atribui cada falta a uma decisão específica nem demonstra disponibilidade diária de pessoal, projeto, verba ou material.

**Escala industrial.** A fabricou 573.709 peças para substituir uma oferta total de 1.275.414 aquisições no controle. A mudança em fabricação foi de 18.326 unidades e a de aquisições totais foi de -701.705. Menos corridas também reduzem desgaste e demanda, portanto a diferença de volume não equivale ao déficit técnico.

**Frete e finanças.** B variou a participação em corridas em 0,28 p.p. sobre T3 e AB em -0,11 p.p. sobre A. Sem mercado, o número de insolvências passou de 225 em T3 para 135 em A. Os custos de participação e a exposição às corridas mudaram junto com as receitas. A frequência de insolvência isolada não mede a capacidade de competir.

## Por que a Bronze fica fora das corridas

As [repetições instrumentadas](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/commit/ee22afd8131f5fcc30cc4bdceda3190fcd620f15) mediram a mesma trajetória nas duas sementes do EXP-A, sem criar novos mundos estatísticos. As observações de EXP-AB estavam incompletas na suspensão e ficam fora desta seção. As saídas retidas coincidiram byte a byte, inclusive os hashes das nove saídas originais. A medição por equipe inclui o jogador de ID 0, sujeito à política da simulação.

**EXP-A na Bronze.** Nas duas primeiras temporadas houve 1.088 inícios de projeto e 0 de assoalho. Em 100 temporadas, o assoalho respondeu por 95 de 24.828 inícios. Faltou uma versão válida em 97,08% das avaliações obrigatórias sem ordem, somando todos os tipos. O mesmo componente pode ser reavaliado antes de vários GPs.

### Antes do primeiro GP do ano 1

| Braço | Semente | Divisão | Equipes | Duplas prontas | Carros prontos | Projetos válidos na abertura¹ | Válidos no GP1¹ | Sem projeto de assoalho |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| EXP-A | 530001 | Bronze | 16 | 0 | 0 | 8,00 | 8,81 | 16 |
| EXP-A | 530001 | Gold | 12 | 0 | 0 | 9,00 | 9,17 | 12 |
| EXP-A | 530001 | Silver | 14 | 0 | 0 | 9,00 | 10,07 | 14 |
| EXP-A | 530002 | Bronze | 16 | 0 | 0 | 8,00 | 8,75 | 16 |
| EXP-A | 530002 | Gold | 12 | 0 | 0 | 9,00 | 9,67 | 12 |
| EXP-A | 530002 | Silver | 14 | 0 | 0 | 9,00 | 9,93 | 14 |

¹ Médias por equipe. A abertura é observada após a configuração anual da T3. O segundo retrato ocorre logo antes de contratar o frete do primeiro GP, após as instalações na base. Um projeto é válido quando existe versão utilizável para fabricar, inclusive uma adaptação admitida pela T3. Uma peça inicial não exige uma nova ordem. Um projeto válido não assegura uma unidade pronta.

### Retratos no primeiro GP de cada uma das 100 temporadas

| Braço | Divisão | Equipes-ano | Duplas prontas | Sem projeto de assoalho | Sem disputar GP no ano | Projetos válidos (média) | Projetos no fim (média) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| EXP-A | Bronze | 3.200 | 261 | 2.939 | 2.903 | 11,74 | 11,84 |
| EXP-A | Silver | 2.800 | 1.353 | 1.447 | 1.350 | 14,03 | 14,29 |
| EXP-A | Gold | 2.400 | 2.227 | 173 | 105 | 14,75 | 14,95 |

| Braço | Divisão | Com assoalho¹ | Equipes-ano | GPs médios | Anos sem GP | M1 |
| --- | --- | --- | --- | --- | --- | --- |
| EXP-A | Bronze | não | 2.939 | 0,11 | 2.903 | 0,47% |
| EXP-A | Bronze | sim | 261 | 20,92 | 0 | 87,70% |
| EXP-A | Gold | não | 173 | 3,88 | 105 | 16,29% |
| EXP-A | Gold | sim | 2.227 | 23,05 | 0 | 97,14% |
| EXP-A | Silver | não | 1.447 | 0,61 | 1.350 | 2,56% |
| EXP-A | Silver | sim | 1.353 | 22,94 | 0 | 96,12% |

¹ Existência do projeto, independentemente da peça instalada. A relação é observacional. Projetos podem ser concluídos depois do primeiro GP e a mudança de categoria altera a composição dos grupos.

### Desenvolvimento e fabricação

| Braço | Divisão | Inícios | Conclusões | Inícios de assoalho | Dias de desenvolvimento | Dias de fábrica | Fábrica | Centros |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| EXP-A | Bronze | 24.828 | 24.828 | 95 | 14,07 | 2,41 | 1,07% | 1,70% |
| EXP-A | Silver | 50.567 | 50.567 | 985 | 15,39 | 2,71 | 4,22% | 2,40% |
| EXP-A | Gold | 60.613 | 60.613 | 2.148 | 16,85 | 2,93 | 7,74% | 3,02% |

Prazos médios ponderados por ordem. O desenvolvimento mede dias entre início e reconhecimento da conclusão, inclusive testes e revisões. A fabricação usa o prazo técnico por unidade, excluídas montagem e espera. A decisão de urgência também cobra o tempo de montagem. As ocupações medem postos-dia. Médias baixas podem coexistir com falta de vagas em datas específicas.

### Materiais e limites financeiros

| Braço | Divisão | Materiais no GP1 | Materiais por dia | Caixa no GP1 | Após reserva | Verba para desenvolver | Limite para fabricar | Sem verba dev. |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| EXP-A | Bronze | 0,0125 | 0,0038 | 20.329.022 | 567.558 | 231.445 | 15.027.998 | 2.811 |
| EXP-A | Silver | 0,0411 | 0,0356 | 58.197.830 | 1.387.662 | 445.199 | 49.988.314 | 2.057 |
| EXP-A | Gold | 0,0158 | 0,0417 | 143.165.180 | 2.795.040 | 324.379 | 137.124.828 | 1.603 |

As seis primeiras colunas numéricas são médias. A última conta anos-equipe. Os saldos e limites são US$ do primeiro ano no instante anterior ao frete do GP1. A margem de fabricação obrigatória usa o menor valor entre caixa e teto remanescente após compromissos protegidos. O desenvolvimento ainda requer saldo acima da reserva, orçamento de engenharia, equipe técnica e ausência de impedimento por atraso ou recuperação. São limites antes da escolha do projeto. Eles não asseguram o pagamento de um projeto específico.

### Decisões de fabricação obrigatória

| Braço | Divisão | Avaliações | Inícios | Sem projeto | Sem posto | Prazo | Depósito | Caixa | Teto | Sem bloqueio |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| EXP-A | Bronze | 677.886 | 18.775 | 639.878 | 18.613 | 169 | 0 | 229 | 222 | 0 |
| EXP-A | Silver | 446.995 | 38.603 | 397.246 | 9.880 | 399 | 0 | 696 | 171 | 0 |
| EXP-A | Gold | 120.439 | 53.388 | 60.148 | 5.648 | 331 | 0 | 730 | 194 | 0 |

Cada avaliação considera uma posição obrigatória que ainda precisa de ordem na rotina de serviço. Orçamentos simulados, reposição preventiva, posições cobertas por pedido e as que a rotina reservou a partir do estoque ficam fora dessa contagem. A mesma posição pode gerar novas tentativas. Classificação exclusiva na ordem da tabela. Se houver mais de uma barreira, só a primeira é contada. Materiais ausentes podem ser comprados com a ordem, elevando o desembolso.

### Havia dinheiro, matéria-prima, projeto e vaga, mas a IA não iniciou a fabricação?

**EXP-A** · 0 de 84 identidades equipe-mundo tiveram ao menos uma recusa com os quatro recursos. Foram 0 recusas em 0 anos-equipe. Ao exigir também prazo suficiente, margem no teto e espaço no almoxarifado, restaram 0 recusas de 0 identidades. Em 0 identidades houve ao menos um tipo recusado com os quatro recursos que não foi fabricado em nenhum momento daquele ano.

| Braço | Divisão | Identidades com recusa | Anos-equipe | Recusas | Prazo curto | Depósito | Teto | Sem impedimento |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| EXP-A | Bronze | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| EXP-A | Silver | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| EXP-A | Gold | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

A unidade de identidade é a combinação de semente e ID, com 84 por braço. A mesma identidade pode mudar de divisão. O teste dos quatro recursos usa caixa bruto suficiente para a peça com o estoque existente, matéria-prima integral em mãos, versão válida e posto de fábrica livre no instante da avaliação. A recusa vale para aquela decisão e pode ser revertida depois. O critério anual compara tipos, sem atribuir uso a um carro específico. A tabela [casos_recusa](tabelas/casos_recusa.csv) traz o primeiro exemplo por equipe, ano e motivo, com valores nominais em centavos e prazo incluindo montagem.

A inexistência de recusas com os quatro recursos simultâneos não exclui decisões ruins de planejamento. O estoque físico de materiais é medido após as saídas do dia. Na produção obrigatória é possível adquirir materiais junto com a ordem. O campo sem_material_em_estoque nos bloqueios por tipo pode coincidir com outras restrições e não é um motivo exclusivo.

### Evolução anual

![Participação anual da Bronze, Silver e Gold no EXP-A](graficos/sem_mercado.png)

| Ano | EXP-A Bronze | EXP-A Silver | EXP-A Gold |
| --- | --- | --- | --- |
| 1 | 0,00% | 0,00% | 0,00% |
| 2 | 0,00% | 0,45% | 1,04% |
| 3 | 3,39% | 12,76% | 40,76% |
| 4 | 11,33% | 51,82% | 68,97% |
| 5 | 19,37% | 68,53% | 89,45% |
| 6 | 28,09% | 74,67% | 99,35% |
| 7 | 21,88% | 70,68% | 95,62% |
| 8 | 18,68% | 68,60% | 94,27% |
| 9 | 13,25% | 67,78% | 93,97% |
| 10 | 12,99% | 67,37% | 95,14% |
| 15 | 0,39% | 68,42% | 92,19% |
| 20 | 1,33% | 63,73% | 91,06% |
| 25 | 3,12% | 36,35% | 93,32% |
| 30 | 3,19% | 36,61% | 86,55% |
| 40 | 3,52% | 44,98% | 94,66% |
| 50 | 5,34% | 58,74% | 92,36% |
| 60 | 9,11% | 59,00% | 94,57% |
| 70 | 11,75% | 48,88% | 92,71% |
| 75 | 10,68% | 38,69% | 93,66% |
| 80 | 10,16% | 48,36% | 91,67% |
| 90 | 11,82% | 43,60% | 98,13% |
| 100 | 15,72% | 52,42% | 96,57% |

A tabela [industria_ano](tabelas/industria_ano.csv) apresenta todos os 100 anos, incluindo inícios, conclusões, montagem, saldos e utilização. As linhas individuais estão em [equipes_EXP-A_530001](tabelas/equipes_EXP-A_530001.csv), [equipes_EXP-A_530002](tabelas/equipes_EXP-A_530002.csv). Prazos em branco significam ausência de ordem ou conclusão.

### Desenvolvimento e corridas da Bronze nos primeiros dez anos

| Braço | Ano | Projetos iniciados | Concluídos | Inícios de assoalho | Duplas no GP1 | GPs/equipe | Sem GP |
| --- | --- | --- | --- | --- | --- | --- | --- |
| EXP-A | 1 | 490 | 490 | 0 | 0 | 0,00 | 32 |
| EXP-A | 2 | 598 | 598 | 0 | 0 | 0,00 | 32 |
| EXP-A | 3 | 618 | 618 | 4 | 0 | 0,81 | 30 |
| EXP-A | 4 | 618 | 618 | 5 | 2 | 2,72 | 26 |
| EXP-A | 5 | 558 | 558 | 8 | 4 | 4,62 | 23 |
| EXP-A | 6 | 496 | 496 | 0 | 9 | 6,72 | 23 |
| EXP-A | 7 | 449 | 449 | 0 | 7 | 5,25 | 25 |
| EXP-A | 8 | 354 | 354 | 2 | 6 | 4,44 | 26 |
| EXP-A | 9 | 322 | 322 | 3 | 4 | 3,16 | 27 |
| EXP-A | 10 | 385 | 385 | 1 | 4 | 3,09 | 27 |

### Implementação, regras e comportamento da IA

**Implementação.** A auditoria verifica se uma recusa tem impedimento observável. A etiqueta herdada “sem oferta” agrega situações diferentes e não serve como explicação técnica em A ou AB. A tabela [bloqueios_tipo](tabelas/bloqueios_tipo.csv) usa os dados internos da decisão. Uma recusa sem impedimento seria indício para investigação. Os controles não constituem uma prova de ausência de qualquer defeito.

**Regras.** A T3 deixa sem versão na abertura as duas asas, o assoalho, os sidepods e a cobertura, além dos freios fora da Bronze. O mercado fechado elimina a alternativa de compra. A fábrica precisa de versão válida e tempo para fabricar e montar. Mais espaço de carga não cria o componente que falta na base.

**IA.** A seleção herdada prioriza ganho estimado por custo e não assegura prioridade ao primeiro kit. O perfil ineficiente sorteia o projeto. O modelo permite avançar em outros tipos enquanto uma peça indispensável para competir continua sem versão válida. Essa é uma limitação da política para o objetivo de comparecimento. Não se estimou o efeito de uma estratégia alternativa e nenhuma regra foi alterada para o diagnóstico.

## Participação e montagem

| Braço | Divisão | TL1 | TL2 | Classificação | Corrida | GPs disputados | GPs/equipe-ano | Sessões perdidas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T3 | Bronze | 94,18% | 94,02% | 93,72% | 93,47% | 71.785 | 22,43 | 18.905 |
| T4 | Bronze | 79,34% | 79,16% | 78,90% | 78,61% | 60.373 | 18,87 | 64.505 |
| EXP-A | Bronze | 7,62% | 7,61% | 7,59% | 7,54% | 5.793 | 1,81 | 283.889 |
| EXP-B | Bronze | 94,32% | 94,13% | 93,80% | 93,51% | 71.814 | 22,44 | 18.619 |
| EXP-AB | Bronze | 4,53% | 4,52% | 4,50% | 4,49% | 3.447 | 1,08 | 293.342 |
| T3 | Silver | 96,51% | 96,23% | 95,71% | 95,28% | 64.029 | 22,87 | 10.931 |
| T4 | Silver | 80,01% | 79,64% | 78,69% | 77,18% | 51.862 | 18,52 | 56.770 |
| EXP-A | Silver | 47,96% | 47,88% | 47,71% | 47,52% | 31.932 | 11,40 | 140.400 |
| EXP-B | Silver | 96,45% | 96,16% | 95,58% | 95,19% | 63.965 | 22,84 | 11.170 |
| EXP-AB | Silver | 51,71% | 51,63% | 51,47% | 51,31% | 34.483 | 12,32 | 130.287 |
| T3 | Gold | 97,77% | 97,17% | 96,14% | 95,07% | 54.762 | 22,82 | 7.973 |
| T4 | Gold | 80,89% | 79,72% | 76,67% | 73,72% | 42.461 | 17,69 | 51.267 |
| EXP-A | Gold | 92,09% | 91,80% | 91,07% | 90,30% | 52.012 | 21,67 | 20.011 |
| EXP-B | Gold | 98,01% | 97,55% | 96,68% | 96,12% | 55.365 | 23,07 | 6.706 |
| EXP-AB | Gold | 91,36% | 91,09% | 90,32% | 89,56% | 51.587 | 21,49 | 21.700 |

Uma equipe participa quando ao menos um carro começa a sessão. Há 24 GPs e 96 sessões por equipe-ano. A contagem de largadas por carro está em [categorias](tabelas/categorias.csv).

| Braço | Divisão | Equipes-ano sem dupla ao menos uma vez | Equipe-GPs sem dupla | Fração | Sem nenhum carro | Carros incompletos | Peças em falta |
| --- | --- | --- | --- | --- | --- | --- | --- |
| T3 | Bronze | 199 | 1.159 | 1,51% | 334 | 1.493 | 1.810 |
| EXP-A | Bronze | 2.967 | 70.324 | 91,57% | 70.202 | 140.526 | 186.396 |
| EXP-B | Bronze | 224 | 1.230 | 1,60% | 304 | 1.534 | 1.908 |
| EXP-AB | Bronze | 3.061 | 72.953 | 94,99% | 72.920 | 145.873 | 183.220 |
| T3 | Silver | 131 | 559 | 0,83% | 160 | 719 | 1.010 |
| EXP-A | Silver | 1.483 | 33.993 | 50,58% | 33.865 | 67.858 | 114.305 |
| EXP-B | Silver | 154 | 658 | 0,98% | 209 | 867 | 1.207 |
| EXP-AB | Silver | 1.378 | 31.386 | 46,71% | 31.225 | 62.611 | 111.287 |
| T3 | Gold | 92 | 331 | 0,57% | 71 | 402 | 534 |
| EXP-A | Gold | 230 | 3.682 | 6,39% | 3.508 | 7.190 | 16.092 |
| EXP-B | Gold | 96 | 281 | 0,49% | 81 | 362 | 440 |
| EXP-AB | Gold | 237 | 4.036 | 7,01% | 3.865 | 7.901 | 16.942 |

O inventário de montagem é observado depois das instalações e trocas na base e antes da viagem. Cada posição vazia, quebrada ou com condição zero conta uma vez por carro e GP. Uma falta persistente pode reaparecer. Isso mede necessidade imediata, sem estimar pedidos futuros. A tabela [montagem](tabelas/montagem.csv) separa identidades e anos de equipe por semente. Uma equipe que muda de categoria pode aparecer nas duas.

### Motivos das ausências

| Braço | Divisão | Carro-GPs perdidos | 1º motivo | 2º motivo | 3º motivo |
| --- | --- | --- | --- | --- | --- |
| T3 | Bronze | 14.109 | caixa logistica (5.807) | sessao desgaste (2.532) | sessao quebra (2.442) |
| T4 | Bronze | 38.548 | prazo (25.099) | teto logistica (6.074) | sessao quebra (2.527) |
| EXP-A | Bronze | 142.902 | sem oferta (140.515) | teto logistica (649) | sessao quebra (562) |
| EXP-B | Bronze | 13.597 | caixa logistica (5.609) | sessao desgaste (2.656) | sessao quebra (2.008) |
| EXP-AB | Bronze | 147.227 | sem oferta (145.862) | teto logistica (469) | sessao quebra (310) |
| T3 | Silver | 11.143 | sessao desgaste (3.782) | caixa logistica (2.680) | sessao quebra (2.556) |
| T4 | Silver | 39.285 | prazo (23.760) | sessao desgaste (7.112) | sessao quebra (3.134) |
| EXP-A | Silver | 75.458 | sem oferta (67.787) | sessao quebra (2.940) | sessao desgaste (2.538) |
| EXP-B | Silver | 10.427 | sessao desgaste (3.476) | caixa logistica (2.847) | sessao quebra (2.080) |
| EXP-AB | Silver | 70.626 | sem oferta (62.513) | sessao quebra (3.066) | sessao desgaste (2.607) |
| T3 | Gold | 11.491 | sessao desgaste (6.700) | sessao quebra (2.144) | caixa logistica (1.345) |
| T4 | Gold | 38.997 | prazo (16.976) | sessao desgaste (12.703) | sessao quebra (2.724) |
| EXP-A | Gold | 22.532 | sessao desgaste (8.927) | sem oferta (7.119) | sessao quebra (4.464) |
| EXP-B | Gold | 9.127 | sessao desgaste (5.120) | sessao quebra (1.651) | caixa logistica (1.135) |
| EXP-AB | Gold | 23.314 | sessao desgaste (8.921) | sem oferta (7.795) | sessao quebra (4.403) |

A causa por carro é a primeira posição faltante registrada, seguida, quando aplicável, de restrições de piloto, pagamento ou abandono entre sessões. “Sem oferta” também aparece quando o mercado está desligado. Essa classificação não identifica por si só o impedimento à fabricação. Em [ausencias](tabelas/ausencias.csv), falta_ conta carro-GPs e ausencia_m1_ conta sessões da equipe pelo veículo que avançou mais. Empates podem combinar causas.

## Projetos e fabricação

| Braço | Divisão | Inícios | Conclusões | Fabricadas | Compradas | M2 | Fábrica ocupada | Centros ocupados |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T3 | Bronze | 10.223 | 10.223 | 137.186 | 209.484 | 39,57% | 6,18% | 1,71% |
| T4 | Bronze | 30.016 | 30.016 | 55.281 | 253.156 | 17,92% | 3,94% | n/d |
| EXP-A | Bronze | 24.828 | 24.828 | 36.842 | 0 | 100,00% | 1,07% | 1,70% |
| EXP-B | Bronze | 11.071 | 11.071 | 136.088 | 210.861 | 39,22% | 6,29% | 1,93% |
| EXP-AB | Bronze | 26.835 | 26.835 | 28.564 | 0 | 100,00% | 0,88% | 1,88% |
| T3 | Silver | 17.331 | 17.331 | 186.362 | 251.852 | 42,53% | 6,61% | 1,24% |
| T4 | Silver | 29.578 | 29.578 | 83.783 | 285.524 | 22,69% | 3,91% | n/d |
| EXP-A | Silver | 50.567 | 50.567 | 178.300 | 0 | 100,00% | 4,22% | 2,40% |
| EXP-B | Silver | 17.773 | 17.773 | 191.586 | 246.950 | 43,69% | 6,47% | 1,19% |
| EXP-AB | Silver | 49.174 | 49.174 | 191.105 | 0 | 100,00% | 4,63% | 2,40% |
| T3 | Gold | 19.320 | 19.320 | 231.835 | 258.695 | 47,26% | 6,04% | 1,14% |
| T4 | Gold | 15.783 | 15.783 | 115.010 | 284.874 | 28,76% | 4,06% | n/d |
| EXP-A | Gold | 60.613 | 60.613 | 358.567 | 0 | 100,00% | 7,74% | 3,02% |
| EXP-B | Gold | 21.306 | 21.306 | 241.575 | 254.180 | 48,73% | 6,10% | 1,19% |
| EXP-AB | Gold | 61.934 | 61.934 | 355.520 | 0 | 100,00% | 7,46% | 3,02% |

A ocupação é a razão entre dias de postos usados e disponíveis. Nos centros contam os trabalhos ainda em prazo no dia observado. Cada nível fornece os postos definidos na T3. A média agregada pondera pela capacidade. A tabela [centros](tabelas/centros.csv) detalha as sete especialidades. O valor n/d identifica ausência de medição comparável ou denominador zero.

### Unidades fabricadas por tipo

#### Bronze

| Tipo | T3 | T4 | EXP-A | EXP-B | EXP-AB | Faltas A | Faltas AB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| asa dianteira | 12.374 | 3.548 | 3.590 | 12.681 | 2.848 | 12.234 | 8.261 |
| asa traseira | 8.837 | 2.171 | 3.032 | 8.988 | 2.375 | 16.333 | 13.705 |
| assoalho | 5.528 | 2.059 | 1.821 | 5.455 | 1.100 | 140.381 | 145.832 |
| cambio | 15.454 | 11.522 | 2.377 | 15.456 | 1.912 | 1 | 72 |
| chassi | 2.397 | 936 | 2.007 | 2.150 | 1.696 | 63 | 101 |
| cobertura | 8.732 | 1.711 | 2.677 | 8.675 | 2.129 | 7.193 | 4.765 |
| escape | 12.243 | 4.071 | 3.621 | 11.754 | 2.857 | 11 | 61 |
| freios | 18.425 | 6.256 | 4.040 | 18.460 | 3.015 | 17 | 97 |
| motor | 20.757 | 15.531 | 2.826 | 20.508 | 2.159 | 10 | 65 |
| radiador | 6.544 | 1.909 | 2.524 | 6.150 | 2.005 | 4 | 84 |
| sidepods | 7.883 | 1.651 | 2.684 | 7.796 | 2.096 | 10.133 | 10.049 |
| suspensao dianteira | 8.923 | 1.945 | 2.841 | 9.032 | 2.202 | 11 | 66 |
| suspensao traseira | 9.089 | 1.971 | 2.802 | 8.983 | 2.170 | 5 | 62 |

#### Silver

| Tipo | T3 | T4 | EXP-A | EXP-B | EXP-AB | Faltas A | Faltas AB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| asa dianteira | 14.535 | 4.490 | 15.236 | 15.020 | 16.242 | 8.325 | 8.121 |
| asa traseira | 10.550 | 2.783 | 12.606 | 11.183 | 13.504 | 11.135 | 11.623 |
| assoalho | 7.907 | 2.534 | 12.308 | 8.260 | 13.286 | 67.685 | 62.380 |
| cambio | 16.420 | 12.029 | 8.322 | 16.769 | 8.935 | 22 | 46 |
| chassi | 3.034 | 1.154 | 6.303 | 2.996 | 6.667 | 16 | 32 |
| cobertura | 9.564 | 2.342 | 10.658 | 10.064 | 11.408 | 7.516 | 7.164 |
| ers | 21.313 | 16.192 | 11.000 | 21.251 | 11.756 | 49 | 41 |
| escape | 13.808 | 4.833 | 15.663 | 14.105 | 16.776 | 15 | 20 |
| freios | 21.355 | 7.228 | 19.849 | 21.932 | 21.473 | 10.207 | 11.767 |
| motor | 22.925 | 17.405 | 11.566 | 23.269 | 12.413 | 16 | 40 |
| radiador | 7.497 | 2.441 | 9.695 | 7.841 | 10.413 | 18 | 31 |
| sidepods | 9.131 | 2.241 | 10.721 | 9.500 | 11.478 | 9.227 | 9.976 |
| suspensao dianteira | 10.278 | 2.770 | 11.422 | 10.679 | 12.164 | 31 | 12 |
| suspensao traseira | 10.391 | 2.666 | 11.320 | 10.872 | 12.274 | 28 | 15 |
| turbo | 7.654 | 2.675 | 11.631 | 7.845 | 12.316 | 15 | 19 |

#### Gold

| Tipo | T3 | T4 | EXP-A | EXP-B | EXP-AB | Faltas A | Faltas AB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| asa dianteira | 19.027 | 6.534 | 29.434 | 19.759 | 29.565 | 1.555 | 1.604 |
| asa traseira | 13.065 | 4.639 | 24.542 | 13.851 | 24.312 | 2.234 | 2.343 |
| assoalho | 10.504 | 4.693 | 25.700 | 11.224 | 25.220 | 6.985 | 7.647 |
| cambio | 18.967 | 13.799 | 17.127 | 18.861 | 16.846 | 8 | 14 |
| chassi | 2.403 | 1.559 | 11.892 | 2.481 | 11.737 | 27 | 48 |
| cobertura | 11.053 | 4.058 | 20.749 | 11.683 | 20.628 | 1.406 | 1.403 |
| ers | 23.736 | 17.527 | 21.713 | 24.250 | 21.773 | 30 | 25 |
| escape | 17.406 | 7.084 | 31.441 | 18.346 | 31.037 | 17 | 3 |
| freios | 37.443 | 13.120 | 40.182 | 38.529 | 39.888 | 1.828 | 1.867 |
| motor | 26.646 | 19.992 | 24.228 | 27.216 | 24.115 | 56 | 68 |
| radiador | 8.432 | 3.860 | 19.767 | 9.220 | 19.712 | 2 | 18 |
| sidepods | 10.830 | 3.858 | 21.135 | 11.547 | 20.896 | 1.830 | 1.865 |
| suspensao dianteira | 11.925 | 4.811 | 23.146 | 12.653 | 22.892 | 28 | 4 |
| suspensao traseira | 12.012 | 4.717 | 23.245 | 12.921 | 23.009 | 46 | 18 |
| turbo | 8.386 | 4.759 | 24.266 | 9.034 | 23.890 | 40 | 15 |

As tabelas [fabricadas](tabelas/fabricadas.csv) e [categorias_mundos](tabelas/categorias_mundos.csv) discriminam quantidades por semente. A coluna falta_ de cada componente conta posições sem atendimento na base. A Bronze não usa turbo ou ERS.

### Matéria-prima e estoque

| Braço | Divisão | Compras | Consumo em projetos | Consumo na fábrica | Vendas | Materiais méd./máx. | Peças méd./máx. |
| --- | --- | --- | --- | --- | --- | --- | --- |
| T3 | Bronze | 424.593 | 21.751 | 402.842 | 0 | 0,03 / 8 | 9,66 / 26 |
| EXP-A | Bronze | 154.738 | 52.773 | 101.965 | 0 | 0,00 / 8 | 1,31 / 19 |
| EXP-B | Bronze | 422.516 | 23.694 | 398.822 | 0 | 0,03 / 8 | 9,72 / 26 |
| EXP-AB | Bronze | 136.400 | 57.202 | 79.198 | 0 | 0,00 / 8 | 1,21 / 19 |
| T3 | Silver | 829.115 | 55.060 | 774.055 | 0 | 0,05 / 12 | 13,08 / 30 |
| EXP-A | Silver | 845.879 | 160.405 | 685.474 | 0 | 0,04 / 12 | 3,02 / 22 |
| EXP-B | Silver | 848.232 | 56.043 | 792.189 | 0 | 0,05 / 12 | 12,70 / 30 |
| EXP-AB | Silver | 890.535 | 156.243 | 734.292 | 0 | 0,04 / 12 | 3,16 / 22 |
| T3 | Gold | 1.278.209 | 80.363 | 1.197.846 | 0 | 0,06 / 16 | 14,83 / 34 |
| EXP-A | Gold | 2.029.328 | 255.549 | 1.773.779 | 0 | 0,04 / 16 | 5,97 / 24 |
| EXP-B | Gold | 1.330.756 | 88.661 | 1.242.095 | 0 | 0,06 / 16 | 14,63 / 32 |
| EXP-AB | Gold | 2.019.865 | 261.374 | 1.758.491 | 0 | 0,04 / 16 | 5,94 / 25 |

Compras incluem o lote anual e as unidades avulsas incorporadas a projetos e fabricação. O saldo físico foi conciliado por mundo. Estoque mede peças sobressalentes utilizáveis na amostragem diária da T3. As médias são por equipe-dia e os máximos correspondem a uma equipe em um dia.

## Logística

![Incompletude da dupla, volume de carga e trocas](graficos/carga.png)

| Braço | Divisão | Viagens | Extras | Por viagem | Por GP previsto | Trocas na base | Trocas no circuito | Por GP previsto | Frete/ano (US$) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T3 | Bronze | 72.505 | 594.110 | 8,19 | 7,74 | 182.165 | 119.432 | 1,56 | 838.356 |
| EXP-A | Bronze | 5.929 | 20.794 | 3,51 | 0,27 | 9.587 | 6.861 | 0,09 | 58.437 |
| EXP-B | Bronze | 72.619 | 686.902 | 9,46 | 8,94 | 181.395 | 121.281 | 1,58 | 709.170 |
| EXP-AB | Bronze | 3.507 | 12.771 | 3,64 | 0,17 | 5.469 | 4.066 | 0,05 | 34.248 |
| T3 | Silver | 64.926 | 720.080 | 11,09 | 10,72 | 223.970 | 165.871 | 2,47 | 3.618.694 |
| EXP-A | Silver | 32.263 | 158.804 | 4,92 | 2,36 | 88.075 | 49.943 | 0,74 | 1.482.377 |
| EXP-B | Silver | 64.912 | 800.655 | 12,33 | 11,91 | 224.189 | 164.668 | 2,45 | 2.898.270 |
| EXP-AB | Silver | 34.776 | 171.793 | 4,94 | 2,56 | 94.586 | 54.974 | 0,82 | 1.552.500 |
| T3 | Gold | 56.388 | 736.881 | 13,07 | 12,79 | 251.501 | 190.497 | 3,31 | 11.653.299 |
| EXP-A | Gold | 53.074 | 342.573 | 6,45 | 5,95 | 160.213 | 143.008 | 2,48 | 8.777.361 |
| EXP-B | Gold | 56.494 | 801.861 | 14,19 | 13,92 | 253.835 | 192.598 | 3,34 | 8.856.111 |
| EXP-AB | Gold | 52.670 | 342.644 | 6,51 | 5,95 | 158.663 | 141.489 | 2,46 | 8.229.687 |

As trocas na base precedem TL1. As trocas no circuito incluem transições para TL2, classificação e corrida, incluindo compra emergencial instalada quando permitida. GPs previstos incluem ausências. Viagens contam frete pago. Em B, cada manifesto distribui os extras alternadamente entre os dois carros, preservando a ordem de prioridade e o acesso compartilhado no circuito. A carga exclui componentes instalados.

| Transportadora | Limite por carro B/AB | Equipe B/AB | Pico B carro 1 / 2 | Pico AB carro 1 / 2 |
| --- | --- | --- | --- | --- |
| E1 | 14 | 28 | 14 / 14 | 10 / 10 |
| E2 | 19 | 38 | 15 / 14 | sem viagem |
| E3 | 24 | 48 | sem viagem | sem viagem |
| E4 | 29 | 58 | sem viagem | sem viagem |
| E5 | 34 | 68 | sem viagem | sem viagem |

Os limites de 10, 15, 20, 25 e 30 extras por equipe permanecem em T3 e A. Para B e AB, a escolha da empresa considera até 68 extras e mantém as mesmas verificações financeiras. Fretes, engenheiros e mecânicos conservam as tabelas da T3. Ver [transportadoras](tabelas/transportadoras.csv).

| Braço | Viagens em E1 | Parcela E1 (US$) | Adicional (US$) |
| --- | --- | --- | --- |
| T3 | 68,20% | 3.753.218 | 1.101.901 |
| EXP-A | 81,55% | 2.871.536 | 152.669 |
| EXP-B | 99,55% | 3.758.166 | 8.402 |
| EXP-AB | 100,00% | 2.881.886 | 0 |

A diferença B menos T3 em frete por equipe-ano foi de US$ -1.088.552. Desse valor, US$ -1.093.500 correspondem à mudança no adicional por empresas acima de E1. A parcela E1 aplica o preço básico da categoria a todas as viagens realizadas. A soma foi conciliada em centavos com a despesa registrada por ano, semente e divisão.

## Finanças e competição

![Presença e dívida em 100 temporadas](graficos/evolucao.png)

| Braço | Divisão | Entradas | Saídas | Caixa | Dívida | Logística | Crises | Insolvências | M3 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T3 | Bronze | 29,12 | 28,87 | 4,98 | 1,49 | 0,84 | 252 | 142 | 4,44% |
| T4 | Bronze | 28,11 | 27,91 | 5,73 | 0,46 | 0,84 | 49 | 20 | 0,62% |
| EXP-A | Bronze | 23,94 | 23,65 | 8,23 | 1,07 | 0,06 | 127 | 68 | 2,12% |
| EXP-B | Bronze | 29,06 | 28,86 | 5,15 | 1,46 | 0,71 | 250 | 137 | 4,28% |
| EXP-AB | Bronze | 23,68 | 23,47 | 8,23 | 1,00 | 0,03 | 112 | 79 | 2,47% |
| T3 | Silver | 80,07 | 79,27 | 14,92 | 3,37 | 3,62 | 113 | 64 | 2,29% |
| T4 | Silver | 75,42 | 74,85 | 15,55 | 1,55 | 3,23 | 51 | 24 | 0,86% |
| EXP-A | Silver | 75,19 | 74,14 | 22,06 | 2,79 | 1,48 | 79 | 56 | 2,00% |
| EXP-B | Silver | 79,90 | 79,02 | 14,87 | 3,56 | 2,90 | 114 | 55 | 1,96% |
| EXP-AB | Silver | 75,01 | 73,86 | 22,40 | 2,62 | 1,55 | 76 | 56 | 2,00% |
| T3 | Gold | 198,24 | 197,21 | 39,93 | 7,64 | 11,65 | 29 | 19 | 0,79% |
| T4 | Gold | 179,95 | 178,60 | 37,89 | 8,02 | 9,32 | 67 | 36 | 1,50% |
| EXP-A | Gold | 199,38 | 197,94 | 50,69 | 5,86 | 8,78 | 17 | 11 | 0,46% |
| EXP-B | Gold | 198,09 | 197,09 | 40,36 | 7,93 | 8,86 | 26 | 15 | 0,62% |
| EXP-AB | Gold | 199,14 | 197,64 | 52,24 | 5,51 | 8,23 | 18 | 7 | 0,29% |

Valores médios em milhões de US$ do ano 1 por equipe-ano, deflacionados por 1,03 elevado ao ano menos um. Entradas incluem empréstimos e saídas incluem serviço da dívida. Caixa e dívida são saldos finais. Na T4, a logística é medida pelo consumo para remover o efeito do pagamento antecipado. Crises e insolvências contam anos-equipe. O mesmo participante pode reincidir.

| Braço | Divisão | Subidas | Descidas | Campeãs | HHI | Perfil líder | Empates no topo | Anos sem pontos |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T3 | Bronze | 33 | 0 | 24,50 | 0,061 | 27,00% | 5 | 0 |
| T4 | Bronze | 0 | 0 | 16,00 | 0,078 | 29,00% | 3 | 0 |
| EXP-A | Bronze | 58 | 0 | 20,50 | 0,160 | 70,50% | 40 | 39 |
| EXP-B | Bronze | 17 | 0 | 20,50 | 0,071 | 26,00% | 2 | 0 |
| EXP-AB | Bronze | 55 | 0 | 20,00 | 0,192 | 74,50% | 68 | 68 |
| T3 | Silver | 57 | 33 | 32,00 | 0,040 | 21,00% | 5 | 0 |
| T4 | Silver | 0 | 0 | 14,00 | 0,080 | 28,50% | 4 | 0 |
| EXP-A | Silver | 124 | 58 | 29,50 | 0,046 | 54,50% | 4 | 3 |
| EXP-B | Silver | 69 | 17 | 29,00 | 0,046 | 26,50% | 4 | 0 |
| EXP-AB | Silver | 121 | 55 | 32,00 | 0,044 | 43,00% | 3 | 3 |
| T3 | Gold | 0 | 57 | 23,00 | 0,063 | 33,50% | 8 | 0 |
| T4 | Gold | 0 | 0 | 12,00 | 0,098 | 41,00% | 13 | 1 |
| EXP-A | Gold | 0 | 124 | 24,50 | 0,075 | 52,00% | 4 | 3 |
| EXP-B | Gold | 0 | 69 | 24,50 | 0,062 | 24,50% | 5 | 0 |
| EXP-AB | Gold | 0 | 121 | 26,00 | 0,074 | 39,50% | 4 | 3 |

Subidas e descidas contam mudanças efetivas por categoria de origem entre os anos 1 e 100. Campeãs distintas, concentração HHI e participação do perfil mais vencedor são médias dos dois mundos em 100 anos. HHI soma os quadrados das fatias de títulos por equipe. Empates e anos sem pontos contam temporadas-mundo. A T3 ordena empates pelo identificador da equipe. Um título sem pontos não comprova superioridade esportiva.

## Semáforo de aceite

| Critério | T3 | T4 | EXP-A | EXP-B | EXP-AB | T4 parcial (40) |
| --- | --- | --- | --- | --- | --- | --- |
| D26-A · integridade | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 1/2 · 1 pendente | 🟢 40/40 |
| M1 · sessões ≥ 99% | 🔴 0/2 | 🔴 0/2 | 🔴 0/2 | 🔴 0/2 | 🔴 0/2 | 🔴 0/40 |
| M2 · unidades ≥ 50% | 🔴 0/2 | 🔴 0/2 | 🟢 2/2 | 🔴 0/2 | 🟢 2/2 | 🔴 0/40 |
| M3 · insolvência < 10% ao ano | 🟡 1/2 | 🟢 2/2 | 🟢 2/2 | 🟡 1/2 | 🟢 2/2 | 🟡 39/40 |
| D26-B · insolvência inicial < 2% | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 40/40 |
| Pequenas da Bronze em crise até T5 ≤ 30% | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 40/40 |
| Crises anuais desde T5 ≤ 10% | 🔴 0/2 | 🟢 2/2 | 🟡 1/2 | 🔴 0/2 | 🟡 1/2 | 🟡 27/40 |
| Bronze ≥ 22 GPs | 🟢 2/2 | 🟢 2/2 | 🔴 0/2 | 🟢 2/2 | 🔴 0/2 | 🟢 40/40 |
| Bronze → Gold entre 25% e 70% | 🟢 2/2 | 🔴 0/2 | 🔴 0/2 | 🟢 2/2 | 🔴 0/2 | 🔴 0/40 |
| HHI Gold ≤ 0,25 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 40/40 |
| Ao menos seis campeãs Gold | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟢 40/40 |
| Perfil líder ≤ 40% | 🟢 2/2 | 🟡 1/2 | 🔴 0/2 | 🟢 2/2 | 🟡 1/2 | 🟡 32/40 |
| Contratações T5 | 🟢 2/2 | 🔴 0/2 | 🟡 1/2 | 🟡 1/2 | 🟢 2/2 | 🟡 1/40 |
| Contratações T30 | 🟢 2/2 | 🟡 1/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟡 12/40 |
| Contratações T100 | 🟢 2/2 | 🟡 1/2 | 🟢 2/2 | 🟢 2/2 | 🟢 2/2 | 🟡 22/40 |
| Idade Bronze | 🔴 0/2 | 🔴 0/2 | 🔴 0/2 | 🔴 0/2 | 🔴 0/2 | 🟡 8/40 |
| Idade Silver | 🟡 1/2 | 🔴 0/2 | 🔴 0/2 | 🟡 1/2 | 🔴 0/2 | 🟡 10/40 |
| Idade Gold | 🟡 1/2 | 🟡 1/2 | 🔴 0/2 | 🔴 0/2 | 🔴 0/2 | 🟡 8/40 |
| D85 01–05 | 🟢 24,00 | 🟢 23,00 | 🔴 0,00 | 🟢 24,00 | 🔴 0,00 | 🟢 23,00 |
| D85 06–20 | 🟢 24,00 | 🟢 24,00 | 🔴 0,00 | 🟢 24,00 | 🔴 0,00 | 🟢 24,00 |
| D85 21–50 | 🟢 24,00 | 🟢 23,00 | 🔴 0,00 | 🟢 24,00 | 🔴 0,00 | 🟢 23,00 |
| D85 51–100 | 🟢 24,00 | 🟢 23,00 | 🔴 0,00 | 🟢 24,00 | 🔴 0,00 | 🟢 23,00 |

Verde indica aprovação de todos os mundos, amarelo de parte deles e vermelho de nenhum. D85 apresenta a mediana entre mundos das medianas dos GPs por equipe-ano na Bronze. A cor compara o resultado com 22. A tabela [D85](tabelas/D85.csv) inclui médias e medianas das três categorias. A T4 de 40 mundos abrange 530001–530040 e inclui as duas sementes comuns. Os dois diretórios incompletos foram excluídos.

D26-A usa integridade por mundo e repetição no portão. D26-B usa os critérios da T3. O recorte de pequenas equipes considera as seis da Bronze de idade inicial até dois anos. Os critérios de títulos da Gold usam anos 51–100. Contratações exigem um funcionário e 0,3 piloto por equipe em média no ano. O módulo da correlação entre idade inicial e pontos deve cair à metade até T5 frente a T1. Correlações indefinidas não passam.

### Indicadores por semente

| Braço | Semente | M1 | M2 | M2 por gasto | M2 na primeira instalação | M3 anual máx. | Anos fora | Identidades insolventes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T3 | 530001 | 95,08% | 43,72% | 45,28% | 43,73% | 11,90% | 1 | 95,24% |
| T3 | 530002 | 95,54% | 43,37% | 44,43% | 43,38% | 9,52% | 0 | 90,48% |
| T4 | 530001 | 79,14% | 23,57% | 30,02% | n/d | 7,14% | 0 | 61,90% |
| T4 | 530002 | 78,07% | 23,58% | 29,48% | n/d | 7,14% | 0 | 64,29% |
| EXP-A | 530001 | 43,74% | 100,00% | 100,00% | 100,00% | 9,52% | 0 | 83,33% |
| EXP-A | 530002 | 46,06% | 100,00% | 100,00% | 100,00% | 7,14% | 0 | 85,71% |
| EXP-B | 530001 | 95,31% | 44,34% | 45,75% | 44,35% | 7,14% | 0 | 90,48% |
| EXP-B | 530002 | 95,64% | 44,52% | 45,40% | 44,54% | 11,90% | 1 | 100,00% |
| EXP-AB | 530001 | 44,83% | 100,00% | 100,00% | 100,00% | 9,52% | 0 | 83,33% |
| EXP-AB | 530002 | 44,72% | 100,00% | 100,00% | 100,00% | 9,52% | 0 | 88,10% |

M1 usa 96 sessões por equipe-ano. M2 exclui reparos e abertura. A primeira instalação considera uma vez cada identificador de peça. M3 falha quando cinco ou mais das 42 equipes se tornam insolventes em qualquer ano. A fração de identidades afetadas conta cada equipe uma única vez por mundo. Os valores anuais constam em [crises](tabelas/crises.csv).

### T4 suspensa

| Braço | Divisão | Sessões | GPs/equipe-ano | Fabricadas | M2 | Projetos | Caixa (mi) | Crises | Insolvências |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T4_40 | Bronze | 78,14% | 18,65 | 1.080.483 | 17,65% | 600.098 | 5,90 | 921 | 515 |
| T4_40 | Silver | 78,79% | 18,48 | 1.676.121 | 22,71% | 594.792 | 15,90 | 853 | 464 |
| T4_40 | Gold | 77,66% | 17,67 | 2.308.577 | 28,97% | 319.626 | 37,64 | 1.232 | 702 |

Os totais desta seção têm vinte vezes a exposição da comparação pareada. A T4 combina D105 a D112, incluindo vencimento de projetos e antecipação de serviços. Nenhuma diferença com a T4 identifica isoladamente o efeito do mercado ou do transporte. A T4 não guardou carga por carro, primeiras instalações, montagem, materiais físicos, estoque diário ou ocupação diária dos centros no formato desta rodada. Campos vazios indicam indisponibilidade.

## Validação técnica e arquivos

Controle [T3 publicada](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/commit/78b952b932acaa14f158e7a85eade55ff7e76857) · [Código executado](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/commit/8df491aad169a785f73503db904852401266a63d) · [Suíte independente](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/commit/a2f28f5c93f590a43fd393ce56646eb265617407)

As chaves A e B são independentes. A suprime ofertas semanais e mensais, compras novas, usadas, expressas e emergenciais. A T3 mantém seus próprios componentes iniciais, lacunas de projeto, matéria-prima, pneus, reparos, venda para terceiros, sucata e reciclagem. Nenhuma peça gratuita foi acrescentada. B altera apenas a capacidade de extras e o respectivo limite de escolha da transportadora.

Os testes locais verificaram combinações de chaves, ausência de geração, fabricação como opção única, bloqueio de resgate, capacidades e escolha de transportadora. O contrato do PR 99 verificou o modelo-base com as chaves desligadas e os registros financeiros do controle. As regras experimentais de B são conferidas nos testes específicos e em cada manifesto de viagem.

| Verificação | Quantidade | Unidade | Resultado |
| --- | --- | --- | --- |
| Herdados da T3 | 42 | testes | Passou |
| Chaves industriais e frete | 6 | testes | Passou |
| Contrato PR 99 no portão | 957 | testes | Passou |
| Regressão T3 | 2 | mundos | Passou |
| Reprodutibilidade dos braços | 5 | mundos | Passou |
| Repetição EXP-AB 530001 | 1 | mundo | Suspensa |
| Contrato PR 99 pós-execução | 1 | suíte | Pendente |
| Balanços financeiros e físicos | 25200 | anos-equipe | Passou |
| Ausência de ofertas e compras em A e AB | 16800 | anos-equipe | Passou |
| Limites por carro e equipe | 284978 | viagens B e AB | Passou |
| Integridade da T4 suspensa | 40 | mundos completos | Passou |

A comparação byte a byte do controle cobre nove saídas e o manifesto de cada mundo. As seis execuções concluídas guardam hashes dos nove fluxos originais antes da compactação do conjunto local. Cada repetição concluída compara esses hashes e os bytes dos arquivos retidos, incluindo dados anuais e instrumentação. Os testes financeiros conferem abertura mais entradas menos saídas contra fechamento, continuidade entre anos e teto. O balanço de peças concilia estoque inicial, nascimentos, estoque final, estudos e vendas. As vendas de materiais têm contabilidade separada.

A coleta industrial da regressão acrescenta contadores separados dos arquivos da T3. O processamento posterior das primeiras instalações lê a referência do controle e as saídas por unidade nos braços novos. Os dados brutos e os checkpoints permanecem locais. O script rodada.sh pressupõe esses controles locais, o inventário fase29/t4.sha256, os catálogos em model e a suíte do PR 99 ao lado de sim_eco_004. O arquivo [inventario_T4](tabelas/inventario_T4.csv) contém os pares de caminho e hash do inventário. A consolidação parcial usa analise29.py, resultados.py e relatorio.py.

Saldos e fluxos nominais brutos estão em centavos, colunas com sufixo real em US$ do ano 1, taxas em frações e contagens em unidades. As siglas B, S e G correspondem a Bronze, Silver e Gold. As tabelas de temporadas e contrastes usam duas sementes. T4_40 identifica o acumulado histórico. [categorias_mundos](tabelas/categorias_mundos.csv) e [mundos](tabelas/mundos.csv) guardam todas as sementes. Os resultados são descritivos, sem recalibração.

[Manifesto SHA-256](SHA256SUMS) · [Código](src) · [Gráficos](graficos)

[D85](tabelas/D85.csv) · [assoalho_GP1](tabelas/assoalho_GP1.csv) · [ausencias](tabelas/ausencias.csv) · [bloqueios_tipo](tabelas/bloqueios_tipo.csv) · [casos_recusa](tabelas/casos_recusa.csv) · [categorias](tabelas/categorias.csv) · [categorias_mundos](tabelas/categorias_mundos.csv) · [centros](tabelas/centros.csv) · [classificacao](tabelas/classificacao.csv) · [cobertura_centros](tabelas/cobertura_centros.csv) · [contrastes](tabelas/contrastes.csv) · [crises](tabelas/crises.csv) · [determinismo](tabelas/determinismo.csv) · [equipes_EXP-A_530001](tabelas/equipes_EXP-A_530001.csv) · [equipes_EXP-A_530002](tabelas/equipes_EXP-A_530002.csv) · [fabricadas](tabelas/fabricadas.csv) · [fretes](tabelas/fretes.csv) · [geral](tabelas/geral.csv) · [idade](tabelas/idade.csv) · [industria_ano](tabelas/industria_ano.csv) · [industria_divisao](tabelas/industria_divisao.csv) · [industria_geral](tabelas/industria_geral.csv) · [industria_semente](tabelas/industria_semente.csv) · [inventario_T4](tabelas/inventario_T4.csv) · [manifestos_mundos](tabelas/manifestos_mundos.csv) · [metas](tabelas/metas.csv) · [montagem](tabelas/montagem.csv) · [montagem_inicial](tabelas/montagem_inicial.csv) · [mundos](tabelas/mundos.csv) · [observacao_verificada](tabelas/observacao_verificada.csv) · [perfis](tabelas/perfis.csv) · [primeiras_instalacoes](tabelas/primeiras_instalacoes.csv) · [saude](tabelas/saude.csv) · [semaforo](tabelas/semaforo.csv) · [status](tabelas/status.csv) · [suspensao](tabelas/suspensao.csv) · [temporadas](tabelas/temporadas.csv) · [testes](tabelas/testes.csv) · [titulos](tabelas/titulos.csv) · [transportadoras](tabelas/transportadoras.csv)
