# VIS-LAB-003 — laboratório de visualização das sessões (experimental)

Isolado do jogo e do APK (`tests/*` está no `exclude_filter` dos dois presets de exportação). Nada aqui é produção.

## Situação das duas frentes

| Pasta / arquivos | Situação |
| --- | --- |
| `map2d/` | **Frente ativa.** Mapa bidimensional das sessões, após a correção de escopo do criador (09/12/2026): só mapa 2D durante treinos, classificação e corrida |
| `race_*.gd`, `race_car.gdshader`, `proto.gd`, `proto.tscn`, `assets/`, `source/`, `evidence/3d_interrompido/` | **3D interrompido por ordem do criador.** Preservado sem alteração (diretriz 6) e sem desenvolvimento novo. Não usar como base de visualização de corrida |

## Mapa 2D: comandos

```sh
G=/caminho/Godot_v4.7.2-stable_linux.x86_64
# testes de CPU
$G --headless --path . --script res://tests/experiments/vis_race_rendering/map2d/test_map2d.gd
# vitrine interativa (argumentos opcionais: --circuit=049|syn5|syn3 --cars=24|28|32 --category=bronze|silver|gold)
$G --path . res://tests/experiments/vis_race_rendering/map2d/map_proto.tscn
# capturas, medições e vídeo (Compatibility; em servidor, com xvfb-run e --rendering-driver opengl3)
$G --path . res://tests/experiments/vis_race_rendering/map2d/map_proto.tscn -- --capture=/tmp/cap
$G --path . res://tests/experiments/vis_race_rendering/map2d/map_proto.tscn -- --bench=/tmp/bench.csv
$G --path . --write-movie /tmp/v.avi --fixed-fps 30 res://tests/experiments/vis_race_rendering/map2d/map_proto.tscn -- --video
```

Relatório: [`docs/labs/VIS-LAB-003-RELATORIO.md`](../../../docs/labs/VIS-LAB-003-RELATORIO.md).
