# SIM-ECO-005 · Completo com a rodada 86.1

**A correção resolveu a ausência total de largadas na abertura.** Nas oito sementes, todas as 42 equipes disputaram ao menos um GP no ano 1. A presença média nesse ano passou de zero a 99,80%. No horizonte de 100 anos, o Completo corrigido ficou entre Base e Indústria em presença, com fabricação muito maior e mais crises. Nenhuma das oito sementes cumpriu as três metas D97.

## Comparação com os mundos já concluídos

| Indicador | Base F123 | Indústria | Completo anterior | Completo 86.1 |
|---|---:|---:|---:|---:|
| M1 · presença em sessões ≥99% | 93,08% | 91,95% | 39,50% | 92,47% |
| M2 · fabricação ≥50% | 6,55% | 6,99% | 44,72% | 45,97% |
| M3 · mundos com insolvência anual sempre <10% | 0/8 | 0/8 | 7/8 | 1/8 |
| GPs por equipe-ano | 22,10 | 21,41 | 9,34 | 21,89 |
| Equipes-ano sem largada | 43 | 49 | 19.079 | 47 |
| Crises | 2.284 | 2.203 | 1.022 | 2.502 |
| Insolvências | 1.302 | 1.242 | 619 | 1.377 |

Cada coluna contém oito mundos de 42 equipes por 100 anos. Os percentuais M1 e M2 têm peso igual por semente. Crises e insolvências contam equipes-ano, com possível reincidência. Só o último cenário foi executado nesta rodada. As outras colunas usam os [resultados anteriores](../tabelas/mundos.csv) de b430d4b.

- **Frente à Base**, M1 caiu 0,61 ponto percentual e M2 aumentou 39,42 pontos. Houve 218 crises a mais. As três diferenças tiveram o mesmo sentido nas oito sementes.
- **Frente à Indústria**, M1 subiu 0,51 ponto percentual e M2 subiu 38,98 pontos. Houve 299 crises a mais, com aumento em sete sementes.
- **Frente ao Completo anterior**, M1 subiu 52,97 pontos percentuais e M2 subiu 1,25 ponto. As crises aumentaram em 1.480 equipes-ano. A retomada da atividade altera a exposição aos gastos e às receitas de GP. A comparação não separa esses efeitos.

Nenhuma semente atingiu M1 ou M2 no século completo. A única aprovação em M3 foi 530005, com pico de 9,52%. A média anual de insolvências foi 4,10%, mas 17 das 800 temporadas atingiram ou excederam o limite.

## Produção, revenda e reputação

Foram fabricadas 2.000.658 de 4.352.485 unidades obtidas. A fila recebeu 22.168 pedidos. Houve 21.899 inícios, 257 cancelamentos e 12 pendências no fechamento. Os pedidos iniciados esperaram 22,55 dias em média. Dos 683.767 pedidos-dia acumulados, 41.759 coincidiram com todos os postos ocupados na medição diária. A espera total inclui pedidos sem início.

COM-03 não encontrou lucro de revenda imediata nas 2.351.827 compras externas. Não houve venda em crise sob a política de proteção de reservas. A medição não cobre arbitragem futura.

A regra de reputação 84.2 e os valores iniciais por fabricante e semente foram preservados. As vendas mudaram com a abertura. A média final foi 69,69, frente a 68,81 anteriormente. Das 120 trajetórias, 83 terminaram em 100 e 36 em zero.

## Verificação

A rodada 86.1 preservou os sete projetos exclusivos sem alterar os kits físicos. A [verificação de abertura](../logs/test86.log) cobriu 336 equipes-semente e 2.352 projetos. As sementes 530001 e 530002 reproduziram byte a byte os oito CSVs comprimidos, o manifesto e os registros de sessões. As repetições ficam fora da amostra. A [suíte do contrato](../contrato-Completo86.log) passou nos 957 testes. Foram verificados 64 arquivos de dados e 33.600 registros financeiros.

[Método](README.md) · [Mundos](tabelas/mundos.csv) · [Diferenças pareadas](tabelas/pareado.csv) · [Série anual](tabelas/anual.csv) · [Fabricantes](tabelas/reputacao.csv) · [Financeiro](tabelas/financeiro/Completo86/) · [Hashes](dados.sha256)

Parciais provisórias no PR #102

- [2/8](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/102#issuecomment-7889112113)

- [4/8](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/102#issuecomment-7889276530)

- [6/8](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/102#issuecomment-7889352286)

- [8/8](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/102#issuecomment-7889434622)
