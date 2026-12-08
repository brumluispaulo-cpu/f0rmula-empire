# LAB-013 — Pneus, desgaste e temperatura por eixo

Protótipo isolado em Godot 4.7.2, baseado em `docs/lab-013-spec` (`591a806`). O jogo mantém um composto e dois estados independentes de desgaste e temperatura. Os controles entram uma vez no desgaste. A condição exibida é truncada em pontos-base, enquanto alertas, risco e interpolação usam o saldo exato. A consulta separa perda térmica, perda por desgaste e desempenho ideal de referência no seco. [Especificação](LAB-013.md)

T01–T03 cobrem parâmetros dos cinco compostos, os cinco níveis de cada controle, aquecimento e resfriamento, saturação, partições, limiares, rejeição de entradas e replay. T04 usa 50 km, condições dianteira/traseira de 110%/90%, temperaturas iniciais de 30/120 °C e alvos de 97/74 °C. Todos os 15 casos atingiram esses alvos. As colunas mostram **condição dianteira / traseira (%)**. Cada estratégia usa o mesmo nível de agressividade e utilização.

| Composto | Conservadora (1) | Normal (3) | Agressiva (5) |
| --- | ---: | ---: | ---: |
| Macio | 61,50 / 68,50 | 26,66 / 40,00 | 0 / 0 |
| Médio | 75,93 / 80,31 | 54,16 / 62,50 | 3,63 / 21,15 |
| Duro | 83,01 / 86,10 | 67,64 / 73,52 | 31,97 / 44,34 |
| Intermediário | 73,75 / 78,52 | 50,00 / 59,09 | 0 / 13,98 |
| Chuva intensa | 80,75 / 84,25 | 63,33 / 70,00 | 22,90 / 36,92 |

A taxa térmica por metro, as curvas de perda e a aplicação combinada dos multiplicadores por eixo são hipóteses desta fixture. O risco abaixo de 20% é um indicador. O protótipo não sorteia furos, não determina abandono e não calcula ritmo nem aderência no molhado. Os resultados não estabelecem estratégia ótima.

```sh
godot --headless --path . --script tests/experiments/tyre_wear/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI correspondente.
