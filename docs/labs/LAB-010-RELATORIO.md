# LAB-010 — Fadiga e recuperação física dos pilotos

Protótipo puro em Godot 4.7.2, baseado em `docs/lab-010-spec` no SHA `105a0585535db56123579d427aa876b68ba1b114`. Condução e descanso usam distância e tempo simulados inteiros, com fadiga em milionésimos de ponto entre 0 e 100. A consulta interpola a curva de penalidade, trunca em pontos-base inteiros e indica atenção a partir de 60 e estado crítico a partir de 80. [Especificação](LAB-010.md)

T01–T03 cobrem referências aritméticas, monotonicidade, saturação, equivalência por partições com condições constantes, validação estrita e replay. T04 parte de 30 pontos de fadiga e percorre 305 km com clima 60 e exigência de circuito 40. Em cada célula, os valores em pontos são **chegada / após 12 h / após 24 h**. Os dois descansos partem da chegada.

| Resistência | Conservadora (1) | Normal (3) | Agressiva (5) |
| ---: | --- | --- | --- |
| 10 | 14,750 / 0,494 / 0 | 69,650 / 55,394 / 41,138 | 94,050 / 79,794 / 65,538 |
| 35 | 7,125 / 0 / 0 | 65,685 / 48,189 / 30,693 | 90,085 / 72,589 / 55,093 |
| 65 | 0 / 0 / 0 | 61,110 / 39,726 / 18,342 | 85,510 / 64,126 / 42,742 |
| 90 | 0 / 0 / 0 | 57,450 / 32,826 / 8,202 | 81,850 / 57,226 / 32,602 |

Os coeficientes, limites por chamada, condições e unidades da fixture são hipóteses experimentais. A recuperação conservadora usa uma única taxa durante a condução. A penalidade é consultiva. A integração futura deve fornecer a distância e o tempo simulados e aplicar a penalidade uma vez. A fixture não estabelece realismo fisiológico nem equilíbrio esportivo.

```sh
godot --headless --path . --script tests/experiments/driver_fatigue/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI correspondente. [Histórico do CI](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions?query=branch%3Alab%2F010-driver-fatigue)
