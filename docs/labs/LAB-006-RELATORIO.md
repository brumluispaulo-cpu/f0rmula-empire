# LAB-006 — Núcleo experimental de contratos profissionais

Em Godot 4.7.2, a prova de conceito cobre contratação, expiração, transferência e rescisão. A base é a branch `docs/lab-006-spec` no commit `4407754`, derivada da `main` em `11b3e56a2e3e4ad32e7dce0b3f13f8b3174a354d`. O código experimental está em `tests/experiments/personnel_contracts/`. [Especificação](LAB-006.md)

T01–T04 passaram com **241 asserções**. A simulação fez 60 ofertas por semente, em três equipes com 12 profissionais, durante cinco temporadas. O caixa combinado de equipes e profissionais permaneceu em 1.500.000 centavos por semente.

| Semente | Contratos aceitos (livres + transferências) | Rescisões | Expirações | Recusas | Vínculos finais | Multas (centavos) |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 617 | 37 (28 + 9) | 5 | 16 | 23 | 7 | 26.304 |
| 619 | 35 (25 + 10) | 5 | 16 | 25 | 4 | 24.048 |

As capacidades de funcionários e todos os valores da simulação são sintéticos. A idade mínima cobre pilotos da categoria principal, inclusive reservas. A oferta chega aceita por comando explícito. O salário vigente fica fixo em centavos int64, sem cobranças de folha ou de salário antecipado. A multa é calculada por `(salário mensal / 4) × meses restantes`, com salário múltiplo de quatro e meses inteiros. Contratos cuja compensação máxima excede int64 são rejeitados antes de vincular. Na rescisão a equipe paga ao profissional por hipótese operacional. Na transferência o pagamento vai à equipe anterior. Expirar libera a vaga sem multa. Datas parciais, arredondamento e comportamento de mercado ficam para especificação posterior. Os resultados descrevem apenas a fixture.

```sh
godot --headless --path . --script tests/experiments/personnel_contracts/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA final e a execução correspondente do CI. [Histórico do CI](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions?query=branch%3Alab%2F006-personnel-contracts)
