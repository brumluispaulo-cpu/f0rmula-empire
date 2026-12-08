# LAB-015 — Vida útil, desgaste e reparações de componentes

Protótipo isolado em Godot 4.7.2, baseado em `docs/lab-015-spec` (`9617e07`). O núcleo calcula a vida teórica dos 15 tipos e desconta desgaste incremental por distância e condições. Usa saldo inteiro exato para avaliar alertas e utilizabilidade, e trunca a condição exibida em pontos-base. O desgaste normal não retorna penalidade progressiva de desempenho. [Especificação](LAB-015.md)

T01–T03 cobrem a tabela, durabilidade, saturação, limiares, reparações, validação, partições e replay. T04 confronta 27 casos de 305 km com um oráculo por distância equivalente. As colunas mostram a **condição final (%)**, com multiplicadores sintéticos de uso de 50%, 100% e 150%.

| Componente | Durabilidade | Uso 50% | Uso 100% | Uso 150% |
| --- | ---: | ---: | ---: | ---: |
| Motor | 0 | 87,80 | 75,60 | 63,40 |
| Motor | 50 | 93,90 | 87,80 | 81,70 |
| Motor | 100 | 95,93 | 91,86 | 87,80 |
| Freios | 0 | 79,66 | 59,33 | 39,00 |
| Freios | 50 | 89,83 | 79,66 | 69,50 |
| Freios | 100 | 93,22 | 86,44 | 79,66 |
| Chassi | 0 | 94,91 | 89,83 | 84,75 |
| Chassi | 50 | 97,45 | 94,91 | 92,37 |
| Chassi | 100 | 98,30 | 96,61 | 94,91 |

Na trajetória adicional, o motor de durabilidade 50 foi a 60% após 1.000 km. Um reparo recuperou 20% da perda, elevou a condição a 68%, reduziu a confiabilidade de 80 para 75 e preservou a quilometragem. Depois de 305 km a 120% de uso sintético, a condição foi a 53,36%.

As condições agregadas e a taxa de reparo escolhida dentro da faixa aprovada são entradas da fixture. Ao esgotar durante um bloco, o medidor contabiliza a distância solicitada. A integração deve resolver a distância efetiva e a ordem de parada. O protótipo não simula danos, falhas probabilísticas, custo ou prazo de reparo.

```sh
godot --headless --path . --script tests/experiments/component_wear/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI correspondente. A verificação de catálogos exporta somente PCKs, sem APK.
