# SIM-ECO-008 · FEM-CDX · Rodada 89

**A Bronze com +50% de transmissão e patrocínio obteve a maior presença e o menor número de crises e insolvências.** Em relação ao +0% corrigido foram 8.779 corridas perdidas a menos, 577 crises a menos e 294 insolvências a menos. As cinco medidas M1, M2, crises, insolvências e faltas em corrida melhoraram nos oito pares. O benefício adicional sobre +25% foi menor. Nenhum braço atingiu todas as metas.

**O teto passou a impedir mais viagens e compras de pneus.** No +50% foram 8.043 corridas perdidas por teto, contra 3.825 no +0%. As promoções da Bronze cresceram de 104 para 298. São resultados experimentais. Nenhum multiplicador foi adotado no jogo.

## Comparação pareada

Referência [#107 em 3fadeb8](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/3fadeb836ea7a9acfe00a10be00403b6977d9bd4/tests/experiments/sim_eco_007), Completo 87.1 + 88. Reuso dos oito mundos publicados. Cada braço novo usa as sementes 530001–530008, 42 equipes, 100 anos, 24 GPs, 33.600 equipes-ano, 806.400 corridas possíveis e 3.225.600 sessões de equipe. O +0% mede o efeito conjunto das três correções antes dos aumentos de receita. A comparação de calibração usa +0% como referência. Mesmos parâmetros em Silver e Gold, com trajetórias afetadas por mobilidade e mercado.

| Indicador | #107 | +0% | +25% | +50% |
|---|---:|---:|---:|---:|
| M1 · presença média, meta ≥99% | 92,474% | 92,428% | 93,129% | 93,344% |
| M2 · fabricação média, meta ≥50% | 46,049% | 45,894% | 46,417% | 47,018% |
| M3 · mundos com insolvência <10% em todos os anos | 0/8 | 0/8 | 2/8 | 2/8 |
| Temporadas com insolvência ≥10% | 33/800 | 22/800 | 17/800 | 16/800 |
| Insolvência média anual | 4,399% | 4,310% | 3,845% | 3,435% |
| Pior pico anual | 14,286% | 16,667% | 16,667% | 14,286% |
| Crises em equipes-ano | 2.686 | 2.679 | 2.281 | 2.102 |
| Insolvências em equipes-ano | 1.478 | 1.448 | 1.292 | 1.154 |
| Ausências de sessão | 242.752 | 244.227 | 221.619 | 214.686 |
| Corridas perdidas | 70.851 | 71.686 | 65.086 | 62.907 |

M1 exige ao menos um carro na sessão. M2 divide fabricação pelas unidades obtidas, excluindo abertura, reparos e testes. Médias por mundo com pesos iguais. Cinco insolvências em qualquer ano reprovam o mundo em M3. Crises e insolvências podem coincidir. Diferenças calculadas antes do arredondamento.

| Comparação | Δ M1 em p.p. | Δ M2 em p.p. | Δ crises | Δ insolvências | Δ corridas perdidas |
|---|---:|---:|---:|---:|---:|
| Correções +0% menos #107 | −0,046 | −0,155 | −7 | −30 | +835 |
| +25% menos +0% | +0,701 | +0,523 | −398 | −156 | −6.600 |
| +50% menos +0% | +0,916 | +1,124 | −577 | −294 | −8.779 |
| +50% menos +25% | +0,215 | +0,601 | −179 | −138 | −2.179 |

As correções isoladas elevaram M1 em três pares e reduziram insolvências em quatro. A queda de 30 insolvências coexistiu com 1.424 faltas físicas adicionais. O +25% elevou M1 e reduziu crises nos oito pares, elevou M2 e reduziu insolvências em sete. Comparado ao +25%, o +50% perdeu mais 49 corridas na semente 530005 e teve cinco insolvências adicionais em 530007. Oito pares permitem descrição, sem inferência de ótimo ou efeito individual de cada correção.

### Execução das correções

- **P0-1.** Prazo útil até D−0,5 tanto na prevenção como no serviço e reparo. A montagem já prevista entra no prazo, e a prevenção só desconta estoque pronto até o corte. O teste do chassi aceita dia 178,5 e rejeita 178,501 para o GP do dia 179. Uma solicitação inviável pode deixar de ser emitida. Corrigir a incoerência de prazo por si só não assegura reposição.
- **P0-2.** Preservada a D43 de 50% para os GPs futuros. Para o GP imediato a projeção completa o segundo pacote, considera frete vencendo no dia e juros sobre o negativo atual. Após liquidação, se faltam recursos para pneus dos carros aptos, a IA reavalia crédito preventivo para despesas exigíveis e pneus pelos limites vigentes. Não há veto de viagem adicional. No +0% as insuficiências somadas antes da avaliação foram US$ 49,033 bilhões e restaram US$ 49,002 bilhões. Valores são fotografias acumuladas, potencialmente repetidas. A reavaliação liberou US$ 37,33 milhões, parte absorvida por obrigações. Não se antecipam prêmios incertos.
- **P1-1.** Arquivos dividas.csv.zst identificam a emissão, o GP de origem e a baixa do principal logístico, juros pagos e motivos de crédito. Alocação analítica das baixas por ordem de vencimento. destinos.csv.zst registra instalações efetivas por serial de equipe, carro, origem e sequência. A data é a do relógio financeiro. Peças sem instalação não recebem destino fictício. As causas das obrigações comuns permanecem nas rubricas anuais.

## 89.1 · Multas e investidor

Valores financeiros em centavos nos arquivos brutos. Participações são razões de totais nominais acumulados sobre todas as entradas, inclusive empréstimos, em linha com o fluxo analisado na [Rodada 89](https://docs.google.com/document/d/10rY-gCtASQM5YhTPZJ6BdX3ceU5ffDZjBO2oLSPgtMA/edit). Não incluem caixa transportado. Para os anos 5–100 nos oito mundos do #107, 45,02% de aporte, 9,30% de multas e 9,51% de empréstimos. Excluindo crédito do denominador, multas no período completo do #107 representam 10,25%.

| Indicador | #107 | +0% | +25% | +50% |
|---|---:|---:|---:|---:|
| Aporte integral anual / entradas | 45,01% | 45,10% | 44,90% | 44,46% |
| Bônus do investidor / entradas | 1,83% | 1,82% | 1,77% | 1,74% |
| Multas lançadas / entradas | 9,27% | 9,44% | 9,65% | 9,71% |
| Multas Bronze / entradas Bronze | 10,13% | 10,50% | 10,02% | 9,83% |
| Multas Silver / entradas Silver | 9,79% | 9,98% | 10,54% | 10,85% |
| Multas Gold / entradas Gold | 8,87% | 8,98% | 9,15% | 9,15% |
| Acertos acima de 50% do aporte | 3.786 | 3.980 | 4.096 | 4.209 |

**Origem das multas.** Em 134.400 equipes-ano, 100% de D_multas corresponde às parcelas por descumprimento da meta do investidor. Teto, atraso, rescisão e outras origens somam zero nessa rubrica. O teto bloqueia, atraso logístico gera juros e a contratação lança indenização em D_contratacoes. No +0%, rescisões próprias equivalem a 0,0049% das entradas, contratação de rival a 0,0170% e transferências da academia a 0,3889%. A soma foi conferida por equipe-ano. O #107 só traz o total de contratações. [Multas por categoria e ano](tabelas/multas.csv) separa lançamento, geração, parcelas herdadas e valores fora de D_multas. A coluna de contratos segue a divisão na data de lançamento, a gerada segue a divisão de origem. A primeira das seis parcelas vence no fechamento e as cinco seguintes passam ao próximo ano. Lançamento não implica pagamento.

**Aportes.** Nenhum aporte anual fora da especificação experimental foi identificado. A rotina paga integralmente o contrato vigente na abertura, conserva o valor nominal durante sua vigência e acerta pela colocação da equipe após os prêmios. O capital inicial da equipe é separado. Para os 100.800 registros novos, auditoria independente da faixa sorteada por reputação, duração, meta, redutor, inflação de novas ofertas, continuidade, valor recebido e ajuste. Considerar o negativo logístico também no redutor não mudaria a faixa de nenhuma renovação observada. Para o #107, a meta é reconstruída a partir da oferta, divisão, ano e redutor registrado. Os valores, bônus e parcelas conciliam, mas o estado original da negociação e o instante exato do crédito não constam no CSV anual.

**Divergência documental nas penalidades.** A [D24 da especificação econômica, §2.3](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/docs/coord-eco-003-decisoes/docs/coordenacao/sim-eco-004/ESPECIFICACAO.md) e o motor do #107 usam 5/10/20/30/40/50/60/65% para 1 a 8 ou mais posições abaixo. O [GDD consolidado 1.3.0, linha 15](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/efda585/docs/GDD-CONSOLIDADO.md#L15) indica 50% desde a sexta posição. Ambos preveem bônus de 5% por posição acima até 25%. Mantida a D24 do controle, com parcelamento D34. Exemplo no #107, 530001, equipe 0, ano 1, Bronze, meta 6, posição 14, aporte US$ 16 milhões, multa de US$ 10,4 milhões contra US$ 8 milhões pela referência de 50%. A coluna excedente50 calcula a diferença aritmética na geração, sem simular efeitos de caixa. Não se alterou o GDD.

### Crédito e rolagem

| Indicador | #107 | +0% | +25% | +50% |
|---|---:|---:|---:|---:|
| Empréstimos / entradas | 9,51% | 9,55% | 9,39% | 9,16% |
| Principal médio no encerramento, US$ mi nominais | 28,97 | 29,26 | 28,93 | 28,42 |
| Mesmo saldo a preços do ano 1, US$ mi | 4,72 | 4,76 | 4,70 | 4,59 |
| Equipes-ano com nova captação e dívida anterior | 14.075 | 14.188 | 13.205 | 12.432 |
| Volume tomado com empréstimo ainda aberto | — | 86,58% | 86,17% | 85,84% |
| Anos médios com captação por trajetória | 55,19 | 55,43 | 53,04 | 50,72 |
| Trajetórias com crédito em ≥50 anos de 100 | 242/336 | 239/336 | 209/336 | 185/336 |
| Trajetórias com crédito em ≥75 anos | 15 | 10 | 4 | 3 |

Dívida média é o principal de empréstimos ao fim de cada equipe-ano, incluindo zeros. A série real desconta 3% ao ano. Negativo logístico e vencidos comuns são separados. Rolagem aproximada por crédito novo com principal ao fim do ano anterior. A sobreposição por volume usa o instante da contratação. Nenhuma medida identifica automaticamente refinanciamento da mesma dívida. Dependência recorrente usa metade das temporadas como corte descritivo, com sensibilidade a 75%. [Crédito por identidade](tabelas/credito.csv) inclui a maior sequência. Na Bronze, crédito caiu de 9,24% para 6,87% das entradas entre +0% e +50%. O principal real médio caiu de US$ 1,80 milhão para US$ 1,53 milhão.

## 89.2 · Faltas em corridas

| Primeiro impedimento | #107 | +0% | +25% | +50% |
|---|---:|---:|---:|---:|
| Caixa | 24.136 | 23.773 | 20.315 | 18.282 |
| Limite de três GPs | 15.029 | 14.940 | 12.893 | 12.235 |
| Insolvência | 2.512 | 2.564 | 2.361 | 2.255 |
| Peça ou carro | 24.783 | 26.207 | 23.343 | 21.669 |
| Piloto | 411 | 377 | 479 | 423 |
| Outra · teto de logística | 3.586 | 3.440 | 5.122 | 7.226 |
| Outra · teto de pneus | 394 | 385 | 573 | 817 |

Uma falta por equipe e GP, conforme a hierarquia do #107. O limite de viagem precede a tentativa de compra. O detalhe por sessão e divisão está em [faltas](tabelas/faltas.csv). No +50% a Bronze perdeu 22.968 corridas ante 29.045 no +0%. Só na Bronze, as faltas por teto passaram de 1.396 para 4.631. O ganho de liquidez convive com mais bloqueios de teto. Os dados não isolam o efeito de uma eventual mudança do limite.

## Competitividade

| Divisão | Braço | DP dos pontos | CV | Campeões distintos por mundo | Trocas de campeão | Promoções | Rebaixamentos |
|---|---|---:|---:|---:|---:|---:|---:|
| Bronze | #107 | 56,88 | 43,09% | 25,00 | 652 | 125 | 0 |
| Bronze | +0% | 55,96 | 42,33% | 25,38 | 656 | 104 | 0 |
| Bronze | +25% | 55,19 | 41,39% | 31,25 | 652 | 205 | 0 |
| Bronze | +50% | 54,13 | 40,28% | 33,38 | 660 | 298 | 0 |
| Silver | #107 | 49,39 | 46,58% | 28,88 | 699 | 226 | 125 |
| Silver | +0% | 49,13 | 46,40% | 28,88 | 683 | 224 | 104 |
| Silver | +25% | 49,50 | 46,19% | 31,25 | 696 | 221 | 205 |
| Silver | +50% | 49,78 | 46,21% | 34,25 | 712 | 239 | 298 |
| Gold | #107 | 42,84 | 57,48% | 23,88 | 692 | 0 | 226 |
| Gold | +0% | 42,77 | 58,49% | 24,00 | 690 | 0 | 224 |
| Gold | +25% | 43,43 | 58,23% | 25,00 | 690 | 0 | 221 |
| Gold | +50% | 43,55 | 58,40% | 24,38 | 674 | 0 | 239 |

Desvio padrão populacional dos pontos de construtores dentro da divisão por ano e coeficiente de variação anual (DP/média), depois média dos 800 campeonatos. Trocas contam diferenças de identidade em 792 transições observáveis por divisão. Promoções e descidas seguem a divisão no ano seguinte, computadas na origem até o ano 99. A dispersão da Bronze diminuiu e o conjunto de campeões cresceu. A alternância anual variou pouco. Mudanças de divisão também renovam os participantes.

## Reprodução e limitações

- [Método](README.md), [instrumentação](world.py), [auditoria](audit.py), [mundos](tabelas/mundos.csv), [diferenças por par](tabelas/pares.csv), [finanças](tabelas/financeiro.csv), [investidores](tabelas/investidor.csv.zst), [competição](tabelas/competicao.csv) e [hashes](SHA256SUMS).
- Somente a TV e o valor de patrocínio Bronze mudaram entre braços novos. Patrocínio inclui assinatura, parcelas por GP e acerto final. O realizado depende de ocupação, presença e resultados. A participação de receita própria na Bronze foi 28,87%, 34,09% e 38,54%. Diferenças nas outras divisões incluem efeitos indiretos.
- Fontes do motor em sim_eco_005/src/simulate.py:244–304,378–381,445–495,541–570,635–656, model.py:52–70 e sim_eco_007/finance.py:6–185. A auditoria verifica saldos de principal, juros, emissões, aquisições, presença, categorias, contagem de sessões e partidas. As tabelas financeiras agrupam por divisão e ano, incluindo valores herdados de contratos anteriores.
- Na semente 530008 do +0%, equipe 0, ano 38, dia 151, o arredondamento de uma parcela de seis centavos sobre quatro restantes gerava saldo negativo. Limitamos a cobrança e a projeção ao valor devido, sem mudar taxas ou prazos. Foi a única ocorrência nos novos mundos. [Verificação dos empréstimos anteriores](logs/parcelas.txt). A tentativa interrompida foi descartada.
- [Testes](logs/testes.txt) e [validação](logs/validacao.txt). Sementes 530001 e 530002 reproduzidas byte a byte por braço, excluídas da amostra. O arquivo auxiliar unidades.csv.zst de cada mundo é descartado após registrar seu hash, que também participa da comparação. Os demais arquivos de mundo são comparados integralmente. Verificar o manifesto global a partir desta pasta com sha256sum -c SHA256SUMS.
- Nenhuma alteração em produção, GDD ou nos resultados do #107. Sem build ou merge.
