# LAB-012 — Sistema híbrido, bateria e recuperação de energia

Núcleo experimental puro em Godot 4.7.2, isolado em `tests/experiments/hybrid_energy/` e baseado em `docs/lab-012-spec` (`2b63940`). F2000 e F1000 largam com a carga instalada cheia e respeitam os tetos de capacidade e potência de entrega. O núcleo recusa operações híbridas na F3000. [Especificação](LAB-012.md)

A descarga contabiliza energia útil, retirada e perda. A recuperação contabiliza energia captável, armazenada e dissipada ou não armazenada. A consulta de carga sinaliza atenção em 20% e crítico em 5%, inclusive. A bateria vazia entrega zero energia elétrica, sem sinal de abandono.

T01–T03 verificam os cinco modos, limites, referências aritméticas, conservação, recuperação após esgotamento, rejeição de entradas, replay e partições exatas. T04 executa 20 ciclos por categoria. A fixture usa descarga a 80% e recuperação a 90% com 100 kW na F2000 (75 kW/5 kWh). Na F1000 (150 kW/10 kWh), usa 75%, 85% e 200 kW, respectivamente. Os dois casos atingem bateria vazia e cheia.

| Categoria | Retirada (J) | Útil (J) | Perda (J) | Captável (J) | Armazenada (J) | Não armazenada (J) | Carga final (J) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| F2000 | 18.810.000 | 15.048.000 | 3.762.000 | 61.000.000 | 18.810.000 | 42.190.000 | 18.000.000 |
| F1000 | 37.530.000 | 28.147.500 | 9.382.500 | 122.000.000 | 37.530.000 | 84.470.000 | 36.000.000 |

O núcleo guarda energia em µJ inteiros e expõe as frações descartadas pela divisão e a carga residual sem uma unidade útil de descarga. A quantização por operação pode mudar o resultado entre partições. O limite de recuperação de 200 kW e o limite de 60 s por chamada são proteções experimentais. Ficam para a integração o tratamento de resíduos, a simultaneidade, a fonte autorizada de eventos e o modelo térmico. Os resultados não informam ritmo nem estratégia ótima.

```sh
godot --headless --path . --script tests/experiments/hybrid_energy/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI correspondente.
