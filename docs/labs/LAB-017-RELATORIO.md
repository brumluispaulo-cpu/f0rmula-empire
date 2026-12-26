# LAB-017 — Comportamento térmico e sobrecarga dos freios

Protótipo isolado em Godot 4.7.2, baseado em `docs/lab-017-spec` (`45eb37e`). O núcleo calcula uma temperatura geral da unidade de potência em milésimos de °C e um índice abstrato de sobrecarga dos freios. A temperatura e o índice aproximam-se dos alvos em ticks de 500 ms. A consulta separa perdas de potência e frenagem, alertas térmicos e indicadores para futura leitura de risco. [Especificação](LAB-017.md)

T01–T03 verificam os alvos, monotonicidade, arredondamento inteiro, partições, limiares, limites, rejeição de entradas e replay. T04 parte de 85 °C e índice 10, divide cada trajetória em blocos de 15, 15 e 30 minutos e compara os estados com uma referência por tick. As perdas estão na ordem **potência / frenagem**, em pontos-base.

| Trajetória | Minuto | Unidade (°C) | Sobrecarga | Perdas (bps) |
| --- | ---: | ---: | ---: | ---: |
| Normal | 15 | 100 | 35 | 0 / 0 |
| Normal | 30 | 105 | 53 | 0 / 0 |
| Normal | 60 | 100 | 35 | 0 / 0 |
| Esforço elevado, abertura 15 | 15 | 100 | 35 | 0 / 0 |
| Esforço elevado, abertura 15 | 30 | 135,25 | 100 | 1.010 / 1.500 |
| Esforço elevado, abertura 15 | 60 | 135,25 | 100 | 1.010 / 1.500 |
| Radiador a 20% a partir do minuto 15 | 15 | 100 | 35 | 0 / 0 |
| Radiador a 20%, esforço 4 | 30 | 130,5 | 82 | 820 / 825 |
| Radiador a 20%, esforço reduzido a 1 | 60 | 106,5 | 16 | 0 / 0 |

As equações, taxas e limiares de alerta são hipóteses. A abertura vem do cenário, e sua autorização pré-corrida fica com a integração. A disponibilidade do radiador representa falha, sem entrada de desgaste normal. O núcleo não calcula arrasto, combustível, ritmo ou ocorrência de falhas, e a fixture não estabelece estratégia ótima.

```sh
godot --headless --path . --script tests/experiments/thermal_management/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI. A regressão verifica catálogos usando somente PCKs.
