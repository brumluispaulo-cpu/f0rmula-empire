# FEM-CDX · Relatório do coordenador · T3

**T3 = T2 + D104.** 8 mundos V2 de 100 temporadas, 42 equipes por mundo e sementes 530001–530008. Foram observados 33.600 anos-equipe. A única regra experimental adicionada foi o piso de qualidade. Os parâmetros e a política de compra e fabricação foram preservados.

| Resultado | T2 | T3 | Diferença |
| --- | --- | --- | --- |
| Participação nas sessões | 94,91% | 95,52% | 0,60 p.p. |
| Fabricação entre as aquisições | 35,95% | 43,67% | 7,71 p.p. |
| Anos-mundo com pelo menos 10% de equipes insolventes | 4 | 3 | -1 |
| Anos-mundo acima do limite anual de crises desde a temporada 5 | 48 | 23 | -25 |

O piso elevou pelo menos um atributo em **90,35% dos desenvolvimentos concluídos** e **31,16% das unidades elegíveis**. Nenhuma das 736.859 unidades elegíveis ficou abaixo do mínimo em qualquer atributo protegido. Na fabricação total, incluindo as isenções, 10,28% das unidades tiveram ao menos um atributo elevado diretamente na etapa de fabricação. A regressão sem piso e a repetição com piso passaram byte a byte no portão de 530001 e 530002.

## Semáforo de aceite

| Indicador | C3 | T2 | T | F123 | T3 |
| --- | --- | --- | --- | --- | --- |
| D26-A · integridade | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 |
| M1 · sessões ≥ 99% | n/d | 🔴 0/8 | n/d | n/d | 🔴 0/8 |
| M2 · fabricação ≥ 50% | 🔴 0/8 | 🔴 0/8 | 🔴 0/8 | 🔴 0/8 | 🔴 0/8 |
| M3 · insolvência < 10% em cada ano | 🟡 2/8 | 🟡 4/8 | 🟡 4/8 | 🔴 0/8 | 🟡 5/8 |
| Insolvência inicial < 2% | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 |
| Pequenas Bronze em crise até T5 ≤ 30% | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 |
| Crises anuais desde T5 ≤ 10% | 🔴 0/8 | 🔴 0/8 | 🔴 0/8 | 🔴 0/8 | 🔴 0/8 |
| Bronze ≥ 22 GPs | 🟡 7/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 |
| Bronze → Gold entre 25% e 70% | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟡 4/8 | 🟢 8/8 |
| HHI Gold ≤ 0,25 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 |
| Campeãs Gold ≥ 6 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 |
| Perfil líder ≤ 40% | 🟢 8/8 | 🟡 7/8 | 🟢 8/8 | 🟢 8/8 | 🟡 6/8 |
| Contratações no ano 5 | 🟢 8/8 | 🟡 5/8 | 🟡 4/8 | 🟡 4/8 | 🟡 5/8 |
| Contratações no ano 30 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 |
| Contratações no ano 100 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 | 🟢 8/8 |
| Vantagem por idade cai à metade em B | 🟡 3/8 | 🟡 1/8 | 🟡 1/8 | 🟡 6/8 | 🟡 1/8 |
| Vantagem por idade cai à metade em S | 🔴 0/8 | 🟡 3/8 | 🟡 4/8 | 🟡 3/8 | 🟡 3/8 |
| Vantagem por idade cai à metade em G | 🟡 1/8 | 🔴 0/8 | 🟡 2/8 | 🟡 4/8 | 🟡 1/8 |
| D85 · 01–05 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 |
| D85 · 06–20 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 |
| D85 · 21–50 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 |
| D85 · 51–100 | 🔴 8,75 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 | 🟢 24,00 |

As diferenças entre percentuais usam os dados antes do arredondamento. As frações indicam mundos aprovados. Verde significa todos, amarelo parte e vermelho nenhum. D26-A reúne integridade por mundo e os controles de repetição no portão. Para os braços históricos, foram usadas as validações registradas e a reconferência dos anuais. As linhas entre M3 e D85 compõem D26-B. Contratações exigem pelo menos um funcionário e 0,3 piloto por equipe no mesmo ano. Os indicadores de títulos da Gold usam os anos 51–100. A vantagem por idade compara o módulo da correlação entre idade inicial e pontos nos anos 5 e 1. Ver [metas](tabelas/metas.csv), [saúde econômica](tabelas/saude.csv) e [idade](tabelas/idade.csv).

D85 usa a mediana entre mundos das medianas de GPs por equipe-ano Bronze. O limiar de cada janela é 22. A tabela a seguir mostra a mediana das médias para registrar a concentração de ausências.

| Janela | C3 | T2 | T | F123 | T3 |
| --- | --- | --- | --- | --- | --- |
| 01–05 | 23,72 | 23,96 | 23,92 | 23,84 | 23,98 |
| 06–20 | 21,93 | 22,60 | 22,42 | 22,25 | 22,59 |
| 21–50 | 20,99 | 22,23 | 22,04 | 21,94 | 22,40 |
| 51–100 | 11,11 | 22,17 | 22,20 | 21,88 | 22,43 |

## D104 · efeito direto do piso

O piso de 40 incide em confiabilidade, durabilidade e cada atributo de desempenho na escala de 0 a 100. Para peso, arrasto e outros atributos de sentido inverso, 100 corresponde ao menor valor físico. O desenvolvimento é contado uma vez na versão escolhida após as revisões. Cada alternativa usa o real com piso para formar a estimativa com a margem vigente. Na fabricação, a aplicação vem depois da variação individual. Ambas as condições começam em 100%. A complexidade continua livre.

| Etapa | Regime | Total | Com 40 | % com 40 | Elevados | % elevados | Abaixo de 40 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Desenvolvimento | elegível | 182.330 | 164.731 | 90,35% | 164.731 | 90,35% | 0 |
| Unidade | D10 | 104.277 | 0 | 0,00% | 0 | 0,00% | 71.506 |
| Unidade | D54 | 1.391.598 | 23.961 | 1,72% | 0 | 0,00% | 1.391.598 |
| Unidade | elegível | 736.859 | 683.563 | 92,77% | 229.621 | 31,16% | 0 |

Cada linha conta objetos distintos. Basta um atributo protegido igual a 40 para entrar em “Com 40”. “Elevados” exige correção efetiva em pelo menos um atributo na própria etapa. Uma unidade pode herdar 40 do projeto sem nova elevação. “Abaixo de 40” também usa pelo menos um atributo protegido. As condições podem coexistir nas exceções. A D10 segue a leitura provisória A1, com isenção dos projetos iniciais até o primeiro desenvolvimento. A D54 preserva o projeto adaptado e suas unidades até a conclusão de qualquer modalidade de desenvolvimento do componente. Testes e estudos não encerram isenções. Unidades existentes, abertura e compras externas permanecem intactas.

### Atributos elegíveis e complexidade de controle

| Etapa | Atributo | Observações | Antes | Depois | Em 40 | Elevados | Ganho médio | Ganho entre elevados |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Desenvolvimento | Complexidade | 182.330 | 40,783 | 40,783 | 0,00% | 0,00% | 0,000 | n/d |
| Desenvolvimento | Confiabilidade | 182.330 | 42,871 | 46,173 | 23,44% | 23,44% | 3,301 | 14,082 |
| Desenvolvimento | Desempenho | 1.047.078 | 38,844 | 44,309 | 48,53% | 48,53% | 5,465 | 11,260 |
| Desenvolvimento | Durabilidade | 182.330 | 56,524 | 56,583 | 2,03% | 2,03% | 0,059 | 2,895 |
| Unidade | Complexidade | 736.859 | 41,657 | 41,657 | 0,00% | 0,00% | 0,000 | n/d |
| Unidade | Confiabilidade | 736.859 | 44,112 | 44,257 | 38,61% | 3,20% | 0,145 | 4,527 |
| Unidade | Desempenho | 4.287.762 | 42,791 | 43,161 | 55,57% | 9,47% | 0,369 | 3,900 |
| Unidade | Durabilidade | 736.859 | 55,258 | 55,446 | 6,38% | 3,89% | 0,188 | 4,832 |

O levantamento é a diferença em pontos entre o valor calculado antes da aplicação e o resultado imediato. A média geral inclui zeros. A última coluna restringe a média aos valores elevados. Desempenho aqui conta cada atributo físico individualmente. Na complexidade, “Em 40” é apenas frequência de igualdade. As posições físicas a menos de 10⁻¹⁰ ponto de 40 são tratadas como 40 para neutralizar erros de conversão numérica.

Detalhamento por categoria, posição do ciclo e atributo em [todos os resultados](tabelas/piso_atributos.csv), [elegíveis](tabelas/piso_elegiveis.csv), [exceções](tabelas/piso_excecoes.csv) e [contagens de objetos](tabelas/piso_casos.csv). No [MED-02 com marcação](tabelas/MED02_piso.csv), cada linha agrega unidades na aquisição ou abertura. `piso_aplicado` lista os atributos elevados na unidade e “-” indica lista vazia. `excecao` distingue d10, d54, nenhuma e fora do universo da fabricação. `peso` conta unidades.

### Fabricada / nova externa por posição no ciclo de cinco anos

| Posição | Conf. T2 | Conf. T3 | Desempenho T2 | Desempenho T3 |
| --- | --- | --- | --- | --- |
| 1 | 18,05 / 39,47 | 23,58 / 39,64 | 10,36 / 38,70 | 17,67 / 38,71 |
| 2 | 20,65 / 39,58 | 27,64 / 39,71 | 12,37 / 38,70 | 22,42 / 38,70 |
| 3 | 22,72 / 39,57 | 30,50 / 39,65 | 13,97 / 38,71 | 25,70 / 38,70 |
| 4 | 24,58 / 39,59 | 33,05 / 39,62 | 15,45 / 38,71 | 28,45 / 38,70 |
| 5 | 27,76 / 39,69 | 36,36 / 39,66 | 17,90 / 38,70 | 32,04 / 38,70 |

Cada célula traz as médias da fabricada e da nova externa, nessa ordem. Entram todas as fabricadas, inclusive as isentas, e as compras normais, expressas e de emergência. Cada peça tem peso unitário e seu desempenho é a média dos atributos normalizados. Na T3 a confiabilidade fabricada atingiu a da nova em 0 de cinco posições e o desempenho em 0 de cinco. A composição por tipo e projeto varia entre os braços. As diferenças entre braços incluem as decisões posteriores ao piso. Somente as medições antes e depois na mesma aplicação isolam o levantamento imediato.

| Origem T3 | Peças | Condição | Conf. | Dur. | Complex. | Desempenho | Preço real (US$) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| emergencia | 65.755 | 100,00 | 38,67 | 38,70 | 38,71 | 38,71 | 443.366,51 |
| expresso | 53.380 | 100,00 | 40,72 | 39,57 | 38,72 | 38,70 | 274.963,19 |
| fabrica | 2.232.734 | 100,00 | 30,45 | 58,77 | 44,68 | 25,50 | 235.847,20 |
| normal | 2.042.179 | 100,00 | 39,66 | 39,11 | 38,71 | 38,70 | 233.103,98 |
| usada | 719.081 | 62,73 | 29,79 | 29,11 | 38,72 | 36,77 | 168.738,48 |

### Composição das fabricadas por posição do ciclo

| Posição | Elegíveis | Conf. / desempenho | D54 | Conf. / desempenho | D10 | Conf. / desempenho |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 5,32% | 42,51 / 41,97 | 92,47% | 21,51 / 15,58 | 2,20% | 64,68 / 46,81 |
| 2 | 23,34% | 42,93 / 42,33 | 72,78% | 20,76 / 14,76 | 3,88% | 64,85 / 46,22 |
| 3 | 34,84% | 43,55 / 42,82 | 60,37% | 20,25 / 14,22 | 4,79% | 64,77 / 45,89 |
| 4 | 43,56% | 44,24 / 43,30 | 50,56% | 19,71 / 13,64 | 5,87% | 64,86 / 45,72 |
| 5 | 54,17% | 45,23 / 43,99 | 39,51% | 19,64 / 13,45 | 6,32% | 64,91 / 45,76 |

As porcentagens dividem o total fabricado de cada posição em três grupos. As unidades adaptadas da D54 representaram 62,33% da fabricação total. Em todas as posições do ciclo, as médias de confiabilidade e desempenho das unidades elegíveis superaram as da nova externa. Ao incluir as isentas, ambas as médias da fabricação ficaram abaixo das externas nas cinco posições. Os valores por regime usam as mesmas unidades da comparação com a externa. Ver [MED-02 por regime](tabelas/MED02_regime.csv).

## Participação, produção e finanças

| Indicador | C3 | T2 | T | F123 | T3 |
| --- | --- | --- | --- | --- | --- |
| M1 · sessões | n/d | 94,91% | n/d | n/d | 95,52% |
| Teto de M1 inferido dos GPs | 95,64% | 98,51% | 98,60% | 98,02% | 98,69% |
| M2 · obtidas | 39,34% | 35,95% | 21,91% | 6,55% | 43,67% |
| M2 · primeira instalação | n/d | 35,96% | 21,93% | n/d | 43,68% |
| M2 · por desembolso | 40,41% | 39,33% | 28,43% | 3,56% | 44,78% |
| M3 · anos-equipe | 2,89% | 2,87% | 3,28% | 3,87% | 2,57% |
| M3 · equipes com insolvência | 95,54% | 92,56% | 94,64% | 97,02% | 91,37% |
| Anos-equipe em crise por mundo | 199,38 | 209,12 | 230,25 | 285,50 | 186,62 |
| Anos-equipe insolventes por mundo | 121,25 | 120,62 | 137,62 | 162,75 | 107,75 |
| Caixa real médio (US$) | 19.320.285 | 17.962.607 | 19.415.690 | 15.862.892 | 18.241.588 |
| Dívida real média (US$) | 4.586.044 | 4.193.541 | 3.845.302 | 4.841.503 | 3.903.415 |
| GPs médios da Bronze | 15,98 | 22,35 | 22,28 | 22,06 | 22,50 |
| Compras de usadas | 154.901 | 104.459 | 3.190 | 4.830 | 89.885 |
| Preço real de usada com frete (US$) | 160.284 | 160.148 | 167.483 | 160.388 | 168.740 |
| Reservas obsoletas na virada | n/d | 0 | 0 | 9.460 | 0 |
| Custo real dessas reservas (US$) | n/d | 0 | 0 | 2.559.132.043 | 0 |
| Ociosidade de fábrica | n/d | 94,38% | 96,52% | 99,11% | 93,73% |
| Ausências por prazo · B | 22.496,00 | 0,88 | 0,25 | 0,00 | 1,50 |
| Ausências por prazo · S | 4.165,75 | 3,50 | 0,12 | 0,00 | 3,50 |
| Ausências por prazo · G | 3.033,00 | 0,75 | 0,00 | 0,00 | 0,88 |

Médias de mundos, com ociosidade ponderada por vagas-dia. Valores reais em US$ do primeiro ano, deflacionados a 3% ao ano. Caixa e dívida são saldos de fechamento por equipe-ano. Ausências por prazo contam carros-GP. O saldo obsoleto na transição não inclui vendas antecipadas. “n/d” indica falta de série equivalente. Para C3, T e F123 há GPs disputados, sem as quatro presenças por fim de semana. O teto de M1 considera apenas as ausências certas de corrida.

| Semente | M1 | M2 obtidas | M2 valor | Anos-equipe insolventes | Pico M3 | Anos fora | Equipes afetadas |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 530001 | 95,08% | 43,72% | 45,28% | 113 | 11,90% | 1 | 95,24% |
| 530002 | 95,54% | 43,37% | 44,43% | 112 | 9,52% | 0 | 90,48% |
| 530003 | 95,74% | 43,15% | 44,03% | 114 | 11,90% | 1 | 95,24% |
| 530004 | 95,52% | 43,48% | 44,46% | 109 | 9,52% | 0 | 83,33% |
| 530005 | 95,82% | 43,63% | 44,92% | 103 | 9,52% | 0 | 92,86% |
| 530006 | 95,34% | 44,02% | 44,98% | 103 | 9,52% | 0 | 90,48% |
| 530007 | 95,63% | 43,89% | 45,34% | 107 | 9,52% | 0 | 90,48% |
| 530008 | 95,46% | 44,08% | 44,78% | 101 | 11,90% | 1 | 92,86% |

### M1 · presença por categoria

| Categoria | Presenças | Previstas | Taxa | Anos-equipe < 99% | Aceitas | TL1 | TL2 | Q | GP |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Global | 3.080.966 | 3.225.600 | 95,52% | 26,87% | 0 | 96,17% | 95,85% | 95,28% | 94,77% |
| Bronze | 1.156.533 | 1.228.800 | 94,12% | 25,57% | 0 | 94,45% | 94,30% | 93,99% | 93,74% |
| Silver | 1.032.543 | 1.075.200 | 96,03% | 22,58% | 0 | 96,61% | 96,32% | 95,81% | 95,39% |
| Gold | 891.890 | 921.600 | 96,78% | 33,59% | 0 | 97,94% | 97,38% | 96,37% | 95,42% |

Cada equipe tem 96 sessões anuais e comparece se ao menos um carro iniciar a sessão. Uma ausência já reduz o ano a menos de 99%. O modelo sorteia incidentes com dano após a largada, uma vez por carro. Não há duas sessões seguidas com dano que justifiquem uma falta posterior no mesmo fim de semana. Houve 144.634 ausências. O registro mais frequente foi **caixa logistica**, com 62.772 (43,40%). Em empate entre carros, os motivos simultâneos aparecem combinados. Ver [motivos por categoria](tabelas/ausencias_M1.csv).

### M2 · fabricação

A meta de 50% é medida pela média entre mundos das frações fabricadas sobre as unidades obtidas. Abertura e reparos ficam de fora. No total agrupado foram 2.232.734 fabricadas entre 5.113.129 aquisições. Motor, câmbio e ERS tiveram 667.331 unidades fabricadas e nenhuma comprada. Excluídos esses tipos, a fabricação representou 35,21% das aquisições. A primeira instalação conta cada unidade uma vez. A parcela por valor usa os desembolsos nominais de fabricação e compra, com frete e descontando materiais em estoque.

### M3 · insolvência e crises

O limite anual de insolvência permite até quatro das 42 equipes. A T3 teve 862 anos-equipe insolventes e 307 de 336 identidades equipe-mundo com ao menos uma insolvência. As identidades foram preservadas sem encerramento ou substituição. A crise é registrada aos 90 dias de atraso e a insolvência aos 120. Em 3 dos 800 anos-mundo houve pelo menos cinco equipes insolventes. Os casos foram 530001 (ano 26), 530003 (ano 98), 530008 (ano 78), com cinco equipes insolventes em cada um. O indicador anual de crise ultrapassou 10% em 23 de 768 anos-mundo desde a temporada 5. Ver [insolvências](tabelas/insolvencias.csv) e [crises](tabelas/crises_anuais.csv).

### Diferenças médias nas mesmas sementes · T3 menos referência

| Referência | Pares | Fabricação (p.p.) | GPs Bronze | Crises | Insolvências | Dívida real (US$) |
| --- | --- | --- | --- | --- | --- | --- |
| C3 | 8 | 4,33 | 6,52 | -12,75 | -13,50 | -682.629 |
| F123 | 8 | 37,12 | 0,44 | -98,88 | -55,00 | -938.088 |
| T | 8 | 21,75 | 0,21 | -43,62 | -29,88 | 58.113 |
| T2 | 8 | 7,71 | 0,15 | -22,50 | -12,88 | -290.126 |

## MED-04 · destinos das vendas em T3

| Destino | Unidades | US$ nominais | US$ do ano 1 |
| --- | --- | --- | --- |
| Mercado de terceiros | 35.147 | 27.901.459.373,92 | 4.409.513.660,85 |
| Reciclagem | 181.828 | 76.230.801.517,40 | 12.428.658.517,51 |
| Sucata | 4.892.378 | 600.090.639.430,12 | 98.608.294.224,11 |
| Materiais | 0 | 0,00 | 0,00 |

As vendas retiram as unidades de circulação. O mercado independente gerou 3.225.600 ofertas de usadas, com 719.081 compras e 2.506.519 expirações. A seleção de novas semanais teve confiabilidade média 39,689 contra 38,70. Ver [seleção](tabelas/selecao.csv) e [utilidade e custo por origem](tabelas/E10_origem.csv).

## Procedência e verificações

Base T2 [`c24aa41`](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/commit/c24aa41eb8b35ae43d22c2dd62e63acda1c24b14). [Continuação 27](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/323716e8b058408d18c6ee8542eb19d6df5222e7/docs/coordenacao/sim-eco-004/COMANDOS.md), [D104](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/323716e8b058408d18c6ee8542eb19d6df5222e7/docs/coordenacao/ECO-003-QUALIDADE-FABRICADAS.md) e [revisão 2.6](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/323716e8b058408d18c6ee8542eb19d6df5222e7/docs/coordenacao/sim-eco-004/REV-2-6-PISO-QUALIDADE.md) no commit `323716e8b058408d18c6ee8542eb19d6df5222e7`. Versão experimental local T3-fase27, identificada pelo [inventário de código](tabelas/versao.csv) com SHA-256 `341cf03bf276a00115fe553ba1a1f0074270f103109a2f2d2f7727dd92b49f1e`.

Passaram TQ1–TQ13, os 29 testes locais herdados, os ensaios de distribuição e conversão e os 957 testes do contrato #99. A comparação direta por bytes incluiu sete arquivos e o manifesto de cada mundo na regressão T2 e nove arquivos e o manifesto na repetição T3, com os dois agregados adicionais da D104. Os [hashes por mundo](tabelas/hashes_mundos.csv) registram as duas verificações. Também foram conferidos caixa, custos em centavos, conservação física, transações, capacidade, sessões e totais de desenvolvimentos e peças. O pacote reduzido inclui o relatório, [tabelas](tabelas/) e [SHA256SUMS](SHA256SUMS).
