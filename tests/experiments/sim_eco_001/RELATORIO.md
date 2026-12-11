# SIM-ECO-001 — Simulação econômica longitudinal

**Fórmula Empire · FEM-CDX · 11 de dezembro de 2026**

Foram executados **552 mundos-cenário** em **33 configurações**,
com **1.705.200 equipes-temporada** e **2.923.200 eventos de campeonato**.
A configuração principal acompanha as mesmas 42 equipes em 128 mundos durante 100 temporadas e inclui
o corte de 40% do valor-base dos investidores e o redutor adicional por caixa livre.

**Bronze tem o maior risco de perder participação esportiva.** Na temporada 30, a equipe mediana
fechou com US$ 0,00 mi de caixa real e perdeu 21 de 24 GPs.
No ano 100, 63,5% iniciaram pelo menos um episódio de insolvência naquele ano.
Das 768 pequenas que começaram no Bronze, 432 chegaram ao Silver
e 356 passaram também pelo Gold em algum momento. A organização pode subir após um episódio
de crise. Para a coorte marcada como jogador, 84,4% acionaram o marcador de
encerramento após 90 dias em Bronze até a temporada 100.

**O experimento não demonstrou acúmulo real indefinido entre campeãs.** O Gold teve mediana de caixa real
de US$ 115,75 mi no ano 50 e US$ 78,75 mi no 100. Entre as 143 equipes
que disputavam Gold nos dois marcos e somaram dez títulos ou mais entre os anos 51 e 100,
o caixa real cresceu US$ 67,66 mi na mediana das diferenças pareadas.
Ao mesmo tempo, o P95 de caixa real do Gold ainda era US$ 243,89 mi no ano 100.
O horizonte de 100 temporadas mede persistência e concentração. Um limite matemático para o patrimônio
exigiria pressupostos adicionais sobre a economia e seus fluxos recorrentes.

![Caixa, uso do teto, insolvência e participação por categoria](results/charts/longitudinal.png)

## 1. Resultados nos sete horizontes

Valores monetários em US$ milhões. Caixa real, patrimônio real e resultado real usam dólares da estreia. A utilização do teto inclui despesa regulada incorrida, inclusive quando vencida.

| Ano | Categoria | Caixa nominal | Caixa real | Patrimônio real | Lucro real | Teto | Insolvência | GPs perdidos | Níveis de instalações |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Bronze | 0,0 | 0,0 | -0,3 | -1,5 | 39,9% | 95,8% | 14 | 4 |
| 1 | Silver | 0,0 | 0,0 | 0,4 | -3,7 | 40,7% | 96,5% | 12 | 12 |
| 1 | Gold | 3,0 | 3,0 | 10,3 | 1,4 | 39,9% | 86,0% | 7 | 21 |
| 5 | Bronze | 1,1 | 1,0 | 2,3 | 1,3 | 33,1% | 52,4% | 13 | 4 |
| 5 | Silver | 8,3 | 7,4 | 13,1 | 4,1 | 37,8% | 56,6% | 6 | 16 |
| 5 | Gold | 64,9 | 57,7 | 72,7 | 8,7 | 38,2% | 29,0% | 0 | 40 |
| 10 | Bronze | 0,7 | 0,5 | 2,8 | 1,1 | 28,1% | 62,9% | 15 | 8 |
| 10 | Silver | 12,5 | 9,6 | 15,3 | 3,5 | 40,1% | 49,4% | 5 | 20 |
| 10 | Gold | 122,9 | 94,2 | 111,4 | 2,7 | 38,8% | 21,5% | 0 | 40 |
| 20 | Bronze | 0,0 | 0,0 | 2,1 | 1,0 | 19,3% | 63,9% | 19 | 12 |
| 20 | Silver | 25,1 | 14,3 | 21,1 | 2,4 | 43,3% | 32,7% | 0 | 20 |
| 20 | Gold | 212,8 | 121,4 | 138,4 | 4,0 | 38,8% | 12,9% | 0 | 45 |
| 30 | Bronze | 0,0 | 0,0 | 1,9 | 0,7 | 17,2% | 66,4% | 21 | 14 |
| 30 | Silver | 44,4 | 18,9 | 27,6 | 2,3 | 43,7% | 32,8% | 0 | 20 |
| 30 | Gold | 292,2 | 124,0 | 139,7 | 2,9 | 40,2% | 8,5% | 0 | 40 |
| 50 | Bronze | 0,0 | 0,0 | 2,2 | 0,3 | 13,5% | 69,1% | 24 | 14 |
| 50 | Silver | 48,8 | 11,5 | 20,8 | 1,5 | 41,6% | 37,2% | 0 | 20 |
| 50 | Gold | 492,7 | 115,8 | 133,8 | 2,2 | 39,9% | 11,1% | 0 | 40 |
| 100 | Bronze | 0,0 | 0,0 | 1,5 | -0,0 | 10,2% | 63,5% | 24 | 14 |
| 100 | Silver | 0,0 | 0,0 | 5,5 | 1,3 | 20,4% | 69,8% | 16 | 20 |
| 100 | Gold | 1.469,5 | 78,8 | 95,6 | 3,4 | 38,2% | 20,8% | 0 | 40 |

### Distribuição no ano 100

| Categoria | Caixa P05 | P50 | P95 | Patrimônio P05 | P50 | P95 | Lucro P05 | P50 | P95 | Dívida nominal P95 | Patrimônio negativo |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Bronze | 0,00 | 0,00 | 0,00 | -14,58 | 1,52 | 4,45 | -3,71 | -0,01 | 1,47 | 6,14 | 32,7% |
| Silver | 0,00 | 0,00 | 27,87 | -9,42 | 5,54 | 37,86 | -11,15 | 1,28 | 9,33 | 19,60 | 21,9% |
| Gold | 0,00 | 78,75 | 243,89 | -4,65 | 95,58 | 258,26 | -31,11 | 3,41 | 33,22 | 66,17 | 7,7% |

No ano 100, o maior caixa real foi US$ 325,45 mi, semente 530037, equipe 41,
e o pior resultado real anual foi US$ -79,17 mi, semente 530029, equipe 15.
Os CSVs incluem mínimo, P05/P25/P50/P75/P95, máximo e casos extremos reproduzíveis em cada horizonte.

![Patrimônio real e concentração de caixa](results/charts/patrimonio_concentracao.png)

## 2. Receitas, despesas e patrimônio

A tabela mostra **média por equipe no ano 30**, em US$ milhões reais. P50, P95 e valores nominais
por linha estão no CSV. Juros, rescisões e multas são despesas. Empréstimos e amortizações aparecem de forma
separada e o caixa não pode ficar negativo. A obrigação não paga continua no passivo.

| Rubrica | Bronze | Silver | Gold |
| --- | --- | --- | --- |
| **Receita** | **11,28** | **47,00** | **151,15** |
| Compensação da academia | 0,024 | 0,138 | 0,342 |
| Premiação de construtores | 0,955 | 2,864 | 7,638 |
| Venda de instalações | 0,318 | 0,489 | 0,102 |
| Aporte de investidor | 5,454 | 22,042 | 82,010 |
| Bônus do investidor | 0,708 | 2,201 | 1,851 |
| Venda de materiais | 0,004 | 0,002 | 0,000 |
| Venda de peças | 0,009 | 0,049 | 0,093 |
| Premiação individual | 0,211 | 1,443 | 4,515 |
| Patrocínio, encerramento | 0,536 | 2,360 | 6,815 |
| Patrocínio, GPs | 1,172 | 8,256 | 26,382 |
| Patrocínio, assinatura/anuidade | 1,044 | 4,607 | 14,608 |
| Transferência de profissionais | 0,000 | 0,000 | 0,001 |
| Direitos de transmissão | 0,849 | 2,546 | 6,790 |
| **Dentro do teto** | **4,96** | **28,95** | **81,62** |
| Desenvolvimento | 0,041 | 0,198 | 3,447 |
| Compra emergencial | 0,085 | 0,818 | 2,114 |
| Engenharia, folha | 0,203 | 0,268 | 0,645 |
| Compra externa de componentes | 0,951 | 11,573 | 10,880 |
| Fabricação, serviços | 0,200 | 2,771 | 21,496 |
| Fabricação, folha | 0,238 | 0,246 | 0,413 |
| Combustível | 0,458 | 1,441 | 6,047 |
| Operação antiga | 0,000 | 0,000 | 0,000 |
| Logística | 1,240 | 3,924 | 13,345 |
| Materiais | 0,144 | 0,836 | 3,135 |
| Operação esportiva, folha | 0,731 | 0,937 | 1,818 |
| Reparações | 0,432 | 3,626 | 9,651 |
| Contratação técnica | 0,000 | 0,001 | 0,001 |
| Treinamento de pit | 0,068 | 0,252 | 1,885 |
| Testes | 0,001 | 0,010 | 0,116 |
| Pneus de teste | 0,000 | 0,001 | 0,007 |
| Pneus de GP | 0,168 | 2,049 | 6,615 |
| Componentes usados | 0,000 | 0,001 | 0,004 |
| **Fora do teto** | **6,33** | **15,97** | **66,04** |
| Academia | 0,037 | 0,151 | 0,455 |
| Transferência de jovem | 0,046 | 0,208 | 0,231 |
| Construção e melhorias | 0,610 | 0,738 | 0,323 |
| Bônus de pilotos | 0,030 | 0,045 | 0,118 |
| Rescisão de pilotos | 0,000 | 0,001 | 0,001 |
| Pilotos titulares e reserva, folha | 0,671 | 0,562 | 1,367 |
| Juros | 0,020 | 0,027 | 0,208 |
| Multa do investidor | 0,182 | 1,354 | 13,709 |
| Manutenção mensal | 1,343 | 2,064 | 4,151 |
| Marketing | 3,154 | 10,509 | 45,091 |
| Contratação fora do teto | 0,000 | 0,001 | 0,002 |
| Outras rescisões | 0,001 | 0,002 | 0,006 |
| Outros funcionários, folha | 0,233 | 0,309 | 0,377 |
| Rescisão técnica | 0,001 | 0,002 | 0,005 |
| **Financiamento** | **0,16** | **0,40** | **5,02** |
| Crédito liberado | 0,078 | 0,194 | 2,543 |
| Principal amortizado | 0,079 | 0,208 | 2,481 |

O subtotal de financiamento soma os módulos das entradas e das amortizações apenas para mostrar volume
movimentado. Para calcular variação de saldo, some o crédito e subtraia o principal pago.
Os totais por categoria não devem ser somados como se representassem uma única equipe.

## 3. Insolvência, recuperação e crédito

| Categoria do evento | Inícios | Vencidos ≥90 dias | Recuperações | Dias médios | P50 do maior no ano | P95 do maior no ano | Máximo em dias | Créditos |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Bronze | 149.711 | 123.162 | 149.304 | 287 | 240 | 914 | 20.320 | 25.083 |
| Silver | 87.585 | 56.701 | 89.258 | 147 | 148 | 301 | 4.559 | 26.550 |
| Gold | 28.201 | 7.735 | 23.631 | 61 | 40 | 193 | 1.000 | 48.639 |

O início e a recuperação podem ocorrer em categorias diferentes. Durações consideram episódios
encerrados até o horizonte. A cauda sofre censura, pois episódios ainda em aberto não têm duração final.
Os percentis são do maior episódio recuperado na equipe-temporada, não percentis de uma lista individual
de todos os episódios. Inscrever-se no grid e terminar o ano com caixa zero podem coexistir com lucro
contábil positivo, por atraso acumulado, recebimentos concentrados no encerramento, prioridade de pagamento e reposição adiada.

Na temporada 4, a crise elevou ou reduziu a insolvência Bronze de 54,2%
    para 63,7% e a mediana de GPs perdidos de 12 para 17.
    Esses números são descritivos. Os efeitos estimados em amostras pareadas estão no CSV de sensibilidade.

Na temporada 7, a crise elevou ou reduziu a insolvência Bronze de 49,7%
    para 38,3% e a mediana de GPs perdidos de 14 para 24.
    Esses números são descritivos. Os efeitos estimados em amostras pareadas estão no CSV de sensibilidade.

Na temporada 34, a crise elevou ou reduziu a insolvência Bronze de 67,2%
    para 20,3% e a mediana de GPs perdidos de 22 para 24.
    Esses números são descritivos. Os efeitos estimados em amostras pareadas estão no CSV de sensibilidade.

Na temporada 64, a crise elevou ou reduziu a insolvência Bronze de 71,7%
    para 10,5% e a mediana de GPs perdidos de 24 para 24.
    Esses números são descritivos. Os efeitos estimados em amostras pareadas estão no CSV de sensibilidade.

## 4. Competitividade, promoção e permanência

| Categoria | Campeãs distintas P50 / 100 anos | Fatia de títulos da líder P50 | Gini do caixa no ano 100 | Caixa detido pelos 20% mais ricos | Maior permanência P50 (anos) | 100 anos consecutivos | Com vitória no ano 100 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bronze | 17 | 44,0% | 0,00 | 0,0% | 73 | 783 | 15% |
| Silver | 24 | 13,0% | 0,78 | 87,8% | 55 | 62 | 39% |
| Gold | 11 | 27,0% | 0,49 | 55,0% | 61 | 6 | 21% |

As duas fronteiras registraram **1.644 promoções Bronze→Silver** e **5.933 promoções Silver→Gold**
em 12.800 oportunidades por fronteira. Isso equivale a 12,8% e 46,4%
das oportunidades. O Bronze ainda registrou 1 subidas no ano 100. As frequências anuais,
os bloqueios por reserva ou instalação e as passagens nas duas fronteiras estão nas tabelas de promoção.

O quadro de títulos contabiliza apenas líderes com pontos. Em Bronze, 0 de 128 grids
terminaram o ano 100 com a liderança decidida sem pontuação, e foram 5 casos no século inteiro. O modelo principal mantém a classificação
administrativa também nesses casos. Houve 0 promoções Bronze de equipes sem
pontos esportivos naquele ano. O cenário de sensibilidade que condiciona prêmio, meta e acesso a pontuar
alterou a taxa anual de insolvência geral em -23,41
pontos percentuais e os GPs perdidos em 1,06
por equipe. A regra de classificação para um grid sem pontuação exige validação antes de usar esse trecho
da projeção como prognóstico esportivo.

| Porte na estreia Bronze | Política | Equipes | Já passaram de 90 dias em atraso | Chegaram Silver | Chegaram Gold | GPs perdidos por ano | Caixa real final P50 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Pequena | Conservadora | 256 | 93,8% | 94,5% | 65,6% | 5,1 | 7,17 |
| Pequena | Equilibrada | 256 | 99,6% | 48,8% | 48,4% | 12,4 | 0,00 |
| Pequena | Agressiva | 128 | 100,0% | 49,2% | 49,2% | 11,4 | 0,00 |
| Pequena | Ineficiente | 128 | 100,0% | 1,6% | 0,8% | 20,9 | 0,00 |
| Intermediária | Conservadora | 256 | 96,5% | 93,4% | 62,9% | 5,2 | 8,45 |
| Intermediária | Equilibrada | 128 | 100,0% | 64,1% | 64,1% | 10,1 | 0,00 |
| Intermediária | Agressiva | 128 | 100,0% | 33,6% | 33,6% | 14,2 | 0,00 |
| Intermediária | Ineficiente | 128 | 100,0% | 0,8% | 0,8% | 21,5 | 0,00 |
| Grande | Conservadora | 256 | 100,0% | 100,0% | 94,5% | 4,3 | 39,22 |
| Grande | Equilibrada | 128 | 99,2% | 98,4% | 86,7% | 7,2 | 0,54 |
| Grande | Agressiva | 128 | 100,0% | 66,4% | 66,4% | 11,2 | 0,00 |
| Grande | Ineficiente | 128 | 100,0% | 0,8% | 0,8% | 21,8 | 0,00 |

O porte inicial não garante resultado. Os pontos e prêmios dependem do ranking
com adversários. Taxa de largada, participação nas vitórias e concentração de títulos ajudam a distinguir a IA
que disputa a temporada da equipe que apenas permanece registrada. A administração sintética aplica as mesmas
regras financeiras à marcação de jogador e às adversárias. As diferenças surgem de política, aptidão, sorte e categoria.

![Pneus e promoções](results/charts/pneus_promocao.png)

## 5. Efeito isolado das regras e sensibilidades

Diferenças abaixo são **cenário menos principal** na temporada 30, pareadas pela semente.
Caixa real em US$ milhões. Insolvência e uso do teto em pontos percentuais. O intervalo de caixa é bootstrap
de 95% por mundo. Sensibilidades experimentais não alteram regra aprovada.

| Variação | Mundos | Caixa Δ | IC95% do caixa | Insolvência Δ | Teto Δ | GPs perdidos Δ |
| --- | --- | --- | --- | --- | --- | --- |
| Economia anterior completa | 24 | 950,49 | 943,36 a 957,96 | -35,81 | 13,86 | -8,86 |
| Restituir as bases anteriores do aporte | 16 | 41,26 | 38,39 a 44,14 | -17,41 | 12,00 | -6,03 |
| Retirar redutor por caixa | 16 | 116,27 | 111,49 a 120,94 | -2,53 | 0,68 | -0,55 |
| Retirar corte e redutor | 16 | 476,87 | 470,49 a 483,65 | -26,04 | 14,01 | -7,09 |
| Patrocínio anterior | 16 | 7,83 | 4,66 a 11,11 | 4,61 | 4,20 | -2,37 |
| Retirar logística independente | 12 | 16,54 | 13,77 a 19,14 | -11,11 | -0,96 | -2,57 |
| Retirar combustível independente | 12 | 6,55 | 3,60 a 9,59 | -1,98 | -1,11 | -0,81 |
| Retirar marketing | 12 | 49,79 | 46,36 a 53,29 | -13,10 | 8,80 | -4,41 |
| Retirar pneu independente | 12 | 9,01 | 6,11 a 11,89 | -5,36 | -0,90 | -0,74 |
| Comprar sem reaproveitar | 12 | -9,42 | -13,26 a -6,33 | 16,27 | -0,28 | 2,10 |
| Engenharia anterior | 12 | -0,37 | -2,64 a 1,83 | 2,38 | -0,04 | 0,55 |
| Resgatar custo operacional único | 12 | 12,59 | 9,67 a 16,04 | -6,15 | -2,14 | -0,58 |
| Fixar logística 1 | 12 | 11,18 | 7,57 a 14,69 | -2,38 | -0,63 | -0,63 |
| Fixar logística 5 | 12 | -5,07 | -8,99 a -1,52 | 8,13 | -0,97 | 2,51 |
| Fixar marketing 1 | 12 | 14,82 | 10,24 a 19,44 | -0,60 | 1,40 | -0,77 |
| Fixar marketing 5 | 12 | -14,06 | -16,84 a -11,11 | 5,56 | -3,06 | 1,88 |
| Crises comerciais | 16 | -3,27 | -5,63 a -0,90 | 7,59 | -1,36 | 0,73 |
| Acidentes ×3 | 12 | 2,80 | -0,02 a 5,72 | 2,78 | -0,49 | 0,15 |
| Desgaste ×1,65 | 12 | -26,68 | -30,21 a -23,38 | 31,55 | -3,24 | 5,73 |
| Desgaste ×0,75 | 12 | 17,33 | 13,34 a 21,11 | -9,72 | -1,42 | -1,95 |
| Obras intensivas | 12 | -3,41 | -7,05 a -0,24 | 11,31 | -4,88 | 1,78 |
| Sem crédito | 12 | 1,22 | -3,22 a 5,01 | 3,17 | -0,50 | 0,23 |
| Pequenas com desempenho inferior | 12 | 0,96 | -1,78 a 3,63 | 0,20 | 0,58 | -0,56 |
| Indexar prêmios e TV | 16 | 31,71 | 27,79 a 35,55 | -12,05 | 6,68 | -3,51 |
| Inflação de 5% | 12 | -12,66 | -14,90 a -10,55 | 11,31 | -3,89 | 1,97 |
| Parte da amostra com contratos herdados | 12 | -0,42 | -2,49 a 1,68 | -1,19 | 0,96 | -0,63 |
| Multa de 65% com seis posições de desvio | 12 | 0,55 | -1,94 a 2,98 | 1,39 | -0,29 | -0,03 |
| 65% da chance de renovar | 12 | -11,09 | -15,04 a -7,37 | 11,51 | -7,81 | 4,44 |
| Menor retorno esportivo do desenvolvimento | 12 | 2,93 | -0,06 a 5,90 | 0,00 | 0,34 | -0,35 |
| Escassez de investidores | 12 | -18,44 | -21,07 a -15,89 | 7,34 | -11,12 | 6,59 |
| Reserva reduzida para peças essenciais | 16 | -0,99 | -3,92 a 2,01 | 5,80 | -0,47 | 0,16 |
| Condicionar prêmios e acesso a pontos no ano | 12 | 4,16 | 1,77 a 6,58 | -16,27 | -3,00 | 1,23 |

![Comparações pareadas ao principal](results/charts/sensibilidade.png)

Na referência anterior, o P95 geral de caixa real no ano 100 foi US$ 6.723,12 mi,
contra US$ 204,49 mi no principal. Retirar somente o corte alterou a média pareada de caixa real
em US$ 43,18 mi, e retirar somente o redutor alterou em
US$ 140,76 mi. Retirar ambos alterou em US$ 713,28 mi.
Os três efeitos já incorporam contratos, investimentos, sobrevivência e mudança de categoria.
Somar os dois efeitos isolados pressuporia ausência da interação que o quarto cenário mede.

Ofertas novas aceitas por parcela retida no principal. 100% do aporte: 220.170, 90% do aporte: 42.236, 75% do aporte: 39.187, 50% do aporte: 13.828, 25% do aporte: 903, 10% do aporte: 33. Renovações contratuais já vigentes não entram nesta contagem.

Pneus de GP no ano 1, medianas por categoria em percentual do teto. Bronze 1,7%, Silver 2,1%, Gold 2,8%.

Pneus de GP no ano 30, medianas por categoria em percentual do teto. Bronze 0,4%, Silver 3,2%, Gold 3,3%.

Pneus de GP no ano 100, medianas por categoria em percentual do teto. Bronze 0,0%, Silver 1,2%, Gold 3,3%.

| Ano 30, ao menos um carro nos 24 GPs | Equipes | P05 | P50 | P95 | P50 com testes |
| --- | --- | --- | --- | --- | --- |
| Bronze | 19 | 3,1% | 3,3% | 3,5% | 3,3% |
| Silver | 1.109 | 3,1% | 3,3% | 3,6% | 3,3% |
| Gold | 1.422 | 3,1% | 3,3% | 3,6% | 3,3% |

A amostra de participação completa controla a quantidade de eventos disputados, com viés de seleção por caixa e regularidade. Em Bronze, reporte a amostra antes de interpretar a diferença para os 8%.

Desativar o reaproveitamento muda o gasto médio em 3,14 pontos percentuais
do teto no ano 30, com IC95% de 2,97 a 3,30. Essa comparação inclui a
resposta do caixa e as compras que deixam de ocorrer quando a equipe fica sem margem. O teste dirigido mede
a diferença física de compras no mesmo estoque e calendário. O alvo de 8% não foi imposto.

## 6. Recomendações quantitativas para a próxima calibração

1. **Medir sobrevivência por largadas e vencimentos no Bronze.** Acompanhar como metas experimentais
P50 ≥20 GPs/ano, no máximo 10% da coorte inicial excedendo 90 dias de atraso até o ano 5, e pelo menos 90%
da obrigação essencial registrada sem atraso. Revisar capital de giro antes de mudar o aporte aprovado.
A reserva de um mês para reposições críticas mudou GPs perdidos em 0,16 por equipe
(IC95% -0,15 a 0,46) no ano 30. Usar esse teste para dimensionar piso de estoque,
contratos de serviço e despesas realmente inevitáveis.

2. **Calibrar engenharia com incidentes observáveis por sessão.** Reduzir desgaste a 75% na
sensibilidade mudou GPs perdidos em -1,95 por equipe no ano 30
(IC95% -2,35 a -1,55). Para comparar com corridas reais do motor,
medir frequência de abandono, componentes substituídos por assento e custo efetivo do substituto antes de
alterar vida útil ou preço. Registrar também recusa de peças com caixa livre e teto disponível.

3. **Avaliar indexação das receitas públicas com bandas.** Indexar integralmente TV e prêmios
mudou o caixa real médio em US$ 47,16 mi no ano 100 (IC95% US$ 43,47 mi a US$ 50,96 mi).
Testar 0%, 50% e 100% da inflação sobre as mesmas sementes, com limite de concentração medido pelo P95/P50
nas categorias com P50 positivo. Relatar separadamente as categorias com mediana em zero.
O objetivo é recuperar participação em Bronze sem ampliar desnecessariamente o acúmulo em Gold.

4. **Acompanhar acesso entre categorias por coorte, além da taxa agregada.** Há 1.644
subidas a partir do Bronze no século simulado, com apenas 1 no ano 100.
Manter os mínimos 1/3/5, o Top 3 e a reserva aprovada no próximo ensaio. Classificar todas as recusas de
subida em pontos, instalações, caixa próprio, falta de vaga ou opção gerencial, e medir
a primeira promoção e a trajetória Bronze→Silver→Gold nos marcos 10/20/30 anos.

5. **Adotar faixas de monitoramento dos pneus observados.** Antes de reavaliar a referência de 8%, medir
jogos efetivamente consumidos por piloto e clima, testes à parte, e a diferença entre gasto com e sem
reuso. Usar um alarme em desvios de dois pontos percentuais em uma coorte de pelo menos 100 equipes
com 24 partidas, para que falta de participação não se confunda com pneus baratos.

## 7. Testes, limitações e entrega

Passaram os **14 testes dirigidos**, os **11 testes e 501 asserções do LAB-003**,
os **8 testes e 17.386 asserções do LAB-004** e a regressão da fundação com **424 testes e 8.551 asserções**,
smoke e verificação dos dois PCKs. A validação independente dos CSVs reconcilia caixa, dívida, despesas
por competência e por pagamento, patrimônio, teto, inventário de pneus, prêmios sem vencedores duplicados,
vagas e instalações obrigatórias. Os logs detalham a duração e a cobertura. Durante a conferência, foi
corrigida uma venda indevida de sede obrigatória no ensaio inicial. Todos os números desta entrega
foram recalculados após a correção, com teste dirigido para proteger as instalações mínimas.

O simulador é um substituto estatístico. Escassez de mercado, distribuição das falhas, rendimento técnico,
folhas por função e insolvência agregada têm hipóteses próprias. O controle independente valida o plano de contas
do experimento. As pendências para um aceite da economia completa estão descritas na matriz de cobertura,
em especial unidade individual de estoque, contratos de pessoal, janelas horárias de reparo, equivalência com
o motor esportivo oficial e insolvência de carreira em categorias superiores.

- [Metodologia, hipóteses, limitações e comandos](METODOLOGIA.md)
- [Plano, amostras e sementes](plan.tsv) · [Amostra executada](results/tables/amostra.csv)
- [Horizontes e percentis](results/tables/horizontes.csv) · [Fluxos completos](results/tables/fluxos.csv) · [Pneus por participação](results/tables/pneus_participacao.csv) · [Extremos reproduzíveis](results/tables/extremos.csv)
- [Sensibilidade pareada](results/tables/sensibilidade_pareada.csv) · [Faixas de aporte](results/tables/faixas_investidores.csv) · [Séries por cenário](results/tables/series_cenarios.csv)
- [Concentração](results/tables/concentracao.csv) · [Campeãs pareadas](results/tables/campeas_pareadas.csv) · [Permanência](results/tables/permanencia.csv)
- [Promoções](results/tables/promocoes.csv) · [Classificação sem pontos](results/tables/atividade_classificacao.csv) · [Bronze a Gold](results/tables/bronze_ate_gold.csv) · [Porte e política](results/tables/trajetorias_por_perfil.csv)
- [Insolvência, recuperação e crédito](results/tables/recuperacao.csv)
- [Verificação dos dados e SHA-256](results/validacao.log) · [Testes dirigidos](results/testes.log) · [LAB-003](results/lab003.log) · [LAB-004](results/lab004.log) · [Regressão da base](results/regressao.log)
