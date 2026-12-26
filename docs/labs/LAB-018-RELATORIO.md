# LAB-018 — Desempenho relativo por setor

Protótipo puro em Godot 4.7.2, isolado em `tests/experiments/sector_performance/`, a partir de `docs/lab-018-spec` (`d56b8bb`). O cálculo combina as cinco dimensões do setor e mantém numeradores inteiros até compor componentes (50%), piloto (25%), acerto (10%), estratégia (10%) e experiência/adaptação (5%). O retorno contém escores internos em pontos-base, sem conversão para ritmo. [Especificação](LAB-018.md)

T01 verifica os pesos e o truncamento após a composição da base. T02 usa a mesma estratégia e o mesmo acerto em cinco setores sintéticos. Cada par abaixo representa **piloto base / piloto alternativo**. Os resultados coincidiram com a referência aritmética independente.

| Setor | Pesos potência / aceleração / aero / frenagem / aderência | Carro de potência (bps) | Carro aero/frenagem (bps) |
| --- | --- | ---: | ---: |
| 1 | 55 / 20 / 10 / 10 / 5 | 8.039 / 7.848 | 7.504 / 7.313 |
| 2 | 15 / 50 / 10 / 10 / 15 | 7.739 / 7.653 | 7.599 / 7.513 |
| 3 | 10 / 10 / 50 / 15 / 15 | 7.190 / 7.314 | 8.143 / 8.267 |
| 4 | 10 / 15 / 15 / 50 / 10 | 7.294 / 7.392 | 8.167 / 8.264 |
| 5 | 20 / 15 / 15 / 10 / 40 | 7.587 / 7.602 | 7.659 / 7.674 |

T03 parte de 8.137 bps. Pneus, clima, combustível, fadiga e danos, aplicados isoladamente, resultam em 6.509, 7.405, 7.965, 6.609 e 7.695 bps. Em sequência canônica, o resultado é 4.453 bps. Com ar sujo, aplicado uma vez ao fim para gap de 0 a 1.000 ms inclusive, o resultado é 4.363 bps. Inverter pneus e clima mudaria o segundo estágio de 5.923 para 5.924 bps. T04 verifica tipos, estruturas, limites, preservação das entradas e replay.

Os vetores e fatores são sintéticos. O truncamento por etapa é uma hipótese experimental. A referência por setor não determina carro melhor no geral, ritmo absoluto nem abandono. A integração deve fornecer os cinco setores, as entradas normalizadas e o gap já apurado.

```sh
godot --headless --path . --script tests/experiments/sector_performance/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI correspondente. A regressão verifica catálogos usando PCKs, sem APK.
