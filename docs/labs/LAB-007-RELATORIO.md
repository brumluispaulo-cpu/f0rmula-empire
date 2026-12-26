# LAB-007 — Evolução e envelhecimento dos pilotos

O núcleo experimental aplica ganhos aos 16 atributos individuais, limitados pelo potencial e pelo orçamento anual de cada atributo. O fechamento é sequencial e envelhece o piloto uma vez. A implementação usa pontos inteiros e IDs conforme o contrato StableId existente, em Godot 4.7.2. A branch parte da especificação em `b68d989308d4e4d71d510d02286fea54981a4e80`, sobre a base `11b3e56a2e3e4ad32e7dce0b3f13f8b3174a354d`. [Especificação](LAB-007.md)

A idade na abertura define o limite de ganho. A idade atingida no fechamento define quando começa o declínio. Os ganhos e as reduções chegam da fixture, e somente reflexos e resistência física sofrem redução neste recorte. O declínio conserva o potencial, e um ano fechado recusa novos comandos. A seleção dos atributos físicos e a sequência do fechamento são hipóteses experimentais. A simulação não modela aposentadoria nem sustenta conclusões de balanceamento.

T01–T03 cobrem as transições etárias, acúmulo por atividade, saturação, declínio, entradas inválidas, rollback e replay. T04 acompanha oito pilotos por vinte temporadas e compara os 16 atributos, os potenciais e o consumo anual a cada etapa. Os valores abaixo mostram início → após 10 → após 20 temporadas.

| Piloto e idade inicial | Reflexos | Resistência física | Frenagem | Feedback técnico |
| --- | --- | --- | --- | --- |
| Alfa, 16 | 30 → 50 → 48 | 18 → 45 → 43 | 45 → 78 → 78 | 54 → 83 → 83 |
| Bravo, 20 | 31 → 51 → 45 | 19 → 46 → 40 | 46 → 79 → 79 | 55 → 84 → 84 |
| Charlie, 25 | 32 → 50 → 41 | 20 → 41 → 32 | 47 → 74 → 80 | 56 → 83 → 85 |
| Delta, 30 | 33 → 34 → 24 | 21 → 22 → 12 | 48 → 65 → 75 | 57 → 74 → 84 |
| Eco, 32 | 34 → 28 → 18 | 22 → 16 → 6 | 49 → 63 → 73 | 58 → 72 → 82 |
| Foxtrot, 33 | 35 → 28 → 18 | 23 → 16 → 6 | 50 → 63 → 73 | 59 → 72 → 82 |
| Golfe, 35 | 36 → 27 → 17 | 24 → 15 → 5 | 51 → 62 → 72 | 60 → 71 → 81 |
| Hotel, 40 | 37 → 27 → 17 | 25 → 15 → 5 | 52 → 62 → 72 | 61 → 71 → 81 |

```sh
godot --headless --path . --script tests/experiments/driver_development/run_lab.gd
tools/run_tests.sh
```

A saída do runner inclui as trajetórias. O PR registra o SHA testado e o CI correspondente. [Histórico do CI](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions?query=branch%3Alab%2F007-driver-development)
