# SIM-ECO-005 · FEM-CDX · Resultado dos 24 mundos

**Nenhum mundo cumpriu as três metas D97.** No Completo, nenhuma das 42 equipes largou no primeiro ano de nenhuma das oito sementes. A fabricação aumentou, mas a participação nas sessões caiu 53,58 pontos percentuais frente à Base. A redução de crises nesse braço coincide com muito menos atividade em pista. Os resultados não sustentam uma conclusão de melhora econômica isolada.

## Desenho e validade

Controle F123, fase 17 do [PR #100](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/100), commit 1f74f13. Três braços, sementes pareadas 530001–530008, 100 anos e 42 equipes. Cada braço tem 33.600 equipes-ano. A unidade de comparação é o mundo. Os percentuais M1 e M2 abaixo são médias das oito proporções por mundo. Crises e insolvências são totais de equipes-ano, com reincidência possível. Não se trataram as equipes como observações independentes.

| Indicador | Base | Indústria | Completo |
|---|---:|---:|---:|
| M1 · sessões com ao menos um carro, meta ≥99% | 93,08% | 91,95% | 39,50% |
| M2 · unidades fabricadas, meta ≥50% | 6,55% | 6,99% | 44,72% |
| M3 · mundos com insolvência <10% em todos os anos | 0/8 | 0/8 | 7/8 |
| Insolvência média anual | 3,88% | 3,70% | 1,84% |
| Crises | 2.284 | 2.203 | 1.022 |
| Insolvências | 1.302 | 1.242 | 619 |
| GPs por equipe-ano | 22,10 | 21,41 | 9,34 |
| Equipes-ano sem largada | 43 | 49 | 19.079 |
| Fabricadas | 305.765 | 306.601 | 1.063.977 |
| Obtidas, incluindo fabricação | 4.669.818 | 4.386.296 | 2.379.287 |

M1 considera 96 sessões por equipe-ano. M2 exclui abertura, testes e reparos. Nenhum dos 24 mundos passou em M1 ou M2. Cinco insolvências em qualquer ano bastam para reprovar M3. A única reprovação do Completo foi 530002, com pico de 14,29%.

## Comparação por semente

- **Indústria frente à Base.** M1 caiu nas oito sementes, em média 1,13 ponto percentual. M2 subiu em seis, com média de +0,44 ponto percentual. O volume fabricado cresceu apenas 836 unidades no conjunto, enquanto a quantidade total obtida caiu 283.522. Houve 81 crises a menos no total, com aumento em duas sementes.
- **Completo frente à Indústria.** Nas oito sementes, houve mais participação da fabricação e menos presença em pista. As diferenças médias foram +37,73 e −52,45 pontos percentuais, respectivamente. As crises caíram em todas as sementes. Em 56,78% das equipes-ano não houve largada.
- **Abertura do Completo.** A fase 17 começa sem projetos de asas, assoalho, sidepods e cobertura. A rodada 75 impede comprar essas peças. A equipe depende de desenvolver e fabricar o conjunto. No ano 1, as 16.128 ausências por carro foram classificadas como prazo. A presença média em sessões só chegou a 0,29% no ano 2 e 12,14% no ano 3. No horizonte integral, o código prazo agrega 906.120 ausências, 87,84% do total do Completo. O motor reúne nessa classificação falta de projeto sem alternativa de compra, falta de opção elegível e prazo insuficiente. Não é possível atribuir esse total apenas ao transporte ou à fila.

## Fábrica e fila

| Indicador acumulado | Indústria | Completo |
|---|---:|---:|
| Entradas | 3.080 | 12.722 |
| Inícios | 3.070 | 12.717 |
| Canceladas antes de iniciar | 10 | 5 |
| Pico de pedidos por equipe | 18 | 22 |
| Espera total em pedidos-dia | 57.493 | 252.837 |
| Pedidos-dia sem posto na verificação diária | 3.041 | 19.184 |
| Dias por pedido iniciado, ponderados por pedido | 16,11 | 19,76 |

A espera total inclui pedidos cancelados. A média até o início considera apenas ordens iniciadas. A falta de posto coincidiu com 5,29% e 7,59% da espera, respectivamente. As demais restrições não foram individualizadas. A Base não possui essa fila. Não houve excedente de estoque observado no fechamento diário. A política não cancelou obras em curso, portanto o estorno da rodada 62 não foi exercitado. O planejador preserva pedidos elegíveis entre anos e não programa projetos exclusivos para a temporada seguinte.

## Comércio e reputação

**COM-03.** Nenhuma das 1.315.310 aquisições externas do Completo teria lucro em revenda imediata, considerando desembolso, frete aplicável e custo equivalente de fabricação com materiais. A condição comercial usa o mínimo histórico. Não houve venda de excedente em crise sob a proteção de duas reservas por tipo. Não houve teto antiexploração. O teste não elimina risco de revenda diferida, mudança de categoria ou reprecificação.

**Fabricantes.** Em 120 trajetórias de fabricante por divisão e semente, a reputação média passou de 50 para 68,81. Ao final, 80 terminaram em 100 e 35 em zero. As médias finais foram 67,38 na Bronze, 72,50 na Silver e 66,55 na Gold. A concentração nos extremos depende da regra experimental de atualização pela qualidade das vendas e do limite anual de ±5. A fórmula e as demais hipóteses constam no [método](README.md).

## Verificação e arquivos

Os seis mundos do portão foram repetidos fora da amostra. Os sete CSVs, o manifesto e, no Completo, a série de reputação coincidiram byte a byte. A presença da Base foi observada na repetição inicial e reconciliada com as largadas. Os 56 hashes do controle coincidiram com F123 histórico. Os 957 testes do contrato do PR #99 passaram em cada braço. O plugin AnyIO emitiu um aviso de compatibilidade futura com pytest 10 em cada execução. Os testes locais passaram em 15 casos. A consolidação verificou 100.800 chaves, continuidade de caixa, aquisições e sessões. Os testes de contrato cobrem a API e a exportação herdadas. Não certificam as hipóteses novas de comportamento.

[Mundos](tabelas/mundos.csv) · [Diferenças pareadas](tabelas/pareado.csv) · [Anos e ausências](tabelas/anual.csv) · [Fabricantes](tabelas/reputacao.csv) · [Financeiro](tabelas/financeiro/) · [Metas D26-B](tabelas/metas.csv) · [Manifestos](dados.sha256) · [Portões e links das parciais](logs/) · [Resultados provisórios](parciais/)

Experimento isolado. Sem calibração, alteração de GDD, mudanças de acerto, treinos ou pit stop, merge ou APK.
