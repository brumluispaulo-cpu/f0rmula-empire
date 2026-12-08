# LAB-011 — Combustível, autonomia e massa

Protótipo isolado em Godot 4.7.2, baseado em `docs/lab-011-spec` no SHA `25df65aa6e9c5e04822ab4d15b67c5bc25ad3847`. Calcula consumo, autonomia, massa do combustível e reserva projetada nas três categorias. A transição satura o consumo no saldo e marca esgotamento quando o saldo chega a zero. [Especificação](LAB-011.md)

A taxa aprovada para F3000 no modo de 118% é 283,2 µL/m. A carga inicial continua em µL inteiros. O saldo e o consumo devolvem o par `ul` e `tenths`, e o chamador passa ambos ao próximo passo. A distância devolve metros completos, o resto em volume e a taxa em décimos de µL/m. A fração de metro é o resto em décimos dividido pela taxa. Isso preserva o consumo e a distância entre partições e mantém a massa exata em µg. A projeção emite reserva abaixo de 3 L e dá prioridade ao estado crítico quando o saldo é insuficiente.

**T04.** Cada célula mostra consumo em litros / autonomia em metros completos com tanque cheio. Os 15 cenários cobriram 305 km. Com carga parcial de 60 L no modo normal, a F3000 esgotou aos 250 km.

| Categoria | 80% | 90% | 100% | 110% | 118% |
| --- | ---: | ---: | ---: | ---: | ---: |
| F3000 | 58,560 / 468.750 | 65,880 / 416.666 | 73,200 / 375.000 | 80,520 / 340.909 | 86,376 / 317.796 |
| F2000 | 73,200 / 458.333 | 82,350 / 407.407 | 91,500 / 366.666 | 100,650 / 333.333 | 107,970 / 310.734 |
| F1000 | 85,400 / 464.285 | 96,075 / 412.698 | 106,750 / 371.428 | 117,425 / 337.662 | 125,965 / 314.769 |

O limite de 1.000 km por operação e a representação do resto são experimentais. A precedência entre chegada e abandono fica para integração esportiva. Os resultados não estabelecem estratégia ideal nem efeito da massa no ritmo.

```sh
godot --headless --path . --script tests/experiments/fuel_consumption/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI correspondente.
