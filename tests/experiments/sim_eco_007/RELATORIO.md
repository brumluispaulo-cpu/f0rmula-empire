# SIM-ECO-007 · FEM-CDX · Logística da rodada 88 e faltas por sessão

**A rodada 88 teve 2.160 corridas perdidas a menos, mas 135 crises e 79 insolvências a mais.** A presença média subiu 0,241 ponto percentual. Nos oito mundos da 88, todas as 42 equipes atingiram o limite de três GPs e tiveram ao menos uma viagem bloqueada ao longo dos 100 anos.

**As faltas se espalharam pelas equipes e se concentraram no fim da temporada.** Nos dois braços, todas as equipes perderam corridas em mais de um ano. Os oito últimos GPs reuniram cerca de 70% das corridas perdidas.

## Comparação pareada

Controle Completo 87.1 do [PR #105, 2a7c4e0](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/2a7c4e0ad5f96408dc1b444d539c8f0cde079a4d/tests/experiments/sim_eco_006). Oito sementes 530001–530008, 42 equipes e 100 anos por braço. Cada braço tem 33.600 equipes-ano, 806.400 oportunidades de corrida e 3.225.600 sessões de equipe. As diferenças são 88 menos 87.1. As repetições ficam fora da amostra.

| Indicador | 87.1 | 88 | Diferença |
|---|---:|---:|---:|
| M1 · presença média, meta ≥99% | 92,234% | 92,474% | +0,241 p.p. |
| M2 · fabricação média, meta ≥50% | 46,032% | 46,049% | +0,017 p.p. |
| M3 · mundos com insolvência <10% em todos os anos | 0/8 | 0/8 | 0 |
| Temporadas com insolvência ≥10% | 20/800 | 33/800 | +13 |
| Insolvência média anual | 4,164% | 4,399% | +0,235 p.p. |
| Crises em equipes-ano | 2.551 | 2.686 | +135 |
| Insolvências em equipes-ano | 1.399 | 1.478 | +79 |
| Ausências de sessão | 250.511 | 242.752 | −7.759 |
| Corridas perdidas | 73.011 | 70.851 | −2.160 |

M1 exige pelo menos um carro por sessão e M2 considera unidades obtidas, excluindo abertura, reparos e testes. As médias dão o mesmo peso a cada mundo. As diferenças foram calculadas antes do arredondamento. M3 reprova um mundo com cinco ou mais insolvências em qualquer ano. Nenhum mundo atingiu as três metas.

A presença aumentou e as corridas perdidas diminuíram em sete dos oito pares. A exceção foi 530004, com 106 corridas perdidas a mais. M2 subiu em seis pares, as crises aumentaram em seis e as insolvências em sete. Os resultados descrevem estas oito sementes.

## Juros pagos e limite de viagem

| US$ nominais acumulados nos oito mundos | 87.1 | 88 |
|---|---:|---:|
| Juros de empréstimos | 135.435.678.617,67 | 135.260.342.145,75 |
| Juros do negativo logístico | 0,00 | 582.403.029,59 |
| Total pago | 135.435.678.617,67 | 135.842.745.175,34 |

O aumento líquido foi de US$ 407.066.557,67. Os totais somam 100 anos de cada mundo, sem deflação. Nos pagamentos parciais de parcelas, considera-se que o juro da parcela é quitado antes do principal. O saldo em aberto não entra nos juros pagos. Ao final do ano 100 ainda havia US$ 104.926,29 de juros logísticos pendentes nos oito mundos.

O limite é específico da 88. As 336 identidades equipe-semente atingiram o limite tanto no pico entre GPs quanto no despacho. Houve 6.708 equipes-ano com pelo menos um despacho no limite ou acima dele e 15.029 viagens efetivamente bloqueadas. A Bronze respondeu por 9.118 bloqueios (60,67%). O indicador de 90 dias negativos foi acionado em 1.088 equipes-ano e o de 120 dias em 146. Podem coincidir com outros vencidos e não se somam às crises ou insolvências da tabela.

## Faltas em corridas por causa e divisão

Uma falta significa que nenhum carro da equipe largou. Atribui-se uma causa imediata por equipe e GP. A coluna limite indica bloqueio efetivo. Insuficiência de caixa depois de insolvência registrada no ano entra em insolvência. Outra reúne impedimentos pelo teto de gastos.

| Braço | Divisão | Caixa | Limite | Insolvência | Peça ou carro | Piloto | Outra | Total |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 87.1 | Bronze | 19.069 | 0 | 2.305 | 6.315 | 218 | 1.499 | 29.406 |
| 87.1 | Silver | 12.451 | 0 | 1.044 | 8.087 | 79 | 1.404 | 23.065 |
| 87.1 | Gold | 7.736 | 0 | 166 | 11.580 | 22 | 1.036 | 20.540 |
| **87.1** | **Total** | **39.256** | **0** | **3.515** | **25.982** | **319** | **3.939** | **73.011** |
| 88 | Bronze | 10.443 | 9.118 | 1.830 | 6.245 | 269 | 1.396 | 29.301 |
| 88 | Silver | 8.330 | 4.051 | 580 | 7.725 | 123 | 1.506 | 22.315 |
| 88 | Gold | 5.363 | 1.860 | 102 | 10.813 | 19 | 1.078 | 19.235 |
| **88** | **Total** | **24.136** | **15.029** | **2.512** | **24.783** | **411** | **3.980** | **70.851** |

Na 87.1, somando caixa e insolvência, houve 41.639 impedimentos por falta de caixa para logística e 1.132 para pneus. Na 88, o transporte passou a ser faturado. Os 26.648 impedimentos por caixa ou insolvência nesse braço ocorreram na compra de pneus. A classificação registra o primeiro bloqueio observado. Uma equipe impedida de viajar não chega à decisão de comprar pneus.

## Tipo de sessão e fase da temporada

| Braço | Sessão | Caixa | Limite | Insolvência | Peça ou carro | Piloto | Outra | Total |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 87.1 | Treino | 78.512 | 0 | 7.030 | 16.947 | 638 | 7.878 | 111.005 |
| 87.1 | Classificação | 39.256 | 0 | 3.515 | 19.466 | 319 | 3.939 | 66.495 |
| 87.1 | Corrida | 39.256 | 0 | 3.515 | 25.982 | 319 | 3.939 | 73.011 |
| 88 | Treino | 48.272 | 30.058 | 5.024 | 15.204 | 822 | 7.960 | 107.340 |
| 88 | Classificação | 24.136 | 15.029 | 2.512 | 18.493 | 411 | 3.980 | 64.561 |
| 88 | Corrida | 24.136 | 15.029 | 2.512 | 24.783 | 411 | 3.980 | 70.851 |

Treino soma TL1 e TL2, com o dobro de oportunidades das demais linhas. Cada fase corresponde a oito GPs. Os [cruzamentos completos](tabelas/causas.csv) incluem a quantidade, a parcela das faltas e a taxa sobre as oportunidades em cada combinação de braço, categoria, sessão e fase.

| Corridas perdidas | GPs 1–8 | GPs 9–16 | GPs 17–24 | Parcela final |
|---|---:|---:|---:|---:|
| 87.1 | 4.824 | 16.452 | 51.735 | 70,86% |
| 88 | 4.991 | 15.999 | 49.861 | 70,37% |

## Peça ou carro

| Impedimento imediato na corrida | 87.1 | 88 |
|---|---:|---:|
| Fila de fabricação ou produção pendente | 8 | 20 |
| Estoque | 17.513 | 17.164 |
| Cota | 0 | 0 |
| Quebra sem reposição | 2.500 | 2.444 |
| Componente sem projeto | 0 | 0 |
| Custo | 5.961 | 5.155 |
| **Total** | **25.982** | **24.783** |

Estoque respondeu por 67,40% e 69,26% das faltas físicas. Inclui entregas tardias e desgaste sem reserva utilizável. A cota penaliza a posição de largada no motor, sem impedir a participação. Nenhuma falta recebeu a classificação sem projeto. Os sinais de quebra são por carro e os de fila por tipo de peça. Quando coexistem bloqueios, a ordem de atribuição descrita no [método](README.md) escolhe um único motivo. Os dados não provam qual pedido teria evitado a falta.

## Reincidência

Em cada braço, as 336 identidades equipe-semente perderam corridas em vários anos. A mediana foi de 204,5 corridas perdidas por identidade na 87.1 e 195,5 na 88, em 2.400 oportunidades. As 34 identidades com mais faltas concentraram 18,14% e 18,52% das corridas perdidas. Para alcançar metade do total foram necessárias 119 e 118 identidades, respectivamente. Houve reincidência ampla, com exposição desigual. A identidade acompanha a equipe nas mudanças de categoria e não é agrupada entre sementes.

## Verificação e arquivos

Os oito controles reproduziram os arquivos do #105 byte a byte. As sementes 530001 e 530002 da 88 repetiram todos os arquivos byte a byte com outra semente de hash do Python. Os sete testes financeiros passaram. A consolidação confere caixa, faturas, passivo entre anos, juros, número de largadas e ausência única por equipe e sessão. Os prazos usam o calendário diário do motor. O comparativo usa o conjunto 88.1–88.8, sem separar o efeito individual de cada item.

[Mundos](tabelas/mundos.csv) · [Pares](tabelas/pareado.csv) · [Equipes-ano](tabelas/equipes_ano.csv) · [Causas](tabelas/causas.csv) · [Peças](tabelas/pecas.csv) · [Detalhes](tabelas/faltas_detalhadas.csv) · [Reincidência](tabelas/reincidencia.csv) · [Concentração](tabelas/concentracao.csv) · [Dados](dados/) · [Testes](logs/testes.log) · [Portão](logs/replay.log) · [Hashes](SHA256SUMS)

Parciais provisórias no PR #107
- [87 · 530001 e 530002](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7892227356)
- [88 · 530001 e 530002](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7892308241)
- [87 · 530003 e 530004](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7892466402)
- [88 · 530003 e 530004](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7892545942)
- [87 · 530005 e 530006](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7892625922)
- [88 · 530005 e 530006](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7892705544)
- [87 · 530007 e 530008](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7892790783)
- [88 · 530007 e 530008](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/107#issuecomment-7892870903)
