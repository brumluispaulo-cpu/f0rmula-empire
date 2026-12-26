# LAB-008 — Experiência individual por circuito

Protótipo em Godot 4.7.2, baseado em `docs/lab-008-spec` no SHA `992eff516a1daa814c54ceab2196b3de950d680f`. O núcleo usa 48 circuitos sintéticos com IDs StableId e mantém um mapa esparso por piloto e pista. O ano, a equipe e a categoria variam na fixture e ficam fora da chave da experiência. [Especificação](LAB-008.md)

Cada sessão concluída concede sua base fixa multiplicada por `750 + 5 × aprendizado`, em milésimos inteiros. A classificação completa concede um único ganho. O teto é 100.000 milésimos e o ID aceito fica registrado por piloto mesmo quando o ganho efetivo é zero. A operação recusa duplicatas, sessões inelegíveis e tipos coercíveis antes de alterar o estado. Com aprendizado 0, 50 e 100, um fim de semana completo concede 6,75, 9 e 11,25 pontos, respectivamente.

T04 confrontou 480 atividades de quatro pilotos com uma referência racional cumulativa. Depois de cinco temporadas, as 45 pistas não visitadas continuaram com experiência zero para todos os pilotos. Resultados nas três pistas visitadas, em pontos:

| Piloto | Pista 01 | Pista 02 | Pista 03 |
| --- | ---: | ---: | ---: |
| Alfa | 67,50 | 68,40 | 69,30 |
| Bravo | 67,95 | 68,85 | 69,75 |
| Charlie | 90,00 | 90,90 | 91,80 |
| Delta | 100,00 | 100,00 | 100,00 |

O snapshot é defensivo e fica em memória. O histórico conserva os IDs aceitos durante toda a execução da fixture. Limites e retenção para produção, formato do ID de sessão e precisão para aprendizado decimal ficam para a integração. O resultado mede experiência acumulada, sem extrapolação para desempenho esportivo.

```sh
godot --headless --path . --script tests/experiments/track_experience/run_lab.gd
tools/run_tests.sh
```

A saída do runner registra T01–T04. O PR registra o SHA testado e o CI. [Histórico do CI](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions?query=branch%3Alab%2F008-track-experience)
