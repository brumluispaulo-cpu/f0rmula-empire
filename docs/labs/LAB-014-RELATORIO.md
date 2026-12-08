# LAB-014 — Meteorologia, água na pista e secagem dinâmica

Protótipo isolado em Godot 4.7.2, na branch derivada de `docs/lab-014-spec` (`fa18a87`). A água global é medida em milionésimos de ponto percentual, e a temperatura em milésimos de °C. A transição usa segundos simulados inteiros e uma taxa líquida de chuva e secagem por bloco. O alvo do bloco é a referência térmica da secagem. A temperatura efetiva aproxima-se dele gradualmente. [Especificação](LAB-014.md)

T01–T03 verificam partições exatas, saturação, referências de composto nos limiares de 20% e 65%, interpolação de adequação, validação, replay e previsão. A previsão consulta o clima da agenda exatamente 15, 30 ou 60 minutos adiante. Fim de bloco é exclusivo, e horizonte ausente é erro. O clima previsto independe da passagem dos carros.

**T04.** O cenário de 90 min parte de asfalto a 26 °C e água zero. Usa blocos de 30 min, com chuva de intensidade 0/55/0 e alvos 35/20/45 °C. As duas trajetórias usam índices de passagem de 15 e 75. A adequação está em pontos-base, na ordem seco/intermediário/chuva intensa.

| Minuto | Asfalto (°C) | Água, passagem 15 | Adequação, passagem 15 | Água, passagem 75 | Adequação, passagem 75 |
| ---: | ---: | ---: | --- | ---: | --- |
| 30 | 35 | 0% | 10.000 / 2.000 / 1.000 | 0% | 10.000 / 2.000 / 1.000 |
| 60 | 20 | 92,70% | 1.208 / 4.042 / 9.582 | 81,90% | 1.517 / 5.585 / 8.965 |
| 90 | 38 | 84,15% | 1.452 / 5.264 / 9.094 | 62,55% | 2.213 / 8.213 / 7.786 |

As taxas, alvos e curvas de adequação são hipóteses da fixture. Os indicadores não bloqueiam compostos, escolhem estratégia ou determinam ritmo. A previsão cobre só o clima, e água futura exige hipóteses de tráfego. Para ticks de 0,5 s, uma integração deve preservar os resíduos fracionários de água e temperatura, com limites definidos nas viradas de bloco.

```sh
godot --headless --path . --script tests/experiments/weather_track/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI correspondente. A regressão usa PCKs para verificar catálogos, sem gerar APK.
