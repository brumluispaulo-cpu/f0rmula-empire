# LAB-009 — Adaptação ao carro e conhecimento do acerto

Protótipo isolado em Godot 4.7.2, na branch derivada de `docs/lab-009-spec` em `9ebd0563eb8d6d34649a6a06f15b0da0a3836c5f`. A adaptação pertence ao par piloto/carro e o conhecimento, ao trio piloto/carro/configuração. Ambos começam em zero e saturam em 100 pontos. Selecionar outro acerto preserva a adaptação e o conhecimento de cada configuração. [Especificação](LAB-009.md)

Em milésimos inteiros, uma sessão concluída com volta válida concede `1000 + 10 × adaptabilidade` de adaptação e `voltas válidas × (50 + feedback técnico)` de conhecimento. Alterações de componentes descontam só da adaptação, com perda de `min(5000, soma das relevâncias × 10)` pontos-base sobre o valor corrente. A perda é truncada para baixo. Os limites de 1.000 voltas e 16 componentes por evento e os coeficientes são hipóteses experimentais. Uma sessão concluída seleciona o acerto informado, inclusive quando tem zero voltas e o ganho é zero.

T01–T03 verificam ganhos, arredondamento, perdas, saturação, isolamento, mudanças de acerto, validação, rollback e replay. T04 inclui 72 sessões, 24 por piloto, com seis mudanças de componentes. Os resultados finais abaixo estão em milésimos, na ordem **adaptação / conhecimento do acerto A / conhecimento do acerto B**.

| Piloto | Carro A | Carro B |
| --- | --- | --- |
| Alfa | 11.700 / 3.000 / 52.500 | 9.000 / 6.000 / 55.000 |
| Bravo | 17.550 / 6.000 / 100.000 | 13.500 / 12.000 / 100.000 |
| Charlie | 23.400 / 9.000 / 100.000 | 18.000 / 18.000 / 100.000 |

IDs de eventos ficam reservados por piloto e carro, inclusive quando a operação tem efeito zero. O snapshot é defensivo e fica em memória, e a fixture mantém todo o histórico de deduplicação. A integração futura deve definir fonte autorizada de eventos, identidade e retenção dos carros, acertos e IDs. O experimento não mede efeito sobre ritmo.

```sh
godot --headless --path . --script tests/experiments/car_adaptation/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI correspondente. [Histórico do CI](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions?query=branch%3Alab%2F009-car-adaptation)
