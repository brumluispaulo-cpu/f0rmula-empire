# VIS-LAB-003 — Visualização das sessões: mapa bidimensional dos circuitos

Revisão 1.0 | 10/12/2026 | Executor: Claude Code (FEM-CC) | Branch `lab/vis-003-race-rendering`, base `main` `1cff3aa` | Laboratório experimental: não é produção, não entra no APK, nada aqui vira parâmetro oficial.

## 1. Mudança de escopo

| Momento | Escopo |
| --- | --- |
| Solicitação inicial | "Visualização experimental de monopostos em pista": ambiente 3D, modelos do VIS-LAB-002, 24/28/32 carros, câmeras, iluminação, LOD, instanciamento, presets Android |
| **Correção imediata do criador** (mensagem seguinte, mesma sessão) | O Fórmula Empire **não terá representação tridimensional dos carros** em treinos livres, classificação ou corrida. Carros detalhados só em telas de entrada, administrativas, apresentação e personalização. Nas sessões, **somente mapa 2D**, com marcador circular na cor da equipe e o número do piloto, nos circuitos aprovados, com 3 ou 5 setores. Proibidos câmeras de perseguição/TV, circuitos 3D, arquibancadas e ambientes 3D de corrida. Preservar tudo o que já foi produzido |

O que foi feito com o trabalho 3D:

- **Interrompido** no ponto em que estava (estratégias de desenho, presets, câmeras e capturas funcionando; defeitos visuais conhecidos: gramado preto, carros pequenos na visão geral). Nenhum desenvolvimento 3D depois da correção.
- **Preservado sem exclusão nem alteração**: `race_*.gd`, `race_car.gdshader`, `proto.gd`/`proto.tscn`, cópias dos GLB do VIS-LAB-002 e das máscaras/símbolos (com `PROVENIENCIA.csv`), gerador do atlas de dígitos e as nove capturas em `evidence/3d_interrompido/` (com `LEIA-ME.md`). Os originais do VIS-LAB-002 (branch `lab/vis-002-car-models`) não foram tocados.
- O mapa 2D novo fica em `map2d/` e **não depende** de nenhum arquivo 3D (teste T12).

A correção está alinhada ao GDD, que já descrevia "Corrida 2D superior, … boxes e sentido, pontos coloridos/número, zoom".

## 2. Fontes consultadas

| Fonte | Uso |
| --- | --- |
| `AGENTS.md`, `CLAUDE.md` | Fluxo, isolamento, relatório, revisão complementar |
| PR nº 75, `docs/protocolo-visual-agentes` `8b9bffb`, `docs/PROTOCOLO-VISUAL.md` | Lido integralmente. Este LAB produz **capturas técnicas** de protótipo, não pranchas VIS; nenhuma imagem gerada por IA, nenhum logotipo, símbolo VIS-02/03 ou marca. Só os nomes públicos das categorias (Empire Bronze/Silver/Gold) aparecem na tela; F3000/F2000/F1000 não aparecem |
| `docs/setores-configuraveis` `f167c75`, `DECISAO-SETORES-3-5.md` | Decisão aprovada de 08/12/2026: 3 ou 5 setores por circuito, 10 com 3 e 39 com 5; 049 Empire Speedway com 3, anti-horário, quatro curvas |
| `docs/variable-track-sectors` `cb19bf1`, `SETORES-VARIAVEIS-ESPECIFICACAO.md` rev. 1.1 | Dimensões do oval (inspirado em Indianápolis, 4,02 km), arranjo sugerido dos setores do 049 (§9), pit lane por âncoras com projeção monotônica (TSV-M05), paleta com ≥ 5 cores e rótulos S1…SN (TSV-U01), 1x/2x/4x/8x (§11.1) |
| GDD (resumo do PR anterior) | Passo fixo de 0,5 s, visual sem alterar resultado, "desacelerar visual se preciso", tema escuro (#111827, #1f2937, #2563eb, #e2e8f0), "textos/símbolos além de cor", grids 32/28/24 |
| `lab/002-circuit-designer` | Consultado (âncoras de box, `circuit_map.gd`); **não reutilizado** para não acoplar dois LABs sem especificação (AGENTS §4) |
| ART-008 (Drive, `ART-008I-oval.png`, `ART-008A-lote1.png`) | Metadados conferidos; **imagens não inspecionadas** nesta sessão (ver §9, P03) |

## 3. O que foi construído (`tests/experiments/vis_race_rendering/map2d/`)

| Arquivo | Papel |
| --- | --- |
| `map_circuit.gd` | Circuito só de dados: linha central a cada 1 m, **3 ou 5 setores validados** (qualquer outra quantidade, ordem errada ou último limite fora da linha é rejeitado), pit lane por âncoras de entrada e saída, sentido, perfil de velocidade experimental |
| `map_sim.gd` | Movimentação **experimental** (não é o motor): passo de 0,5 s, PRNG próprio com semente, ultrapassagem probabilística, uma parada por carro (80 km/h na pit lane, 6 s parado, garagem por equipe) |
| `map_clock.gd` | Relógio da apresentação: tempo real → passos inteiros (acúmulo em µs inteiros), 1x/2x/4x/8x, pausa, até 8 passos por quadro, excesso descartado sem mudar o resultado; interpolação entre snapshots |
| `map_markers.gd` | Regras puras: contraste WCAG, cor do número, anel, números 1–99, **afastar** e **agrupar** marcadores sobrepostos (varredura ordenada por x) |
| `map_view.gd` | O mapa (Control): pista, setores, linha de chegada, sentido, box, marcadores, destaque da equipe do jogador, zoom e deslocamento, legenda; duas camadas de desenho |
| `map_proto.gd` / `.tscn` | Vitrine interativa e roteiros de captura, medição e vídeo |
| `test_map2d.gd` | 12 testes de CPU, 244 asserções |

### 3.1 Circuitos

- **049 Empire Speedway** (catálogo aprovado; 3 setores): reconstruído da **descrição textual** da TSV rev. 1.1 (retas de 1.006 m, retas curtas de 201 m, quatro curvas de 402 m, raio 256 m, total 4.022 m), anti-horário no mapa. Setores conforme o arranjo sugerido na TSV §9: S1 linha → saída da curva 2 (1.508 m), S2 → saída da curva 4 (3.519 m), S3 → linha. Pit lane por dentro da reta principal, atravessando a linha.
- **Circuito sintético** (geometria original do VIS-LAB-003, **fora do catálogo**, 3,48 km) em duas configurações sobre a mesma pista: 5 setores de extensões desiguais e 3 setores (fusão S1+S2 e S4+S5).
- **Nenhum dos 48 circuitos de pista tem geometria aprovada**: a decisão registra "artes e geometria definitivas … pendentes", e a TSV lista a "geometria definitiva dos 49 circuitos" como pendência. Por isso o mapa não reproduz nenhum deles (P01).

### 3.2 Mapa

- **Setores**: cor E forma. Faixa colorida no centro da pista, traço perpendicular em cada limite e rótulo `S1…SN` gerado pela quantidade; legenda "N setores". Paleta de 5 cores, as N primeiras usadas (TSV-U01).
- **Pit lane**: pista estreita tracejada em cinza-claro, rótulo `BOX`, rampas de 70 m; o carro no box aparece na pit lane e a legenda mostra `BOX` ao lado do número.
- **Sentido**: setas a cada 1/6 da volta. **Linha de chegada**: quadriculada.
- **Marcadores**: círculo na cor da equipe com o número; anel escuro, ou claro quando o preenchimento tem menos de 3:1 contra o fundo; número branco ou preto, o de maior contraste. Líder com anel dourado. Ordem de desenho do último para o líder.
- **Equipe do jogador**: marcador 25 % maior, anel branco e halo azul (#2563eb), sempre por cima, nunca escondido no agrupamento, indicador na borda quando fora da tela, e na legenda "Sua equipe: P4 #73 BOX  P19 #97" (texto, não só cor).
- **Sobreposição**, três modos alternáveis: *sem tratamento* (referência); *afastar* (padrão: relaxação determinística, quem está atrás cede mais, deslocamento limitado a 2,6 raios, linha fina até a posição real, suavização só do afastamento); *agrupar* (grupo de marcadores próximos mostra o mais bem colocado e um selo `+N`; equipe do jogador sempre visível).
- **Zoom e deslocamento**: roda e botões (+/−), arrasto, pinça e gesto de pan; zoom de 1x a 10x ancorado no cursor ou no dedo; centro limitado ao circuito; "Ajustar" volta ao mapa inteiro; "Minha equipe" segue o carro mais bem colocado do jogador (aproxima para 2,5x uma vez, depois o zoom fica livre). O marcador cresce pouco com o zoom (+22 % por dobra).
- **Toque**: o mouse emulado pelo Godot a partir do toque é ignorado, para o arrasto não contar duas vezes; com dois dedos, só a pinça age.
- **Velocidades**: botões 1x/2x/4x/8x e pausa (passos de 0,5 s por segundo real: 2/4/8/16).

## 4. Independência entre visualização e simulação

- A simulação só recebe "dê N passos"; nunca o delta do quadro. O relógio acumula tempo em **microssegundos inteiros**: a primeira versão em ponto flutuante dava 119 passos em 60 s a 1x/60 quadros/s, em vez de 120 (encontrado pelo T06 e corrigido).
- A vista só lê snapshots (cópias). O teste T05 compara o hash SHA-256 do estado completo (posições, velocidades, box, PRNG e passo) após 400+ passos em 8 combinações: 1x a 30/60/144 quadros/s, 2x, 4x, 8x, quadros irregulares e 8x a 1 quadro/s (que descarta tempo). Sempre igual à simulação pura no mesmo passo, com a vista calculando o layout a cada quadro.
- T06: 60 s reais dão exatamente 120/240/480/960 passos em 1x/2x/4x/8x, sem descarte; a 8x com 10 e com 2 quadros/s também (16 passos/s cabem no limite de 8 por quadro).

## 5. Medições

Ambiente: contêiner Linux, Godot 4.7.2 **binário de editor**, Compatibility sobre **Mesa llvmpipe** (rasterização por software) em Xvfb. Os tempos de CPU do GDScript são indicativos; os de quadro **não representam GPU Android** (P10). Arquivo completo: `evidence/map2d/benchmark.csv` (240 quadros a 60 quadros/s por caso, após 60 passos de aquecimento).

| Caso (pior entre circuitos) | Simulação por quadro | Layout p95 | Gravação do desenho p50 | Draw calls (máx.) |
| --- | ---: | ---: | ---: | ---: |
| 24 carros, 1x–8x, afastar | 10–36 µs | ≤ 343 µs | ≤ 538 µs | 195 |
| 28 carros, 1x–8x, afastar | 11–41 µs | ≤ 406 µs | ≤ 584 µs | 213 |
| 32 carros, 1x–8x, afastar | 12–43 µs | ≤ 499 µs | ≤ 701 µs | 229 |
| 32 carros, 8x, sem tratamento | 47 µs | 140 µs | 594 µs | 165 |
| 32 carros, 8x, agrupar | 50 µs | 318 µs | 406 µs | 147 |
| 32 carros, 8x, afastar, sem lote de texto | 40 µs | 486 µs | 599 µs | 257 |
| 32 carros, 8x, afastar, câmera seguindo | 39 µs | 314 µs | 1.330 µs | 201 |

- **Memória**: memória estática do processo 31,6 MiB antes dos casos e 33,4 MiB depois dos 28 casos (inclui o motor e o projeto). O mapa não carrega textura nem malha; cada circuito guarda ~4.000 pontos.
- **Otimizações aplicadas e medidas**: limites do circuito calculados uma vez (o layout caiu de ~2 ms para ~0,2 ms); pares candidatos por varredura ordenada em vez de todos os pares; pista numa camada própria, redesenhada só quando a câmera muda (gravação do desenho de ~1,2 ms para ~0,5–0,7 ms com câmera fixa; com câmera seguindo, a pista é redesenhada a cada quadro); formas e números em lotes por camada (257 → 227 draw calls); pit lane tracejada em um único `draw_multiline`.
- **Sobreposição** (T09, mapa inteiro 1280×720, 60 amostras por grid): pares sobrepostos em média *sem tratamento / afastar / agrupar* = 31,9 / 0,23 / 0,53 (32 carros), 28,8 / 0,20 / 0,92 (28), 23,5 / 1,12 / 0,47 (24).
- **Vídeo**: gravação com `--write-movie` a 30 quadros/s fixos (46 s, 1280×720); o 049 a 8x roda junto no mesmo roteiro.

## 6. Legibilidade e contraste

- **Número × preenchimento**: com número branco ou preto puro, o pior caso numa varredura de 4.096 cores é 4,58:1, acima de 4,5:1 (WCAG AA para texto normal; o número é em negrito). O preto puro é necessário: com #0b0f17 o pior caso caía para 4,38:1 (conferido também por script Python independente).
- **Marcador × fundo**: ≥ 3:1 para qualquer cor (WCAG 1.4.11), pelo anel claro automático em cores escuras (#111111, #1e3a8a, #000000, #111827…).
- **Setores × fundo**: 6,6:1 a 11,8:1; distintos entre si e da pit lane; halo da equipe do jogador 3,43:1.
- **Tamanho**: na base do projeto (1280×720, `canvas_items`, expand), um celular 2400×1080 de ~400 ppi dá 1 px lógico ≈ 0,6 dp. O marcador de mesa (raio 10,5–11,5 px, número 12–13 px) fica em ~7–8 dp, pequeno para celular. Com a escala Android medida (1,5x: número 18 px ≈ 11 dp, diâmetro ≈ 19 dp), 32 carros ainda cabem no mapa inteiro sem sobreposição no instante capturado (captura 09). O tamanho definitivo é decisão de design (P04).

## 7. Testes, mutações e regressão

| Teste | Verifica |
| --- | --- |
| T01 | 049: 4.022 m, 3 setores, anti-horário, 4 curvas, raio 256 m, limites S1/S2 |
| T02 | 3 e 5 setores; rejeição de 1, 2, 4, 6, ordem errada e último limite fora da linha; C3 = fusão do C5; troca de setor na volta seguinte |
| T03 | Pit lane: atravessa a linha, encosta na pista nas âncoras, afastamento, projeção monotônica, por dentro do oval |
| T04 | Mesma semente = mesmo hash; snapshot é cópia; leitura não altera o estado |
| T05 | Independência de FPS, velocidade, quadros lentos e vista (§4) |
| T06 | 1x/2x/4x/8x exatos, aparelho lento, pausa |
| T07 | Distância nunca diminui, nenhum setor pulado inclusive pelo box (3 e 5 setores, oval), 80 km/h no box, uma parada e 6 s parado por carro, garagens por equipe |
| T08 | WCAG: valores publicados, varredura de 4.096 cores, cores de teste e extremas, setores |
| T09 | Afastar e agrupar em grupo sintético e em corrida real (24/28/32); deslocamento limitado; determinismo; equipe do jogador nunca escondida; varredura = força bruta |
| T10 | Ida e volta tela/mundo; zoom ancorado e limitado; deslocamento limitado; ajustar; seguir equipe; marcador preso ao carro; arrasto por toque contado uma vez; pinça |
| T11 | Números únicos 1–99; 2 carros por equipe |
| T12 | `map2d/` não usa os arquivos 3D nem a produção; `project.godot` e `export_presets.cfg` não citam o laboratório |

- Resultado: **12 testes, 244 asserções, 0 falhas** (`evidence/map2d/testes.log`).
- **Mutações dirigidas** (`evidence/map2d/mutacoes.log`): 8 de 8 detectadas. A M2 (no máximo 1 passo por quadro) sobreviveu na primeira rodada, porque nenhum teste exercia 8x em aparelho lento; o teste foi acrescentado ao T06 e passou a detectá-la.
- **Regressão oficial** `GODOT=…/Godot_v4.7.2-stable_linux.x86_64 tools/run_tests.sh`: SUCESSO nas 5 etapas (importação, smoke, 424 testes com 8.551 asserções, catálogos, PCK), executada depois das últimas alterações de código (`evidence/map2d/regressao.log`).
- **Isolamento do APK**: `tests/*` está no `exclude_filter` dos dois presets; o laboratório não altera `project.godot`, `export_presets.cfg`, runtime, CI, GDD nem outros LABs.

## 8. Limitações

- Movimentação sintética, sem relação com o motor oficial: troca de posições e paradas são só para alimentar o mapa.
- Medições em llvmpipe e binário de editor; nenhum aparelho Android usado; gestos de pinça não verificados em toque real.
- O 049 vem da descrição textual, não da arte; o circuito de 5 setores é sintético.
- Pacote CCGS (REF-001) indisponível nesta sessão: o zip não estava no ambiente; nenhum arquivo do pacote foi lido ou executado.

## 9. Pendências para decisão do criador (não implementadas)

| ID | Pendência |
| --- | --- |
| VIS-LAB-003-P01 | Geometria aprovada dos circuitos: nenhum dos 49 tem traçado vetorial aprovado. O mapa precisa da geometria das artes ART-008 (etapa S3 da TSV) para mostrar os circuitos reais |
| VIS-LAB-003-P02 | Limites de setor (`endMm`) por circuito não existem no catálogo; o 049 usa o arranjo sugerido na TSV §9 e o sintético usa frações experimentais |
| VIS-LAB-003-P03 | As artes ART-008 não foram inspecionadas visualmente nesta sessão: o conector do Drive devolve o arquivo inteiro em base64 (2,6–2,9 MB por prancha). O protocolo visual exige essa inspeção antes de vetorizar os circuitos |
| VIS-LAB-003-P04 | Tamanho do marcador e do número no celular (§6): 1,0x ≈ 7–8 dp; 1,5x ≈ 11 dp. Definir tamanho e zoom inicial nos tokens de design; teste físico |
| VIS-LAB-003-P05 | Botões de 48 px lógicos ≈ 29 dp no celular de referência, abaixo de 48 dp. Afeta toda a UI com a base 1280×720, não só o mapa |
| VIS-LAB-003-P06 | Largada e pelotões compactos: no mapa inteiro, "afastar" não separa 32 carros em ~200 m (vídeo, primeiros segundos); "agrupar" resolve com selos. Avaliar troca automática por densidade ou zoom |
| VIS-LAB-003-P07 | Daltonismo: cores dos setores e das equipes não testadas com simulação de CVD (os rótulos S1…SN e os números mitigam) |
| VIS-LAB-003-P08 | Equipes com cores iguais ou muito parecidas (cores escolhidas pelo jogador): o mapa não as diferencia além do número |
| VIS-LAB-003-P09 | Gestos no Android (`InputEventMagnifyGesture`, pan de dois dedos) a verificar em aparelho |
| VIS-LAB-003-P10 | Perfil de desempenho em aparelho Android real (meta: 30 quadros/s, ≤ 600 MB) |
| VIS-LAB-003-P11 | Contrato de dados com o motor oficial: o mapa usa `s` (distância total), `lane` (pista/box) e `order` por passo; é hipótese até a integração do motor (TSV S4, S8) |
| VIS-LAB-003-P12 | Pit lane por circuito: lado, extensão e posição das garagens dependem da geometria aprovada; aqui são fixos e por equipe |
| VIS-LAB-003-P13 | Destino dos arquivos 3D interrompidos (manter no laboratório, arquivar ou remover em PR próprio). Não foram excluídos, por ordem do criador. O uso dos modelos do VIS-LAB-002 em telas administrativas e de personalização é outra tarefa, não iniciada |
| VIS-LAB-003-P14 | Divergência documental conhecida: trechos do GDD e do registro de decisões ainda dizem "5 setores" para o mapa 2D, contra a decisão de 08/12/2026 (3 ou 5). Já mapeada na TSV §1 (DS-08); este LAB segue a decisão e não edita o GDD |

## 10. Revisão complementar (CLAUDE.md)

- **Recursos**: zip do CCGS 1.3.0 **indisponível** nesta sessão; nenhum arquivo do pacote lido, instalado ou executado. Revisão feita nos eixos `code-review`, `godot-gdscript-specialist` e `engine-reference/godot`, com verificação no binário 4.7.2.
- **Problemas encontrados e corrigidos (com evidência)**:
  1. Relógio em ponto flutuante perdia um passo a cada 60 s (T06) → acúmulo em µs inteiros.
  2. `bounds()` recalculado por carro e por quadro (layout de ~2 ms) → cache; layout ~0,2 ms (`capturas.log`).
  3. Toque contado duas vezes (evento de toque e mouse emulado) e arrasto com dois dedos → filtro `DEVICE_ID_EMULATION` e contagem de toques (T10, mutação M8).
  4. Seguir a equipe travava o zoom em ≥ 2,5x a cada quadro → aproxima só ao ligar.
  5. Suavização sobre a posição na tela fazia o marcador "deslizar" depois de zoom ou deslocamento → suavização do afastamento (T10).
  6. `add_child` no `_ready` sobre a raiz falhava ("parent busy") e o vídeo saía cinza → vista filha do nó do protótipo.
  7. Lambda capturando `PackedInt32Array` (cópia) no agrupamento → função auxiliar; laço `for` sobre arrays empacotados num Array (cópias) → `resize` direto.
  8. Cor escura do número #0b0f17 dava pior caso 4,38:1 → preto puro, 4,58:1 (T08).
  9. Cores dos setores S2×S5 e S4×box próximas demais → paleta revista (T08).
- **Engine 4.7.2 verificada**: inferência de tipo falha em retorno `RefCounted` de fábrica estática sem `class_name` (tipagem explícita nos testes); `--write-movie` com `--fixed-fps` determinístico; aviso de âncoras ao definir `size` com âncoras opostas diferentes (removido).
- **Não aplicadas** (fora do escopo): P04–P14.

## 11. Evidências

`tests/experiments/vis_race_rendering/evidence/map2d/`:

| Arquivo | Conteúdo |
| --- | --- |
| `01_049_gold24.png` | 049 Empire Speedway, 3 setores, Empire Gold, 24 carros, volta 7 |
| `02_syn5_silver28.png`, `03_syn5_bronze32.png` | Sintético de 5 setores com 28 e 32 carros |
| `04_syn3_bronze32.png` | Mesma pista com 3 setores |
| `05a/05b/05c_largada_*.png` | Largada de 32 carros: sem tratamento, afastar, agrupar |
| `06_zoom_equipe_jogador.png` | Zoom 4x seguindo a equipe do jogador, carro no box |
| `07_pit_lane_syn5.png`, `08_pit_lane_049.png` | Pit lane em uso |
| `09_android_bronze32_zoom1/2.png` | 1600×720 (20:9) com marcadores 1,5x |
| `10_contraste.png` | Prancha de contraste: 28 cores de teste e extremas, dois tamanhos, razões WCAG, setores |
| `11_video_quadros.png` | Seis quadros do vídeo |
| `mapa2d_roteiro.mp4` | 46 s, 1280×720, 30 quadros/s: 1x → 2x → 4x → 8x, seguir equipe, agrupar, 049 a 8x |
| `benchmark.csv`, `capturas.log`, `testes.log`, `mutacoes.log`, `regressao.log` | Medições e registros |

`evidence/3d_interrompido/`: as nove capturas do protótipo 3D, só como registro (ver `LEIA-ME.md`).

## 12. Entrega e instruções para a próxima IA

- Branch `lab/vis-003-race-rendering` (base `main` `1cff3aa`); SHA final e resultado do CI registrados no comentário de entrega do PR.
- **Sem merge, sem APK, nenhuma outra tarefa iniciada.** Motor de corrida, laboratórios anteriores e branches do Codex não foram alterados.
- **Para o auditor**: conferir a mudança de escopo (§1), a preservação dos arquivos 3D sem alteração (só arquivos novos nesta branch), a validação 3/5 (T02), a independência (T05/T06), o contraste (T08) e as pendências P01–P14.
- **Próximos passos sugeridos (não executados)**: decidir P01–P03 (geometria e setores dos circuitos a partir das artes), P04–P06 (tamanho, densidade, UI no celular) e P13 (destino do 3D); depois, teste em aparelho (P09, P10).
