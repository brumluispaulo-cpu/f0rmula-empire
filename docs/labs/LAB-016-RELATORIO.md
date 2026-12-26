# LAB-016 — Falhas mecânicas probabilísticas por distância

Protótipo em Godot 4.7.2, isolado em `tests/experiments/mechanical_failures/`, com base em `docs/lab-016-spec` (`ffb0c19`). Valida os 15 tipos e calcula risco por confiabilidade, condição e esforço. O powertrain recebe temperatura geral. Freios recebem sobrecarga sintética. A peça zerada recusa distância positiva. [Especificação](LAB-016.md)

O núcleo acumula exposição por metro e calcula a média inteira ao fechar cada janela de 1 km. Usa um sorteio por janela e um segundo somente na ocorrência de falha. A falha parcial ou total encerra o avanço naquele checkpoint. `windows` conta janelas sem falha. O retorno informa a distância efetivamente processada e quantos sorteios confirmar. Em caso de recusa, o chamador conserva o cursor original.

T01–T03 verificam aritmética, monotonicidade, fronteiras, média ponderada, partições, severidade, rollback e replay. T04 compara os três componentes com um oráculo de janelas e aplica a mesma sequência fixa a cada trajetória.

| Perfil | Componente | Risco/1 km (ppm) | Distância processada | Sorteios | Resultado |
| --- | --- | ---: | ---: | ---: | --- |
| Baixo | Motor | 110 | 305 km | 305 | Sem falha |
| Baixo | Freios | 110 | 305 km | 305 | Sem falha |
| Baixo | Chassi | 110 | 305 km | 305 | Sem falha |
| Alto | Motor | 2.260 | 10 km | 11 | Parcial |
| Alto | Freios | 1.760 | 20 km | 21 | Total |
| Alto | Chassi | 1.260 | 305 km | 305 | Sem falha |

As probabilidades são discretas por janela e as taxas, severidades e sequências são hipóteses do laboratório. A condição em pontos-base é uma entrada discreta desta fixture. Em produção, a indisponibilidade depende do saldo exato de condição. A equivalência por partições pressupõe perfis por distância e sequência de sorteios idênticos. A simulação não estima taxas reais nem altera desempenho.

```sh
godot --headless --path . --script tests/experiments/mechanical_failures/run_lab.gd
tools/run_tests.sh
```

O PR registra o SHA testado e o CI correspondente. A verificação de catálogos exporta somente PCKs, sem APK.
