# VIS-CORR-001 — Correções experimentais de pintura e UV

Fórmula Empire Manager · FEM-CDX · 9 de dezembro de 2026

O laboratório parte da `main` em `1cff3aa`. Os seis GLB derivados e as 40 máscaras compactadas estão em [tests/experiments/vis_corr_001](../../tests/experiments/vis_corr_001/). A pasta tem `.gdignore` e está coberta pela exclusão `tests/*` dos dois presets. O diff acrescenta somente a pasta do experimento e este relatório. As branches de origem e o VIS-LAB-003 ficaram intactos. Entrega para avaliação experimental, sem integração, merge ou APK.

## Fontes consultadas

| PR | Snapshot | Escopo |
| --- | --- | --- |
| [#63](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/63) | `6eccee6` | Símbolos PROD-003 e máscaras RGBA 256² |
| [#67](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/67) | `0c3c14b` | Pinturas PROD-004, atlas e zonas originais |
| [#68](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/68) | `4fa8505` | Shader, composição e contraste em VIS-LAB-001 |
| [#69](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/69) | `b32327d` | Achados de normalização e contraste |
| [#70](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/70) | `bf21078` | PROD-005 e referência de partição exata |
| [#71](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/71) | `d7f0d55` | GLB, projeção em três faixas e decalques |
| [#73](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/73) | `8dc5eee` | Leitor GLB independente, cobertura e aferição de costuras |

`CLAUDE.md` foi consultado. A árvore da base não contém `AGENTS.md`. O pacote externo CCGS 1.3.0 estava indisponível para revisão complementar. A revisão local conferiu o diff isolado, os invariantes da geometria e a reprodução em Godot 4.7.2.

## Antes e depois

| Medida | Bronze | Silver | Gold |
| --- | ---: | ---: | ---: |
| Símbolo lateral, faixa entre os lados | 0 → 99,4–99,8% | 0 → 98,7% | 0 → 98,5–99,0% |
| Patrocinador principal no topo | 15,2 → 100% | 15,1 → 98,9% | 9,7 → 98,8% |
| Patrocinador secundário no nariz, ambos os lados | 100 → 100% | 66,3 → 98,6% | 67,2 → 98,6% |
| Patrocinador principal lateral, ambos os lados | 100 → 100% | 100 → 100% | 100 → 100% |
| Triângulos pintáveis com área UV menor que 10⁻¹⁰, por variante | 34 → 0 | 30 → 0 | 38 → 0 |
| Densidade UV lateral p10, px/m | 99 → 103 | 82 → 108 | 66 → 97 |
| Horizonte, divergência do slot dominante nas bordas entre faixas | 54,60 → 0% | 46,73 → 0% | 45,12 → 0% |

A cobertura foi medida no retângulo já ajustado à proporção física de cada textura de teste, com projeção ortográfica, z-buffer e oclusão pelas outras peças. O #73 usou a zona preliminar como base da cobertura. A busca usou janelas locais e cinco pixels de margem no raster de 640², com teste de razão física e cobertura. O símbolo ocupa uma área menor que a zona preliminar em todas as categorias. O patrocinador superior ganha área no Bronze e ocupa área menor no Silver e no Gold. Os números e o símbolo superior mantêm as posições do controle. Oclusões permanecem visíveis no número lateral e no símbolo superior em vistas oblíquas.

O gerador preserva posições, normais e ordem dos cantos por triângulo, materiais, texturas embutidas, hierarquia, dimensões e contagens. Só os triângulos pintáveis colapsados recebem uma projeção tangente local e vértices separados. As coordenadas de paleta das peças de acabamento seguem o contrato do #71. Os UV de pintura continuam projetivos, com sobreposição. O canal UV2 leva a projeção comum de pintura e fica ocupado para este protótipo.

O shader usa o atlas original longe das costuras e interpola os pesos para uma projeção superior comum junto das arestas marcadas. A segunda leitura usa mip 1 por padrão, com o mesmo nível nos dois lados da dobra. O oráculo reproduziu os pesos em nove pontos por aresta, por comprimento, nas dez pinturas, nos seis GLB. As 104/110/114 arestas entre faixas por variante tiveram 0% de divergência na amostra corrigida. O teste adicional com mip 1 e filtro bilinear encontrou delta máximo zero na precisão registrada. A igualdade mede os pesos de pintura no encontro. A orientação da superfície, a iluminação e as peças em outros materiais continuam afetando a cor vista. A largura da transição varia com o tamanho dos triângulos. Faltam ilhas de produção com margem para mipmaps e ensaio visual de toda a frota em distância de corrida.

A correção de arredondamento recai no maior peso, com desempate pela ordem dos canais. Foram alterados 2.146 de 10.485.760 texels RGB de pinturas e 14 texels RG de símbolos cobertos, com variação máxima de um byte. As somas passaram a 255 em cada texel RGB de pintura e em cada texel RG de símbolo com alfa positivo. Alfa, azul e texels transparentes dos símbolos foram preservados byte a byte. A leitura do shader continua dividindo pela soma dos pesos e usa o slot primário quando a soma é zero. Os IDs permanecem em [ids.json](../../tests/experiments/vis_corr_001/ids.json). As máscaras independentes e os arquivos MASTER permanecem nas fontes publicadas.

Para contraste, o laboratório testou dois contornos externos, preto por dentro e branco por fora, usando o número 07 e o símbolo Leão. O teste conserva os pixels de preenchimento opacos. Sobre os quatro fundos planos medidos, 45,6–54,4% do núcleo do número sem proteção ficaram abaixo de 3:1. No Leão original, o núcleo inteiro ficou abaixo de 3:1 em dois fundos. A prancha mostra a proteção nos mesmos fundos. Entre preto e branco a razão nominal é 21:1, mas o teste ainda depende de ambos os contornos se manterem distinguíveis após redução, filtragem e iluminação. A decisão sobre a espessura, a aparência e os tamanhos de pista permanece aberta.

## Evidências e reprodução

- Projeção ortográfica com contorno das zonas para [Bronze](../../tests/experiments/vis_corr_001/evidence/bronze_antes_depois.png), [Silver](../../tests/experiments/vis_corr_001/evidence/silver_antes_depois.png) e [Gold](../../tests/experiments/vis_corr_001/evidence/gold_antes_depois.png).
- Comparativos no Godot com iluminação e mipmaps para [Bronze](../../tests/experiments/vis_corr_001/evidence/bronze_godot.png), [Silver](../../tests/experiments/vis_corr_001/evidence/silver_godot.png) e [Gold](../../tests/experiments/vis_corr_001/evidence/gold_godot.png). As capturas usam o padrão Horizonte nas duas versões.
- [Contraste em quatro fundos](../../tests/experiments/vis_corr_001/evidence/contraste.png), [retângulos e área projetada](../../tests/experiments/vis_corr_001/zonas.json) e [medições por GLB e por máscara](../../tests/experiments/vis_corr_001/evidence/metricas.json).
- [Importação direta no Godot](../../tests/experiments/vis_corr_001/evidence/godot-importacao.log) de seis pares original/cópia. A captura produziu doze imagens e verificou que UV2 e cores por vértice chegam às superfícies pintáveis. O driver avisou que não permite alterar o VSync.
- [Regressão do projeto](../../tests/experiments/vis_corr_001/evidence/regressao-resumo.log) passou com 424 testes e 8.551 asserções. O teste existente exportou somente PCK para conferir catálogos nos dois presets.

A partir da raiz, com os commits indicados disponíveis, Python 3.12, NumPy, SciPy e Pillow:

```sh
lab=tests/experiments/vis_corr_001
"$lab/preparar.sh"
mkdir -p /tmp/vis-corr-capturas
"$lab/validar_godot.sh" capturas /tmp/vis-corr-capturas
python3 "$lab/montar_godot.py" /tmp/vis-corr-capturas "$lab/evidence"
"$lab/validar_godot.sh" antes
"$lab/validar_godot.sh" depois
GODOT=godot tools/run_tests.sh
```

A geração extrai os snapshots em pasta temporária e escreve somente dentro do laboratório. O validador usa um projeto temporário e requer sessão gráfica para Godot 4.7.2 Compatibility.

## Desempenho e memória

24 Gold em cena, uma malha e um material de pintura compartilhados por população, viewport 1000 × 600, três processos por modo, dez quadros de aquecimento e 35 amostras por caso. Os tempos são as medianas dos tempos reportados nas três rodadas. OpenGL por software, Mesa llvmpipe. [Dados por rodada](../../tests/experiments/vis_corr_001/evidence/godot-desempenho.json)

| Variante | Chamadas por quadro | Quadro mediano antes → cópia | p95 antes → cópia |
| --- | ---: | ---: | ---: |
| Mesclada | 72 → 72 | 23,28 → 31,88 ms | 36,96 → 57,11 ms |
| Modular | 504 → 504 | 22,88 → 26,17 ms | 45,43 → 52,82 ms |

O custo observado subiu em ambos os casos. A cópia introduz atributos de vértice e uma leitura extra da máscara junto às costuras. O motor reportou 6.503.724 → 6.510.220 bytes de buffers para ambos os modos e 10.191.980 bytes de texturas em ambos os controles. O acréscimo bruto de atributos e índices por GLB varia de 19.104 a 20.976 bytes. Os GLB no disco crescem de 19.420 a 22.220 bytes. Os indicadores de buffers e texturas são do motor. A medição física em Android de 4 GB, o custo de GPU dedicada e a memória total de processo ficam pendentes.

## Decisões do criador

| ID | Decisão pendente |
| --- | --- |
| VIS-CORR-001-D01 | Aprovar posição e tamanho do símbolo sobre a tampa de cada categoria e sua leitura com as câmeras de corrida. |
| VIS-CORR-001-D02 | Aprovar deslocamento do patrocinador superior em direção ao nariz e as posições do patrocinador secundário, com o eventual catálogo comercial. |
| VIS-CORR-001-D03 | Definir quais bordas devem continuar, quais rupturas fazem parte do desenho e qual largura de transição é aceitável. A configuração atual faz a cor do topo prevalecer no encontro. |
| VIS-CORR-001-D04 | Aprovar os contornos, sua espessura em 24–64 px e o uso de placa como alternativa de arte. Validar paletas de duas cores, numeração final e fundos em movimento. |
| VIS-CORR-001-D05 | Decidir se as faces de transição, frentes de sidepod e peças inferiores permanecem pintáveis. Definir ilhas, densidade, margens e canal de bake do modelo definitivo. |
| VIS-CORR-001-D06 | Decidir como recuperar visibilidade do número lateral e do símbolo superior nas vistas oblíquas. A aprovação da geometria, inclusive o tratamento do halo do Bronze, segue com o criador. |
