# SIM-ECO-006 · FEM-CDX · Reputação 87.1 e diagnóstico de presença

**A falta de caixa para pagar a logística foi o principal impedimento à presença.** Ela explica 162.264 de 242.964 ausências na 86.1 (66,79%) e 166.556 de 250.511 na 87.1 (66,49%). O bloqueio pode ocorrer antes de a equipe atingir 90 dias de atraso. A crise formal, isoladamente, não explica o patamar de 92%.

**Na 87.1, nenhuma das 120 trajetórias de reputação terminou nos extremos.** Na 86.1, 119 terminaram em 0 ou 100. A mudança na distribuição coexistiu com uma queda média de 0,234 ponto percentual na presença. Nenhum dos dois braços alcançou M1 ou M2 em qualquer semente.

## Comparação pareada

Base [PR #102, 807ca3a](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/807ca3aeb5a1cae2da523f80bc3bf84680136b55/tests/experiments/sim_eco_005/rodada86). Os dois braços usam as mesmas oito sementes, 530001–530008, 42 equipes e 100 temporadas. Cada braço cobre 33.600 equipes-ano e 3.225.600 sessões de equipe. A unidade de comparação é o mundo. As diferenças seguem 87.1 menos 86.1.

| Indicador | Completo 86.1 | Completo 87.1 | Diferença |
|---|---:|---:|---:|
| M1 · presença média, meta ≥99% | 92,468% | 92,234% | −0,234 p.p. |
| M2 · fatia média fabricada, meta ≥50% | 45,966% | 46,032% | +0,066 p.p. |
| M3 · mundos com insolvência <10% em todos os anos | 1/8 | 0/8 | −1 |
| Temporadas com insolvência ≥10% | 17/800 | 20/800 | +3 |
| Insolvência média anual | 4,098% | 4,164% | +0,066 p.p. |
| Crises em equipes-ano | 2.502 | 2.551 | +49 |
| Insolvências em equipes-ano | 1.377 | 1.399 | +22 |
| Ausências de sessão | 242.964 | 250.511 | +7.547 |

M1 mede participação de pelo menos um carro em cada uma das 96 sessões anuais. M2 exclui abertura, reparos e testes. M3 reprova o mundo se cinco ou mais equipes ficarem insolventes em qualquer ano. A semente 530005 foi a única a cumprir M3 na 86.1. Seu pico anual passou de 9,52% a 11,90%.

M1 caiu em cinco pares e subiu em três. M2 subiu em cinco e caiu em três. As crises subiram em quatro pares e caíram em quatro. As insolvências subiram em três, caíram em quatro e empataram em um. Os totais admitem reincidência. Os sinais diferentes entre sementes limitam a generalização das médias.

## Reputação final

| Indicador no ano 100 | 86.1 | 87.1 |
|---|---:|---:|
| Trajetórias em 0 | 36 | 0 |
| Trajetórias em 100 | 83 | 0 |
| Trajetórias entre os extremos | 1 | 120 |
| Média | 69,69 | 59,89 |
| Mediana | 100,00 | 59,82 |
| Mínimo a máximo | 0 a 100 | 54,77 a 65,32 |

Cada semente contém cinco fabricantes em cada uma das três divisões. As reputações iniciais coincidiram em todas as 120 trajetórias. Na 87.1, 63 terminaram no intervalo de 50 a menos de 60 e 57 no de 60 a menos de 70.

O controle reproduz a implementação efetiva de 84.2 no #102, que usava a fração de vendas na metade superior. A 87.1 usa qualidade normalizada, quebras relativas aos cinco fabricantes e retorno à média. Assim, o contraste mede a substituição da rotina inteira. Não identifica separadamente a contribuição do retorno à média. Os controles 50→52, 80→75 e 95→91,5 passaram antes da rodada, assim como o caso sem vendas e o limite positivo.

## Diagnóstico de M1

Cada célula de causa representa a porcentagem **das ausências da própria linha**. A mesma sessão perdida por dois carros conta uma vez. Os totais por braço combinam os registros individuais. Pequenas diferenças de soma decorrem de arredondamento.

### Classificação por impedimento imediato

A classificação operacional das parciais chama de crise financeira a falta de caixa para logística ou pneus sem insolvência já registrada no ano. A coluna insolvência exige o mesmo impedimento de caixa após o registro de insolvência. Falta de peça ou carro inclui a interrupção sem reposição. Outra reúne o teto de gastos. O motor não tem uma recusa explícita de inscrição.

| Braço | Divisão | Ausências | Crise financeira | Insolvência | Peça ou carro | Piloto | Inscrição | Outra |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 86.1 | Bronze | 106.961 | 69,03% | 9,17% | 15,82% | 1,05% | 0,00% | 4,93% |
| 86.1 | Silver | 76.346 | 63,94% | 5,19% | 23,08% | 0,46% | 0,00% | 7,34% |
| 86.1 | Gold | 59.657 | 50,00% | 0,71% | 40,22% | 0,05% | 0,00% | 9,01% |
| 86.1 | Total | 242.964 | 62,76% | 5,84% | 24,09% | 0,62% | 0,00% | 6,69% |
| 87.1 | Bronze | 109.906 | 69,40% | 8,39% | 15,96% | 0,79% | 0,00% | 5,46% |
| 87.1 | Silver | 79.448 | 62,69% | 5,26% | 24,59% | 0,40% | 0,00% | 7,07% |
| 87.1 | Gold | 61.157 | 50,60% | 1,09% | 41,40% | 0,14% | 0,00% | 6,78% |
| 87.1 | Total | 250.511 | 62,68% | 5,61% | 24,91% | 0,51% | 0,00% | 6,29% |

A falta de caixa, somando as duas primeiras causas, respondeu por 68,60% e 68,29% das ausências. A logística concentrou a maior parte. Os pneus responderam por 4.400 e 4.528 ausências. Na Gold, a indisponibilidade de carro ou peça se aproximou da falta de caixa e respondeu por cerca de 40% a 41% das ausências. Na Bronze, ficou perto de 16%.

### Classificação com o critério formal de crise

Para distinguir as definições, a tabela abaixo exige que o indicador de crise já tenha sido acionado no ano por atraso de pelo menos 90 dias. A falta de caixa sem esse registro nem insolvência passa a outra, mantendo os mesmos eventos e denominadores. A flag anual pode continuar ativa após regularização. Não equivale a uma proibição de participar.

| Braço | Divisão | Ausências | Crise financeira | Insolvência | Peça ou carro | Piloto | Inscrição | Outra |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 86.1 | Bronze | 106.961 | 11,18% | 9,17% | 15,82% | 1,05% | 0,00% | 62,78% |
| 86.1 | Silver | 76.346 | 5,91% | 5,19% | 23,08% | 0,46% | 0,00% | 65,37% |
| 86.1 | Gold | 59.657 | 1,86% | 0,71% | 40,22% | 0,05% | 0,00% | 57,15% |
| 86.1 | Total | 242.964 | 7,24% | 5,84% | 24,09% | 0,62% | 0,00% | 62,21% |
| 87.1 | Bronze | 109.906 | 11,89% | 8,39% | 15,96% | 0,79% | 0,00% | 62,96% |
| 87.1 | Silver | 79.448 | 5,32% | 5,26% | 24,59% | 0,40% | 0,00% | 64,44% |
| 87.1 | Gold | 61.157 | 2,20% | 1,09% | 41,40% | 0,14% | 0,00% | 55,17% |
| 87.1 | Total | 250.511 | 7,44% | 5,61% | 24,91% | 0,51% | 0,00% | 61,53% |

Em 134.896 ausências da 86.1 e 138.380 da 87.1, faltou caixa sem crise formal nem insolvência já registrada no ano. Isso explica a predominância de outra na leitura estrita. A classificação hierárquica registra a barreira observável à sessão. Ela não atribui uma causa econômica anterior à falta de peças.

## Evidências e limites

O observador reconstituiu os oito mundos da 86.1 e comparou os arquivos de cada um com os originais do #102, incluindo presença. As duas sementes iniciais da 87.1 foram repetidas com outro PYTHONHASHSEED. Todos os arquivos dessas repetições coincidiram byte a byte. Os 16 mundos da comparação excluem as duas repetições. Os registros reconciliam 493.475 ausências individuais com as sessões observadas, sem duplicatas.

A taxa de quebras considera falhas mecânicas no ano, inclusive de unidades anteriores, por 100 vendas do ano. Na média dos cinco, o fabricante sem vendas entra com taxa zero e recebe apenas o retorno à média. O [método e a reprodução](README.md) detalham essas convenções. Os resultados são descritivos das oito sementes.

[Mundos](tabelas/mundos.csv) · [Diferenças por semente](tabelas/pareado.csv) · [Anual](tabelas/anual.csv) · [Causas](tabelas/causas.csv) · [Crise formal](tabelas/causas_crise_formal.csv) · [Por semente](tabelas/causas_semente.csv) · [Detalhes](tabelas/detalhes.csv) · [Reputação anual](tabelas/reputacao.csv) · [Trajetórias finais](tabelas/reputacao_final.csv) · [Distribuição](tabelas/distribuicao.csv) · [Dados](dados/) · [Portão](logs/replay.log) · [Controles](logs/controles.txt) · [Hashes](SHA256SUMS)

Parciais provisórias no PR #105
- [86.1 · 530001 e 530002](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105#issuecomment-7890957573)
- [87.1 · 530001 e 530002](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105#issuecomment-7891036851)
- [86.1 · 530003 e 530004](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105#issuecomment-7891193694)
- [87.1 · 530003 e 530004](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105#issuecomment-7891273796)
- [86.1 · 530005 e 530006](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105#issuecomment-7891355143)
- [87.1 · 530005 e 530006](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105#issuecomment-7891435690)
- [86.1 · 530007 e 530008](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105#issuecomment-7891518986)
- [87.1 · 530007 e 530008](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/105#issuecomment-7891597459)
