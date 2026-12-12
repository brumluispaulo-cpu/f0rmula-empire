# FEM-CDX — SIM-ECO-004-DIAG · Fase 5

**O caixa acaba antes da viagem.** No A0 original, das 58.366 ausências da Bronze, 51.022 (87,4%) ocorreram com carro completo e piloto disponível, sem dinheiro para logística. Em 49.264 delas, o saldo era zero. A primeira falta desse tipo ocorreu no GP mediano 15 (P25 11, P75 18) entre as 2.689 equipes-temporada afetadas. Em 24.471 dos 27.686 GPs sem equipe na pista, faltou dinheiro para a viagem dos dois carros. Isso explica a proximidade entre a mediana observada e 14 GPs.

A correção dos erros de reserva e pneus reduziu as ausências por falta de caixa para peças em 1.002, mas a falta de caixa para logística cresceu em 1.256. **A meta de 22 continua distante.** Nenhum parâmetro mudou. Resultados restritos a A0, sementes 530001 e 530002, anos 1–100. A divisão e o perfil são os do ano corrente. Cada versão cobre 8.400 equipes-temporada, das quais 3.200 na Bronze. Um GP da equipe conta se ao menos um carro largou.

## Efeito conjunto

| Indicador | Original instrumentado | Corrigido |
|---|---:|---:|
| Mediana de GPs Bronze em 530001 / 530002 | 14,5 / 14 | 14 / 14 |
| Equipes-temporada Bronze com ≥22 GPs | 643 | 659 |
| Ausências carro × GP Bronze | 58.366 | 58.675 |
| GPs Bronze sem nenhuma largada da equipe | 27.686 | 27.853 |
| Saldo médio antes de financiamento, milhões reais de US$ do ano 1 | −1,080 | −0,971 |
| Saldos negativos | 1.915 | 1.906 |
| Anos-equipe em crise ≥90 dias | 857 | 875 |
| Anos-equipe com insolvência | 586 | 594 |
| Títulos Gold da inovadora em 530001 / 530002, anos 51–100 | 30 / 24 | 11 / 26 |

Os efeitos incluem a reação da competição, das transferências e das mudanças de perfil. As duas correções foram aplicadas em conjunto. Não se pode atribuir cada diferença a uma correção individual nem generalizar dois mundos.

## Como se forma o déficit

Em [simulate.py](simulate.py), `settle` usa o crédito ordinário apenas para obrigações vencidas e paga até esgotar o caixa. A reserva da IA limita decisões mensais, sem separar dinheiro em outra conta. Em [race.py](race.py), a viagem exige pagamento imediato antes de qualquer receita daquele GP. Na Bronze são US$ 46.875 do ano 1 por equipe. Se o caixa não cobre a viagem, não há cota de largada nem disputa dos prêmios do GP. O prêmio de construtores e o acerto final só chegam em `close`. Em 30.487 das 51.022 ausências por logística a equipe estava sem saldo e em fase normal. A fase sozinha não explica o problema.

**Exemplo verificável.** Em 530001, ano 1, equipe 13, os dois carros largaram nos primeiros 16 GPs. Havia US$ 26.604,43 no GP 17 e zero do 18 ao 24. Perderam-se 16 cotas de cerca de US$ 43,3 mil cada. O ano fechou com US$ 1.986.559,63 em caixa. Olhar só o fechamento mascara a falta de liquidez durante a temporada.

Médias anuais originais em milhões de US$ do ano 1, incluindo zeros. A [abertura completa das médias](diag/antes/medias.csv) e os quartis no apêndice permitem separar rubricas e anos.

| Rubrica | <22 | ≥22 |
|---|---:|---:|
| Receita sem crédito ou liquidação | 21,870 | 32,353 |
| Investidor contratual | 11,643 | 15,711 |
| Prêmios | 2,600 | 5,646 |
| Patrocínio recebido por largada, total anual | 0,957 | 2,297 |
| Cotas perdidas | 0,732 | 0,110 |
| Despesa incorrida sem amortização | 23,020 | 33,153 |
| Peças, materiais e reparos | 6,708 | 11,361 |
| Parcela das peças comprada fora, em valor | 5,066 | 7,866 |
| Folha | 2,837 | 4,278 |
| Manutenção | 2,982 | 3,727 |
| Obras | 2,559 | 4,253 |
| Multas | 2,527 | 0,739 |
| Juros | 0,359 | 0,110 |
| Resultado | −1,150 | −0,800 |
| Crédito recebido | 2,664 | 0,320 |
| Venda na reestruturação | 2,009 | 0 |
| Amortização do principal | 2,584 | 1,061 |

A diferença de receita é US$ 10,48 milhões. Investidor, prêmios e cotas de GP respondem juntos por US$ 8,45 milhões dessa diferença. Correr menos reduz custos variáveis, mas multas e juros pesam mais no grupo de baixa participação. Nesse grupo as compras externas consomem 75,5% do gasto com peças, com preço de fabricação multiplicado por 1,5 mais materiais. O déficit médio persiste até entre as equipes de alta participação. A perda direta de cotas é mensurável. A parcela de prêmios que seria ganha com mais largadas é desconhecida. Os grupos são definidos pelo resultado da própria temporada, sem inferência causal sobre o efeito isolado de uma rubrica.

## Ausências por carro e GP

[Eventos originais](diag/antes/faltas.csv.gz) · [Eventos corrigidos](diag/depois/faltas.csv.gz) · [Contas originais](diag/antes/contas.csv.gz) · [Contas corrigidas](diag/depois/contas.csv.gz)

Arquivos CSV gzip de todas as divisões. Chave de evento `seed,year,id,gp,seat`. Cada linha representa uma ausência. `components` lista todas as peças impeditivas e o motivo da última tentativa, separadas por barra vertical. Vazio significa que nenhuma peça impediu a entrada. `cash` e `margin` são caixa e disponibilidade antes da viagem em centavos nominais, que podem ter mudado desde o pedido. `slot` é a cota perdida. `paid` indica compra de pneus. `reset` contextualiza o início do ano.

Classificação exclusiva pela primeira barreira no diagnóstico físico, mesmo se a viagem também fosse inviável. Primeiro vêm peças ausentes ou zeradas, depois falha em treino ou classificação, falta de piloto e recusa financeira de logística ou pneus. Em recusa simultânea de caixa e teto prevalece caixa. A coluna `caixa` trata de peças. As colunas com sufixo indicam a rubrica do bloqueio. `sessao` significa falha antes da corrida sem reposição no evento. `sem_piloto` e teto são outros motivos. O piloto reserva pode substituir o titular.

Nenhuma ausência Bronze teve como barreira direta a fase, espera de 7/4 dias, fábrica ocupada ou em andamento, falta de projeto ou regulamento. Sem projeto válido ou capacidade a IA tenta compra externa. A mudança regulamentar elimina as peças antigas e aumenta a necessidade de caixa. Das 3.253 ausências por peças, 779 ocorreram em anos de novo regulamento. Os GPs médios nesses anos foram 14,56 contra 15,53 nos demais. Esses 779 casos já estão em caixa. Entre os componentes impedidos por caixa, freios apareceram 1.367 vezes, motor 1.072 e suspensão dianteira 981. Uma ausência pode envolver várias peças.

As tabelas omitem colunas inteiramente zeradas. [Cruzamento original](diag/antes/motivos.csv) e [corrigido](diag/depois/motivos.csv) conservam os zeros. Contagens brutas dependem da presença anual de cada perfil.

### Original

| periodo | profile | caixa_logistica | caixa | caixa_pneu | sessao | sem_piloto | teto_logistica | teto_pneu |
|---|---|---|---|---|---|---|---|---|
| 1–5 | agressiva | 367 | 14 | 2 | 20 | 0 | 0 | 0 |
| 1–5 | comercial | 225 | 25 | 12 | 14 | 0 | 0 | 0 |
| 1–5 | conservadora | 230 | 24 | 6 | 17 | 4 | 0 | 0 |
| 1–5 | equilibrada | 280 | 8 | 14 | 13 | 0 | 0 | 0 |
| 1–5 | formadora | 403 | 51 | 17 | 33 | 0 | 0 | 0 |
| 1–5 | inovadora | 342 | 10 | 11 | 19 | 0 | 0 | 0 |
| 6–20 | agressiva | 1177 | 51 | 11 | 43 | 0 | 0 | 0 |
| 6–20 | comercial | 864 | 87 | 7 | 44 | 0 | 0 | 2 |
| 6–20 | conservadora | 2410 | 201 | 30 | 63 | 35 | 0 | 0 |
| 6–20 | equilibrada | 1032 | 125 | 22 | 45 | 0 | 0 | 0 |
| 6–20 | formadora | 1052 | 41 | 28 | 57 | 0 | 0 | 0 |
| 6–20 | inovadora | 1406 | 84 | 30 | 63 | 2 | 0 | 0 |
| 21–100 | agressiva | 2007 | 183 | 43 | 129 | 0 | 6 | 2 |
| 21–100 | comercial | 697 | 72 | 11 | 55 | 0 | 0 | 0 |
| 21–100 | conservadora | 35305 | 1980 | 649 | 1371 | 895 | 0 | 0 |
| 21–100 | equilibrada | 1176 | 132 | 15 | 45 | 7 | 0 | 0 |
| 21–100 | formadora | 404 | 55 | 4 | 41 | 0 | 0 | 0 |
| 21–100 | inovadora | 1645 | 110 | 28 | 115 | 0 | 8 | 3 |

| cause | count |
|---|---|
| caixa_logistica | 51022 |
| caixa | 3253 |
| sessao | 2187 |
| sem_piloto | 943 |
| caixa_pneu | 940 |
| teto_logistica | 14 |
| teto_pneu | 7 |

### Corrigido

| periodo | profile | caixa_logistica | caixa | caixa_pneu | sessao | sem_piloto |
|---|---|---|---|---|---|---|
| 1–5 | agressiva | 323 | 16 | 5 | 19 | 0 |
| 1–5 | comercial | 229 | 27 | 10 | 15 | 0 |
| 1–5 | conservadora | 187 | 31 | 4 | 21 | 4 |
| 1–5 | equilibrada | 318 | 2 | 7 | 13 | 0 |
| 1–5 | formadora | 545 | 10 | 10 | 31 | 0 |
| 1–5 | inovadora | 295 | 22 | 9 | 20 | 2 |
| 6–20 | agressiva | 687 | 35 | 24 | 28 | 0 |
| 6–20 | comercial | 776 | 42 | 26 | 49 | 0 |
| 6–20 | conservadora | 2837 | 93 | 33 | 68 | 71 |
| 6–20 | equilibrada | 750 | 8 | 11 | 29 | 0 |
| 6–20 | formadora | 1898 | 48 | 24 | 70 | 2 |
| 6–20 | inovadora | 1171 | 50 | 26 | 74 | 0 |
| 21–100 | agressiva | 1098 | 70 | 12 | 65 | 0 |
| 21–100 | comercial | 1559 | 149 | 24 | 67 | 0 |
| 21–100 | conservadora | 33774 | 1315 | 588 | 1266 | 1056 |
| 21–100 | equilibrada | 792 | 131 | 13 | 33 | 0 |
| 21–100 | formadora | 1811 | 148 | 14 | 74 | 0 |
| 21–100 | inovadora | 3228 | 54 | 45 | 184 | 0 |

| cause | count |
|---|---|
| caixa_logistica | 52278 |
| caixa | 2251 |
| sessao | 2126 |
| sem_piloto | 1135 |
| caixa_pneu | 885 |

## Autoverificação

1. **Essencial em Restrição.** A rotina de serviço aceita peça ausente ou zerada mesmo em Restrição. O teste com atraso de 35 dias e caixa suficiente confirmou 10 compras de abertura. No piloto original as 25.461 compras essenciais Bronze bem-sucedidas ocorreram em fase normal. Não se deve inferir bloqueio de fase da simples ausência de compras em atraso. O fluxo corrigido prioriza os dois carros antes das preventivas e bloqueia preventivas não essenciais na Restrição.
2. **Reserva antes da divisão.** A rotina antiga reservava meses de folha e manutenção mais dois GPs, mas orçava obras e marketing antes de pagar peças faltantes. No teste de abertura faltavam US$ 765.000 na reserva. Agora `plan` soma uma cotação das reposições obrigatórias ainda sem pedido, com estoque, prazos, projetos e vagas de fábrica. A cotação não consome caixa nem sorteios. Pedidos já pagos ficam de fora. O teste confere a igualdade entre a cotação e o desembolso da abertura e a liberação da reserva após os pedidos.
3. **D22.** Em cada um dos 201.600 eventos de equipe por execução, o observador verificou a receita contra as duas posições do vetor de 48 cotas indexadas pelo GP e pelas largadas efetivas. Nenhuma divergência. A parcela perdida não foi subtraída novamente no orçamento.
4. **D29.** Os dois carros Bronze juntos percorreram em média 14.615 km por equipe-ano no original e 14.567 km após a correção. O grupo original ≥22 percorreu 22.430 km, contra 12.650 no grupo <22. O calendário inclui treinos e classificação. Os 14 mil km são uma referência de custo, não uma distância fixa. A tabela abaixo compara a referência com durabilidade 50, vidas efetivamente consumidas por desgaste e trocas instaladas. A referência é 14.000 dividido pela vida base vezes 1,074 no denominador. Vidas consumidas somam km ponderados pelo desgaste divididos pela vida de cada unidade. Trocas excluem reparos e primeiras instalações de kits. Não há equivalência exata por causa da prevenção abaixo de 30%, avarias, reparos e saldos de vida entre anos.
5. **D32.** O código antigo comprava pneus antes de verificar completude. Houve 54 cobranças indevidas na Bronze, equivalentes a US$ 2.249.370 do ano 1 somadas nas duas sementes, cerca de US$ 703 por equipe-ano. Após a correção houve zero. A compra por evento foi mantida para quem entrou em treino e quebrou antes de largar (2.187 casos originais e 2.126 corrigidos). A regra foi interpretada por participação no evento. Não há estorno retroativo pelo resultado da classificação. O teste de estoque agora instala as peças antes de simular a utilização dos pneus.

### D29 por componente na Bronze original

| Peça | Base km | Ref. 14k | Vidas/14k | Trocas/14k | Trocas/ano | Kit/ano |
|---|---|---|---|---|---|---|
| asa_dianteira | 2000 | 6.52 | 6.54 | 7.55 | 7.88 | 0.42 |
| asa_traseira | 2500 | 5.21 | 5.27 | 6.76 | 7.06 | 0.42 |
| assoalho | 2500 | 5.21 | 5.12 | 6.66 | 6.95 | 0.42 |
| sidepods | 3000 | 4.35 | 4.26 | 5.42 | 5.66 | 0.42 |
| cobertura | 3000 | 4.35 | 4.27 | 5.43 | 5.67 | 0.42 |
| motor | 2500 | 5.21 | 5.12 | 4.62 | 4.82 | 0.4 |
| cambio | 3500 | 3.72 | 3.7 | 3.44 | 3.59 | 0.4 |
| escape | 2000 | 6.52 | 6.45 | 7.12 | 7.44 | 0.4 |
| chassi | 6000 | 2.17 | 2.17 | 2.76 | 2.88 | 0.4 |
| suspensao_dianteira | 2500 | 5.21 | 5.26 | 4.75 | 4.96 | 0.4 |
| suspensao_traseira | 2500 | 5.21 | 5.16 | 4.65 | 4.86 | 0.4 |
| freios | 1500 | 8.69 | 8.58 | 9.39 | 9.81 | 0.4 |
| radiador | 3000 | 4.35 | 4.31 | 3.93 | 4.1 | 0.4 |

Por 14 mil km, o modelo consumiu 66,22 vidas e instalou 72,49 substituições (65,88 e 72,21 corrigido). Por temporada foram 75,68 trocas na média original e 75,13 após correção. A ordem de grandeza é compatível com as vidas e a política preventiva. O gasto de referência com fabricação própria não incorpora a predominância de compras externas.

## Inovadora na Gold, temporadas 51–100

N é a exposição em equipes-temporada. Taxa é títulos por 100 exposições. Engenharia é a média anual de projetos, revisão e testes em milhões de US$ do ano 1, excluídos folha, produção e instalações. Ganho é a média por projeto concluído da variação real dos atributos priorizados, em pontos percentuais da faixa regulamentar, com sentido de desempenho e após saturação. Não mede ganho em pista nem instalação. GPs contam equipes e largadas contam carros. Demais é a média ponderada das outras cinco linhas.

### Original

| Mundo | Perfil | N | Títulos | Taxa % | Eng. | Proj. | Ganho | GPs | Larg. | Pontos |
|---|---|---|---|---|---|---|---|---|---|---|
| ambas | agressiva | 415 | 18 | 4.337 | 13.126 | 8.788 | 2.92 | 18.034 | 35.275 | 169.624 |
| ambas | comercial | 110 | 10 | 9.091 | 8.839 | 6.845 | 3.285 | 13.355 | 26.109 | 117.109 |
| ambas | conservadora | 131 | 10 | 7.634 | 10.262 | 7.527 | 3.191 | 18.229 | 35.687 | 166.031 |
| ambas | equilibrada | 25 | 0 | 0.0 | 7.796 | 6.88 | 3.504 | 14.2 | 27.84 | 71.92 |
| ambas | formadora | 98 | 8 | 8.163 | 13.679 | 9.286 | 3.025 | 19.622 | 38.388 | 205.316 |
| ambas | inovadora | 421 | 54 | 12.827 | 14.085 | 9.257 | 2.711 | 19.653 | 38.435 | 218.596 |
| ambas | demais | 779 | 46 | 5.905 | 11.937 | 8.303 | 3.034 | 17.483 | 34.203 | 162.959 |

### Corrigido

| Mundo | Perfil | N | Títulos | Taxa % | Eng. | Proj. | Ganho | GPs | Larg. | Pontos |
|---|---|---|---|---|---|---|---|---|---|---|
| ambas | agressiva | 377 | 24 | 6.366 | 12.93 | 8.859 | 2.969 | 18.013 | 35.191 | 175.273 |
| ambas | comercial | 99 | 6 | 6.061 | 11.782 | 7.667 | 2.872 | 15.606 | 30.616 | 168.333 |
| ambas | conservadora | 57 | 0 | 0.0 | 9.316 | 7.404 | 3.277 | 18.035 | 35.281 | 128.632 |
| ambas | equilibrada | 109 | 10 | 9.174 | 10.828 | 7.55 | 3.052 | 15.183 | 29.679 | 154.624 |
| ambas | formadora | 194 | 23 | 11.856 | 13.608 | 9.119 | 2.928 | 19.361 | 37.716 | 211.918 |
| ambas | inovadora | 364 | 37 | 10.165 | 13.698 | 9.234 | 3.06 | 19.316 | 37.81 | 203.58 |
| ambas | demais | 836 | 63 | 7.536 | 12.431 | 8.508 | 2.976 | 17.673 | 34.523 | 177.083 |

A inovadora ocupou 35,1% das vagas anuais originais e venceu 54% dos títulos. Contra os demais, gastou mais US$ 2,15 milhões por ano, concluiu mais 0,95 projeto e disputou mais 2,17 GPs. O ganho médio individual foi menor em 0,32 ponto da faixa. O perfil destina 50% da verba livre à engenharia. A vantagem observada combina maior exposição, volume e presença. Duas equipes de 530001 (IDs 14 e 31) somaram 23 dos 30 títulos da inovadora, e a equipe 2 levou 13 dos 24 em 530002. Migrações de perfil e composição impedem isolar o efeito do perfil. Na versão corrigida a participação nos títulos foi 22% e 52%. O segundo mundo segue acima de 40%. [Detalhes originais](diag/antes/gold.csv) e [corrigidos](diag/depois/gold.csv).

## Rastreabilidade

- Branch `exp/sim-eco-004-cdx`, PR #100. Referência `40d95be449dc61582caba63a426e4dca1d085c41`. Instrumentação `491d08db6358c4a6c25f230dbf3b6e47358d1a01`. Correção executada `daea2ac5e83143565b732ab02df98ea6ecca4034`. O commit que reúne o relatório e seu SHA estão na descrição do PR.
- [Falhas reproduzidas](diag/antes.log), [53 testes locais aprovados](diag/locais.log) e [957/957 da suíte independente](diag/aceite99.log) em Python 3.12.14, #99 `a2f28f5c93f590a43fd393ce56646eb265617407`. Os quatro testes de dados receberam somente A0. O modelo e os testes do oráculo permaneceram separados.
- Os dois CSVs instrumentados originais coincidiram byte a byte com o piloto arquivado. A repetição corrigida com PYTHONHASHSEED=567 coincidiu nos sete CSVs, incluindo eventos, contas e visão financeira. [Hashes das execuções](diag/execucoes.log) e [manifesto](SHA256SUMS). Cada ano reconciliou receitas, despesas incorridas mais atrasos iniciais menos finais e pagamentos efetivos em centavos. As ausências reconciliaram com 48 menos largadas e as ausências duplas com 24 menos GPs em cada equipe-ano.
- [Reprodução](diag/reproduzir.md). Os dados de `piloto/` e o RELATORIO anterior continuam históricos. Nenhum outro braço foi reexecutado. Sem rodada integral ou calibração.

## Apêndice financeiro da Bronze

Cada célula apresenta **mediana / P25 / P75**, com interpolação linear, em milhões de US$ do ano 1. O título traz ano, grupo e n nas duas sementes. Os quartis dos totais são calculados por equipe antes de agregar. Os prefixos R e D indicam entradas e desembolsos ou obrigações. As oito profissões são salários, incluindo proporcional e bônus. D_desenvolvimento é a equipe de desenvolvimento de pessoas. D_projetos inclui a revisão técnica. R_premios inclui GPs e construtores. R_assinatura, R_gp e R_final são patrocínios. Juros e principal compõem as parcelas. Peças agrega materiais, fabricação, compras e reparos, inclusive kits. Saldo inclui obras, multas e juros e exclui crédito, venda na insolvência e principal. Fluxo é a variação efetiva de caixa, inclusive financiamento. Perda e as duas linhas de pneus são informativas, sem dupla contagem.

[Orçamento original](diag/antes/orcamento.csv) · [Orçamento corrigido](diag/depois/orcamento.csv) · [Médias corrigidas](diag/depois/medias.csv)

### Original

| Rubrica | 1 <22 (n=15) | 1 ≥22 (n=17) | 2 <22 (n=20) | 2 ≥22 (n=12) |
|---|---|---|---|---|
| R_tv | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 |
| R_transferencias | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.045 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.004 |
| R_premios | 1.885 / 1.415 / 2.710 | 4.063 / 3.347 / 4.755 | 2.150 / 1.330 / 3.157 | 4.563 / 3.560 / 5.298 |
| R_liquidacao | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| R_investidor | 12.000 / 8.000 / 12.000 | 16.000 / 16.000 / 16.000 | 11.650 / 7.767 / 11.738 | 15.534 / 15.534 / 15.534 |
| R_gp | 1.651 / 1.414 / 1.724 | 2.051 / 2.014 / 2.083 | 1.187 / 0.937 / 1.432 | 1.869 / 1.781 / 1.957 |
| R_final | 0.243 / 0.000 / 0.552 | 0.884 / 0.557 / 0.977 | 0.302 / 0.084 / 0.598 | 0.778 / 0.700 / 0.867 |
| R_credito | 1.900 / 0.923 / 3.821 | 0.000 / 0.000 / 0.000 | 2.091 / 1.486 / 2.290 | 0.000 / 0.000 / 0.053 |
| R_bonus_investidor | 0.000 / 0.000 / 0.600 | 0.600 / 0.000 / 2.400 | 0.000 / 0.000 / 0.000 | 1.165 / 0.000 / 2.476 |
| R_assinatura | 2.351 / 2.339 / 2.364 | 2.355 / 2.344 / 2.360 | 2.102 / 2.003 / 2.294 | 2.157 / 2.091 / 2.300 |
| D_testes | 0.050 / 0.045 / 0.070 | 0.070 / 0.060 / 0.070 | 0.070 / 0.070 / 0.080 | 0.110 / 0.110 / 0.110 |
| D_tecnico | 0.159 / 0.125 / 0.195 | 0.154 / 0.129 / 0.232 | 0.273 / 0.212 / 0.309 | 0.265 / 0.249 / 0.298 |
| D_reparos | 1.001 / 0.826 / 1.065 | 1.212 / 1.135 / 1.302 | 0.917 / 0.797 / 1.112 | 1.390 / 1.298 / 1.456 |
| D_projetos | 0.812 / 0.778 / 0.884 | 1.108 / 1.024 / 1.148 | 0.828 / 0.720 / 0.985 | 1.272 / 1.224 / 1.326 |
| D_principal | 0.009 / 0.000 / 0.032 | 0.000 / 0.000 / 0.000 | 0.803 / 0.391 / 1.782 | 0.000 / 0.000 / 0.000 |
| D_pneus | 1.583 / 1.375 / 1.666 | 1.999 / 1.999 / 1.999 | 1.250 / 1.125 / 1.437 | 1.999 / 1.958 / 1.999 |
| D_piloto | 0.366 / 0.298 / 0.423 | 0.319 / 0.288 / 0.366 | 0.360 / 0.304 / 0.468 | 0.348 / 0.308 / 0.432 |
| D_obras | 3.525 / 3.075 / 3.856 | 4.763 / 4.312 / 5.100 | 2.531 / 1.988 / 3.100 | 3.994 / 3.506 / 4.234 |
| D_multas | 1.600 / 0.000 / 4.800 | 0.000 / 0.000 / 0.800 | 0.971 / 0.000 / 4.660 | 0.000 / 0.000 / 0.971 |
| D_mecanico | 0.324 / 0.268 / 0.532 | 0.281 / 0.262 / 0.318 | 0.382 / 0.295 / 0.558 | 0.488 / 0.409 / 0.591 |
| D_materiais | 0.120 / 0.120 / 0.120 | 0.120 / 0.120 / 0.120 | 0.120 / 0.120 / 0.120 | 0.120 / 0.120 / 0.120 |
| D_marketing | 2.031 / 1.615 / 2.292 | 3.125 / 2.786 / 3.359 | 1.797 / 1.237 / 2.188 | 3.086 / 2.865 / 3.424 |
| D_manutencao | 1.222 / 1.054 / 1.363 | 1.141 / 0.924 / 1.352 | 2.051 / 1.823 / 2.219 | 2.202 / 2.096 / 2.244 |
| D_logistica | 0.891 / 0.797 / 0.961 | 1.125 / 1.125 / 1.125 | 0.703 / 0.633 / 0.809 | 1.125 / 1.102 / 1.125 |
| D_juros | 0.002 / 0.000 / 0.008 | 0.000 / 0.000 / 0.000 | 0.164 / 0.079 / 0.365 | 0.000 / 0.000 / 0.000 |
| D_fabricacao | 0.395 / 0.292 / 0.438 | 0.595 / 0.455 / 0.660 | 0.580 / 0.532 / 0.754 | 0.998 / 0.946 / 1.094 |
| D_externa | 7.065 / 6.176 / 7.481 | 8.925 / 8.625 / 9.127 | 6.079 / 5.436 / 6.819 | 9.311 / 9.221 / 9.557 |
| D_engenheiro_projeto | 0.585 / 0.259 / 0.895 | 0.373 / 0.256 / 0.442 | 0.585 / 0.406 / 1.080 | 0.455 / 0.348 / 0.516 |
| D_engenheiro_corrida | 0.166 / 0.157 / 0.193 | 0.184 / 0.161 / 0.207 | 0.175 / 0.161 / 0.219 | 0.173 / 0.156 / 0.209 |
| D_desenvolvimento | 0.105 / 0.037 / 0.156 | 0.033 / 0.000 / 0.134 | 0.112 / 0.069 / 0.173 | 0.091 / 0.048 / 0.161 |
| D_contratacoes | 0.061 / 0.026 / 0.084 | 0.037 / 0.020 / 0.078 | 0.005 / 0.000 / 0.035 | 0.026 / 0.013 / 0.035 |
| D_comercial | 0.163 / 0.095 / 0.227 | 0.111 / 0.096 / 0.154 | 0.188 / 0.154 / 0.229 | 0.198 / 0.150 / 0.252 |
| D_combustivel | 0.393 / 0.330 / 0.408 | 0.487 / 0.477 / 0.495 | 0.306 / 0.273 / 0.352 | 0.480 / 0.466 / 0.487 |
| D_administrativo | 0.074 / 0.059 / 0.093 | 0.069 / 0.063 / 0.076 | 0.093 / 0.067 / 0.137 | 0.134 / 0.093 / 0.144 |
| D_academia | 0.165 / 0.150 / 0.180 | 0.000 / 0.000 / 0.165 | 0.330 / 0.180 / 0.349 | 0.285 / 0.180 / 0.323 |
| D_abertura | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 1.400 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| perda | 0.434 / 0.369 / 0.675 | 0.044 / 0.000 / 0.087 | 0.647 / 0.443 / 0.791 | 0.043 / 0.029 / 0.134 |
| folha | 2.189 / 1.860 / 2.393 | 1.605 / 1.469 / 1.996 | 2.301 / 2.089 / 2.733 | 2.184 / 2.052 / 2.276 |
| pecas | 8.809 / 7.339 / 9.045 | 10.851 / 10.595 / 10.880 | 7.623 / 6.848 / 8.697 | 11.759 / 11.676 / 11.946 |
| receita | 21.124 / 20.119 / 21.645 | 28.712 / 27.363 / 30.623 | 20.637 / 19.222 / 24.370 | 28.462 / 27.409 / 30.463 |
| custo | 24.125 / 20.099 / 27.188 | 27.090 / 26.182 / 28.925 | 22.749 / 20.781 / 24.498 | 29.426 / 28.701 / 29.725 |
| saldo | -3.564 / -5.821 / -1.461 | 2.353 / -2.338 / 4.032 | -1.580 / -2.886 / -0.121 | 0.037 / -1.204 / 1.020 |
| fluxo | -2.000 / -2.000 / -0.485 | 2.353 / -2.000 / 4.032 | 0.000 / -0.259 / 0.248 | 0.130 / -0.757 / 1.020 |
| pneu_incompleto | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| pneu_sessao | 0.000 / 0.000 / 0.042 | 0.042 / 0.000 / 0.042 | 0.000 / 0.000 / 0.042 | 0.042 / 0.000 / 0.052 |

| Rubrica | 3 <22 (n=23) | 3 ≥22 (n=9) | 5 <22 (n=26) | 5 ≥22 (n=6) |
|---|---|---|---|---|
| R_tv | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 |
| R_transferencias | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| R_premios | 2.212 / 1.506 / 3.167 | 5.133 / 4.475 / 5.842 | 2.545 / 1.600 / 3.596 | 5.814 / 5.259 / 6.099 |
| R_liquidacao | 0.000 / 0.000 / 5.617 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 6.795 | 0.000 / 0.000 / 0.000 |
| R_investidor | 11.311 / 8.000 / 13.541 | 15.082 / 15.082 / 15.082 | 11.650 / 10.662 / 14.865 | 15.767 / 14.683 / 18.563 |
| R_gp | 0.829 / 0.720 / 1.094 | 1.859 / 1.807 / 2.091 | 0.913 / 0.722 / 1.129 | 1.609 / 1.521 / 2.107 |
| R_final | 0.385 / 0.160 / 0.665 | 0.670 / 0.516 / 0.760 | 0.485 / 0.119 / 0.656 | 0.733 / 0.676 / 0.745 |
| R_credito | 2.043 / 1.510 / 2.781 | 0.000 / 0.000 / 0.000 | 2.442 / 1.928 / 2.841 | 0.000 / 0.000 / 0.454 |
| R_bonus_investidor | 0.000 / 0.000 / 0.389 | 2.000 / 1.508 / 2.262 | 0.000 / 0.000 / 0.733 | 2.051 / 1.685 / 2.539 |
| R_assinatura | 2.019 / 1.237 / 2.077 | 2.270 / 2.091 / 2.425 | 1.981 / 1.528 / 2.124 | 1.988 / 1.810 / 2.658 |
| D_testes | 0.060 / 0.050 / 0.080 | 0.110 / 0.100 / 0.110 | 0.060 / 0.043 / 0.068 | 0.090 / 0.075 / 0.105 |
| D_tecnico | 0.369 / 0.295 / 0.404 | 0.450 / 0.388 / 0.499 | 0.420 / 0.231 / 0.604 | 0.656 / 0.433 / 0.836 |
| D_reparos | 0.793 / 0.641 / 0.964 | 1.353 / 1.344 / 1.415 | 0.833 / 0.651 / 0.891 | 1.304 / 1.202 / 1.375 |
| D_projetos | 0.744 / 0.600 / 0.936 | 1.296 / 1.224 / 1.368 | 0.712 / 0.564 / 0.798 | 1.278 / 1.178 / 1.336 |
| D_principal | 1.886 / 0.941 / 2.804 | 0.000 / 0.000 / 0.097 | 1.964 / 1.640 / 2.748 | 0.563 / 0.291 / 1.859 |
| D_pneus | 1.166 / 0.958 / 1.375 | 1.999 / 1.999 / 1.999 | 1.166 / 1.010 / 1.312 | 1.999 / 1.874 / 1.999 |
| D_piloto | 0.397 / 0.345 / 0.485 | 0.567 / 0.340 / 0.739 | 0.509 / 0.444 / 0.618 | 0.583 / 0.453 / 0.923 |
| D_obras | 2.550 / 1.906 / 3.031 | 4.550 / 4.350 / 4.925 | 2.987 / 2.512 / 3.562 | 3.375 / 3.272 / 3.628 |
| D_multas | 0.388 / 0.000 / 2.639 | 0.000 / 0.000 / 0.000 | 0.668 / 0.000 / 2.961 | 0.000 / 0.000 / 0.000 |
| D_mecanico | 0.550 / 0.408 / 0.673 | 0.795 / 0.736 / 0.891 | 0.574 / 0.441 / 1.164 | 1.082 / 0.684 / 1.498 |
| D_materiais | 0.120 / 0.000 / 0.120 | 0.120 / 0.120 / 0.120 | 0.120 / 0.000 / 0.120 | 0.120 / 0.120 / 0.120 |
| D_marketing | 1.354 / 0.716 / 1.953 | 2.969 / 2.812 / 3.125 | 1.185 / 0.853 / 1.712 | 2.656 / 2.500 / 2.734 |
| D_manutencao | 2.675 / 2.337 / 2.816 | 3.115 / 3.085 / 3.303 | 3.524 / 1.496 / 4.296 | 3.259 / 1.648 / 4.751 |
| D_logistica | 0.656 / 0.563 / 0.773 | 1.125 / 1.125 / 1.125 | 0.656 / 0.574 / 0.750 | 1.125 / 1.055 / 1.125 |
| D_juros | 0.294 / 0.158 / 0.366 | 0.000 / 0.000 / 0.019 | 0.293 / 0.251 / 0.408 | 0.058 / 0.047 / 0.190 |
| D_fabricacao | 0.580 / 0.448 / 0.718 | 1.065 / 1.030 / 1.095 | 0.680 / 0.521 / 0.976 | 1.725 / 1.161 / 2.787 |
| D_externa | 5.310 / 3.990 / 6.304 | 8.902 / 8.857 / 8.985 | 5.018 / 3.917 / 5.955 | 7.669 / 6.703 / 8.814 |
| D_engenheiro_projeto | 0.535 / 0.341 / 0.787 | 0.672 / 0.631 / 0.715 | 0.701 / 0.322 / 1.187 | 0.971 / 0.707 / 1.228 |
| D_engenheiro_corrida | 0.202 / 0.176 / 0.242 | 0.219 / 0.186 / 0.248 | 0.239 / 0.203 / 0.283 | 0.263 / 0.231 / 0.282 |
| D_desenvolvimento | 0.077 / 0.051 / 0.128 | 0.143 / 0.078 / 0.175 | 0.065 / 0.000 / 0.166 | 0.144 / 0.111 / 0.178 |
| D_contratacoes | 0.008 / 0.000 / 0.026 | 0.022 / 0.009 / 0.030 | 0.000 / 0.000 / 0.015 | 0.010 / 0.008 / 0.030 |
| D_comercial | 0.275 / 0.216 / 0.322 | 0.309 / 0.264 / 0.349 | 0.332 / 0.164 / 0.412 | 0.379 / 0.330 / 0.720 |
| D_combustivel | 0.282 / 0.232 / 0.339 | 0.485 / 0.471 / 0.490 | 0.289 / 0.235 / 0.309 | 0.472 / 0.444 / 0.482 |
| D_administrativo | 0.150 / 0.105 / 0.172 | 0.195 / 0.166 / 0.232 | 0.178 / 0.105 / 0.271 | 0.304 / 0.179 / 0.388 |
| D_academia | 0.420 / 0.360 / 0.518 | 0.450 / 0.435 / 0.510 | 0.540 / 0.540 / 0.720 | 0.630 / 0.540 / 0.720 |
| D_abertura | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| perda | 0.651 / 0.434 / 0.895 | 0.045 / 0.030 / 0.052 | 0.724 / 0.512 / 0.923 | 0.122 / 0.052 / 0.211 |
| folha | 2.580 / 2.295 / 2.924 | 3.308 / 3.179 / 3.516 | 3.429 / 2.594 / 4.316 | 4.557 / 3.440 / 5.572 |
| pecas | 6.951 / 5.219 / 7.976 | 11.461 / 11.398 / 11.581 | 6.924 / 5.342 / 7.891 | 10.959 / 10.703 / 11.401 |
| receita | 19.981 / 17.435 / 23.140 | 28.852 / 27.471 / 30.700 | 22.151 / 18.819 / 24.422 | 32.438 / 30.097 / 33.584 |
| custo | 21.508 / 17.462 / 25.940 | 31.463 / 30.013 / 32.462 | 23.210 / 20.759 / 25.627 | 30.083 / 28.322 / 32.629 |
| saldo | -0.159 / -3.565 / 0.740 | -1.762 / -1.984 / -0.756 | -1.214 / -3.971 / 0.893 | 0.885 / 0.310 / 2.124 |
| fluxo | 0.864 / -1.350 / 2.727 | -1.762 / -1.984 / -0.257 | 0.197 / -0.449 / 1.803 | 0.438 / -0.319 / 1.759 |
| pneu_incompleto | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| pneu_sessao | 0.000 / 0.000 / 0.042 | 0.042 / 0.042 / 0.042 | 0.000 / 0.000 / 0.042 | 0.042 / 0.042 / 0.073 |

| Rubrica | 10 <22 (n=25) | 10 ≥22 (n=7) | 50 <22 (n=25) | 50 ≥22 (n=7) |
|---|---|---|---|---|
| R_tv | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 |
| R_transferencias | 0.000 / 0.000 / 1.547 | 0.000 / 0.000 / 0.893 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| R_premios | 2.385 / 1.470 / 3.500 | 6.122 / 4.162 / 6.573 | 2.295 / 1.315 / 3.758 | 5.135 / 4.066 / 6.627 |
| R_liquidacao | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| R_investidor | 11.311 / 7.541 / 12.000 | 15.534 / 15.041 / 18.738 | 11.311 / 8.000 / 12.000 | 14.400 / 11.700 / 17.000 |
| R_gp | 0.971 / 0.609 / 1.210 | 2.183 / 1.884 / 2.468 | 0.843 / 0.637 / 1.497 | 1.605 / 1.476 / 1.699 |
| R_final | 0.416 / 0.152 / 0.721 | 1.004 / 0.567 / 1.045 | 0.413 / 0.258 / 0.743 | 0.588 / 0.478 / 0.755 |
| R_credito | 2.567 / 2.118 / 3.010 | 0.000 / 0.000 / 0.190 | 2.277 / 1.821 / 2.686 | 0.000 / 0.000 / 0.000 |
| R_bonus_investidor | 0.000 / 0.000 / 1.131 | 1.000 / 0.000 / 1.650 | 0.000 / 0.000 / 1.165 | 0.900 / 0.200 / 1.925 |
| R_assinatura | 1.872 / 1.692 / 2.101 | 2.741 / 2.144 / 2.927 | 1.896 / 1.681 / 2.650 | 1.816 / 1.690 / 1.931 |
| D_testes | 0.060 / 0.040 / 0.070 | 0.090 / 0.075 / 0.095 | 0.010 / 0.000 / 0.060 | 0.060 / 0.010 / 0.080 |
| D_tecnico | 0.283 / 0.233 / 0.551 | 0.532 / 0.482 / 0.716 | 0.067 / 0.000 / 0.152 | 0.152 / 0.032 / 0.299 |
| D_reparos | 0.766 / 0.692 / 0.937 | 1.387 / 1.264 / 1.502 | 0.798 / 0.673 / 0.895 | 1.435 / 1.306 / 1.474 |
| D_projetos | 0.792 / 0.620 / 0.864 | 1.104 / 1.044 / 1.380 | 0.144 / 0.000 / 0.816 | 1.156 / 0.563 / 1.496 |
| D_principal | 2.244 / 1.748 / 2.766 | 0.955 / 0.676 / 1.896 | 2.256 / 1.564 / 2.650 | 0.265 / 0.000 / 2.052 |
| D_pneus | 1.166 / 1.000 / 1.333 | 1.999 / 1.916 / 1.999 | 1.166 / 0.916 / 1.416 | 1.999 / 1.999 / 1.999 |
| D_piloto | 0.847 / 0.745 / 1.244 | 1.363 / 0.915 / 1.422 | 1.306 / 0.866 / 1.640 | 1.219 / 0.981 / 1.660 |
| D_obras | 2.738 / 2.250 / 3.312 | 4.250 / 4.063 / 4.700 | 2.625 / 2.037 / 3.400 | 5.087 / 4.413 / 5.269 |
| D_multas | 0.000 / 0.000 / 3.295 | 0.000 / 0.000 / 0.000 | 0.388 / 0.000 / 3.600 | 0.000 / 0.000 / 0.360 |
| D_mecanico | 0.642 / 0.466 / 1.022 | 0.997 / 0.890 / 1.393 | 0.071 / 0.000 / 0.202 | 0.118 / 0.058 / 0.387 |
| D_materiais | 0.120 / 0.000 / 0.120 | 0.120 / 0.120 / 0.120 | 0.120 / 0.000 / 0.120 | 0.120 / 0.120 / 0.120 |
| D_marketing | 1.406 / 1.250 / 1.719 | 2.656 / 2.357 / 3.346 | 1.328 / 1.094 / 1.875 | 3.125 / 3.047 / 3.685 |
| D_manutencao | 2.103 / 1.247 / 2.993 | 2.917 / 1.902 / 5.458 | 3.188 / 1.935 / 4.255 | 3.112 / 0.901 / 3.350 |
| D_logistica | 0.656 / 0.562 / 0.750 | 1.125 / 1.078 / 1.125 | 0.656 / 0.563 / 0.797 | 1.125 / 1.125 / 1.125 |
| D_juros | 0.285 / 0.213 / 0.362 | 0.072 / 0.041 / 0.202 | 0.294 / 0.219 / 0.384 | 0.035 / 0.000 / 0.228 |
| D_fabricacao | 0.640 / 0.510 / 0.750 | 1.215 / 1.160 / 2.610 | 0.595 / 0.000 / 1.815 | 1.335 / 1.170 / 1.545 |
| D_externa | 5.325 / 4.410 / 6.195 | 8.640 / 6.645 / 8.764 | 4.538 / 3.750 / 6.022 | 9.082 / 8.681 / 9.300 |
| D_engenheiro_projeto | 0.606 / 0.433 / 0.927 | 1.197 / 0.935 / 1.905 | 0.113 / 0.000 / 0.367 | 0.226 / 0.107 / 0.729 |
| D_engenheiro_corrida | 0.261 / 0.229 / 0.341 | 0.284 / 0.256 / 0.440 | 0.000 / 0.000 / 0.114 | 0.126 / 0.000 / 0.227 |
| D_desenvolvimento | 0.076 / 0.062 / 0.127 | 0.125 / 0.080 / 0.246 | 0.000 / 0.000 / 0.083 | 0.000 / 0.000 / 0.072 |
| D_contratacoes | 0.049 / 0.000 / 1.572 | 0.056 / 0.000 / 0.087 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| D_comercial | 0.272 / 0.155 / 0.393 | 0.575 / 0.404 / 0.667 | 0.033 / 0.000 / 0.076 | 0.000 / 0.000 / 0.069 |
| D_combustivel | 0.283 / 0.240 / 0.328 | 0.489 / 0.471 / 0.492 | 0.267 / 0.229 / 0.328 | 0.489 / 0.482 / 0.491 |
| D_administrativo | 0.117 / 0.072 / 0.246 | 0.331 / 0.185 / 0.382 | 0.012 / 0.000 / 0.039 | 0.091 / 0.000 / 0.101 |
| D_academia | 0.360 / 0.285 / 0.540 | 0.540 / 0.510 / 0.713 | 0.540 / 0.360 / 0.705 | 0.540 / 0.495 / 0.720 |
| D_abertura | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| perda | 0.709 / 0.525 / 0.857 | 0.044 / 0.000 / 0.134 | 0.747 / 0.615 / 0.920 | 0.029 / 0.013 / 0.034 |
| folha | 3.453 / 2.775 / 4.643 | 4.953 / 4.282 / 9.321 | 1.630 / 1.122 / 2.462 | 1.547 / 1.389 / 4.098 |
| pecas | 7.106 / 5.884 / 7.837 | 11.321 / 10.929 / 11.498 | 6.675 / 5.694 / 8.040 | 11.919 / 11.644 / 12.130 |
| receita | 21.285 / 19.373 / 23.654 | 33.934 / 30.174 / 36.347 | 19.553 / 18.194 / 23.450 | 28.557 / 25.200 / 31.802 |
| custo | 22.788 / 21.240 / 26.329 | 34.593 / 32.527 / 40.047 | 20.619 / 18.379 / 24.497 | 31.213 / 29.473 / 34.437 |
| saldo | -2.333 / -5.082 / 1.385 | -3.458 / -5.489 / 1.004 | -0.801 / -2.702 / 1.063 | -2.177 / -8.298 / -0.021 |
| fluxo | 0.000 / -1.311 / 1.922 | -3.603 / -6.298 / -0.109 | 0.000 / -0.956 / 1.177 | -4.025 / -9.426 / 0.119 |
| pneu_incompleto | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| pneu_sessao | 0.000 / 0.000 / 0.042 | 0.000 / 0.000 / 0.042 | 0.000 / 0.000 / 0.042 | 0.042 / 0.021 / 0.042 |

### Corrigido

| Rubrica | 1 <22 (n=15) | 1 ≥22 (n=17) | 2 <22 (n=20) | 2 ≥22 (n=12) |
|---|---|---|---|---|
| R_tv | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 |
| R_transferencias | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.045 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.004 |
| R_premios | 1.885 / 1.420 / 2.737 | 4.063 / 3.347 / 4.755 | 2.170 / 1.328 / 3.182 | 4.588 / 3.608 / 5.271 |
| R_liquidacao | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| R_investidor | 12.000 / 8.000 / 12.000 | 16.000 / 16.000 / 16.000 | 11.650 / 7.767 / 11.738 | 15.534 / 15.534 / 15.534 |
| R_gp | 1.651 / 1.414 / 1.724 | 2.051 / 2.014 / 2.083 | 1.214 / 0.937 / 1.422 | 1.868 / 1.781 / 1.957 |
| R_final | 0.243 / 0.000 / 0.552 | 0.884 / 0.557 / 0.977 | 0.335 / 0.076 / 0.598 | 0.785 / 0.700 / 0.867 |
| R_credito | 1.889 / 0.838 / 3.821 | 0.000 / 0.000 / 0.000 | 2.108 / 1.436 / 2.357 | 0.000 / 0.000 / 0.030 |
| R_bonus_investidor | 0.000 / 0.000 / 0.600 | 0.600 / 0.000 / 2.400 | 0.000 / 0.000 / 0.485 | 1.165 / 0.000 / 2.476 |
| R_assinatura | 2.351 / 2.339 / 2.364 | 2.355 / 2.344 / 2.360 | 2.102 / 2.003 / 2.294 | 2.156 / 2.091 / 2.300 |
| D_testes | 0.050 / 0.045 / 0.070 | 0.070 / 0.060 / 0.070 | 0.070 / 0.068 / 0.080 | 0.110 / 0.110 / 0.110 |
| D_tecnico | 0.159 / 0.125 / 0.195 | 0.154 / 0.129 / 0.232 | 0.248 / 0.185 / 0.307 | 0.270 / 0.233 / 0.305 |
| D_reparos | 1.001 / 0.826 / 1.065 | 1.212 / 1.135 / 1.302 | 0.938 / 0.801 / 1.120 | 1.387 / 1.298 / 1.446 |
| D_projetos | 0.812 / 0.778 / 0.884 | 1.108 / 1.024 / 1.148 | 0.876 / 0.738 / 0.985 | 1.272 / 1.242 / 1.320 |
| D_principal | 0.007 / 0.000 / 0.032 | 0.000 / 0.000 / 0.000 | 0.768 / 0.378 / 1.774 | 0.000 / 0.000 / 0.000 |
| D_pneus | 1.583 / 1.375 / 1.666 | 1.999 / 1.999 / 1.999 | 1.333 / 1.125 / 1.437 | 1.999 / 1.958 / 1.999 |
| D_piloto | 0.366 / 0.297 / 0.424 | 0.319 / 0.288 / 0.367 | 0.360 / 0.304 / 0.468 | 0.348 / 0.309 / 0.432 |
| D_obras | 3.525 / 3.075 / 3.856 | 4.763 / 4.312 / 5.100 | 2.475 / 2.209 / 3.066 | 3.906 / 3.388 / 4.234 |
| D_multas | 1.200 / 0.000 / 4.800 | 0.000 / 0.000 / 0.800 | 0.971 / 0.000 / 4.660 | 0.000 / 0.000 / 0.971 |
| D_mecanico | 0.324 / 0.268 / 0.532 | 0.281 / 0.262 / 0.318 | 0.380 / 0.323 / 0.559 | 0.507 / 0.400 / 0.553 |
| D_materiais | 0.120 / 0.120 / 0.120 | 0.120 / 0.120 / 0.120 | 0.120 / 0.120 / 0.120 | 0.120 / 0.120 / 0.120 |
| D_marketing | 2.031 / 1.615 / 2.292 | 3.125 / 2.786 / 3.359 | 1.797 / 1.217 / 2.018 | 3.086 / 2.865 / 3.431 |
| D_manutencao | 1.222 / 1.054 / 1.363 | 1.141 / 0.924 / 1.352 | 2.051 / 1.823 / 2.219 | 2.202 / 2.096 / 2.244 |
| D_logistica | 0.891 / 0.797 / 0.961 | 1.125 / 1.125 / 1.125 | 0.750 / 0.633 / 0.809 | 1.125 / 1.102 / 1.125 |
| D_juros | 0.002 / 0.000 / 0.008 | 0.000 / 0.000 / 0.000 | 0.158 / 0.075 / 0.363 | 0.000 / 0.000 / 0.000 |
| D_fabricacao | 0.395 / 0.285 / 0.438 | 0.595 / 0.550 / 0.660 | 0.615 / 0.539 / 0.744 | 1.038 / 0.905 / 1.123 |
| D_externa | 7.065 / 6.176 / 7.481 | 8.805 / 8.625 / 9.127 | 5.947 / 5.434 / 7.378 | 9.326 / 9.227 / 9.559 |
| D_engenheiro_projeto | 0.585 / 0.259 / 0.895 | 0.373 / 0.256 / 0.442 | 0.585 / 0.420 / 1.080 | 0.502 / 0.350 / 0.545 |
| D_engenheiro_corrida | 0.166 / 0.157 / 0.193 | 0.184 / 0.161 / 0.207 | 0.173 / 0.158 / 0.219 | 0.173 / 0.156 / 0.209 |
| D_desenvolvimento | 0.105 / 0.037 / 0.156 | 0.033 / 0.000 / 0.134 | 0.122 / 0.069 / 0.174 | 0.077 / 0.042 / 0.153 |
| D_contratacoes | 0.061 / 0.026 / 0.084 | 0.037 / 0.020 / 0.078 | 0.005 / 0.000 / 0.035 | 0.026 / 0.013 / 0.035 |
| D_comercial | 0.163 / 0.095 / 0.227 | 0.111 / 0.096 / 0.154 | 0.184 / 0.159 / 0.230 | 0.196 / 0.152 / 0.234 |
| D_combustivel | 0.393 / 0.330 / 0.408 | 0.487 / 0.477 / 0.495 | 0.325 / 0.273 / 0.351 | 0.480 / 0.466 / 0.487 |
| D_administrativo | 0.074 / 0.059 / 0.093 | 0.069 / 0.063 / 0.076 | 0.091 / 0.063 / 0.146 | 0.124 / 0.091 / 0.144 |
| D_academia | 0.165 / 0.150 / 0.180 | 0.000 / 0.000 / 0.165 | 0.330 / 0.180 / 0.349 | 0.285 / 0.180 / 0.323 |
| D_abertura | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 1.400 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| perda | 0.434 / 0.369 / 0.675 | 0.044 / 0.000 / 0.087 | 0.628 / 0.443 / 0.791 | 0.043 / 0.029 / 0.134 |
| folha | 2.189 / 1.860 / 2.393 | 1.605 / 1.471 / 1.996 | 2.300 / 2.078 / 2.735 | 2.184 / 2.079 / 2.281 |
| pecas | 8.809 / 7.343 / 9.045 | 10.845 / 10.600 / 10.877 | 7.532 / 6.871 / 9.182 | 11.760 / 11.676 / 11.976 |
| receita | 21.104 / 20.119 / 21.787 | 28.712 / 27.353 / 30.623 | 20.437 / 19.175 / 24.264 | 28.477 / 27.430 / 30.495 |
| custo | 24.003 / 20.091 / 27.188 | 27.090 / 26.182 / 28.925 | 22.835 / 20.814 / 24.491 | 29.368 / 28.623 / 29.744 |
| saldo | -2.356 / -5.821 / -1.498 | 2.353 / -2.338 / 4.512 | -1.919 / -2.871 / -0.005 | 0.050 / -1.218 / 1.551 |
| fluxo | -2.000 / -2.000 / -0.485 | 2.353 / -2.000 / 4.512 | 0.000 / -0.631 / 0.231 | 0.135 / -0.782 / 1.551 |
| pneu_incompleto | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| pneu_sessao | 0.000 / 0.000 / 0.042 | 0.042 / 0.000 / 0.042 | 0.000 / 0.000 / 0.042 | 0.042 / 0.000 / 0.052 |

| Rubrica | 3 <22 (n=23) | 3 ≥22 (n=9) | 5 <22 (n=28) | 5 ≥22 (n=4) |
|---|---|---|---|---|
| R_tv | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 |
| R_transferencias | 0.000 / 0.000 / 0.008 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.016 / 0.000 / 0.058 |
| R_premios | 2.147 / 1.403 / 3.354 | 4.968 / 4.342 / 5.977 | 2.809 / 1.626 / 3.875 | 4.872 / 4.676 / 5.484 |
| R_liquidacao | 0.000 / 0.000 / 5.524 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 5.151 | 0.000 / 0.000 / 0.000 |
| R_investidor | 11.311 / 8.000 / 13.541 | 15.082 / 15.082 / 15.082 | 11.650 / 10.662 / 15.534 | 17.709 / 15.495 / 19.563 |
| R_gp | 0.805 / 0.717 / 1.159 | 1.968 / 1.797 / 2.090 | 0.937 / 0.673 / 1.269 | 1.856 / 1.383 / 2.287 |
| R_final | 0.341 / 0.127 / 0.649 | 0.647 / 0.508 / 0.725 | 0.533 / 0.226 / 0.670 | 0.813 / 0.664 / 0.901 |
| R_credito | 2.207 / 1.768 / 2.892 | 0.000 / 0.000 / 0.000 | 2.408 / 1.500 / 3.213 | 0.654 / 0.340 / 1.056 |
| R_bonus_investidor | 0.000 / 0.000 / 0.683 | 2.000 / 0.754 / 2.262 | 0.000 / 0.000 / 1.755 | 1.670 / 1.049 / 2.056 |
| R_assinatura | 2.028 / 1.237 / 2.106 | 2.334 / 2.131 / 2.424 | 1.954 / 1.562 / 2.165 | 2.294 / 1.737 / 2.787 |
| D_testes | 0.070 / 0.050 / 0.075 | 0.110 / 0.100 / 0.110 | 0.060 / 0.050 / 0.070 | 0.095 / 0.085 / 0.100 |
| D_tecnico | 0.364 / 0.296 / 0.394 | 0.440 / 0.342 / 0.499 | 0.303 / 0.196 / 0.534 | 0.692 / 0.571 / 0.758 |
| D_reparos | 0.798 / 0.644 / 0.956 | 1.379 / 1.353 / 1.429 | 0.798 / 0.625 / 1.084 | 1.279 / 1.265 / 1.294 |
| D_projetos | 0.792 / 0.552 / 0.924 | 1.320 / 1.296 / 1.368 | 0.732 / 0.636 / 0.912 | 1.180 / 1.158 / 1.212 |
| D_principal | 1.939 / 0.930 / 2.814 | 0.000 / 0.000 / 0.055 | 2.007 / 1.499 / 2.913 | 0.458 / 0.362 / 0.597 |
| D_pneus | 1.166 / 1.000 / 1.395 | 1.999 / 1.999 / 1.999 | 1.208 / 1.000 / 1.458 | 1.833 / 1.833 / 1.874 |
| D_piloto | 0.359 / 0.306 / 0.498 | 0.570 / 0.321 / 0.726 | 0.460 / 0.407 / 0.686 | 0.458 / 0.400 / 0.664 |
| D_obras | 2.650 / 1.956 / 3.031 | 4.550 / 4.350 / 4.912 | 2.931 / 2.441 / 3.584 | 3.387 / 3.197 / 3.678 |
| D_multas | 0.388 / 0.000 / 2.708 | 0.000 / 0.000 / 0.000 | 0.943 / 0.000 / 4.524 | 0.000 / 0.000 / 1.000 |
| D_mecanico | 0.578 / 0.422 / 0.660 | 0.807 / 0.744 / 0.822 | 0.506 / 0.421 / 1.172 | 1.667 / 1.348 / 1.805 |
| D_materiais | 0.120 / 0.000 / 0.120 | 0.120 / 0.120 / 0.120 | 0.120 / 0.000 / 0.120 | 0.120 / 0.120 / 0.120 |
| D_marketing | 1.406 / 0.742 / 2.031 | 2.839 / 2.786 / 3.307 | 1.328 / 0.833 / 2.109 | 2.422 / 2.331 / 2.565 |
| D_manutencao | 2.591 / 2.379 / 2.836 | 3.114 / 3.085 / 3.294 | 3.600 / 1.510 / 4.238 | 4.701 / 3.951 / 4.761 |
| D_logistica | 0.656 / 0.586 / 0.797 | 1.125 / 1.125 / 1.125 | 0.703 / 0.563 / 0.820 | 1.031 / 1.031 / 1.055 |
| D_juros | 0.294 / 0.156 / 0.373 | 0.000 / 0.000 / 0.011 | 0.295 / 0.209 / 0.391 | 0.056 / 0.048 / 0.068 |
| D_fabricacao | 0.595 / 0.453 / 0.745 | 1.080 / 1.030 / 1.110 | 0.740 / 0.532 / 1.376 | 2.317 / 1.740 / 2.696 |
| D_externa | 5.317 / 4.357 / 6.416 | 8.925 / 8.873 / 9.075 | 5.018 / 3.928 / 6.090 | 6.829 / 6.576 / 7.168 |
| D_engenheiro_projeto | 0.629 / 0.383 / 0.773 | 0.657 / 0.588 / 0.743 | 0.599 / 0.246 / 1.052 | 1.104 / 0.983 / 1.285 |
| D_engenheiro_corrida | 0.201 / 0.166 / 0.254 | 0.224 / 0.186 / 0.256 | 0.228 / 0.190 / 0.273 | 0.257 / 0.247 / 0.265 |
| D_desenvolvimento | 0.068 / 0.053 / 0.166 | 0.106 / 0.066 / 0.175 | 0.075 / 0.004 / 0.194 | 0.172 / 0.127 / 0.209 |
| D_contratacoes | 0.015 / 0.000 / 0.026 | 0.024 / 0.021 / 0.028 | 0.000 / 0.000 / 0.011 | 0.009 / 0.000 / 0.031 |
| D_comercial | 0.266 / 0.225 / 0.317 | 0.371 / 0.287 / 0.414 | 0.243 / 0.177 / 0.406 | 0.734 / 0.661 / 0.758 |
| D_combustivel | 0.273 / 0.241 / 0.343 | 0.485 / 0.472 / 0.490 | 0.288 / 0.241 / 0.359 | 0.444 / 0.441 / 0.455 |
| D_administrativo | 0.143 / 0.118 / 0.166 | 0.194 / 0.166 / 0.209 | 0.133 / 0.095 / 0.253 | 0.350 / 0.298 / 0.398 |
| D_academia | 0.435 / 0.360 / 0.510 | 0.480 / 0.435 / 0.510 | 0.577 / 0.540 / 0.709 | 0.720 / 0.630 / 0.720 |
| D_abertura | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| perda | 0.608 / 0.439 / 0.868 | 0.045 / 0.030 / 0.052 | 0.659 / 0.474 / 0.849 | 0.153 / 0.129 / 0.192 |
| folha | 2.622 / 2.337 / 3.294 | 3.259 / 3.099 / 3.623 | 2.876 / 2.022 / 4.349 | 5.604 / 4.801 / 6.149 |
| pecas | 6.759 / 5.541 / 8.218 | 11.501 / 11.398 / 11.704 | 6.952 / 5.659 / 8.729 | 10.521 / 10.318 / 10.637 |
| receita | 20.163 / 17.653 / 23.293 | 27.855 / 27.603 / 30.517 | 22.102 / 20.140 / 25.173 | 31.807 / 30.060 / 34.159 |
| custo | 22.893 / 19.893 / 26.447 | 31.584 / 30.059 / 32.367 | 23.959 / 21.218 / 27.775 | 33.373 / 30.278 / 35.221 |
| saldo | -1.867 / -4.630 / 0.924 | -1.850 / -2.956 / -1.396 | -0.749 / -4.203 / 1.257 | 1.631 / -0.606 / 2.524 |
| fluxo | 0.000 / -1.250 / 2.813 | -1.850 / -2.956 / -1.149 | 0.074 / -1.130 / 2.848 | 1.739 / 0.167 / 2.099 |
| pneu_incompleto | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| pneu_sessao | 0.000 / 0.000 / 0.042 | 0.042 / 0.042 / 0.042 | 0.000 / 0.000 / 0.042 | 0.042 / 0.042 / 0.052 |

| Rubrica | 10 <22 (n=26) | 10 ≥22 (n=6) | 50 <22 (n=24) | 50 ≥22 (n=8) |
|---|---|---|---|---|
| R_tv | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 | 3.500 / 3.500 / 3.500 |
| R_transferencias | 0.096 / 0.000 / 1.701 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| R_premios | 2.475 / 1.422 / 3.920 | 5.738 / 5.012 / 6.081 | 2.168 / 1.234 / 3.696 | 5.209 / 3.747 / 6.049 |
| R_liquidacao | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| R_investidor | 11.311 / 7.825 / 14.311 | 15.767 / 14.369 / 20.473 | 11.146 / 7.767 / 12.000 | 16.738 / 15.311 / 19.417 |
| R_gp | 0.908 / 0.692 / 1.249 | 2.617 / 2.440 / 2.737 | 0.823 / 0.439 / 1.258 | 1.749 / 0.676 / 2.909 |
| R_final | 0.511 / 0.283 / 0.663 | 0.862 / 0.714 / 1.034 | 0.419 / 0.226 / 0.617 | 0.616 / 0.316 / 1.186 |
| R_credito | 2.748 / 2.057 / 3.008 | 0.000 / 0.000 / 0.000 | 2.279 / 1.715 / 3.254 | 0.000 / 0.000 / 0.355 |
| R_bonus_investidor | 0.000 / 0.000 / 1.067 | 1.849 / 0.400 / 2.212 | 0.000 / 0.000 / 1.672 | 0.887 / 0.000 / 1.228 |
| R_assinatura | 1.938 / 1.731 / 2.137 | 2.975 / 2.760 / 3.079 | 1.786 / 1.273 / 2.117 | 1.992 / 0.869 / 3.392 |
| D_testes | 0.060 / 0.040 / 0.070 | 0.100 / 0.092 / 0.100 | 0.020 / 0.000 / 0.060 | 0.105 / 0.072 / 0.110 |
| D_tecnico | 0.374 / 0.256 / 0.525 | 0.341 / 0.297 / 0.459 | 0.079 / 0.015 / 0.143 | 0.196 / 0.107 / 0.258 |
| D_reparos | 0.784 / 0.590 / 0.936 | 1.355 / 1.333 / 1.389 | 0.785 / 0.517 / 0.946 | 1.250 / 1.234 / 1.316 |
| D_projetos | 0.728 / 0.628 / 0.936 | 1.346 / 1.290 / 1.399 | 0.330 / 0.120 / 0.846 | 1.440 / 1.304 / 1.707 |
| D_principal | 2.180 / 1.741 / 2.820 | 0.784 / 0.408 / 1.300 | 2.172 / 1.729 / 3.005 | 0.576 / 0.438 / 1.515 |
| D_pneus | 1.146 / 0.937 / 1.416 | 1.999 / 1.999 / 1.999 | 1.125 / 0.812 / 1.416 | 1.999 / 1.833 / 1.999 |
| D_piloto | 0.856 / 0.686 / 1.174 | 1.145 / 0.923 / 1.344 | 1.137 / 0.875 / 1.289 | 1.185 / 1.056 / 1.276 |
| D_obras | 2.875 / 2.222 / 3.019 | 4.350 / 4.022 / 4.594 | 2.587 / 1.950 / 3.553 | 4.456 / 3.919 / 4.778 |
| D_multas | 0.638 / 0.000 / 3.393 | 0.000 / 0.000 / 0.874 | 0.183 / 0.000 / 2.458 | 0.000 / 0.000 / 0.243 |
| D_mecanico | 0.668 / 0.410 / 0.950 | 0.585 / 0.502 / 1.051 | 0.082 / 0.042 / 0.288 | 0.544 / 0.199 / 0.741 |
| D_materiais | 0.120 / 0.000 / 0.120 | 0.120 / 0.120 / 0.120 | 0.120 / 0.090 / 0.120 | 0.120 / 0.120 / 0.120 |
| D_marketing | 1.328 / 0.970 / 1.745 | 2.656 / 2.617 / 2.891 | 1.250 / 0.918 / 1.647 | 2.943 / 2.656 / 3.164 |
| D_manutencao | 2.802 / 1.728 / 3.533 | 4.177 / 2.259 / 6.202 | 2.828 / 1.179 / 4.162 | 3.853 / 1.720 / 4.667 |
| D_logistica | 0.656 / 0.527 / 0.797 | 1.125 / 1.125 / 1.125 | 0.633 / 0.469 / 0.797 | 1.125 / 1.031 / 1.125 |
| D_juros | 0.296 / 0.234 / 0.401 | 0.078 / 0.036 / 0.128 | 0.288 / 0.236 / 0.386 | 0.074 / 0.028 / 0.160 |
| D_fabricacao | 0.623 / 0.515 / 1.365 | 2.063 / 1.043 / 3.094 | 0.712 / 0.356 / 0.863 | 1.602 / 1.249 / 3.457 |
| D_externa | 4.252 / 3.879 / 5.565 | 7.882 / 6.197 / 9.090 | 4.147 / 3.036 / 6.174 | 8.212 / 5.434 / 8.623 |
| D_engenheiro_projeto | 0.703 / 0.412 / 0.990 | 0.911 / 0.659 / 2.144 | 0.116 / 0.083 / 0.337 | 0.955 / 0.557 / 1.182 |
| D_engenheiro_corrida | 0.256 / 0.229 / 0.293 | 0.331 / 0.309 / 0.364 | 0.000 / 0.000 / 0.108 | 0.039 / 0.000 / 0.145 |
| D_desenvolvimento | 0.107 / 0.061 / 0.160 | 0.128 / 0.086 / 0.251 | 0.000 / 0.000 / 0.008 | 0.052 / 0.035 / 0.064 |
| D_contratacoes | 0.764 / 0.000 / 1.767 | 0.012 / 0.000 / 0.057 | 0.000 / 0.000 / 1.501 | 0.000 / 0.000 / 0.000 |
| D_comercial | 0.350 / 0.185 / 0.432 | 0.418 / 0.350 / 0.540 | 0.048 / 0.000 / 0.088 | 0.113 / 0.066 / 0.252 |
| D_combustivel | 0.274 / 0.225 / 0.334 | 0.490 / 0.484 / 0.495 | 0.279 / 0.201 / 0.336 | 0.468 / 0.449 / 0.492 |
| D_administrativo | 0.159 / 0.100 / 0.247 | 0.199 / 0.140 / 0.319 | 0.005 / 0.000 / 0.048 | 0.059 / 0.045 / 0.134 |
| D_academia | 0.360 / 0.360 / 0.540 | 0.630 / 0.405 / 0.720 | 0.540 / 0.360 / 0.555 | 0.637 / 0.495 / 0.720 |
| D_abertura | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| perda | 0.761 / 0.582 / 0.920 | 0.000 / 0.000 / 0.041 | 0.671 / 0.435 / 1.030 | 0.053 / 0.032 / 0.088 |
| folha | 3.465 / 2.773 / 4.870 | 3.787 / 3.284 / 6.353 | 1.419 / 1.125 / 2.115 | 3.154 / 2.324 / 4.020 |
| pecas | 6.654 / 5.447 / 7.727 | 11.359 / 10.879 / 11.602 | 6.397 / 4.858 / 8.221 | 11.077 / 10.575 / 11.606 |
| receita | 21.171 / 19.375 / 26.057 | 34.296 / 30.991 / 37.670 | 20.672 / 17.186 / 24.010 | 31.365 / 24.836 / 34.623 |
| custo | 24.055 / 20.454 / 28.318 | 33.379 / 31.243 / 40.779 | 22.333 / 15.938 / 26.393 | 31.438 / 27.875 / 33.803 |
| saldo | -1.902 / -3.731 / -0.586 | -3.121 / -3.178 / 1.038 | -0.502 / -2.918 / 1.450 | 0.132 / -1.795 / 0.851 |
| fluxo | -0.209 / -0.997 / 0.886 | -2.615 / -3.437 / 0.075 | -0.161 / -1.259 / 0.563 | -0.270 / -4.323 / 0.670 |
| pneu_incompleto | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 | 0.000 / 0.000 / 0.000 |
| pneu_sessao | 0.000 / 0.000 / 0.042 | 0.000 / 0.000 / 0.031 | 0.000 / 0.000 / 0.000 | 0.042 / 0.000 / 0.083 |
