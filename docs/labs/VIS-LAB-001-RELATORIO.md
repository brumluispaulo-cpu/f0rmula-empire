# VIS-LAB-001 — Laboratório experimental de personalização gráfica

Revisão 1.0 | 09/12/2026 | Executor: FEM-CC (Claude Code) | Status: **experimental, fora da produção, merge proibido**.

Branch exclusiva `lab/vis-001-customizacao`, criada a partir da `main` (`1cff3aa`). Godot 4.7.2-stable, renderizador Compatibility (`gl_compatibility`).

## 1. Resumo

| Objetivo do comando | Resultado | Evidência |
| --- | --- | --- |
| Símbolos com 1 ou 2 cores | Shader de recoloração das máscaras PROD-003 (R = primária, G = secundária, A = cobertura). Na GPU, igual à referência de CPU: alfa ≤ 1/255, cor ≤ 1,91/255 (média ≤ 0,04/255), 6 símbolos | §5.2, `01_simbolos_contraste.png` |
| Máscaras de pintura com 3 cores | Mesma fórmula nas 3 fixtures e em 3 máscaras reais da PROD-004 (1024²): cor ≤ 1/255 em todos os texels | §5.2, `02_pinturas_2d.png`, `07_prod004_atlas.png` |
| Troca de cores em tempo real | Só uniforms: a nova cor aparece no **quadro seguinte** (5 de 5 trocas). Interface interativa com botões | §5.2, `04_tempo_real.png`, `05`/`06_interface*.png` |
| Preservação da transparência | Alfa recolorido idêntico ao da máscara, byte a byte (CPU, 24 combinações); na GPU, ≤ 1/255. Decalques nunca ampliam a silhueta | §5.1, §5.2 |
| Contraste sobre fundos diferentes | WCAG 2.x 1.4.11 (3:1). Em 36 combinações símbolo × fundo × paleta: 12 ok, 20 com uma camada fraca, 4 invisíveis | §7 |
| Aplicação experimental de símbolos e números | Decalques no shader (símbolo + número em sete segmentos), no ícone 2D, nas zonas da PROD-004 e em 3D | `02`, `03`, `07` |
| Acabamentos fosco, brilhante e metálico | PBR do Compatibility (METALLIC/ROUGHNESS/SPECULAR): distinguíveis e medidos | §5.2, `03_acabamentos_3d.png` |
| Compatibilidade com o Compatibility | Todos os shaders compilam e rodam em `gl_compatibility` (OpenGL 3.3 core em Mesa llvmpipe); 0 erro do motor | `gpu_check.log` |
| Memória e desempenho | Medidos em 3 execuções (desktop, rasterizador de software). Android **não avaliado** | §6 |

Nada foi integrado ao jogo. O protótipo vive em `tests/experiments/vis_customization/`, que os dois presets excluem (`exclude_filter`). Um PCK exportado nesta sessão (§9) confirma isso. Não foi gerado APK.

## 2. Verificação prévia e restrições

- **Tarefa não duplicada:** não havia branch, PR nem documento VIS-LAB-001. Também não havia laboratório de personalização. A `VIS-001` existe só como proposta no `PROD-002D-HANDOFF-IMPLEMENTACAO.md` (branch `art/010-padronizacao-ativos`) e não foi tocada.
- **Não alterados:** DEV-009 (PR nº 43), DEV-010 (PRs nº 45, 48, 49, 53, 55, 64, 66), VIS-001, PROD-003 (PR nº 63) e os laboratórios do motor de corrida (LAB-015 a LAB-018).
- **Fontes lidas:** `AGENTS.md` (proposta, PRs nº 44 e 46), `CLAUDE.md`, ART-003, ART-004B, ART-005A, ART-005B, ART-010 e PR nº 63 (PROD-003). O PR nº 67 (PROD-004) foi publicado durante este laboratório, às 10h17, e também foi lido (§3.2).
- **Código de produção:** nenhum arquivo fora de `tests/experiments/vis_customization/` e `docs/` foi criado ou alterado. O teste t11 confere que nenhum diretório de produção referencia o laboratório.

## 3. Fontes e ativos

### 3.1 PROD-003 — símbolos das equipes (rascunho)

- **Origem:** branch `art/prod-003-simbolos-equipes`, commit `6eccee6`, PR nº 63, status `rascunho`.
- **Subconjunto:** 6 dos 30 símbolos, 2 de uma cor (01 lion, 05 bull) e 4 de duas cores (02 eagle, 07 checkered flag, 14 twin peaks, 24 dragon). Para cada um, o PNG colorido e a máscara de 256 px.
- **Cópia:** sem alteração para `prod003/`. O SHA-256 foi conferido contra o `manifest.json` e registrado em `prod003/PROVENIENCIA.csv` (teste t01).
- **Rodada R1:** as propostas R1 (commit `5172e57`) ficam em pasta própria e não mudam os 12 arquivos usados.

### 3.2 PROD-004 — padrões de pintura (rascunho)

- **Origem:** branch `art/prod-004-pinturas`, commit `0c3c14b`, PR nº 67, status `rascunho`.
- **Por que foi usada:** o PR foi aberto durante este laboratório. Suas máscaras seguem a mesma convenção do shader de três cores (R/G/B = primária/secundária/terciária, soma 255). Por isso foram usadas como ativo real, como pede o comando ("utilize os ativos do GitHub").
- **Subconjunto:** 3 dos 10 padrões (01 classic, 05 diagonal, 07 tricolor), em `mask_rgb` de 1024², copiados sem alteração para `prod004/`. SHA-256 conferido contra o manifesto (teste t12).
- **Atlas:** 2D preliminar, sem UV. A própria PROD-004 declara que a compatibilidade 3D não foi validada, e este laboratório também não a declara.

### 3.3 Fixtures experimentais (`fixtures.gd`)

Não existem malhas, UV, máscaras de capacete, de uniforme nem de número aprovadas: ART-004B, ART-005A, ART-005B e ART-010 as listam como pendentes. No Drive, as pastas "04 - Carros e pinturas" e "05 - Capacetes e uniformes" tinham só painéis conceituais quando foram consultadas.

Por isso, o laboratório gera fixtures procedurais, marcadas como **FIXTURES EXPERIMENTAIS** no código, nas imagens e neste relatório:

| Fixture | O que é | Por quê |
| --- | --- | --- |
| `fixture_classico`, `fixture_diagonal`, `fixture_tricolor` | Ícone de carro visto de cima, 128 × 256, com silhueta (alfa) e peças de carbono não pintáveis | A PROD-004 não tem silhueta nem alfa; o ícone exercita transparência e decalques |
| Máscara do corpo 3D, 512 × 256 | Mesmas regiões, sem silhueta | Textura UV para as provas de forma 3D |
| Número em sete segmentos | Máscara de alfa gerada por código, 96 × 64 | Não há fonte de numeração aprovada |
| Esfera e cápsula | Malhas primitivas do Godot | Provas de forma para os acabamentos; **não são o carro** |

As paletas (`teste_vermelho`, `teste_amarelo`, `teste_verde`, `teste_azul`) são de **teste** e não representam cores oficiais de equipes.

## 4. O protótipo

| Arquivo | Papel |
| --- | --- |
| `vis_recolor.gd` | Referência de CPU, sem nó e sem IO: fórmulas de texel, composição *over*, contraste WCAG, cobertura e pré-assar. É o oráculo dos shaders |
| `symbol_recolor.gdshader` | `canvas_item`: símbolo com 1 ou 2 cores |
| `livery_2d.gdshader` | `canvas_item`: pintura de 3 cores, carbono, símbolo e número como decalques. O alfa vem só da máscara de pintura |
| `livery_3d.gdshader` | `spatial`: a mesma pintura, com `METALLIC`, `ROUGHNESS` e `SPECULAR` por acabamento |
| `fixtures.gd`, `lab_assets.gd` | Fixtures procedurais; lista de ativos reais, paletas de teste, fundos e zonas da PROD-004 |
| `test_vis_lab.gd`, `run_lab.gd` | 12 testes de CPU (headless), com o `SuiteRunner` e o `ErrorCapture` do projeto |
| `proto.gd`, `proto.tscn` | Protótipo: interface interativa, `--gpu-check`, `--capture=<dir>` e `--bench=<dir>` |
| `prod003/`, `prod004/`, `evidence/` | Ativos copiados e evidências, todos com `.gdignore`: não são importados nem entram no PCK |

**Convenções:**

- **Máscara de símbolo:** cor = (R·primária + G·secundária) / (R + G), alfa = A.
- **Máscara de pintura:** cor = (R·c1 + G·c2 + B·c3) / (R + G + B). Com cobertura e peso total zero, o texel é peça de carbono.
- **Normalização pela soma:** torna o resultado imune aos texels com soma 254 ou 256 (§11, P01).
- **Espaço de cor:** em 2D, a mistura é feita em sRGB, como na interface. Em 3D, as cores `source_color` passam a linear e a máscara é lida como dado.

**Execução:**

```sh
# testes de CPU (headless)
$GODOT --headless --path . --script res://tests/experiments/vis_customization/run_lab.gd
# GPU, capturas e medições (precisam de janela; aqui, Xvfb)
xvfb-run -a -s "-screen 0 1920x1080x24" $GODOT --path . --rendering-driver opengl3 --resolution 1600x900 \
  res://tests/experiments/vis_customization/proto.tscn -- --gpu-check      # ou --capture=<dir>, --bench=<dir>
# interface interativa: o mesmo comando, sem argumentos depois de "--"
```

## 5. Testes

### 5.1 Testes de CPU (`run_lab.gd`): 12 testes, 160 asserções, 0 falhas

| Teste | O que confere | Oráculo independente |
| --- | --- | --- |
| t01 | SHA-256 dos 12 arquivos PROD-003; 256 px; R+G = 255 (±1) e B = 0 com cobertura; camada secundária só nos de 2 cores | `manifest.json` da PROD-003 |
| t02 | Recolorir a máscara com as cores de origem reproduz o PNG colorido da PROD-003: alfa idêntico, cor ≤ 3/255 | PNG gerado pelo pipeline da PROD-003 |
| t03 | Valores de texel calculados à mão (só primária, só secundária, borda, 1 cor, sem cobertura) | Cálculo manual |
| t04 | Alfa recolorido = alfa da máscara, byte a byte, em 6 símbolos × 4 paletas | A própria máscara |
| t05 | Fixtures: soma 255, carbono, silhueta, regiões, cálculo manual | Cálculo manual |
| t06 | Determinismo das fixtures (mesmos bytes) | — |
| t07 | Segmentos dos dígitos (1, 88, limite 0–99) | Tabela de segmentos |
| t08 | Razões de contraste e vereditos | Valores calculados em Python |
| t09 | Composição *over* com alfa reto | Cálculo manual |
| t10 | Parâmetros dos acabamentos | — |
| t11 | Isolamento: nenhuma referência em `core`, `ui`, `simulation`, `modules`, `persistence`, `data` e `localization`; `.gdignore` e nenhum `.import` em `prod003`, `prod004` e `evidence`; os dois presets excluem `tests/*` | `export_presets.cfg` |
| t12 | SHA-256 das 3 máscaras PROD-004; 1024 px; R+G+B = 255 (±1), opacas; as três cores presentes; zonas convertidas para o UV da textura | `manifest.json` da PROD-004 |

### 5.2 Verificação na GPU (`--gpu-check`): 23 verificações, 0 falhas

**Método:**

- Cada shader é desenhado numa `SubViewport` com filtro nearest, primeiro sobre fundo preto (B) e depois sobre fundo branco (W).
- Daí se obtém alfa = 1 − (W − B) e cor = B / alfa.
- O resultado é comparado com a referência de CPU, com tolerância de 3/255 no alfa e 4/255 na cor (duas leituras de 8 bits).
- A cor só é comparada onde o alfa de referência é ≥ 0,5.

| Verificação | Resultado (máximos em /255) |
| --- | --- |
| Símbolos PROD-003, 6 × paleta | Alfa 1,00; cor 1,17 a 1,91; média ≤ 0,037 |
| Pintura 2D, 3 fixtures × 4 paletas, sem decalques | Alfa 1,00; cor 1,00 a 1,62 |
| A mesma, com símbolo e número | Alfa 1,00: a silhueta não muda. Cor informativa: média ≤ 0,64. Acima de 4/255 em 0 a 1,5% dos texels, só nas bordas dos decalques: o shader filtra linear e a referência de CPU amostra o vizinho mais próximo |
| PROD-004, 3 máscaras 1024² | Alfa 0; cor 1,00; média ≤ 0,006 |
| Tempo real | Nova cor no quadro seguinte em 5 de 5 trocas de uniform |
| Acabamentos (esfera, pintura cinza 0,5 uniforme) | Luminância de pico (p99,5) / média: fosco 0,588 / 0,448; brilhante 0,764 / 0,464; metálico 1,000 / 0,281. O brilhante tem reflexo mais forte que o fosco, e o metálico escurece o difuso e reflete o céu |
| Renderizador | `gl_compatibility`; 0 erro do motor (`ErrorCapture`) |

## 6. Medições

**Ambiente:**

- Xeon 2,1 GHz, Mesa llvmpipe (rasterizador de **software**), janela de 1280 × 720 (base do projeto, com stretch), V-Sync desligado.
- 30 quadros de aquecimento e 300 medidos, 3 execuções.
- Tabela com a **mediana** das médias por quadro; `bench_r1..3.csv` e `bench_mediana.csv`.

**Os números servem para comparar alternativas entre si, não para prever o Android**, que não foi avaliado (P05).

| Cenário (32 objetos) | Quadro, mediana (faixa) ms | p95 ms | 1º quadro ms | Textura MiB* |
| --- | --- | --- | --- | --- |
| Vazio (referência) | 4,17 (4,11–4,24) | 5,29 | 10,1 | 48,83 |
| 2D, shader, estático | 10,41 (8,49–11,25) | 12,19 | 16,1 | 48,83 (+0) |
| 2D, shader, uniforms a cada quadro | 10,44 (9,72–11,33) | 12,34 | 10,8 | 48,83 (+0) |
| 2D, texturas pré-assadas, sem shader | 10,23 (9,15–11,20) | 12,60 | 23,2 | 54,16 (+5,33) |
| 3D, shader, estático | 70,33 (63,51–71,40) | 85,20 | 202,5 | 49,66 (+0,83) |
| 3D, shader, uniforms a cada quadro | 64,59 (58,23–65,27) | 75,97 | 57,2 | 49,66 |
| 3D, `StandardMaterial3D` com albedo pré-assado | 68,57 (62,48–71,93) | 82,49 | 102,9 | 70,99 (+21,33) |

\* `RENDER_TEXTURE_MEM_USED` no fim do cenário. A base inclui as máscaras do laboratório, carregadas na partida: símbolos, fixtures, números e as 3 máscaras PROD-004 de 1024², com e sem mipmaps. Desenho: 26 chamadas em 2D (32 ícones) e 32 em 3D. Montar 32 ícones ou cápsulas com shader: cerca de 2–3 ms. Pré-assar e montar 32 ícones: 750–1.070 ms.

**Leitura:**

- **2D:** atualizar os uniforms de 32 ícones a cada quadro não tem custo mensurável em relação ao shader estático. Texturas pré-assadas também não mostram diferença: as faixas das três situações se sobrepõem. Numa série preliminar, antes da versão final do código, o pré-assado ficou cerca de 1,4 ms mais rápido. Essa diferença não se repetiu, e não se tira conclusão dela.
- **3D:** com 32 cápsulas, a diferença entre shader, uniforms por quadro e `StandardMaterial3D` pré-assado fica dentro da variação entre execuções (63,5–71,4 ms para o shader estático; 58,2–65,3 ms com uniforms a cada quadro; 62,5–71,9 ms pré-assado). Uniforms a cada quadro não custam mais que o shader estático.
- **Memória:** pré-assar duplica as texturas. Mais 32 ícones de 128 × 256 somaram 5,33 MiB no monitor de textura (32 × 128 KiB × 4/3). Mais 32 corpos de 512 × 256 com mipmaps somaram 21,33 MiB (32 × 512 KiB × 4/3). Com o shader, as máscaras são compartilhadas por padrão e a personalização de cada equipe é só uniform.
- **Primeiro quadro:** o primeiro quadro com o shader 3D custa 202,5 ms (compilação do shader e envio da textura), contra cerca de 65–70 ms em regime. O `StandardMaterial3D` custa 102,9 ms. Em 2D, o primeiro quadro fica entre 11 e 23 ms. No Android, a compilação de shader na abertura precisa ser medida (P05).
- **Pré-assar em GDScript é caro:** 24,7 ms por ícone de 128 × 256 com decalques (mediana; 23,5–41,5); 23,7 ms por símbolo de 256²; 99,8 ms por corpo de 512 × 256 (55,0–116,8). Por proporção, uma pintura de 1024² levaria cerca de 0,4–0,8 s. Gerar a máscara da fixture com superamostragem 4 × 4 custa 454 ms (custo do laboratório, não do jogo).
- **Máscaras PROD-004:** cada máscara de 1024² RGBA8 aparece como **5,33 MiB** no monitor `RENDER_TEXTURE_MEM_USED`, com ou sem mipmaps (4 MiB × 4/3). O monitor do Compatibility conta a cadeia de mipmaps nos dois casos. O uso real de memória de vídeo não pode ser lido no llvmpipe.

**Extrapolação** para o tamanho do ART-010 (pinturas de 1024², runtime Android). É estimativa, não medição:

- Com o shader, cada padrão carregado custa cerca de 5,3 MiB, independentemente do número de equipes.
- Pré-assado, cada carro com pintura própria custaria cerca de 5,3 MiB.
- Para 32 carros pré-assados, seriam cerca de 170 MiB, contra cerca de 53 MiB com os 10 padrões carregados pelo shader.

## 7. Contraste e legibilidade

### 7.1 Símbolos sobre fundos

Critério: WCAG 2.x 1.4.11, mínimo de 3:1 para componentes gráficos. O veredito usa o maior contraste entre as cores do símbolo e o fundo:

- **invisível:** nenhuma cor do símbolo chega a 3:1;
- **atenção:** alguma camada fica abaixo de 3:1;
- **ok:** todas as camadas chegam a 3:1.

Teste: 6 símbolos × 3 fundos (interface escura `#0E1726`, interface clara `#F2F2F2`, cinza médio `#7A7A7A`) × 2 paletas, 36 combinações (`01_simbolos_contraste.png`).

| Paleta | Escuro | Claro | Médio |
| --- | --- | --- | --- |
| `teste_vermelho` (branco + azul-marinho) | 2 ok; 4 atenção (secundária 1,12:1) | 2 **invisíveis** (1,00:1); 4 atenção (primária 1,00:1) | 6 ok (3,83 e 3,72:1) |
| `teste_amarelo` (preto + amarelo) | 2 **invisíveis** (1,05:1); 4 atenção (primária 1,05:1) | 2 ok; 4 atenção (secundária 1,50:1) | 2 ok; 4 atenção (secundária 2,55:1) |

**Conclusão:** nenhuma paleta funciona em todos os fundos. O símbolo de 1 cor desaparece quando a cor iguala o fundo; o de 2 cores perde uma camada. Isso confirma o achado da PROD-003 R1 ("em fundo claro, 28 de 30 falham") e justifica contorno, placa ou cor alternativa decidida pelo contraste (P02).

### 7.2 Número sobre a pintura

**Métrica:** fração da área do número (ou da zona do número) cuja pintura logo abaixo tem contraste < 3:1 com a cor do número.

- **Fixtures, ícone 2D:** de 0% a 100%. Exemplos:
  - `tricolor`/verde e `tricolor`/azul: 100%, o número branco cai sobre laranja ou branco e some;
  - `diagonal`/azul: 71%;
  - `classico`/amarelo: 58%, o número atravessa a faixa central da cor do número.
- **PROD-004, zonas preliminares do manifesto:**
  - zona do número no topo: 0% em 10 de 12 combinações (30% no `01_classic` com as paletas verde e azul);
  - zona lateral: 100% em todo o `05_diagonal` e em `07_tricolor` com verde e azul; 23–24% em `07_tricolor` com vermelho e amarelo;
  - `01_classic`: 0% nas duas zonas com vermelho e amarelo.
- **Ressalva:** nas paletas de teste, a cor do número é igual a uma das cores da pintura (c2 ou c3). Os 100% mostram o caso extremo: zona sobre a cor do próprio número.

A conclusão independe dessa escolha: nenhuma cor fixa de número serve para todas as pinturas e paletas. Isso coincide com a PROD-004-P04 e a reforça com números (P03).

## 8. Imagens do protótipo

Todas em `tests/experiments/vis_customization/evidence/`, geradas por `--capture` no Godot 4.7.2 (Compatibility):

| Arquivo | Conteúdo |
| --- | --- |
| `01_simbolos_contraste.png` | 6 símbolos PROD-003 × 3 fundos × 2 paletas, com razão de contraste por camada e veredito |
| `02_pinturas_2d.png` | 3 fixtures × 4 paletas, com símbolo e número, em fundo escuro e claro, com a legibilidade do número |
| `03_acabamentos_3d.png` | Fosco, brilhante e metálico em esfera e cápsula, com pintura, símbolo e número |
| `04_tempo_real.png` | O mesmo material em 6 quadros consecutivos, um uniform trocado por quadro (paleta, símbolo, número) |
| `05_interface.png` | Interface interativa: controles, ícone 2D, símbolo isolado, atlas PROD-004 e cápsula 3D girando |
| `06_interface_apos_cliques.png` | A mesma interface depois de acionar os botões pelo sinal `pressed` (paleta, pintura, símbolo, acabamento e fundo avançam um passo) |
| `07_prod004_atlas.png` | 3 padrões PROD-004 × 4 paletas, com símbolo e número nas zonas do topo e a legibilidade das zonas de número |

Logs: `cpu_tests.log`, `gpu_check.log`, `capture.log`, `bench_r1..3.log` e `regressao_run_tests.log`. Caminhos absolutos do contêiner foram trocados por caminhos relativos ou `<temporário>`.

## 9. Regressão e isolamento

- **`tools/run_tests.sh`** (importação, smoke, testes unitários e de integração, catálogos e catálogos no PCK): **SUCESSO**. 72 arquivos, 424 testes, 424 aprovados, 8.551 asserções, 0 erros fora de testes, 0 avisos; controle negativo do PCK detectado. O runner só descobre testes em `tests/unit` e `tests/integration`, então os testes do laboratório não entram na suíte e não a alteram.
- **PCK sem APK:** exportado com os dois presets Android, de uma cópia do projeto com o laboratório, numa pasta temporária fora do repositório.
  - Os dois PCKs (325.572 bytes) não contêm `vis_customization`, `tests/` nem `team_symbol_`. O controle positivo `ui/composition` aparece.
  - Sem a pasta do laboratório, o PCK tem o mesmo tamanho.
  - A pasta temporária foi apagada.

## 10. Limitações

1. **Android não avaliado.** Desempenho, memória e aparência foram medidos em desktop com rasterizador de software (llvmpipe). O comportamento em GPU móvel, a precisão de `mediump` e o desempenho real seguem pendentes (P05).
2. **Fixtures não são arte aprovada.** A silhueta do carro, o corpo 3D, os números e as provas de forma servem só para exercitar a técnica.
3. **3D sem malha nem UV.** Na esfera e na cápsula, os decalques ficam esticados ou girados conforme o UV da primitiva. Posição e proporção dos decalques no carro dependem do UV real (P04).
4. **PROD-003 e PROD-004 são rascunhos.** Se forem alteradas, os SHA-256 dos testes t01 e t12 mudam e a cópia precisa ser refeita.
5. **Acabamentos sem referência numérica.** O PBR foi verificado por propriedades (pico, média), não contra valores de referência. Os parâmetros são experimentais.
6. **Medições ruidosas.** A variação entre execuções chega a cerca de 10% (faixas na §6).
7. **A memória de textura vem do monitor do motor,** que conta mipmaps em todos os casos (§6). O uso real de memória de vídeo não foi medido.

## 11. Achados e pendências para decisão do criador

| ID | Achado | Proposta (não aplicada) |
| --- | --- | --- |
| VIS-LAB-001-P01 | A máscara `team_symbol_24_dragon_mask_256.png` (PROD-003) tem 10 texels com R+G = 256 e A > 0. Os outros 5 símbolos testados não têm nenhum. Efeito visual nulo: o shader normaliza pela soma | Decidir se a PROD-003 corrige o arredondamento ou se a convenção passa a "R+G = 255 ± 1". A PROD-003 não foi alterada |
| VIS-LAB-001-P02 | Nenhuma paleta de símbolo é legível em todos os fundos (§7.1) | Contorno ou placa automática, ou cor alternativa escolhida pelo contraste com o fundo. Converge com a PROD-003 R1 §6 |
| VIS-LAB-001-P03 | O número fica ilegível quando a zona cai sobre uma cor parecida (§7.2) | Placa de fundo ou cor do número calculada pelo contraste com a pintura sob a zona. Converge com a PROD-004-P04 |
| VIS-LAB-001-P04 | Decalques 3D dependem do UV, que ainda não existe | Definir no UV do ART-004 regiões retangulares de proporção fixa para número, símbolo e patrocinadores, ou um segundo canal UV para decalques |
| VIS-LAB-001-P05 | Desempenho e aparência no Android pendentes | Repetir `--bench` e `--gpu-check` em aparelho real quando houver APK de laboratório autorizado |
| VIS-LAB-001-P06 | Memória das pinturas de 1024² (§6) | Preferir o shader com máscaras compartilhadas a texturas pré-assadas por equipe. Avaliar o formato RG8 com B = 1 − R − G, que corta a memória pela metade e só é válido porque a soma é constante |
| VIS-LAB-001-P07 | Pré-assar em GDScript custa dezenas de ms por textura pequena (§6) | Se for preciso pré-assar (ex.: miniaturas), fazê-lo na GPU (render-to-texture numa `SubViewport`), não em laço GDScript |

## 12. Revisão complementar

- **Pacote CCGS 1.3.0 (REF-001):** o zip não estava disponível nesta sessão efêmera (`/root/ccgs-1.3.0-ref/` inexistente). Nenhum arquivo do pacote foi lido, e nenhum hook ou script dele foi executado, conforme o `CLAUDE.md`. Fica registrada a limitação.
- **Como a revisão foi feita:** pelo executor, nos eixos de `code-review`, `godot-gdscript-specialist` e `engine-reference/godot`. Os pontos de motor foram verificados no binário 4.7.2.

**`code-review`:**

- **Funções longas:** `_gpu_check`, `_bench` e `_build_interactive` passavam de 60 linhas. Foram divididas em etapas (`_gpu_symbols`, `_gpu_liveries`, `_gpu_prod004`, `_gpu_realtime`, `_gpu_finishes`, `_bench_bake`, `_bench_2d`, `_bench_3d`, `_build_panel`), conforme o `PADROES-DE-CODIGO.md` ("funções pequenas").
- **Medida de legibilidade enganosa:** a primeira versão media o contraste do número só pelo texel central da zona e acusava 1,00:1 na faixa estreita do `classico`. Foi trocada pela fração ponderada da área (§7.2).
- **Medida de memória errada:** a primeira medida da textura PROD-004 sobrepunha fases e dava Δ = 0 MiB com mipmaps. Foi refeita em fases separadas (§6).
- **Saturação no teste de acabamentos:** o teste saturava com a faixa branca voltada à câmera. Passou a usar pintura cinza uniforme.

**`godot-gdscript-specialist`:**

- Tipagem explícita onde a inferência falha: `Array` vindo de constantes, `PackedStringArray.filter` inexistente.
- `Image.load_from_file` lê ativos de pastas `.gdignore`, sem importação.
- Uma `SubViewport` com `own_world_3d` para cada cena 3D.
- Leituras logo depois de `RenderingServer.frame_post_draw`.

**`engine-reference/godot`, verificado no 4.7.2:**

- `RenderingServer.texture_debug_usage` não está exposto ao GDScript (consultado no `ClassDB`).
- O monitor de textura do Compatibility conta mipmaps em todos os casos.
- Sem rotação, a `SphereMesh` põe u = 0,5 voltado para −Z e a `CapsuleMesh` para +Z (medido nas capturas).
- `window_set_vsync_mode` não tem efeito no GLX do Xvfb (aviso do motor; `Engine.max_fps = 0` mantido).

**Recomendações fora do escopo:** viraram as pendências P01 a P07 e não foram implementadas.

## 13. Entrega

- **Branch:** `lab/vis-001-customizacao`.
- **Commit e PR:** ver o comentário de entrega no PR.
- Sem merge, sem APK e nenhuma outra etapa iniciada.
