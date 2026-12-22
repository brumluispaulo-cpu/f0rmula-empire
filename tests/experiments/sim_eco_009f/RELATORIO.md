# SIM-ECO-009F · Liquidez e compromissos da Silver

**Recomendação — manter SEL como referência experimental.** Nenhuma das cinco variantes reduziu as insolvências da Silver sem aumentar as de Bronze ou Gold frente à SEL. A margem de caixa é promissora para a Silver, mas a decisão precisa considerar as outras duas categorias.

Base 902de2c do #120. Reutilizei as 24 execuções verificadas da 009E e rodei 40 mundos novos nas mesmas oito sementes, 530101 a 530108, cada um com 42 equipes e 100 anos. [Protocolo, definições e reprodução](README.md).

## De onde vêm as 68 insolvências adicionais

Na Silver, a A0 registrou 305 insolvências em 11.200 equipes-ano (2,72%), a FIX 382 (3,41%) e a SEL 373 (3,33%). O pacote FIX já acrescentava 77 casos. A seleção de obras da SEL recuperou nove. O contraste SEL − A0 abrange várias regras, inclusive a diferença no número de reservas.

| Categoria do mesmo ID no ano anterior | A0 casos / exposições | SEL casos / exposições | Diferença |
|---|---:|---:|---:|
| Silver | 191 / 10.552 | 237 / 10.637 | +46 |
| Gold | 114 / 247 | 136 / 285 | +22 |
| Bronze ou ano inicial | 0 / 401 | 0 / 278 | 0 |

Na permanência na Silver, o risco passou de 1,81% para 2,23%. Após Gold, passou de 46,15% para 47,72%. Aplicando as taxas da A0 às exposições da SEL, o aumento esperado pela composição é de cerca de 19 casos (85 × 191/10.552 + 38 × 114/247). Os outros 49 correspondem à mudança das taxas dentro dos grupos. É uma decomposição descritiva.

### Liquidez, folha e vencimentos

1. **Multa herdada.** Dos 373 casos da SEL, 364 começaram o ano com parcelas de multa do exercício anterior. Na A0 foram 297 de 305. O saldo é +67 com multa e +1 sem multa. A exposição à multa até caiu (6.026 para 5.947 equipes-ano). A taxa de insolvência entre expostos subiu de 4,93% para 6,12%. O grupo com multa e redutor do investidor passou de 10 para 38 casos, o grupo com multa sem redutor de 287 para 326.
2. **Compromissos.** Na Silver inteira, a média de fixos sobre investidor, assinatura e TV cresceu de 48,94% para 50,99%. A folha passou de 21,32% para 25,39% e a manutenção de 9,79% para 10,34%. O serviço dos empréstimos caiu de 16,81% para 14,22%. A abertura média melhorou de 27,51% para 32,92%, mas esconde situações distintas. Dentro da SEL, insolventes abriram com 12,72% de caixa e tiveram 83,18% de fixos mais 45,69% de multas. Nos demais, os valores foram 33,62%, 49,89% e 11,52%. São razões anuais retrospectivas, afetadas também pela própria crise.
3. **Calendário.** Só 19 dos 373 casos tiveram déficit na primeira projeção de 90 dias. O primeiro mínimo negativo surgiu em mais 134 casos nos dias 1–90, 211 nos dias 91–180 e nove depois. Com os fixos e multas acima da abertura mais entradas de base houve 225 casos contra 202 da A0 (+23). Fora desse grupo houve 148 contra 103 (+45). A soma anual deixa de fora a ordem de pagamentos e os demais custos de operação.
4. **Atrasos.** Na entrada em crise comum, a obrigação mais antiga registrada entre os insolventes mudou em +26 parcelas, +21 multas, +7 fornecedores, +3 salários e −5 manutenções. Mais 16 casos sem gatilho comum registrado completam os 68. A marca de atraso logístico de 120 dias aparece em 31 contra 15, com possível sobreposição. O gatilho comum é observado aos 90 dias, antes do limite de 120 para insolvência.

Esses recortes descrevem os mesmos casos e não podem ser somados entre si. A evidência aponta para a combinação de compromissos e pouca liquidez nas datas de pagamento. Não permite atribuir os 68 casos exclusivamente à folha, à multa ou ao crédito.

## Testes contra a SEL

Insolvências por categoria e presença por vaga. Cada intervenção incidiu somente na Silver. O mercado, a movimentação entre categorias e a sequência de decisões continuam compartilhados.

| Política | Bronze | Silver | Gold | Total | Presença B / S / G | Mundos M3 |
|---|---:|---:|---:|---:|---|---:|
| SEL | 387 | 373 | 96 | 856 | 92,47% / 94,24% / 95,54% | 6/8 |
| F · limitar trocas que elevam folha | 375 | 391 | 87 | 853 | 92,52% / 94,31% / 95,39% | 4/8 |
| P36 · preventivo em 36 meses | 383 | 406 | 96 | 885 | 92,54% / 94,66% / 95,15% | 3/8 |
| RES · margem de 25% | 357 | 274 | 111 | 742 | 92,34% / 95,58% / 94,76% | 3/8 |
| R125 · margem de 12,5% | 394 | 337 | 92 | 823 | 92,59% / 94,91% / 95,15% | 4/8 |
| LATE · margem de 25% a partir do dia 181 sem multas pendentes | 368 | 277 | 102 | 747 | 92,44% / 95,44% / 95,00% | 7/8 |

- F e P36 preservaram ou reduziram as insolvências de Bronze e Gold, mas pioraram a Silver. P36 reduziu o serviço médio da dívida na Silver de 14,22% para 8,14% das entradas de base, com juros de 1,03% para 1,28%. Alongar o prazo isoladamente foi insuficiente.
- RES reduziu os casos da Silver em todos os mundos, ao custo de 15 a mais na Gold. R125 deslocou a piora para Bronze (+7). A presença da Gold caiu nos cinco ensaios.
- **LATE merece investigação adicional, sem aprovação.** Reduziu a Silver em 7 a 16 casos em cada semente. A abertura média na Silver passou de 32,92% para 42,15% e as parcelas de 14,22% para 10,59% das entradas de base. A presença global por vaga subiu de 93,94% para 94,17%. O único ano fora de M3 foi o 92 da 530108 (5/42). Ainda assim, foram seis insolvências extras na Gold, com queda de 0,53 ponto de presença por vaga nessa categoria e de 0,03 em Bronze.
- Na Silver, das 96 insolvências evitadas no saldo de LATE, 53 vêm do grupo que permaneceu e 43 do grupo vindo da Gold. O fluxo Gold → Silver caiu de 285 para 211. Na Gold, as 96 insolvências da SEL e as 102 de LATE ocorreram em equipes que já estavam na Gold no ano anterior. O grupo de permanência passou de 9.219 para 9.293 equipes-ano. Não houve insolvência no próprio ano de promoção da Silver à Gold em nenhum dos dois braços.

**Próximo passo recomendado.** Antes de recalibrar a margem, investigar o efeito de LATE nas equipes que permanecem na Gold, separando tempo desde a promoção, folha e multas por coorte. Revalidar em sementes independentes. As variantes foram exploradas sobre os mesmos mundos e o agregado não substitui o critério por categoria.

## Conferência

Testes de fronteira aprovados. Conferidos 448 hashes de referências e 760 arquivos novos. Os resultados por categoria reconciliam presença e insolvências com os totais por mundo. Apenas arquivos experimentais, sem mudança de produção.

[Categorias](tabelas/categorias.csv) · [Pares por semente](tabelas/pares_contra_SEL.csv) · [Resumo](tabelas/resumo.csv) · [Origem](tabelas/silver_origem.csv) · [Multas herdadas](tabelas/heranca.csv) · [Gatilhos](tabelas/gatilhos.csv) · [Liquidez](tabelas/silver_deficit90.csv) · [Fixos](tabelas/silver_failure.csv) · [Hashes](tabelas/SHA256SUMS)
